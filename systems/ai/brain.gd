class_name Brain extends RefCounted
## Enemy thinking. It only presses the same controls a player has, so enemies obey every combat rule.

var f: Fighter
var b: Battle
var skill := {}
var plan := "approach"
var timer := 0
var cool := 30
var ring := 2.6
var circle := 1
var string_left := 0
var awake := true
var phase := 0
var rng := RandomNumberGenerator.new()
var mode := ""                 # training opponent behaviour; "" = real enemy
var _btn_next := 0
var _wait_block := 0

func _init(fighter: Fighter, battle: Battle) -> void:
	f = fighter; b = battle; skill = f.data.get("ai", {}); rng.seed = hash(f.get_instance_id())
	f.pad.strict = true; circle = 1 if rng.randf() < .5 else -1; ring = rng.randf_range(2.3, 3.2); cool = rng.randi_range(20, 60)

func s(k: String, d: float) -> float:
	var v: float = skill.get(k, d)
	if phase > 0 and skill.has("phase"): v = skill.phase.get(k, v)
	return v

func press(btn: int) -> void: _btn_next = btn

func think() -> void:
	var p := f.pad
	p.rel = "n"; p.crouch = false; p.guard = false; p.run = false; p.jump = false
	var btn := _btn_next; _btn_next = 0
	if mode != "": _dummy(p); p.step(btn); return
	var t := f.target
	if t == null or not awake or not t.alive() : p.step(0); return
	if f.hp < f.max_hp * .5 and phase == 0 and skill.has("phase"):
		phase = 1; b.message.emit(f.data.name + " gets serious", "boss"); cool = 10
	timer += 1; cool -= 1
	var d := f.dist(t)
	if f.state == Fighter.S.ATTACK: _continue_string(p, t); p.step(_btn_next); _btn_next = 0; return
	if f.busy(): p.step(0); return
	# react to an attack that is coming
	if t.state == Fighter.S.ATTACK and t.target == f and d < 2.6 and t.frame == 4:
		var r := rng.randf()
		if r < s("sidestep", .1): p.rel = "l" if rng.randf() < .5 else "r"; p.step(0); return
		elif r < s("sidestep", .1) + s("block", .3): _wait_block = int(t.move.startup) + int(t.move.active) + 4; f.guard_low = t.move.height == "low"
		elif r < s("sidestep", .1) + s("block", .3) + s("interrupt", .05): press(Pad.B1)
	if _wait_block > 0:
		_wait_block -= 1; p.guard = true; p.crouch = f.guard_low
		if _wait_block == 0 and rng.randf() < s("punish", .3) and b.ask_token(f): cool = 0; plan = "attack"
		p.step(0); return
	# only a few may press the attack
	if cool <= 0 and plan != "attack" and d < 7.0 and t.state != Fighter.S.DOWN and t.invuln <= 0 and b.ask_token(f): plan = "attack"; timer = 0
	if plan == "attack":
		if t.state in [Fighter.S.DOWN, Fighter.S.HELD, Fighter.S.GRAPPLE] or timer > 200: _back_off(); p.step(0); return
		if d > 3.8: p.rel = "f"; p.run = true
		elif d > s("range", 1.55): p.rel = "f"
		else:
			if rng.randf() < .35 and timer < 12: p.step(0); return
			btn = _attack(p, t)
	else: _circle(p, t, d)
	p.step(btn)

func _attack(p: Pad, t: Fighter) -> int:
	string_left = rng.randi_range(0, int(s("string", 1)))
	if rng.randf() < s("throw", .05) and not t.crouching(): plan = "wait"; _back_off(); return Pad.B1 | Pad.B3
	var list: Array = skill.get("openers", ["1", "2", "f+3", "d+3"])
	if phase > 0 and skill.has("phase"): list = skill.phase.get("openers", list)
	var c: Dictionary = MoveDef.parse(list[rng.randi() % list.size()])
	var dir: String = c.dir
	if dir.begins_with("d"): p.crouch = true; f.enter(Fighter.S.CROUCH, .05); dir = dir.substr(1)
	if dir in ["f", "b"]: p.rel = dir
	elif dir == "ff": f.enter(Fighter.S.DASH)
	elif dir == "ss": f.step_dir = circle; f.enter(Fighter.S.STEP); f.frame = 7
	elif dir == "ws": f.rising = 10
	return c.btn

func _continue_string(_p: Pad, _t: Fighter) -> void:
	if f.frame != int(f.move.startup) + 1: return
	if not f._ez.is_empty():      # one on one: the computer uses the whole strings as well
		if not f.hit_ids.is_empty() and rng.randf() < s("combo", .0): press(f._ez[1])
		else: _back_off()
		return
	if string_left > 0:
		for n: Dictionary in f.moves():
			if n.get("from", "") == f.move.id and (not f.hit_ids.is_empty() or rng.randf() < .55):
				string_left -= 1; press(n.cmd_btn); return
	_back_off()

func _back_off() -> void:
	plan = "circle"; timer = 0; b.give_token(f)
	var a := s("aggression", .5)
	cool = int(rng.randf_range(85, 165) * (1.3 - a))
	ring = rng.randf_range(1.9, 3.0)

func _circle(p: Pad, t: Fighter, d: float) -> void:
	if d > ring + 3.0: p.rel = "f"; p.run = true; return
	if d > ring + .5: p.rel = "f"; return
	if d < ring - .6 and timer % 3 != 0: p.rel = "b"; return
	# spread out around the player, but stay where the camera can see
	if timer % 40 == 0: circle = 1 if rng.randf() < .5 else -1
	var push := 0.0
	for o in b.fighters:
		if o != f and o.team == f.team and o.alive():
			var a := angle_difference(_ang(t, o), _ang(t, f))
			if absf(a) < .7: push += signf(a)
	if b.cam and t == b.player:
		var back := angle_difference(_ang(t, f), b.cam.yaw)
		if absf(back) > 1.9: push -= signf(back) * 3.0
	if push != 0.0: circle = 1 if push < 0.0 else -1
	if push != 0.0 or timer % 90 < 38: f.step_repeat = 1; p.rel = "l" if circle > 0 else "r"
	if p.rel in ["l", "r"] and f.state == Fighter.S.STAND: f.state = Fighter.S.WALK

func _ang(from: Fighter, to: Fighter) -> float:
	var d := to.global_position - from.global_position; return atan2(d.x, d.z)

func wants_block(_a: Fighter, m: Dictionary) -> bool:
	match mode:
		"block": f.guard_low = m.height == "low"; return true
		"random_block": f.guard_low = m.height == "low"; return rng.randf() < .5
		"": return awake and rng.randf() < s("block", .3) * .4
	return false

## Training opponent
func _dummy(p: Pad) -> void:
	timer += 1
	var t := f.target
	if t == null: return
	match mode:
		"attack":
			if timer % 75 == 0 and f.dist(t) < 2.2: _btn_next = [1, 2, 4, 8][rng.randi() % 4]
			elif f.dist(t) > 1.5: p.rel = "f"
		"counter":
			if t.state == Fighter.S.ATTACK and t.frame == 3: _btn_next = Pad.B1
		"step":
			if timer % 60 == 0: p.rel = "l" if rng.randf() < .5 else "r"
		"move":
			var k := timer / 60 % 4; p.rel = ["f", "l", "b", "r"][k]; f.step_repeat = 1
			if p.rel == "f" and f.dist(t) < 1.4: p.rel = "n"
		"crouch": p.crouch = true
		"fight": mode = ""
