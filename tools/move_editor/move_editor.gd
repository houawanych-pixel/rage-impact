class_name MoveEditor extends Node3D
## Make moves without touching code: import a motion, set the hit, give it a command, test it, save it.
signal leave
signal test_move(char_id: String, move_id: String)

var ui: Control
var battle: Battle; var a: Fighter; var v: Fighter; var cam: Camera3D
var char_id := "mambo"; var m := {}; var g := {}
var frame := 0.0; var playing := true; var speed := 1.0; var boxes := true
var line: MoveTimeline; var form: VBoxContainer; var head: Label; var status: Label
var raw: MotionClip                 # imported motion before trimming
var imp := {"from": 0.0, "to": 1.0, "yaw": 0.0, "mirror": false, "limb": ""}
var orbit := Vector2(72, 10); var dist := 5.4
var _fd: FileDialog; var _stage: StageBuilder; var _js: JavaScriptObject; var _target := "move"
var page := "Move"

func start(cid: String) -> void:
	char_id = cid
	_stage = StageBuilder.new(); add_child(_stage); _stage.build(Lib.stages.training)
	battle = Battle.new(); add_child(battle); battle.paused = true
	cam = Camera3D.new(); cam.fov = 38; add_child(cam); cam.current = true
	_spawn(); m = Lib.move_list(char_id)[0].duplicate(true); _ui(); _load(m)

func _spawn() -> void:
	battle.clear(); a = battle.spawn(char_id, Vector3(0, 0, 7), 0, 0); v = battle.spawn("trooper", Vector3(0, 0, 8.5), 1, PI); a.free_move = false; v.free_move = false; a.target = v; v.target = a; battle.player = a

func is_throw() -> bool: return m.has("grapple")

func _total() -> int: return int(g.frames) if is_throw() and not g.is_empty() else MoveDef.total(m)

func _process(dt: float) -> void:
	if a == null or m.is_empty(): return
	if playing: frame += dt * 60.0 * speed; if frame > _total() + 14: frame = 0
	pose(minf(frame, _total()))
	line.frame = minf(frame, _total()); line.queue_redraw()
	var o := Vector3(sin(deg_to_rad(orbit.x)) * cos(deg_to_rad(orbit.y)), sin(deg_to_rad(orbit.y)), cos(deg_to_rad(orbit.x)) * cos(deg_to_rad(orbit.y)))
	var c := Vector3(0, 1.0, 7.75); cam.global_position = c + o * dist; cam.look_at(c); cam.h_offset = dist * .27

## Poses both mannequins for one frame. The same maths as the real fight.
func pose(f: float) -> void:
	for x: Fighter in [a, v]: x.air_y = 0; x.rig.transform = Transform3D.IDENTITY
	if is_throw() and not g.is_empty():
		var fi := int(f); var rel := int(g.release.f)
		Battle.grapple_pose(g, a, v, mini(fi, rel - 1), 0, Vector3(0, 0, 7), 1.0)
		if fi >= rel:
			Battle._clip_at(a, g.atk, fi); var q: Dictionary = g.release; v.rig.transform = Transform3D.IDENTITY; v.rig.rotation.y = v.heading; v.air_y = 0
			if q.has("clip"): v.rig.pose(q.clip, float(q.t) + (fi - rel) / 60.0)
			else: v.rig.pose("death_b", .3 + (fi - rel) / 120.0); v.global_position.z += float(q.launch[1]) * (fi - rel) / 60.0; v.rig.position.y = maxf(0, float(q.launch[0]) * (fi - rel) / 60.0 - 8 * pow((fi - rel) / 60.0, 2))
		a.rig.rotation.y = a.heading; a.rig.clip_time = a.anim_t
		a.rig._fade = 0; v.rig._fade = 0; a.rig.apply(0); v.rig.apply(0)
	else:
		var t := MoveDef.clip_time(m, f); var tr := a.rig.travel(m.clip, m.clip_start, t) * float(m.travel)
		a.global_position = Vector3(tr.x, 0, 7 + tr.y); a.heading = 0
		if m.has("hop"): var k := clampf(f / float(int(m.startup) + int(m.active) + 8), 0, 1); a.rig.position.y = 4 * k * (1 - k) * float(m.hop)
		a.rig.pose(m.clip, t); a.rig._fade = 0; a.rig.apply(0)
		v.global_position = Vector3(0, 0, 7 + minf(float(m.reach) + float(m.lunge) * .5, 2.2)); v.heading = PI; v.rig.rotation.y = PI
		var hit := f >= int(m.startup)
		v.rig.pose(("hit_head" if m.height == "high" else "hit_chest") if hit else "fighting_idle", (f - int(m.startup)) / 60.0 if hit else 0.0); v.rig._fade = 0; v.rig.apply(0)
	a.state = Fighter.S.ATTACK if not is_throw() else Fighter.S.STAND; a.move = m; a.frame = int(f)
	if boxes: battle.fx.draw_boxes(battle)
	else: battle.fx.hide_boxes()
	a.state = Fighter.S.STAND

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & 1: orbit += Vector2(-e.relative.x, e.relative.y) * .4; orbit.y = clampf(orbit.y, -2, 80)
	elif e is InputEventScreenDrag: orbit += Vector2(-e.relative.x, e.relative.y) * .4; orbit.y = clampf(orbit.y, -2, 80)
	elif e is InputEventMouseButton and e.pressed: dist = clampf(dist * (1.1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else (.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)), 2.5, 9)

# ------------------------------------------------------------------ importing
func pick_file(target := "move") -> void:
	_target = target
	if OS.has_feature("web"):
		_js = JavaScriptBridge.create_callback(func(args: Array) -> void: _got(Marshalls.base64_to_raw(args[1]), args[0]))
		JavaScriptBridge.get_interface("window").yoinkFile = _js
		JavaScriptBridge.eval("(()=>{const i=document.createElement('input');i.type='file';i.accept='.bvh,.glb,.gltf,.fbx';i.onchange=()=>{const f=i.files[0];if(!f)return;const r=new FileReader();r.onload=()=>window.yoinkFile(f.name,r.result.split(',')[1]);r.readAsDataURL(f)};i.click()})()", true)
	else:
		if _fd == null:
			_fd = FileDialog.new(); _fd.access = FileDialog.ACCESS_FILESYSTEM; _fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE; _fd.use_native_dialog = true; _fd.filters = PackedStringArray(["*.bvh,*.glb,*.gltf,*.fbx ; Motion files"]); ui.add_child(_fd)
			_fd.file_selected.connect(func(p: String) -> void: _got(FileAccess.get_file_as_bytes(p), p.get_file()))
		_fd.popup_centered(Vector2i(800, 560))

func _got(bytes: PackedByteArray, name_: String) -> void:
	var r := MotionImport.load_bytes(bytes, name_)
	if r.is_empty(): say(MotionImport.last_error, Color("#ff8a5a")); return
	use_import(r[0])

## Takes a freshly read motion, finds the strike, turns it to face forward and fills in the move.
func use_import(c: MotionClip) -> void:
	raw = c; raw.id = "my_" + raw.id
	raw.analyze(); var s := raw.strike_time; var L := raw.length()
	imp = {"from": maxf(0, s - .6), "to": minf(L, s + .7), "yaw": 0.0, "mirror": false, "limb": ""}
	var p := raw.ref_pose(clampi(roundi(s * raw.fps), 0, raw.frames() - 1)); var d: Vector3 = p[Humanoid.LIMB.get(raw.strike_limb, 13)] - p[0]
	imp.yaw = snappedf(-rad_to_deg(atan2(d.x, d.z)), 1.0)
	page = "Import"; _apply_import(); _form()
	say("Imported %s: %.1f s. The hit was found at %.2f s." % [raw.source, L, s], Color("#5fe08a"))

func _apply_import() -> void:
	if raw == null: return
	var c := raw.trimmed(imp.from, imp.to).turned(imp.yaw)
	if imp.mirror: c = c.mirrored()
	c.id = raw.id; c.analyze(imp.limb); c.category = "kick" if c.strike_limb.ends_with("K") else "punch"
	Lib.clips[c.id] = c; FighterRig.forget(c.id)
	if _target == "move":
		for k in ["clip_hit", "clip_start", "clip_end", "reach", "box_y", "limb", "category"]: m.erase(k)
		m.clip = c.id; m.erase("grapple"); MoveDef.complete(m, char_id); line.m = m; line.total = MoveDef.total(m)
	elif not g.is_empty():
		var side_: Array = g.atk if _target == "atk" else g.vic
		side_.clear(); side_.append({"f": 0, "clip": c.id, "t0": 0.0, "t1": c.length(), "to": int(g.frames)})

func save() -> bool:
	if String(m.name).strip_edges() == "": say("Give the move a name first.", Color("#ff8a5a")); return false
	if int(m.cmd_btn) == 0: say("Choose at least one attack button.", Color("#ff8a5a")); return false
	for o: Dictionary in Lib.move_list(char_id):
		if o.id != m.id and o.input == m.input and o.get("from", "") == m.get("from", ""): say("%s already uses that command." % o.name, Color("#ff8a5a")); return false
	if not is_throw() and Lib.clips.has(m.clip) and raw and m.clip == raw.id: Lib.save_clip(Lib.clips[m.clip])
	if is_throw():
		for q: Dictionary in g.atk + g.vic:
			if String(q.clip).begins_with("my_"): Lib.save_clip(Lib.clips[q.clip])
		Lib.save_grapple(g)
	Lib.save_move(char_id, m.duplicate(true)); say("Saved. It is now in %s's move list and training." % Lib.fighter(char_id).name, Color("#5fe08a")); _moves(); return true

func say(t: String, c := UI.PAPER) -> void: status.text = t; status.add_theme_color_override("font_color", c)

func new_move(throw_ := false) -> void:
	var id := "my_move_%d" % (Time.get_ticks_msec() % 1000000)
	if throw_:
		g = Lib.grapples.shoulder_throw.duplicate(true); g.id = id + "_throw"; g.name = "New Throw"
		m = {"id": id, "name": "New Throw", "input": "b+1+3", "clip": "tm_palms", "category": "throw", "grapple": g.id, "startup": 12, "damage": 0, "height": "throw", "recovery": 26}
		Lib.grapples[g.id] = g; page = "Throw"
	else: m = {"id": id, "name": "New Move", "input": "b+1", "clip": "punch_cross"}; page = "Move"
	MoveDef.complete(m, char_id); _load(m); say("New move. Import a motion or choose one from the library.")

func _load(d: Dictionary) -> void:
	m = d; g = Lib.grapples.get(m.get("grapple", ""), {}).duplicate(true) if is_throw() else {}
	if is_throw() and page != "Throw": page = "Throw"
	elif not is_throw() and page == "Throw": page = "Move"
	frame = 0; line.m = {} if is_throw() else m; line.total = _total(); line.marks = g.hits.map(func(h: Dictionary) -> float: return float(h.f)) if is_throw() else []
	_form()

# ------------------------------------------------------------------ screen
func _ui() -> void:
	var bar := PanelContainer.new(); bar.theme = UI.theme(); ui.add_child(bar); bar.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); bar.offset_left = -500
	var bx := VBoxContainer.new(); bar.add_child(bx)
	var r := HBoxContainer.new(); bx.add_child(r); head = UI.label("MOVE EDITOR", 26, UI.PAPER, 800); head.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(head)
	r.add_child(UI.button("Leave", func() -> void: Lib.reload(); leave.emit(), 17))
	var r1 := HBoxContainer.new(); bx.add_child(r1)
	_chars = OptionButton.new(); _chars.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r1.add_child(_chars)
	for c: String in Lib.chars: _chars.add_item(Lib.chars[c].name); _chars.set_item_metadata(-1, c); if c == char_id: _chars.select(_chars.item_count - 1)
	_chars.item_selected.connect(func(i: int) -> void: char_id = _chars.get_item_metadata(i); _spawn(); _moves(); _load(Lib.move_list(char_id)[0].duplicate(true)))
	_list = OptionButton.new(); _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _list.fit_to_longest_item = false; r1.add_child(_list); _list.item_selected.connect(func(i: int) -> void: _load(Lib.find_move(char_id, _list.get_item_metadata(i)).duplicate(true)))
	var r2 := HBoxContainer.new(); bx.add_child(r2)
	for q: Array in [["New move", func() -> void: new_move()], ["New throw", func() -> void: new_move(true)], ["Import motion", func() -> void: pick_file("move")]]: var b := UI.button(q[0], q[1], 17); b.custom_minimum_size.y = 40; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r2.add_child(b)
	_pages = HBoxContainer.new(); bx.add_child(_pages)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; bx.add_child(sc)
	form = VBoxContainer.new(); form.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(form)
	status = UI.label("", 16, UI.DIM); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; status.custom_minimum_size.y = 44; bx.add_child(status)
	var r3 := HBoxContainer.new(); bx.add_child(r3)
	for q: Array in [["Save", func() -> void: save()], ["Test in training", func() -> void: if save(): test_move.emit(char_id, m.id)], ["Undo my change", func() -> void: Lib.delete_user_move(char_id, m.id); _moves(); _load(Lib.move_list(char_id)[0].duplicate(true)); say("Removed your version.")]]: var b := UI.button(q[0], q[1], 17); b.custom_minimum_size.y = 44; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r3.add_child(b)
	var bt := PanelContainer.new(); bt.theme = UI.theme(); ui.add_child(bt); bt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); bt.offset_right = -510; bt.offset_left = 10; bt.offset_top = -124; bt.offset_bottom = -8
	var bv := VBoxContainer.new(); bt.add_child(bv); line = MoveTimeline.new(); bv.add_child(line); line.scrub.connect(func(f: float) -> void: playing = false; frame = f)
	var r4 := HBoxContainer.new(); bv.add_child(r4)
	for q: Array in [["Play", func() -> void: playing = true; speed = 1.0], ["Slow", func() -> void: playing = true; speed = .2], ["Stop", func() -> void: playing = false], ["-1", func() -> void: playing = false; frame = maxf(0, floorf(frame) - 1)], ["+1", func() -> void: playing = false; frame = minf(_total(), floorf(frame) + 1)], ["Boxes", func() -> void: boxes = not boxes]]: var b := UI.button(q[0], q[1], 16); b.custom_minimum_size.y = 36; r4.add_child(b)
	_moves()
var _chars: OptionButton; var _list: OptionButton; var _pages: HBoxContainer

func _moves() -> void:
	_list.clear()
	for x: Dictionary in Lib.move_list(char_id): _list.add_item(x.name + "   " + x.input); _list.set_item_metadata(-1, x.id); if x.id == m.get("id", ""): _list.select(_list.item_count - 1)

func _num(t: String, d: Dictionary, k: Variant, lo: float, hi: float, st: float, fn := Callable()) -> void:
	var r := HBoxContainer.new(); form.add_child(r); var l := UI.label(t, 17); l.custom_minimum_size.x = 190; r.add_child(l)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = st; s.value = float(d[k]); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.custom_minimum_size.y = 32; r.add_child(s)
	var n := UI.label(_fmt(d[k], st), 17, UI.ACC); n.custom_minimum_size.x = 62; r.add_child(n)
	s.value_changed.connect(func(x: float) -> void: d[k] = int(x) if st >= 1 else x; n.text = _fmt(x, st); line.total = _total(); if fn.is_valid(): fn.call())
func _fmt(x: float, st: float) -> String: return str(int(x)) if st >= 1 else "%.2f" % x
func _opt(t: String, items: Array, cur: String, fn: Callable) -> void:
	var r := HBoxContainer.new(); form.add_child(r); var l := UI.label(t, 17); l.custom_minimum_size.x = 190; r.add_child(l)
	var o := OptionButton.new(); o.size_flags_horizontal = Control.SIZE_EXPAND_FILL; o.fit_to_longest_item = false; r.add_child(o)
	for i: Array in items: o.add_item(i[1]); o.set_item_metadata(-1, i[0]); if i[0] == cur: o.select(o.item_count - 1)
	o.item_selected.connect(func(i: int) -> void: fn.call(o.get_item_metadata(i)))

func _form() -> void:
	for c in _pages.get_children(): c.queue_free()
	for c in form.get_children(): c.queue_free()
	var tabs := (["Throw", "Command"] if is_throw() else ["Move", "Command", "Timing", "Hit", "Effects"]) + (["Import"] if raw else [])
	if not page in tabs: page = tabs[0]
	for t: String in tabs: var b := UI.button(t, func() -> void: page = t; _form(), 16); b.custom_minimum_size.y = 36; b.disabled = t == page; _pages.add_child(b)
	var clips := Lib.clips.keys(); clips.sort(); var cl: Array = clips.map(func(c: String) -> Array: return [c, Lib.clips[c].category + "  " + c.replace("_", " ")]); cl.sort_custom(func(x: Array, y: Array) -> bool: return x[1] < y[1])
	match page:
		"Move":
			_name(); _opt("Motion", cl, m.clip, func(c: String) -> void:
				for k in ["clip_hit", "clip_start", "clip_end", "reach", "box_y", "limb"]: m.erase(k)
				m.clip = c; MoveDef.complete(m, char_id); _load(m))
			_num("Damage", m, "damage", 0, 60, 1); _opt("Hits", [["high", "High (duck under it)"], ["mid", "Mid"], ["low", "Low (block ducking)"], ["overhead", "Overhead"]], m.height, func(x: String) -> void: m.height = x)
			_opt("On a clean hit", [["stun", "Stagger"], ["launch", "Launch for a juggle"], ["knock", "Knock back"], ["sweep", "Sweep the legs"], ["slam", "Slam into the floor"], ["crumple", "Crumple"], ["spin", "Spin round"]], m.result, func(x: String) -> void: m.result = x)
		"Command":
			var p: Dictionary = MoveDef.parse(m.input); var st := {"dir": p.dir, "btn": int(p.btn)}
			var up := func() -> void:
				var s: Array = []; for i in 4: if st.btn & (1 << i): s.append(str(i + 1))
				var one: String = (st.dir + "+" if st.dir != "n" and not m.has("from") else "") + "+".join(PackedStringArray(s))
				m.input = (Lib.find_move(char_id, m.from).input + "," + one) if m.has("from") else one
				m.cmd_dir = "n" if m.has("from") else st.dir; m.cmd_btn = st.btn
			if not is_throw():
				var fr: Array = [["", "Starts by itself"]]; for x: Dictionary in Lib.move_list(char_id): if x.id != m.id and not x.has("grapple"): fr.append([x.id, "After " + x.name])
				_opt("When", fr, m.get("from", ""), func(x: String) -> void: _set_or_clear("from", x); up.call())
			_opt("Direction", [["n", "None"], ["f", "Towards"], ["b", "Away"], ["d", "Duck"], ["df", "Duck + towards"], ["db", "Duck + away"], ["ff", "Dash"], ["cd", "Crouch dash"], ["ws", "While rising"], ["ss", "Sidestep"], ["run", "Running"], ["u", "Jump"], ["ground", "Opponent is down"]], st.dir, func(x: String) -> void: st.dir = x; up.call())
			for i in 4: var c := CheckButton.new(); c.text = ["Left punch", "Right punch", "Left kick", "Right kick"][i]; c.button_pressed = bool(st.btn & (1 << i)); form.add_child(c); c.toggled.connect(func(on: bool) -> void: st.btn = (st.btn | (1 << i)) if on else (st.btn & ~(1 << i)); up.call())
			if m.has("from"): pass
			if not is_throw(): _num("Next move from frame", m, "cancel", 1, 60, 1); _num("Input accepted until", m, "window", 1, 90, 1)
		"Timing":
			_num("Start-up frames", m, "startup", 4, 50, 1); _num("Active frames", m, "active", 1, 14, 1); _num("Recovery frames", m, "recovery", 4, 60, 1)
			_num("Advantage on hit", m, "on_hit", -20, 20, 1); _num("Advantage on block", m, "on_block", -30, 10, 1)
			var L := Lib.clip(m.clip).length()
			_num("Motion starts at", m, "clip_start", 0, L, .01); _num("Hit pose at", m, "clip_hit", 0, L, .01); _num("Motion ends at", m, "clip_end", 0, L, .01)
			_num("Travel from the motion", m, "travel", 0, 2, .05); _num("Extra step in", m, "lunge", 0, 1.5, .05); _num("Turns after target", m, "tracking", 0, 12, .5)
		"Hit":
			form.add_child(UI.label("Red box = where it hits. Green box = the body.", 16, UI.DIM))
			_num("Reach (metres)", m, "reach", .2, 2.4, .01); _num("Width", m, "width", .1, 1.6, .01); _num("Height of the hit", m, "box_y", .1, 2.0, .01); _num("Push back", m, "push", 0, 1.5, .05)
			_num("Launch height", m.launch, 0, 2, 10, .1); _num("Launch distance", m.launch, 1, 0, 6, .1)
			_opt("On a counter hit", [["", "Same, but stronger"], ["launch", "Launch"], ["knock", "Knock back"], ["crumple", "Crumple"], ["spin", "Spin round"]], m.get("counter", ""), func(x: String) -> void: _set_or_clear("counter", x))
		"Effects":
			_opt("Hit sound", [["light", "Light"], ["heavy", "Heavy"]] + Sfx.names().map(func(n: String) -> Array: return [n, n]), m.sfx, func(x: String) -> void: m.sfx = x; Sfx.play({"light": "hit", "heavy": "hit_heavy"}.get(x, x)))
			_opt("Spark", [["light", "Light"], ["heavy", "Heavy"], ["counter", "Red burst"], ["parry", "Green flash"]], m.fx, func(x: String) -> void: m.fx = x); _num("Camera shake", m, "shake", 0, .2, .01)
		"Import":
			form.add_child(UI.label(raw.source + "   %.1f s" % raw.length(), 18, UI.COOL)); _opt("Use it for", [["move", "This move"]] + ([["atk", "The attacker"], ["vic", "The one thrown"]] if is_throw() else []), _target, func(x: String) -> void: _target = x; _apply_import())
			_num("Cut start", imp, "from", 0, raw.length(), .01, _apply_import); _num("Cut end", imp, "to", 0, raw.length(), .01, _apply_import); _num("Turn", imp, "yaw", -180, 180, 1, _apply_import)
			_opt("Which limb hits", [["", "Find it for me"], ["LP", "Left hand"], ["RP", "Right hand"], ["LK", "Left foot"], ["RK", "Right foot"]], imp.limb, func(x: String) -> void: imp.limb = x; _apply_import())
			var c := CheckButton.new(); c.text = "Mirror left and right"; c.button_pressed = imp.mirror; c.toggled.connect(func(on: bool) -> void: imp.mirror = on; _apply_import()); form.add_child(c)
		"Throw":
			_name(); var r := HBoxContainer.new(); form.add_child(r)
			for q: Array in [["Import attacker", "atk"], ["Import defender", "vic"]]: var b := UI.button(q[0], func() -> void: pick_file(q[1]), 16); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(b)
			_opt("Attacker motion", [["", "Keep the current sequence"]] + cl, g.atk[0].clip if g.atk.size() == 1 else "", func(x: String) -> void: if x != "": g.atk = [{"f": 0, "clip": x, "t0": 0.0, "t1": Lib.clip(x).length(), "to": int(g.frames)}])
			_opt("Defender motion", [["", "Keep the current sequence"]] + cl, g.vic[0].clip if g.vic.size() == 1 else "", func(x: String) -> void: if x != "": g.vic = [{"f": 0, "clip": x, "t0": 0.0, "t1": Lib.clip(x).length(), "to": int(g.frames)}])
			_num("Length in frames", g, "frames", 20, 240, 1); _num("Let go at frame", g.release, "f", 5, 230, 1)
			for i in g.hits.size(): _num("Hit %d frame" % (i + 1), g.hits[i], "f", 1, 230, 1, func() -> void: line.marks = g.hits.map(func(h: Dictionary) -> float: return float(h.f))); _num("Hit %d damage" % (i + 1), g.hits[i], "damage", 0, 70, 1)
			if not m.has("range"): m.range = 1.3
			_num("Grab range", m, "range", .8, 2.4, .05)
			form.add_child(UI.label("Position of the defender at this frame", 16, UI.DIM))
			var key := {"x": 0.0, "y": 0.0, "z": 1.0, "yaw": 180.0, "pitch": 0.0, "roll": 0.0}; var now: Array = Battle.track(g.path, frame); for i in 6: key[key.keys()[i]] = now[i]
			for q: Array in [["Distance", "z", -2, 3, .02], ["Sideways", "x", -2, 2, .02], ["Height", "y", -1, 2.5, .02], ["Facing", "yaw", -180, 360, 1], ["Tilt", "pitch", -180, 360, 1], ["Roll", "roll", -180, 180, 1]]: _num(q[0], key, q[1], q[2], q[3], q[4], func() -> void: playing = false; _key(key))

## Adds or replaces a position key at the current frame of a throw.
func _key(k: Dictionary) -> void:
	var f := int(frame); var row := [f, k.x, k.y, k.z, k.yaw, k.pitch, k.roll]
	for i in g.path.size():
		if int(g.path[i][0]) == f: g.path[i] = row; return
		if int(g.path[i][0]) > f: g.path.insert(i, row); return
	g.path.append(row)

func _name() -> void:
	var r := HBoxContainer.new(); form.add_child(r); var l := UI.label("Name", 17); l.custom_minimum_size.x = 190; r.add_child(l); var e := LineEdit.new(); e.text = m.name; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.text_changed.connect(func(t: String) -> void: m.name = t; if is_throw(): g.name = t); r.add_child(e)

func _set_or_clear(k: String, x: String) -> void:
	if x == "": m.erase(k)
	else: m[k] = x
