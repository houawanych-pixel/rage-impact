class_name RigMap extends RefCounted
## Knows how one particular skeleton relates to the shared humanoid standard.
## Reads motion from it (capture) and writes motion to it (local_pose).

var error := ""
var map: Array[int] = []           # standard bone -> skeleton bone (-1 = none)
var norm := Quaternion.IDENTITY    # skeleton space -> body space (+Z forward)
var scale := 1.0                   # skeleton units -> metres in the scene
var rest: Array[Quaternion] = []   # rest turn of each mapped bone in body space, moved into a T-pose
var rest_inv: Array[Quaternion] = []
var hip_h := 1.0                   # hip height in skeleton units
var hip_rest := Vector3.ZERO
var floor_y := 0.0
# writing
var link: Array[Quaternion] = []   # mapped parent -> real parent, at rest
var up: Array[int] = []            # nearest mapped ancestor
var hip_parent := Transform3D.IDENTITY
var norm_inv := Quaternion.IDENTITY
var height := 1.8
var off: Array[Vector3] = []          # bone offsets in the T-pose, in hip-heights
var foot_rest := 0.05               # lowest foot bone above the floor, at rest

static func from_skeleton(sk: Skeleton3D, root: Node3D) -> RigMap:
	var r := RigMap.new()
	var names: Array = []; var par: Array = []; var g: Array[Transform3D] = []
	for b in sk.get_bone_count():
		names.append(sk.get_bone_name(b)); par.append(sk.get_bone_parent(b)); g.append(sk.get_bone_global_rest(b))
	var x := Transform3D.IDENTITY; var nd: Node = sk
	while nd != null and nd != root:
		if nd is Node3D: x = (nd as Node3D).transform * x
		nd = nd.get_parent()
	r._setup(names, par, g, x)
	return r

static func from_offsets(names: Array, par: Array, off: Array) -> RigMap:
	var g: Array[Transform3D] = []
	for b in names.size(): g.append(Transform3D(Basis.IDENTITY, off[b]) if par[b] < 0 else Transform3D(Basis.IDENTITY, g[par[b]].origin + off[b]))
	var r := RigMap.new(); r._setup(names, par, g, Transform3D.IDENTITY)
	return r

func _setup(names: Array, par: Array, g: Array[Transform3D], node_x: Transform3D) -> void:
	map = Humanoid.map_names(names, par)
	var miss := Humanoid.missing(map)
	if miss.size() > 0:
		error = "This skeleton is missing: " + ", ".join(miss); return
	scale = node_x.basis.get_scale().y
	var nq := node_x.basis.get_rotation_quaternion()
	var left := nq * (g[map[14]].origin - g[map[18]].origin); left.y = 0
	var yaw := atan2(-left.z, left.x)     # turn needed so that left becomes +X
	norm = Quaternion(Vector3.UP, -yaw) * nq
	norm_inv = norm.inverse()
	var pos := func(b: int) -> Vector3: return norm * g[map[b]].origin
	var lo := 1e9; var hi := -1e9
	for b in [16, 17, 20, 21]:
		if map[b] >= 0: lo = minf(lo, (pos.call(b) as Vector3).y)
	hi = (pos.call(5) as Vector3).y
	hip_rest = pos.call(0)
	var toe := map[17] >= 0
	floor_y = lo - (hip_rest.y - lo) * (0.02 if toe else 0.08)
	hip_h = hip_rest.y - floor_y
	height = (hi - floor_y) * 1.12
	rest.resize(Humanoid.N); rest_inv.resize(Humanoid.N); link.resize(Humanoid.N); up.resize(Humanoid.N)
	var corr: Array[Quaternion] = []; corr.resize(Humanoid.N); off.resize(Humanoid.N)
	for b in Humanoid.N:
		rest[b] = Quaternion.IDENTITY; corr[b] = Quaternion.IDENTITY
		if map[b] < 0: rest_inv[b] = Quaternion.IDENTITY; continue
		var rq := norm * g[map[b]].basis.get_rotation_quaternion()
		if Humanoid.AIM.has(b) and map[Humanoid.AIM[b]] >= 0:
			var d: Vector3 = pos.call(Humanoid.AIM[b]) - pos.call(b)
			if b == 16 or b == 20: d.y = 0
			if d.length() > 1e-5:
				corr[b] = Quaternion(d.normalized(), Humanoid.t_dir(b)); rq = corr[b] * rq
		rest[b] = rq; rest_inv[b] = rq.inverse()
		# writing helpers
		var p: int = Humanoid.PARENT[b]
		while p >= 0 and map[p] < 0: p = Humanoid.PARENT[p]
		up[b] = p
		var real: int = par[map[b]]
		var rq_real := g[real].basis.get_rotation_quaternion() if real >= 0 else Quaternion.IDENTITY
		link[b] = (g[map[p]].basis.get_rotation_quaternion().inverse() * rq_real) if p >= 0 else rq_real
		if p >= 0: off[b] = corr[p] * ((pos.call(b) as Vector3) - (pos.call(p) as Vector3)) / hip_h
		if b == 0: hip_parent = g[real] if real >= 0 else Transform3D.IDENTITY

	foot_rest = (lo - floor_y) / hip_h

## Lowest foot bone for a clip frame on this body, with the hips at the clip's height.
func lowest_foot(c: MotionClip, f: int) -> float:
	var p: Array[Vector3] = []; p.resize(Humanoid.N); p[0] = c.hips[f]
	var lo := 1e9
	for b in range(1, Humanoid.N):
		if map[b] < 0: continue
		p[b] = p[up[b]] + c.q(f, up[b]) * off[b]
		if b in [16, 17, 20, 21]: lo = minf(lo, p[b].y)
	return lo

## Store one frame from this skeleton into a clip.
func capture(c: MotionClip, f: int, rot_of: Callable, hip_pos: Vector3) -> void:
	for b in Humanoid.N:
		if map[b] >= 0: c.set_q(f, b, (norm * (rot_of.call(map[b]) as Quaternion) * rest_inv[b]).normalized())
		else: c.set_q(f, b, c.q(f, Humanoid.PARENT[b]) if b > 0 else Quaternion.IDENTITY)
	var h := norm * hip_pos; h.y -= floor_y
	c.hips[f] = h / hip_h

## Turn one frame of a clip into local bone rotations for this skeleton.
func local_pose(c: MotionClip, f: int, out: Array[Quaternion], at: int) -> void:
	var g: Array[Quaternion] = []; g.resize(Humanoid.N)
	for b in Humanoid.N:
		if map[b] < 0: out[at + b] = Quaternion.IDENTITY; continue
		g[b] = norm_inv * c.q(f, b) * rest[b]
		var pg := link[b] if up[b] < 0 else g[up[b]] * link[b]
		out[at + b] = (pg.inverse() * g[b]).normalized()

## Hip bone position for a body-space offset (in hip-heights; x/z = sway only).
func hip_local(h: Vector3) -> Vector3:
	var p := Vector3(hip_rest.x, floor_y, hip_rest.z) + h * hip_h
	return hip_parent.affine_inverse() * (norm_inv * p)
