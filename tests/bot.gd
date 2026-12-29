class_name TestBot extends RefCounted
## Plays the game through the same pad a person uses. Average skill: blocks some attacks, uses strings, launchers and throws.
var rng := RandomNumberGenerator.new()
var plan: Array = []; var wait := 0; var guard_t := 0; var used := {}; var skill := .5; var stuck := 0; var last := Vector3.ZERO; var side := 0
func _init(sd := 1, sk := .5) -> void: rng.seed = sd; skill = sk
func play(fm: ForceMode) -> void:
	var f := fm.player; var p := f.pad; var b := 0
	p.move = Vector2.ZERO; p.rel = "n"; p.crouch = false; p.guard = false; p.run = false
	if not f.alive() or not f.controllable: p.step(0); return
	if f.state in [Fighter.S.ATTACK]:
		if not f._ez.is_empty():      # easy combos: keep tapping the same button, now and then stopping short
			if f.frame == int(f.move.startup) + 1 and not f.hit_ids.is_empty() and rng.randf() < .85: b = f._ez[1]
		elif f.frame == int(f.move.startup) and rng.randf() < .8:
			for m: Dictionary in f.moves():
				if m.get("from", "") == f.move.id and rng.randf() < .7: b = m.cmd_btn; break
		p.step(b); return
	var t := f.target
	if t and not f.free_move:
		var d := f.dist(t)
		if t.state == Fighter.S.ATTACK and t.frame == 5 and d < 2.6 and rng.randf() < skill: guard_t = 26; if t.move.height == "low": p.crouch = true
		if guard_t > 0: guard_t -= 1; p.guard = true; p.crouch = t.state == Fighter.S.ATTACK and t.move.get("height", "") == "low"; p.step(0); return
		wait -= 1
		if t.state in [Fighter.S.GETUP] or t.invuln > 0: p.step(0); return
		if d > 1.55: p.rel = "f"; p.run = d > 3.5; p.step(0); return
		if wait <= 0 and not f.busy():
			var l := f.moves().filter(func(m: Dictionary) -> bool: return not m.has("from") and m.cmd_dir in ["n", "f", "b", "d", "df", "ss", "ws", "cd", "ff"] and (m.cmd_dir != "ground"))
			if t.airborne(): l = l.filter(func(m: Dictionary) -> bool: return m.cmd_dir == "n" and not m.has("grapple"))
			var m: Dictionary = l[rng.randi() % l.size()]; used[m.id] = true
			match m.cmd_dir:
				"f", "b": p.rel = m.cmd_dir
				"d": p.crouch = true; f.enter(Fighter.S.CROUCH)
				"df": p.crouch = true; p.rel = "f"; f.enter(Fighter.S.CROUCH)
				"ss": f.enter(Fighter.S.STEP); f.frame = 7
				"ws": f.rising = 10
				"cd": f.enter(Fighter.S.CROUCH_DASH)
				"ff": f.enter(Fighter.S.DASH)
			b = m.cmd_btn; wait = rng.randi_range(4, 26)
		p.step(b)
	else:
		# walk on along the stage
		var goal := _goal(fm)
		if f.hp < f.max_hp * .8:
			for q: Node3D in f.get_tree().get_nodes_in_group("pickups"):
				if q.global_position.distance_to(f.global_position) < 9.0 and fm.world.room_at(q.global_position) == fm.world.room_at(f.global_position) and _clear(f, q.global_position): goal = q.global_position
		var w := goal - f.global_position; w.y = 0; w = w.normalized()
		if f.global_position.distance_to(last) < .012: stuck += 1
		else: stuck = 0
		last = f.global_position
		if fm.frames % 40 == 0:      # something breakable in the way: hit it
			for c: Node3D in f.get_tree().get_nodes_in_group("breaks"): if c.near(f.global_position + w * .5, .3): f.heading = atan2(w.x, w.z); p.move = Vector2.ZERO; p.step(2); return
		if stuck > 20: side = 40; stuck = 0
		if side > 0: side -= 1; w = w.rotated(Vector3.UP, 1.3 if side % 80 > 20 else -1.3)
		var y := fm.cam.yaw; p.move = Vector2(w.dot(Vector3(-cos(y), 0, sin(y))), w.dot(Vector3(sin(y), 0, cos(y))))
		p.step(0)
func _goal(fm: ForceMode) -> Vector3:
	var p := fm.player.global_position; var q := Vector2(p.x, p.z); var path: Array = fm.def.path; var best := 1e9; var g := q
	for i in path.size() - 1:
		var a := Vector2(path[i][0], path[i][1]); var b := Vector2(path[i + 1][0], path[i + 1][1]); var c := Geometry2D.get_closest_point_to_segment(q, a, b)
		if c.distance_to(q) < best - .3: best = c.distance_to(q); g = c + (b - a).normalized() * 2.0; if c.distance_to(b) < 2.0 and i + 2 < path.size(): g = b + (Vector2(path[i + 2][0], path[i + 2][1]) - b).normalized() * 3.0
	return Vector3(g.x, 0, g.y)

func _clear(f: Fighter, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(f.global_position + Vector3(0, .6, 0), p + Vector3(0, .6, 0), 1); var s := (p - f.global_position).normalized().cross(Vector3.UP) * .4
	if not f.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): return false
	q.from += s; q.to += s; if not f.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): return false
	q.from -= s * 2; q.to -= s * 2; return f.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
