class_name RailKit extends RefCounted
## Street, subway and depot pieces for Stage 2, drawn as outlines with MeshKit. Every piece faces +z of its transform.

static func at(p: Vector3, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), p)
## Turns an outline drawn as (depth, height) so it is pushed along the piece's own x.
static func side(L: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(L / 2, 0, 0))

static func sign_box(k: MeshKit, X: Transform3D, row: int, w: float, both := false, hang := 0.0) -> void:
	var h := w / 8.0
	k.prism("steel", X * side(w + .16), [Vector2(-.09, -.05), Vector2(.05, -.05), Vector2(.09, 0), Vector2(.09, h), Vector2(.05, h + .06), Vector2(-.09, h + .06), Vector2(-.09, -.05)], w + .16)
	k.panel("signs", X * at(Vector3(0, .01, .094)), w, h - .02, 0, row / 8.0 + .004, 1, (row + 1) / 8.0 - .004)
	if both: k.panel("signs", X * at(Vector3(0, .01, -.094), PI), w, h - .02, 0, row / 8.0 + .004, 1, (row + 1) / 8.0 - .004)
	if hang > 0.0:
		for s: float in [-.4, .4]: k.pipe("steel", [X * Vector3(w * s, h, 0), X * Vector3(w * s, h + hang, 0)], .025, 6)

static func poster(k: MeshKit, X: Transform3D, i: int, h := 1.75) -> void:
	var w := h * .56; var u := (i % 4) / 4.0; var v := (i / 4) / 2.0
	for q: Array in [[Vector3(0, -.05, 0), Vector3(w + .16, .07, .05)], [Vector3(0, h + .05, 0), Vector3(w + .16, .07, .05)], [Vector3(-w / 2 - .045, h / 2, 0), Vector3(.07, h + .16, .05)], [Vector3(w / 2 + .045, h / 2, 0), Vector3(.07, h + .16, .05)]]: k.cbox("steel", X * at(q[0]), q[1], .015)
	k.panel("posters", X * at(Vector3(0, 0, .012)), w, h, u + .004, v + .004, u + .246, v + .496)

static func column(k: MeshKit, c: Vector3, h: float) -> void:
	var X := at(c, PI / 8)
	k.lathe("concrete", X, [Vector2(.52, 0), Vector2(.52, .22), Vector2(.44, .3)], 8, 1.6)
	k.lathe("tile", X, [Vector2(.43, .3), Vector2(.43, 2.3)], 8, 1.4); k.lathe("band", X, [Vector2(.45, 2.3), Vector2(.45, 2.62)], 8, 1.4)
	k.lathe("concrete", X, [Vector2(.43, 2.62), Vector2(.43, h - .8), Vector2(.55, h - .42), Vector2(.92, h - .06), Vector2(.92, h)], 8, 1.6)

static func bench(k: MeshKit, X: Transform3D, L := 1.8) -> void:
	k.prism("col:#7a4a26", X * side(L), [Vector2(.44, .42), Vector2(.46, .46), Vector2(.4, .49), Vector2(.1, .45), Vector2(-.02, .5), Vector2(-.12, .92), Vector2(-.17, .92), Vector2(-.08, .44), Vector2(.05, .40), Vector2(.44, .42)], L)
	for s: float in [-.38, .38]: k.pipe("steel", [X * Vector3(L * s, 0, .38), X * Vector3(L * s, .4, .32), X * Vector3(L * s, .4, 0), X * Vector3(L * s, 0, -.08)], .025, 6)

static func turnstile(k: MeshKit, X: Transform3D) -> void:
	k.prism("trainmetal", X * Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(.13, 0, 0)), [Vector2(.8, 0), Vector2(.8, .75), Vector2(.68, 1.0), Vector2(.3, 1.06), Vector2(-.3, 1.06), Vector2(-.68, 1.0), Vector2(-.8, .75), Vector2(-.8, 0), Vector2(.8, 0)], .26)
	k.panel("glow:#4dffb0", X * at(Vector3(0, .78, .803)), .16, .1); k.panel("glow:#ff4030", X * at(Vector3(0, .78, -.803), PI), .16, .1)

static func arms(k: MeshKit, X: Transform3D) -> void:      # three-arm barrier pushed open
	for i in 3:
		var a := TAU * i / 3.0 + .3; k.pipe("steel", [X * Vector3(.13, .82, 0), X * Vector3(.2, .82, 0), X * Vector3(.3, .82 + sin(a) * .42, cos(a) * .42)], .022, 6, .04)

static func ticket_machine(k: MeshKit, X: Transform3D) -> void:
	k.prism("trainmetal", X * side(.95), [Vector2(.36, 0), Vector2(.36, .75), Vector2(.28, .82), Vector2(.2, 1.65), Vector2(.3, 1.75), Vector2(.3, 2.0), Vector2(.22, 2.08), Vector2(-.3, 2.08), Vector2(-.3, 0), Vector2(.36, 0)], .95)
	var S := X * Transform3D(Basis(Vector3.RIGHT, -.096), Vector3(-.1, .98, .272))
	k.panel("screen", S, .58, .46, 0, 0, .333, 1); k.panel("signs", X * at(Vector3(0, 1.79, .304)), .85, .14, .3, .135, .7, .24); k.panel("glow:#ff6a2b", X * at(Vector3(.33, .9, .29)), .12, .3)

static func vending(k: MeshKit, X: Transform3D, c := "#2f7dd6") -> void:
	k.cbox("col:" + c, X * at(Vector3(0, .98, 0)), Vector3(1.0, 1.96, .78), .06); k.panel("glow:#dfeeff", X * at(Vector3(-.12, .62, .394)), .66, 1.14)
	for r in 4:
		for i in 5: k.lathe("col:" + ["#c8202a", "#2a8f4a", "#e0a020", "#5a3aa0", "#dddddd"][(i + r * 2) % 5], X * at(Vector3(-.37 + i * .125, .66 + r * .28, .41)), [Vector2(.036, 0), Vector2(.042, .02), Vector2(.042, .15), Vector2(.02, .19), Vector2(.0, .19)], 8)
	k.panel("glow:#ffb040", X * at(Vector3(.36, 1.1, .394)), .13, .2); k.cbox("col:#101318", X * at(Vector3(-.12, .36, .39)), Vector3(.66, .26, .05), .02)

static func shop(k: MeshKit, X: Transform3D, w: float, row: int, glow: String) -> void:
	# lit window set in a frame, awning outline above it, neon sign on top
	k.panel("glow:" + glow, X * at(Vector3(0, .62, .03)), w - .3, 1.75)
	for i in 5: k.cbox("steel", X * at(Vector3(-w / 2 + .1 + i * (w - .2) / 4.0, 1.5, .06)), Vector3(.09, 1.9, .12), .02)
	for y: float in [.58, 1.75, 2.4]: k.cbox("steel", X * at(Vector3(0, y, .07)), Vector3(w, .09, .14), .02)
	k.cbox("concrete", X * at(Vector3(0, .28, .08)), Vector3(w, .56, .2), .04)
	for i in int(w / .55): k.lathe("col:" + ["#5a2a20", "#28344a", "#3a3020", "#20382c"][i % 4], X * at(Vector3(-w / 2 + .45 + i * .55, .64, .05)), [Vector2(.09, 0), Vector2(.13, .1), Vector2(.12, .24), Vector2(.05, .32 + (i % 3) * .12), Vector2(.06, .4 + (i % 3) * .12), Vector2(0, .4 + (i % 3) * .12)], 10)
	k.prism("col:#8c2f26" if row % 2 else "col:#24405c", X * side(w + .2), [Vector2(.02, 2.86), Vector2(.98, 2.46), Vector2(.98, 2.3), Vector2(.94, 2.3), Vector2(.94, 2.44), Vector2(.02, 2.8), Vector2(.02, 2.86)], w + .2)
	sign_box(k, X * at(Vector3(0, 2.95, .12)), row, minf(w, 3.8))

static func lamp_post(k: MeshKit, c: Vector3, yaw: float) -> void:
	var X := at(c, yaw)
	k.lathe("steel", X, [Vector2(.2, 0), Vector2(.2, .28), Vector2(.1, .5), Vector2(.065, 4.0)], 10); k.pipe("steel", [X * Vector3(0, 3.9, 0), X * Vector3(0, 4.7, 0), X * Vector3(0, 4.7, 1.3)], .055, 8, .45)
	k.prism("steel", X * Transform3D(Basis(), Vector3(0, 4.62, .9)), [Vector2(-.16, 0), Vector2(-.09, .13), Vector2(.09, .13), Vector2(.16, 0), Vector2(-.16, 0)], .8); k.quad("glow:#ffd9a0", X * Vector3(-.13, 4.615, .95), X * Vector3(.13, 4.615, .95), X * Vector3(.13, 4.615, 1.65), X * Vector3(-.13, 4.615, 1.65), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)

static func bin(k: MeshKit, c: Vector3) -> void: k.lathe("steel", at(c), [Vector2(.26, 0), Vector2(.32, .08), Vector2(.34, .78), Vector2(.38, .8), Vector2(.38, .87), Vector2(.22, 1.0), Vector2(0, 1.02)], 14)

static func seats(k: MeshKit, X: Transform3D, L: float) -> void:
	k.prism("trainmetal", X * side(L), [Vector2(.3, .06), Vector2(.36, .34), Vector2(-.04, .34), Vector2(-.04, .06), Vector2(.3, .06)], L)
	var n := int(L / .5)
	for i in n:
		k.prism("col:#c4541e" if i % 4 else "col:#d8a326", X * at(Vector3(-L / 2 + (i + .5) * L / n, 0, 0)) * side(L / n - .05), [Vector2(.45, .36), Vector2(.47, .4), Vector2(.42, .43), Vector2(.14, .39), Vector2(.06, .46), Vector2(.02, .88), Vector2(-.03, .88), Vector2(-.03, .36), Vector2(.45, .36)], L / n - .05)

static func pole(k: MeshKit, c: Vector3, h: float) -> void:
	k.pipe("col:#d9b45a", [c, c + Vector3(0, .9, 0)], .02, 8)
	for i in 3: var a := TAU * i / 3.0; var d := Vector3(cos(a), 0, sin(a)) * .1; k.pipe("col:#d9b45a", [c + Vector3(0, .88, 0), c + d + Vector3(0, 1.05, 0), c + d + Vector3(0, 1.6, 0), c + Vector3(0, 1.78, 0)], .014, 6, .06)
	k.pipe("col:#d9b45a", [c + Vector3(0, 1.75, 0), c + Vector3(0, h, 0)], .02, 8)

static func straps(k: MeshKit, a: Vector3, b: Vector3) -> void:
	k.pipe("steel", [a, b], .018, 6); var n := int(a.distance_to(b) / .6); var d := (b - a).normalized()
	for i in n:
		var p := a.lerp(b, (i + .5) / n); k.pipe("col:#1b1d22", [p, p - Vector3(0, .16, 0)], .012, 4)
		k.pipe("col:#e6e2d4", [p + d * .01 - Vector3(0, .16, 0), p - d * .06 - Vector3(0, .27, 0), p + d * .06 - Vector3(0, .27, 0), p + d * .01 - Vector3(0, .16, 0)], .011, 5, .02)

static func wheelset(k: MeshKit, X: Transform3D) -> void:
	for s: float in [-.72, .72]:
		var W := X * Transform3D(Basis(Vector3.BACK, PI / 2 * -signf(s)), Vector3(s, .47, 0))
		k.lathe("trainmetal", W, [Vector2(.0, .1), Vector2(.13, .1), Vector2(.16, .02), Vector2(.34, .0), Vector2(.38, .07), Vector2(.43, .07), Vector2(.43, -.04), Vector2(.48, -.07), Vector2(.48, -.1), Vector2(.0, -.1)], 24, 2)
	k.pipe("steel", [X * Vector3(-.75, .47, 0), X * Vector3(.75, .47, 0)], .08, 10)
	for z: float in [-.44, .44]: k.prism("hazard", X * at(Vector3(0, 0, z)) * side(1.9), [Vector2(-.09, 0), Vector2(.09, 0), Vector2(.05, .13), Vector2(-.05, .13), Vector2(-.09, 0)], 1.9)

static func rails(k: MeshKit, x: float, z0: float, z1: float, y := 0.0) -> void:
	for s: float in [-.72, .72]: k.prism("steel", Transform3D(Basis(), Vector3(x + s, y, z0)), [Vector2(-.05, 0), Vector2(-.035, .035), Vector2(.035, .035), Vector2(.05, 0)], z1 - z0, false, .6)

static func relay(k: MeshKit, X: Transform3D) -> void:
	k.cbox("steel", X * at(Vector3(0, 1.15, 0)), Vector3(1.1, 2.3, .6), .05); k.panel("col:#10151c", X * at(Vector3(0, .3, .305)), .92, 1.75)
	for r in 6:
		k.cbox("steel", X * at(Vector3(0, .5 + r * .28, .32)), Vector3(.9, .2, .05), .015)
		for i in 7:
			if (i * 5 + r * 3) % 4: k.panel("glow:" + ["#4dffb0", "#ffb040", "#ff4030"][(i + r * 2) % 3], X * at(Vector3(-.36 + i * .12, .49 + r * .28, .347)), .05, .04)
	for i in 3: k.pipe("col:#8c2f26", [X * Vector3(-.3 + i * .3, 2.28, 0), X * Vector3(-.3 + i * .3, 3.2, 0), X * Vector3(-.3 + i * .3, 3.2, -.5)], .035, 6)

static func crane(k: MeshKit, x0: float, x1: float, z: float, h: float, hx: float) -> void:
	for dz: float in [-.55, .55]: k.prism("hazard", Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x1, h - .75, z + dz)), [Vector2(-.14, 0), Vector2(-.14, .07), Vector2(-.03, .1), Vector2(-.03, .45), Vector2(-.14, .48), Vector2(-.14, .55), Vector2(.14, .55), Vector2(.14, .48), Vector2(.03, .45), Vector2(.03, .1), Vector2(.14, .07), Vector2(.14, 0), Vector2(-.14, 0)], x1 - x0, true)
	k.cbox("steel", at(Vector3(hx, h - .55, z)), Vector3(1.1, .5, 1.5), .08); k.lathe("steel", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(hx, h - .95, z)), [Vector2(0, -.4), Vector2(.2, -.4), Vector2(.2, .4), Vector2(0, .4)], 14)
	k.pipe("steel", [Vector3(hx, h - 1.0, z), Vector3(hx, 3.5, z)], .02, 6); k.cbox("hazard", at(Vector3(hx, 3.4, z)), Vector3(.3, .34, .2), .05)
	k.pipe("steel", [Vector3(hx, 3.25, z), Vector3(hx, 3.02, z), Vector3(hx + .16, 2.92, z), Vector3(hx + .2, 3.08, z)], .035, 8, .09)

## Front of the locomotive: one side outline, pushed across, with a rounded nose, lamps and a cow-catcher.
static func loco(k: MeshKit, X: Transform3D) -> void:
	var pr := [Vector2(1.7, .55), Vector2(1.9, .9), Vector2(1.86, 1.5), Vector2(1.55, 1.85), Vector2(.95, 2.0), Vector2(.7, 2.95), Vector2(.35, 3.3), Vector2(-3.0, 3.3), Vector2(-3.0, .55), Vector2(1.7, .55)]
	k.prism("trainmetal", X * side(2.7), pr, 2.7); k.prism("col:#8c1f1a", X * side(2.78), [Vector2(1.72, .95), Vector2(1.94, .95), Vector2(1.92, 1.28), Vector2(-3.0, 1.28), Vector2(-3.0, .95), Vector2(1.72, .95)], 2.78)
	k.prism("steel", X * side(2.5), [Vector2(1.7, .55), Vector2(2.25, .12), Vector2(2.2, .06), Vector2(1.2, .06), Vector2(1.2, .55), Vector2(1.7, .55)], 2.5)
	var w := X * Transform3D(Basis(Vector3.RIGHT, -.258), Vector3(0, 2.12, .93))
	for s: float in [-.62, .62]: k.panel("col:#0b1420", w * at(Vector3(s, 0, .01)), 1.1, .72); k.lathe("steel", X * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * 1.5, 1.52, 1.72)), [Vector2(.24, -.1), Vector2(.24, .14), Vector2(.2, .16), Vector2(.18, .1)], 18); k.lathe("glow:#fff0c0", X * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * 1.5, 1.52, 1.72)), [Vector2(.18, .1), Vector2(.0, .13)], 18)
	sign_box(k, X * at(Vector3(0, 2.98, .72)), 0, 1.7)

## One coach of the train that rushes through the far track.
static func coach(k: MeshKit, X: Transform3D, L: float) -> void:
	k.prism("trainmetal", X, [Vector2(-1.3, .1), Vector2(-1.4, .9), Vector2(-1.4, 2.5), Vector2(-1.1, 3.0), Vector2(1.1, 3.0), Vector2(1.4, 2.5), Vector2(1.4, .9), Vector2(1.3, .1), Vector2(-1.3, .1)], L)
	for s: float in [-1.0, 1.0]:
		for i in int(L / 2.2): k.panel("carwin", X * at(Vector3(s * 1.41, 1.05, 1.1 + i * 2.2), s * PI / 2), 1.5, .85)
