class_name MeshKit extends RefCounted
## Shape tools for the environment: outlines are drawn, then extruded, swept or lathed. No plain primitives.

static var _mats := {}

static func mat(n: String) -> StandardMaterial3D:
	if _mats.has(n): return _mats[n]
	var m := StandardMaterial3D.new()
	if n.begins_with("glow:"):
		var c := Color(n.substr(5)); m.albedo_color = c; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 2.2; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif n == "screen":
		m.albedo_texture = load("res://assets/environments/screen_c.jpg"); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.25, 1.25, 1.25)
	elif n.begins_with("col:"):
		m.albedo_color = Color(n.substr(4)); m.roughness = .55; m.metallic = .2
	else:
		var p := "res://assets/environments/" + n
		m.albedo_texture = load(p + "_c.jpg"); m.normal_enabled = true; m.normal_texture = load(p + "_n.jpg"); m.normal_scale = .9
		m.roughness_texture = load(p + "_m.jpg"); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0; m.metallic_texture = load(p + "_m.jpg"); m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE; m.metallic_specular = .5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[n] = m
	return m

var parts := {}      # material -> SurfaceTool

func st(m: String) -> SurfaceTool:
	if not parts.has(m):
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(-1); parts[m] = s
	return parts[m]

## Quad a b c d (counter-clockwise seen from the front).
func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, smooth := -1) -> void:
	var s := st(m); s.set_smooth_group(smooth)
	for p: Array in [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]:
		s.set_uv(p[1]); s.add_vertex(p[0])

func flat_quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, k := .25) -> void:
	var u := (b - a).length() * k; var v := (d - a).length() * k
	quad(m, a, b, c, d, Vector2(0, v), Vector2(u, v), Vector2(u, 0), Vector2(0, 0))

## Box with cut edges: size, chamfer.
func cbox(m: String, x: Transform3D, s: Vector3, c := .06, k := .5) -> void:
	var h := s / 2; c = minf(c, minf(h.x, minf(h.y, h.z)) * .9)
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			var n := Vector3.ZERO; n[ax] = sg
			var u := Vector3.ZERO; u[(ax + 1) % 3] = 1; var v := n.cross(u)
			var hu := h[(ax + 1) % 3] - c; var hv := h[(ax + 2) % 3] - c
			var o := n * h[ax]
			var p := [o - u * hu - v * hv, o + u * hu - v * hv, o + u * hu + v * hv, o - u * hu + v * hv]
			quad(m, x * p[0], x * p[1], x * p[2], x * p[3], Vector2(0, hv * 2 * k), Vector2(hu * 2 * k, hv * 2 * k), Vector2(hu * 2 * k, 0), Vector2(0, 0))
	# edges and corners
	for a in 3:
		var b := (a + 1) % 3; var d := (a + 2) % 3
		for sb: float in [-1.0, 1.0]:
			for sd: float in [-1.0, 1.0]:
				var p := func(ta: float, onb: bool) -> Vector3:
					var q := Vector3.ZERO; q[a] = ta * (h[a] - c); q[b] = sb * (h[b] if onb else h[b] - c); q[d] = sd * (h[d] - c if onb else h[d]); return q
				var q := [p.call(-1.0, true), p.call(1.0, true), p.call(1.0, false), p.call(-1.0, false)]
				if sb * sd < 0: q.reverse()
				var L := h[a] * 2 * k
				quad(m, x * q[0], x * q[1], x * q[2], x * q[3], Vector2(0, .05), Vector2(L, .05), Vector2(L, 0), Vector2(0, 0))
	for i in 8:
		var sx := 1.0 if i & 1 else -1.0; var sy := 1.0 if i & 2 else -1.0; var sz := 1.0 if i & 4 else -1.0
		var t := [Vector3(sx * h.x, sy * (h.y - c), sz * (h.z - c)), Vector3(sx * (h.x - c), sy * h.y, sz * (h.z - c)), Vector3(sx * (h.x - c), sy * (h.y - c), sz * h.z)]
		if sx * sy * sz > 0: t.reverse()
		var s2 := st(m); s2.set_smooth_group(-1)
		for q: Vector3 in t: s2.set_uv(Vector2(q.x, q.y) * k); s2.add_vertex(x * q)

## Outline (in x,y) pushed along z by len, open shape, front = left side of the line.
func prism(m: String, x: Transform3D, pts: Array, length: float, caps := true, k := .25) -> void:
	var run := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]; var l := a.distance_to(b)
		quad(m, x * Vector3(a.x, a.y, 0), x * Vector3(a.x, a.y, length), x * Vector3(b.x, b.y, length), x * Vector3(b.x, b.y, 0), Vector2(0, -run * k), Vector2(length * k, -run * k), Vector2(length * k, -(run + l) * k), Vector2(0, -(run + l) * k))
		run += l
	if caps:
		var pv := PackedVector2Array(pts); var tri := Geometry2D.triangulate_polygon(pv); var s := st(m); s.set_smooth_group(-1)
		for side in 2:
			for t in range(0, tri.size(), 3):
				var ix := [tri[t], tri[t + 1], tri[t + 2]]
				var ccw := (pv[ix[1]] - pv[ix[0]]).cross(pv[ix[2]] - pv[ix[0]]) > 0
				if (side == 0) != ccw: ix.reverse()
				for j: int in ix: s.set_uv(pv[j] * k); s.add_vertex(x * Vector3(pv[j].x, pv[j].y, length * side))

## Spin an outline [radius, height] around the y axis.
func lathe(m: String, x: Transform3D, prof: Array, seg := 20, uscale := 2.0) -> void:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]; var b: Vector2 = prof[i + 1]
		for s in seg:
			var t0 := TAU * s / seg; var t1 := TAU * (s + 1) / seg
			var p := func(r: Vector2, t: float) -> Vector3: return x * Vector3(cos(t) * r.x, r.y, -sin(t) * r.x)
			var u0 := uscale * s / seg; var u1 := uscale * (s + 1) / seg
			quad(m, p.call(a, t0), p.call(a, t1), p.call(b, t1), p.call(b, t0), Vector2(u0, -a.y * .5), Vector2(u1, -a.y * .5), Vector2(u1, -b.y * .5), Vector2(u0, -b.y * .5), i)

## Round pipe along a path with smooth bends.
func pipe(m: String, path: Array, r: float, seg := 8, bend := .18) -> void:
	var pts: Array[Vector3] = [path[0]]
	for i in range(1, path.size() - 1):
		var p: Vector3 = path[i]; var a: Vector3 = (path[i - 1] - p).normalized(); var b: Vector3 = (path[i + 1] - p).normalized()
		for t in 4: var k := t / 3.0; pts.append((p + a * bend).lerp(p, k).lerp(p.lerp(p + b * bend, k), k))
	pts.append(path[-1])
	var n := Vector3.UP; var prev: Array[Vector3] = []; var run := 0.0
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if absf(d.dot(n)) > .95: n = Vector3.RIGHT if absf(d.x) < .9 else Vector3.BACK
		n = (n - d * n.dot(d)).normalized(); var bb := d.cross(n)
		var ring: Array[Vector3] = []
		for s in seg: ring.append(pts[i] + (n * cos(TAU * s / seg) + bb * sin(TAU * s / seg)) * r)
		if i > 0:
			var l := pts[i].distance_to(pts[i - 1])
			for s in seg:
				var t := (s + 1) % seg
				quad(m, prev[s], prev[t], ring[t], ring[s], Vector2(s / float(seg), run), Vector2((s + 1) / float(seg), run), Vector2((s + 1) / float(seg), run + l), Vector2(s / float(seg), run + l), 1)
			run += l
		prev = ring

func build(shadow := true) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for m: String in parts:
		var s: SurfaceTool = parts[m]; s.generate_normals(); s.generate_tangents(); s.index()
		s.commit(mesh); mesh.surface_set_material(mesh.get_surface_count() - 1, mat(m))
	var mi := MeshInstance3D.new(); mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
