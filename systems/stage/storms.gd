class_name Storms extends RefCounted
## Rooms of stages 6 and 7: Storm Harbor and Frost Ridge. Drawn from outlines with MeshKit, like Places and Heights.

const E90 := PI / 2
const SEA := -3.2
static func at(p: Vector3, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), p)

# ------------------------------------------------------------------ walls
## Wall outlines: [distance into the room, height, material of the band above].
static func section(style: String, top: float) -> Array:
	match style:
		"quay": return [[.24, 0.0, "hazard"], [.24, .2, "concrete"], [-.1, .2, "concrete"], [-.16, .12, "concrete"], [-.2, SEA, "concrete"]]
		"gangway": return [[.06, 0.0, "steel"], [.06, .16, "steel"], [-.04, .16, "steel"], [-.04, -.34, "steel"]]
		"bulwark": return [[.14, 0.0, "hull"], [.14, .1, "hull"], [.02, .16, "hull"], [.02, 1.02, "steel"], [.12, 1.06, "steel"], [.12, 1.16, "steel"], [-.16, 1.16, "steel"], [-.16, 1.02, "hull"], [-.1, 1.0, "hull"], [-.1, -2.2, "hull"]]
		"bulkhead": return [[.1, 0.0, "col:#7a2a1e"], [.1, .42, "col:#7a2a1e"], [.0, .5, "hull"], [.0, 2.5, "steel"], [.1, 2.56, "steel"], [.1, 2.7, "steel"], [.0, 2.76, "hull"], [.0, top - .5, "steel"], [.3, top - .2, "steel"], [.3, top, "steel"]]
		"icecliff": return [[.5, 0.0, "snow"], [.3, .35, "rock"], [.16, 1.1, "rock"], [.34, 1.9, "ice"], [.06, 2.8, "ice"], [.1, 3.6, "rock"], [-.5, 4.5, "snow"], [-1.3, 5.2, "snow"], [-4.0, 5.8, "snow"]]
		"snowbank": return [[.5, 0.0, "snow"], [.3, .3, "ice"], [.12, .8, "snow"], [-.2, 1.15, "snow"], [-1.2, 1.35, "snow"], [-4.5, .9, "snow"], [-9.0, -5.0, "snow"]]
		"lab": return [[.06, 0.0, "col:#3a4450"], [.06, .22, "glow:#58d8ff"], [.05, .26, "col:#3a4450"], [.0, .34, "col:#74828f"], [.0, 1.2, "col:#5a6874"], [.05, 1.24, "col:#5a6874"], [.05, 1.34, "col:#8592a0"], [.0, 1.4, "col:#8592a0"], [.0, top - .9, "col:#5a6874"], [.14, top - .7, "glow:#bfeaff"], [.16, top - .62, "col:#8a98a4"], [.5, top - .1, "col:#8a98a4"], [.5, top, "col:#8a98a4"]]
		"icecave": return [[.5, 0.0, "ice"], [.14, .7, "ice"], [.3, 1.5, "ice"], [.02, 2.4, "ice"], [.3, 3.2, "ice"], [.8, 4.0, "ice"], [1.6, top, "ice"]]
	return []

static func dress(k: MeshKit, style: String, a: Vector3, dir: Vector3, n: Vector3, L: float, top: float) -> void:
	var yaw := atan2(n.x, n.z); var B := Basis(Vector3.UP, yaw)
	match style:
		"quay":      # mooring posts and old tyres over the edge
			for i in int(L / 4.6):
				var p := a + dir * (2.3 + i * 4.6) + n * .1; bollard(k, p + Vector3(0, .2, 0)); var q := a + dir * (1.0 + i * 4.6) - n * .26 + Vector3(0, -.35, 0)
				k.lathe("rubber", Transform3D(B * Basis(Vector3.RIGHT, E90), q), [Vector2(.2, -.11), Vector2(.4, -.13), Vector2(.47, -.06), Vector2(.47, .06), Vector2(.4, .13), Vector2(.2, .11), Vector2(.2, -.11)], 18); k.pipe("col:#4a4038", [q + Vector3(0, .4, 0), q + Vector3(0, .62, 0), q + n * .4 + Vector3(0, .6, 0)], .025, 6, .06)
		"gangway", "bulwark":
			var base := 1.12 if style == "bulwark" else .12; var hi := .55 if style == "bulwark" else 1.0; var c := maxi(1, roundi(L / 2.0)); var o := -n * .02
			for i in c + 1: k.pipe("col:#d8dde2", [a + dir * (i * L / c) + o + Vector3(0, base, 0), a + dir * (i * L / c) + o + Vector3(0, base + hi, 0)], .032, 7)
			for y: float in ([.28, .55] if style == "bulwark" else [.36, .68, 1.0]): k.pipe("col:#d8dde2", [a + o + Vector3(0, base + y, 0), a + dir * L + o + Vector3(0, base + y, 0)], .026, 7)
			if style == "bulwark":
				for i in int(L / 2.4): k.prism("steel", Transform3D(Basis(n, Vector3.UP, n.cross(Vector3.UP)), a + dir * (1.2 + i * 2.4)), [Vector2(0, 0), Vector2(.42, 0), Vector2(.06, 1.0), Vector2(0, 1.0), Vector2(0, 0)], .06)
				for i in int(L / 7.0): ring_buoy(k, Transform3D(B, a + dir * (3.4 + i * 7.0) + n * .08 + Vector3(0, .62, 0)))
		"bulkhead":
			for i in int(L / 2.6) + 1:      # frames: T-bars curving into the deck above
				var p := a + dir * clampf(i * 2.6, .2, L - .2); k.prism("steel", Transform3D(Basis(n, Vector3.UP, n.cross(Vector3.UP)), p), [Vector2(0, 0), Vector2(.34, 0), Vector2(.24, .5), Vector2(.2, top - 1.3), Vector2(.34, top - .7), Vector2(.8, top - .1), Vector2(.8, top), Vector2(0, top), Vector2(0, 0)], .09)
			for i in int(L / 2.6): porthole(k, Transform3D(B, a + dir * (1.3 + i * 2.6) + n * .01 + Vector3(0, 1.72, 0)), (i + int(a.x)) % 3 != 1)
			for q: Array in [[2.96, .09, "col:#b8902a"], [3.2, .06, "col:#2f6a8a"], [3.38, .05, "steel"]]:
				if q[0] < top - .6 and L > 2.0: k.pipe(q[2], [a + dir * .3 + n * .3 + Vector3(0, q[0], 0), a + dir * (L - .3) + n * .3 + Vector3(0, q[0], 0)], q[1], 9)
		"icecliff":
			for i in int(L / 2.2):
				var p := a + dir * (1.1 + i * 2.2 + sin(i * 5.7 + a.x) * .5); drift(k, p + n * .55, .9 + .4 * absf(sin(i * 3.3)), i + int(a.z))
				for j in 4: icicle(k, p + dir * (j * .5 - .7) + n * .12 + Vector3(0, 3.5 - .1 * (j % 2), 0), .35 + .55 * absf(sin(i * 4.1 + j * 2.3)))
				if i % 2: pine(k, p - n * 1.7 + Vector3(0, 4.6, 0), 3.6 + sin(i * 2.0), i)
		"snowbank":
			for i in int(L / 2.6):
				var p := a + dir * (1.3 + i * 2.6 + sin(i * 4.7 + a.x) * .6); drift(k, p + n * .4, .7 + .4 * absf(sin(i * 2.3)), i + int(a.z))
				if i % 2: pine(k, p - n * (2.2 + absf(sin(i * 1.3)) * 2.0) + Vector3(0, .9, 0), 3.0 + 1.4 * absf(sin(i * 2.0)), i + 3)
				else: Places.boulder(k, p - n * .9 + Vector3(0, 1.1, 0), .5 + .3 * absf(sin(i * 3.1)), i)
		"lab":
			for i in int(L / 2.2) + 1: k.cbox("col:#8a98a4", Transform3D(B, a + dir * clampf(i * 2.2, .12, L - .12) + n * .03 + Vector3(0, top / 2 - .1, 0)), Vector3(.1, top - .9, .08), .02)
			for i in int(L / 2.2):
				var X := Transform3D(B, a + dir * (1.1 + i * 2.2) + n * .05)
				if i % 3 == 1 and L > 5.0: k.cbox("col:#2a323c", X * at(Vector3(0, 2.1, 0)), Vector3(1.5, .95, .08), .03); k.panel("screen", X * at(Vector3(0, 1.68, .05)), 1.38, .84, (i % 3) / 3.0, 0, (i % 3) / 3.0 + .3333, 1)
				elif i % 3 == 2:
					for j in 3: k.cbox("col:#aab6c0", X * at(Vector3(0, 1.66 + j * .34, .02)), Vector3(1.3, .26, .06), .02); k.cbox("glow:#58d8ff" if j != 1 else "glow:#ffb04a", X * at(Vector3(.52, 1.66 + j * .34, .06)), Vector3(.1, .05, .02), .005)
		"icecave":
			for i in int(L / 1.7):
				var p := a + dir * (.9 + i * 1.7); crystal(k, p + n * (.45 + .2 * sin(i * 3.7)), .7 + .8 * absf(sin(i * 2.3 + a.x)), i + int(a.z), i % 4 == 1)
				for j in 3: icicle(k, p + dir * (j * .5) + n * (.9 + .5 * absf(sin(i * 1.9 + j))) + Vector3(0, top - .35, 0), .5 + 1.0 * absf(sin(i * 2.7 + j * 1.7)))

# ------------------------------------------------------------------ pieces
static func bollard(k: MeshKit, p: Vector3) -> void: k.lathe("col:#23272e", at(p), [Vector2(.3, 0), Vector2(.3, .05), Vector2(.17, .1), Vector2(.16, .4), Vector2(.27, .5), Vector2(.25, .6), Vector2(0, .64)], 14)
static func ring_buoy(k: MeshKit, X: Transform3D) -> void:
	for i in 8:
		for j in 8:
			var P := func(u: int, v: int) -> Vector3: var A := TAU * u / 8.0 / 4.0 + i * TAU / 8.0; var q := TAU * v / 8.0; return X * Vector3(cos(A) * (.3 + cos(q) * .08), sin(A) * (.3 + cos(q) * .08), .06 + sin(q) * .07)
			for t in 4: k.quad("col:#e8482e" if i % 2 else "col:#f0ece2", P.call(t, j), P.call(t + 1, j), P.call(t + 1, j + 1), P.call(t, j + 1), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, 1)
static func porthole(k: MeshKit, X: Transform3D, lit: bool) -> void:
	var Y := X * Transform3D(Basis(Vector3.RIGHT, E90), Vector3.ZERO); k.lathe("col:#b8902a", Y, [Vector2(.38, .0), Vector2(.35, .08), Vector2(.28, .08), Vector2(.25, .03)], 20); k.lathe("glow:#3d5f7c" if lit else "col:#0c1420", Y, [Vector2(.25, .03), Vector2(0, .035)], 20)
	for i in 6: var a := TAU * i / 6; k.lathe("steel", X * Transform3D(Basis(Vector3.RIGHT, E90), Vector3(cos(a) * .305, sin(a) * .305, .08)), [Vector2(.025, 0), Vector2(.02, .02), Vector2(0, .025)], 6)
static func icicle(k: MeshKit, p: Vector3, l: float) -> void: k.lathe("ice", at(p, l * 9.0), [Vector2(0, -l), Vector2(.03 + l * .02, -l * .55), Vector2(.05 + l * .05, 0)], 6, .6)
static func drift(k: MeshKit, p: Vector3, s: float, sd: int) -> void:
	k.lathe("snow", Transform3D(Basis(Vector3.UP, sd * 1.7).scaled(Vector3(1.5 * s, .55 * s, .8 * s)), p - Vector3(0, .05, 0)), [Vector2(1.0, 0), Vector2(.82, .28), Vector2(.52, .56), Vector2(.22, .72), Vector2(0, .76)], 14, 2)
static func crystal(k: MeshKit, p: Vector3, h: float, sd: int, lit := false) -> void:
	for i in 4:
		var t := sd * 1.9 + i * 1.6; var hh := h * (1.0 if i == 0 else .5 + .2 * sin(t)); var lean := .0 if i == 0 else .5; var B := Basis(Vector3(cos(t), 0, sin(t)), lean) * Basis(Vector3.UP, t); var r := .12 * h + .06
		k.lathe("ice", Transform3D(B, p), [Vector2(r * .8, -.1), Vector2(r, hh * .6), Vector2(0, hh)], 6, .8)
## Snow-laden fir: tiers of drooping branches drawn as one turned outline each.
static func pine(k: MeshKit, c: Vector3, h: float, sd: int) -> void:
	k.pipe("wood", [c, c + Vector3(0, h * .4, 0)], h * .035, 7)
	for i in 5:
		var y := h * (.16 + i * .165); var r := h * (.27 - i * .046); var X := at(c + Vector3(0, y, 0), sd + i * .7)
		for s in 9:      # a ragged skirt: every branch has its own droop and its own cap of snow
			var a0 := TAU * s / 9; var a1 := TAU * (s + 1) / 9; var am := (a0 + a1) / 2; var q := r * (.86 + .22 * sin(s * 2.7 + sd + i)); var T := X * Vector3(0, h * .24, 0)
			var L := X * Vector3(cos(a0) * q * .72, .02, -sin(a0) * q * .72); var R := X * Vector3(cos(a1) * q * .72, .02, -sin(a1) * q * .72); var M := X * Vector3(cos(am) * q, -h * .05, -sin(am) * q)
			k.quad("col:#1f4038", L, M, T, T, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ONE); k.quad("col:#1a362f", M, R, T, T, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ONE)
			var U := Vector3(0, .03, 0); k.quad("snow", L.lerp(T, .25) + U, M.lerp(T, .18) + U, T + U, T + U, Vector2.ZERO, Vector2(.3, 0), Vector2(.3, .3), Vector2(.3, .3)); k.quad("snow", M.lerp(T, .18) + U, R.lerp(T, .3) + U, T + U, T + U, Vector2.ZERO, Vector2(.3, 0), Vector2(.3, .3), Vector2(.3, .3))
## Fish drawn from the side, flat enough to lie on ice.
static func fish(k: MeshKit, X: Transform3D, s: float, c: String) -> void:
	k.prism(c, X * Transform3D(Basis(Vector3.RIGHT, -E90) * Basis().scaled(Vector3(s, s, s)), Vector3.ZERO), [Vector2(-.5, 0), Vector2(-.36, .12), Vector2(-.05, .17), Vector2(.24, .07), Vector2(.36, .03), Vector2(.5, .15), Vector2(.46, 0), Vector2(.5, -.15), Vector2(.36, -.03), Vector2(.24, -.07), Vector2(-.05, -.15), Vector2(-.36, -.1), Vector2(-.5, 0)], .09)
static func stall(b: StageBuilder, k: MeshKit, p: Vector3, yaw: float, L: float) -> void:
	var X := at(p, yaw); k.prism("wood", X * RailKit.side(L), [Vector2(-.45, 0), Vector2(-.45, .98), Vector2(.45, .74), Vector2(.45, 0), Vector2(-.45, 0)], L); k.prism("snow", X * RailKit.side(L - .1), [Vector2(-.4, .95), Vector2(-.3, 1.06), Vector2(0, .99), Vector2(.3, .86), Vector2(.4, .74), Vector2(-.4, .95)], L - .1)
	for i in int(L / .42):
		for j in 2: fish(k, X * Transform3D(Basis(Vector3.RIGHT, .27), Vector3(-L / 2 + .3 + i * .42, 1.03 - j * .13, -.16 + j * .4)) * at(Vector3.ZERO, E90 + .25 * sin(i * 2.1 + j)), .46, ["col:#9fb4c4", "col:#c86a4a", "col:#6f8aa0"][(i + j * 2) % 3])
	for s: float in [-1.0, 1.0]: k.pipe("steel", [X * Vector3(s * (L / 2 - .05), 0, -.4), X * Vector3(s * (L / 2 - .05), 2.45, -.4)], .03, 6)
	var n := int(L / .5)
	for i in n: k.quad("col:#1f5a7a" if i % 2 else "col:#e6e2d6", X * Vector3(-L / 2 + i * L / n, 2.16, .72), X * Vector3(-L / 2 + (i + 1) * L / n, 2.16, .72), X * Vector3(-L / 2 + (i + 1) * L / n, 2.5, -.42), X * Vector3(-L / 2 + i * L / n, 2.5, -.42), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	b._solid(p, Vector3(L, 1.1, .9) if absf(sin(yaw)) < .5 else Vector3(.9, 1.1, L))
## Cargo hook hanging from a cable.
static func hook(k: MeshKit, p: Vector3, l: float) -> void:
	k.pipe("steel", [p + Vector3(0, .9, 0), p + Vector3(0, l, 0)], .03, 6); k.cbox("hazard", at(p + Vector3(0, .8, 0)), Vector3(.34, .5, .24), .05); k.pipe("steel", [p + Vector3(0, .56, 0), p + Vector3(0, .36, 0), p + Vector3(.24, .22, 0), p + Vector3(.2, -.06, 0), p + Vector3(-.08, -.12, 0), p + Vector3(-.2, .08, 0)], .055, 8, .1)
## Ship's diesel: a cast block with a row of heads, exhausts and a lit gauge.
static func engine(k: MeshKit, X: Transform3D, L: float) -> void:
	k.prism("col:#2f5a50", X * RailKit.side(L), [Vector2(-.95, 0), Vector2(-1.0, .3), Vector2(-.8, .45), Vector2(-.8, 1.3), Vector2(-.5, 1.72), Vector2(.5, 1.72), Vector2(.8, 1.3), Vector2(.8, .45), Vector2(1.0, .3), Vector2(.95, 0), Vector2(-.95, 0)], L)
	var n := int(L / .9)
	for i in n:
		var x := -L / 2 + (i + .5) * L / n; var H := X * at(Vector3(x, 1.7, 0)); k.lathe("steel", H, [Vector2(.34, 0), Vector2(.34, .16), Vector2(.28, .2), Vector2(.28, .44), Vector2(.2, .52), Vector2(0, .54)], 14); k.pipe("col:#b8902a", [X * Vector3(x, 1.95, .3), X * Vector3(x, 1.95, .72), X * Vector3(x, 1.3, .9)], .045, 7, .12)
		k.cbox("steel", X * at(Vector3(x, .9, .82)), Vector3(.6, .5, .06), .03); k.pipe("col:#7a3a1a", [X * Vector3(x, 1.9, -.25), X * Vector3(x, 2.5, -.5)], .09, 8)
	k.pipe("col:#7a3a1a", [X * Vector3(-L / 2 + .2, 2.55, -.5), X * Vector3(L / 2 - .2, 2.55, -.5), X * Vector3(L / 2 - .2, 4.8, -.5)], .2, 12, .3); k.lathe("steel", X * Transform3D(Basis(Vector3.FORWARD, E90), Vector3(-L / 2, .95, 0)), [Vector2(.0, -.3), Vector2(.7, -.28), Vector2(.72, -.02), Vector2(.0, 0)], 24)
	k.cbox("col:#1c2228", X * at(Vector3(L / 2 - .5, 1.5, .78)), Vector3(.6, .44, .1), .03)
	for i in 3: k.lathe("glow:#ffd070", X * Transform3D(Basis(Vector3.RIGHT, E90), Vector3(L / 2 - .7 + i * .2, 1.5, .835)), [Vector2(.07, 0), Vector2(0, .01)], 12)
## Glass sleeper with somebody frozen inside.
static func sleeper(b: StageBuilder, k: MeshKit, p: Vector3) -> void:
	k.lathe("col:#8a98a4", at(p), [Vector2(.78, 0), Vector2(.78, .2), Vector2(.66, .34), Vector2(.62, .5), Vector2(.5, .5)], 22); k.lathe("glow:#6fd8ff", at(p), [Vector2(.63, .4), Vector2(.63, .46)], 22); k.lathe("glass", at(p), [Vector2(.56, .5), Vector2(.56, 2.4)], 22)
	k.lathe("col:#8a98a4", at(p), [Vector2(.5, 2.4), Vector2(.64, 2.4), Vector2(.68, 2.6), Vector2(.5, 2.8), Vector2(.2, 2.9), Vector2(.14, 3.6)], 22); k.lathe("glow:#a8ecff", at(p), [Vector2(.48, 2.395), Vector2(0, 2.39)], 18)
	k.lathe("ice", at(p), [Vector2(.3, .5), Vector2(.2, .8), Vector2(.16, 1.2), Vector2(.28, 1.6), Vector2(.3, 1.8), Vector2(.08, 1.9), Vector2(.14, 2.04), Vector2(.1, 2.2), Vector2(0, 2.24)], 9, .6)
	for i in 3: var a := TAU * i / 3.0 + .4; k.pipe("col:#3a4450", [p + Vector3(cos(a) * .66, .3, sin(a) * .66), p + Vector3(cos(a) * .66, 2.5, sin(a) * .66)], .03, 6)

# ------------------------------------------------------------------ rooms
static func props(b: StageBuilder, r: Dictionary) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var top := b._h(r); var cx := x + w / 2; var cz := z + d / 2; var k := MeshKit.new()
	match r.props:
		# ---------------------------------------------------------------- Storm Harbor
		"pier":
			for q: Array in [[x + 1.9, z + 4.6, "#2f5a7a"], [x + 1.9, z + 16.4, "#a8482a"]]: var p := Vector3(q[0], 0, q[1]); b.container(k, p, 0.0, q[2]); b.container(k, p + Vector3(.1, 2.62, .2), .03, "#4a6a4a" if q[1] < z + 9 else "#c9a24a"); k = b._put(k, p, Vector3(2.5, 2.6, 6.1), 1.5)
			for i in 2:      # dockside crane striding over the pier
				var zz := z + 10.6; var xx := x + .5 if i == 0 else x + w - .6
				for s: float in [-1.0, 1.0]: k.pipe("col:#d8a326", [Vector3(xx, 0, zz + s * 1.5), Vector3(xx, 7.4, zz + s * .7)], .17, 9); k.pipe("col:#d8a326", [Vector3(xx, 1.2 + (s + 1) * 1.2, zz - 1.36), Vector3(xx, 4.4 + (s + 1) * 1.0, zz + 1.0)], .07, 7)
				b._solid(Vector3(xx, 0, zz), Vector3(.5, 3, 3.4))
			for s: float in [-.7, .7]:
				k.pipe("col:#d8a326", [Vector3(x - 3, 7.4, z + 10.6 + s), Vector3(x + w + 9, 7.4, z + 10.6 + s)], .15, 8)
				for i in 14: k.pipe("col:#d8a326", [Vector3(x - 3 + i * 1.86, 7.4, z + 10.6 + s), Vector3(x - 3 + (i + 1) * 1.86, 8.5 if i % 2 == 0 else 7.4, z + 10.6)], .05, 5)
			k.pipe("col:#d8a326", [Vector3(x - 3, 8.5, z + 10.6), Vector3(x + w + 9, 8.5, z + 10.6)], .1, 7); hook(k, Vector3(x + w + 3.4, 2.4, z + 10.6), 5.0)
			for zz: float in [z + 3.0, z + 20.6]: RailKit.lamp_post(k, Vector3(x + w - .9, 0, zz), -E90); b._lamp(Vector3(x + w - 1.9, 3.2, zz), Color("#ffc47a"), 2.0, 10)
			_boat(k, at(Vector3(x + w + 3.4, SEA + .5, z + 17.0), .06)); b._lamp(Vector3(cx, 3.4, z + d - 2.0), Color("#7fc4ff"), 1.5, 9); b._lamp(Vector3(cx, 4.6, z + 11), Color("#bcd4ff"), 1.3, 12)
			for i in 4: k.quad("col:#d8c25a", Vector3(cx - .1, .012, z + 2.6 + i * 5.6 + 2.4), Vector3(cx + .1, .012, z + 2.6 + i * 5.6 + 2.4), Vector3(cx + .1, .012, z + 2.6 + i * 5.6), Vector3(cx - .1, .012, z + 2.6 + i * 5.6), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		"fishhall":
			for s: float in [-1.0, 1.0]:
				for zz: float in [z + 4.6, z + 11.4]: stall(b, k, Vector3(cx + s * (w / 2 - 1.5), 0, zz), -s * E90, 4.0); b._lamp(Vector3(cx + s * (w / 2 - 2.0), 2.3, zz), Color("#ffe0a8"), 1.3, 6)
			for i in 3: var p := Vector3(cx + (i - 1) * 2.6, top - 2.0, cz + (.8 if i == 1 else -.6)); k.pipe("col:#23272e", [p + Vector3(0, .3, 0), p + Vector3(0, 2.0, 0)], .015, 5); k.lathe("col:#1f5a4a", at(p), [Vector2(.42, 0), Vector2(.3, .18), Vector2(.1, .3), Vector2(0, .34)], 18); k.lathe("glow:#ffe2a8", at(p), [Vector2(.0, .03), Vector2(.2, .04), Vector2(.36, .02)], 16)
			for i in 5: var p := Vector3(cx - 4.4 + i * 2.2, top - 1.0, z + d - 1.2); hook(k, p - Vector3(0, 1.0, 0), 1.9) if i % 2 == 0 else null
			for i in 4: k.quad("grate", Vector3(cx - .35, .012, z + 1.0 + (i + 1) * 3.5), Vector3(cx + .35, .012, z + 1.0 + (i + 1) * 3.5), Vector3(cx + .35, .012, z + 1.1 + i * 3.5), Vector3(cx - .35, .012, z + 1.1 + i * 3.5), Vector2(0, 1.7), Vector2(.35, 1.7), Vector2(.35, 0), Vector2.ZERO)
			b._lamp(Vector3(cx, 3.2, cz), Color("#ffdca8"), 1.6, 10)
		"gangway":
			for i in int((d - 6.0) / .6): k.cbox("steel", at(Vector3(cx, .02, z + 2.4 + i * .6)), Vector3(w - .5, .05, .08), .015)      # cleats to grip on
			for i in 5: for s: float in [-1.0, 1.0]: var p := Vector3(cx + s * (w / 2 - .02), 1.16, z + 1.4 + i * 4.2); k.lathe("glow:#ffb04a", at(p), [Vector2(.05, 0), Vector2(.09, .05), Vector2(.06, .14), Vector2(0, .16)], 10); if i % 2 == 0: b._lamp(p + Vector3(-s * .5, .3, 0), Color("#ffb04a"), 1.2, 6)
			b._lamp(Vector3(cx, 3.4, z + d - 2.5), Color("#a8ccff"), 1.9, 10); MeshKit.flat(); _ship_side(k, cx, z + d + .05, float(r.rise[-1][1])); MeshKit.stand(r)
		"hold":
			for q: Array in [[x + 1.8, z + d - 4.2, "#7a3a24"], [x + w - 1.8, z + d - 4.2, "#2f5a7a"]]: var p := Vector3(q[0], 0, q[1]); b.container(k, p, 0.0, q[2]); k = b._put(k, p, Vector3(2.5, 2.6, 6.1), 1.5)
			for s: float in [-1.0, 1.0]:
				var q := Vector3(cx + s * 6.2, 0, z + 2.2)      # cargo under nets, by the stair head
				for i in 3: k.cbox("crate", at(q + Vector3(0, .46 + (i / 2) * .93, (i - .5) * 1.0 if i < 2 else .1), i * .15 * s), Vector3(.95, .92, .95), .05, 1.1)
				b._solid(q, Vector3(2.0, 1.8, 2.2)); k.pipe("col:#d8dde2", [Vector3(cx + s * (w / 2 - .5), 0, z + 3.6), Vector3(cx + s * (w / 2 - .5), 1.0, z + 3.6), Vector3(cx + s * (w / 2 - .5), 1.0, z + 8.6), Vector3(cx + s * (w / 2 - .5), 0, z + 8.6)], .04, 7)
			hook(k, Vector3(cx - 2.6, 3.4, z + 13), top - 3.4); hook(k, Vector3(cx + 3.0, 2.9, z + 11), top - 2.9)
			for i in 3:
				var p := Vector3(cx, top - .5, z + 3.4 + i * 6.4); k.cbox("steel", at(p), Vector3(3.2, .18, .4), .05); k.cbox("glow:#ffe2b8", at(p - Vector3(0, .1, 0)), Vector3(3.0, .04, .26), .01); b._lamp(p - Vector3(0, 1.2, 0), Color("#ffd8a0"), 1.9, 10)
			for s: float in [-1.0, 1.0]: b._lamp(Vector3(cx + s * 7.5, 1.8, z + 11.0), Color("#ff6a3a"), 1.3, 7)
		"engineroom":
			for s: float in [-1.0, 1.0]:
				var p := Vector3(cx + s * (w / 2 - 1.5), 0, z + 8.0); engine(k, at(p, -s * E90), 6.6); k = b._put(k, p, Vector3(2.1, 2.2, 6.9), 1.7); b._lamp(Vector3(cx + s * 3.4, 2.4, z + 5.0), Color("#ffb060"), 1.6, 7)
			b.console(k, at(Vector3(cx + 4.6, 0, z + d - .8), PI), 2.4); b._lamp(Vector3(cx, 3.0, cz), Color("#ffd8a0"), 1.5, 10); b._lamp(Vector3(cx + 4, 2.0, z + d - 2), Color("#7fe0b0"), 1.5, 5)
			for s: float in [-1.0, 1.0]: k.quad("hazard", Vector3(cx + s * 3.5 - .1, .012, z + 12), Vector3(cx + s * 3.5 + .1, .012, z + 12), Vector3(cx + s * 3.5 + .1, .012, z + 4), Vector3(cx + s * 3.5 - .1, .012, z + 4), Vector2(0, 6), Vector2(.14, 6), Vector2(.14, 0), Vector2.ZERO)
			for s: float in [-.5, .5]: k.pipe("steel", [Vector3(cx + s, top - .5, z + .2), Vector3(cx + s, top - .5, z + d - .2)], .13, 9)
		"companionway":
			for s: float in [-1.0, 1.0]:
				k.pipe("col:#d8dde2", [Vector3(cx + s * (w / 2 - .4), 1.0, z + .4), Vector3(cx + s * (w / 2 - .4), 1.0, z + 3.0)], .04, 7); k.pipe("col:#d8dde2", [Vector3(cx + s * (w / 2 - .4), 1.0, z + d - 2.6), Vector3(cx + s * (w / 2 - .4), 1.0, z + d - .4)], .04, 7)
				for i in 3: ring_buoy(k, at(Vector3(cx + s * (w / 2 - .36), 1.7, z + 2.0 + i * 7.0), -s * E90))
			for i in 4: var p := Vector3(cx, top - .3, z + 2.0 + i * 4.7); k.lathe("glow:#ffe2b8", at(p), [Vector2(.0, -.16), Vector2(.14, -.1), Vector2(.18, 0)], 14); k.lathe("steel", at(p), [Vector2(.2, -.02), Vector2(.22, .1)], 14); b._lamp(p - Vector3(0, .9, 0), Color("#ffd8a0") if i < 3 else Color("#9fc8ff"), 1.5, 7.5)
		"shipdeck":
			var c := Vector3(cx, 0, z + 12.0); Places._ring(k, c, 5.0, "#d8a326"); Places._ring(k, c, 1.7, "#d8dde2")
			for s: float in [-1.0, 1.0]:
				var p := Vector3(cx + s * (w / 2 - 1.9), 0, z + d - 4.4); b.container(k, p, 0.0, "#a8482a" if s > 0 else "#2f5a7a"); b.container(k, p + Vector3(0, 2.62, 0), 0.0, "#c9a24a" if s > 0 else "#4a6a4a"); k = b._put(k, p, Vector3(2.5, 2.6, 6.1), 1.5)
				var q := Vector3(cx + s * (w / 2 - 1.5), 0, z + 3.2)      # winches with their chain
				k.lathe("steel", Transform3D(Basis(Vector3.FORWARD, E90), q + Vector3(-.7, .7, 0)), [Vector2(.0, 0), Vector2(.55, 0), Vector2(.55, .1), Vector2(.34, .14), Vector2(.34, 1.26), Vector2(.55, 1.3), Vector2(.55, 1.4), Vector2(0, 1.4)], 20); k.prism("col:#2f5a50", at(q - Vector3(0, 0, .5)) , [Vector2(-.85, 0), Vector2(-.8, .3), Vector2(.8, .3), Vector2(.85, 0), Vector2(-.85, 0)], 1.0); k = b._put(k, q, Vector3(1.7, 1.2, 1.2), .9)
				_mast(k, Vector3(cx + s * (w / 2 + .5), 0, z + 12.0), s); b._lamp(Vector3(cx + s * (w / 2 - 2.0), 4.2, z + 12), Color("#ffd8a0"), 2.1, 12)
			_bridge(k, at(Vector3(cx, 0, z + d + 3.6), PI)); b._lamp(Vector3(cx, 3.4, z + d - 1.6), Color("#a8d4ff"), 2.2, 12); b._lamp(Vector3(cx, 3.6, z + 4.0), Color("#ff9a5a"), 1.4, 9)
		# ---------------------------------------------------------------- Frost Ridge
		"snowtrail":
			for q: Array in [[x + 2.0, z + 5.0], [x + w - 1.9, z + 11.0], [x + 1.9, z + 18.4]]: var p := Vector3(q[0], 0, q[1]); pine(k, p, 4.6, int(q[1])); drift(k, p, .8, int(q[1])); k = b._put(k, p, Vector3(.8, 3, .8), 1.0)
			for i in 4:      # marker lamps up the trail
				var p := Vector3(cx + (2.5 if i % 2 else -2.5), 0, z + 3.0 + i * 6.0); k.pipe("col:#e8622e", [p, p + Vector3(0, 1.5, 0)], .035, 7); k.lathe("glow:#ffb04a", at(p + Vector3(0, 1.5, 0)), [Vector2(.07, 0), Vector2(.1, .08), Vector2(.05, .2), Vector2(0, .22)], 10); b._lamp(p + Vector3(0, 1.7, 0), Color("#ffb060"), 1.5, 6)
			for i in int(d):      # trodden path
				var zz := z + i; var o := sin(i * .5) * .35; var o2 := sin((i + 1) * .5) * .35; var e := 1.0 + .12 * sin(i * .9); var e2 := 1.0 + .12 * sin((i + 1) * .9); k.quad("rock", Vector3(cx + o2 - e2, .016, zz + 1.0), Vector3(cx + o2 + e2, .016, zz + 1.0), Vector3(cx + o + e, .016, zz), Vector3(cx + o - e, .016, zz), Vector2(-e2 * .4, (i + 1) * .4), Vector2(e2 * .4, (i + 1) * .4), Vector2(e * .4, i * .4), Vector2(-e * .4, i * .4))
			MeshKit.flat(); var D := MeshKit.new(); _dome(D, Vector3(cx, 2.0, z + d + 9), 8.0); b.zones[r.id].add_child(D.build(false)); MeshKit.stand(r); b._lamp(Vector3(cx, 3.0, z + d - 1.6), Color("#8fe0ff"), 1.8, 8)
		"airlock":
			for s: float in [-1.0, 1.0]:
				for i in 2: _suit(k, at(Vector3(cx + s * (w / 2 - .5), 0, z + 2.6 + i * 1.3), -s * E90), "#e8622e" if i else "#d8dde2")
				b._solid(Vector3(cx + s * (w / 2 - .4), 0, z + 3.2), Vector3(.7, 2, 2.8)); k.cbox("col:#5a6874", at(Vector3(cx + s * (w / 2 - .5), .3, z + 7.0)), Vector3(.7, .5, 2.6), .06); b._solid(Vector3(cx + s * (w / 2 - .4), 0, z + 7.0), Vector3(.8, 1, 2.6))
				for i in 3: var p := Vector3(cx + s * 2.2, top - .06, z + 2.0 + i * 3.0); k.lathe("steel", at(p), [Vector2(.12, -.24), Vector2(.2, -.1), Vector2(.2, .05)], 12)
			for zz: float in [z + .9, z + d - .9]: k.quad("hazard", Vector3(x + .5, .012, zz + .2), Vector3(x + w - .5, .012, zz + .2), Vector3(x + w - .5, .012, zz - .2), Vector3(x + .5, .012, zz - .2), Vector2(0, .4), Vector2(w, .4), Vector2(w, 0), Vector2.ZERO)
			_ceiling(b, k, cx, z + d / 2, top, 1, "#cfeaff")
		"cryolab":
			for s: float in [-1.0, 1.0]:
				for i in 3:
					if s > 0 and i == 1: continue      # the way into the core
					var p := Vector3(cx + s * (w / 2 - 1.2), 0, z + 3.2 + i * 5.8); sleeper(b, k, p); k = b._put(k, p, Vector3(1.5, 3, 1.5), .9); b._lamp(p + Vector3(-s * 1.0, 1.6, 0), Color("#6fd8ff"), 1.5, 5)
			b.console(k, at(Vector3(cx - 2.0, 0, z + d - .8), PI), 4.8); Places._ring(k, Vector3(cx, 0, cz), 3.0, "#58a8c8"); _ceiling(b, k, cx, z + 5.0, top, 2, "#dff2ff"); _ceiling(b, k, cx, z + 13.0, top, 2, "#dff2ff")
		"reactor":
			var p := Vector3(cx + 1.6, 0, z + 3.4)      # the cold core: a column of light in a cage
			k.lathe("col:#5a6874", at(p), [Vector2(1.5, 0), Vector2(1.5, .3), Vector2(1.2, .5), Vector2(1.05, .9), Vector2(.7, 1.0)], 26); k.lathe("glow:#8fe8ff", at(p), [Vector2(.5, .95), Vector2(.42, 1.6), Vector2(.5, 2.4), Vector2(.42, 3.2), Vector2(.5, top - 1.0)], 22); k.lathe("col:#5a6874", at(p), [Vector2(.7, top - 1.0), Vector2(1.1, top - .8), Vector2(1.3, top - .3), Vector2(1.3, top)], 26)
			for i in 8: var a := TAU * i / 8; k.pipe("steel", [p + Vector3(cos(a) * .95, .9, sin(a) * .95), p + Vector3(cos(a) * 1.05, top * .5, sin(a) * 1.05), p + Vector3(cos(a) * .95, top - .9, sin(a) * .95)], .035, 6, .4)
			for y: float in [1.5, 2.3, 3.1]: k.lathe("steel", at(p), [Vector2(1.04, y - .05), Vector2(1.1, y), Vector2(1.04, y + .05)], 26)
			k = b._put(k, p, Vector3(2.7, 3, 2.7), 1.6); b._lamp(p + Vector3(-1.6, 2.0, 1.2), Color("#7fe4ff"), 2.4, 10); b._lamp(p + Vector3(1.8, 2.0, 1.4), Color("#7fe4ff"), 2.0, 8)
			for i in 3: RailKit.relay(k, at(Vector3(x + w - .42, 0, z + 3.6 + i * 1.25), -E90))
			b._solid(Vector3(x + w - .4, 0, z + 4.85), Vector3(.7, 2.3, 3.9)); _ceiling(b, k, cx, z + 9.6, top, 2, "#dff2ff")
			for s: float in [-.6, 0.0, .6]: k.pipe("rubber", [p + Vector3(-.9 + s * .3, .05, 1.0), p + Vector3(-1.4 + s, .05, 2.6), p + Vector3(-3.4 + s, .05, 3.4), Vector3(x + .8, .05, z + 7.4 + s)], .05, 6, .4)
		"icetunnel":
			for q: Array in [[x + 2.1, z + 6.4, 1.9, 3], [x + w - 2.1, z + 12.4, 2.3, 8], [x + 2.2, z + 18.6, 1.7, 14]]: var p := Vector3(q[0], 0, q[1]); crystal(k, p, q[2], q[3], true); crystal(k, p + Vector3(.5, 0, .5), q[2] * .6, q[3] + 2); k = b._put(k, p, Vector3(1.0, 2, 1.0), .9); b._lamp(p + Vector3(0, 1.5, 0), Color("#5fd0ff"), 2.0, 8)
			for i in 30: icicle(k, Vector3(cx + sin(i * 4.7) * (w / 2 - 2.0), top, z + .8 + i * (d - 1.6) / 29.0), .5 + 1.1 * absf(sin(i * 2.9)))
			for i in 3: var p := Vector3(cx + (2.0 if i % 2 else -2.0), top - 1.6, z + 4.0 + i * 8.0); k.pipe("col:#23272e", [p + Vector3(0, .2, 0), p + Vector3(0, 1.6, 0)], .015, 5); k.cbox("col:#e8622e", at(p), Vector3(.24, .3, .24), .05); k.cbox("glow:#ffd8a0", at(p - Vector3(0, .02, 0)), Vector3(.26, .18, .26), .03); b._lamp(p - Vector3(0, .5, 0), Color("#ffc080"), 1.4, 7)
			b._lamp(Vector3(cx, 2.4, cz), Color("#a8e4ff"), 1.5, 11)
		"frozenlake":
			var c := Vector3(cx, 0, z + 13.0); Places._ring(k, c, 6.0, "#e8f6ff"); Places._ring(k, c, 2.0, "#8fd8f0")
			for i in 9: var a := PI * (.06 + i * .11); var p := c + Vector3(cos(a) * 10.4, 0, sin(a) * 9.4); crystal(k, p, 2.2 + 1.5 * absf(sin(i * 2.1)), i * 3, i % 3 == 1); k = b._put(k, p, Vector3(1.3, 3, 1.3), 1.0); if i % 2: b._lamp(p + Vector3(-cos(a) * 1.3, 1.8, -sin(a) * 1.3), Color("#5fc8ff"), 2.0, 9)
			for s: float in [-1.0, 1.0]: pine(k, Vector3(cx + s * (w / 2 - 1.8), 0, z + 2.4), 5.2, 3 + int(s)); k = b._put(k, Vector3(cx + s * (w / 2 - 1.8), 0, z + 2.4), Vector3(.8, 3, .8), 1.1)
			b._lamp(Vector3(cx, 4.6, z + 12), Color("#cfeaff"), 1.5, 14)
	if k.parts.size(): b.zones[r.id].add_child(k.build(true))

static func _ceiling(b: StageBuilder, k: MeshKit, cx: float, z: float, top: float, n: int, c: String) -> void:
	for i in n: var p := Vector3(cx + (i - (n - 1) / 2.0) * 5.0, top - .05, z); k.cbox("col:#8a98a4", at(p), Vector3(2.6, .14, 1.1), .04); k.cbox("glow:" + c, at(p - Vector3(0, .08, 0)), Vector3(2.3, .03, .8), .01); b._lamp(p - Vector3(0, 1.3, 0), Color(c), 1.5, 9)
## Cold-weather suit on its hanger.
static func _suit(k: MeshKit, X: Transform3D, c: String) -> void:
	k.prism("col:" + c, X * at(Vector3(0, 0, -.1)), [Vector2(-.2, .5), Vector2(-.24, 1.2), Vector2(-.42, .95), Vector2(-.5, 1.05), Vector2(-.28, 1.66), Vector2(-.1, 1.74), Vector2(.1, 1.74), Vector2(.28, 1.66), Vector2(.5, 1.05), Vector2(.42, .95), Vector2(.24, 1.2), Vector2(.2, .5), Vector2(.04, .5), Vector2(0, 1.0), Vector2(-.04, .5), Vector2(-.2, .5)], .2)
	k.lathe("col:" + c, X * at(Vector3(0, 1.72, 0)), [Vector2(.12, 0), Vector2(.18, .12), Vector2(.15, .28), Vector2(0, .34)], 14); k.cbox("col:#14202c", X * at(Vector3(0, 1.88, .12)), Vector3(.22, .12, .12), .04); k.pipe("steel", [X * Vector3(-.6, 2.14, -.1), X * Vector3(.6, 2.14, -.1)], .025, 6)
	for s: float in [-.11, .11]: k.cbox("col:#23272e", X * at(Vector3(s, .14, .04)), Vector3(.16, .26, .34), .05)
## Research dome above the trail, its windows lit.
static func _dome(k: MeshKit, c: Vector3, R: float) -> void:
	var pr: Array = [Vector2(R, 0), Vector2(R, 1.2)]
	for i in 9: var a := E90 * i / 8.0; pr.append(Vector2(cos(a) * R * .97, 1.3 + sin(a) * R * .62))
	k.lathe("snow", at(c), pr, 28, 6); k.lathe("glow:#8fe0ff", at(c), [Vector2(R + .02, 2.3 - 1.0), Vector2(R * .99 + .05, 1.5)], 28); k.pipe("steel", [c + Vector3(2, R * .6, 0), c + Vector3(2, R * .6 + 5, 0)], .08, 7); k.lathe("glow:#ff5a3a", at(c + Vector3(2, R * .6 + 5, 0)), [Vector2(.14, 0), Vector2(.14, .16), Vector2(0, .24)], 8)
## Fishing boat tied up at the pier.
static func _boat(k: MeshKit, X: Transform3D) -> void:
	var n := 10
	for s: float in [-1.0, 1.0]:
		for i in n:
			var P := func(j: int, up: float) -> Vector3: var t := float(j) / n; var hw := 1.7 * (1.0 - pow(maxf(0.0, t - .45) / .55, 2.0)); return X * Vector3(s * hw * (.72 + .28 * up), -.6 + up * (1.7 + t * t * 1.1), -4.0 + t * 8.6)
			for q: Array in [[0.0, .45, "col:#7a2a1e"], [.45, .9, "col:#2f5a7a"], [.9, 1.0, "col:#e6e2d6"]]:
				var v := [P.call(i, q[0]), P.call(i + 1, q[0]), P.call(i + 1, q[1]), P.call(i, q[1])]; if s > 0: v = [v[1], v[0], v[3], v[2]]
				k.quad(q[2], v[0], v[1], v[2], v[3], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	k.prism("deck", X * Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, .62, 0)), [Vector2(-1.5, -4), Vector2(-1.5, 1.6), Vector2(0, 4.2), Vector2(1.5, 1.6), Vector2(1.5, -4), Vector2(-1.5, -4)], .08)
	k.prism("col:#e6e2d6", X * at(Vector3(-.95, .6, -1.4)), [Vector2(0, 0), Vector2(.05, 1.9), Vector2(-.1, 2.1), Vector2(2.0, 2.1), Vector2(1.85, 1.9), Vector2(1.9, 0), Vector2(0, 0)], 2.2); k.panel("glow:#ffd890", X * at(Vector3(0, 1.5, .82)), 1.4, .7); k.pipe("steel", [X * Vector3(0, 2.6, -.6), X * Vector3(0, 5.4, -.6), X * Vector3(0, 3.2, 3.6)], .05, 6)
## The freighter's flank at the top of the gangway: black topsides, red below, a row of lit ports.
static func _ship_side(k: MeshKit, cx: float, z: float, y: float) -> void:
	for s: float in [-1.0, 1.0]:
		for q: Array in [[SEA - 1.0, -.9, "col:#6a2018"], [-.9, -.7, "col:#e6e2d6"], [-.7, y + 7.6, "hull"]]:
			var a := Vector3(cx + s * 2.2, 0, z); var e := Vector3(cx + s * 34.0, 0, z + 1.5); var o := Vector3(0, 0, -.35)
			var v := [e + Vector3(0, q[0], 0), a + Vector3(0, q[0], 0), a + Vector3(0, q[1], 0) + o * 0.0, e + Vector3(0, q[1], 0)]; if s < 0: v = [v[1], v[0], v[3], v[2]]
			k.quad(q[2], v[0], v[1], v[2], v[3], Vector2(0, 0), Vector2(9, 0), Vector2(9, -(q[1] - q[0]) * .3), Vector2(0, -(q[1] - q[0]) * .3))
		for i in 8: porthole(k, at(Vector3(cx + s * (6.6 + i * 2.6), y + 1.9, z - .02 + i * .1), PI), i % 3 != 2)
		k.pipe("steel", [Vector3(cx + s * 4.4, y + 7.6, z), Vector3(cx + s * 34, y + 7.6, z + 1.5)], .16, 8)
	k.quad("hull", Vector3(cx + 2.2, y + 3.4, z), Vector3(cx - 2.2, y + 3.4, z), Vector3(cx - 2.2, y + 7.6, z), Vector3(cx + 2.2, y + 7.6, z), Vector2(0, 0), Vector2(2.6, 0), Vector2(2.6, -1.3), Vector2(0, -1.3))
	k.quad("hull", Vector3(cx + 2.2, SEA - 1, z), Vector3(cx - 2.2, SEA - 1, z), Vector3(cx - 2.2, y - .05, z), Vector3(cx + 2.2, y - .05, z), Vector2(0, 0), Vector2(2.6, 0), Vector2(2.6, -2), Vector2(0, -2))
## Deck crane outside the rail.
static func _mast(k: MeshKit, p: Vector3, s: float) -> void:
	k.lathe("col:#d8a326", at(p), [Vector2(.5, -2), Vector2(.5, .6), Vector2(.3, .9), Vector2(.22, 9.0), Vector2(0, 9.1)], 14); k.pipe("col:#d8a326", [p + Vector3(0, 1.6, 0), p + Vector3(-s * 4.0, 7.6, 3.0)], .13, 8); k.pipe("steel", [p + Vector3(0, 9.0, 0), p + Vector3(-s * 4.0, 7.6, 3.0)], .03, 5); hook(k, p + Vector3(-s * 4.0, 4.9, 3.0), 2.7)
	k.cbox("steel", at(p + Vector3(-s * .2, 5.4, 0)), Vector3(.5, .3, .9), .05); k.cbox("glow:#ffe8c0", at(p + Vector3(-s * .47, 5.34, 0)), Vector3(.05, .2, .76), .01)
## Wheelhouse towering over the stern.
static func _bridge(k: MeshKit, X: Transform3D) -> void:
	for q: Array in [[18.0, 0.0, 3.4, 0.0], [15.0, 3.4, 6.4, -.6], [19.0, 6.4, 9.2, -.2]]:
		k.prism("col:#d6dcde", X * at(Vector3(0, 0, -3.4 + q[3])), [Vector2(-q[0] / 2, q[1]), Vector2(-q[0] / 2, q[2] - .3), Vector2(-q[0] / 2 - .3, q[2]), Vector2(q[0] / 2 + .3, q[2]), Vector2(q[0] / 2, q[2] - .3), Vector2(q[0] / 2, q[1]), Vector2(-q[0] / 2, q[1])], 3.4)
		k.pipe("col:#d8dde2", [X * Vector3(-q[0] / 2, q[2] + .5, q[3] + .1), X * Vector3(q[0] / 2, q[2] + .5, q[3] + .1)], .03, 6)
	for i in 11: k.panel("glow:#ffd890" if i % 4 != 2 else "col:#14202c", X * at(Vector3(-7.5 + i * 1.5, 7.3, -.18)), 1.25, 1.15)
	for s: float in [-1.0, 1.0]:      # doors, stairs and a painted band on the lowest storey
		k.prism("col:#7a2a1e", X * at(Vector3(s * 3.2, 0, -.02)), [Vector2(-.55, .15), Vector2(-.55, 2.0), Vector2(-.4, 2.2), Vector2(.4, 2.2), Vector2(.55, 2.0), Vector2(.55, .15), Vector2(-.55, .15)], .1); k.cbox("glow:#ffd890", X * at(Vector3(s * 3.2, 2.55, .08)), Vector3(.5, .16, .12), .04)
		for i in 3: porthole(k, X * at(Vector3(s * (4.9 + i * 1.5), 1.75, .01)), i != 1)
		for i in 9: k.cbox("steel", X * at(Vector3(s * (.6 + i * .26), .34 + i * .36, .55)), Vector3(.34, .05, .7), .015)
		for z: float in [.22, .9]: k.pipe("col:#d8dde2", [X * Vector3(s * .5, 1.1, z), X * Vector3(s * 2.8, 4.3, z)], .03, 6)
	k.cbox("col:#a8321f", X * at(Vector3(0, 2.95, .02)), Vector3(18.1, .22, .06), .01)
	for i in 7: porthole(k, X * at(Vector3(-6.0 + i * 2.0, 4.9, -.58)), i % 3 != 1)
	for s: float in [-1.0, 1.0]: k.lathe("col:#a8321f", X * at(Vector3(s * 4.6, 9.2, -2.0)), [Vector2(1.1, 0), Vector2(.95, 3.4), Vector2(.8, 3.4), Vector2(.8, 3.0), Vector2(0, 3.0)], 18); k.lathe("col:#e6e2d6", X * at(Vector3(s * 4.6, 9.2, -2.0)), [Vector2(1.06, 1.4), Vector2(1.02, 2.2)], 18)
	k.pipe("steel", [X * Vector3(0, 9.2, -1.6), X * Vector3(0, 14.5, -1.6)], .1, 7); k.cbox("steel", X * at(Vector3(0, 12.0, -1.6)), Vector3(3.2, .14, .14), .03); k.lathe("glow:#ff5a3a", X * at(Vector3(0, 14.5, -1.6)), [Vector2(.16, 0), Vector2(.16, .2), Vector2(0, .3)], 8)

# ------------------------------------------------------------------ what lies beyond
static func backdrop(kind: String) -> Node3D:
	var n := Node3D.new(); var g := RandomNumberGenerator.new(); g.seed = 4
	if kind == "sea":
		var k := MeshKit.new(); var R := 150.0; var N := 48
		for i in N: var a0 := TAU * i / N; var a1 := TAU * (i + 1) / N; k.quad("sea", Vector3.ZERO + Vector3(0, SEA, 0), Vector3(cos(a1) * R, SEA, sin(a1) * R), Vector3(cos(a0) * R, SEA, sin(a0) * R), Vector3(0, SEA, 0), Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2.ZERO)
		for i in 46:      # the far shore: sheds, cranes and lights
			var a := TAU * i / 46.0 + g.randf_range(-.04, .04); if absf(wrapf(a - .1, -PI, PI)) < .75: continue      # open sea on one side
			var D := g.randf_range(92, 128); var c := Vector3(cos(a) * D, SEA, sin(a) * D); var X := at(c, -a - E90); var hh := g.randf_range(3, 11); var ww := g.randf_range(9, 20)
			k.prism("flat:#10182a", X * at(Vector3(0, 0, -3)), [Vector2(-ww / 2, 0), Vector2(-ww / 2, hh), Vector2(0, hh + 2.2), Vector2(ww / 2, hh), Vector2(ww / 2, 0), Vector2(-ww / 2, 0)], 6.0)
			for j in int(ww / 2.4): if (i * 3 + j * 5) % 4 != 0: k.panel("flat:#ffcf80" if (i + j) % 3 else "flat:#8fd0ff", X * at(Vector3(-ww / 2 + 1.2 + j * 2.4, hh * .45, 3.1)), .8, .6)
			if i % 4 == 1:
				for s: float in [-1.0, 1.0]: k.pipe("flat:#16203a", [X * Vector3(s * 3.0, 0, 4), X * Vector3(s * 1.4, 21, 4)], .35, 5)
				k.pipe("flat:#16203a", [X * Vector3(-16, 21, 4), X * Vector3(9, 21, 4)], .4, 5); k.pipe("flat:#16203a", [X * Vector3(0, 27, 4), X * Vector3(-14, 21, 4)], .12, 4); k.lathe("flat:#ff4a3a", X * at(Vector3(0, 27, 4)), [Vector2(.4, 0), Vector2(.4, .5), Vector2(0, .8)], 6)
		var L := at(Vector3(118, SEA, -26)); k.lathe("flat:#8a93a8", L, [Vector2(2.6, 0), Vector2(1.7, 19), Vector2(2.4, 19.4), Vector2(2.4, 20)], 14); k.lathe("flat:#a83a30", L, [Vector2(2.25, 6), Vector2(2.0, 11)], 14); k.lathe("flat:#fff0b8", L, [Vector2(1.5, 20), Vector2(1.5, 22.4), Vector2(0, 24)], 12)
		n.add_child(k.build(false))
	elif kind == "icepeaks":
		for l in 4:
			var R: float = [150.0, 115.0, 82.0, 56.0][l]; var H: float = [17.0, 9.5, 4.0, .6][l]; var N := 120; var ph := l * 7.9; var k := MeshKit.new(); var lit: String = "flat:#" + ["8fa4cc", "7088b4", "4f6690", "33456a"][l]; var dark: String = "flat:#" + ["6a80ac", "52688f", "3a4e74", "26365a"][l]
			var top := func(i: int) -> float: var a := TAU * (i % N) / N; return H * (.36 + .34 * absf(sin(a * 3 + ph)) + .3 * absf(sin(a * 8.0 + ph * 2)) + .2 * absf(sin(a * 19 + ph)) + .1 * absf(sin(a * 43 + ph)))
			for i in N:
				var a0 := TAU * i / N; var a1 := TAU * (i + 1) / N; var t0: float = top.call(i); var t1: float = top.call(i + 1); var P := func(a: float, y: float) -> Vector3: return Vector3(cos(a) * R, y, sin(a) * R)
				var s0 := t0 - H * (.12 + .07 * absf(sin(i * 2.3))); var s1 := t1 - H * (.12 + .07 * absf(sin((i + 1) * 2.3)))
				k.quad(lit if t1 > t0 else dark, P.call(a0, -30), P.call(a1, -30), P.call(a1, s1), P.call(a0, s0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN); k.quad("flat:#" + (["d3e0f6", "b4c6e6", "8ea4cc", "6078a4"][l] if t1 > t0 else ["b0c2e4", "90a6cc", "6c84b0", "465c88"][l]), P.call(a0, s0), P.call(a1, s1), P.call(a1, t1), P.call(a0, t0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
			n.add_child(k.build(false))
		var k2 := MeshKit.new()      # northern lights
		for b in 3:
			var M := 70; var P := func(i: int, up: float) -> Vector3: var t := float(i) / M; var a := -.4 + b * .5 + t * 3.2; var R := 165.0 + 14.0 * sin(t * 11.0 + b * 2.0); return Vector3(cos(a) * R, 13.0 + b * 7.0 + 5.0 * sin(t * 7.0 + b) + up * (34.0 + 9.0 * sin(t * 23.0 + b)), sin(a) * R)
			for i in M: k2.quad("aurora", P.call(i, 0.0), P.call(i + 1, 0.0), P.call(i + 1, 1.0), P.call(i, 1.0), Vector2(float(i) / M + b, 1), Vector2(float(i + 1) / M + b, 1), Vector2(float(i + 1) / M + b, 0), Vector2(float(i) / M + b, 0))
		n.add_child(k2.build(false))
	return n
