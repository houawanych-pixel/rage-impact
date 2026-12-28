extends Node
## Screens and flow: menu, fighter select, stage select, Force stage, results, training, move editor, options, pause.
var world: Node3D               # running mode
var layer: CanvasLayer; var ui: Control; var screen: Control
var touch: TouchPad; var hud: Hud
var show_f: Node3D; var show_rig: FighterRig; var show_t := 0.0; var show_move := {}; var show_id := ""
var paused := false; var mode := "menu"; var _after := "force"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	layer = CanvasLayer.new(); add_child(layer); ui = Control.new(); ui.theme = UI.theme(); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(ui); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().scaling_3d_scale = Game.settings.scale
	for a in OS.get_cmdline_user_args():
		if a.begins_with("go="): _go.call_deferred(a.substr(3)); return
	menu()

func _go(w: String) -> void:
	var p := w.split(":")
	if p.size() > 1: Game.fighter = p[1]
	match p[0]:
		"force": play_force()
		"training": play_training()
		"versus": Game.rival = p[2] if p.size() > 2 else "jinhua"; Game.arena = p[3] if p.size() > 3 else Game.arena; play_versus()
		"editor": play_editor()
		"select": select("force")
		_: menu()

func clear() -> void:
	get_tree().paused = false; paused = false
	if world: world.queue_free(); world = null
	if show_f: show_f.queue_free(); show_f = null
	for c in ui.get_children(): c.queue_free()
	touch = null; hud = null; screen = null

func _col(w := 380.0) -> VBoxContainer:
	var v := VBoxContainer.new(); v.custom_minimum_size.x = w; v.add_theme_constant_override("separation", 8); return v

# ------------------------------------------------------------------ backdrop with a live fighter
func _backdrop(cid: String, x := 1.5) -> void:
	show_f = Node3D.new(); add_child(show_f)
	var s := StageBuilder.new(); show_f.add_child(s); s.build(Lib.stages.training)
	var c := Camera3D.new(); c.fov = 34; show_f.add_child(c); c.current = true; c.position = Vector3(0, 1.25, 3.4); c.rotation = Vector3(deg_to_rad(-3), PI, 0); c.h_offset = -x * .62
	var l := OmniLight3D.new(); l.position = Vector3(2.2, 2.4, 5.6); l.light_color = Color("#ff9d6a"); l.light_energy = 2.2; l.omni_range = 7; show_f.add_child(l)
	_show(cid)
func _show(cid: String) -> void:
	if show_f == null: return
	if show_rig: show_rig.queue_free()
	show_rig = FighterRig.new(); show_f.add_child(show_rig); var d := Lib.fighter(cid); show_rig.setup(Lib.model(d.model), d.model, d.height); show_rig.position = Vector3(0, 0, 8.4); show_rig.rotation.y = PI + .45; show_id = cid; show_t = 0; show_move = {}
func _process(dt: float) -> void:
	if show_f and is_instance_valid(show_rig) and show_id != "":
		show_t += dt; var st: String = Lib.fighter(show_id).anims.get("stance", "fighting_idle")
		if show_move.is_empty():
			show_rig.pose(st, show_t, .2)
			if show_t > 2.2: var l := Lib.move_list(show_id).filter(func(m: Dictionary) -> bool: return not m.has("grapple") and not m.has("parry") and m.cmd_dir != "ground" and int(m.damage) >= 14); show_move = l.pick_random(); show_t = 0
		else:
			var f := show_t * 60.0; show_rig.pose(show_move.clip, MoveDef.clip_time(show_move, f), .1)
			if f > MoveDef.total(show_move): show_move = {}; show_t = 0
		show_rig.apply(dt)

func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == Game.keys.pause) or (e is InputEventJoypadButton and e.pressed and e.button_index == Game.pads.pause):
		if mode in ["force", "training", "versus"]: _toggle()

# ------------------------------------------------------------------ menu
func menu() -> void:
	clear(); mode = "menu"; _backdrop(Game.fighter); Sfx.music("menu")
	var t := UI.label("RAGE IMPACT", 86, UI.PAPER, 800); t.position = Vector2(64, 60); ui.add_child(t)
	var s := UI.label("Pick a fighter. Walk in. Fight your way out.", 24, UI.DIM); s.position = Vector2(70, 168); ui.add_child(s)
	var v := _col(); v.position = Vector2(66, 240); ui.add_child(v)
	var first := UI.button("Force Mode", func() -> void: select("force"), 28); v.add_child(first)
	v.add_child(UI.button("Versus", func() -> void: select("versus"), 28)); v.add_child(UI.button("Training", func() -> void: select("training"), 28)); v.add_child(UI.button("Move Editor", func() -> void: play_editor(), 28)); v.add_child(UI.button("Options", func() -> void: options(menu), 28))
	if not OS.has_feature("web"): v.add_child(UI.button("Quit", func() -> void: get_tree().quit(), 28))
	first.grab_focus()

func select(after: String) -> void:
	clear(); mode = "select"; _after = after; var rival := after == "rival"; _backdrop(Game.rival if rival else Game.fighter)
	var h := UI.label("CHOOSE YOUR OPPONENT" if rival else "CHOOSE YOUR FIGHTER", 44, UI.PAPER, 800); h.position = Vector2(64, 40); ui.add_child(h)
	var v := GridContainer.new(); v.columns = 2; v.add_theme_constant_override("h_separation", 10); v.add_theme_constant_override("v_separation", 8); v.position = Vector2(66, 120); ui.add_child(v); var info := UI.label("", 20, UI.PAPER); info.position = Vector2(66, 420); info.custom_minimum_size.x = 520; info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var foc: Button; var first := ["mambo", "jinhua", "rhee", "brick", "granite", "tether"]
	for c: String in first + Lib.chars.keys().filter(func(k: String) -> bool: return not k in first):
		var d: Dictionary = Lib.chars[c]; var b := UI.button(d.name, func() -> void:
			if rival: Game.rival = c
			else: Game.fighter = c
			_chosen(), 26); b.custom_minimum_size.x = 268
		var up := func() -> void:
			if rival: Game.rival = c
			else: Game.fighter = c
			_show(c); info.text = "%s\n%s\n%d moves   %d health" % [d.style, d.about, Lib.move_list(c).size(), int(d.hp)]
		b.focus_entered.connect(up); b.mouse_entered.connect(func() -> void: b.grab_focus()); v.add_child(b); if c == (Game.rival if rival else Game.fighter): foc = b
	ui.add_child(info); var bk := UI.button("Back", func() -> void: select("versus") if rival else menu()); bk.position = Vector2(66, 640); ui.add_child(bk); if foc: foc.grab_focus()

func arenas() -> void:
	clear(); mode = "arenas"; _backdrop(Game.rival)
	var h := UI.label("CHOOSE AN ARENA", 44, UI.PAPER, 800); h.position = Vector2(64, 40); ui.add_child(h); var v := _col(560); v.position = Vector2(66, 120); ui.add_child(v); var foc: Button
	for id: String in Lib.stages:
		var d: Dictionary = Lib.stages[id]
		if not d.get("versus", false): continue
		var b := UI.button(d.name, func() -> void: Game.arena = id; play_versus(), 28); v.add_child(b); foc = b if foc == null else foc; v.add_child(UI.label(d.intro, 18, UI.DIM))
	v.add_child(UI.label("Difficulty", 20)); v.add_child(_difficulty()); v.add_child(UI.button("Back", func() -> void: select("rival"))); foc.grab_focus()
func _difficulty() -> OptionButton:
	var o := OptionButton.new()
	for n: String in ["Easy", "Normal", "Hard"]: o.add_item(n)
	o.select(int(Game.settings.difficulty)); o.item_selected.connect(func(i: int) -> void: Game.settings.difficulty = i; Game.save()); return o

func play_versus() -> void:
	clear(); mode = "versus"; _fight_ui(); var vm := VersusMode.new(); vm.hud = hud; vm.process_mode = PROCESS_MODE_PAUSABLE; add_child(vm); world = vm; vm.start(Game.arena, Game.fighter, Game.rival, touch); vm.finished.connect(versus_over)
func versus_over(r: Dictionary) -> void:
	mode = "results"; get_tree().paused = true; var p := PanelContainer.new(); ui.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); p.custom_minimum_size.x = 520; var v := _col(480); p.add_child(v)
	v.add_child(UI.label("YOU WIN" if r.won else "YOU LOSE", 64, UI.ACC if r.won else UI.PAPER, 800)); v.add_child(UI.label("%s  %d - %d  %s" % [Lib.fighter(Game.fighter).name, r.wins[0], r.wins[1], Lib.fighter(Game.rival).name], 24))
	v.add_child(UI.label("Best combo %d    Throws %d    Counters %d" % [r.stats.max_combo, r.stats.throws, r.stats.counters], 20, UI.DIM))
	var b := UI.button("Rematch", play_versus, 28); v.add_child(b); v.add_child(UI.button("Another opponent", func() -> void: select("rival"))); v.add_child(UI.button("Another arena", arenas)); v.add_child(UI.button("Change fighter", func() -> void: select("versus"))); v.add_child(UI.button("Main menu", menu)); b.grab_focus()

func stages() -> void:
	clear(); mode = "stages"; _backdrop(Game.fighter)
	var h := UI.label("CHOOSE A STAGE", 44, UI.PAPER, 800); h.position = Vector2(64, 40); ui.add_child(h); var v := _col(560); v.position = Vector2(66, 120); ui.add_child(v); var foc: Button
	var ids: Array = Lib.stages.keys().filter(func(k: String) -> bool: return not Lib.stages[k].get("hidden", false)); ids.sort_custom(func(a: String, b: String) -> bool: return int(Lib.stages[a].number) < int(Lib.stages[b].number))
	for id: String in ids:
		var d: Dictionary = Lib.stages[id]
		var b := UI.button("%d   %s" % [d.number, d.name], func() -> void: Game.stage = id; play_force(), 28); v.add_child(b); foc = b if foc == null else foc
		var best: int = Game.progress.best.get(id, 0); v.add_child(UI.label(d.intro + ("\nBest score %06d" % best if best else ""), 18, UI.DIM))
	v.add_child(UI.label("Difficulty", 20)); v.add_child(_difficulty()); v.add_child(UI.button("Back", func() -> void: select("force"))); foc.grab_focus()

func options(back: Callable) -> void:
	for c in ui.get_children(): if c != hud and c != touch: c.queue_free()
	var p := PanelContainer.new(); ui.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); p.custom_minimum_size.x = 560; var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; p.add_child(sc); var v := _col(530); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(v); v.add_child(UI.label("OPTIONS", 40, UI.PAPER, 800))
	for q: Array in [["Sound effects", "sfx", 0, 1], ["Music", "music", 0, 1], ["Camera shake", "shake", 0, 1.5], ["3D sharpness", "scale", .5, 1]]:
		v.add_child(UI.label(q[0], 18)); var s := HSlider.new(); s.min_value = q[2]; s.max_value = q[3]; s.step = .05; s.value = Game.settings[q[1]]; s.custom_minimum_size.y = 28; v.add_child(s)
		s.value_changed.connect(func(x: float) -> void: Game.settings[q[1]] = x; Sfx.volumes(); get_viewport().scaling_3d_scale = Game.settings.scale)
	var sh := CheckButton.new(); sh.text = "Shadows (from the next stage)"; sh.button_pressed = Game.settings.shadows; sh.toggled.connect(func(on: bool) -> void: Game.settings.shadows = on); v.add_child(sh)
	var tb := CheckButton.new(); tb.text = "On-screen buttons"; tb.button_pressed = Game.touch(); tb.toggled.connect(func(on: bool) -> void: Game.settings.touch = 1 if on else 0); v.add_child(tb)
	var ez := CheckButton.new(); ez.text = "Easy combos (keep tapping one button)"; ez.button_pressed = Game.settings.easy; ez.toggled.connect(func(on: bool) -> void: Game.settings.easy = on; if (world is ForceMode or world is VersusMode) and world.player: world.player.easy = on); v.add_child(ez)
	v.add_child(UI.label("Controls: tap one, then press the new key or gamepad button", 17, UI.DIM)); var g := GridContainer.new(); g.columns = 2; v.add_child(g)
	var names := {"1": "Left punch", "2": "Right punch", "3": "Left kick", "4": "Right kick", "crouch": "Duck", "jump": "Jump", "guard": "Guard", "grab": "Grab", "run": "Run", "target": "Switch target"}
	for k: String in names:
		var b := Button.new(); b.custom_minimum_size = Vector2(262, 42); b.add_theme_font_size_override("font_size", 16)
		var tx := func() -> void: b.text = "%s   %s" % [names[k], OS.get_keycode_string(Game.keys[k])]
		tx.call(); b.pressed.connect(func() -> void: b.text = names[k] + "   ..."; _bind = {"k": k, "done": tx}); g.add_child(b)
	var bk := UI.button("Done", func() -> void: Game.save(); back.call()); v.add_child(bk); bk.grab_focus()
var _bind := {}
func _input(e: InputEvent) -> void:
	if _bind.is_empty(): return
	if e is InputEventKey and e.pressed: Game.keys[_bind.k] = int(e.physical_keycode)
	elif e is InputEventJoypadButton and e.pressed: Game.pads[_bind.k] = int(e.button_index)
	else: return
	_bind.done.call(); _bind = {}; get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ modes
func _fight_ui() -> void:
	hud = Hud.new(); ui.add_child(hud)
	if Game.touch(): touch = TouchPad.new(); ui.add_child(touch)
	var b := Button.new(); b.text = "II"; b.focus_mode = Control.FOCUS_NONE; ui.add_child(b); b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); b.position += Vector2(-70, 14); b.pressed.connect(pause)

func play_force() -> void:
	clear(); mode = "force"; _fight_ui(); var fm := ForceMode.new(); fm.hud = hud; fm.process_mode = PROCESS_MODE_PAUSABLE; add_child(fm); world = fm; fm.start(Game.stage, Game.fighter, touch); fm.finished.connect(results)

func play_training(move_id := "") -> void:
	clear(); mode = "training"; _fight_ui(); var t := Training.new(); t.hud = hud; t.ui = ui; t.process_mode = PROCESS_MODE_PAUSABLE; add_child(t); world = t; t.start(Game.fighter, touch)
	t.leave.connect(func() -> void: select("training")); t.edit.connect(func(c: String) -> void: Game.fighter = c; play_editor())
	if move_id != "": t.panel.visible = false; t.teach(Lib.find_move(Game.fighter, move_id))

func play_editor() -> void:
	clear(); mode = "editor"; var e := MoveEditor.new(); e.ui = ui; add_child(e); world = e; e.start(Game.fighter); e.leave.connect(menu)
	e.test_move.connect(func(c: String, m: String) -> void: Game.fighter = c; play_training(m))

func pause() -> void:
	if paused: return
	paused = true; get_tree().paused = true; _pause_ui()
func _pause_ui() -> void:
	if screen: screen.queue_free()
	var p := PanelContainer.new(); screen = p; ui.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); p.custom_minimum_size.x = 600; var v := _col(560); p.add_child(v); v.add_child(UI.label("PAUSED", 40, UI.PAPER, 800))
	var r := HBoxContainer.new(); v.add_child(r); var b := UI.button("Resume", resume, 20); r.add_child(b)
	r.add_child(UI.button("Restart", func() -> void: _restart(), 20)); r.add_child(UI.button("Leave", menu, 20))
	v.add_child(UI.label(Lib.fighter(Game.fighter).name + "'s moves", 22)); var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(l)
	for m: Dictionary in Lib.move_list(Game.fighter): l.add_child(MoveRow.make(m, Game.is_trained(Game.fighter, m.id)))
	b.grab_focus()
func resume() -> void:
	paused = false; get_tree().paused = false
	if screen: screen.queue_free(); screen = null

func results(r: Dictionary) -> void:
	if r.cleared: Game.progress.cleared[Game.stage] = true; Game.progress.best[Game.stage] = maxi(int(Game.progress.best.get(Game.stage, 0)), int(r.score)); Game.save()
	mode = "results"; get_tree().paused = true; var p := PanelContainer.new(); ui.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); p.custom_minimum_size.x = 560; var v := _col(520); p.add_child(v)
	v.add_child(UI.label("STAGE CLEAR" if r.cleared else "GAME OVER", 50, UI.PAPER, 800))
	if r.cleared:
		var h := HBoxContainer.new(); v.add_child(h); h.add_child(UI.label("Rank  ", 30, UI.DIM)); h.add_child(UI.label(r.rank, 84, UI.ACC, 800))
		for q: Array in [["Fighting", r.base], ["Stage bonus", r.clear], ["Health bonus", r.health]]: v.add_child(UI.label("%s   %d" % q, 22))
	v.add_child(UI.label("Score   %06d" % int(r.score), 34, Color("#9db8ff"), 800)); v.add_child(UI.label("Time   %d:%02d" % [int(r.time) / 60, int(r.time) % 60], 22))
	v.add_child(UI.label("Defeated %d    Best combo %d    Throws %d    Counters %d" % [r.stats.kos, r.stats.max_combo, r.stats.throws, r.stats.counters], 20, UI.DIM))
	var b := UI.button("Play again", play_force); v.add_child(b); v.add_child(UI.button("Choose another fighter", func() -> void: select("force"))); v.add_child(UI.button("Main menu", menu)); b.grab_focus()

func _toggle() -> void:
	if paused: resume()
	else: pause()
func _chosen() -> void:
	match _after:
		"force": stages()
		"versus": select("rival")
		"rival": arenas()
		_: play_training()
func _restart() -> void:
	if mode == "force": play_force()
	elif mode == "versus": play_versus()
	else: play_training()
