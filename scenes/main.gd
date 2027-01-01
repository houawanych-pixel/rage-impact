extends Node
## Screens and flow: the roster (pick a fighter, START), stage select, Force stage, results, training, move editor, options, pause.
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

# ------------------------------------------------------------------ the roster: the first screen
var pick := "force"
func menu() -> void: select(pick if pick != "rival" else "versus")

## Pick a character, press START. after = force, versus, training or rival (the opponent in Versus).
func select(after: String) -> void:
	clear(); mode = "select"; _after = after; pick = after; Sfx.music("menu"); var rival := after == "rival"; _backdrop(Game.rival if rival else Game.fighter, .72)
	var gr := Gradient.new(); gr.colors = PackedColorArray([Color(UI.INK, .92), Color(UI.INK, .8), Color(UI.INK, 0)]); gr.offsets = PackedFloat32Array([0, .72, 1]); var gt := GradientTexture2D.new(); gt.gradient = gr; gt.width = 128; gt.height = 4
	var shade := TextureRect.new(); shade.texture = gt; shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(shade); shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); shade.offset_right = 860
	var t := UI.label("RAGE IMPACT", 30, UI.ACC, 800); t.position = Vector2(48, 16); ui.add_child(t)
	var h := UI.label("PICK YOUR OPPONENT" if rival else "PICK YOUR FIGHTER", 46, UI.PAPER, 800); h.position = Vector2(48, 46); ui.add_child(h)
	if not rival:
		var tabs := HBoxContainer.new(); tabs.add_theme_constant_override("separation", 8); tabs.position = Vector2(48, 122); ui.add_child(tabs)
		for q: Array in [["force", "Force Mode"], ["versus", "Versus"], ["training", "Training"]]:
			var b := UI.button(q[1], func() -> void: select(q[0]), 22); b.custom_minimum_size = Vector2(192, 48); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; tabs.add_child(b)
			if q[0] == after: b.add_theme_stylebox_override("normal", b.get_theme_stylebox("pressed")); b.add_theme_color_override("font_color", UI.INK)
	var info := VBoxContainer.new(); info.add_theme_constant_override("separation", 0); info.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); info.offset_left = -424; info.offset_right = -40; info.offset_top = -430; info.offset_bottom = -226; info.alignment = BoxContainer.ALIGNMENT_END
	var who := UI.label("", 40, UI.PAPER, 800); var style := UI.label("", 22, UI.ACC); var about := UI.label("", 19, UI.PAPER)
	for l: Label in [who, style, about]: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_constant_override("outline_size", 8); l.add_theme_color_override("font_outline_color", Color(UI.INK, .85)); info.add_child(l)
	var go := UI.start_button("NEXT" if after == "versus" else "START", _chosen); ui.add_child(go); go.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); go.offset_left = -424; go.offset_right = -40; go.offset_top = -152; go.offset_bottom = -36
	if after == "force":
		_next_stage(); var st: Dictionary = Lib.stages[Game.stage]; var sb := UI.button("Stage %d   %s" % [st.number, st.name], stages, 20); ui.add_child(sb); sb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); sb.offset_left = -424; sb.offset_right = -40; sb.offset_top = -212; sb.offset_bottom = -164
	var sc := ScrollContainer.new(); sc.position = Vector2(44, 182); sc.custom_minimum_size = Vector2(606, 446); sc.size = sc.custom_minimum_size; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; ui.add_child(sc)
	var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 7); g.add_theme_constant_override("v_separation", 7); sc.add_child(g)
	var cards: Array[FighterCard] = []; var first := ["mambo", "jinhua", "rhee", "brick", "granite", "tether", "doorman", "kite", "cinder", "copper", "halo", "mercuria", "nettle", "vesper", "anvil"]
	var choose := func(c: String) -> void:
		if rival: Game.rival = c
		else: Game.fighter = c
		var d := Lib.fighter(c); who.text = d.name.to_upper(); style.text = d.style; about.text = d.about
		for k in cards: k.chosen = k.id == c; k.queue_redraw()
		if show_id != c: _show(c)
	for c: String in first + Lib.chars.keys().filter(func(k: String) -> bool: return not k in first):
		var k := FighterCard.make(c); cards.append(k); g.add_child(k)
		k.focus_entered.connect(func() -> void: choose.call(c)); k.pressed.connect(func() -> void: choose.call(c); Sfx.play("ui_ok"); go.grab_focus())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); row.position = Vector2(48, 648); ui.add_child(row)
	if rival: row.add_child(UI.button("Back", func() -> void: select("versus"), 18))
	else:
		row.add_child(UI.button("Move Editor", play_editor, 18)); row.add_child(UI.button("Options", func() -> void: options(menu), 18))
		if not OS.has_feature("web"): row.add_child(UI.button("Quit", func() -> void: get_tree().quit(), 18))
	var now: String = Game.rival if rival else Game.fighter; choose.call(now)
	for k in cards: if k.id == now: k.grab_focus()

## START goes to the first stage that has not been beaten yet, unless another one was picked.
var _stage_set := false
func _next_stage() -> void:
	if _stage_set: return
	var ids := _stage_ids()
	for id: String in ids:
		if not Game.progress.cleared.get(id, false): Game.stage = id; return
	Game.stage = ids[0]
func _stage_ids() -> Array:
	var ids: Array = Lib.stages.keys().filter(func(k: String) -> bool: return not Lib.stages[k].get("hidden", false)); ids.sort_custom(func(a: String, b: String) -> bool: return int(Lib.stages[a].number) < int(Lib.stages[b].number)); return ids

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
	var h := UI.label("CHOOSE A STAGE", 44, UI.PAPER, 800); h.position = Vector2(48, 30); ui.add_child(h); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 8); g.position = Vector2(48, 100); ui.add_child(g); var foc: Button
	for id: String in _stage_ids():
		var d: Dictionary = Lib.stages[id]; var p := PanelContainer.new(); p.custom_minimum_size = Vector2(400, 112); g.add_child(p); var v := _col(376); v.add_theme_constant_override("separation", 2); p.add_child(v)
		var b := UI.button("%d   %s" % [d.number, d.name], func() -> void: Game.stage = id; _stage_set = true; play_force(), 22); v.add_child(b)
		if foc == null or id == Game.stage: foc = b
		var best: int = Game.progress.best.get(id, 0); var t := UI.label(d.intro + ("  Best %06d" % best if best else ""), 14, UI.DIM); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 370; v.add_child(t)
	var row := HBoxContainer.new(); row.position = Vector2(48, 606); row.add_theme_constant_override("separation", 14); ui.add_child(row); row.add_child(UI.label("Difficulty", 20)); row.add_child(_difficulty()); row.add_child(UI.button("Back", func() -> void: select("force"))); foc.grab_focus()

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
	var names := {"1": "Left punch", "2": "Right punch", "3": "Left kick", "4": "Right kick", "5": "Hard punch", "6": "Hard kick", "crouch": "Duck", "jump": "Jump", "guard": "Guard", "grab": "Grab", "run": "Run", "target": "Switch target"}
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
	clear(); mode = "training"; _fight_ui(); var t := Training.new(); t.hud = hud; t.ui = ui; t.process_mode = PROCESS_MODE_PAUSABLE; if touch: touch.extra = true; touch._layout()
	add_child(t); world = t; t.start(Game.fighter, touch)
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
	if r.cleared: _stage_set = false; Game.progress.cleared[Game.stage] = true; Game.progress.best[Game.stage] = maxi(int(Game.progress.best.get(Game.stage, 0)), int(r.score)); Game.save()
	mode = "results"; get_tree().paused = true; var p := PanelContainer.new(); ui.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); p.custom_minimum_size.x = 560; var v := _col(520); p.add_child(v)
	v.add_child(UI.label("STAGE CLEAR" if r.cleared else "GAME OVER", 50, UI.PAPER, 800))
	if r.cleared:
		var h := HBoxContainer.new(); v.add_child(h); h.add_child(UI.label("Rank  ", 30, UI.DIM)); h.add_child(UI.label(r.rank, 84, UI.ACC, 800))
		for q: Array in [["Fighting", r.base], ["Stage bonus", r.clear], ["Health bonus", r.health]]: v.add_child(UI.label("%s   %d" % q, 22))
	v.add_child(UI.label("Score   %06d" % int(r.score), 34, Color("#9db8ff"), 800)); v.add_child(UI.label("Time   %d:%02d" % [int(r.time) / 60, int(r.time) % 60], 22))
	v.add_child(UI.label("Defeated %d    Best combo %d    Throws %d    Counters %d" % [r.stats.kos, r.stats.max_combo, r.stats.throws, r.stats.counters], 20, UI.DIM))
	var next := _after_stage(Game.stage) if r.cleared else ""; var b: Button
	if next != "":      # straight on to the next stage, with a few seconds to look at the score
		b = UI.button("", func() -> void: _go_on(next)); v.add_child(b); var left := [7]; var d: Dictionary = Lib.stages[next]
		var say := func() -> void: b.text = "Next: Stage %d   %s   (%d)" % [d.number, d.name, left[0]]
		say.call(); var t := Timer.new(); t.wait_time = 1.0; t.autostart = true; b.add_child(t)
		t.timeout.connect(func() -> void:
			left[0] -= 1
			if left[0] <= 0: t.stop(); _go_on(next)
			else: say.call())
		v.add_child(UI.button("Wait here", func() -> void: t.stop(); b.text = "Next: Stage %d   %s" % [d.number, d.name], 18))
	elif r.cleared: v.add_child(UI.label("That was the last one. You beat the whole game!", 24, UI.ACC, 800))
	var again := UI.button("Play again", play_force); v.add_child(again); v.add_child(UI.button("Choose another fighter", func() -> void: select("force"))); v.add_child(UI.button("Main menu", menu))
	if b == null: b = again
	b.grab_focus()

func _after_stage(id: String) -> String:
	var ids := _stage_ids(); var i := ids.find(id); return ids[i + 1] if i >= 0 and i + 1 < ids.size() else ""
func _go_on(id: String) -> void: Game.stage = id; _stage_set = true; play_force()

func _toggle() -> void:
	if paused: resume()
	else: pause()
func _chosen() -> void:
	Sfx.say((Game.rival if _after == "rival" else Game.fighter) + "_intro", true)
	match _after:
		"force": play_force()
		"versus": select("rival")
		"rival": arenas()
		_: play_training()
func _restart() -> void:
	if mode == "force": play_force()
	elif mode == "versus": play_versus()
	else: play_training()
