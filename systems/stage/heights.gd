class_name Heights extends RefCounted
## Rooms of stages 4 to 6: Neon Heights, Iron Depths and the Jade Palace. Drawn from outlines with MeshKit, like Places.

const E90 := PI / 2
static func at(p: Vector3, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), p)

static func props(b: StageBuilder, r: Dictionary) -> void:
	var x: float = r.rect[0]; var z: float = r.rect[1]; var w: float = r.rect[2]; var d: float = r.rect[3]; var top := b._h(r); var cx := x + w / 2; var cz := z + d / 2; var k := MeshKit.new()
	match r.props:
		# ---------------------------------------------------------------- Neon Heights
		"hillstreet":
			RailKit.shop(k, at(Vector3(x + .16, 0, z + 4.0), E90), 5.0, 5, "#e8a25a"); RailKit.shop(k, at(Vector3(x + w - .16, 0, z + 3.6), -E90), 5.0, 6, "#4fb8d8")
			RailKit.shop(k, at(Vector3(x + .16, 0, z + 20.6), E90), 4.6, 7, "#ff5fae"); RailKit.shop(k, at(Vector3(x + w - .16, 0, z + 20.6), -E90), 4.6, 5, "#c9963a")
			for q: Array in [[x + .75, z + 7.4, E90], [x + w - .75, z + 17.2, -E90]]: RailKit.lamp_post(k, Vector3(q[0], 0, q[1]), q[2]); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(.4, 4, .4), .3)
			for i in 5:      # lanterns strung over the slope
				var zz := z + 8.6 + i * 1.9; k.pipe("col:#15171d", [Vector3(x, 4.6, zz), Vector3(cx, 4.1, zz), Vector3(x + w, 4.6, zz)], .015, 5, 1.5)
				for j in 3: Places.paper_lantern(k, Vector3(x + w * (j + 1) / 4.0, 3.95 + (.15 if j != 1 else 0.0), zz), .2)
			for s: float in [1.6, w - 1.6]:
				for q: Array in [[z + .3, 7.6], [z + 8.1, 7.8], [z + 16.1, d - 16.4]]: k.prism("concrete", Transform3D(Basis(), Vector3(x + s, 0, q[0])), [Vector2(-.12, 0), Vector2(-.1, .05), Vector2(.1, .05), Vector2(.12, 0)], q[1], false)
			b._lamp(Vector3(cx, 3.2, z + 12), Color("#ff9a50"), 1.6, 10); b._lamp(Vector3(cx, 3.2, z + d - 2.2), Color("#ff5fc0"), 1.8, 8)
		"lobby":
			for q: Array in [[x + 3.4, z + 3.4], [x + w - 3.4, z + 3.4], [x + 3.4, z + d - 3.4], [x + w - 3.4, z + d - 3.4]]: RailKit.column(k, Vector3(q[0], 0, q[1]), top); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(.9, 4, .9), .85)
			_sofa(k, at(Vector3(x + .7, 0, cz), E90), 3.0, "#5a2348"); b._solid(Vector3(x + .7, 0, cz), Vector3(.9, 1, 3.0)); _counter(k, at(Vector3(x + w - 1.1, 0, cz), -E90), 4.6, "#ff4fb0"); b._solid(Vector3(x + w - 1.1, 0, cz), Vector3(.9, 1.2, 4.6))
			_strips(k, x, z, w, d, 3.1, "#ff4fb0"); Places._ring(k, Vector3(cx, 0, cz), 2.4, "#b8902a")
			b._lamp(Vector3(x + w - 2.2, 2.0, cz), Color("#ff4fb0"), 1.8, 7); b._lamp(Vector3(cx, 3.6, cz), Color("#ffd9b0"), 1.2, 9)
		"club":
			var fz := z + 10.6; var fd := d - 12.2; var n := 6      # the raised dance floor: lit tiles
			for i in n:
				for j in n:
					var c: String = ["#ff3f9a", "#3fd8ff", "#8a4fff", "#23242e", "#ffb03f", "#1c1d26"][(i * 5 + j * 3 + i * j) % 6]; var a := Vector3(cx - 4.2 + i * 1.4, .012, fz + j * fd / n); var m := ("glow:" + Color(c).darkened(.45).to_html(false).insert(0, "#")) if not c in ["#23242e", "#1c1d26"] else "col:" + c
					k.quad(m, a + Vector3(.04, 0, fd / n - .04), a + Vector3(1.36, 0, fd / n - .04), a + Vector3(1.36, 0, .04), a + Vector3(.04, 0, .04), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
			for s: float in [-1.0, 1.0]:      # speaker stacks by the stage and booths by the door
				var p := Vector3(cx + s * (w / 2 - .9), 0, z + d - 1.6); _speakers(k, at(p, PI)); k = b._put(k, p, Vector3(1.3, 3, 1.1), .9)
				_sofa(k, at(Vector3(cx + s * (w / 2 - .7), 0, z + 3.4), -s * E90), 4.2, "#3a2a6a"); b._solid(Vector3(cx + s * (w / 2 - .7), 0, z + 3.4), Vector3(.9, 1, 4.2))
				RailKit.sign_box(k, at(Vector3(cx + s * (w / 2 - .12), 2.6, z + 12.5), -s * E90), 5 if s > 0 else 6, 4.2)
			_strips(k, x, z, w, d, 3.4, "#3fd8ff")
			for q: Array in [["#ff3f9a", -3.0], ["#3fd8ff", 0.0], ["#8a4fff", 3.0]]:
				var p := Vector3(cx + q[1], top - .5, z + 13.6); k.lathe("steel", at(p), [Vector2(.0, .3), Vector2(.2, .28), Vector2(.24, -.1), Vector2(.2, -.16)], 14); k.lathe("glow:" + q[0], at(p), [Vector2(.2, -.16), Vector2(0, -.18)], 14); b._lamp(p - Vector3(0, 1.4, 0), Color(q[0]), 2.2, 7)
			k.lathe("trainmetal", at(Vector3(cx, top - 1.15, z + 15.2)), [Vector2(0, -.5), Vector2(.25, -.43), Vector2(.43, -.25), Vector2(.5, 0), Vector2(.43, .25), Vector2(.25, .43), Vector2(0, .5)], 16); k.pipe("steel", [Vector3(cx, top - .65, z + 15.2), Vector3(cx, top, z + 15.2)], .02, 5)
		"kitchen":
			for s: float in [-1.0, 1.0]: _counter(k, at(Vector3(cx + s * (w / 2 - .5), 0, z + 8.0), -s * E90), 6.4, "#7fe0ff" if s > 0 else "#ffb060"); b._solid(Vector3(cx + s * (w / 2 - .45), 0, z + 8.0), Vector3(.9, 1.2, 6.4))
			for i in 4: var p := Vector3(x + .5, 1.02, z + 5.6 + i * 1.5); k.lathe("steel", at(p), [Vector2(.2, 0), Vector2(.22, .03), Vector2(.22, .3), Vector2(.24, .32), Vector2(.2, .32), Vector2(.19, .26), Vector2(0, .26)], 16); k.pipe("steel", [p + Vector3(.2, .24, 0), p + Vector3(.42, .26, 0)], .018, 6)
			k.prism("trainmetal", Transform3D(Basis(), Vector3(x + .1, 2.3, z + 5.0)), [Vector2(0, 0), Vector2(0, 1.2), Vector2(.4, 1.2), Vector2(1.0, .15), Vector2(1.0, 0), Vector2(0, 0)], 6.2)      # hood
			for i in 7: var p := Vector3(x + w - .6, 2.1, z + 5.4 + i * .85); k.pipe("steel", [p + Vector3(0, .3, 0), p, p + Vector3(-.1, -.12, 0)], .012, 5, .03); k.lathe("steel", at(p + Vector3(0, -.42, 0)), [Vector2(0, 0), Vector2(.14, .02), Vector2(.17, .14), Vector2(.15, .14), Vector2(.02, .3)], 12)
			b._lamp(Vector3(x + 1.6, 2.2, z + 8), Color("#ffb060"), 1.6, 6); b._lamp(Vector3(cx, top - 1.0, z + 3), Color("#dff4ff"), 1.4, 8); b._lamp(Vector3(cx, top - 1.0, z + d - 3), Color("#dff4ff"), 1.4, 8)
		"carramp":
			for i in 4:
				var zz := z + 3.4 + i * 4.4
				for s: float in [-1.0, 1.0]: k.cbox("hazard", at(Vector3(cx + s * (w / 2 - .1), .55, zz)), Vector3(.14, .5, 1.5), .03); k.cbox("glow:#ffe6b0", at(Vector3(cx + s * (w / 2 - .14), 2.7, zz)), Vector3(.08, .12, 1.4), .02)
				for s: float in [-1.0, 1.0]: k.quad("col:#d8c25a", Vector3(cx - .1 if s > 0 else cx - .9, .014, zz + (.0 if s > 0 else -.8)), Vector3(cx + .9 if s > 0 else cx + .1, .014, zz + (-.8 if s > 0 else 0.0)), Vector3(cx + .9 if s > 0 else cx + .1, .014, zz + (-1.05 if s > 0 else -.25)), Vector3(cx - .1 if s > 0 else cx - .9, .014, zz + (-.25 if s > 0 else -1.05)), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
				if i % 2 == 0: b._lamp(Vector3(cx, 2.7, zz), Color("#ffe0a8"), 1.5, 9)
		"helipad":
			var c := Vector3(cx, 0, z + 13.5); Places._ring(k, c, 5.0, "#e6dfcc"); Places._ring(k, c, 5.3, "#d8a326")
			for q: Array in [[-1.2, 3.2, .5], [1.2, 3.2, .5], [0.0, .5, 2.0]]: k.quad("col:#e6dfcc", c + Vector3(q[0] - q[2] / 2, .014, q[1] / 2), c + Vector3(q[0] + q[2] / 2, .014, q[1] / 2), c + Vector3(q[0] + q[2] / 2, .014, -q[1] / 2), c + Vector3(q[0] - q[2] / 2, .014, -q[1] / 2), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
			for i in 12: var a := TAU * i / 12; k.lathe("glow:#ff5a3a" if i % 2 else "glow:#7fe0ff", at(c + Vector3(cos(a) * 5.7, 0, sin(a) * 5.7)), [Vector2(.09, 0), Vector2(.08, .05), Vector2(0, .07)], 10)
			b.zones[r.id].add_child(k.build(true)); k = MeshKit.new()
			for q: Array in [[Vector3(cx, 0, z + d + 4.5), PI, 6], [Vector3(x - 4.5, 0, cz), E90, 5], [Vector3(x + w + 4.5, 0, cz), -E90, 7]]:
				var X := at(q[0], q[1])
				for s: float in [-3.4, 0.0, 3.4]: k.pipe("steel", [X * Vector3(s, -6, 0), X * Vector3(s, 6.4, 0)], .1, 8)
				RailKit.sign_box(k, X * at(Vector3(0, 2.5, .15)), q[2], 7.6)
				for i in 2: RailKit.poster(k, X * at(Vector3(-2.5 + i * 5.0, 3.9, .2)), i * 3 + int(q[2]) % 3, 2.3)
				for y: float in [2.42, 3.62]: k.cbox("glow:#ff4fb0" if q[2] == 6 else "glow:#4fe0ff", X * at(Vector3(0, y, .3)), Vector3(8.0, .05, .05), .01)
			b._lamp(Vector3(x + 2, 3.6, z + 3), Color("#ffd2a0"), 1.7, 12); b._lamp(Vector3(x + w - 2, 3.6, z + d - 3), Color("#9fc4ff"), 1.8, 12); b._lamp(Vector3(cx, 3.0, z + d - .6), Color("#ff4fb0"), 2.2, 10)
		# ---------------------------------------------------------------- Iron Depths
		"dock":
			for s: float in [-1.0, 1.0]: var p := Vector3(cx + s * (w / 2 - 1.8), 0, z + 5.0 + (4.0 if s > 0 else 0.0)); b.container(k, p, 0.0, "#7a3a24" if s > 0 else "#3a4f5a"); k = b._put(k, p, Vector3(2.5, 2.6, 6.1), 1.5)
			RailKit.crane(k, x + .3, x + w - .3, z + 13.0, top - .75, cx + 2.4); _strips(k, x, z, w, d, 1.3, "#ffb040")
		"chute":
			for s: float in [-1.0, 1.0]:      # handrails, pipes and warning lamps down the slope
				for q: Array in [[z + .4, 1.6], [z + 2.0, d - 4.0], [z + d - 2.0, 1.6]]: k.pipe("col:#c9a21a", [Vector3(cx + s * (w / 2 - .35), 1.0, q[0]), Vector3(cx + s * (w / 2 - .35), 1.0, q[0] + q[1])], .045, 8); k.pipe("steel", [Vector3(cx + s * (w / 2 - .2), top - .7, q[0]), Vector3(cx + s * (w / 2 - .2), top - .7, q[0] + q[1])], .16, 10)
				for i in 8: var zz := z + .5 + i * (d - 1.0) / 7.0; k.pipe("steel", [Vector3(cx + s * (w / 2 - .35), 0, zz), Vector3(cx + s * (w / 2 - .35), 1.0, zz)], .03, 6)
			for i in 3: k.quad("hazard", Vector3(x + .4, .012, z + 4.6 + i * 5.0), Vector3(x + w - .4, .012, z + 4.6 + i * 5.0), Vector3(x + w - .4, .012, z + 4.2 + i * 5.0), Vector3(x + .4, .012, z + 4.2 + i * 5.0), Vector2(0, .4), Vector2(w, .4), Vector2(w, 0), Vector2.ZERO); b._lamp(Vector3(cx, top - 1.2, z + 3.2 + i * 5.6), Color("#ff7a30"), 1.7, 8.5)
		"smelter":
			for s: float in [-1.0, 1.0]: _furnace(k, at(Vector3(cx + s * 6.0, 0, z + d - .1), PI))
			for q: Array in [[x + 2.6, z + 3.0], [x + w - 2.6, z + 3.0]]:      # ladles of molten metal
				var p := Vector3(q[0], 0, q[1]); k.lathe("plate", at(p), [Vector2(.7, 0), Vector2(.9, .15), Vector2(1.05, 1.5), Vector2(1.18, 1.55), Vector2(1.18, 1.68), Vector2(1.0, 1.68), Vector2(.96, 1.45), Vector2(0, 1.45)], 22); k.lathe("lava", at(p), [Vector2(.97, 1.5), Vector2(0, 1.52)], 18); Places.chain(k, p + Vector3(0, 2.6, 0), top - 2.6); k.pipe("steel", [p + Vector3(-1.12, 1.4, 0), p + Vector3(-1.12, 2.5, 0), p + Vector3(1.12, 2.5, 0), p + Vector3(1.12, 1.4, 0)], .06, 7, .15); k = b._put(k, p, Vector3(2.2, 2, 2.2), 1.2); b._lamp(p + Vector3(0, 2.2, 0), Color("#ff7a28"), 1.8, 7)
			var side := x + .9      # slag channel along the wall
			for q: Array in [[z + .4, 5.6], [z + d - 1.9, 1.5]]: k.quad("lava", Vector3(side - .5, .05, q[0] + q[1]), Vector3(side + .5, .05, q[0] + q[1]), Vector3(side + .5, .05, q[0]), Vector3(side - .5, .05, q[0]), Vector2(0, q[1]), Vector2(1, q[1]), Vector2.RIGHT, Vector2.ZERO) if q[1] > 2 else null
			b._lamp(Vector3(cx, 3.4, cz), Color("#ffb070"), 1.7, 12); b._lamp(Vector3(cx, 2.0, z + d - 1.6), Color("#ff7a30"), 2.0, 9)
		"control":
			b.console(k, at(Vector3(cx, 0, z + d - .75), PI), 5.0); b._solid(Vector3(cx, 0, z + d - .6), Vector3(5.0, 1.2, .8))
			for i in 4: RailKit.relay(k, at(Vector3(x + 1.6 + i * 1.25, 0, z + .42)))
			b._solid(Vector3(x + 3.5, 0, z + .4), Vector3(5.2, 2.3, .7))
			b._lamp(Vector3(cx, 2.4, z + d - 2.2), Color("#7fe0ff"), 1.7, 7); b._lamp(Vector3(cx, 3.0, z + 3), Color("#ffd2a0"), 1.2, 7)
		"gears":
			for s: float in [-1.0, 1.0]:
				for i in 2: Places.gear(k, Transform3D(Basis(Vector3.UP, -s * E90), Vector3(cx + s * (w / 2 - .08), 2.4 + i * 1.5, cz - 2.6 + i * 3.4)), 1.7 - i * .5, 16 - i * 5)
				var p := Vector3(cx + s * (w / 2 - 2.6), 0, z + d - 3.2); k.lathe("steel", at(p), [Vector2(1.0, 0), Vector2(1.0, .3), Vector2(.7, .5), Vector2(.7, 2.2), Vector2(.9, 2.4), Vector2(.9, 2.7), Vector2(.3, 3.0), Vector2(.3, top)], 20); k.lathe("glow:#ff8a30", at(p), [Vector2(.71, 1.2), Vector2(.71, 1.36)], 20); k = b._put(k, p, Vector3(1.8, 3, 1.8), 1.1)
			b._lamp(Vector3(x + 2, 3, cz), Color("#ff9a50"), 1.6, 9); b._lamp(Vector3(x + w - 2, 3, cz), Color("#ff9a50"), 1.6, 9); b._lamp(Vector3(cx, 3.6, cz), Color("#ffe0b8"), 1.3, 10)
		"crucible":
			for s: float in [-1.0, 0.0, 1.0]: _furnace(k, at(Vector3(cx + s * 5.6, 0, z + d - .1), PI))
			for s: float in [-1.0, 1.0]:      # lakes of fire behind a kerb on both sides of the pit floor
				var xx := cx + s * (w / 2 - 1.1); var z0 := z + 9.0; var L := d - 9.4
				k.quad("lava", Vector3(xx - .9, .06, z0 + L), Vector3(xx + .9, .06, z0 + L), Vector3(xx + .9, .06, z0), Vector3(xx - .9, .06, z0), Vector2(0, L), Vector2(1.8, L), Vector2(1.8, 0), Vector2.ZERO)
				k.prism("plate", Transform3D(Basis(), Vector3(xx - s * 1.0, 0, z0 - .1)), [Vector2(-.14, 0), Vector2(-.1, .3), Vector2(.1, .3), Vector2(.14, 0)], L, false); k.prism("plate", at(Vector3(xx, 0, z0 - .1), 0) * RailKit.side(2.1), [Vector2(-.14, 0), Vector2(-.1, .3), Vector2(.1, .3), Vector2(.14, 0)], 2.1); b._solid(Vector3(xx, 0, z0 + L / 2), Vector3(2.1, 1.2, L)); b._lamp(Vector3(xx, 1.6, z0 + 3), Color("#ff6a20"), 2.2, 8); b._lamp(Vector3(xx, 1.6, z0 + 8), Color("#ff6a20"), 2.0, 8)
			Places._ring(k, Vector3(cx, 0, z + 14.0), 4.6, "#c46a1a"); Places._ring(k, Vector3(cx, 0, z + 14.0), 1.8, "#c46a1a"); b._lamp(Vector3(cx, 4.4, z + 13), Color("#ffb878"), 1.6, 13)
			for q: Array in [[cx - 3, z + 5.0, 3.6], [cx + 3.4, z + 4.4, 4.2]]: Places.chain(k, Vector3(q[0], q[2], q[1]), top - q[2])
		# ---------------------------------------------------------------- Jade Palace
		"palace_steps":
			for s: float in [-1.0, 1.0]:
				for zz: float in [z + 3.0, z + d - 2.4]: Places.stone_lantern(k, Vector3(cx + s * 4.6, 0, zz), 1.15); k = b._put(k, Vector3(cx + s * 4.6, 0, zz), Vector3(.9, 2, .9), .6); b._lamp(Vector3(cx + s * 4.2, 1.8, zz), Color("#ffb060"), 1.2, 6)
				Places.tree(k, Vector3(cx + s * (w / 2 + 2.6), 0, z + 6), 6.2, 41 + int(s)); Places.tree(k, Vector3(cx + s * (w / 2 + 2.8), 0, z + d - 4), 6.0, 51 + int(s))
			Places.torii(k, at(Vector3(cx, 0, z + 5.6)), 6.4, 5.0); b._solid(Vector3(cx - 3.3, 0, z + 5.6), Vector3(.6, 3, .6)); b._solid(Vector3(cx + 3.3, 0, z + 5.6), Vector3(.6, 3, .6))
			Places.pagoda(k, at(Vector3(cx - 17, 0, z + d + 14)), 6.0, 4)
		"gallery":
			for s: float in [-1.0, 1.0]:
				for i in 2: var zz := z + 4.6 + i * 8.8; Places.banner(k, at(Vector3(cx + s * (w / 2 - .1), 0, zz), -s * E90), top - 1.0, 2.2, "#1f5a44" if i else "#a3221a")
			_carpet(k, cx, z + .3, d - .6, 1.5, "#7a1c1c"); b._lamp(Vector3(cx, 3.0, cz), Color("#ffe0b0"), 1.5, 9)
		"garden2":
			for q: Array in [[x + 3.0, z + 3.4, 61], [x + w - 3.0, z + d - 3.4, 67]]: Places.tree(k, Vector3(q[0], 0, q[1]), 5.8, q[2]); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(.7, 3, .7), .9)
			for q: Array in [[x + 1.6, z + d - 2.0], [x + w - 1.6, z + 2.0]]: Places.bamboo(k, Vector3(q[0], 0, q[1]), int(q[0] * 3)); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(1.2, 2, 1.2), 1.0)
			for s: float in [-1.0, 1.0]: Places.stone_lantern(k, Vector3(cx + s * 3.4, 0, z + d - 1.6), 1.1); k = b._put(k, Vector3(cx + s * 3.4, 0, z + d - 1.6), Vector3(.8, 2, .8), .55); b._lamp(Vector3(cx + s * 3.4, 1.8, z + d - 2.2), Color("#ffb060"), 1.2, 6)
			Places.drum(k, at(Vector3(x + w - 1.6, 0, z + 8.4), -E90)); k = b._put(k, Vector3(x + w - 1.6, 0, z + 8.4), Vector3(1.4, 2, 1.7), 1.0); Places.pagoda(k, at(Vector3(cx + 17, 0, cz + 6)), 7.0, 4)
		"stairhall":
			for q: Array in [[z + .3, 2.6], [z + d - 3.0, 2.7]]: _carpet(k, cx, q[0], q[1], 1.4, "#7a1c1c")
			for i in 4:
				for s: float in [-1.0, 1.0]: var p := Vector3(cx + s * (w / 2 - .4), 2.5, z + 2.4 + i * 5.0); Places.paper_lantern(k, p, .22); k.pipe("wood", [p + Vector3(0, .3, 0), p + Vector3(0, .5, 0), p + Vector3(s * .36, .5, 0)], .03, 6, .08)
				b._lamp(Vector3(cx, 2.6, z + 2.4 + i * 5.0), Color("#ffc080"), 1.2, 7)
		"treasury":
			for s: float in [-1.0, 1.0]: Places.shelf(k, at(Vector3(cx + s * 5.4, 0, z + .5)), 2.6); b._solid(Vector3(cx + s * 5.4, 0, z + .45), Vector3(2.7, 2.3, .6)); Places.burner(k, Vector3(cx + s * (w / 2 - 1.3), 0, z + d - 1.6)); k = b._put(k, Vector3(cx + s * (w / 2 - 1.3), 0, z + d - 1.6), Vector3(1.2, 1.1, 1.2), .8); b._lamp(Vector3(cx + s * 6, 2.0, z + d - 2.4), Color("#ff9a50"), 1.3, 6)
			_carpet(k, cx, z + .3, d - .6, 1.5, "#1f5a44"); b._lamp(Vector3(cx, 3.2, cz), Color("#ffe0b0"), 1.5, 10)
		"throne":
			_carpet(k, cx, z + .4, 7.2, 1.6, "#7a1c1c"); Places._ring(k, Vector3(cx, 0, z + 15.5), 5.0, "#b8902a"); Places._ring(k, Vector3(cx, 0, z + 15.5), 1.8, "#7a1c1c")
			var X := at(Vector3(cx, 0, z + d - 1.2), PI)      # the jade throne
			k.cbox("concrete", X * at(Vector3(0, .2, 0)), Vector3(3.4, .4, 1.8), .06); k.cbox("col:#2f8a62", X * at(Vector3(0, .75, -.05)), Vector3(1.7, .7, 1.1), .1)
			k.prism("col:#2f8a62", X * at(Vector3(0, .4, -.75)), [Vector2(-1.0, 0), Vector2(-1.15, 1.6), Vector2(-1.35, 2.3), Vector2(-.7, 2.1), Vector2(-.35, 2.75), Vector2(0, 3.1), Vector2(.35, 2.75), Vector2(.7, 2.1), Vector2(1.35, 2.3), Vector2(1.15, 1.6), Vector2(1.0, 0), Vector2(-1.0, 0)], .24)
			k.lathe("glow:#ffd24a", X * at(Vector3(0, 2.6, -.5)) * Transform3D(Basis(Vector3.RIGHT, E90), Vector3.ZERO), [Vector2(.34, 0), Vector2(.3, .07), Vector2(0, .09)], 22)
			for s: float in [-1.0, 1.0]: k.pipe("col:#b8902a", [X * Vector3(s * .95, .4, .5), X * Vector3(s * .95, 1.35, .5), X * Vector3(s * .95, 1.4, -.5)], .09, 9, .2)
			k = b._put(k, Vector3(cx, 0, z + d - 1.2), Vector3(3.4, 3, 1.8), 1.7)
			for q: Array in [[x + 1.6, z + 1.8], [x + w - 1.6, z + 1.8], [x + 1.6, z + d - 1.8], [x + w - 1.6, z + d - 1.8]]: Places.stone_lantern(k, Vector3(q[0], 0, q[1]), 1.45); k = b._put(k, Vector3(q[0], 0, q[1]), Vector3(1.2, 3, 1.2), .8); b._lamp(Vector3(q[0], 2.2, q[1]), Color("#ffa850"), 1.7, 8)
			b._lamp(Vector3(cx, 2.6, z + d - 3.4), Color("#7fffc0"), 1.6, 8)
			Places.pagoda(k, at(Vector3(cx + 19, -5, z + d + 8)), 7.0, 4); Places.pagoda(k, at(Vector3(cx - 18, -6, z + 6)), 6.0, 3)
	if k.parts.size(): b.zones[r.id].add_child(k.build(true))

static func _strips(k: MeshKit, x: float, z: float, w: float, d: float, y: float, c: String) -> void:
	for q: Array in [[x + .1, z + d / 2, .05, d - .3], [x + w - .1, z + d / 2, .05, d - .3]]: k.cbox("glow:" + c, at(Vector3(q[0], y, q[1])), Vector3(q[2], .06, q[3]), .01)
static func _carpet(k: MeshKit, cx: float, z: float, d: float, h: float, c: String) -> void:
	k.quad("col:" + c, Vector3(cx - h, .012, z + d), Vector3(cx + h, .012, z + d), Vector3(cx + h, .012, z), Vector3(cx - h, .012, z), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	for s: float in [-1.0, 1.0]: k.quad("col:#b8902a", Vector3(cx + s * (h - .16) - .05, .016, z + d), Vector3(cx + s * (h - .16) + .05, .016, z + d), Vector3(cx + s * (h - .16) + .05, .016, z), Vector3(cx + s * (h - .16) - .05, .016, z), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
static func _sofa(k: MeshKit, X: Transform3D, L: float, c: String) -> void:
	k.prism("col:" + c, X * RailKit.side(L), [Vector2(-.42, .08), Vector2(-.42, .86), Vector2(-.34, .94), Vector2(-.2, .9), Vector2(-.12, .5), Vector2(.36, .46), Vector2(.42, .38), Vector2(.42, .08), Vector2(-.42, .08)], L)
	for i in int(L / .95): k.cbox("col:" + Color(c).lightened(.12).to_html(false).insert(0, "#"), X * at(Vector3(-L / 2 + .5 + i * .97, .52, .12)), Vector3(.9, .12, .52), .05)
	k.cbox("glow:#ff4fb0", X * at(Vector3(0, .04, .36)), Vector3(L - .1, .03, .03), .008)
static func _counter(k: MeshKit, X: Transform3D, L: float, c: String) -> void:
	k.prism("trainmetal", X * RailKit.side(L), [Vector2(-.4, 0), Vector2(-.4, .94), Vector2(.3, .94), Vector2(.36, .2), Vector2(.28, .1), Vector2(.28, 0), Vector2(-.4, 0)], L); k.cbox("concrete", X * at(Vector3(0, .98, 0)), Vector3(L + .1, .08, .94), .025); k.cbox("glow:" + c, X * at(Vector3(0, .9, .4)), Vector3(L - .1, .04, .04), .01)
	for i in int(L): k.cbox("steel", X * at(Vector3(-L / 2 + .5 + i, .55, .335)), Vector3(.86, .56, .03), .012)
static func _speakers(k: MeshKit, X: Transform3D) -> void:
	for i in 3:
		k.cbox("col:#17181f", X * at(Vector3(0, .5 + i * .98, 0)), Vector3(1.2, .95, .9), .05)
		for q: Array in [[-.3, .28], [.3, .28]]: k.lathe("steel", X * Transform3D(Basis(Vector3.RIGHT, E90), Vector3(q[0], .5 + i * .98, .46)), [Vector2(.27, 0), Vector2(.25, .03), Vector2(.2, -.04), Vector2(.08, -.09), Vector2(.0, -.05)], 18)
	k.cbox("glow:#8a4fff", X * at(Vector3(0, 2.99, .3)), Vector3(1.1, .05, .05), .01)
static func _furnace(k: MeshKit, X: Transform3D) -> void:
	var n := 10
	for i in n:
		var a0 := PI * i / n; var a1 := PI * (i + 1) / n; var I := func(a: float, rr: float, zz: float) -> Vector3: return X * Vector3(-cos(a) * rr, 1.2 + sin(a) * rr, zz)
		k.quad("lava", I.call(a0, 0.0, .12), I.call(a1, 0.0, .12), I.call(a1, 1.15, .12), I.call(a0, 1.15, .12), Vector2(.5, .5), Vector2(.5, .5), Vector2(.5 + cos(a1) * .5, .5 - sin(a1) * .5), Vector2(.5 + cos(a0) * .5, .5 - sin(a0) * .5))
		k.quad("brick", I.call(a1, 1.15, .34), I.call(a1, 1.6, .34), I.call(a0, 1.6, .34), I.call(a0, 1.15, .34), Vector2(i + 1, 0) * .3, Vector2(i + 1, .5) * .3, Vector2(i, .5) * .3, Vector2(i, 0) * .3); k.quad("brick", I.call(a0, 1.15, .1), I.call(a1, 1.15, .1), I.call(a1, 1.15, .34), I.call(a0, 1.15, .34), Vector2(i, 0) * .3, Vector2(i + 1, 0) * .3, Vector2(i + 1, .3) * .3, Vector2(i, .3) * .3)
	k.panel("lava", X * at(Vector3(0, .15, .12)), 2.3, 1.06); k.cbox("plate", X * at(Vector3(0, .12, .34)), Vector3(3.4, .32, .4), .05)
	for sx: float in [-1.38, 1.38]: k.cbox("brick", X * at(Vector3(sx, .65, .24)), Vector3(.44, 1.2, .24), .03)
	for i in 5: k.pipe("steel", [X * Vector3(-.84 + i * .42, .2, .28), X * Vector3(-.84 + i * .42, 1.8 + .36 * sin((i + .5) * .63), .28)], .04, 6)
