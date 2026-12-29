class_name Effects extends Node3D
## Short, readable fighting-game effects: sparks, dust, limb trails, and the hit-box view.

var _tex := {}
var _pool: Array[MeshInstance3D] = []
var _live: Array = []
var _lines: MeshInstance3D
var _trail: MeshInstance3D
var _trails := {}
const COL := {"light": Color(1.0, .82, .45), "heavy": Color(1.0, .55, .18), "counter": Color(1.0, .28, .22), "block": Color(.5, .8, 1.0), "parry": Color(.75, 1.0, .85)}

func _ready() -> void:
	_tex.burst = _burst(96, 9, .16); _tex.ring = _ring(96); _tex.puff = _puff(64)
	_lines = MeshInstance3D.new(); _lines.mesh = ImmediateMesh.new(); add_child(_lines)
	_trail = MeshInstance3D.new(); _trail.mesh = ImmediateMesh.new(); add_child(_trail)
	var tm := StandardMaterial3D.new(); tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tm.vertex_color_use_as_albedo = true; tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.material_override = tm
	var lm := StandardMaterial3D.new(); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.vertex_color_use_as_albedo = true; lm.no_depth_test = true; lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lines.material_override = lm

static func _burst(n: int, rays: int, soft: float) -> ImageTexture:
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var c := n / 2.0
	for y in n:
		for x in n:
			var d := Vector2(x - c, y - c) / c; var r := d.length(); var a := atan2(d.y, d.x)
			var w := absf(sin(a * rays * .5 + sin(a * 3.0) * .7)); var spike := pow(w, 5.0) * maxf(0, 1.0 - r) * 1.6
			var core := maxf(0, 1.0 - r / .34)
			im.set_pixel(x, y, Color(1, 1, 1, clampf(core * core * 1.4 + spike * (1.0 - r) + soft * maxf(0, 1 - r) * .5, 0, 1)))
	return ImageTexture.create_from_image(im)
static func _ring(n: int) -> ImageTexture:
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var c := n / 2.0
	for y in n:
		for x in n:
			var r := Vector2(x - c, y - c).length() / c; im.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - absf(r - .8) / .13, 0, 1) * .9))
	return ImageTexture.create_from_image(im)
static func _puff(n: int) -> ImageTexture:
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var c := n / 2.0; var ns := FastNoiseLite.new(); ns.frequency = .05
	for y in n:
		for x in n:
			var r := Vector2(x - c, y - c).length() / c; im.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - r) * (1.1 + ns.get_noise_2d(x, y) * 1.4), 0, 1) * .5))
	return ImageTexture.create_from_image(im)

func _quad(tex: String, p: Vector3, col: Color, a: float, b: float, life: float, add := true, vel := Vector3.ZERO) -> void:
	var m: MeshInstance3D
	if _pool.is_empty():
		m = MeshInstance3D.new(); var q := QuadMesh.new(); m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.billboard_keep_scale = true; mt.no_depth_test = false
		m.material_override = mt; add_child(m)
	else: m = _pool.pop_back()
	var mt2: StandardMaterial3D = m.material_override
	mt2.albedo_texture = _tex[tex]; mt2.albedo_color = col; mt2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	var bt: Battle = get_parent() as Battle
	m.visible = true; m.global_position = p + Vector3(0, bt.lift(p) if bt else 0.0, 0); m.scale = Vector3.ONE * a
	_live.append({"m": m, "t": 0.0, "l": life, "a": a, "b": b, "c": col, "v": vel})

func spark(p: Vector3, kind: String, dir := Vector3.ZERO) -> void:
	var c: Color = COL.get(kind, COL.light); var cam := get_viewport().get_camera_3d()
	var q := p + ((cam.global_position - p).normalized() * .25 if cam else Vector3.ZERO)
	var s: float = {"light": .75, "heavy": 1.25, "counter": 1.45, "block": .7, "parry": 1.1}.get(kind, .8)
	_quad("burst", q, c, s * .45, s, .16); _quad("burst", q, Color(1, 1, 1, .9), s * .25, s * .5, .09)
	if kind != "light": _quad("ring", q, Color(c, .45), s * .2, s * .95, .16)
	for i in (4 if kind == "light" else 8):
		var v := (Vector3(randf() - .5, randf() - .2, randf() - .5) + dir * .7).normalized() * randf_range(2.0, 5.0)
		_quad("burst", q, c, .13, .02, randf_range(.15, .3), true, v)

## Pieces fly out, bounce and fade.
static var _bits := {}
var _junk: Array = []
func shatter(p: Vector3, size: Vector3, mats: Array, dir: Vector3) -> void:
	var n := clampi(int((size.x + size.y + size.z) * 11.0), 12, 30); var b: Battle = get_parent() as Battle
	for i in n:
		var mt: String = mats[i % mats.size()]; var key := mt + str(i % 3)
		if not _bits.has(key):
			var s: float = [.1, .15, .22][i % 3]; var k := MeshKit.new(); k.prism(mt, Transform3D(Basis(), Vector3(0, 0, -.02)), [Vector2(-s, -s * .7), Vector2(-s * .5, s * .8), Vector2(s * .9, s * .3), Vector2(s * .4, -s * .9), Vector2(-s, -s * .7)], .012 if mt == "glass" else .05, true, 2.0); var t := k.build(false); _bits[key] = t.mesh; t.free()
		var m := MeshInstance3D.new(); m.mesh = _bits[key]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
		var q := p + Vector3(randf_range(-1, 1) * size.x, randf_range(-1, 1) * size.y, randf_range(-1, 1) * size.z); var y0: float = b.lift(q) if b else 0.0
		m.global_position = q + Vector3(0, y0, 0); m.rotation = Vector3(randf(), randf(), randf()) * TAU
		_junk.append({"m": m, "v": dir * randf_range(1.0, 4.5) + Vector3(randf_range(-1.8, 1.8), randf_range(.6, 3.6), randf_range(-1.8, 1.8)), "w": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), "t": randf_range(1.6, 2.6)})

func _fall(dt: float) -> void:
	var b: Battle = get_parent() as Battle
	for j: Dictionary in _junk.duplicate():
		var m: MeshInstance3D = j.m; j.t -= dt
		if j.t <= 0.0: m.queue_free(); _junk.erase(j); continue
		j.v.y -= 14.0 * dt; m.global_position += j.v * dt; var y: float = (b.lift(m.global_position) if b else 0.0) + .03
		if m.global_position.y < y: m.global_position.y = y; j.v = Vector3(j.v.x * .5, -j.v.y * .28, j.v.z * .5); j.w *= .5
		m.rotation += j.w * dt; m.scale = Vector3.ONE * clampf(j.t * 2.5, .01, 1.0)

func dust(p: Vector3) -> void:
	for i in 7:
		var a := i / 7.0 * TAU
		_quad("puff", p + Vector3(cos(a) * .3, .12, sin(a) * .3), Color(.62, .6, .56, .55), .35, 1.0, randf_range(.35, .6), false, Vector3(cos(a), .35, sin(a)) * .9)

func _process(dt: float) -> void:
	for e: Dictionary in _live.duplicate():
		e.t += dt; var k: float = e.t / e.l; var m: MeshInstance3D = e.m
		if k >= 1.0: m.visible = false; _pool.append(m); _live.erase(e); continue
		m.scale = Vector3.ONE * lerpf(e.a, e.b, 1.0 - (1.0 - k) * (1.0 - k)); m.global_position += e.v * dt
		(m.material_override as StandardMaterial3D).albedo_color = Color(e.c, e.c.a * (1.0 - k * k))
	_draw_trails(); _fall(dt)

func _draw_trails() -> void:
	var im: ImmediateMesh = _trail.mesh; im.clear_surfaces()
	var b: Battle = get_parent() as Battle
	if b == null: return
	for f in b.fighters:
		var on := f.state == Fighter.S.ATTACK and f.frame >= int(f.move.startup) - 4 and f.frame <= int(f.move.startup) + int(f.move.active) + 3
		if on:
			if not _trails.has(f): _trails[f] = []
			var limb: int = Humanoid.LIMB.get(f.move.limb, 13)
			var tip := f.rig.bone_pos(limb); var mid := f.rig.bone_pos(limb - 1)
			_trails[f].append([tip, tip.lerp(mid, .55)])
			if _trails[f].size() > 7: _trails[f].pop_front()
		elif _trails.has(f):
			_trails[f].pop_front()
			if _trails[f].is_empty(): _trails.erase(f)
	for f: Variant in _trails.keys():
		if not is_instance_valid(f): _trails.erase(f); continue
		var l: Array = _trails[f]
		if l.size() < 2: continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in l.size():
			var a := float(i) / l.size() * (.42 if f.team == 0 else .25); var c := Color(.75, .88, 1.0, a) if f.team == 0 else Color(1, .55, .4, a)
			im.surface_set_color(c); im.surface_add_vertex(l[i][0]); im.surface_set_color(Color(c, 0.0)); im.surface_add_vertex(l[i][1])
		im.surface_end()

func draw_boxes(b: Battle) -> void:
	var im: ImmediateMesh = _lines.mesh; im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_LINES)
	for f in b.fighters:
		if f.state == Fighter.S.KO: continue
		var h := 1.05 if f.crouching() else (.4 if f.state == Fighter.S.DOWN else 1.75)
		var col := Color(.3, 1, .45, .9) if f.targetable() else Color(.5, .5, .5, .6)
		_box(im, f.global_position + Vector3(0, f.floor_y + f.air_y + h / 2, 0), Vector3(f.radius * 2, h, f.radius * 2), f.heading, col)
		if f.state == Fighter.S.ATTACK:
			var m := f.move; var act := f.frame >= int(m.startup) and f.frame < int(m.startup) + int(m.active)
			var c := Color(1, .2, .15, 1) if act else Color(1, .8, .2, .35)
			_box(im, f.global_position + f.fwd() * float(m.reach) * .5 + Vector3(0, float(m.box_y) + f.air_y + f.floor_y, 0), Vector3(float(m.width) * 2, m.box_h, m.reach), f.heading, c)
	im.surface_end()
func hide_boxes() -> void: (_lines.mesh as ImmediateMesh).clear_surfaces()

static func _box(im: ImmediateMesh, c: Vector3, s: Vector3, yaw: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw); var v := []
	for i in 8: v.append(c + b * (Vector3((i & 1) - .5, (i >> 1 & 1) - .5, (i >> 2 & 1) - .5) * s))
	for e: Array in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
		im.surface_set_color(col); im.surface_add_vertex(v[e[0]]); im.surface_set_color(col); im.surface_add_vertex(v[e[1]])
