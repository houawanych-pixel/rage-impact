class_name Breakable extends StaticBody3D
## Things that break: hit them, or knock, throw or push somebody into them.
const LAYER := 32                  # fighters bump into these; throws are aimed as if they were not there
const KINDS := {      # half width, half depth, height, what the pieces are made of, sound
	"crate": [.42, .42, .9, ["crate", "wood"], "crash"], "barrel": [.36, .36, 1.0, ["wood", "steel"], "crash"], "drum": [.34, .34, .95, ["col:#a8321f", "steel"], "wall"], "vase": [.34, .34, 1.5, ["col:#2f6a7a", "col:#e6dfcc"], "glass"],
	"table": [.85, .5, .9, ["wood", "col:#e6dfcc"], "crash"], "case": [.6, .45, 1.6, ["glass", "wood"], "glass"], "glass": [1.15, .14, 2.3, ["glass"], "glass"], "sign": [.55, .22, 1.7, ["glow:#ff4fb0", "steel"], "glass"], "statue": [.42, .42, 2.0, ["concrete"], "crash"],
	"ice": [.5, .5, 1.9, ["ice", "snow"], "glass"], "tube": [.4, .4, 1.9, ["glass", "glow:#7fe8ff"], "glass"], "snowman": [.45, .45, 1.6, ["snow"], "crash"], "basket": [.45, .36, .8, ["wood", "col:#9fb4c4"], "crash"]}
var kind := "crate"; var broken := false; var view: Node3D
static func make(k: String, p: Vector3, yaw: float, lift: float) -> Breakable:
	var b := Breakable.new(); b.kind = k; b.position = p; b.rotation.y = yaw; b.view = Node3D.new(); b.view.position.y = lift; return b
func _ready() -> void:
	add_to_group("breaks"); collision_layer = LAYER; collision_mask = 0; var q: Array = KINDS[kind]; add_child(view)
	var k := MeshKit.new(); _draw(k); view.add_child(k.build(true))
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(q[0] * 2, 1.6, q[1] * 2); c.shape = b; c.position.y = .8; add_child(c)
func near(p: Vector3, r: float) -> bool:
	var l := global_transform.affine_inverse() * p; return absf(l.x) < float(KINDS[kind][0]) + r and absf(l.z) < float(KINDS[kind][1]) + r
func bits() -> Array: return KINDS[kind][3]
func noise() -> String: return KINDS[kind][4]
func middle() -> Vector3: return global_position + Vector3(0, float(KINDS[kind][2]) * .5, 0)
func spread() -> Vector3: return Vector3(KINDS[kind][0], float(KINDS[kind][2]) * .5, KINDS[kind][1])
func smash() -> void: broken = true; queue_free()
func _at(p: Vector3, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), p)
func _draw(k: MeshKit) -> void:
	match kind:
		"crate": k.cbox("crate", _at(Vector3(0, .42, 0)), Vector3(.84, .84, .84), .05, 1.19)
		"barrel":
			k.lathe("wood", _at(Vector3.ZERO), [Vector2(.27, 0), Vector2(.33, .22), Vector2(.36, .5), Vector2(.33, .78), Vector2(.27, 1.0), Vector2(.24, 1.0), Vector2(.23, .95), Vector2(0, .95)], 18, 5)
			for y: float in [.16, .36, .64, .84]: var r := .27 + .09 * sin(y * PI); k.lathe("steel", _at(Vector3.ZERO), [Vector2(r, y - .03), Vector2(r + .015, y - .02), Vector2(r + .015, y + .02), Vector2(r, y + .03)], 18)
		"drum":
			var o: Array = [Vector2(.0, .0), Vector2(.3, 0), Vector2(.32, .03)]
			for y: float in [.3, .6]: o += [Vector2(.31, y - .03), Vector2(.335, y), Vector2(.31, y + .03)]
			k.lathe("col:#a8321f", _at(Vector3.ZERO), o + [Vector2(.32, .9), Vector2(.3, .93), Vector2(.28, .9), Vector2(0, .9)], 22); k.lathe("hazard", _at(Vector3.ZERO), [Vector2(.322, .39), Vector2(.322, .51)], 22, 3)
		"vase":
			k.prism("concrete", _at(Vector3(0, 0, -.3)), [Vector2(-.3, 0), Vector2(-.3, .1), Vector2(-.24, .14), Vector2(-.24, .5), Vector2(-.3, .55), Vector2(-.3, .62), Vector2(.3, .62), Vector2(.3, .55), Vector2(.24, .5), Vector2(.24, .14), Vector2(.3, .1), Vector2(.3, 0), Vector2(-.3, 0)], .6)
			k.lathe("col:#2f6a7a", _at(Vector3(0, .62, 0)), [Vector2(.1, 0), Vector2(.12, .04), Vector2(.23, .24), Vector2(.25, .42), Vector2(.19, .6), Vector2(.09, .72), Vector2(.08, .8), Vector2(.13, .88), Vector2(.1, .87)], 22); k.lathe("col:#e6dfcc", _at(Vector3(0, .62, 0)), [Vector2(.252, .36), Vector2(.256, .4), Vector2(.25, .46)], 22)
		"table":
			k.cbox("wood", _at(Vector3(0, .8, 0)), Vector3(1.7, .07, 1.0), .03)
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: k.pipe("wood", [Vector3(s.x * .74, 0, s.y * .4), Vector3(s.x * .66, .4, s.y * .36), Vector3(s.x * .7, .78, s.y * .38)], .035, 7, .2)
			for i in 3: k.lathe("col:#e6dfcc", _at(Vector3(-.5 + i * .5, .835, .16 * (i - 1))), [Vector2(.04, 0), Vector2(.13, .02), Vector2(.15, .04), Vector2(0, .025)], 16)
			for i in 2: k.lathe("col:#3f7a4a", _at(Vector3(-.2 + i * .5, .835, -.25)), [Vector2(.04, 0), Vector2(.045, .16), Vector2(.018, .22), Vector2(.018, .3), Vector2(0, .3)], 10)
		"case":
			k.cbox("wood", _at(Vector3(0, .4, 0)), Vector3(1.2, .8, .9), .05); k.cbox("glow:#ffe2b0", _at(Vector3(0, .82, 0)), Vector3(1.08, .03, .78), .01)
			for a in 4: var d := .57 if a % 2 else .42; k.panel("glass", _at(Basis(Vector3.UP, a * PI / 2) * Vector3(0, .84, d), a * PI / 2), .84 if a % 2 else 1.14, .74)
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: k.pipe("col:#b8902a", [Vector3(s.x * .58, .82, s.y * .43), Vector3(s.x * .58, 1.6, s.y * .43)], .018, 6)
			k.cbox("col:#b8902a", _at(Vector3(0, 1.6, 0)), Vector3(1.2, .04, .9), .015); k.lathe("col:#4fae7a", _at(Vector3(0, .84, 0)), [Vector2(.16, 0), Vector2(.2, .06), Vector2(.09, .14), Vector2(.16, .3), Vector2(.1, .46), Vector2(0, .52)], 14)
		"glass":
			k.panel("glass", _at(Vector3(0, .1, 0)), 2.2, 2.1); k.panel("glow:#5fd8e8", _at(Vector3(0, 2.2, .02)), 2.2, .03)
			for s: float in [-1.12, 1.12]: k.prism("steel", _at(Vector3(s, 0, -.05)), [Vector2(-.05, 0), Vector2(-.05, 2.28), Vector2(.05, 2.28), Vector2(.05, 0), Vector2(-.05, 0)], .1)
			k.cbox("steel", _at(Vector3(0, .05, 0)), Vector3(2.3, .1, .26), .03); k.cbox("steel", _at(Vector3(0, 2.26, 0)), Vector3(2.3, .07, .1), .02)
		"sign":
			k.cbox("steel", _at(Vector3(0, .95, 0)), Vector3(1.0, 1.4, .12), .04); k.cbox("steel", _at(Vector3(0, .06, 0)), Vector3(.9, .12, .44), .04)
			for f: float in [0.0, PI]: RailKit.poster(k, _at(Basis(Vector3.UP, f) * Vector3(0, .36, .066), f), 2 if f == 0.0 else 5, 1.2)
			k.pipe("glow:#ff4fb0", [Vector3(-.52, .24, 0), Vector3(-.52, 1.68, 0), Vector3(.52, 1.68, 0), Vector3(.52, .24, 0)], .022, 6, .1)
		"statue":
			k.cbox("concrete", _at(Vector3(0, .25, 0)), Vector3(.84, .5, .84), .06)
			k.lathe("concrete", _at(Vector3(0, .5, 0)), [Vector2(.34, 0), Vector2(.36, .1), Vector2(.24, .5), Vector2(.3, .8), Vector2(.32, .95), Vector2(.12, 1.1), Vector2(.1, 1.16), Vector2(.17, 1.3), Vector2(.15, 1.45), Vector2(0, 1.52)], 12)
		"ice": Storms.crystal(k, Vector3.ZERO, 1.7, 5); Storms.crystal(k, Vector3(.18, 0, .16), 1.1, 9)
		"tube":
			k.lathe("col:#5a6874", _at(Vector3.ZERO), [Vector2(.4, 0), Vector2(.4, .2), Vector2(.3, .32)], 18); k.lathe("glass", _at(Vector3.ZERO), [Vector2(.28, .3), Vector2(.28, 1.6)], 18); k.lathe("glow:#7fe8ff", _at(Vector3.ZERO), [Vector2(.2, .32), Vector2(.2, 1.0 + .2), Vector2(0, 1.24)], 16); k.lathe("col:#5a6874", _at(Vector3.ZERO), [Vector2(.3, 1.6), Vector2(.36, 1.64), Vector2(.3, 1.82), Vector2(0, 1.86)], 18)
		"snowman":
			for q: Array in [[0.0, .46], [.62, .33], [1.1, .23]]: k.lathe("snow", _at(Vector3(0, q[0], 0)), [Vector2(q[1] * .6, 0), Vector2(q[1] * .95, q[1] * .5), Vector2(q[1], q[1] * .9), Vector2(q[1] * .8, q[1] * 1.45), Vector2(q[1] * .4, q[1] * 1.8), Vector2(0, q[1] * 1.9)], 16, 1)
			k.lathe("col:#e8622e", Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 1.32, -.2)), [Vector2(.045, 0), Vector2(0, .26)], 8); k.lathe("col:#a8321f", _at(Vector3(0, 1.06, 0)), [Vector2(.2, 0), Vector2(.25, .05), Vector2(.2, .12)], 14)
			for s: float in [-1.0, 1.0]: k.lathe("col:#14161a", Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(s * .08, 1.42, -.19)), [Vector2(.03, 0), Vector2(0, .03)], 6); k.pipe("wood", [Vector3(s * .26, .9, 0), Vector3(s * .55, 1.08, 0), Vector3(s * .68, 1.32, 0)], .022, 5, .08)
		"basket":
			k.prism("wood", _at(Vector3(0, 0, -.32)), [Vector2(-.36, 0), Vector2(-.43, .5), Vector2(-.38, .5), Vector2(-.32, .06), Vector2(.32, .06), Vector2(.38, .5), Vector2(.43, .5), Vector2(.36, 0), Vector2(-.36, 0)], .64)
			for z: float in [-.33, .33]: k.cbox("wood", _at(Vector3(0, .25, z)), Vector3(.8, .48, .04), .015)
			for i in 6: Storms.fish(k, _at(Vector3(-.16 + (i % 3) * .16, .36 + i * .05, -.04 + .08 * (i % 2)), i * 1.1), .55, ["col:#9fb4c4", "col:#c86a4a", "col:#6f8aa0"][i % 3])
