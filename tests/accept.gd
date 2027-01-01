extends Node
## Automatic acceptance tests.  godot --headless --fixed-fps 60 res://tests/accept.tscn
var bad := 0; var good := 0; var b: Battle; var a: Fighter; var v: Fighter
func check(ok: bool, t: String) -> void:
	if ok: good += 1
	else: bad += 1; print("  FAIL  ", t)
func arena(c: String, d := 1.5, e := "trooper") -> void:
	if b: b.clear()
	else: b = Battle.new(); add_child(b); b.paused = true
	a = b.spawn(c, Vector3.ZERO, 0, 0); v = b.spawn(e, Vector3(0, 0, d), 1, PI); b.player = a; a.target = v; v.target = a; a.free_move = false; v.free_move = false
	v.immortal = true; a.immortal = true; v.brain = null; v.max_hp = 9999; v.hp = 9999
func tick(n := 1) -> void:
	for i in n: a.pad.step(0) if a.pad.held == 0 else null; b.step(1.0 / 60.0)
func press(btn: int, rel := "n", crouch := false) -> void:
	a.pad.rel = rel; a.pad.crouch = crouch; a.pad.step(btn); b.step(1.0 / 60.0)
func dist_for(m: Dictionary) -> float: return 2.2 if m.cmd_dir in ["ff", "u"] else 1.25

func _ready() -> void:
	await get_tree().physics_frame
	var bodies := StaticBody3D.new(); add_child(bodies)
	print("1. Every move connects on its start-up frame")
	for c: String in Lib.chars:
		for m: Dictionary in Lib.move_list(c):
			if m.has("grapple") or m.has("parry"): continue
			arena(c, dist_for(m)); if m.cmd_dir == "ground": v.fall("death_d", 1.9); tick(3)
			a.start(m); var hit := -1; var at := [0.0]
			var cb := func(_x: Fighter, _y: Fighter, i: Dictionary) -> void: at[0] = a.frame
			b.hit_landed.connect(cb)
			for i in MoveDef.total(m) + 40:
				tick()
				if at[0] > 0: hit = int(at[0]); break
			b.hit_landed.disconnect(cb)
			check(hit >= int(m.startup) and hit < int(m.startup) + int(m.active), "%s %s (%s) hit frame %d, expected %d" % [c, m.name, m.input, hit, m.startup])
	print("1b. Easy combos: tapping one button lands the whole string")
	for c: String in Lib.chars:
		for k: String in Lib.chars[c].get("easy", {}):
			var l: Array = Lib.chars[c].easy[k]; arena(c, 1.3); a.easy = true; var btn := 1 << (int(k[1]) - 1); var got: Array = []; var gap := [0]; var last := [-1]; var dmg := [0]
			var cb := func(_x: Fighter, _y: Fighter, i: Dictionary) -> void: got.append(i.move.id); dmg[0] += int(i.damage)
			b.hit_landed.connect(cb)
			if k[0] in ["d", "x"]: for i in 3: press(0, "f" if k[0] == "x" else "n", true)
			for i in 420:
				var rel := "n" if not got.is_empty() else ("f" if k[0] in ["f", "x"] else ("b" if k[0] == "b" else "n"))
				if k[0] == "b" and got.is_empty() and i > 0 and a.state != Fighter.S.ATTACK: rel = "b"
				a.pad.hard = k[0] == "h"; press(btn if i % 6 < 3 else 0, rel, k[0] in ["d", "x"] and got.is_empty())
				if a.state == Fighter.S.ATTACK: last[0] = i
				elif i - int(last[0]) > 6 and not got.is_empty(): break
				if got.size() >= l.size(): break
			b.hit_landed.disconnect(cb); a.easy = false
			check(got == l, "%s %s wanted %s got %s" % [c, k, l, got])
			if "v" in OS.get_cmdline_user_args(): print("   ", c, " ", k, " ", l.size(), " hits  damage ", dmg[0])
	print("1c. Chain throws, and the side-view stick in one on one")
	for c: String in Lib.chars:
		for m: Dictionary in Lib.move_list(c):
			if not m.has("chain"): continue
			arena(c, 1.0); b.start_grapple(a, v, m.grapple, m.chain); var seen := []
			for i in 420:
				if b.grapples.size() and not b.grapples[0].g.id in seen: seen.append(b.grapples[0].g.id)
				press(5 if i % 14 < 3 and seen.size() <= m.chain.size() else 0)
			check(seen == [m.grapple] + m.chain, "%s %s chained %s" % [c, m.name, seen])
	for sd: float in [1.0, -1.0]:
		arena("mambo", 1.5); b.versus = true; var cm := ForceCamera.new(); add_child(cm); cm.battle = b; b.cam = cm; cm.versus = true; a.global_position = Vector3(sd * .8, 0, 0); v.global_position = Vector3(-sd * .8, 0, 0); a.heading = -sd * PI / 2
		var pi := PlayerInput.new(); var tp := TouchPad.new(); pi.battle = b; pi.touch = tp; cm.yaw = 0; tp.stick = Vector2(sd * .7, -.7); pi.poll(a); check(a.pad.rel == "f" and a.pad.crouch, "diagonal down + towards from side %s gives %s" % [sd, a.pad.dir_name()])
		tp.stick = Vector2(-sd, 0); pi.poll(a); check(a.pad.rel == "b" and not a.pad.crouch, "away from side %s" % sd); tp.free(); b.versus = false; b.cam = null; cm.queue_free()
	print("1d. Everyone has a voice")
	for c: String in Lib.chars:
		for k: String in ["intro", "win", "win2", "big"]: check(ResourceLoader.exists("res://assets/voice/%s_%s.mp3" % [c, k]), "%s has no line %s" % [c, k])
	for st: String in Lib.stages:
		for e: Dictionary in Lib.stages[st].get("encounters", []):
			if e.get("boss", false): check(ResourceLoader.exists("res://assets/voice/boss_%s.mp3" % e.waves[0][0]), "boss %s has no line" % e.waves[0][0])
	print("2. Commands reach the right move through the controls")
	for c: String in Lib.chars:
		for m: Dictionary in Lib.move_list(c):
			if m.has("from"): continue
			arena(c, 1.4); if m.cmd_dir == "ground": v.fall("death_d", 1.9); v.data = v.data.duplicate(); v.data.down_time = 999; tick(3)
			match m.cmd_dir:
				"n", "ground": press(m.cmd_btn)
				"f", "b": press(m.cmd_btn, m.cmd_dir)
				"d": press(0, "n", true); press(0, "n", true); press(m.cmd_btn, "n", true)
				"df", "db": press(0, "n", true); press(0, m.cmd_dir[1], true); press(m.cmd_btn, m.cmd_dir[1], true)
				"ws": for i in 4: press(0, "n", true)
				"ff": press(0, "f"); press(0, "f"); press(0); press(0); press(0, "f"); press(0, "f")
				"cd": press(0, "f"); press(0, "f"); press(0, "n", true)
				"ss": for i in 9: press(0, "l")
				"u": a.pad.jump = true; for i in 8: press(0)
			if m.cmd_dir == "ws": press(0); press(m.cmd_btn)
			elif m.cmd_dir in ["ff", "cd", "ss", "u"]: press(m.cmd_btn, "f" if m.cmd_dir == "ff" else "n", m.cmd_dir == "cd")
			var got := ""
			for i in 6:
				if a.state in [Fighter.S.ATTACK, Fighter.S.GRAB, Fighter.S.GRAPPLE]: got = a.move.get("id", "x"); break
				a.pad.step(a.pad.held); b.step(1.0 / 60.0)
			check(got == m.id, "%s %s (%s) gave '%s'" % [c, m.name, m.input, got])
	print("3. Combo challenges really combo")
	for c: String in Lib.chars:
		for q: Dictionary in Lib.combos[c]:
			arena(c, 1.35); var ids: Array = q.steps; a.start(Lib.find_move(c, ids[0])); var i := 0; var best := 0; var dropped := false
			for t in 420:
				tick(); best = maxi(best, v.combo)
				if i + 1 < ids.size():
					var n: Dictionary = Lib.find_move(c, ids[i + 1])
					if n.has("from") and a.state == Fighter.S.ATTACK and a.move.id == n.from: a.next_move = n
					elif a.state == Fighter.S.ATTACK and a.move.id == n.id: i += 1
					elif not n.has("from") and not a.busy(): a.start(n); i += 1
				if v.state in [Fighter.S.DOWN, Fighter.S.STAND] and i + 1 >= ids.size() and not a.busy(): break
			check(best >= ids.size(), "%s '%s' landed %d of %d hits" % [c, q.name, best, ids.size()])
	print("4. Throws hold together, do damage and let go")
	for c: String in Lib.chars.keys() + ["heavy", "drakus"]:
		for m: Dictionary in Lib.move_list(c):
			if not m.has("grapple"): continue
			arena(c, 1.1); a.start(m); var held := false; var far := 0.0; var hp := v.hp
			for t in 260:
				tick()
				if a.state == Fighter.S.GRAPPLE and v.state == Fighter.S.HELD: held = true; far = maxf(far, a.dist(v))
			check(held and v.hp < hp and far < 2.6 and a.state == Fighter.S.STAND and not v.state in [Fighter.S.HELD] and absf(v.air_y) < .01, "%s %s held %s dmg %d gap %.2f %s %s" % [c, m.name, held, hp - v.hp, far, a.state, v.state])
	print("5. Defence rules")
	var jab := Lib.find_move("mambo", "jab"); var low := Lib.find_move("mambo", "sweep3"); var mid := Lib.find_move("mambo", "gate")
	for q: Array in [[jab, true, false, false], [mid, true, false, true], [low, false, true, true], [low, true, true, false], [mid, false, true, false], [mid, true, true, true], [jab, false, true, false]]:
		arena("mambo", 1.2); v.guard_low = q[1]; v.state = Fighter.S.GUARD if q[2] else (Fighter.S.CROUCH if q[1] else Fighter.S.STAND); v.pad.crouch = q[1]; v.pad.guard = q[2]; var hp := v.hp
		a.start(q[0])
		for t in 40: v.pad.crouch = q[1]; v.pad.guard = q[2]; tick()
		check((v.hp < hp) == q[3], "%s against %s%s should %s" % [q[0].name, "duck" if q[1] else "stand", " guard" if q[2] else "", "hit" if q[3] else "fail"])
	arena("mambo", 1.5); v.step_dir = 1; v.enter(Fighter.S.STEP); var hp0 := v.hp; a.start(Lib.find_move("mambo", "mae_r")); tick(45); check(v.hp == hp0, "Sidestep avoids a straight kick")
	arena("mambo", 1.3, "mambo"); b.player = v; var p2 := Lib.find_move("mambo", "counter"); v.immortal = true; v.start(p2); a.start(Lib.find_move("mambo", "rev")); var hpa := a.hp; tick(90); check(a.hp < hpa, "Reversal stance throws the attacker")
	arena("mambo", 1.3); b.player = v; v.parry_t = 0; v.pad.guard = true
	for t in 60: if t == 8: a.start(jab)
	arena("mambo", 1.25); v.start(Lib.find_move("trainee", "k3")); a.start(jab); var c_hit := [false]; b.hit_landed.connect(func(_x: Fighter, _y: Fighter, i: Dictionary) -> void: c_hit[0] = c_hit[0] or i.get("counter", false), CONNECT_ONE_SHOT); tick(14); check(c_hit[0], "Hitting someone mid-attack is a counter hit")
	print("5b. Guard works for the player: from every side, high and low, and out of dashes and sidesteps")
	for h: Dictionary in [jab, mid, low]:
		for side_: float in [0.0, PI / 2, PI, -PI / 2]:
			arena("mambo", 1.2); b.player = v; v.easy = true; v.immortal = true; var other := b.spawn("trooper", v.global_position + Vector3(0, 0, 3.0), 0); v.target = other; v.heading = side_; var hp2 := v.hp
			for t in 8: v.pad.guard = true; tick()
			v.heading = side_; a.start(h)
			for t in 40: v.pad.guard = true; tick()
			check(v.hp == hp2, "guard against %s, facing %d degrees off" % [h.name, rad_to_deg(side_)])
	for st: int in [Fighter.S.STAND, Fighter.S.DASH, Fighter.S.BACKDASH, Fighter.S.STEP, Fighter.S.CROUCH_DASH, Fighter.S.CROUCH]:
		arena("mambo", 1.4); b.player = a; a.easy = true; a.enter(st); tick(5); a.pad.guard = true; tick(3); check(a.state == Fighter.S.GUARD, "guard out of state %s gives %s" % [Fighter.S.keys()[st], Fighter.S.keys()[a.state]])
	arena("mambo", 1.4); b.player = a; a.free_move = true; a.pad.guard = true; b.step(1.0 / 60.0); check(a.state in [Fighter.S.GUARD, Fighter.S.STAND], "guard with nobody near")
	print("5c. The eight phone buttons")
	for c: String in Lib.chars:
		var dm := []
		for q: Array in [["1", "n1"], ["2", "n2"], ["5", "h2"], ["3", "n3"], ["4", "n4"], ["6", "h4"]]:
			arena(c, 1.3); b.player = a; a.easy = true; var pi3 := PlayerInput.new(); pi3.battle = b; var tp3 := TouchPad.new(); pi3.touch = tp3; tp3._held[0] = q[0]; var got := ""
			for t in 8:
				pi3.poll(a); b.step(1.0 / 60.0)
				if a.move.has("id"): got = a.move.id
			var want: String = Lib.chars[c].easy[q[1]][0]; check(got == want, "%s button %s gave %s, wanted %s" % [c, q[0], got, want]); dm.append(int(Lib.find_move(c, want).damage)); tp3.free()
		check(dm[0] < dm[1] and dm[1] < dm[2] and dm[3] < dm[4] and dm[4] < dm[5], "%s light, medium, hard damage goes up: %s" % [c, dm])
	arena("mambo", 1.3); b.player = a; a.easy = true; var pq := PlayerInput.new(); pq.battle = b; var tq := TouchPad.new(); pq.touch = tq; tq.size = Vector2(1280, 720); add_child(tq); tq._layout(); var quick := ""
	for down_: bool in [true, false]: var te := InputEventScreenTouch.new(); te.index = 1; te.pressed = down_; te.position = tq.btns["5"][0]; tq._input(te)
	for t in 8:
		pq.poll(a); b.step(1.0 / 60.0)
		if a.move.has("id"): quick = a.move.id
	check(quick == Lib.chars.mambo.easy.h2[0], "a tap shorter than a frame gave '%s'" % quick); tq.queue_free()
	print("5d. Pushed into a crate: it breaks and hurts")
	arena("mambo", 1.3); v.immortal = false; var box := Breakable.make("crate", Vector3(0, 0, 2.6), 0.0, 0.0); add_child(box); var hpb := v.hp; v.launch(2.5, Vector3(0, 0, 6)); tick(30); check(not is_instance_valid(box) or box.broken, "crate broke"); check(v.hp <= hpb - 10, "and it hurt")
	print("6. Same inputs give the same fight")
	var sums := []
	for r in 2:
		seed(5); arena("rhee", 1.6); var s := ""
		for t in 400: press([0, 0, 1, 2, 0, 8, 0, 4][(t / 7) % 8], ["n", "f", "n", "b"][(t / 23) % 4]); s += "%.4f,%.4f,%d;" % [a.global_position.z, v.global_position.z, v.hp]
		sums.append(s.md5_text())
	check(sums[0] == sums[1], "Fight is repeatable")
	print("7a. Keyboard reaches the fight")
	arena("mambo", 1.3); var pi := PlayerInput.new(); pi.battle = b
	for q: Array in [["1", "jab"], ["4", "round"], ["grab", "throw1"]]:
		arena("mambo", 1.3); pi.battle = b; var e := InputEventKey.new(); e.physical_keycode = Game.keys[q[0]]; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events(); var got := ""
		for t in 8:
			pi.poll(a); b.step(1.0 / 60.0)
			if a.move.has("id"): got = a.move.id
		var e2: InputEventKey = e.duplicate(); e2.pressed = false; Input.parse_input_event(e2); Input.flush_buffered_events(); check(got == q[1], "Key for %s gave '%s'" % [q[0], got])
	print("7. New motion: import, assign, save, appears in training")
	var files := Array(OS.get_cmdline_user_args()).filter(func(x: String) -> bool: return x.begins_with("motion="))
	for fp: String in files:
		var path := fp.substr(7); var ed := MoveEditor.new(); ed.ui = Control.new(); add_child(ed.ui); add_child(ed); ed.start("mambo"); ed.new_move(); var before := Lib.move_list("mambo").size()
		ed._got(FileAccess.get_file_as_bytes(path), path.get_file()); check(ed.raw != null, "Read " + path.get_file() + " " + MotionImport.last_error)
		if ed.raw == null: continue
		ed.m.name = "Test " + path.get_file(); ed.m.input = "db+3+4" if path.ends_with("bvh") else "db+1+4"; ed.m.merge({"cmd_dir": "db"}, true); ed.m.cmd_btn = 12 if path.ends_with("bvh") else 9
		check(ed.save(), "Save: " + ed.status.text); var mid_: String = ed.m.id; print("     ", path.get_file(), " limb ", ed.m.limb, " reach ", ed.m.reach, " hit at ", ed.m.clip_hit)
		Lib.reload(); check(Lib.move_list("mambo").size() == before + 1 and Lib.clips.has(ed.m.clip), "Still there after a restart")
		var tr := Training.new(); tr.ui = Control.new(); tr.hud = Hud.new(); add_child(tr.ui); tr.ui.add_child(tr.hud); add_child(tr); tr.start("mambo"); await get_tree().process_frame
		check(tr.list.find_children("*", "MoveRow", true, false).any(func(r: MoveRow) -> bool: return r.m.id == mid_), "New move is listed in training"); tr.queue_free(); ed.queue_free()
		arena("mambo", 1.2); a.start(Lib.find_move("mambo", mid_)); var hp1 := v.hp; tick(80); check(v.hp < hp1, "New move hits an opponent"); Lib.delete_user_move("mambo", mid_)
	print("PASSED %d   FAILED %d" % [good, bad]); get_tree().quit(1 if bad else 0)
