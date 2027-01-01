class_name ForceMode extends Node3D
## Plays a stage: walk, fight, open the next gate, reach the boss, show results.
signal finished(result: Dictionary)
signal quit_stage

var def := {}
var battle: Battle
var world: StageBuilder
var cam: ForceCamera
var hud: Hud
var input := PlayerInput.new()
var player: Fighter
var active := -1                 # running encounter
var wave := 0
var done := {}
var clock := 60.0
var elapsed := 0.0
var frames := 0
var lives := 3
var state := "play"
var bot: Callable                # automatic player used by the tests
var log_lines: Array = []
var taken := {}                  # what hurt the player, for balancing
var _pending := 0
var _end_t := 0.0

func start(stage_id: String, fighter_id: String, touch: TouchPad = null) -> void:
	def = Lib.stages[stage_id]
	world = StageBuilder.new(); add_child(world); world.build(def)
	battle = Battle.new(); add_child(battle); battle.ground = world.ground
	cam = ForceCamera.new(); add_child(cam); cam.battle = battle; battle.cam = cam; cam.guide = world.guide; cam.roof = world.roof; cam.ground = world.ground; cam.inside = world.inside; battle.ground = world.ground; battle.route = world.route; battle.keep = world.hold; battle.broke.connect(_broke)
	player = battle.spawn(fighter_id, Vector3(def.start[0], 0, def.start[1]), 0, deg_to_rad(def.start[2])); battle.player = player
	player.free_move = true; player.easy = Game.settings.easy; player.enter(Fighter.S.STAND)
	cam.snap(player.global_position, deg_to_rad(def.start[2]))
	battle.hit_landed.connect(func(a: Fighter, v: Fighter, i: Dictionary) -> void:
		if v == player: var k: String = ("blocked " if i.blocked else "took ") + a.id + " " + String(i.move.get("name", "")); taken[k] = taken.get(k, 0) + int(i.damage) + int(i.blocked))
	battle.knocked_out.connect(_on_ko); battle.max_attackers = 1 + int(int(Game.settings.difficulty) > 0)
	for i: Dictionary in def.items: add_child(_item(i.item, Vector3(i.at[0], 0, i.at[1])))
	input.battle = battle; input.touch = touch
	if hud: hud.bind(battle); hud.banner("STAGE %d" % def.number + "   " + def.name.to_upper(), def.intro, 3.4)
	Sfx.music("stage")

func _physics_process(dt: float) -> void:
	if battle == null or battle.paused: return
	frames += 1; elapsed += dt
	if bot.is_valid(): bot.call(self)
	else: input.poll(player)
	match state:
		"play": _play(dt)
		"down":
			_end_t += dt
			if _end_t > 2.6: _continue()
		"won":
			_end_t += dt
			if _end_t > 1.4 and player.state in [Fighter.S.STAND, Fighter.S.WALK, Fighter.S.RUN]: player.controllable = false; player.enter(Fighter.S.WIN)
			if _end_t > 4.2: state = "over"; _results()

func _play(dt: float) -> void:
	# pick-ups and crates
	for p: Pickup in get_tree().get_nodes_in_group("pickups"):
		if player.flat(p.global_position - player.global_position).length() < .85 and player.alive(): p.take(player, battle)
	if player.state == Fighter.S.ATTACK and player.frame == int(player.move.startup):
		for c: Node3D in get_tree().get_nodes_in_group("breaks"):
			if c.broken or (c is StageBuilder.Pane and not c.is_open): continue
			for s: float in [.4, 1.0]:
				if not c.broken and c.near(player.global_position + player.fwd() * float(player.move.reach) * s, .3): battle.smash(c, player.fwd())
	if active < 0:
		clock = 60.0; if hud: hud.time_left = -1
		for i in def.encounters.size():
			if done.has(i): continue
			var e: Dictionary = def.encounters[i]
			var v: float = player.global_position.x if e.get("axis", "z") == "x" else player.global_position.z
			if v >= float(e.trigger) and world.room_at(player.global_position).get("id", "") == e.room: _begin(i)
			break
	else:
		if not def.encounters[active].get("boss", false) or true: clock -= dt
		if hud: hud.time_left = clock
		if clock <= 0 and player.alive(): player.hp = 0; player.die(-player.fwd(), false); _ban("TIME UP"); _player_down()
		if player.alive() and _alive() <= int(_wave_next()) and _pending <= 0: _next_wave()
	if not player.alive() and state == "play": _player_down()

func _alive() -> int:
	var n := 0
	for f in battle.fighters: n += int(f.team == 1 and f.alive())
	return n
func _wave_next() -> int: return 1 if wave < def.encounters[active].waves.size() and def.encounters[active].waves[wave - 1].size() > 1 else 0

func _begin(i: int) -> void:
	active = i; wave = 0; var e: Dictionary = def.encounters[i]
	log_lines.append("t=%.0fs encounter %d in %s" % [elapsed, i, e.room])
	# shut the way back during a fight so nobody wanders off
	if e.has("seal") and world.gates.has(e.seal): world.gates[e.seal].close()
	if e.has("train"): world.train_want = float(e.train); battle.message.emit("THE TRAIN IS MOVING", "info")
	if e.get("boss", false):
		clock = 99; if hud: hud.banner("WARNING", Lib.enemies[e.waves[0][0]].name + ", " + def.get("boss_title", "commander of " + def.name), 2.6)
		Sfx.play("boss"); Sfx.music("boss"); var who: String = "boss_" + str(e.waves[0][0]); get_tree().create_timer(1.0).timeout.connect(func() -> void: Sfx.say(who, true))
	else: clock = 60; Sfx.music("combat")
	_next_wave()

func _next_wave() -> void:
	var e: Dictionary = def.encounters[active]
	if wave >= e.waves.size():
		if _alive() == 0: _cleared()
		return
	var ids: Array = e.waves[wave]; wave += 1
	if wave > 1: battle.message.emit("REINFORCEMENTS", "info"); clock = minf(99, clock + 10)
	for k in ids.size(): _spawn(ids[k], k, ids.size(), e)

func _spawn(id: String, k: int, n: int, e: Dictionary) -> void:
	var r: Array = world.rooms[e.room].rect; var g := world.guide(player.global_position)
	var f := Vector3(sin(g), 0, cos(g)); var s := Vector3(cos(g), 0, -sin(g))
	var d := 6.5 if not e.get("boss", false) else 7.5
	var p := player.global_position + f * (d + (k % 2) * 1.0) + s * ((k - (n - 1) / 2.0) * 1.7)
	if wave > 1: p = player.global_position + f * 5.5 * (1 if k % 3 != 2 else -1) + s * ((k - (n - 1) / 2.0) * 3.0)
	p.x = clampf(p.x, r[0] + 1.6, r[0] + r[2] - 1.6); p.z = clampf(p.z, r[1] + 1.6, r[1] + r[3] - 1.6); p.y = 0
	if p.distance_to(player.global_position) < 2.5: p = player.global_position - f * 3.5; p.x = clampf(p.x, r[0] + 1.6, r[0] + r[2] - 1.6); p.z = clampf(p.z, r[1] + 1.6, r[1] + r[3] - 1.6)
	p = _open_spot(p)
	var o := battle.spawn(id, p, 1); o.free_move = false; o.face(player.global_position); o.brain = Brain.new(o, battle); o.target = player
	o.max_hp *= [.8, 1.0, 1.2][int(Game.settings.difficulty)]; o.hp = o.max_hp
	if wave > 1 and not e.get("boss", false) and world.rooms[e.room].get("h", 5.0) > 3.4:       # reinforcements drop in from above
		o.air_y = 3.6; o.state = Fighter.S.JUMP; o.frame = 20; o.rig.pose(o.an("jump"), .5); o.invuln = 20
		o.state = Fighter.S.INTRO; o.rig.pose("jump_land", 0.0); var tw := create_tween(); tw.tween_property(o, "air_y", 0.0, .38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(func() -> void: if is_instance_valid(o): battle.dust(o.global_position); Sfx.play("fall", o.global_position))
		tw.tween_interval(.35); tw.tween_callback(func() -> void: if is_instance_valid(o) and o.state == Fighter.S.INTRO: o.enter(Fighter.S.STAND))
	elif e.get("boss", false):
		o.enter(Fighter.S.INTRO); o.once("insult", .2); get_tree().create_timer(2.0).timeout.connect(func() -> void: if is_instance_valid(o) and o.state == Fighter.S.INTRO: o.enter(Fighter.S.STAND))

func _open_spot(p: Vector3) -> Vector3:
	var sp := get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var c := SphereShape3D.new(); c.radius = .5; q.shape = c; q.collision_mask = 1 | Breakable.LAYER
	for i in 17:
		var o := p if i == 0 else p + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (.5 + i * .16)
		q.transform = Transform3D(Basis(), o + Vector3(0, .9, 0))
		if sp.intersect_shape(q, 1).is_empty(): return o
	return p

func _on_ko(f: Fighter, _by: Fighter) -> void:
	if f.team != 1: return
	clock = minf(99, clock + float(f.data.get("time", 2)))
	if randf() < float(f.data.get("drop", .1)) + (.12 if player.hp < player.max_hp * .35 else 0.0):
		add_child(_item(["rice", "rice", "noodles", "medal", "drink"].pick_random() if not f.data.get("heavy", false) else "noodles", Vector3(f.global_position.x, 0, f.global_position.z), 12.0))
	if f.data.get("boss", false): battle.time_scale_frames = 70; Sfx.play("bossdown"); return
	var t := get_tree().create_timer(2.6); t.timeout.connect(func() -> void: if is_instance_valid(f) and is_instance_valid(battle): battle.fx.dust(f.global_position); battle.remove(f))

func _quote() -> void: get_tree().create_timer(1.4).timeout.connect(func() -> void: Sfx.say(str(player.data.get("id", "")) + ["_win", "_win2"].pick_random(), true))
func _cleared() -> void:
	var e: Dictionary = def.encounters[active]; done[active] = true; var i := active; active = -1
	log_lines.append("t=%.0fs cleared %d hp %d" % [elapsed, i, player.hp])
	if e.has("train_stop"): world.train_want = 0.0
	if e.get("boss", false): state = "won"; _end_t = 0; Sfx.music("victory"); _ban("STAGE CLEAR", "", 3.0); _quote(); return
	var left := false
	for j in range(i + 1, def.encounters.size()): left = left or def.encounters[j].room == e.room
	if not left and world.gates.has(e.room): world.gates[e.room].open(); battle.message.emit("BREAK THE WINDOW" if world.gates[e.room] is StageBuilder.Pane and not world.gates[e.room].broken else "GATE OPEN", "info")
	else: battle.message.emit("MOVE ON", "info")
	Sfx.music("stage")

func _broke(c: Node3D, by_body: bool) -> void:
	if c is StageBuilder.Pane: return
	if c.kind == "crate" or randf() < .3: add_child(_item(["rice", "noodles", "medal", "rice"].pick_random(), c.global_position, 14.0))
	if not by_body: battle.score += 100
func _item(k: String, p: Vector3, t := -1.0) -> Pickup: p.y = world.ground(p); return Pickup.make(k, p, t)

func _player_down() -> void: log_lines.append("t=%.0fs DOWN clock %.0f" % [elapsed, clock]); state = "down"; _end_t = 0; lives -= 1; _ban("DOWN", "%d continue%s left" % [maxi(lives, 0), "" if lives == 1 else "s"], 2.4)
func _continue() -> void:
	if lives <= 0: state = "over"; finished.emit({"cleared": false, "score": battle.score, "time": elapsed, "stats": battle.stats}); return
	state = "play"; player.hp = player.max_hp; clock = maxf(clock, 45); player.invuln = 90; player.rig.pose("laytoidle", 0, .1); player.state = Fighter.S.GETUP; player.anim_t = 0; player.frame = 0; player.air_y = 0
	battle.score = int(battle.score * .8)

func _results() -> void:
	var hb := int(player.hp / player.max_hp * 130) * 100; var clear: int = 5000 * int(def.number)
	var total := battle.score + hb + clear
	var rank := "D"
	for r: Array in [[20000, "C"], [34000, "B"], [50000, "A"], [70000, "S"]]:
		if total >= r[0]: rank = r[1]
	finished.emit({"cleared": true, "score": total, "base": battle.score, "clear": clear, "health": hb, "time": elapsed, "stats": battle.stats, "rank": rank, "lives": lives})
func _ban(a: String, b := "", l := 2.2) -> void:
	if hud: hud.banner(a, b, l)
