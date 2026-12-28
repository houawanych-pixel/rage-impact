class_name Places extends RefCounted
## Temple, mountain, rooftop and foundry: wall outlines, lights and pieces. Everything is drawn from outlines with MeshKit.

const E90 := PI / 2
static func at(p: Vector3, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), p)
static func side(L: float) -> Transform3D: return RailKit.side(L)
const LACQUER := "col:#7a2318"

# ------------------------------------------------------------------ walls
static func section(style: String, top: float) -> Array:
	match style:
		"temple": return [[.16, 0.0, "concrete"], [.16, .62, "concrete"], [.04, .72, "plaster"], [.04, 2.4, "wood"], [.1, 2.45, "wood"], [.1, 2.72, "wood"], [.62, 2.64, "rooftile"], [.12, 3.1, "rooftile"], [-.25, 3.4, "rooftile"], [-.3, 3.5, "wood"]]
		"hall": return [[.08, 0.0, "wood"], [.08, .3, "wood"], [.0, .36, "plaster"], [.0, top - 1.0, "wood"], [.1, top - .95, "wood"], [.1, top - .7, "wood"], [.02, top - .65, "plaster"], [.02, top - .25, "wood"], [.22, top - .2, "wood"], [.22, top, "wood"]]
		"rail": return [[.1, 0.0, "concrete"], [.1, .16, "concrete"], [.0, .22, "concrete"], [.0, .7, "concrete"], [.1, .76, "concrete"], [.1, .9, "concrete"], [.04, .95, "concrete"], [-.34, .95, "concrete"], [-.4, .9, "concrete"], [-.4, -.4, "concrete"]]
		"cliff": return [[.55, 0.0, "rock"], [.2, .7, "rock"], [.42, 1.5, "rock"], [.05, 2.5, "rock"], [.12, 3.3, "rock"], [-.7, 4.4, "rock"], [-1.1, 5.6, "grass"], [-3.5, 6.2, "grass"]]
		"fence": return [[.08, 0.0, "concrete"], [.08, .22, "concrete"], [-.08, .22, "concrete"], [-.08, 0.0, "concrete"]]
		"foundry": return [[.12, 0.0, "plate"], [.12, 1.2, "hazard"], [.12, 1.36, "plate"], [.0, 1.45, "plate"], [.0, 4.2, "steel"], [.14, 4.3, "steel"], [.14, 4.6, "plate"], [.02, 4.7, "plate"], [.02, top, "steel"]]
	return []

static func dress(k: MeshKit, style: String, a: Vector3, dir: Vector3, n: Vector3, L: float, top: float) -> void:
	var yaw := atan2(n.x, n.z); var B := Basis(Vector3.UP, yaw)
	match style:
		"temple":
			for i in int(L / 3.0) + 1: k.cbox(LACQUER, Transform3D(B, a + dir * clampf(i * 3.0, .15, L - .15) + n * .06 + Vector3(0, 1.58, 0)), Vector3(.24, 1.75, .16), .03)
			if L > 5.0:
				for i in int(L / 3.0):
					if i % 3 == 1: banner(k, Transform3D(B, a + dir * (1.5 + i * 3.0) + n * .14), 2.35, 1.5)
				k.cbox(LACQUER, Transform3D(B, a + dir * L / 2 + n * .07 + Vector3(0, .82, 0)), Vector3(L - .3, .13, .1), .02)
		"hall":
			var c := maxi(1, roundi(L / 2.6)); var g := L / c
			for i in c + 1:
				var p := a + dir * clampf(i * g, .16, L - .16) + n * .06; k.lathe("concrete", at(p), [Vector2(.24, 0), Vector2(.24, .1), Vector2(.17, .2)], 12); k.lathe(LACQUER, at(p), [Vector2(.15, .2), Vector2(.14, top - 1.05), Vector2(.2, top - .95)], 12)
			for i in c:
				if g > 1.9 and L > 4.0: screen(k, Transform3D(B, a + dir * (i + .5) * g + n * .03 + Vector3(0, .5, 0)), g - .5, minf(2.0, top - 1.9), i % 2 == 0)
		"rail":
			var c := maxi(1, roundi(L / 2.6))
			for i in c + 1:
				var p := a + dir * (i * L / c) - n * .15
				k.cbox("concrete", Transform3D(B, p + Vector3(0, .5, 0)), Vector3(.36, 1.2, .5), .05); k.lathe("concrete", at(p, PI / 4), [Vector2(.2, 1.1), Vector2(.3, 1.16), Vector2(.3, 1.22), Vector2(.12, 1.3), Vector2(.17, 1.42), Vector2(.08, 1.56), Vector2(0, 1.62)], 8)
		"cliff":
			for i in int(L / 2.4):      # boulders and tufts break the line of the rock
				var p := a + dir * (1.2 + i * 2.4 + sin(i * 7.7 + a.x) * .6) + n * .35; boulder(k, p, .42 + .22 * absf(sin(i * 3.1 + a.z)), i + int(a.x))
				if i % 2: bamboo(k, a + dir * (1.2 + i * 2.4) - n * .9 + Vector3(0, 4.6, 0), i)
		"fence":
			var c := maxi(1, roundi(L / 2.4))
			for i in c + 1: k.pipe("steel", [a + dir * (i * L / c), a + dir * (i * L / c) + Vector3(0, 2.75, 0), a + dir * (i * L / c) - n * .3 + Vector3(0, 3.05, 0)], .045, 8, .1)
			for y: float in [.32, 2.7]: k.pipe("steel", [a + Vector3(0, y, 0), a + dir * L + Vector3(0, y, 0)], .03, 6)
			k.quad("link", a + Vector3(0, .3, 0), a + dir * L + Vector3(0, .3, 0), a + dir * L + Vector3(0, 2.7, 0), a + Vector3(0, 2.7, 0), Vector2(0, 2.4), Vector2(L, 2.4), Vector2(L, 0), Vector2.ZERO)
		"foundry":
			for i in int(L / 3.5) + 1:
				var p := a + dir * clampf(i * 3.5, .3, L - .3) + n * .24
				k.prism("steel", Transform3D(Basis(n.cross(Vector3.UP), n, Vector3.UP), p), [Vector2(-.2, -.2), Vector2(-.2, -.13), Vector2(-.05, -.1), Vector2(-.05, .1), Vector2(-.2, .13), Vector2(-.2, .2), Vector2(.2, .2), Vector2(.2, .13), Vector2(.05, .1), Vector2(.05, -.1), Vector2(.2, -.13), Vector2(.2, -.2), Vector2(-.2, -.2)], top, false)
			for y: float in [1.75, 2.0]: k.pipe("col:#7a3a1a", [a + dir * .4 + n * .3 + Vector3(0, y, 0), a + dir * (L - .4) + n * .3 + Vector3(0, y, 0)], .07, 8)

# ------------------------------------------------------------------ lights and roof beams
static func fit(b: StageBuilder, r: Dictionary, c: Color) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var top := b._h(r); var k := MeshKit.new(); var zn: Node3D = b.zones[r.id]
	match r.wall:
		"hall":
			var n := maxi(2, roundi(d / 3.0))
			for i in n: k.prism("wood", Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x + w, top - .42, z + d * (i + .5) / n)), [Vector2(-.13, .42), Vector2(-.13, .05), Vector2(-.08, 0), Vector2(.08, 0), Vector2(.13, .05), Vector2(.13, .42)], w, false)
			for s: float in [.28, .72]: k.prism("wood", Transform3D(Basis(), Vector3(x + w * s, top - .24, z)), [Vector2(-.1, .24), Vector2(-.1, 0), Vector2(.1, 0), Vector2(.1, .24)], d, false)
			var m := maxi(1, roundi(d / 5.5)); var q := maxi(1, roundi(w / 8.0))
			for i in m:
				for j in q:
					var p := Vector3(x + w * (j + .5) / q, top - 1.35, z + d * (i + .5) / m); paper_lantern(k, p, .34); k.pipe("col:#1c1512", [p + Vector3(0, .42, 0), p + Vector3(0, 1.2, 0)], .015, 5)
					if (i + j) % 2 == 0 or m * q < 4: b._lamp(p - Vector3(0, .5, 0), c, 1.12, 9.5)
		"foundry":
			for i in 4:
				var zz := z + d * i / 3.0
				for y: float in [top - 1.0, top - .1]: k.pipe("steel", [Vector3(x, y, zz), Vector3(x + w, y, zz)], .08, 6)
				for j in 9: k.pipe("steel", [Vector3(x + w * j / 9.0, top - (1.0 if j % 2 else .1), zz), Vector3(x + w * (j + 1) / 9.0, top - (.1 if j % 2 else 1.0), zz)], .045, 5)
			b._lamp(Vector3(x + w * .5, 4.4, z + d * .5), c, 1.6, 13); b._lamp(Vector3(x + 1.6, 1.8, z + d * .5), Color("#ff7a30"), 1.6, 8); b._lamp(Vector3(x + w - 1.6, 1.8, z + d * .5), Color("#ff7a30"), 1.6, 8); b._lamp(Vector3(x + w * .5, 2.2, z + d - 1.4), Color("#ff9040"), 1.5, 9)
		"fence":
			b._lamp(Vector3(x + 1.5, 4.0, z + 1.5), Color("#ffd2a0"), 1.7, 12); b._lamp(Vector3(x + w - 1.5, 4.0, z + d - 1.5), Color("#a8c8ff"), 1.7, 12); b._lamp(Vector3(x + w * .5, 3.0, z + d + .6), Color("#ff4fb0"), 2.2, 10); b._lamp(Vector3(x + w * .5, 3.0, z - .6), Color("#4fe0ff"), 1.8, 10)
		_:
			b._lamp(Vector3(x + 1.6, 2.2, z + d * .3), c, 1.0, 8); b._lamp(Vector3(x + w - 1.6, 2.2, z + d * .7), c, 1.0, 8)
	if k.parts.size(): zn.add_child(k.build(false))

# ------------------------------------------------------------------ pieces
## Curved tile roof with lifted corners over a rectangle.
static func roof(k: MeshKit, X: Transform3D, w: float, d: float, h: float, ridge := .35) -> void:
	for s in 4:
		var W := (w if s % 2 == 0 else d) / 2; var D := (d if s % 2 == 0 else w) / 2; var R := X * Transform3D(Basis(Vector3.UP, s * E90), Vector3.ZERO)
		var rW := maxf(.06, W - D * (1.0 - .06)) if W > D else .06 * W; var rD := .06 if W >= D else maxf(.06, D - W * .94)
		var P := func(u: float, v: float, drop := 0.0) -> Vector3: return R * Vector3(u * lerpf(W, rW, v), h * pow(v, 1.4) + .5 * pow(absf(u), 5.0) * (1.0 - v) * (1.0 - v) - drop, lerpf(D, rD, v))
		for i in 10:
			var u0 := i / 5.0 - 1; var u1 := (i + 1) / 5.0 - 1
			for j in 5: k.quad("rooftile", P.call(u0, j / 5.0), P.call(u1, j / 5.0), P.call(u1, (j + 1) / 5.0), P.call(u0, (j + 1) / 5.0), Vector2(u0 * W * .5, -j * D * .1), Vector2(u1 * W * .5, -j * D * .1), Vector2(u1 * W * .5, -(j + 1) * D * .1), Vector2(u0 * W * .5, -(j + 1) * D * .1), 1)
			k.quad("wood", P.call(u1, 0.0, .16), P.call(u0, 0.0, .16), P.call(u0, .42, .5), P.call(u1, .42, .5), Vector2(u1, 0), Vector2(u0, 0), Vector2(u0, .5), Vector2(u1, .5))
			k.quad(LACQUER, P.call(u0, 0.0, .16), P.call(u1, 0.0, .16), P.call(u1, 0.0), P.call(u0, 0.0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		for e: float in [-1.0]:      # hip ridges
			var pts: Array = []
			for j in 6: pts.append(P.call(e, j / 5.0) + Vector3(0, .05, 0))
			for j in 5: k.pipe("rooftile", [pts[j], pts[j + 1]], .09, 6)
	var L := maxf(w, d) / 2 - minf(w, d) / 2 * .94
	if L > .2: var ax := Vector3(1, 0, 0) if w > d else Vector3(0, 0, 1); k.pipe("rooftile", [X * (ax * -L + Vector3(0, h + .3, 0)), X * (ax * (-L + .3) + Vector3(0, h + .08, 0)), X * (ax * (L - .3) + Vector3(0, h + .08, 0)), X * (ax * L + Vector3(0, h + .3, 0))], .13, 8, .2)
	else: k.lathe("col:#b88a3a", X * at(Vector3(0, h, 0)), [Vector2(.16, 0), Vector2(.24, .12), Vector2(.1, .26), Vector2(.16, .4), Vector2(.05, .6), Vector2(.03, 1.1), Vector2(0, 1.15)], 10)
	if ridge < 0: pass

static func pagoda(k: MeshKit, X: Transform3D, w: float, n: int) -> void:
	var y := 0.0; k.cbox("concrete", X * at(Vector3(0, .35, 0)), Vector3(w + 1.6, .7, w + 1.6), .1); y = .7
	for i in n:
		var s := w * (1.0 - i * .17); var h := 2.7 - i * .25
		k.cbox("plaster", X * at(Vector3(0, y + h / 2, 0)), Vector3(s, h, s), .05)
		for q in 4:
			var Y := X * Transform3D(Basis(Vector3.UP, q * E90), Vector3(0, y, 0) + Basis(Vector3.UP, q * E90) * Vector3(0, 0, s / 2))
			for j in 5: k.cbox(LACQUER, Y * at(Vector3((j / 2.0 - 1) * (s / 2 - .1), h / 2, .04)), Vector3(.2, h, .14), .02)
			for j in 4: k.panel("glow:#ffcf8a" if (i + j + q) % 3 else "wood", Y * at(Vector3((j - 1.5) * s / 4.2, h * .28, .03)), s / 6.0, h * .5)
			k.cbox("wood", Y * at(Vector3(0, h * .25, .06)), Vector3(s, .1, .12), .02)
		y += h; roof(k, X * at(Vector3(0, y - .1, 0)), s + 2.6, s + 2.6, 1.25 if i < n - 1 else 2.2); y += .75

static func gate_roof(k: MeshKit, X: Transform3D, w: float) -> void:
	for s: float in [-1.0, 1.0]: k.lathe(LACQUER, X * at(Vector3(s * (w / 2 + .75), 0, 0)), [Vector2(.3, 0), Vector2(.3, .15), Vector2(.21, .25), Vector2(.2, 3.5), Vector2(.32, 3.7)], 14)
	for y: float in [3.4, 3.75]: k.cbox(LACQUER, X * at(Vector3(0, y, 0)), Vector3(w + 2.6, .2, .34), .04)
	roof(k, X * at(Vector3(0, 3.95, 0)), w + 4.0, 3.2, 1.35)

static func torii(k: MeshKit, X: Transform3D, w := 5.0, h := 4.6) -> void:
	for s: float in [-1.0, 1.0]:
		k.pipe(LACQUER, [X * Vector3(s * (w / 2 + .12), .3, 0), X * Vector3(s * w / 2, h, 0)], .21, 14); k.lathe("concrete", X * at(Vector3(s * (w / 2 + .12), 0, 0)), [Vector2(.4, 0), Vector2(.4, .25), Vector2(.28, .42)], 14)
	k.cbox(LACQUER, X * at(Vector3(0, h - .95, 0)), Vector3(w + 1.1, .26, .2), .03); k.cbox("col:#b88a3a", X * at(Vector3(0, h - .5, .0)), Vector3(.6, .7, .14), .04)
	for q: Array in [[0.0, LACQUER, .3, .34], [.3, "rooftile", .2, .5]]:      # the curved top beams
		var n := 12; var W := w / 2 + 1.15
		for i in n:
			var P := func(t: float) -> Vector3: return Vector3(t * W, h + q[0] + .42 * pow(absf(t), 2.6), 0)
			var a: Vector3 = P.call(i * 2.0 / n - 1); var b: Vector3 = P.call((i + 1) * 2.0 / n - 1); var y0 := Vector3(0, q[2], 0); var zf := Vector3(0, 0, float(q[3]) / 2)
			k.quad(q[1], X * (a + zf), X * (b + zf), X * (b + zf + y0), X * (a + zf + y0), Vector2(i, 1) * .2, Vector2(i + 1, 1) * .2, Vector2(i + 1, 0) * .2, Vector2(i, 0) * .2, 1); k.quad(q[1], X * (b - zf), X * (a - zf), X * (a - zf + y0), X * (b - zf + y0), Vector2(i + 1, 1) * .2, Vector2(i, 1) * .2, Vector2(i, 0) * .2, Vector2(i + 1, 0) * .2, 1)
			k.quad(q[1], X * (a + zf + y0), X * (b + zf + y0), X * (b - zf + y0), X * (a - zf + y0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, 1); k.quad(q[1], X * (a - zf), X * (b - zf), X * (b + zf), X * (a + zf), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, 1)

static func stone_lantern(k: MeshKit, c: Vector3, s := 1.0) -> void:
	var X := Transform3D(Basis(Vector3.UP, PI / 6).scaled(Vector3.ONE * s), c)
	k.lathe("concrete", X, [Vector2(.42, 0), Vector2(.42, .14), Vector2(.28, .24), Vector2(.15, .34), Vector2(.13, .95), Vector2(.2, 1.02), Vector2(.36, 1.12), Vector2(.36, 1.2), Vector2(.24, 1.22)], 6); k.lathe("glow:#ffc070", X, [Vector2(.2, 1.22), Vector2(.2, 1.52)], 6)
	for i in 6: var a := TAU * i / 6; k.pipe("concrete", [X * Vector3(cos(a) * .23, 1.2, sin(a) * .23), X * Vector3(cos(a) * .23, 1.54, sin(a) * .23)], .035 * s, 5)
	k.lathe("concrete", X, [Vector2(.24, 1.52), Vector2(.52, 1.56), Vector2(.5, 1.64), Vector2(.2, 1.84), Vector2(.09, 1.9), Vector2(.13, 2.0), Vector2(0, 2.14)], 6)

static func paper_lantern(k: MeshKit, c: Vector3, r := .3) -> void:
	var pr: Array = []
	for i in 13: var t := i / 12.0; pr.append(Vector2(r * (.45 + .6 * sin(t * PI)) + (.012 if i % 2 else 0.0), (t - .5) * r * 2.3))
	for q: Array in [[0, 3, "e0702c"], [2, 5, "ff9a48"], [4, 9, "ffc27a"], [8, 11, "ff9a48"], [10, 13, "e0702c"]]: k.lathe("glow:#" + q[2], at(c), pr.slice(q[0], q[1]), 18)
	k.lathe("col:#1c1512", at(c), [Vector2(r * .5, -r * 1.24), Vector2(r * .5, -r * 1.1)], 12); k.lathe("col:#1c1512", at(c), [Vector2(r * .5, r * 1.1), Vector2(r * .5, r * 1.24), Vector2(0, r * 1.26)], 12); k.pipe("col:#b8902a", [c - Vector3(0, r * 1.2, 0), c - Vector3(0, r * 2.0, 0)], .018, 5)

static func screen(k: MeshKit, X: Transform3D, w: float, h: float, lit: bool) -> void:
	k.panel("glow:#e8b878" if lit else "plaster", X, w, h)
	for i in 5: k.cbox("wood", X * at(Vector3((i / 4.0 - .5) * w, h / 2, .02)), Vector3(.06 if i in [0, 4] else .028, h + .08, .05), .008)
	for i in 6: k.cbox("wood", X * at(Vector3(0, i * h / 5.0, .02)), Vector3(w + .06, .06 if i in [0, 5] else .028, .05), .008)

static func banner(k: MeshKit, X: Transform3D, y: float, L: float, c := "#a3221a") -> void:
	k.pipe("wood", [X * Vector3(-.42, y, .06), X * Vector3(.42, y, .06)], .03, 6); var n := 7
	for i in n:
		var a := i / float(n); var b := (i + 1) / float(n); var za := .07 + sin(a * 5.0) * .05; var zb := .07 + sin(b * 5.0) * .05
		k.quad("col:" + c, X * Vector3(-.34, y - b * L, zb), X * Vector3(.34, y - b * L, zb), X * Vector3(.34, y - a * L, za), X * Vector3(-.34, y - a * L, za), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, 1)
	for q: Array in [[.3, .22], [.52, .34], [.74, .18]]: k.panel("col:#e0b050", X * at(Vector3(0, y - L * q[0] - .06, .135)), q[1], .055)

static func boulder(k: MeshKit, c: Vector3, r: float, sd: int) -> void:
	var g := RandomNumberGenerator.new(); g.seed = sd * 77 + 5; var pr: Array = []
	for t: Array in [[1.0, 0.0], [1.12, .3], [.95, .75], [.6, 1.1], [.0, 1.22]]: pr.append(Vector2(r * t[0] * g.randf_range(.86, 1.12) if t[0] > 0 else 0.0, r * t[1]))
	k.lathe("rock", Transform3D(Basis(Vector3.UP, g.randf() * 6).scaled(Vector3(g.randf_range(.8, 1.3), g.randf_range(.75, 1.15), 1.0)), c), pr, 7, 2)

static func card(k: MeshKit, m: String, c: Vector3, s: float, b: Basis) -> void:
	k.quad(m, c + b * Vector3(-s, -s, 0), c + b * Vector3(s, -s, 0), c + b * Vector3(s, s, 0), c + b * Vector3(-s, s, 0), Vector2(0, 1), Vector2.ONE, Vector2(1, 0), Vector2.ZERO)

static func tree(k: MeshKit, c: Vector3, h: float, sd: int, leaves := "blossom") -> void:
	var g := RandomNumberGenerator.new(); g.seed = sd; var lean := Vector3(g.randf_range(-.4, .4), 0, g.randf_range(-.4, .4)); var top := c + lean * 1.6 + Vector3(0, h * .52, 0)
	k.lathe("col:#3c2a22", at(c), [Vector2(.42, -.1), Vector2(.26, .16), Vector2(.2, .5)], 9); k.pipe("col:#3c2a22", [c, c - lean * .5 + Vector3(0, h * .26, 0), top], .19, 9, .5)
	for i in 6:
		var a := TAU * i / 6 + g.randf(); var o := Vector3(cos(a), 0, sin(a)); var s := top - Vector3(0, g.randf_range(.0, .7), 0); var e := top + o * h * g.randf_range(.26, .38) + Vector3(0, h * g.randf_range(.1, .32), 0)
		k.pipe("col:#3c2a22", [s, s.lerp(e, .5) + Vector3(0, -.12, 0) + o * .2, e], .075, 6, .3)
		for j in 3: card(k, leaves, e + Vector3(g.randf_range(-.5, .5), g.randf_range(-.3, .4), g.randf_range(-.5, .5)), h * g.randf_range(.17, .23), Basis.from_euler(Vector3(g.randf_range(-.6, .6), g.randf() * TAU, g.randf() * TAU)))
	for j in 5: card(k, leaves, top + Vector3(g.randf_range(-.7, .7), h * g.randf_range(.2, .42), g.randf_range(-.7, .7)), h * .24, Basis.from_euler(Vector3(g.randf_range(-.7, .7), j * 1.3, g.randf() * TAU)))

static func pine(k: MeshKit, c: Vector3, h: float, sd: int) -> void:
	for i in 3: card(k, "pine", c + Vector3(0, h / 2, 0), h / 2, Basis(Vector3.UP, sd + i * PI / 3))

static func bamboo(k: MeshKit, c: Vector3, sd: int) -> void:
	var g := RandomNumberGenerator.new(); g.seed = sd * 13 + int(c.z * 10)
	for i in 5:
		var o := c + Vector3(g.randf_range(-.6, .6), 0, g.randf_range(-.6, .6)); var h := g.randf_range(3.4, 5.4); var l := Vector3(g.randf_range(-.5, .5), 0, g.randf_range(-.5, .5)); var pr: Array = []
		var n := int(h / .42)
		for j in n: pr += [Vector2(.052, j * .42), Vector2(.044, j * .42 + .03), Vector2(.044, j * .42 + .38)]
		k.lathe("col:#6d8238", Transform3D(Basis(Quaternion(Vector3.UP, (Vector3.UP + l * .16).normalized())), o), pr, 6)
		for j in 3: card(k, "bamboo", o + l * .16 * h + Vector3(0, h * (.62 + j * .17), 0), g.randf_range(.6, .95), Basis.from_euler(Vector3(g.randf_range(-.5, .5), g.randf() * TAU, 0)))

static func dummy_post(k: MeshKit, X: Transform3D) -> void:
	k.lathe("wood", X, [Vector2(.3, 0), Vector2(.3, .1), Vector2(.13, .16), Vector2(.13, 1.75), Vector2(.1, 1.85), Vector2(0, 1.88)], 12)
	for q: Array in [[1.35, -.45], [1.35, .45], [1.05, 0.0]]: k.pipe("wood", [X * Vector3(0, q[0], 0), X * Vector3(q[1], q[0], .55)], .035, 8)
	k.lathe("col:#b89a68", X, [Vector2(.15, 1.45), Vector2(.165, 1.5), Vector2(.165, 1.68), Vector2(.15, 1.72)], 12)

static func drum(k: MeshKit, X: Transform3D) -> void:
	var D := X * Transform3D(Basis(Vector3.RIGHT, E90), Vector3(0, 1.45, 0)); k.lathe(LACQUER, D, [Vector2(.66, -.45), Vector2(.76, -.2), Vector2(.78, 0), Vector2(.76, .2), Vector2(.66, .45)], 24); k.lathe("col:#d8c39a", D, [Vector2(.66, .45), Vector2(.62, .47), Vector2(0, .47)], 24)
	k.lathe("col:#d8c39a", D * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), [Vector2(.66, .45), Vector2(.62, .47), Vector2(0, .47)], 24)
	for i in 16: var a := TAU * i / 16; k.lathe("col:#b88a3a", D * at(Vector3(cos(a) * .66, .4, sin(a) * .66)), [Vector2(.03, .04), Vector2(.02, .07), Vector2(0, .08)], 6)
	for s: float in [-.5, .5]: k.pipe("wood", [X * Vector3(-.75, 0, s * .8), X * Vector3(-.3, .85, s * .6), X * Vector3(.3, .85, s * .6), X * Vector3(.75, 0, s * .8)], .06, 8, .2)

static func bell(k: MeshKit, X: Transform3D) -> void:
	k.lathe("col:#5d6a52", X * at(Vector3(0, 1.0, 0)), [Vector2(.82, 0), Vector2(.86, .06), Vector2(.8, .16), Vector2(.76, .5), Vector2(.79, .54), Vector2(.75, .6), Vector2(.7, 1.3), Vector2(.73, 1.34), Vector2(.68, 1.4), Vector2(.5, 1.72), Vector2(.2, 1.84), Vector2(0, 1.86)], 28)
	for i in 24: var a := TAU * (i % 12) / 12; k.lathe("col:#6d7a60", X * at(Vector3(cos(a) * .7, 2.0 + (i / 12) * .22, sin(a) * .7)), [Vector2(.05, -.03), Vector2(.06, .02), Vector2(0, .06)], 6)
	k.pipe("steel", [X * Vector3(-.14, 2.8, 0), X * Vector3(-.14, 3.06, 0), X * Vector3(.14, 3.06, 0), X * Vector3(.14, 2.8, 0)], .04, 6, .1)
	for s: float in [-1.0, 1.0]: k.pipe(LACQUER, [X * Vector3(s * 1.55, 0, 0), X * Vector3(s * 1.3, 3.25, 0)], .14, 10)
	k.cbox(LACQUER, X * at(Vector3(0, 3.15, 0)), Vector3(3.5, .28, .28), .04); k.pipe("wood", [X * Vector3(-.0, 1.5, 1.1), X * Vector3(0, 1.5, 2.6)], .12, 10)
	for z: float in [1.35, 2.35]: k.pipe("col:#b8a070", [X * Vector3(0, 1.55, z), X * Vector3(0, 3.9, z)], .015, 5)

static func burner(k: MeshKit, c: Vector3) -> void:
	k.lathe("col:#8a6a34", at(c), [Vector2(.2, .42), Vector2(.52, .52), Vector2(.6, .75), Vector2(.52, .95), Vector2(.62, 1.02), Vector2(.62, 1.08), Vector2(.5, 1.08), Vector2(.46, 1.0), Vector2(0, 1.0)], 20); k.lathe("glow:#ff7a30", at(c), [Vector2(.4, 1.02), Vector2(0, 1.05)], 14)
	for i in 3: var a := TAU * i / 3; var o := Vector3(cos(a), 0, sin(a)); k.pipe("col:#8a6a34", [c + o * .6, c + o * .5 + Vector3(0, .25, 0), c + o * .36 + Vector3(0, .5, 0)], .06, 7)

static func shelf(k: MeshKit, X: Transform3D, L: float) -> void:
	for s: float in [-.5, 0.0, .5]: k.cbox("wood", X * at(Vector3(s * L, 1.15, 0)), Vector3(.08, 2.3, .5), .015)
	for y: float in [.12, .66, 1.2, 1.74, 2.28]: k.cbox("wood", X * at(Vector3(0, y, 0)), Vector3(L + .08, .06, .5), .012)
	var g := RandomNumberGenerator.new(); g.seed = int(X.origin.z * 31 + X.origin.x); var cols := ["#7a2a20", "#2f4a3a", "#3a3a5a", "#8a6a30", "#c9b48a", "#5a3a28"]
	for r in 4:
		var x := -L / 2 + .1
		while x < L / 2 - .15:
			if absf(x) < .08: x += .12; continue
			if g.randf() < .3: k.lathe("col:#d9c9a0", X * Transform3D(Basis(Vector3.RIGHT, E90), Vector3(x + .05, .15 + r * .54 + .07, .0)), [Vector2(0, -.2), Vector2(.05, -.2), Vector2(.05, .2), Vector2(0, .2)], 8); x += .12
			else: var h := g.randf_range(.26, .42); var w := g.randf_range(.05, .1); k.cbox("col:" + cols[g.randi() % 6], X * at(Vector3(x + w / 2, .15 + r * .54 + h / 2, .02)), Vector3(w, h, .34), .008); x += w + .012

static func water(k: MeshKit, X: Transform3D, w: float, d: float, m := "water") -> void: k.quad(m, X * Vector3(-w / 2, 0, d / 2), X * Vector3(w / 2, 0, d / 2), X * Vector3(w / 2, 0, -d / 2), X * Vector3(-w / 2, 0, -d / 2), Vector2(0, d), Vector2(w, d), Vector2(w, 0), Vector2.ZERO)

static func gear(k: MeshKit, X: Transform3D, r: float, n: int, t := .3) -> void:
	var o: Array = []
	for i in n: for q: Array in [[-.25, .86], [-.14, 1.0], [.14, 1.0], [.25, .86]]: var a: float = TAU * (i + q[0]) / n; o.append(Vector2(cos(a), sin(a)) * r * q[1])
	o.append(o[0]); k.prism("steel", X, o, t); k.lathe("plate", X * Transform3D(Basis(Vector3.RIGHT, E90), Vector3(0, 0, t)), [Vector2(r * .62, -.05), Vector2(r * .6, .06), Vector2(r * .3, .08), Vector2(r * .26, .16), Vector2(0, .16)], 20)

# ------------------------------------------------------------------ rooms
static func props(b: StageBuilder, r: Dictionary, k: MeshKit) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var top := b._h(r); var cx := x + w / 2; var cz := z + d / 2
	match r.props:
		"trail":
			k.quad("flagstone", Vector3(cx - 1.7, .008, z + d), Vector3(cx + 1.7, .008, z + d), Vector3(cx + 1.7, .008, z), Vector3(cx - 1.7, .008, z), Vector2(0, d * .4), Vector2(1.36, d * .4), Vector2(1.36, 0), Vector2.ZERO)
			for q: Array in [[x + 1.5, z + 4.5], [x + w - 1.4, z + 8.5], [x + 1.4, z + 13.5]]: bamboo(k, Vector3(q[0], 0, q[1]), int(q[1])); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(1.2, 2, 1.2), 1.0)
			for q: Array in [[x + 2.6, z + 17.6], [x + w - 2.6, z + 17.6]]: stone_lantern(k, Vector3(q[0], 0, q[1])); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(.8, 2, .8), .55); b._lamp(Vector3(q[0], 1.6, q[1]), Color("#ffb060"), 1.0, 4.5)
			torii(k, at(Vector3(cx, 0, z + 11.0)), 5.2, 4.4); b._solid(Vector3(cx - 2.7, 0, z + 11.0), Vector3(.6, 3, .6)); b._solid(Vector3(cx + 2.7, 0, z + 11.0), Vector3(.6, 3, .6))
		"court":
			tree(k, Vector3(x + 2.4, 0, z + d - 3.0), 5.6, 3); k = b._put(k, Vector3(x + 2.4, 0, z + d - 3.0), Vector3(.7, 3, .7), .9); tree(k, Vector3(x + w - 2.6, 0, z + 3.2), 5.2, 8); k = b._put(k, Vector3(x + w - 2.6, 0, z + 3.2), Vector3(.7, 3, .7), .9)
			for i in 3: dummy_post(k, at(Vector3(x + 1.6, 0, z + 4.4 + i * 2.2), E90)); k = b._put(k, Vector3(x + 1.6, 0, z + 4.4 + i * 2.2), Vector3(.7, 1.8, .7), .6)
			drum(k, at(Vector3(x + w - 1.6, 0, z + d - 4.0), -E90)); k = b._put(k, Vector3(x + w - 1.6, 0, z + d - 4.0), Vector3(1.4, 2, 1.7), 1.0)
			for s: float in [-3.6, 3.6]: stone_lantern(k, Vector3(cx + s, 0, z + d - 1.5)); k = b._put(k, Vector3(cx + s, 0, z + d - 1.5), Vector3(.8, 2, .8), .55); b._lamp(Vector3(cx + s, 1.6, z + d - 2.0), Color("#ffb060"), 1.0, 4.5)
			_ring(k, Vector3(cx, 0, cz), 4.6, "#6b4a34")
			pagoda(k, at(Vector3(cx - 15, 0, z + d + 12)), 6.0, 4)
		"cloister":
			for i in 3: vase(k, Vector3(x + .55, 0, z + 3.6 + i * 5.2), i); k = b._put(k, Vector3(x + .55, 0, z + 3.6 + i * 5.2), Vector3(.5, 1, .5), .4)
		"bell":
			bell(k, at(Vector3(x + 3.0, 0, cz + 1.0), E90)); k = b._put(k, Vector3(x + 3.0, 0, cz + 1.0), Vector3(1.9, 3, 3.2), 1.8)
			drum(k, at(Vector3(x + w - 1.7, 0, z + 3.0), -E90)); k = b._put(k, Vector3(x + w - 1.7, 0, z + 3.0), Vector3(1.4, 2, 1.7), 1.0)
			for i in 2: burner(k, Vector3(x + w - 1.6, 0, z + 7.6 + i * 4.4)); k = b._put(k, Vector3(x + w - 1.6, 0, z + 7.6 + i * 4.4), Vector3(1.2, 1.1, 1.2), .8)
		"bridge": _chasm(b, r, k)
		"garden":
			var p := Vector3(x + 4.4, 0, z + 5.6)      # pond in a ring of stones
			water(k, at(p + Vector3(0, .03, 0)), 5.0, 6.4)
			for i in 20: var a := TAU * i / 20; boulder(k, p + Vector3(cos(a) * 2.75, -.12, sin(a) * 3.4), .34 + .12 * sin(i * 5.0), i)
			k = b._put(k, p, Vector3(5.2, 1.0, 6.4), .1)
			tree(k, Vector3(x + 2.2, 0, z + d - 2.6), 6.0, 5); k = b._put(k, Vector3(x + 2.2, 0, z + d - 2.6), Vector3(.7, 3, .7), .9); tree(k, Vector3(x + w - 2.4, 0, z + 2.6), 5.2, 12); k = b._put(k, Vector3(x + w - 2.4, 0, z + 2.6), Vector3(.7, 3, .7), .9)
			for q: Array in [[x + 7.8, z + 2.0], [x + w - 1.5, z + d - 5.6]]: stone_lantern(k, Vector3(q[0], 0, q[1]), 1.1); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(.8, 2, .8), .55); b._lamp(Vector3(q[0], 1.7, q[1]), Color("#ffb060"), 1.2, 5)
		"library":
			for i in 3: shelf(k, at(Vector3(x + 2.2 + i * 2.7, 0, z + .5)), 2.4); b._solid(Vector3(x + 2.2 + i * 2.7, 0, z + .45), Vector3(2.5, 2.3, .6)); b._thing(k, Vector3(x + 2.2 + i * 2.7, 0, z + .5), 1.3); k = MeshKit.new()
			for i in 2: shelf(k, at(Vector3(x + w - .5, 0, z + 3.4 + i * 3.0), -E90), 2.6); b._solid(Vector3(x + w - .45, 0, z + 3.4 + i * 3.0), Vector3(.6, 2.3, 2.7)); b._thing(k, Vector3(x + w - .5, 0, z + 3.4 + i * 3.0), 1.4); k = MeshKit.new()
			burner(k, Vector3(x + w - 2.2, 0, z + d - 2.0)); k = b._put(k, Vector3(x + w - 2.2, 0, z + d - 2.0), Vector3(1.2, 1.1, 1.2), .8)
		"summit":
			_ring(k, Vector3(cx, 0, cz), 6.6, "#8a2a1c"); _ring(k, Vector3(cx, 0, cz), 2.2, "#8a2a1c")
			torii(k, at(Vector3(cx, 0, z + d + 1.4)), 8.0, 6.4)
			for q: Array in [[x + 1.5, z + 1.6], [x + w - 1.5, z + 1.6], [x + 1.5, z + d - 1.6], [x + w - 1.5, z + d - 1.6]]: stone_lantern(k, Vector3(q[0], 0, q[1]), 1.45); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(1.2, 3, 1.2), .8); b._lamp(Vector3(q[0], 2.2, q[1]), Color("#ffa850"), 1.7, 7)
			for i in 6: tree(k, Vector3(x - 3.0 if i % 2 else x + w + 3.0, -.3, z + 3.5 + i * 3.4), 6.2, 30 + i); b._thing(k, Vector3(x - 3.0 if i % 2 else x + w + 3.0, 0, z + 3.5 + i * 3.4), 1.4); k = MeshKit.new()
		"vs_temple":
			_ring(k, Vector3(cx, 0, cz), 4.4, "#8a2a1c")
			pagoda(k, at(Vector3(cx - 5, 0, z + d + 13)), 7.0, 4); torii(k, at(Vector3(cx + 7.5, 0, z + d + 4.5), -.25), 5.4, 5.0); torii(k, at(Vector3(cx, 0, z - 6.0)), 7.0, 6.0); pagoda(k, at(Vector3(cx + 13, 0, z - 15)), 6.0, 3); zone(b, r, k); k = MeshKit.new()
			for q: Array in [[x - 2.6, z + 2.0], [x - 3.0, z + d - 1.0], [x + w + 2.6, z + 1.0], [x + w + 3.0, z + d - 2.0], [cx + 2.4, z + d + 3.2], [cx - 7.6, z - 3.4], [cx + 7.0, z - 3.6]]: tree(k, Vector3(q[0], 0, q[1]), 6.0, int(q[0] * 7 + q[1])); b._thing(k, Vector3(q[0], 0, q[1]), 1.3); k = MeshKit.new()
			for q: Array in [[x - .9, z - .9], [x + w + .9, z - .9], [x - .9, z + d + .9], [x + w + .9, z + d + .9]]: stone_lantern(k, Vector3(q[0], 0, q[1]), 1.3); b._thing(k, Vector3(q[0], 0, q[1]), .7); k = MeshKit.new(); b._lamp(Vector3(q[0], 2.0, q[1]), Color("#ffa850"), 1.5, 7)
		"vs_roof": _rooftop(b, r, k); k = MeshKit.new()
		"vs_foundry": _foundry(b, r, k); k = MeshKit.new()
	zone(b, r, k)

static func zone(b: StageBuilder, r: Dictionary, k: MeshKit) -> void:
	if k.parts.size(): b.zones[r.id].add_child(k.build(true))

static func vase(k: MeshKit, c: Vector3, i: int) -> void:
	k.cbox("wood", at(c + Vector3(0, .22, 0)), Vector3(.5, .44, .5), .03); k.lathe("col:" + ["#2f5a6a", "#c9c4b4", "#6a2a22"][i % 3], at(c + Vector3(0, .44, 0)), [Vector2(.09, 0), Vector2(.19, .12), Vector2(.21, .3), Vector2(.12, .5), Vector2(.07, .58), Vector2(.11, .66), Vector2(.08, .66)], 18); card(k, "blossom" if i % 2 == 0 else "bamboo", c + Vector3(0, 1.45, 0), .42, Basis(Vector3.UP, .8))

static func _ring(k: MeshKit, c: Vector3, r: float, col: String) -> void:
	for s in 64:
		var a0 := TAU * s / 64; var a1 := TAU * (s + 1) / 64; var P := func(q: float, a: float) -> Vector3: return c + Vector3(cos(a) * q, .012, sin(a) * q)
		k.quad("col:" + col, P.call(r, a0), P.call(r, a1), P.call(r + .16, a1), P.call(r + .16, a0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)

## The gorge under the bridge: rock on both sides, a waterfall, the river far below, and the arch that carries the deck.
static func _chasm(b: StageBuilder, r: Dictionary, k: MeshKit) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var cx := x + w / 2
	for s: float in [-1.0, 1.0]:      # cliffs at both ends of the gorge, seen from the bridge
		var c := MeshKit.new()
		for q: Array in [[z - .4, 1.0], [z + d + .4, -1.0]]:
			var pr := [[0.0, -24.0], [1.6, -17.0], [.4, -11.0], [1.4, -6.0], [.2, -2.6], [.0, -.03]]
			for i in 7:
				var xa := cx + s * (w / 2 + .4 + i * 5.0); var xb := cx + s * (w / 2 + .4 + (i + 1) * 5.0)
				for j in pr.size() - 1:
					var P := func(xx: float, t: Array) -> Vector3: return Vector3(xx, t[1], q[0] + q[1] * (t[0] + .7 * sin(xx * .9 + t[1])) * (0.0 if t[1] > -.1 else 1.0))
					var A: Vector3 = P.call(xa, pr[j]); var B: Vector3 = P.call(xb, pr[j]); var C: Vector3 = P.call(xb, pr[j + 1]); var D: Vector3 = P.call(xa, pr[j + 1])
					if s * q[1] < 0: var t := A; A = B; B = t; t = C; C = D; D = t
					c.quad("rock", A, B, C, D, Vector2(A.x, -A.y) * .2, Vector2(B.x, -B.y) * .2, Vector2(C.x, -C.y) * .2, Vector2(D.x, -D.y) * .2, 1)
				var g0 := Vector3(minf(xa, xb), -.03, q[0]); var g1 := Vector3(maxf(xa, xb), -.03, q[0] - q[1] * 9.0)
				c.quad("grass", Vector3(g0.x, g0.y, maxf(g0.z, g1.z)), Vector3(g1.x, g0.y, maxf(g0.z, g1.z)), Vector3(g1.x, g0.y, minf(g0.z, g1.z)), Vector3(g0.x, g0.y, minf(g0.z, g1.z)), Vector2(xa, 0) * .3, Vector2(xb, 0) * .3, Vector2(xb, 9) * .3, Vector2(xa, 9) * .3)
				if i % 2 == 0 and i > 1: pine(c, Vector3((xa + xb) / 2, -.1, q[0] - q[1] * 2.6), 6.5 + sin(i * 3.0), i)
		c.quad("falls", Vector3(cx + s * 17 - 2.2, -23, z + d - 1.2), Vector3(cx + s * 17 + 2.2, -23, z + d - 1.2), Vector3(cx + s * 17 + 2.2, 0, z + d - .3), Vector3(cx + s * 17 - 2.2, 0, z + d - .3), Vector2(0, 5), Vector2(1, 5), Vector2(1, 0), Vector2.ZERO) if s > 0 else null
		b.zones[r.id].add_child(c.build(false))
	water(k, at(Vector3(cx, -23.5, z + d / 2)), 90, d + 4)
	for s: float in [-1.0, 1.0]:      # arch ribs
		var pts: Array = []
		for i in 13: var t := i / 12.0; pts.append(Vector3(cx + s * w * .36, -.55 - 6.5 * pow(absf(t * 2 - 1), 2.2), z + t * d))
		for i in 12: k.pipe("concrete", [pts[i], pts[i + 1]], .45, 8)
		for i in range(1, 12): if pts[i].y < -1.2: k.pipe("concrete", [pts[i], Vector3(pts[i].x, -.2, pts[i].z)], .16, 7)
	k.quad("wood", Vector3(x - .4, -.04, z), Vector3(x + w + .4, -.04, z), Vector3(x + w + .4, -.04, z + d), Vector3(x - .4, -.04, z + d), Vector2.ZERO, Vector2(2.4, 0), Vector2(2.4, d * .4), Vector2(0, d * .4))
	for i in 4:
		for s: float in [-1.0, 1.0]: var p := Vector3(cx + s * (w / 2 + .15), 1.55, z + 3.4 + i * 6.5); k.pipe("wood", [p - Vector3(0, .8, 0), p + Vector3(0, .9, 0), p + Vector3(-s * .5, .9, 0)], .05, 7, .12); paper_lantern(k, p + Vector3(-s * .5, .42, 0), .2)
	b._lamp(Vector3(cx, 2.0, z + 7), Color("#ffa850"), 1.0, 8); b._lamp(Vector3(cx, 2.0, z + 19), Color("#ffa850"), 1.0, 8)

## Roof of a tower at night: the fence round the fight, machinery and a big sign outside it.
static func _rooftop(b: StageBuilder, r: Dictionary, k: MeshKit) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var cx := x + w / 2; var g := 6.0
	for q: Array in [[Vector3(cx, 0, z - g), w + g * 2, 0.0], [Vector3(cx, 0, z + d + g), w + g * 2, 0.0], [Vector3(x - g, 0, z + d / 2), d + g * 2, E90], [Vector3(x + w + g, 0, z + d / 2), d + g * 2, E90]]:      # parapet
		k.prism("concrete", at(q[0], q[2]) * side(q[1] + .6), [Vector2(.2, -14), Vector2(.2, .85), Vector2(.3, .9), Vector2(.3, 1.05), Vector2(-.3, 1.05), Vector2(-.3, .9), Vector2(-.2, .85), Vector2(-.2, -14), Vector2(.2, -14)], q[1] + .6, false)
	for q: Array in [[x + 2.5, z + d + 2.6, 0.0], [x + 6.2, z + d + 2.8, 0.0], [x + w + 2.6, z + 3.0, E90], [x - 2.8, z + d - 3.4, E90], [x + w - 3.2, z - 2.8, 0.0]]:      # air units with fans
		var X := at(Vector3(q[0], 0, q[1]), q[2]); k.cbox("trainmetal", X * at(Vector3(0, .85, 0)), Vector3(2.4, 1.3, 1.7), .08); k.cbox("steel", X * at(Vector3(0, .12, 0)), Vector3(2.2, .2, 1.4), .03)
		k.lathe("steel", X * at(Vector3(-.5, 1.5, 0)), [Vector2(.62, 0), Vector2(.66, .22), Vector2(.6, .24), Vector2(.58, .06), Vector2(.0, .06)], 22)
		for i in 5: k.quad("steel", X * (Vector3(-.5, 1.6, 0) + Basis(Vector3.UP, i * TAU / 5) * Vector3(.05, 0, .04)), X * (Vector3(-.5, 1.6, 0) + Basis(Vector3.UP, i * TAU / 5) * Vector3(.52, .05, .15)), X * (Vector3(-.5, 1.6, 0) + Basis(Vector3.UP, i * TAU / 5) * Vector3(.54, -.02, -.12)), X * (Vector3(-.5, 1.6, 0) + Basis(Vector3.UP, i * TAU / 5) * Vector3(.05, 0, -.04)), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		for i in 7: k.cbox("steel", X * at(Vector3(.62, .5 + i * .13, .86)), Vector3(.9, .05, .05), .01)
		k.pipe("steel", [X * Vector3(1.2, .6, 0), X * Vector3(1.6, .6, 0), X * Vector3(1.6, .05, 0)], .07, 8); b._thing(k, Vector3(q[0], 0, q[1]), 1.5); k = MeshKit.new()
	# water tower
	var T := Vector3(x + w - 1.0, 0, z + d + 3.6)
	for i in 4: var a := TAU * i / 4 + .78; k.pipe("steel", [T + Vector3(cos(a) * 1.5, 0, sin(a) * 1.5), T + Vector3(cos(a) * 1.1, 2.9, sin(a) * 1.1)], .08, 7); var c := TAU * (i + 1) / 4 + .78; k.pipe("steel", [T + Vector3(cos(a) * 1.4, .6, sin(a) * 1.4), T + Vector3(cos(c) * 1.15, 2.6, sin(c) * 1.15)], .03, 5)
	k.lathe("wood", at(T + Vector3(0, 2.9, 0)), [Vector2(1.55, 0), Vector2(1.6, .1), Vector2(1.5, 2.5)], 20, 4); k.lathe("rooftile", at(T + Vector3(0, 5.4, 0)), [Vector2(1.72, -.05), Vector2(.9, .7), Vector2(0, 1.15)], 20, 6)
	for y: float in [3.2, 4.0, 4.8]: k.lathe("steel", at(T), [Vector2(1.61, y), Vector2(1.63, y + .04), Vector2(1.6, y + .08)], 20)
	b._thing(k, T, 1.9); k = MeshKit.new()
	for q: Array in [[Vector3(cx - 2.5, 0, z + d + 5.2), PI, 6], [Vector3(cx + 1.0, 0, z - 5.2), 0.0, 5]]:      # big signs on steel frames, facing the fight
		var X := at(q[0], q[1])
		for s: float in [-3.4, 0.0, 3.4]: k.pipe("steel", [X * Vector3(s, 0, 0), X * Vector3(s, 6.4, 0)], .1, 8); k.pipe("steel", [X * Vector3(s, 5.0, -.1), X * Vector3(s, 0, -1.6)], .06, 6)
		RailKit.sign_box(k, X * at(Vector3(0, 2.5, .15)), q[2], 7.6); RailKit.sign_box(k, X * at(Vector3(0, 3.8, .15)), 0 if q[2] == 6 else 7, 7.6)
		for i in 2: RailKit.poster(k, X * at(Vector3(-2.5 + i * 5.0, 5.0, .2)), i * 2 + (2 if q[2] == 6 else 4), 1.9)
		for y: float in [2.42, 3.62, 4.85]: k.cbox("glow:#ff4fb0" if q[2] == 6 else "glow:#4fe0ff", X * at(Vector3(0, y, .3)), Vector3(8.0, .05, .05), .01)
	k.cbox("concrete", at(Vector3(x - 3.6, 1.5, z + 3.0)), Vector3(3.0, 3.0, 3.4), .06); k.cbox("steel", at(Vector3(x - 2.06, 1.1, z + 3.0)), Vector3(.1, 2.1, 1.1), .03); k.cbox("glow:#ffd9a0", at(Vector3(x - 2.02, 2.5, z + 3.0)), Vector3(.1, .16, .5), .03); b._thing(k, Vector3(x - 3.6, 0, z + 3.0), 2.3); k = MeshKit.new()
	for i in 6: var p := Vector3(x + w + 4.6, 0, z + 2 + i * 1.7); k.pipe("trainmetal", [p, p + Vector3(0, 1.2 + (i % 3) * .3, 0), p + Vector3(.3, 1.2 + (i % 3) * .3, 0)], .1, 8, .1)
	k.quad("col:#c9c2a8", Vector3(cx - .1, .01, z + d - 2.4), Vector3(cx + .1, .01, z + d - 2.4), Vector3(cx + .1, .01, z + 2.4), Vector3(cx - .1, .01, z + 2.4), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN); _ring(k, Vector3(cx, 0, z + d / 2), 4.2, "#c9c2a8"); _ring(k, Vector3(cx, 0, z + d / 2), 1.4, "#c9c2a8")
	zone(b, r, k)

## Iron foundry: furnace mouths, a pouring ladle, slag channels and slow gears round the ring.
static func _foundry(b: StageBuilder, r: Dictionary, k: MeshKit) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var cx := x + w / 2; var cz := z + d / 2
	var done := func(kk: MeshKit, p: Vector3, n: Vector3) -> void:      # hidden together with the wall it hangs on
		var m := kk.build(true); b.zones[r.id].add_child(m); var t := Vector2(n.z, n.x) * 9.0; b._walls.append([m, p, n, Vector2(p.x, p.z) - t, Vector2(p.x, p.z) + t])
	for q: Array in [[Vector3(cx, 0, z + d - .1), PI], [Vector3(cx, 0, z + .1), 0.0]]:
		for s: float in [-4.4, 0.0, 4.4]:      # furnace mouths: an arch outline round the fire
			var X := at(q[0], q[1]) * at(Vector3(s, 0, 0)); var n := 10
			for i in n:
				var a0 := PI * i / n; var a1 := PI * (i + 1) / n; var I := func(a: float, rr: float, zz: float) -> Vector3: return X * Vector3(-cos(a) * rr, 1.0 + sin(a) * rr, zz)
				k.quad("lava", I.call(a0, 0.0, .12), I.call(a1, 0.0, .12), I.call(a1, .95, .12), I.call(a0, .95, .12), Vector2(.5, .5), Vector2(.5, .5), Vector2(.5 + cos(a1) * .5, .5 - sin(a1) * .5), Vector2(.5 + cos(a0) * .5, .5 - sin(a0) * .5))
				k.quad("brick", I.call(a1, .95, .3), I.call(a1, 1.3, .3), I.call(a0, 1.3, .3), I.call(a0, .95, .3), Vector2(i + 1, 0) * .3, Vector2(i + 1, .5) * .3, Vector2(i, .5) * .3, Vector2(i, 0) * .3); k.quad("brick", I.call(a0, .95, .1), I.call(a1, .95, .1), I.call(a1, .95, .3), I.call(a0, .95, .3), Vector2(i, 0) * .3, Vector2(i + 1, 0) * .3, Vector2(i + 1, .3) * .3, Vector2(i, .3) * .3)
			k.panel("lava", X * at(Vector3(0, .1, .12)), 1.9, .92); k.cbox("plate", X * at(Vector3(0, .1, .3)), Vector3(2.8, .3, .4), .05)
			for sx: float in [-1.12, 1.12]: k.cbox("brick", X * at(Vector3(sx, .55, .2)), Vector3(.36, 1.0, .24), .03)
			for i in 5: k.pipe("steel", [X * Vector3(-.7 + i * .35, .2, .24), X * Vector3(-.7 + i * .35, 1.5 + .3 * sin((i + .5) * .63), .24)], .035, 6)
		done.call(k, q[0], Vector3(0, 0, -1) if q[1] > 0 else Vector3(0, 0, 1)); k = MeshKit.new()
	for s: float in [-1.0, 1.0]:      # channels of slag behind a kerb along the side walls
		var xx := cx + s * (w / 2 - .62); k.quad("lava", Vector3(xx - .32, .05, z + d - .4), Vector3(xx + .32, .05, z + d - .4), Vector3(xx + .32, .05, z + .4), Vector3(xx - .32, .05, z + .4), Vector2(0, d), Vector2(.6, d), Vector2(.6, 0), Vector2.ZERO)
		k.prism("plate", Transform3D(Basis(), Vector3(xx - s * .42, 0, z + .3)), [Vector2(-.12, 0), Vector2(-.09, .24), Vector2(.09, .24), Vector2(.12, 0)], d - .6, false); b._solid(Vector3(xx, 0, cz), Vector3(1.0, 1.2, d))
		var gk := MeshKit.new()
		for i in 2: gear(gk, Transform3D(Basis(Vector3.UP, -s * E90), Vector3(cx + s * (w / 2 - .1), 3.0 + i * 1.2, cz - 1.7 + i * 2.7)), 1.45 - i * .35, 14 - i * 4)
		done.call(gk, Vector3(cx + s * w / 2, 0, cz), Vector3(-s, 0, 0))
	# ladle on chains, tipping a stream into a mould outside the ring
	var L := Vector3(cx - 3.6, 5.0, z + d - 2.4); k.lathe("plate", Transform3D(Basis(Vector3.BACK, .35), L), [Vector2(.0, -.9), Vector2(.6, -.85), Vector2(.85, -.3), Vector2(.95, .7), Vector2(1.05, .75), Vector2(1.05, .85), Vector2(.88, .85), Vector2(.85, .6), Vector2(0, .6)], 22); k.lathe("lava", Transform3D(Basis(Vector3.BACK, .35), L), [Vector2(.86, .66), Vector2(0, .68)], 18)
	for s: float in [-1.0, 1.0]: chain(k, L + Vector3(s * 1.05, .5, 0), 8.0 - L.y - .5)
	for q: Array in [[cx + 3.4, z + 2.2, 3.4], [cx + 4.6, z + 2.6, 4.2], [cx - 4.8, z + 2.0, 3.8]]: chain(k, Vector3(q[0], q[2], q[1]), 8.0 - q[2]); k.pipe("steel", [Vector3(q[0], q[2], q[1]), Vector3(q[0], q[2] - .2, q[1]), Vector3(q[0] + .16, q[2] - .3, q[1]), Vector3(q[0] + .2, q[2] - .14, q[1])], .035, 7, .08)
	_ring(k, Vector3(cx, 0, cz), 4.4, "#c46a1a")
	zone(b, r, k)

static func chain(k: MeshKit, p: Vector3, l: float) -> void:
	for i in int(l / .2):
		var c := p + Vector3(0, i * .2, 0); var o := Vector3(.05, 0, 0) if i % 2 else Vector3(0, 0, .05)
		k.pipe("steel", [c + Vector3(0, -.03, 0), c + o + Vector3(0, .02, 0), c + o + Vector3(0, .2, 0), c + Vector3(0, .25, 0), c - o + Vector3(0, .2, 0), c - o + Vector3(0, .02, 0), c + Vector3(0, -.03, 0)], .016, 4, .02)

# ------------------------------------------------------------------ far away
static func backdrop(kind: String) -> Node3D:
	var n := Node3D.new(); var g := RandomNumberGenerator.new(); g.seed = 9
	if kind == "city":
		var k := MeshKit.new()
		for i in 78:
			var a := TAU * i / 78.0 + g.randf_range(-.03, .03); var R := g.randf_range(34, 58) if i % 2 else g.randf_range(64, 105); var w := g.randf_range(6, 11) * R / 50.0; var h := g.randf_range(4, 26) * R / 55.0; var c := Vector3(cos(a) * R, -26, sin(a) * R); var X := at(c, -a + E90 + g.randf_range(-.3, .3))
			for s in (3 if h > 14 else 1):      # setbacks: each storey block narrower than the one below
				var ww := w * (1.0 - s * .24); var y0 := (26 + h) * (0.0 if s == 0 else .62 + (s - 1) * .24); var y1: float = (26.0 + h) * (1.0 if h <= 14 else [.62, .86, 1.0][s]); var ou := Vector2(g.randi() % 8, g.randi() % 8) / 8.0
				for f in 4:
					var Y := X * Transform3D(Basis(Vector3.UP, f * E90), Vector3.ZERO); var u := ww / 44.0; k.quad("city", Y * Vector3(-ww / 2, y0, ww / 2), Y * Vector3(ww / 2, y0, ww / 2), Y * Vector3(ww / 2, y1, ww / 2), Y * Vector3(-ww / 2, y1, ww / 2), ou + Vector2(0, -y0 / 44.0), ou + Vector2(u, -y0 / 44.0), ou + Vector2(u, -y1 / 44.0), ou + Vector2(0, -y1 / 44.0))
				k.quad("flat:#0a0d18", X * Vector3(-ww / 2, y1, ww / 2), X * Vector3(ww / 2, y1, ww / 2), X * Vector3(ww / 2, y1, -ww / 2), X * Vector3(-ww / 2, y1, -ww / 2), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
			if h > 14: k.pipe("flat:#141a2c", [X * Vector3(0, 26 + h, 0), X * Vector3(0, 26 + h * 1.3, 0)], .14, 4); k.lathe("flat:#ff3a30", X * at(Vector3(0, 26 + h * 1.3, 0)), [Vector2(.22, 0), Vector2(.3, .2), Vector2(0, .5)], 6)
			if i % 9 == 4: var Z := at(Vector3(cos(a) * (R - w * .8), h * .55, sin(a) * (R - w * .8)), -a - E90); k.panel("signs", Z, w * 1.1, w * .14, 0, (5 + i % 3) / 8.0, 1, (6 + i % 3) / 8.0)
		n.add_child(k.build(false))
	elif kind == "peaks":
		for l in 4:      # ridges, paler with distance
			var k := MeshKit.new(); var R: float = [150.0, 115.0, 82.0, 56.0][l]; var H: float = [44.0, 31.0, 20.0, 9.0][l]; var col: String = "flat:#" + ["b5654f", "8a4650", "5a3048", "2d2030"][l]; var N := 120; var ph := l * 11.3
			var top := func(i: int) -> float: var a := TAU * (i % N) / N; return H * (.42 + .3 * absf(sin(a * 3 + ph)) + .24 * absf(sin(a * 7.0 + ph * 2)) + .13 * absf(sin(a * 17 + ph)) + .07 * absf(sin(a * 41 + ph)))
			for i in N: var a0 := TAU * i / N; var a1 := TAU * (i + 1) / N; k.quad(col, Vector3(cos(a0) * R, -30, sin(a0) * R), Vector3(cos(a1) * R, -30, sin(a1) * R), Vector3(cos(a1) * R, top.call(i + 1), sin(a1) * R), Vector3(cos(a0) * R, top.call(i), sin(a0) * R), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
			n.add_child(k.build(false))
		var s := MeshKit.new()      # low sun
		for i in 40: var a0 := TAU * i / 40; var a1 := TAU * (i + 1) / 40; s.quad("flat:#ffe0a0", Vector3(0, 0, 0), Vector3(cos(a1), sin(a1), 0) * 9, Vector3(cos(a0), sin(a0), 0) * 9, Vector3.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		var m := s.build(false); m.position = Vector3(-52, 46, 146); n.add_child(m)
	return n
