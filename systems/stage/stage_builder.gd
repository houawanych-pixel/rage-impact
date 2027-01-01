class_name StageBuilder extends Node3D
## Builds a whole Force stage from a floor plan (data/stages/*.json).
## Rooms and doorways are merged into one clean outline, then a wall section is swept along it with mitred corners.

const H := 5.2
const T := .5
var data := {}
var outline: PackedVector2Array  # the walls, seen from above
var gates := {}                 # room id -> Gate
var _walls: Array = []          # [node, point, inward normal] hidden when the camera is behind them
var rooms := {}
var zones := {}                 # room id -> Node3D holding everything drawn for it
var train_want := 0.0           # speed the train is heading for, m/s
var train_speed := 0.0
var train_go := 0.0
var _pass: Node3D               # train rushing through the far track
var _back: Node3D              # city or mountains, always the same distance away
var _env: Environment
var _rain: CPUParticles3D
var _things: Array = []         # [node, centre, radius] hidden while they block the view

func build(d: Dictionary) -> void:
	data = d
	_world()
	var polys: Array = []
	for r: Dictionary in d.rooms:
		zones[r.id] = Node3D.new(); add_child(zones[r.id]); rooms[r.id] = r; polys.append(_rect(r.rect[0], r.rect[1], r.rect[2], r.rect[3]))
	for o: Dictionary in d.doors:
		var c := Vector2(o.at[0], o.at[1]); var w: float = o.w
		polys.append(_rect(c.x - w / 2, c.y - .7, w, 1.4) if int(o.yaw) == 0 else _rect(c.x - .7, c.y - w / 2, 1.4, w))
	outline = polys.pop_front(); MeshKit.flat()
	var guard := 0
	while polys.size() and guard < 400:
		guard += 1
		var p: PackedVector2Array = polys.pop_front(); var m := Geometry2D.merge_polygons(outline, p)
		var solid := m.filter(func(q: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(q))
		if solid.size() == 1: outline = solid[0]
		else: polys.append(p)
	_walls_from(_mark(outline))
	for r: Dictionary in d.rooms: MeshKit.stand(r); _room(r)
	MeshKit.flat()
	for r: Dictionary in d.rooms: _stairs(r)
	for o: Dictionary in d.doors: _door(o)
	if d.has("air") or d.get("rain", false): _make_rain(d.get("air", "rain"))
	if d.has("backdrop"): _back = Storms.backdrop(d.backdrop) if d.backdrop in ["sea", "icepeaks"] else Places.backdrop(d.backdrop); add_child(_back)
	for c: Array in d.get("crates", []): add_break("crate", Vector3(c[0], 0, c[1]), randf_range(-.4, .4))
	for c: Array in d.get("breaks", []): add_break(c[0], Vector3(c[1], 0, c[2]), deg_to_rad(c[3]) if c.size() > 3 else 0.0)

## Height of the floor. Fights are worked out on a flat plan; this only lifts what is drawn (fighters, camera, sparks).
func ground(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	for r: Dictionary in data.rooms:
		if q.x >= r.rect[0] and q.y >= r.rect[1] and q.x <= r.rect[0] + r.rect[2] and q.y <= r.rect[1] + r.rect[3]: return floor_of(r, p)
	for o: Dictionary in data.doors:      # a doorway belongs to the room before it, so a window with a drop behind it falls at the far edge
		if q.distance_to(Vector2(o.at[0], o.at[1])) < float(o.w) and rooms.has(o.gate): return floor_of(rooms[o.gate], p)
	return floor_of(_near(q), p)
static func floor_of(r: Dictionary, p: Vector3) -> float:
	return MeshKit.height(r.rise, p.x if r.get("rise_axis", "z") == "x" else p.z) if r.has("rise") else float(r.get("y", 0.0))

## Extra corners where a ramp starts or ends, so every stretch of wall is either level or one straight slope.
func _mark(o: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in o.size():
		var a := o[i]; var b := o[(i + 1) % o.size()]; var cut: Array = []; out.append(a)
		for r: Dictionary in data.rooms:
			if not r.has("rise"): continue
			var ax := 0 if r.get("rise_axis", "z") == "x" else 1; var m := a.lerp(b, .5)
			if absf(b[ax] - a[ax]) < .5 or _near(m).id != r.id: continue
			for q: Array in r.rise:
				var t := (float(q[0]) - a[ax]) / (b[ax] - a[ax])
				if t * a.distance_to(b) > .4 and (1.0 - t) * a.distance_to(b) > .4: cut.append(t)
		cut.sort()
		for t: float in cut: out.append(a.lerp(b, t))
	return out

## Where to cut a floor along one side: every 8 m and at each change of slope.
static func _cuts_of(a: float, l: float, r: Dictionary, axis: String) -> Array:
	var c: Array = []; var n := ceili(l / 8.0)
	for i in n + 1: c.append(a + l * i / n)
	if r.has("rise") and r.get("rise_axis", "z") == axis:
		for q: Array in r.rise: if float(q[0]) > a + .05 and float(q[0]) < a + l - .05: c.append(float(q[0]))
	c.sort(); return c
static func _on_stairs(r: Dictionary, a: float, b: float) -> bool:
	if r.has("rise"):
		for i in range(1, r.rise.size()): if r.rise[i].size() > 2 and a >= float(r.rise[i - 1][0]) - .01 and b <= float(r.rise[i][0]) + .01: return true
	return false

## Real steps wherever a slope is marked as stairs.
func _stairs(r: Dictionary) -> void:
	if not r.has("rise"): return
	var X := Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO) if r.get("rise_axis", "z") == "x" else Transform3D.IDENTITY; var ax: bool = r.get("rise_axis", "z") == "x"
	var x0: float = -(r.rect[1] + r.rect[3]) if ax else float(r.rect[0]); var x1: float = -float(r.rect[1]) if ax else float(r.rect[0]) + r.rect[2]; var m: String = r.get("stairs", r.get("floor", "floor"))
	for i in range(1, r.rise.size()):
		if r.rise[i].size() < 3: continue
		var a: Array = r.rise[i - 1]; var b: Array = r.rise[i]; var dh := float(b[1]) - float(a[1]); var n := maxi(1, roundi(absf(dh) / .17)); var g := (float(b[0]) - float(a[0])) / n; var k := MeshKit.new(); var last: float = a[1]
		for j in n + 1:
			var z := float(a[0]) + g * j; var y: float = float(a[1]) + dh * (j + .5) / n if j < n else float(b[1]); var lo := minf(y, last); var hi := maxf(y, last)
			var L := x0 if y < last else x1; var R := x1 if y < last else x0      # the riser faces whoever is below
			k.quad(m, X * Vector3(L, lo, z), X * Vector3(R, lo, z), X * Vector3(R, hi, z), X * Vector3(L, hi, z), Vector2(L, lo) * .5, Vector2(R, lo) * .5, Vector2(R, hi) * .5, Vector2(L, hi) * .5)
			if j < n:
				k.quad(m, X * Vector3(x0, y, z + g), X * Vector3(x1, y, z + g), X * Vector3(x1, y, z), X * Vector3(x0, y, z), Vector2(x0, z + g) * .5, Vector2(x1, z + g) * .5, Vector2(x1, z) * .5, Vector2(x0, z) * .5)
				var e := z + .02 if dh > 0 else z + g - .07; k.quad(r.get("nose", "steel"), X * Vector3(x0, y + .006, e + .05), X * Vector3(x1, y + .006, e + .05), X * Vector3(x1, y + .006, e), X * Vector3(x0, y + .006, e), Vector2(0, .05), Vector2(6, .05), Vector2(6, 0), Vector2.ZERO)
			last = y
		zones[r.id].add_child(k.build(false))

func _rect(x: float, z: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, z), Vector2(x + w, z), Vector2(x + w, z + h), Vector2(x, z + h)])

func room_at(p: Vector3) -> Dictionary:
	for r: Dictionary in data.rooms:
		if Rect2(r.rect[0], r.rect[1], r.rect[2], r.rect[3]).has_point(Vector2(p.x, p.z)): return r
	return {}

## The way on foot between two places: straight there in the same room, otherwise the middle of the next doorway.
func route(from: Vector3, to: Vector3) -> Vector3:
	var a: String = room_at(from).get("id", ""); var b: String = room_at(to).get("id", "")
	if a == "" or a == b: return to
	var ids: Array = data.rooms.map(func(r: Dictionary) -> String: return r.id); var i := ids.find(a); var j := ids.find(b) if b != "" else -1
	var best := to; var bd := 1e9
	for o: Dictionary in data.doors:
		var g := ids.find(o.gate); var p := Vector3(o.at[0], 0, o.at[1])
		if (j >= 0 and g == (i if j > i else i - 1)) or (j < 0 and g in [i, i - 1]):
			var d := p.distance_to(to); var on := p - from; on.y = 0
			if d < bd: bd = d; best = p + (on.normalized() * .9 if on.length() < 1.2 else Vector3.ZERO)
	return best

func inside(p: Vector3) -> bool: return Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), outline)
## Nobody ends up outside the walls, whatever threw them.
func hold(p: Vector3) -> Vector3:
	if not room_at(p).is_empty(): return p
	for o: Dictionary in data.doors:
		var d := Vector2(p.x - o.at[0], p.z - o.at[1]); if int(o.yaw) != 0: d = Vector2(d.y, d.x)
		if absf(d.x) < float(o.w) / 2 + .1 and absf(d.y) < 1.0: return p
	var r: Array = _near(Vector2(p.x, p.z)).rect; return Vector3(clampf(p.x, r[0] + .5, r[0] + r[2] - .5), p.y, clampf(p.z, r[1] + .5, r[1] + r[3] - .5))

## Highest the camera may go here.
func roof(p: Vector3) -> float:
	var r := _near(Vector2(p.x, p.z)); return 99.0 if r.get("sky", false) else _h(r)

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
	var th: Dictionary = data.get("theme", {})
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(th.get("sky", "#070b16")); sm.sky_horizon_color = Color(th.get("horizon", "#27344f")); sm.ground_bottom_color = Color("#05070c"); sm.ground_horizon_color = Color(th.get("horizon", "#27344f")); sm.sun_angle_max = 2; sm.sky_curve = .12
	sky.sky_material = sm; e.sky = sky; e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(th.get("ambient", "#a9bcd6")); e.ambient_light_energy = th.get("ambient_power", .58)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.12
	e.fog_enabled = true; e.fog_light_color = Color(th.get("fog", "#1a2230")); e.fog_density = th.get("fog_density", .012); e.fog_sky_affect = .2
	we.environment = e; add_child(we); _env = e; e.background_color = Color("#040508")
	var sun := DirectionalLight3D.new(); var sa: Array = th.get("sun_angle", [-62, 38]); sun.rotation_degrees = Vector3(sa[0], sa[1], 0); sun.light_color = Color(th.get("sun", "#dfe8ff")); sun.light_energy = th.get("sun_power", .62)
	sun.shadow_enabled = Game.settings.shadows; sun.directional_shadow_max_distance = 18; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.shadow_opacity = .8; add_child(sun)
	# floor to stand on
	var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); b.add_child(cs); add_child(b)

# ------------------------------------------------------------------ walls
func _walls_from(o: PackedVector2Array) -> void:
	var n := o.size(); var inn: Array[Vector2] = []
	for i in n:
		var d := (o[(i + 1) % n] - o[i]).normalized(); inn.append(Vector2(-d.y, d.x))   # counter-clockwise in x/z: inside is here
	outline = o
	var bodies := StaticBody3D.new(); bodies.collision_layer = 1 | ForceCamera.WALL; add_child(bodies)
	for i in n:
		var a := o[i]; var b := o[(i + 1) % n]; var nn := inn[i]; var L := a.distance_to(b)
		var ma := _miter(inn[(i - 1 + n) % n], nn); var mb := _miter(nn, inn[(i + 1) % n])
		var k := MeshKit.new()
		var room := _near(a.lerp(b, .5) + nn * .3); var style: String = room.get("wall", ""); var side_key := ("x+" if nn.x < -.5 else "x-") if absf(nn.x) > .5 else ("z+" if nn.y < -.5 else "z-")
		style = room.get("sides", {}).get(side_key, style)
		var sky: bool = _sky(a.lerp(b, .5) + nn * .5); MeshKit.stand(room)
		var top := 4.2 if sky else _h(room)
		# wall section: [distance into the room, height, material of the band above]
		var sec := [[.10, 0.0, "steel"], [.10, .32, "steel"], [.0, .42, "wall"], [.0, 2.78, "steel"], [.14, 2.9, "steel"], [.14, 3.1, "steel"], [.02, 3.22, "upper"], [.02, top - .45, "steel"], [.24, top - .3, "steel"], [.24, top, "steel"]]
		if sky: sec.append([.0, top + .02, "steel"])
		if style != "": sec = _section(style, top)
		var p := func(off: float, h: float, end: bool) -> Vector3:
			var q: Vector2 = (b + mb * off) if end else (a + ma * off)
			return Vector3(q.x, h, q.y)
		var u0 := a.dot((b - a).normalized()) * .25
		for s in sec.size() - 1:
			var lo: Array = sec[s]; var hi: Array = sec[s + 1]
			var v0: float = 1.0 - (lo[1] - .42) / 2.36 if lo[2] == "wall" else -float(lo[1]) * .5; var v1: float = 1.0 - (hi[1] - .42) / 2.36 if lo[2] == "wall" else -float(hi[1]) * .5
			var us := .42 if lo[2] == "wall" else .25
			if style != "": us = .4; v0 = -float(lo[1]) * .4; v1 = -float(hi[1]) * .4
			var ua := a.dot((b - a).normalized()) * us; var ub := ua + L * us
			# seen from inside, a is on the left when walking counter-clockwise -> order b,a
			k.quad(lo[2], p.call(lo[0], lo[1], false), p.call(lo[0], lo[1], true), p.call(hi[0], hi[1], true), p.call(hi[0], hi[1], false), Vector2(ua, v0), Vector2(ub, v0), Vector2(ub, v1), Vector2(ua, v1))
		var dir := Vector3(b.x - a.x, 0, b.y - a.y).normalized(); var n3 := Vector3(nn.x, 0, nn.y); var a3 := Vector3(a.x, 0, a.y)
		if style != "": _dress(k, style, a3, dir, n3, L, top)
		elif L > 5.0:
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
		var mi := k.build(false); zones[room.id].add_child(mi); _walls.append([mi, Vector3(a.x, 0, a.y), n3, a, b])
		var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(L + .2, 6, 1.0); cs.shape = bx
		cs.transform = Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), (a3 + a3 + dir * L) / 2 - n3 * .38 + Vector3(0, 3, 0)); bodies.add_child(cs)
	MeshKit.flat()

func _h(r: Dictionary) -> float: return r.get("h", H)

func _near(p: Vector2) -> Dictionary:
	var best := 1e9; var out: Dictionary = data.rooms[0]
	for r: Dictionary in data.rooms:
		var q := Vector2(clampf(p.x, r.rect[0], r.rect[0] + r.rect[2]), clampf(p.y, r.rect[1], r.rect[1] + r.rect[3])).distance_to(p)
		if q < best: best = q; out = r
	return out

## Wall outlines for the other places: [distance into the room, height, material of the band above].
func _section(style: String, top: float) -> Array:
	match style:
		"street": return [[.14, 0.0, "concrete"], [.14, .5, "concrete"], [.0, .6, "brick"], [.0, 2.9, "concrete"], [.16, 3.0, "concrete"], [.16, 3.25, "concrete"], [.0, 3.35, "brick"], [.0, 7.2, "concrete"], [.3, 7.4, "concrete"], [.3, 7.8, "concrete"]]
		"station": return [[.08, 0.0, "concrete"], [.08, .28, "concrete"], [.0, .34, "tile"], [.0, 2.3, "band"], [.0, 2.72, "tile"], [.0, top - 1.1, "concrete"], [.1, top - .98, "concrete"], [.14, top - .7, "concrete"], [.34, top - .32, "concrete"], [.72, top - .08, "concrete"], [1.1, top, "concrete"]]
		"trainside": return [[.0, 0.0, "col:#0a0c10"], [-.05, .12, "trainmetal"], [.0, .5, "trainmetal"], [.02, 1.05, "carwin"], [.02, 2.0, "trainmetal"], [.0, 2.12, "col:#8c1f1a"], [.0, 2.42, "trainmetal"], [-.05, 2.7, "trainmetal"], [-.4, 3.05, "trainmetal"], [-.9, 3.15, "col:#0a0c10"], [-.9, top, "concrete"], [.0, top, "concrete"]]
		"car": return [[.06, 0.0, "rubber"], [.06, .14, "trainmetal"], [.0, .2, "trainmetal"], [.0, .98, "tunnel"], [.0, 1.98, "trainmetal"], [.02, 2.1, "col:#d9cfb8"], [.1, 2.34, "col:#d9cfb8"], [.3, 2.58, "trainmetal"], [.62, top, "trainmetal"]]
		"depot": return [[.12, 0.0, "concrete"], [.12, 1.1, "hazard"], [.12, 1.24, "concrete"], [.0, 1.32, "brick"], [.0, 3.9, "steel"], [.12, 4.0, "steel"], [.12, 4.25, "trainmetal"], [.02, 4.35, "trainmetal"], [.02, top, "steel"]]
		"none": return []
	var st := Storms.section(style, top); return st if st.size() else Places.section(style, top)

## What stands on or in front of a wall of that kind.
func _dress(k: MeshKit, style: String, a: Vector3, dir: Vector3, n: Vector3, L: float, top: float) -> void:
	var yaw := atan2(n.x, n.z); Places.dress(k, style, a, dir, n, L, top); Storms.dress(k, style, a, dir, n, L, top)
	match style:
		"car":
			var c := int(L / 1.55)
			for i in c + 1: k.cbox("trainmetal", Transform3D(Basis(Vector3.UP, yaw), a + dir * clampf(i * L / maxi(c, 1), .1, L - .1) + n * .02 + Vector3(0, 1.48, 0)), Vector3(.16, 1.06, .07), .02)
			k.pipe("steel", [a + dir * .1 + n * .06 + Vector3(0, 1.32, 0), a + dir * (L - .1) + n * .06 + Vector3(0, 1.32, 0)], .015, 6)
		"trainside":
			for i in int(L / 1.55) + 1: k.cbox("trainmetal", Transform3D(Basis(Vector3.UP, yaw), a + dir * clampf(i * 1.55, .1, L - .1) + n * .02 + Vector3(0, 1.52, 0)), Vector3(.2, 1.0, .06), .02)
			for i in int(L / 5.2):
				for s: float in [-.33, .33]: k.cbox("trainmetal", Transform3D(Basis(Vector3.UP, yaw), a + dir * (2.4 + i * 5.2 + s) + n * .03 + Vector3(0, 1.25, 0)), Vector3(.62, 2.15, .05), .03); k.panel("carwin", Transform3D(Basis(Vector3.UP, yaw), a + dir * (2.4 + i * 5.2 + s) + n * .06 + Vector3(0, 1.1, 0)), .38, .9)
		"station":
			if L > 6.0:
				for i in int(L / 3.2): RailKit.poster(k, Transform3D(Basis(Vector3.UP, yaw), a + dir * (1.8 + i * 3.2) + n * .04 + Vector3(0, .48, 0)), (i * 3 + int(absf(a.x + a.z))) % 8)
				k.pipe("steel", [a + dir * .5 + n * .26 + Vector3(0, top - .82, 0), a + dir * (L - .5) + n * .26 + Vector3(0, top - .82, 0)], .06, 8); k.pipe("col:#8c1f1a", [a + dir * .5 + n * .22 + Vector3(0, top - 1.0, 0), a + dir * (L - .5) + n * .22 + Vector3(0, top - 1.0, 0)], .035, 6)
		"street":
			# upper windows, some lit
			for i in int(L / 2.0):
				var c := a + dir * (1.0 + i * 2.0); var X := Transform3D(Basis(Vector3.UP, yaw), c + n * .03 + Vector3(0, 4.1, 0)); var lit := (i * 7 + int(absf(a.z * 3 + a.x))) % 3 == 0
				k.panel("glow:#c98a4a" if lit else "col:#0d1420", X, .95, 1.7); k.cbox("concrete", X * Transform3D(Basis(), Vector3(0, -.08, .05)), Vector3(1.25, .14, .26), .03); k.cbox("steel", X * Transform3D(Basis(), Vector3(0, .85, .02)), Vector3(.95, .06, .05), .01); k.cbox("steel", X * Transform3D(Basis(), Vector3(0, .85, .02)), Vector3(.06, 1.7, .05), .01)
		"depot":
			for i in int(L / 4.0) + 1:
				var c := a + dir * clampf(i * 4.0, .3, L - .3) + n * .2
				k.prism("steel", Transform3D(Basis(n.cross(Vector3.UP), n, Vector3.UP), c), [Vector2(-.17, -.16), Vector2(-.17, -.1), Vector2(-.04, -.08), Vector2(-.04, .08), Vector2(-.17, .1), Vector2(-.17, .16), Vector2(.17, .16), Vector2(.17, .1), Vector2(.04, .08), Vector2(.04, -.08), Vector2(.17, -.1), Vector2(.17, -.16), Vector2(-.17, -.16)], top, false)
			for i in int(L / 4.0):      # high factory windows
				k.panel("glow:#33475c", Transform3D(Basis(Vector3.UP, yaw), a + dir * (2.0 + i * 4.0) + n * .05 + Vector3(0, 2.3, 0)), 2.6, 1.3)
				for j in 4: k.cbox("steel", Transform3D(Basis(Vector3.UP, yaw), a + dir * (.7 + j * .867 + i * 4.0) + n * .07 + Vector3(0, 2.95, 0)), Vector3(.07, 1.36, .05), .01)
				for y: float in [2.28, 2.95, 3.62]: k.cbox("steel", Transform3D(Basis(Vector3.UP, yaw), a + dir * (2.0 + i * 4.0) + n * .07 + Vector3(0, y, 0)), Vector3(2.7, .07, .05), .01)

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

## Does a wall stand between the camera and a fighter?
func _cuts(eye: Vector2, who: Vector2, w: Array) -> bool:
	return Geometry2D.segment_intersects_segment(eye, who, w[3], w[4]) != null

## Walls behind the camera and props between the camera and the player are not drawn.
func _process(dt: float) -> void:
	_motion(dt)
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var c := cam.global_position
	for w: Array in _walls: w[0].visible = (c - w[1]).dot(w[2]) > -.05
	var fc := cam as ForceCamera
	if fc == null or fc.battle == null or not is_instance_valid(fc.battle.player): return
	var me := Vector2(fc.battle.player.global_position.x, fc.battle.player.global_position.z); var eye := Vector2(c.x, c.z)
	for w: Array in _walls:      # a wall of the next room can still stand in the way
		if not w[0].visible: continue
		if _cuts(eye, me, w): w[0].visible = false; continue
		var tg := fc.battle.player.target
		if tg and is_instance_valid(tg) and not fc.battle.player.free_move and fc.battle.player.dist(tg) < 5.0 and _cuts(eye, Vector2(tg.global_position.x, tg.global_position.z), w): w[0].visible = false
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

## The moving train, the one rushing past the platform, and the rain.
func _motion(dt: float) -> void:
	if train_speed != train_want: train_speed = move_toward(train_speed, train_want, dt * (7.0 if train_want > train_speed else 9.0))
	if train_speed > 0.0: train_go = fposmod(train_go + train_speed * dt, 1760.0); MeshKit.mat("tunnel").set_shader_parameter("go", train_go)
	if _pass:
		_pass.position.z += dt * 26.0
		if _pass.position.z > 190.0: _pass.position.z = -170.0
	var fc := get_viewport().get_camera_3d() as ForceCamera
	if fc and data.has("zones"): fc.sway = train_speed / 22.0
	if _back:
		var q := fc.global_position if fc else Vector3.ZERO; _back.position = Vector3(q.x, 0, q.z)
	if _rain and fc: _rain.global_position = fc.global_position + Vector3(sin(fc.yaw), 0, cos(fc.yaw)) * _air[1] + Vector3(0, _air[2], 0)
	if fc == null or not data.has("zones") or fc.battle == null or not is_instance_valid(fc.battle.player): return
	var at: String = room_at(fc.battle.player.global_position).get("id", ""); if at == "": return
	# only the rooms that can be seen from here are drawn
	var see: Array = data.zones[at] if train_speed < .5 or not data.has("train_rooms") else data.train_rooms
	for z: String in zones: zones[z].visible = z in see
	var out: bool = at in data.get("rain_rooms", [])
	_env.background_mode = Environment.BG_SKY if out or _back else Environment.BG_COLOR
	if _rain: _rain.visible = out

const AIR := {      # what falls: [colour, how far ahead, how high, half size, how many, seconds, direction, spread, slowest, fastest, box, pull]
	"rain": ["#8ea6c4", 7.5, 4.5, Vector2(.006, .22), 320, .5, Vector3(.08, -1, 0), 1.0, 12.0, 14.0, Vector3(7, .5, 5.5), Vector3.ZERO],
	"snow": ["#f2f8ff", 5.5, 3.4, Vector2(.016, .016), 220, 4.2, Vector3(.55, -1, .15), 18.0, .9, 1.9, Vector3(7, 1.8, 5.5), Vector3(0, -.05, 0)],
	"petals": ["#ff9fb4", 6.0, 3.2, Vector2(.022, .017), 90, 5.0, Vector3(.7, -.55, .2), 25.0, .7, 1.4, Vector3(8, 1.6, 6), Vector3(0, -.08, 0)],
	"embers": ["#ffa040", 6.0, .2, Vector2(.014, .02), 60, 3.4, Vector3(.1, 1, .1), 30.0, .7, 1.8, Vector3(7, .4, 5), Vector3(0, .25, 0)]}
var _air: Array = AIR.rain

func _make_rain(kind: String) -> void:
	_air = AIR[kind]; var q: Vector2 = _air[3]; var col := Color(_air[0])
	_rain = CPUParticles3D.new(); var k := MeshKit.new(); k.quad("flat:" + _air[0], Vector3(-q.x, -q.y, 0), Vector3(q.x, -q.y, 0), Vector3(q.x, q.y, 0), Vector3(-q.x, q.y, 0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	var rm := k.build(false); _rain.mesh = rm.mesh; rm.free(); var m: StandardMaterial3D = MeshKit.mat("flat:" + _air[0]).duplicate(); m.albedo_color = col
	if kind == "rain": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = .3; m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_rain.material_override = m; _rain.amount = _air[4]; _rain.lifetime = _air[5]; _rain.preprocess = _air[5]; _rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _rain.emission_box_extents = _air[10]; _rain.direction = _air[6]; _rain.spread = _air[7]; _rain.gravity = _air[11]; _rain.initial_velocity_min = _air[8]; _rain.initial_velocity_max = _air[9]; _rain.local_coords = false
	if kind != "rain": _rain.angular_velocity_min = -160; _rain.angular_velocity_max = 160; _rain.angle_min = -180; _rain.angle_max = 180; _rain.scale_amount_min = .6; _rain.scale_amount_max = 1.3
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_rain)

func _zone_of(p: Vector3) -> Node3D: return zones[_near(Vector2(p.x, p.z)).id]

func _thing(k: MeshKit, c: Vector3, r: float) -> void:
	var m := k.build(true); _zone_of(c).add_child(m); _things.append([m, Vector2(c.x, c.z), r])

# ------------------------------------------------------------------ rooms
func _room(r: Dictionary) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]
	var nx := ceili(w / 8.0); var nz := ceili(d / 8.0); var zn: Node3D = zones[r.id]; var top := _h(r); var fm: String = r.get("floor", "floor"); var cm: String = r.get("ceiling", "upper")
	var cx := _cuts_of(x, w, r, "x"); var cz := _cuts_of(z, d, r, "z"); nx = cx.size() - 1; nz = cz.size() - 1; var ax: bool = r.get("rise_axis", "z") == "x"
	for i in nx:
		for j in nz:
			var k := MeshKit.new(); var x0: float = cx[i]; var x1: float = cx[i + 1]; var z0: float = cz[j]; var z1: float = cz[j + 1]
			if not _on_stairs(r, x0 if ax else z0, x1 if ax else z1):
				k.quad(fm, Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector2(x0, z1) * .25, Vector2(x1, z1) * .25, Vector2(x1, z0) * .25, Vector2(x0, z0) * .25)
			if not r.get("sky", false):
				k.quad(cm, Vector3(x0, top, z0), Vector3(x1, top, z0), Vector3(x1, top, z1), Vector3(x0, top, z1), Vector2(x0, z0) * .3, Vector2(x1, z0) * .3, Vector2(x1, z1) * .3, Vector2(x0, z1) * .3)
			zn.add_child(k.build(false))
	if r.get("wall", "") != "car" and r.get("skirt", not (r.has("rise") or r.has("y"))):      # the floor carries on under the walls, for when the camera looks in from outside
		var g: float = r.get("skirt_size", 5.0); var k := MeshKit.new(); var X0 := x - g; var X1 := x + w + (g if r.get("sides", {}).get("x+", "") != "none" else 0.0); var Z0 := z - g; var Z1 := z + d + g
		k.quad(fm, Vector3(X0, -.02, Z1), Vector3(X1, -.02, Z1), Vector3(X1, -.02, Z0), Vector3(X0, -.02, Z0), Vector2(X0, Z1) * .25, Vector2(X1, Z1) * .25, Vector2(X1, Z0) * .25, Vector2(X0, Z0) * .25); zn.add_child(k.build(false))
	var c := Color(r.light)
	var along_x := w > d; var L := maxf(w, d); var W := minf(w, d)
	if r.has("wall"): _fit(r, c)
	elif not r.get("sky", false):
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
		zn.add_child(k.build(false))
	else:
		_lamp(Vector3(x + 2.0, 4.6, z + d * .55), c, 1.3, 13); _lamp(Vector3(x + w - 2.0, 4.6, z + d * .3), Color("#ffcf94"), 1.15, 12); _lamp(Vector3(x + w * .5, 4.2, z + d - 1.5), Color("#ff8f6a"), 1.1, 8)
	_props(r)

## Ceiling beams and lights for the themed rooms.
func _fit(r: Dictionary, c: Color) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var top := _h(r); var k := MeshKit.new(); var zn: Node3D = zones[r.id]; var style: String = r.wall
	var lit := "glow:#" + c.lerp(Color.WHITE, .5).to_html(false)
	if style == "station":
		var n := maxi(1, roundi(d / 6.0)); var m := maxi(1, roundi(w / 9.0))
		for i in n:
			for j in m:
				var p := Vector3(x + w * (j + .5) / m, top - .16, z + d * (i + .5) / n)
				k.prism("trainmetal", Transform3D(Basis(), p + Vector3(0, 0, -1.6)), [Vector2(-.26, .16), Vector2(-.2, .0), Vector2(.2, .0), Vector2(.26, .16)], 3.2, false); k.quad(lit, p + Vector3(-.17, -.006, -1.55), p + Vector3(.17, -.006, -1.55), p + Vector3(.17, -.006, 1.55), p + Vector3(-.17, -.006, 1.55), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
				if (i + j) % 2 == 0 or n * m < 4: _lamp(p - Vector3(0, .8, 0), c, 1.2, 9.5)
			if i: k.prism("concrete", Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x + w, top - .3, z + d * i / n)), [Vector2(-.25, .3), Vector2(-.2, .0), Vector2(.2, .0), Vector2(.25, .3)], w, false)
	elif style == "car":
		for s: float in [-.75, .75]: k.quad(lit, Vector3(x + w / 2 + s - .12, top - .01, z + .4), Vector3(x + w / 2 + s + .12, top - .01, z + .4), Vector3(x + w / 2 + s + .12, top - .01, z + d - .4), Vector3(x + w / 2 + s - .12, top - .01, z + d - .4), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		for i in 3: _lamp(Vector3(x + w / 2, top - .5, z + d * (i + .5) / 3), c, 1.0, 6.5)
	elif style == "depot":
		var n := maxi(2, roundi(d / 5.0))
		for i in n + 1:      # roof trusses
			var zz := z + d * i / n
			for y: float in [top - .75, top - .08]: k.pipe("steel", [Vector3(x, y, zz), Vector3(x + w, y, zz)], .06, 6)
			var m := int(w / 1.6)
			for j in m: k.pipe("steel", [Vector3(x + w * j / m, top - (.75 if j % 2 else .08), zz), Vector3(x + w * (j + 1) / m, top - (.08 if j % 2 else .75), zz)], .035, 5)
		for i in n:
			for s: float in [.25, .75]:
				var p := Vector3(x + w * s, top - 1.35, z + d * (i + .5) / n)
				k.pipe("steel", [p + Vector3(0, .1, 0), p + Vector3(0, 1.3, 0)], .02, 5); k.lathe("steel", RailKit.at(p), [Vector2(.4, -.22), Vector2(.3, -.02), Vector2(.12, .1), Vector2(.05, .16)], 16); k.lathe(lit, RailKit.at(p - Vector3(0, .2, 0)), [Vector2(.0, -.06), Vector2(.2, -.02)], 12)
				if (i + int(s * 2)) % 2 == 0: _lamp(p - Vector3(0, .5, 0), c, 1.45, 11.5)
	elif style == "street":
		_lamp(Vector3(x + 2.5, 4.3, z + 5), Color("#ffcf94"), 1.5, 11); _lamp(Vector3(x + w - 2.5, 4.3, z + 11), Color("#ffcf94"), 1.5, 11); _lamp(Vector3(x + 1.6, 2.6, z + 11.5), Color("#ff6fc0"), 1.6, 7); _lamp(Vector3(x + w - 1.6, 2.6, z + 5), Color("#5fe6ff"), 1.4, 7); _lamp(Vector3(x + w / 2, 3.6, z + d - 1.5), Color("#ff6a4a"), 1.2, 6)
	elif style != "none": Places.fit(self, r, c)
	if k.parts.size(): zn.add_child(k.build(false))

func _lamp(p: Vector3, c: Color, e: float, rad: float) -> void:
	var l := OmniLight3D.new(); l.position = MeshKit.up(p); l.light_color = c; l.light_energy = e; l.omni_range = rad; l.omni_attenuation = 1.1; _zone_of(p).add_child(l)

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
		"", "pipes": pass
		_: _rail_props(r, k)
	if k.parts.size(): zones[r.id].add_child(k.build(true))

func _put(k: MeshKit, c: Vector3, size: Vector3, rad: float, yaw := 0.0) -> MeshKit: _solid(c, size, yaw); _thing(k, c, rad); return MeshKit.new()

func _rail_props(r: Dictionary, k: MeshKit) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var top := _h(r); var at := RailKit.at; var E := PI / 2
	Places.props(self, r, MeshKit.new()); Heights.props(self, r); Storms.props(self, r)
	match r.props:
		"street":
			RailKit.shop(k, at.call(Vector3(x + .16, 0, z + 11.4), E), 5.2, 5, "#e8a25a"); RailKit.shop(k, at.call(Vector3(x + w - .16, 0, z + 5.2), -E), 5.2, 6, "#4fb8d8"); RailKit.shop(k, at.call(Vector3(x + w - .16, 0, z + 12.6), -E), 4.6, 7, "#c9963a")
			RailKit.sign_box(k, at.call(Vector3(x + w / 2, 3.55, z + d - .35), PI), 0, 5.6)
			k.prism("col:#8c1f1a", at.call(Vector3(x + w / 2, 0, z + d - .1), PI) * RailKit.side(6.4), [Vector2(0, 3.5), Vector2(1.3, 3.3), Vector2(1.3, 3.15), Vector2(1.22, 3.15), Vector2(1.2, 3.24), Vector2(0, 3.42), Vector2(0, 3.5)], 6.4)
			for q: Array in [[x + .75, z + 5.0, E], [x + w - .75, z + 9.0, -E]]: RailKit.lamp_post(k, Vector3(q[0], 0, q[1]), q[2]); k = _put(k, Vector3(q[0], 0, q[1]), Vector3(.4, 4, .4), .3)
			for q: Array in [[x + .8, z + 7.4], [x + 1.55, z + 7.5], [x + w - .9, z + 16.0]]: RailKit.bin(k, Vector3(q[0], 0, q[1])); k = _put(k, Vector3(q[0], 0, q[1]), Vector3(.7, 1, .7), .45)
			# kerbs and lane marks
			for s: float in [1.75, w - 1.75]: k.prism("concrete", Transform3D(Basis(), Vector3(x + s, 0, z + .3)), [Vector2(-.12, 0), Vector2(-.1, .03), Vector2(.1, .03), Vector2(.12, 0)], d - .6, false)
			for i in 5: k.quad("col:#8a8472", Vector3(x + w / 2 - .08, .006, z + 2.8 + i * 3.4), Vector3(x + w / 2 + .08, .006, z + 2.8 + i * 3.4), Vector3(x + w / 2 + .08, .006, z + 1.2 + i * 3.4), Vector3(x + w / 2 - .08, .006, z + 1.2 + i * 3.4), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		"concourse":
			for i in 7:      # ticket gates, all pushed open, with wide gaps to fight through
				if i in [2, 3, 4]: continue
				var c := Vector3(x + 1.3 + i * 2.9, 0, z + 8.2); RailKit.turnstile(k, at.call(c)); RailKit.arms(k, at.call(c)); k = _put(k, c, Vector3(.4, 1.1, 1.6), .9)
			for i in 3: RailKit.ticket_machine(k, at.call(Vector3(x + .5, 0, z + 2.6 + i * 1.25), E))
			_solid(Vector3(x + .45, 0, z + 3.85), Vector3(.8, 2, 3.6)); RailKit.vending(k, at.call(Vector3(x + w - .55, 0, z + 3.0), -E)); RailKit.vending(k, at.call(Vector3(x + w - .55, 0, z + 4.15), -E), "#b8252e"); _solid(Vector3(x + w - .5, 0, z + 3.6), Vector3(.9, 2, 2.3))
			for q: Array in [[x + 4.4, z + 12.4], [x + w - 4.4, z + 12.4], [x + 4.4, z + 4.2], [x + w - 4.4, z + 4.2]]: RailKit.column(k, Vector3(q[0], 0, q[1]), top); k = _put(k, Vector3(q[0], 0, q[1]), Vector3(.9, 4, .9), .85)
			RailKit.sign_box(k, at.call(Vector3(x + w / 2, 3.35, z + d - .5), PI), 1, 4.6); RailKit.sign_box(k, at.call(Vector3(x + w / 2, 3.35, z + .5)), 2, 4.6)
			for i in 2: RailKit.sign_box(k, at.call(Vector3(x + w / 2, 3.55 - i * .56, z + 8.3), PI), 3 + i, 4.2, true, .7 + i * .56)
			RailKit.bench(k, at.call(Vector3(x + .6, 0, z + 12.4), E)); _solid(Vector3(x + .5, 0, z + 12.4), Vector3(.7, .9, 1.9))
		"passage": RailKit.sign_box(k, at.call(Vector3(x + w / 2, 3.0, z + 6.0), PI), 1, 3.0, true, top - 3.4)
		"platform":
			_pit(r, k)
			for i in 4: var c := Vector3(x + w - 3.0, 0, z + 4.5 + i * 7.6); RailKit.column(k, c, top); k = _put(k, c, Vector3(.9, 4, .9), .85)
			for i in 2:
				var c := Vector3(x + w - 3.0, 0, z + 8.3 + i * 15.2); RailKit.bench(k, at.call(c, -E)); k = _put(k, c, Vector3(.7, .9, 1.9), 1.0)
				RailKit.sign_box(k, at.call(Vector3(x + w / 2 - .5, 3.3, z + 7 + i * 14.0), PI), 4 - i, 3.8, true, top - 3.8)
			RailKit.vending(k, at.call(Vector3(x + w - 3.0, 0, z + 15.9), -E), "#b8252e"); k = _put(k, Vector3(x + w - 3.0, 0, z + 15.9), Vector3(.9, 2, 1.1), .8)
			for q: Array in [[x + w - .75, .62, "col:#d8a326"], [x + .5, .5, "col:#d8a326"]]:      # warning strips along the edges
				k.quad(q[2], Vector3(q[0] - q[1] / 2, .008, z + d - .2), Vector3(q[0] + q[1] / 2, .008, z + d - .2), Vector3(q[0] + q[1] / 2, .008, z + .2), Vector3(q[0] - q[1] / 2, .008, z + .2), Vector2(0, 8), Vector2(.2, 8), Vector2(.2, 0), Vector2.ZERO)
		"car":
			for s: float in [-1.0, 1.0]:
				var xx := x + w / 2 + s * (w / 2 - .1)
				for q: Array in ([[z + 3.0, 4.4], [z + 13.0, 6.0]] if r.id == "car1" and s > 0 else [[z + 4.4, 6.4], [z + 12.6, 6.4]]): RailKit.seats(k, at.call(Vector3(xx, 0, q[0]), -s * E), q[1]); _solid(Vector3(xx - s * .18, 0, q[0]), Vector3(.5, .9, q[1]))
				RailKit.straps(k, Vector3(x + w / 2 + s * 1.05, 2.42, z + 1), Vector3(x + w / 2 + s * 1.05, 2.42, z + d - 1))
			for zz: float in [z + 8.5]:
				for s: float in [-1.35, 1.35]:
					if r.id == "car1" and s > 0: continue
					RailKit.pole(k, Vector3(x + w / 2 + s, 0, zz), top)
			for q: float in [z + .12, z + d - .12]: RailKit.sign_box(k, at.call(Vector3(x + w / 2, 2.36, q), 0.0 if q < z + 1 else PI), 4, 1.9)
		"depot":
			for s: float in [.24, .5, .76]: RailKit.rails(k, x + w * s, z + .2, z + d - .2)
			for q: Array in [[x + 2.4, z + 4.2, 0.0], [x + 2.4, z + 6.0, .1], [x + w - 2.4, z + 11.6, 0.0], [x + w - 2.4, z + 13.4, -.08]]: RailKit.wheelset(k, at.call(Vector3(q[0], 0, q[1]), q[2])); k = _put(k, Vector3(q[0], 0, q[1]), Vector3(1.9, 1, 1.0), 1.0)
			RailKit.crane(k, x + .3, x + w - .3, z + 9.4, top - .75, x + w * .68)
			RailKit.loco(k, at.call(Vector3(x + w - 3.6, 0, z + 3.9))); k = _put(k, Vector3(x + w - 3.6, 0, z + 3.4), Vector3(2.8, 3.4, 5.4), 2.8)
			for i in 3: k.cbox("crate", at.call(Vector3(x + .9 + (i % 2) * 1.05, .45 + (i / 2) * .92, z + d - 1.2), i * .2), Vector3(.9, .9, .9), .05, 1.1)
			_solid(Vector3(x + 1.4, 0, z + d - 1.2), Vector3(2.0, 1.8, 1.0))
		"signal":
			for i in 4: RailKit.relay(k, at.call(Vector3(x + .42, 0, z + 2.4 + i * 1.3), E)); _thing(k, Vector3(x + .42, 0, z + 2.4 + i * 1.3), .8); k = MeshKit.new()
			_solid(Vector3(x + .4, 0, z + 4.35), Vector3(.7, 2.3, 5.2)); console(k, at.call(Vector3(x + w - .7, 0, z + 8.6), -E), 4.2); _thing(k, Vector3(x + w - .7, 0, z + 8.6), 1.6); k = MeshKit.new()
			RailKit.relay(k, at.call(Vector3(x + w - .42, 0, z + 2.6), -E)); _thing(k, Vector3(x + w - .42, 0, z + 2.6), .8); k = MeshKit.new(); _solid(Vector3(x + w - .4, 0, z + 2.6), Vector3(.7, 2.3, 1.2)); _lamp(Vector3(x + w - 1.2, 2.2, z + 8.6), Color("#7fc4ff"), 1.0, 5)
		"roundhouse":
			var mid := Vector3(x + w / 2, 0, z + d / 2)
			for q: Array in [[7.0, 7.35, "hazard", .01], [7.35, 7.5, "steel", .012], [1.1, 1.25, "steel", .012]]:
				for s in 64:
					var a0 := TAU * s / 64; var a1 := TAU * (s + 1) / 64; var P := func(rr: float, a: float) -> Vector3: return mid + Vector3(cos(a) * rr, q[3], sin(a) * rr)
					k.quad(q[2], P.call(q[0], a0), P.call(q[0], a1), P.call(q[1], a1), P.call(q[1], a0), Vector2(s * .35, 0), Vector2(s * .35 + .35, 0), Vector2(s * .35 + .35, .18), Vector2(s * .35, .18))
			RailKit.rails(k, mid.x, z + .3, mid.z + 7.4)
			for s: float in [-1.0, 1.0]:      # tracks fanning out from the turntable
				for a: float in [.75, 1.5]:
					var X := Transform3D(Basis(Vector3.UP, a * s), mid); var kk := MeshKit.new()
					for t: float in [-.72, .72]: kk.prism("steel", X * Transform3D(Basis(), Vector3(t, 0, 7.5)), [Vector2(-.05, 0), Vector2(-.035, .035), Vector2(.035, .035), Vector2(.05, 0)], 2.6 if a > 1 else 2.2, false, .6)
					zones[r.id].add_child(kk.build(false))
			RailKit.loco(k, at.call(Vector3(mid.x, 0, z + d - 2.4), PI)); k = _put(k, Vector3(mid.x, 0, z + d - 2.2), Vector3(2.8, 3.4, 5.0), 2.7)
			_lamp(Vector3(mid.x, 1.7, z + d - 5.6), Color("#fff0c0"), 2.2, 9)
			for q: Array in [[x + 2.0, z + 2.0], [x + w - 2.0, z + 2.0], [x + 2.0, z + d - 2.0], [x + w - 2.0, z + d - 2.0]]:
				k.lathe("concrete", at.call(Vector3(q[0], 0, q[1]), PI / 8), [Vector2(.95, 0), Vector2(.95, .9), Vector2(.7, 1.1), Vector2(.62, top - 1.2), Vector2(1.1, top - .5), Vector2(1.1, top)], 8, 2.4); k.lathe("hazard", at.call(Vector3(q[0], 0, q[1]), PI / 8), [Vector2(.965, .4), Vector2(.965, .78)], 8, 3); k = _put(k, Vector3(q[0], 0, q[1]), Vector3(1.6, 4, 1.6), 1.1)

## The track beside the platform: a drop, sleepers, rails, the far tunnel wall, and a train rushing through.
func _pit(r: Dictionary, k: MeshKit) -> void:
	var x: float = r.rect[0] + r.rect[2]; var z0: float = r.rect[1] - .5; var z1: float = r.rect[1] + r.rect[3] + .5; var top := _h(r); var L := z1 - z0; var far := x + 5.2; var Y := -1.1
	k.quad("concrete", Vector3(x, Y, z1), Vector3(x, Y, z0), Vector3(x, 0, z0), Vector3(x, 0, z1), Vector2(0, 0), Vector2(L * .4, 0), Vector2(L * .4, -.44), Vector2(0, -.44))
	k.quad("gravel", Vector3(x, Y, z1), Vector3(far, Y, z1), Vector3(far, Y, z0), Vector3(x, Y, z0), Vector2(0, L * .4), Vector2(2.1, L * .4), Vector2(2.1, 0), Vector2.ZERO)
	var w := MeshKit.new(); var sec := _section("station", top); sec[0][1] = Y
	for s in sec.size() - 1:
		var a: Array = sec[s]; var b: Array = sec[s + 1]
		w.quad(a[2], Vector3(far - a[0], a[1], z0), Vector3(far - a[0], a[1], z1), Vector3(far - b[0], b[1], z1), Vector3(far - b[0], b[1], z0), Vector2(0, -a[1] * .4), Vector2(L * .4, -a[1] * .4), Vector2(L * .4, -b[1] * .4), Vector2(0, -b[1] * .4))
	for i in int(L / 4.0): RailKit.poster(w, RailKit.at(Vector3(far - .04, .4, z0 + 2.4 + i * 4.0), -PI / 2), (i * 5 + 2) % 8)
	for i in 2: RailKit.sign_box(w, RailKit.at(Vector3(far - .1, 2.75, z0 + 9 + i * 15.0), -PI / 2), 0, 3.6)
	w.quad("concrete", Vector3(x - .1, top, z0), Vector3(far, top, z0), Vector3(far, top, z1), Vector3(x - .1, top, z1), Vector2.ZERO, Vector2(2, 0), Vector2(2, L * .4), Vector2(0, L * .4))
	for q: Array in [[z0, 1.0], [z1, -1.0]]:      # tunnel mouths
		var c := Vector3((x + far) / 2, 0, q[0]); w.panel("col:#020305", RailKit.at(c + Vector3(0, Y, 0), 0.0 if q[1] > 0 else PI), far - x, top - Y)
	var m := w.build(false); zones[r.id].add_child(m); _walls.append([m, Vector3(far, 0, z0), Vector3(-1, 0, 0), Vector2(far, z0), Vector2(far, z1)])
	RailKit.rails(k, x + 2.4, z0, z1, Y + .1)
	for i in int(L / .8): k.cbox("col:#2a2119", RailKit.at(Vector3(x + 2.4, Y + .05, z0 + .4 + i * .8)), Vector3(2.4, .12, .24), .02)
	_pass = Node3D.new(); zones[r.id].add_child(_pass); _pass.position = Vector3(x + 2.4, Y + .1, -170)
	for i in 4: var t := MeshKit.new(); RailKit.coach(t, RailKit.at(Vector3(0, 0, i * 15.4)), 15.0); _pass.add_child(t.build(false))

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
	var here := Vector3(o.at[0], 0, o.at[1]); var up := ground(here); var g: Gate = Pane.new() if o.get("window", false) else Gate.new(); g.position = here + Vector3(0, up, 0); g.rotation.y = deg_to_rad(o.yaw); add_child(g); g.setup(o.w, float(o.get("h", H)) / float(o.get("scale", 1.0)), o.get("mats", ["hazard", "steel", "upper"])); g.scale.y = o.get("scale", 1.0); gates[o.gate] = g; g.body.position.y = -up
	if g is Pane:
		var f := Vector3(sin(g.rotation.y), 0, cos(g.rotation.y)); var next := here + f * .8 if _near(Vector2(here.x, here.z) - Vector2(f.x, f.z)).id == o.gate else here - f * .8
		g.glaze(o.w, up - floor_of(_near(Vector2(next.x, next.z)), next), 1.0 if (next - here).dot(f) > 0 else -1.0)
	if o.get("roof", false): var rk := MeshKit.new(); Places.gate_roof(rk, RailKit.at(g.position, g.rotation.y), o.w); _zone_of(g.position - Vector3(sin(g.rotation.y), 0, cos(g.rotation.y)) * 1.5).add_child(rk.build(false))
	_things.append([g, Vector2(o.at[0], o.at[1]), float(o.w) * .5])

func add_break(kind: String, p: Vector3, yaw := 0.0) -> void: add_child(Breakable.make(kind, p, yaw, ground(p)))

class Gate extends Node3D:
	var slab: Node3D; var body: StaticBody3D; var lamp: MeshInstance3D; var is_open := false
	func setup(w: float, h: float, mt: Array) -> void:
		var k := MeshKit.new(); var hw := w / 2
		# frame: a cut-corner arch outline swept through the wall thickness
		var arch := [Vector2(-hw + .1, 0), Vector2(-hw + .1, 2.5), Vector2(-hw + .5, 2.95), Vector2(hw - .5, 2.95), Vector2(hw - .1, 2.5), Vector2(hw - .1, 0)]
		var outer := [Vector2(-hw - .45, 0), Vector2(-hw - .45, 2.75), Vector2(-hw + .1, 3.4), Vector2(hw - .1, 3.4), Vector2(hw + .45, 2.75), Vector2(hw + .45, 0)]
		for s: float in [-1.0, 1.0]:
			var z := s * .92
			for i in 5:
				var q := [Vector3(arch[i].x, arch[i].y, z), Vector3(arch[i + 1].x, arch[i + 1].y, z), Vector3(outer[i + 1].x, outer[i + 1].y, z), Vector3(outer[i].x, outer[i].y, z)]
				if s > 0: q.reverse()
				k.flat_quad(mt[0] if i in [0, 4] else mt[1], q[0], q[1], q[2], q[3], .5)
			# wall over the door
			var t := [Vector3(-hw - .5, 3.4, s * .7), Vector3(hw + .5, 3.4, s * .7), Vector3(hw + .5, h, s * .7), Vector3(-hw - .5, h, s * .7)]
			if s < 0: t = [t[1], t[0], t[3], t[2]]
			if h > 3.41: k.flat_quad(mt[2], t[0], t[1], t[2], t[3], .3)
			var u := [Vector3(-hw - .3, 3.4, s * .92), Vector3(hw + .3, 3.4, s * .92), Vector3(hw + .3, 3.4, s * .7), Vector3(-hw - .3, 3.4, s * .7)]
			if s < 0: u.reverse()
			k.flat_quad(mt[1], u[0], u[1], u[2], u[3])
		for i in 5: k.flat_quad(mt[1], Vector3(arch[i].x, arch[i].y, -.92), Vector3(arch[i].x, arch[i].y, .92), Vector3(arch[i + 1].x, arch[i + 1].y, .92), Vector3(arch[i + 1].x, arch[i + 1].y, -.92), .5)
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
				d.flat_quad(mt[0] if i < 3 else mt[1], q[0], q[1], q[2], q[3], .4)
		slab.add_child(d.build(false))
		body = StaticBody3D.new(); body.collision_layer = 1 | ForceCamera.WALL; var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(w, 4, .5); c.shape = bx; c.position.y = 2; body.add_child(c); add_child(body)
		lamp = MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.2, .1); lamp.mesh = qm; lamp.position = Vector3(0, 3.17, -.93); lamp.rotation.y = PI; add_child(lamp); _color("#ff4030")
	func _color(c: String) -> void: lamp.material_override = MeshKit.mat("glow:" + c)
	func open() -> void:
		if is_open: return
		is_open = true; body.collision_layer = 0; _color("#4dffb0"); Sfx.play("wall", global_position)
		create_tween().tween_property(slab, "position:y", 2.9, .9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	func close() -> void:
		if not is_open: return
		is_open = false; body.collision_layer = 1 | ForceCamera.WALL; _color("#ff4030"); Sfx.play("wall", global_position)
		create_tween().tween_property(slab, "position:y", 0.0, .35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## A doorway closed by a big window. A body thrown at it breaks it at any time; once the area is clear the player can go through it himself.
class Pane extends Gate:
	var broken := false; var wide := 3.6; var drop := 0.0
	func glaze(w: float, d: float, toward: float) -> void:
		wide = w; drop = d; add_to_group("breaks"); body.collision_layer = Breakable.LAYER | ForceCamera.WALL
		for c in slab.get_children(): c.queue_free()
		var k := MeshKit.new(); var n := 3; var pw := (w - .2) / n
		for i in n:
			var X := Transform3D(Basis(), Vector3(-w / 2 + .1 + pw * (i + .5), 0, 0)); k.panel("glass", X, pw, 2.9)
			for q: float in [-.22, .1]: k.quad("glass", X * Vector3(q * pw, .5, .01), X * Vector3((q + .1) * pw, .5, .01), X * Vector3((q + .3) * pw, 2.4, .01), X * Vector3((q + .2) * pw, 2.4, .01), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
			if i: k.cbox("steel", X * Transform3D(Basis(), Vector3(-pw / 2, 1.45, 0)), Vector3(.07, 2.9, .1), .02)
		k.cbox("steel", Transform3D(Basis(), Vector3(0, 1.05, 0)), Vector3(w - .2, .06, .09), .02); slab.add_child(k.build(false))
		var e := MeshKit.new()      # what stays in the frame afterwards
		for i in 16:
			var x := -w / 2 + .12 + (w - .24) * i / 15.0; var h := .08 + .2 * absf(sin(i * 5.3)); var up := i % 2 == 0; var y := .0 if up else 2.88
			e.quad("glass", Vector3(x - .13, y, 0), Vector3(x + .13, y, 0), Vector3(x + .03, y + (h if up else -h), 0), Vector3(x - .02, y + (h if up else -h), 0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		if d > .05: e.cbox("concrete", Transform3D(Basis(), Vector3(0, -d / 2, toward * .42)), Vector3(w + 1.1, d, .62), .03)
		add_child(e.build(false))
	func near(p: Vector3, r: float) -> bool:
		var l := global_transform.affine_inverse() * p; return absf(l.x) < wide / 2 and absf(l.z) < .1 + r
	func bits() -> Array: return ["glass"]
	func noise() -> String: return "glass"
	func middle() -> Vector3: return Vector3(global_position.x, 1.4, global_position.z)
	func spread() -> Vector3: return (Basis(Vector3.UP, rotation.y) * Vector3(wide * .45, 1.3, .1)).abs()
	func smash() -> void: broken = true; body.collision_layer = 0; slab.visible = false; remove_from_group("breaks"); _color("#4dffb0")
	func open() -> void: is_open = true; _color("#4dffb0")
	func close() -> void: pass
