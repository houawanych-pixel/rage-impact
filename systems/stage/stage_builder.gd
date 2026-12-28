class_name StageBuilder extends Node3D
## Builds a whole Force stage from a floor plan (data/stages/*.json).
## Rooms and doorways are merged into one clean outline, then a wall section is swept along it with mitred corners.

const H := 5.2
const T := .5
var data := {}
var gates := {}                 # room id -> Gate
var _walls: Array = []          # [node, point, inward normal] hidden when the camera is behind them
var rooms := {}
var _things: Array = []         # [node, centre, radius] hidden while they block the view

func build(d: Dictionary) -> void:
	data = d
	_world()
	var polys: Array = []
	for r: Dictionary in d.rooms:
		rooms[r.id] = r; polys.append(_rect(r.rect[0], r.rect[1], r.rect[2], r.rect[3]))
	for o: Dictionary in d.doors:
		var c := Vector2(o.at[0], o.at[1]); var w: float = o.w
		polys.append(_rect(c.x - w / 2, c.y - .7, w, 1.4) if int(o.yaw) == 0 else _rect(c.x - .7, c.y - w / 2, 1.4, w))
	var outline: PackedVector2Array = polys.pop_front()
	var guard := 0
	while polys.size() and guard < 400:
		guard += 1
		var p: PackedVector2Array = polys.pop_front(); var m := Geometry2D.merge_polygons(outline, p)
		var solid := m.filter(func(q: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(q))
		if solid.size() == 1: outline = solid[0]
		else: polys.append(p)
	_walls_from(outline)
	for r: Dictionary in d.rooms: _room(r)
	for o: Dictionary in d.doors: _door(o)
	for c: Array in d.get("crates", []): add_crate(Vector3(c[0], 0, c[1]))

func _rect(x: float, z: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, z), Vector2(x + w, z), Vector2(x + w, z + h), Vector2(x, z + h)])

func room_at(p: Vector3) -> Dictionary:
	for r: Dictionary in data.rooms:
		if Rect2(r.rect[0], r.rect[1], r.rect[2], r.rect[3]).has_point(Vector2(p.x, p.z)): return r
	return {}

## Which way the stage runs at a position (camera guide).
func guide(p: Vector3) -> float:
	var path: Array = data.path; var best := 1e9; var y := 0.0; var q := Vector2(p.x, p.z)
	for i in path.size() - 1:
		var a := Vector2(path[i][0], path[i][1]); var b := Vector2(path[i + 1][0], path[i + 1][1])
		var c := Geometry2D.get_closest_point_to_segment(q, a, b)
		var dd := c.distance_to(q)
		if dd < best - .01:
			best = dd; var d := b - a
			if c.distance_to(b) < 2.5 and i + 2 < path.size(): d = Vector2(path[i + 2][0], path[i + 2][1]) - b
			y = atan2(d.x, d.y)
	return y

func _world() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new()
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#070b16"); sm.sky_horizon_color = Color("#27344f"); sm.ground_bottom_color = Color("#05070c"); sm.ground_horizon_color = Color("#27344f"); sm.sun_angle_max = 2; sm.sky_curve = .12
	sky.sky_material = sm; e.sky = sky; e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#a9bcd6"); e.ambient_light_energy = .58
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.12
	e.fog_enabled = true; e.fog_light_color = Color("#1a2230"); e.fog_density = .012; e.fog_sky_affect = .2
	we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-62, 38, 0); sun.light_color = Color("#dfe8ff"); sun.light_energy = .62
	sun.shadow_enabled = Game.settings.shadows; sun.directional_shadow_max_distance = 18; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.shadow_opacity = .8; add_child(sun)
	# floor to stand on
	var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); b.add_child(cs); add_child(b)

# ------------------------------------------------------------------ walls
func _walls_from(o: PackedVector2Array) -> void:
	var n := o.size(); var inn: Array[Vector2] = []
	for i in n:
		var d := (o[(i + 1) % n] - o[i]).normalized(); inn.append(Vector2(-d.y, d.x))   # counter-clockwise in x/z: inside is here
	var bodies := StaticBody3D.new(); bodies.collision_layer = 1; add_child(bodies)
	for i in n:
		var a := o[i]; var b := o[(i + 1) % n]; var nn := inn[i]; var L := a.distance_to(b)
		var ma := _miter(inn[(i - 1 + n) % n], nn); var mb := _miter(nn, inn[(i + 1) % n])
		var k := MeshKit.new()
		var sky: bool = _sky(a.lerp(b, .5) + nn * .5)
		var top := 4.2 if sky else H
		# wall section: [distance into the room, height, material of the band above]
		var sec := [[.10, 0.0, "steel"], [.10, .32, "steel"], [.0, .42, "wall"], [.0, 2.78, "steel"], [.14, 2.9, "steel"], [.14, 3.1, "steel"], [.02, 3.22, "upper"], [.02, top - .45, "steel"], [.24, top - .3, "steel"], [.24, top, "steel"]]
		if sky: sec.append([.0, top + .02, "steel"]); 
		var p := func(off: float, h: float, end: bool) -> Vector3:
			var q: Vector2 = (b + mb * off) if end else (a + ma * off)
			return Vector3(q.x, h, q.y)
		var u0 := a.dot((b - a).normalized()) * .25
		for s in sec.size() - 1:
			var lo: Array = sec[s]; var hi: Array = sec[s + 1]
			var v0: float = 1.0 - (lo[1] - .42) / 2.36 if lo[2] == "wall" else -float(lo[1]) * .5; var v1: float = 1.0 - (hi[1] - .42) / 2.36 if lo[2] == "wall" else -float(hi[1]) * .5
			var us := .42 if lo[2] == "wall" else .25
			var ua := a.dot((b - a).normalized()) * us; var ub := ua + L * us
			# seen from inside, a is on the left when walking counter-clockwise -> order b,a
			k.quad(lo[2], p.call(lo[0], lo[1], false), p.call(lo[0], lo[1], true), p.call(hi[0], hi[1], true), p.call(hi[0], hi[1], false), Vector2(ua, v0), Vector2(ub, v0), Vector2(ub, v1), Vector2(ua, v1))
		var dir := Vector3(b.x - a.x, 0, b.y - a.y).normalized(); var n3 := Vector3(nn.x, 0, nn.y); var a3 := Vector3(a.x, 0, a.y)
		if L > 5.0:
			var cnt := int((L - 1.6) / 4.0) + 1; var gap := (L - 1.6) / maxi(1, cnt)
			for r in cnt + 1:
				var c := a3 + dir * (.8 + r * gap)
				_rib(k, c, dir, n3, top)
			# grating along the foot of the wall
			var g0 := a3 + dir * .5 + n3 * .16; var g1 := a3 + dir * (L - .5) + n3 * .16; var y := Vector3(0, .012, 0)
			k.quad("grate", g1 + y, g0 + y, g0 + n3 * .85 + y, g1 + n3 * .85 + y, Vector2(L * .5, 0), Vector2(0, 0), Vector2(0, .45), Vector2(L * .5, .45))
			k.quad("hazard", g1 + n3 * .85 + y, g0 + n3 * .85 + y, g0 + n3 * .97 + y, g1 + n3 * .97 + y, Vector2(L * .9, 0), Vector2(0, 0), Vector2(0, .12), Vector2(L * .9, .12))
			# service pipes, stopping short of the corners
			var s0 := a3 + dir * .45; var s1 := a3 + dir * (L - .45)
			var wallp := n3 * .02
			for q: Array in [[3.55, .085, .24], [3.82, .055, .2], [4.0, .04, .2]]:
				if sky: continue
				var off := n3 * float(q[2]); var y3 := Vector3(0, q[0], 0)
				k.pipe("steel", [s0 + wallp + y3, s0 + off + y3, s1 + off + y3, s1 + wallp + y3], q[1], 8, .1)
			if L > 9.0 and not sky:
				var at := a3 + dir * (.8 + gap * 1.5)
				for j in 3: k.pipe("steel", [at + dir * j * .22 + n3 * .3, at + dir * j * .22 + n3 * .3 + Vector3(0, 3.0 + j * .1, 0), at + dir * j * .22 + n3 * .02 + Vector3(0, 3.0 + j * .1, 0)], .05, 8, .12)
				for hh: float in [.7, 2.2]: k.cbox("steel", Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), at + dir * .22 + n3 * .26 + Vector3(0, hh, 0)), Vector3(.66, .07, .18), .015)
		var mi := k.build(false); add_child(mi); _walls.append([mi, Vector3(a.x, 0, a.y), n3])
		var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(L + .2, 6, 1.0); cs.shape = bx
		cs.transform = Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), (a3 + a3 + dir * L) / 2 - n3 * .38 + Vector3(0, 3, 0)); bodies.add_child(cs)

func _miter(n1: Vector2, n2: Vector2) -> Vector2: return (n1 + n2) / (1.0 + n1.dot(n2))

func _sky(p: Vector2) -> bool:
	for r: Dictionary in data.rooms:
		if r.get("sky", false) and Rect2(r.rect[0], r.rect[1], r.rect[2], r.rect[3]).grow(.3).has_point(p): return true
	return false

## Buttress: a cut-corner outline, wider at the foot, leaning into the top beam.
func _rib(k: MeshKit, c: Vector3, dir: Vector3, n: Vector3, top: float) -> void:
	var lv := [[.0, .34, .30], [.5, .34, .30], [.72, .22, .2], [2.6, .22, .2], [3.0, .26, .3], [top - .6, .26, .3], [top - .28, .32, .52], [top, .32, .52]]
	for i in lv.size() - 1:
		var A: Array = lv[i]; var B: Array = lv[i + 1]
		var ring := func(l: Array) -> Array:
			var y := Vector3(0, l[0], 0); var w: float = l[1]; var d: float = l[2]; var ch := minf(.1, d * .5)
			return [c + y + dir * w, c + y + dir * w + n * (d - ch), c + y + dir * (w - ch) + n * d, c + y - dir * (w - ch) + n * d, c + y - dir * w + n * (d - ch), c + y - dir * w]
		var ra: Array = ring.call(A); var rb: Array = ring.call(B)
		for j in 5:
			var u := j * .2; var v0: float = -A[0] * .5; var v1: float = -B[0] * .5
			k.quad("steel", ra[j + 1], ra[j], rb[j], rb[j + 1], Vector2(u + .2, v0), Vector2(u, v0), Vector2(u, v1), Vector2(u + .2, v1))
	# lamp set into the rib
	var y := Vector3(0, 2.05, 0); var f := n * .206
	k.quad("glow:#ffd9a6", c + y - dir * .05 + f, c + y + dir * .05 + f, c + y + dir * .05 + f + Vector3(0, .42, 0), c + y - dir * .05 + f + Vector3(0, .42, 0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)

## Walls behind the camera and props between the camera and the player are not drawn.
func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var c := cam.global_position
	for w: Array in _walls: w[0].visible = (c - w[1]).dot(w[2]) > -.05
	var fc := cam as ForceCamera
	if fc == null or fc.battle == null or not is_instance_valid(fc.battle.player): return
	var p := fc.battle.player.global_position; var a := Vector2(c.x, c.z); var see := [Vector2(p.x, p.z)]
	var t := fc.battle.player.target
	if t and is_instance_valid(t) and fc.battle.player.dist(t) < 5.0: see.append(Vector2(t.global_position.x, t.global_position.z))
	for th: Array in _things:
		if not is_instance_valid(th[0]): continue
		var q: Vector2 = th[1]; var hide := a.distance_to(q) < float(th[2]) + .35
		for e: Vector2 in see:
			var n := Geometry2D.get_closest_point_to_segment(q, a, e)
			if n.distance_to(q) < float(th[2]) + .12 and n.distance_to(e) > .3: hide = true
		th[0].visible = not hide

func _thing(k: MeshKit, c: Vector3, r: float) -> void:
	var m := k.build(true); add_child(m); _things.append([m, Vector2(c.x, c.z), r])

# ------------------------------------------------------------------ rooms
func _room(r: Dictionary) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]
	var nx := ceili(w / 8.0); var nz := ceili(d / 8.0)
	for i in nx:
		for j in nz:
			var k := MeshKit.new(); var x0 := x + w * i / nx; var x1 := x + w * (i + 1) / nx; var z0 := z + d * j / nz; var z1 := z + d * (j + 1) / nz
			k.quad("floor", Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector2(x0, z1) * .25, Vector2(x1, z1) * .25, Vector2(x1, z0) * .25, Vector2(x0, z0) * .25)
			if not r.get("sky", false):
				k.quad("upper", Vector3(x0, H, z0), Vector3(x1, H, z0), Vector3(x1, H, z1), Vector3(x0, H, z1), Vector2(x0, z0) * .3, Vector2(x1, z0) * .3, Vector2(x1, z1) * .3, Vector2(x0, z1) * .3)
			add_child(k.build(false))
	var c := Color(r.light)
	var along_x := w > d; var L := maxf(w, d); var W := minf(w, d)
	if not r.get("sky", false):
		var n := int(L / 4.5); var k := MeshKit.new()
		for i in n:
			var t := (i + .5) * L / n
			var o := Vector3(x + t, H - .42, z) if along_x else Vector3(x, H - .42, z + t)
			var bas := Basis(Vector3.UP, 0.0) if along_x else Basis(Vector3.UP, PI / 2).scaled(Vector3(1, 1, 1))
			var X := Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), o) if along_x else Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), o)
			# I-beam outline across the room
			k.prism("steel", X, [Vector2(-.16, 0), Vector2(-.16, .06), Vector2(-.04, .1), Vector2(-.04, .3), Vector2(-.16, .34), Vector2(-.16, .42), Vector2(.16, .42), Vector2(.16, .34), Vector2(.04, .3), Vector2(.04, .1), Vector2(.16, .06), Vector2(.16, 0), Vector2(-.16, 0)], W, false)
			if i % 2 == 0 or n < 4:
				var lp := Vector3(x + t + .9, H - .55, z + d / 2) if along_x else Vector3(x + w / 2, H - .55, z + t + .9)
				var lb := Basis(Vector3.UP, 0.0 if along_x else PI / 2)
				k.cbox("steel", Transform3D(lb, lp), Vector3(.5, .16, 2.2), .05)
				var gl := "glow:#" + c.lerp(Color.WHITE, .45).to_html(false); var gy := lp - Vector3(0, .085, 0)
				var ex := lb * Vector3(.19, 0, 0); var ez := lb * Vector3(0, 0, 1.0)
				k.quad(gl, gy - ex - ez, gy + ex - ez, gy + ex + ez, gy - ex + ez, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
				_lamp(lp - Vector3(0, .7, 0), c, 1.15, W * .75 + 4.5)
			if bas == bas: pass
		add_child(k.build(false))
	else:
		_lamp(Vector3(x + 2.0, 4.6, z + d * .55), c, 1.3, 13); _lamp(Vector3(x + w - 2.0, 4.6, z + d * .3), Color("#ffcf94"), 1.15, 12); _lamp(Vector3(x + w * .5, 4.2, z + d - 1.5), Color("#ff8f6a"), 1.1, 8)
	_props(r)

func _lamp(p: Vector3, c: Color, e: float, rad: float) -> void:
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = rad; l.omni_attenuation = 1.1; add_child(l)

func _solid(p: Vector3, s: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 3; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; c.shape = x; b.add_child(c); b.position = p + Vector3(0, s.y / 2, 0); b.rotation.y = yaw; add_child(b)

func _at(p: Vector3, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), p)

func _props(r: Dictionary) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var k := MeshKit.new()
	match r.props:
		"yard":
			for q: Array in [[x + 1.9, z + 5.5, 0.0, "#7a2f2a"], [x + w - 1.9, z + 12.4, 0.0, "#2c4d63"]]:
				k = MeshKit.new(); container(k, Vector3(q[0], 0, q[1]), q[2], q[3]); _solid(Vector3(q[0], 0, q[1]), Vector3(2.5, 2.6, 6.1)); _thing(k, Vector3(q[0], 0, q[1]), 1.5)
			k = MeshKit.new()
			container(k, Vector3(x + 1.9, 2.62, z + 5.9), .05, "#4a5a3a"); _thing(k, Vector3(x + 1.9, 0, z + 5.9), 1.5); k = MeshKit.new()
			for q: Array in [[x + .55, z + 14.6], [x + w - .55, z + 2.4]]:
				k.lathe("steel", _at(Vector3(q[0], 0, q[1])), [Vector2(.32, 0), Vector2(.32, .3), Vector2(.12, .5), Vector2(.09, 5.4), Vector2(.0, 5.5)], 12)
				k.cbox("steel", _at(Vector3(q[0], 5.5, q[1])), Vector3(1.3, .5, .3), .08); k.cbox("glow:#fff0cf", _at(Vector3(q[0], 5.46, q[1])), Vector3(1.1, .34, .34), .06); _solid(Vector3(q[0], 0, q[1]), Vector3(.5, 5, .5)); _thing(k, Vector3(q[0], 0, q[1]), .3); k = MeshKit.new()
		"generator":
			for q: Array in [[x + 3.0, z + 3.2], [x + 3.0, z + d - 3.2], [x + w - 3.0, z + 2.6]]:
				var c := Vector3(q[0], 0, q[1])
				k.lathe("steel", _at(c), [Vector2(1.35, 0), Vector2(1.35, .25), Vector2(1.2, .35), Vector2(1.2, .5), Vector2(1.0, .62), Vector2(1.0, 1.0), Vector2(1.12, 1.05), Vector2(1.12, 1.2), Vector2(1.0, 1.25), Vector2(1.0, 1.65), Vector2(1.12, 1.7), Vector2(1.12, 1.85), Vector2(1.0, 1.9), Vector2(1.0, 2.35), Vector2(.7, 2.75), Vector2(.35, 2.85), Vector2(.35, 5.2)], 24, 4)
				k.lathe("glow:#ff9a3c", _at(c), [Vector2(1.015, 1.36), Vector2(1.015, 1.54)], 24); _solid(c, Vector3(2.2, 3, 2.2))
				k.pipe("steel", [c + Vector3(0, .45, 1.1), c + Vector3(0, .45, 1.8), c + Vector3(0, .02, 1.8)], .1); _thing(k, c, 1.25); k = MeshKit.new()
		"store":
			for q: Array in [[x + 1.4, z + 5.2, 0], [x + 1.4, z + 14.8, 0], [x + w - 1.4, z + 9.4, 0]]: rack(k, Vector3(q[0], 0, q[1])); _solid(Vector3(q[0], 0, q[1]), Vector3(1.3, 3.2, 4.2)); _thing(k, Vector3(q[0], 0, q[1]), 1.7); k = MeshKit.new()
		"lab":
			for i in 4:
				for sx: float in [x + 1.5, x + w - 1.5]:
					var c := Vector3(sx, 0, z + 2.6 + i * 3.6); tank(k, c); _solid(c, Vector3(1.3, 3, 1.3)); _thing(k, c, .7); k = MeshKit.new()
			console(k, _at(Vector3(x + 5.0, 0, z + d - .75), PI), 3.0); console(k, _at(Vector3(x + w - 5.0, 0, z + d - .75), PI), 3.0)
		"pillars":
			for i in 5:
				for sx: float in [x + 1.15, x + w - 1.15]:
					var c := Vector3(sx, 0, z + 3.0 + i * 4.5)
					k.lathe("steel", _at(c, PI / 8), [Vector2(.62, 0), Vector2(.62, .3), Vector2(.44, .55), Vector2(.4, 3.6), Vector2(.7, 4.4), Vector2(.7, 5.2)], 8, 2); k.lathe("glow:#8fb4ff", _at(c, PI / 8), [Vector2(.455, .7), Vector2(.452, .82)], 8); _solid(c, Vector3(.8, 4, .8)); _thing(k, c, .62); k = MeshKit.new()
		"arena":
			for q: Array in [[x + 2.2, z + 2.2], [x + w - 2.2, z + 2.2], [x + 2.2, z + d - 2.2], [x + w - 2.2, z + d - 2.2]]:
				var c := Vector3(q[0], 0, q[1])
				k.lathe("steel", _at(c, PI / 6), [Vector2(1.5, 0), Vector2(1.5, .4), Vector2(1.05, .9), Vector2(.8, 3.4), Vector2(1.5, 4.6), Vector2(1.5, 5.2)], 6, 3); k.lathe("glow:#ff4a2a", _at(c, PI / 6), [Vector2(1.0, 1.35), Vector2(.985, 1.5)], 6); _solid(c, Vector3(2.0, 4, 2.0)); _thing(k, c, 1.35); k = MeshKit.new()
			var mid := Vector3(x + w / 2, .012, z + d / 2)
			for q: Array in [[4.6, 4.75, "hazard"], [2.2, 2.3, "glow:#7a1f12"]]:
				for s in 48:
					var a0 := TAU * s / 48; var a1 := TAU * (s + 1) / 48; var P := func(rr: float, a: float) -> Vector3: return mid + Vector3(cos(a) * rr, 0, sin(a) * rr)
					k.quad(q[2], P.call(q[0], a0), P.call(q[0], a1), P.call(q[1], a1), P.call(q[1], a0), Vector2(s * .3, 0), Vector2(s * .3 + .3, 0), Vector2(s * .3 + .3, .1), Vector2(s * .3, .1))
			console(k, _at(Vector3(x + w / 2, 0, z + d - .8), PI), 5.0); _lamp(Vector3(x + w / 2, 2.2, z + d - 2.0), Color("#ff5a38"), 2.0, 9)
		"alarm": _lamp(Vector3(x + w / 2, 3.4, z + d * .5), Color("#ff3a28"), 1.6, 8)
	if k.parts.size(): add_child(k.build(true))

func container(k: MeshKit, p: Vector3, yaw: float, col: String) -> void:
	var X := _at(p, yaw); var m := "col:" + col
	# corrugated sides: one zig-zag outline, pushed upward
	for s: float in [-1.0, 1.0]:
		var pts: Array = []; var n := 14
		for i in n:
			var z0 := -2.9 + 5.8 * i / n; var st := 5.8 / n
			pts += [Vector2(z0, 1.12), Vector2(z0 + st * .25, 1.17), Vector2(z0 + st * .5, 1.17), Vector2(z0 + st * .75, 1.12)]
		pts.append(Vector2(2.9, 1.12))
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
			var q := [X * Vector3(s * a.y, .15, a.x), X * Vector3(s * b.y, .15, b.x), X * Vector3(s * b.y, 2.45, b.x), X * Vector3(s * a.y, 2.45, a.x)]
			if s > 0: q = [q[1], q[0], q[3], q[2]]
			k.quad(m, q[0], q[1], q[2], q[3], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	k.cbox(m, X * _at(Vector3(0, 1.3, 0)), Vector3(2.2, 2.3, 5.85), .03)
	for sx: float in [-1.15, 1.15]:
		for sz: float in [-2.95, 2.95]: k.cbox("steel", X * _at(Vector3(sx, 1.3, sz)), Vector3(.18, 2.6, .18), .03)
		for y: float in [.09, 2.52]: k.cbox("steel", X * _at(Vector3(sx, y, 0)), Vector3(.16, .16, 5.9), .03)
	for sz: float in [-2.95, 2.95]:
		for y: float in [.09, 2.52]: k.cbox("steel", X * _at(Vector3(0, y, sz)), Vector3(2.3, .16, .16), .03)
		for bx: float in [-.55, -.2, .2, .55]: k.pipe("steel", [X * Vector3(bx, .2, sz * 1.02), X * Vector3(bx, 2.4, sz * 1.02)], .025, 6)

func rack(k: MeshKit, p: Vector3) -> void:
	for sx: float in [-.55, .55]:
		for sz: float in [-2.0, 0.0, 2.0]: k.prism("hazard" if sz != 0.0 else "steel", Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), p + Vector3(sx, 0, sz)), [Vector2(-.05, -.05), Vector2(.05, -.05), Vector2(.05, .05), Vector2(-.05, .05), Vector2(-.05, -.05)], 3.2, false)
	for y: float in [.45, 1.55, 2.6]:
		k.cbox("steel", _at(p + Vector3(0, y, 0)), Vector3(1.2, .08, 4.1), .02)
		for i in 3: k.cbox("crate" if i % 2 == 0 else "col:#6b5a3a", _at(p + Vector3(randf_range(-.08, .08), y + .42, -1.35 + i * 1.35), randf_range(-.12, .12)), Vector3(.85, .74, .95), .05, 1.0)

func tank(k: MeshKit, c: Vector3) -> void:
	k.lathe("steel", _at(c), [Vector2(.68, 0), Vector2(.68, .3), Vector2(.55, .42), Vector2(.55, .55), Vector2(.46, .55)], 20, 3)
	k.lathe("glow:#2fae96", _at(c), [Vector2(.42, .55), Vector2(.42, 2.3)], 20)
	k.lathe("steel", _at(c), [Vector2(.46, 2.3), Vector2(.55, 2.3), Vector2(.55, 2.5), Vector2(.7, 2.65), Vector2(.7, 2.9), Vector2(.3, 3.05), Vector2(.12, 3.1), Vector2(.12, 5.2)], 20, 3)
	for i in 3: var a := TAU * i / 3.0 + .5; k.pipe("steel", [c + Vector3(cos(a) * .5, .5, sin(a) * .5), c + Vector3(cos(a) * .5, 2.4, sin(a) * .5)], .03, 6)

func console(k: MeshKit, X: Transform3D, L: float) -> void:
	# side outline of a control desk, pushed sideways
	var B := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(L / 2, 0, 0))
	k.prism("steel", X * B, [Vector2(.45, 0), Vector2(.36, .12), Vector2(.36, .72), Vector2(.52, .84), Vector2(.5, .9), Vector2(.0, 1.02), Vector2(-.08, 1.72), Vector2(-.22, 1.76), Vector2(-.3, 0), Vector2(.45, 0)], L)
	var n := int(L / .8)
	for i in n:
		var x := -L / 2 + (i + .5) * L / n; var u := (i % 3) / 3.0
		k.quad("screen", X * Vector3(x - .3, 1.1, .0), X * Vector3(x + .3, 1.1, .0), X * Vector3(x + .3, 1.62, -.062), X * Vector3(x - .3, 1.62, -.062), Vector2(u, 1), Vector2(u + .3333, 1), Vector2(u + .3333, 0), Vector2(u, 0))
	var o := X * Vector3.ZERO; _solid(o, Vector3(L, 1.7, .8), X.basis.get_euler().y)

# ------------------------------------------------------------------ doors
func _door(o: Dictionary) -> void:
	var g := Gate.new(); g.position = Vector3(o.at[0], 0, o.at[1]); g.rotation.y = deg_to_rad(o.yaw); add_child(g); g.setup(o.w, H); gates[o.gate] = g; _things.append([g, Vector2(o.at[0], o.at[1]), float(o.w) * .5])

func add_crate(p: Vector3) -> void:
	var c := Crate.new(); c.position = p; add_child(c)

class Gate extends Node3D:
	var slab: Node3D; var body: StaticBody3D; var lamp: MeshInstance3D; var is_open := false
	func setup(w: float, h: float) -> void:
		var k := MeshKit.new(); var hw := w / 2
		# frame: a cut-corner arch outline swept through the wall thickness
		var arch := [Vector2(-hw + .1, 0), Vector2(-hw + .1, 2.5), Vector2(-hw + .5, 2.95), Vector2(hw - .5, 2.95), Vector2(hw - .1, 2.5), Vector2(hw - .1, 0)]
		var outer := [Vector2(-hw - .45, 0), Vector2(-hw - .45, 2.75), Vector2(-hw + .1, 3.4), Vector2(hw - .1, 3.4), Vector2(hw + .45, 2.75), Vector2(hw + .45, 0)]
		for s: float in [-1.0, 1.0]:
			var z := s * .92
			for i in 5:
				var q := [Vector3(arch[i].x, arch[i].y, z), Vector3(arch[i + 1].x, arch[i + 1].y, z), Vector3(outer[i + 1].x, outer[i + 1].y, z), Vector3(outer[i].x, outer[i].y, z)]
				if s > 0: q.reverse()
				k.flat_quad("hazard" if i in [0, 4] else "steel", q[0], q[1], q[2], q[3], .5)
			# wall over the door
			var t := [Vector3(-hw - .5, 3.4, s * .7), Vector3(hw + .5, 3.4, s * .7), Vector3(hw + .5, h, s * .7), Vector3(-hw - .5, h, s * .7)]
			if s < 0: t = [t[1], t[0], t[3], t[2]]
			k.flat_quad("upper", t[0], t[1], t[2], t[3], .3)
			var u := [Vector3(-hw - .3, 3.4, s * .92), Vector3(hw + .3, 3.4, s * .92), Vector3(hw + .3, 3.4, s * .7), Vector3(-hw - .3, 3.4, s * .7)]
			if s < 0: u.reverse()
			k.flat_quad("steel", u[0], u[1], u[2], u[3])
		for i in 5: k.flat_quad("steel", Vector3(arch[i].x, arch[i].y, -.92), Vector3(arch[i].x, arch[i].y, .92), Vector3(arch[i + 1].x, arch[i + 1].y, .92), Vector3(arch[i + 1].x, arch[i + 1].y, -.92), .5)
		k.quad("floor", Vector3(-hw, .004, .72), Vector3(hw, .004, .72), Vector3(hw, .004, -.72), Vector3(-hw, .004, -.72), Vector2(0, .36), Vector2(w * .25, .36), Vector2(w * .25, 0), Vector2.ZERO)
		add_child(k.build(false))
		slab = Node3D.new(); add_child(slab); var d := MeshKit.new()
		# shutter: a ribbed outline from floor to top
		var pr: Array = []; var y := .0
		while y < 2.9: pr += [Vector2(.06, y), Vector2(.12, y + .06), Vector2(.12, y + .3), Vector2(.06, y + .36)]; y += .42
		for s: float in [-1.0, 1.0]:
			for i in pr.size() - 1:
				var a: Vector2 = pr[i]; var b: Vector2 = pr[i + 1]
				var q := [Vector3(-hw + .1, a.y, a.x * s), Vector3(hw - .1, a.y, a.x * s), Vector3(hw - .1, b.y, b.x * s), Vector3(-hw + .1, b.y, b.x * s)]
				if s < 0: q = [q[1], q[0], q[3], q[2]]
				d.flat_quad("hazard" if i < 3 else "steel", q[0], q[1], q[2], q[3], .4)
		slab.add_child(d.build(false))
		body = StaticBody3D.new(); body.collision_layer = 1; var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(w, 4, .5); c.shape = bx; c.position.y = 2; body.add_child(c); add_child(body)
		lamp = MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.2, .1); lamp.mesh = qm; lamp.position = Vector3(0, 3.17, -.93); lamp.rotation.y = PI; add_child(lamp); _color("#ff4030")
	func _color(c: String) -> void: lamp.material_override = MeshKit.mat("glow:" + c)
	func open() -> void:
		if is_open: return
		is_open = true; body.collision_layer = 0; _color("#4dffb0"); Sfx.play("wall", global_position)
		create_tween().tween_property(slab, "position:y", 2.9, .9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	func close() -> void:
		if not is_open: return
		is_open = false; body.collision_layer = 1; _color("#ff4030"); Sfx.play("wall", global_position)
		create_tween().tween_property(slab, "position:y", 0.0, .35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

class Crate extends StaticBody3D:
	var broken := false
	func _ready() -> void:
		add_to_group("crates"); collision_layer = 1; rotation.y = randf_range(-.4, .4)
		var k := MeshKit.new(); k.cbox("crate", Transform3D(Basis(), Vector3(0, .42, 0)), Vector3(.84, .84, .84), .05, 1.19); add_child(k.build(true))
		var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(.84, 1.4, .84); c.shape = b; c.position.y = .7; add_child(c)
	func smash() -> void: broken = true; queue_free()
