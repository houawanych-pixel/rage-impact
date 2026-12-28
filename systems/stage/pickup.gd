class_name Pickup extends Node3D
## Recovery and bonus items. Values follow the reference: small, medium and large meals, a charge drink, a score medal.
const KINDS := {"rice": {"heal": 15, "score": 10, "name": "Rice ball"}, "noodles": {"heal": 30, "score": 30, "name": "Noodles"}, "feast": {"heal": 55, "score": 50, "name": "Full meal"}, "drink": {"charge": true, "score": 100, "name": "Charge drink"}, "medal": {"score": 1000, "name": "Medal"}}
var kind := "rice"; var life := -1.0; var _t := 0.0; var _m: Node3D
static func make(k: String, p: Vector3, t := -1.0) -> Pickup:
	var n := Pickup.new(); n.kind = k; n.position = p; n.life = t; return n
func _ready() -> void:
	add_to_group("pickups"); var k := MeshKit.new(); var I := Transform3D.IDENTITY
	match kind:
		"rice":
			var o: Array = []
			for i in 25: var a := TAU * i / 24.0 + PI / 2; var r := .19 + .035 * cos(3 * (a - PI / 2)); o.append(Vector2(cos(a), sin(a)) * r)
			k.prism("col:#f6f3ea", _x(Vector3(0, .2, -.07)), o, .14); k.cbox("col:#1f2b22", _x(Vector3(0, .07, 0)), Vector3(.15, .15, .165), .02)
		"noodles", "feast":
			var c := "col:#c7352b" if kind == "noodles" else "col:#2f4f8f"
			k.lathe(c, I, [Vector2(.1, 0), Vector2(.12, .04), Vector2(.22, .12), Vector2(.27, .24), Vector2(.255, .24), Vector2(.24, .2)], 24); k.lathe("col:#e9c27a", I, [Vector2(.245, .2), Vector2(.15, .23), Vector2(.0, .235)], 24)
			k.cbox("col:#f4ece0", _x(Vector3(.06, .25, .05)), Vector3(.1, .03, .08), .012); k.cbox("col:#5a8f3c", _x(Vector3(-.08, .25, -.04)), Vector3(.1, .03, .05), .012)
			for s: float in [0.0, .05]: k.pipe("col:#8a5a35", [Vector3(-.25 + s, .27, .2), Vector3(.28 + s, .31, -.12)], .009, 6)
			if kind == "feast": k.lathe("col:#d9772f", _x(Vector3(.0, .25, .0)), [Vector2(.12, 0), Vector2(.13, .06), Vector2(.08, .13), Vector2(0, .15)], 16)
		"drink": k.lathe("steel", I, [Vector2(.0, 0), Vector2(.075, .01), Vector2(.085, .04), Vector2(.085, .28), Vector2(.065, .32), Vector2(.0, .325)], 18); k.lathe("glow:#ff7a2b", I, [Vector2(.087, .09), Vector2(.087, .23)], 18)
		"medal": k.lathe("glow:#ffd24a", _x(Vector3(0, .2, 0)) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), [Vector2(0, -.02), Vector2(.15, -.02), Vector2(.17, 0), Vector2(.15, .02), Vector2(0, .02)], 24)
	_m = Node3D.new(); add_child(_m); _m.add_child(k.build(true)); _m.scale = Vector3.ONE * 1.35
	var l := OmniLight3D.new(); l.light_color = Color("#ffd08a"); l.light_energy = .7; l.omni_range = 1.6; l.position.y = .5; add_child(l)
func _x(p: Vector3) -> Transform3D: return Transform3D(Basis(), p)
func _process(dt: float) -> void:
	_t += dt; _m.rotation.y += dt * 1.6; _m.position.y = .22 + sin(_t * 2.4) * .06
	if life > 0:
		life -= dt; visible = life > 3.0 or fmod(life, .3) > .12
		if life <= 0: queue_free()
func take(f: Fighter, b: Battle) -> void:
	var k: Dictionary = KINDS[kind]; f.hp = minf(f.max_hp, f.hp + float(k.get("heal", 0))); b.score += int(k.score)
	if k.get("charge", false): f.charge = true
	b.message.emit(k.name + ("  +%d" % k.heal if k.has("heal") else ""), "info"); Sfx.play("pickup"); queue_free()
