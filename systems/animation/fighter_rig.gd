class_name FighterRig extends Node3D
## Shows a character model and poses it from MotionClips at an exact time.
## The combat engine decides the time, so animation can never drift from the fight frames.

class Baked:
	var rot: Array[Quaternion] = []
	var hips: PackedVector3Array      # hip bone local position (sway removed)
	var travel: PackedVector2Array    # floor travel in metres (x, z)
	var fps := 30.0
	var n := 0
	var loop := false

static var _maps := {}
static var _bakes := {}

var model_key := ""
var skel: Skeleton3D
var map: RigMap
var meshes: Array[MeshInstance3D] = []
var clip_id := ""
var clip_time := 0.0
var size := 1.0
var _from: Array[Quaternion] = []
var _from_hip := Vector3.ZERO
var _cur: Array[Quaternion] = []
var _cur_hip := Vector3.ZERO
var _fade := 0.0
var _fade_len := 0.0
var _mod := {}                        # extra turns (look-at etc.)

func setup(scene: PackedScene, key: String, height := 1.8, tint := Color.WHITE) -> void:
	model_key = key
	var m: Node3D = scene.instantiate(); add_child(m)
	skel = m.find_children("*", "Skeleton3D", true, false)[0]
	for ap in m.find_children("*", "AnimationPlayer", true, false): ap.queue_free()
	if not _maps.has(key): _maps[key] = RigMap.from_skeleton(skel, m)
	map = _maps[key]
	assert(map.error == "", key + ": " + map.error)
	size = height / (map.height * map.scale)
	# turn the model to face +Z and stand on the floor, centred on its hips
	var chain := Transform3D.IDENTITY; var nd: Node = skel
	while nd != m: chain = (nd as Node3D).transform * chain; nd = nd.get_parent()
	var k := map.scale * size
	var want := Transform3D(Basis(map.norm).scaled(Vector3.ONE * k), Vector3(-map.hip_rest.x, -map.floor_y, -map.hip_rest.z) * k)
	m.transform = want * chain.affine_inverse()
	for x in m.find_children("*", "MeshInstance3D", true, false):
		meshes.append(x); x.extra_cull_margin = 2.0
		if tint != Color.WHITE:
			for s in x.mesh.get_surface_count():
				var mat: Material = x.get_active_material(s)
				if mat is BaseMaterial3D: mat = mat.duplicate(); mat.albedo_color = mat.albedo_color * tint; x.set_surface_override_material(s, mat)
	_cur.resize(Humanoid.N); _from.resize(Humanoid.N)
	for i in Humanoid.N: _cur[i] = skel.get_bone_pose_rotation(map.map[i]) if map.map[i] >= 0 else Quaternion.IDENTITY

static func forget(id: String) -> void:
	for k: String in _bakes.keys():
		if k.ends_with("|" + id): _bakes.erase(k)

func bake(id: String) -> Baked:
	var k := model_key + "|" + id
	if _bakes.has(k): return _bakes[k]
	var c := Lib.clip(id)
	if c == null: return null
	var b := Baked.new(); b.fps = c.fps; b.n = c.frames(); b.loop = c.loop
	b.rot.resize(b.n * Humanoid.N); b.hips.resize(b.n); b.travel.resize(b.n)
	var m2 := map.hip_h * map.scale * size
	for f in b.n:
		map.local_pose(c, f, b.rot, f * Humanoid.N)
		var h := c.hips[f]
		b.travel[f] = Vector2(h.x, h.z) * m2
		var low := map.lowest_foot(c, f)
		var y := h.y
		# keep feet out of the floor, and settle small floating
		if low < map.foot_rest: y += map.foot_rest - low
		elif low < map.foot_rest + .1: y -= (low - map.foot_rest) * .8
		b.hips[f] = map.hip_local(Vector3(0, y, 0))
	_bakes[k] = b
	return b

func length(id: String) -> float:
	var b := bake(id); return 0.0 if b == null else maxf(.05, (b.n - (0 if b.loop else 1)) / b.fps)

## Floor travel (x = to the fighter's left, y = forward) between two clip times.
func travel(id: String, a: float, z: float) -> Vector2:
	var b := bake(id); return Vector2.ZERO if b == null else _tr(b, z) - _tr(b, a)

func _tr(b: Baked, t: float) -> Vector2:
	var u := clampf(t * b.fps, 0, b.n - 1); var i := int(u)
	return b.travel[i].lerp(b.travel[mini(i + 1, b.n - 1)], u - i)

func pose(id: String, time: float, fade := 0.0) -> void:
	if id != clip_id or fade > 0.0:
		if id != clip_id and fade > 0.0:
			for i in Humanoid.N: _from[i] = _cur[i]
			_from_hip = _cur_hip; _fade = fade; _fade_len = fade
		clip_id = id
	clip_time = time

## Advance blending by dt and write the pose to the skeleton.
func apply(dt: float) -> void:
	var b := bake(clip_id)
	if b == null: return
	var u := clip_time * b.fps
	var i0: int; var i1: int
	if b.loop: u = fposmod(u, b.n); i0 = int(u) % b.n; i1 = (i0 + 1) % b.n
	else: u = clampf(u, 0, b.n - 1); i0 = int(u); i1 = mini(i0 + 1, b.n - 1)
	var k := u - floorf(u)
	_fade = maxf(0.0, _fade - dt)
	var w := 0.0 if _fade_len <= 0.0 else _fade / _fade_len
	w = w * w * (3.0 - 2.0 * w)
	var o0 := i0 * Humanoid.N; var o1 := i1 * Humanoid.N
	for j in Humanoid.N:
		var bi := map.map[j]
		if bi < 0: continue
		var q := b.rot[o0 + j].slerp(b.rot[o1 + j], k)
		if w > 0.0: q = q.slerp(_from[j], w)
		_cur[j] = q
		skel.set_bone_pose_rotation(bi, q)
	var h := b.hips[i0].lerp(b.hips[i1], k)
	if w > 0.0: h = h.lerp(_from_hip, w)
	_cur_hip = h
	skel.set_bone_pose_position(map.map[0], h)

func bone_pos(b: int) -> Vector3:
	while map.map[b] < 0: b = Humanoid.PARENT[b]
	return skel.global_transform * skel.get_bone_global_pose(map.map[b]).origin

func set_flash(c: Color) -> void:
	for m in meshes:
		if c.a <= 0.0: m.material_overlay = null
		else:
			var mt := m.material_overlay as StandardMaterial3D
			if mt == null:
				mt = StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.material_overlay = mt
			mt.albedo_color = c
