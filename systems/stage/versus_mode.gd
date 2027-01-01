class_name VersusMode extends Node3D
## One on one: best of three rounds against a computer fighter, seen from the side, in a full 3D arena.
signal finished(result: Dictionary)

const ROUNDS := 2                # rounds needed to win
var def := {}; var battle: Battle; var world: StageBuilder; var cam: ForceCamera; var hud: Hud; var input := PlayerInput.new()
var player: Fighter; var foe: Fighter
var wins := [0, 0]; var round_n := 0; var clock := 60.0; var state := "intro"; var _t := 0.0; var elapsed := 0.0; var winner := -1
var bot: Callable; var _ids := ["", ""]; var perfect := false

func start(arena: String, me: String, other: String, touch: TouchPad = null) -> void:
	def = Lib.stages[arena]; _ids = [me, other]
	world = StageBuilder.new(); add_child(world); world.build(def)
	battle = Battle.new(); add_child(battle); battle.versus = true; battle.max_attackers = 2
	cam = ForceCamera.new(); add_child(cam); cam.battle = battle; battle.cam = cam; cam.versus = true; cam.roof = world.roof
	battle.knocked_out.connect(func(f: Fighter, _b: Fighter) -> void: _round_over(1 if f == player else 0, "K.O."))
	input.battle = battle; input.touch = touch
	if hud: hud.bind(battle); hud.mode = "versus"; hud.versus = self
	Sfx.music("versus"); _round()

static func skill(id: String, level: int) -> Dictionary:
	# the computer uses the whole move list, and thinks better on higher difficulty
	var op: Array = []
	for m: Dictionary in Lib.move_list(id):
		if not m.has("from") and not m.has("parry") and not m.has("grapple") and m.cmd_dir in ["n", "f", "b", "d", "df", "ff", "ss", "ws"] and m.height != "throw": op.append(m.input); if m.cmd_dir in ["n", "d"]: op.append(m.input)
	var L: Array = [[.12, .04, .02, .12, 1, .05, .35, .15, .45], [.42, .12, .1, .5, 2, .09, .85, .35, .72], [.66, .16, .2, .85, 3, .13, 1.15, .7, .93]][level]
	var grappler: float = 1.7 if Lib.fighter(id).get("style", "").to_lower().contains("grappl") or Lib.fighter(id).get("style", "").contains("Lucha") or id == "brick" else 1.0
	return {"block": L[0], "sidestep": L[1], "interrupt": L[2], "punish": L[3], "string": L[4], "throw": L[5] * grappler, "aggression": L[6], "chain": L[7], "combo": L[8], "range": 1.5, "openers": op}

func _round() -> void:
	round_n += 1; battle.clear(); battle.grapples.clear()
	var c := Vector3(def.start[0], 0, def.start[1])
	player = battle.spawn(_ids[0], c + Vector3(1.5, 0, 0), 0, -PI / 2); battle.player = player
	foe = battle.spawn(_ids[1], c + Vector3(-1.5, 0, 0), 1, PI / 2, Color(.62, .72, 1.25) if _ids[0] == _ids[1] else Color.WHITE)
	foe.data = foe.data.duplicate(); foe.data.ai = skill(_ids[1], int(Game.settings.difficulty)); foe.data["break"] = [.05, .2, .4][int(Game.settings.difficulty)]; foe.brain = Brain.new(foe, battle); foe.brain.awake = false
	for f: Fighter in [player, foe]: f.free_move = false; f.data = f.data.duplicate(); f.data.down_time = 34; f.max_hp = float(f.data.hp) * 1.25; f.hp = f.max_hp; f.controllable = false
	player.easy = Game.settings.easy; foe.easy = true; player.target = foe; foe.target = player
	cam.snap((player.global_position + foe.global_position) / 2, deg_to_rad(float(def.start[2]))); clock = 60.0; state = "intro"; _t = 0.0
	if hud: hud.banner("FINAL ROUND" if wins[0] + wins[1] == 2 else "ROUND %d" % round_n, "" if round_n > 1 else player.data.name + "  against  " + foe.data.name, 1.5)

func _physics_process(dt: float) -> void:
	if battle == null or battle.paused: return
	elapsed += dt; _t += dt
	if bot.is_valid(): bot.call(self)
	else: input.poll(player)
	if hud: hud.time_left = clock
	match state:
		"intro":
			if _t > 1.7: state = "fight"; _t = 0; player.controllable = true; foe.controllable = true; foe.brain.awake = true; if hud: hud.banner("FIGHT", "", .7); Sfx.play("bell")
		"fight":
			player.free_move = false; clock -= dt
			if clock <= 0.0:
				var a := player.hp / player.max_hp; var b := foe.hp / foe.max_hp; clock = 0.0
				_round_over(0 if a >= b else 1, "TIME UP")
		"end":
			if _t > 1.5 and winner >= 0:
				var w: Fighter = [player, foe][winner]
				if w.alive() and w.state in [Fighter.S.STAND, Fighter.S.WALK, Fighter.S.RUN, Fighter.S.CROUCH, Fighter.S.GUARD]: w.enter(Fighter.S.WIN)
			if _t > 3.6:
				if wins.max() >= ROUNDS: state = "over"; finished.emit({"won": wins[0] >= ROUNDS, "wins": wins.duplicate(), "time": elapsed, "stats": battle.stats})
				else: _round()

func _round_over(w: int, text: String) -> void:
	if state != "fight": return
	state = "end"; _t = 0.0; winner = w; wins[w] += 1; battle.time_scale_frames = 60
	var f: Fighter = [player, foe][w]; perfect = f.hp >= f.max_hp
	player.controllable = false; foe.controllable = false; foe.brain.awake = false; Sfx.play("bossdown"); get_tree().create_timer(1.6).timeout.connect(func() -> void: Sfx.say(str(f.data.get("id", "")) + ["_win", "_win2"].pick_random(), true))
	if hud: hud.banner(text, "PERFECT" if perfect else f.data.name + " takes the round", 2.6)
