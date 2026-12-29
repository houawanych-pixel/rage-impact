class_name Training extends Node3D
## Practice mode. Every list, lesson and demonstration is generated from the move data,
## so a move saved in the Move Editor appears here by itself.
signal leave
signal edit(char_id: String)

var battle: Battle; var cam: ForceCamera; var hud: Hud; var input := PlayerInput.new()
var ui: Control; var panel: PanelContainer; var list: VBoxContainer; var info: Label
var char_id := ""; var dummy_id := "trooper"
var player: Fighter; var dummy: Fighter
var mode := "free"             # free, move, combo, demo
var lesson := {}; var combo := {}; var step_i := 0; var note := ""; var note_c := UI.PAPER; var note_t := 0.0
var demo := {}; var demo_t := 0; var demo_speed := 1.0; var _acc := 0.0; var step_once := false; var demo_stop := false
var opt := {"dummy": "", "boxes": false, "frames": true, "inputs": true, "states": false, "slow": 1.0}
var tab := "Moves"
var last := {}
var _reset_t := 0; var _tabs: HBoxContainer; var _stage: StageBuilder

func start(cid: String, touch: TouchPad = null) -> void:
	char_id = cid
	_stage = StageBuilder.new(); add_child(_stage); _stage.build(Lib.stages.training)
	battle = Battle.new(); add_child(battle); cam = ForceCamera.new(); add_child(cam); cam.battle = battle; battle.cam = cam; cam.guide = _stage.guide; cam.roof = _stage.roof
	input.battle = battle; input.touch = touch; hud.bind(battle); hud.mode = "training"; hud.training = _draw_overlay
	battle.hit_landed.connect(_on_hit); Lib.changed.connect(_refresh)
	_spawn(); _build_ui(); Sfx.music("training")

func _spawn() -> void:
	battle.clear()
	player = battle.spawn(char_id, Vector3(0, 0, 6.2), 0, 0); battle.player = player
	dummy = battle.spawn(dummy_id, Vector3(0, 0, 8.2), 1, PI); dummy.brain = Brain.new(dummy, battle); dummy.brain.mode = opt.dummy if opt.dummy != "" else "idle"
	dummy.immortal = true; player.immortal = true; dummy.data = dummy.data.duplicate(); dummy.data.down_time = 40; dummy.max_hp = 200; dummy.hp = 200
	player.free_move = false; player.target = dummy; dummy.target = player; cam.snap(player.global_position, deg_to_rad(30))

func reset_positions() -> void:
	battle.grapples.clear()
	for p: Array in [[player, Vector3(0, 0, 6.2), 0.0], [dummy, Vector3(0, 0, 8.0), PI]]:
		var f: Fighter = p[0]; f.global_position = p[1]; f.heading = p[2]; f.vel = Vector3.ZERO; f.air_y = 0; f.hp = f.max_hp; f.invuln = 0; f.hitstop = 0; f.juggle = 0; f.combo = 0; f.enter(Fighter.S.STAND, .05); f.pad.clear()

func _physics_process(dt: float) -> void:
	if battle == null: return
	note_t = maxf(0, note_t - dt)
	var run := true
	if mode == "demo":
		if demo_stop: run = step_once; step_once = false
		else: _acc += demo_speed; run = _acc >= 1.0; if run: _acc -= 1.0
		battle.paused = true
		if run: _demo_tick()
	else:
		battle.paused = panel.visible and mode != "demo"
		if opt.slow < 1.0:
			_acc += opt.slow; battle.paused = battle.paused or _acc < 1.0; if _acc >= 1.0: _acc -= 1.0
		if not battle.paused: input.poll(player)
	if run and mode == "demo": battle.step(1.0 / 60.0)
	if battle.paused: cam.step(dt)
	battle.show_boxes = opt.boxes
	if not opt.boxes: battle.fx.hide_boxes()
	for f: Fighter in [player, dummy]:
		if f.hp < f.max_hp and not f.busy() and f.frame > 40: f.hp = f.max_hp
	if mode == "move": _watch_move()
	elif mode == "combo": _watch_combo()

# ------------------------------------------------------------------ demonstrations
func play_demo(steps: Array) -> void:
	mode = "demo"; demo = {"steps": steps, "i": -1}; demo_t = -24; demo_stop = false; reset_positions()
	var first: Dictionary = Lib.find_move(char_id, steps[0])
	if first.cmd_dir == "ground": dummy.fall("death_d", 1.9)
	if first.has("parry"): demo.parry = true
	dummy.global_position.z = 6.2 + (1.45 if not first.cmd_dir in ["ff", "run", "u"] else 2.6)
	say("Watch: " + first.name, UI.COOL, 2.0)

func _demo_tick() -> void:
	demo_t += 1; player.pad.rel = "n"; player.pad.crouch = false; player.pad.guard = false; player.pad.step(0)
	if demo.get("parry", false) and demo_t == 6: dummy.start(Lib.find_move("trainee", "p2"))
	if demo_t == (10 if demo.get("parry", false) else 0): demo.i = 0; _demo_start(Lib.find_move(char_id, demo.steps[0]))
	elif demo_t > 0 and demo.i >= 0 and demo.i + 1 < demo.steps.size():
		var n: Dictionary = Lib.find_move(char_id, demo.steps[demo.i + 1])
		if n.has("from") and player.state == Fighter.S.ATTACK and player.move.get("id", "") == n.from:
			if player.next_move.is_empty(): player.next_move = n
		elif player.state == Fighter.S.ATTACK and player.move.get("id", "") == n.id: demo.i += 1
		elif not n.has("from") and not player.busy():
			if player.dist(dummy) > 1.35 and dummy.airborne(): player.global_position += player.fwd() * .09
			player.start(n); demo.i += 1
	if demo_t > 60 and not player.busy() and player.frame > 45 and not dummy.airborne() and dummy.state != Fighter.S.HELD: play_demo(demo.steps)

func _demo_start(m: Dictionary) -> void:
	match m.cmd_dir:
		"ws": player.rising = 10
		"d", "df", "db": player.enter(Fighter.S.CROUCH, .05)
	player.target = dummy; player.start(m)

# ------------------------------------------------------------------ lessons
func teach(m: Dictionary) -> void:
	var chain := chain_of(m)
	if chain.size() > 1: start_combo({"name": m.name, "steps": chain, "tip": "", "single": m.id}); return
	mode = "move"; lesson = m; step_i = 0; reset_positions(); last = {}
	if m.cmd_dir == "ground": dummy.fall("death_d", 1.9); dummy.data.down_time = 400
	else: dummy.data.down_time = 40
	if m.has("parry"): dummy.brain.mode = "attack"
	say("Try it: " + m.name, UI.PAPER, 2.5)

func chain_of(m: Dictionary) -> Array:
	var c: Array = []; var x := m; var g := 0
	while not x.is_empty() and g < 12: g += 1; c.push_front(x.id); x = Lib.find_move(char_id, x.from) if x.has("from") else {}
	return c

var _seen_press := 0
func _watch_move() -> void:
	var p := player.pad
	var now := player.move if player.state in [Fighter.S.ATTACK, Fighter.S.GRAB] else {}
	if not now.is_empty() and player.frame == 1 and now.get("id", "") != last.get("id", ""):
		last = now
		if now.id == lesson.id: _passed(lesson)
		else: say(_why(now), Color("#ff8a5a"), 2.4)
	elif now.is_empty() and player.frame > 6: last = {}
	if lesson.cmd_dir == "ground" and dummy.state != Fighter.S.DOWN and not dummy.busy(): dummy.fall("death_d", 1.9)
	_seen_press = p._press_t

## Explains what was different about the input.
func _why(got: Dictionary) -> String:
	var need := Pad.popc(lesson.cmd_btn); var have := Pad.popc(got.cmd_btn)
	if got.cmd_btn != lesson.cmd_btn:
		if need > 1 and have == 1: return "Press both buttons at the same moment"
		return "That was " + got.name + ". Check the button"
	match lesson.cmd_dir:
		"f": return "Hold towards the opponent as you press"
		"b": return "Hold away as you press"
		"d": return "Hold DUCK as you press"
		"df": return "Hold DUCK and towards together"
		"ws": return "Duck, let go, then press while standing up"
		"cd": return "Tap towards, then DUCK, then press quickly"
		"ff": return "Tap towards twice, then press"
		"ss": return "Step sideways first, then press"
		"u": return "Press JUMP, then the button"
		"n": return "Leave the stick alone when you press"
	return "Not quite"

func _passed(m: Dictionary) -> void:
	say("Good!  " + m.name, Color("#5fe08a"), 1.8); Sfx.play("pickup"); Game.trained(char_id, m.id); _mark()

func start_combo(c: Dictionary) -> void:
	mode = "combo"; combo = c; step_i = 0; reset_positions(); last = {}; dummy.data.down_time = 40; say(c.get("tip", "") if c.get("tip", "") != "" else "Follow the buttons", UI.PAPER, 3.5)

func _watch_combo() -> void:
	var st: Array = combo.steps; var now := player.move if player.state == Fighter.S.ATTACK else {}
	if not now.is_empty() and player.frame == 1 and now.id != last.get("id", ""):
		last = now
		if step_i < st.size() and now.id == st[step_i]: step_i += 1
		else:
			if step_i > 0: say("Dropped at step %d. Again!" % (step_i + 1), Color("#ff8a5a"), 1.6)
			step_i = 1 if now.id == st[0] else 0
	if step_i > 0 and step_i < st.size() and not player.busy() and player.frame > 26: say("Too late for step %d. Press earlier" % (step_i + 1), Color("#ff8a5a"), 1.8); step_i = 0; last = {}
	if step_i >= st.size() and not player.busy():
		step_i = 0; last = {}; say("Combo complete!", Color("#5fe08a"), 2.0); Sfx.play("super")
		Game.trained(char_id, combo.get("single", "combo:" + combo.name)); _mark()

func say(t: String, c := UI.PAPER, l := 2.0) -> void: note = t; note_c = c; note_t = l

func _on_hit(a: Fighter, v: Fighter, i: Dictionary) -> void:
	if a == player: last_info = i
var last_info := {}

# ------------------------------------------------------------------ screen
func _draw_overlay(h: Hud) -> void:
	var W := h.size.x; var H := h.size.y; var x0 := 24.0 + (panel.size.x if panel and panel.visible else 84.0)
	if note_t > 0: h._txt(Vector2((W + x0) / 2, 92), note, 32, Color(note_c, clampf(note_t * 2, 0, 1)), 800, 1, 7)
	if mode == "move" or (mode == "demo" and demo.steps.size() == 1):
		var m := lesson if mode == "move" else Lib.find_move(char_id, demo.steps[0])
		h._txt(Vector2(x0 + 14, 40), m.name, 26); UI.command(h, Vector2(x0 + 14, 70), m.input, 34)
	elif mode in ["combo", "demo"]:
		var st: Array = combo.steps if mode == "combo" else demo.steps; var x := x0 + 14
		h._txt(Vector2(x, 40), combo.get("name", "") if mode == "combo" else "Demonstration", 26)
		for i in st.size():
			var m := Lib.find_move(char_id, st[i]); var s: String = m.input.get_slice(",", m.input.get_slice_count(",") - 1) if m.has("from") else m.input
			var on := i < (step_i if mode == "combo" else int(demo.i) + 1)
			if i > 0 and not m.has("from"): h._txt(Vector2(x, 76), "+", 22, UI.DIM); x += 20
			x += UI.command(h, Vector2(x, 70), s, 30, 1 if on else -1) + 8
	if opt.frames and not last_info.is_empty():
		var m: Dictionary = last_info.move; var y := 128.0; var R := W - 24
		var adv: int = last_info.get("adv", 0)
		for l: Array in [[m.get("name", ""), UI.PAPER], ["Start-up %d   Active %d   Recovery %d" % [m.startup, m.active, m.recovery] if m.has("startup") else "Throw", UI.DIM], [("Blocked  %+d" % adv) if last_info.blocked else ("Damage %d   %s   %s" % [last_info.damage, m.get("height", ""), ("%+d on hit" % adv) if last_info.get("result", "") == "stun" else last_info.get("result", "")]), UI.ACC], ["Combo %d   Total %d" % [last_info.get("combo", 0), last_info.get("total", 0)], UI.COOL]]:
			h._txt(Vector2(R, y), l[0], 18, l[1], 600, 2, 4); y += 24
	if opt.states:
		h._txt(Vector2(W - 24, 250), "%s  f%d   |   %s  f%d" % [Fighter.S.keys()[player.state], player.frame, Fighter.S.keys()[dummy.state], dummy.frame], 16, UI.DIM, 600, 2, 4); h._txt(Vector2(W - 24, 272), "clip %s  %.2fs   distance %.2f m" % [player.rig.clip_id, player.rig.clip_time, player.dist(dummy)], 16, UI.DIM, 600, 2, 4)
	if opt.inputs:
		var y := H - 120.0
		for i in range(player.pad.history.size() - 1, maxi(-1, player.pad.history.size() - 9), -1):
			var e: Dictionary = player.pad.history[i]; var s := ""
			var dn: String = {"f": "\u2191", "b": "\u2193", "l": "\u2190", "r": "\u2192", "n": "\u00b7", "d": "DUCK", "df": "DUCK\u2191", "db": "DUCK\u2193"}.get(e.dir, "")
			for b in 4: if e.btn & (1 << b): s += UI.BTN_TXT[b] + " "
			h._txt(Vector2(x0 + 14, y), dn, 16, Color(UI.PAPER, .8), 600, 0, 4); h._txt(Vector2(x0 + 74, y), s, 16, UI.ACC, 800, 0, 4); y -= 21
	if mode == "demo": h._txt(Vector2((W + x0) / 2, H - 80), ("Paused, frame %d" % demo_t) if demo_stop else ("%d%% speed" % int(demo_speed * 100)), 18, UI.DIM, 600, 1, 4)

func _build_ui() -> void:
	panel = PanelContainer.new(); panel.theme = UI.theme(); ui.add_child(panel); panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); panel.custom_minimum_size.x = 520
	var v := VBoxContainer.new(); panel.add_child(v)
	var hd := HBoxContainer.new(); v.add_child(hd); var t := UI.label("TRAINING", 28, UI.PAPER, 800); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hd.add_child(t)
	info = UI.label("", 17, UI.DIM); hd.add_child(info)
	_tabs = HBoxContainer.new(); v.add_child(_tabs)
	for n: String in ["Moves", "Combos", "Throws", "Free", "Opponent"]:
		var b := UI.button(n, func() -> void: tab = n; _refresh(), 18); b.custom_minimum_size.y = 40; _tabs.add_child(b)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	list = VBoxContainer.new(); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 3); sc.add_child(list)
	var f := HBoxContainer.new(); v.add_child(f)
	f.add_child(UI.button("Hide", func() -> void: panel.visible = false; get_viewport().gui_release_focus(), 18)); f.add_child(UI.button("Reset", reset_positions, 18)); f.add_child(UI.button("Move Editor", func() -> void: edit.emit(char_id), 18)); f.add_child(UI.button("Leave", func() -> void: leave.emit(), 18))
	var op := Button.new(); op.theme = UI.theme(); op.text = "LIST"; op.position = Vector2(14, 12); op.focus_mode = Control.FOCUS_NONE; op.pressed.connect(func() -> void: panel.visible = true; _refresh()); ui.add_child(op); ui.move_child(op, 0)
	_refresh()

func _refresh() -> void:
	if list == null or not is_inside_tree(): return
	for c in list.get_children(): c.queue_free()
	var ms := Lib.move_list(char_id); var n := 0
	for m: Dictionary in ms: n += int(Game.is_trained(char_id, m.id))
	info.text = "%s   %d of %d learned" % [Lib.fighter(char_id).name, n, ms.size()]
	match tab:
		"Moves", "Throws":
			list.add_child(UI.label("Tap a move to practise it. DEMO shows it.", 16, UI.DIM))
			for m: Dictionary in ms:
				if m.has("grapple") != (tab == "Throws") : continue
				var r := HBoxContainer.new(); list.add_child(r); var b := MoveRow.make(m, Game.is_trained(char_id, m.id)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.set_meta("id", m.id)
				b.pressed.connect(func() -> void: teach(m); _hide_small()); r.add_child(b)
				var d := UI.button("DEMO", func() -> void: play_demo(chain_of(m)); _hide_small(); _demo_bar(), 15); d.custom_minimum_size = Vector2(76, 46); r.add_child(d)
		"Combos":
			for c: Dictionary in Lib.combos.get(char_id, []):
				var r := HBoxContainer.new(); list.add_child(r)
				var b := UI.button(("Level %d   " % int(c.level)) + c.name + ("   done" if Game.is_trained(char_id, "combo:" + c.name) else ""), func() -> void: start_combo(c); _hide_small(), 19); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(b)
				var d := UI.button("DEMO", func() -> void: play_demo(c.steps); _hide_small(); _demo_bar(), 15); d.custom_minimum_size = Vector2(76, 46); r.add_child(d)
		"Free":
			list.add_child(UI.button("Practise freely", func() -> void: mode = "free"; reset_positions(); _hide_small()))
			for k: Array in [["boxes", "Show hit boxes"], ["frames", "Show frame data"], ["inputs", "Show input history"], ["states", "Show fighter states and animation timing"]]:
				var c := CheckButton.new(); c.text = k[1]; c.button_pressed = opt[k[0]]; c.toggled.connect(func(on: bool) -> void: opt[k[0]] = on); list.add_child(c)
			for s: Array in [[1.0, "Normal speed"], [.5, "Half speed"], [.25, "Quarter speed"]]: list.add_child(UI.button(s[1], func() -> void: opt.slow = s[0]; say(s[1]), 18))
		"Opponent":
			list.add_child(UI.label("What should the opponent do?", 17, UI.DIM))
			for k: Array in [["idle", "Stand still"], ["crouch", "Duck"], ["block", "Block everything"], ["random_block", "Block sometimes"], ["attack", "Attack"], ["counter", "Counter-attack"], ["step", "Sidestep"], ["move", "Move around"], ["fight", "Fight back"]]:
				list.add_child(UI.button(k[1], func() -> void: opt.dummy = k[0]; mode = "free"; _spawn(); say("Opponent: " + k[1]); _hide_small(), 19))
			list.add_child(UI.label("Who is the opponent?", 17, UI.DIM))
			for e: String in Lib.enemies.keys() + Lib.chars.keys(): list.add_child(UI.button(Lib.fighter(e).name, func() -> void: dummy_id = e; _spawn(), 18))

func _hide_small() -> void:
	panel.visible = false; get_viewport().gui_release_focus(); _demo_bar(false)
func _mark() -> void: if panel.visible: _refresh()

var _bar: HBoxContainer
func _demo_bar(on := true) -> void:
	if _bar == null:
		_bar = HBoxContainer.new(); _bar.theme = UI.theme(); ui.add_child(_bar); _bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _bar.position.y -= 56; _bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		for k: Array in [["100%", func() -> void: demo_speed = 1.0; demo_stop = false], ["50%", func() -> void: demo_speed = .5; demo_stop = false], ["20%", func() -> void: demo_speed = .2; demo_stop = false], ["Pause", func() -> void: demo_stop = true], ["Next frame", func() -> void: demo_stop = true; step_once = true], ["Try it", func() -> void: _try_demo()]]:
			var b := UI.button(k[0], k[1], 17); b.custom_minimum_size.y = 40; _bar.add_child(b)
	_bar.visible = on
func _try_demo() -> void:
	_demo_bar(false); var st: Array = demo.steps
	if st.size() == 1: teach(Lib.find_move(char_id, st[0]))
	else: start_combo({"name": "Practice", "steps": st, "tip": ""})
	_hide_small()
