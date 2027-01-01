class_name Battle extends Node3D
## Runs every fighter in lock-step at 60 Hz: attacks, blocks, counters, juggles, throws, crowd control and score.

signal hit_landed(att: Fighter, vic: Fighter, info: Dictionary)
signal knocked_out(f: Fighter, by: Fighter)
signal broke(thing: Node3D, by_body: bool)
signal message(text: String, kind: String)

var fighters: Array[Fighter] = []
var player: Fighter
var cam: ForceCamera
var fx: Effects
var grapples: Array = []        # running throws
var score := 0
var clock := 0
var paused := false
var time_scale_frames := 0      # slow motion after a big finish
var show_boxes := false
var max_attackers := 2          # how many enemies may attack at once
var tokens: Array[Fighter] = []
var versus := false              # one on one: both sides hit equally hard, no score rules
var stats := {"hits": 0, "max_combo": 0, "throws": 0, "counters": 0, "kos": 0, "damage": 0}
var _slow := 0
var ground: Callable             # floor height at a position, set by the stage
var keep: Callable               # brings a body back inside the walls, set by the stage
var route: Callable              # next doorway on the way from one place to another, set by the stage
func lift(p: Vector3) -> float: return ground.call(p) if ground.is_valid() else 0.0
func way(f: Fighter) -> Vector3: return route.call(f.global_position, f.target.global_position) if route.is_valid() else f.target.global_position

## A body flying, or shoved, into something breakable goes straight through it.
func crash(f: Fighter) -> void:
	for c: Node3D in get_tree().get_nodes_in_group("breaks"):
		if c.broken or not c.near(f.global_position, f.radius + .22): continue
		var walk := f.state in [Fighter.S.WALK, Fighter.S.RUN, Fighter.S.DASH]
		if walk and not ("is_open" in c and c.is_open): continue      # walking only breaks the window of a cleared room
		var d := f.fwd() if walk else f.flat(f.vel).normalized(); smash(c, d, true)
		if walk: continue
		if c is StageBuilder.Pane: f.vel = d * maxf(6.5, f.flat(f.vel).length()) + Vector3(0, maxf(f.vel.y, 2.6), 0)      # carried on into the next room
		if f.team != 0: score += 300; message.emit("CRASH", "info")
		if not f.alive(): continue
		_damage(f, f, 10 if f.team != 0 else 4, {}); f.rig.set_flash(Color(1, .8, .5, 0))
		if not f.alive(): var by := player if f != player and player else f; _ko(by, f, d, true)
		elif f.state == Fighter.S.HITSTUN: f.juggle = 2; f.launch(2.8, d * 3.4)

func smash(c: Node3D, d: Vector3, by_body := false) -> void:
	var p: Vector3 = c.middle(); Sfx.play(c.noise(), p); fx.shatter(p, c.spread(), c.bits(), d); dust(Vector3(p.x, .2, p.z)); if cam: cam.shake(.05)
	c.smash(); broke.emit(c, by_body)

func _ready() -> void:
	fx = Effects.new(); add_child(fx)

func spawn(fid: String, pos: Vector3, team: int, yaw := 0.0, tint := Color.WHITE) -> Fighter:
	var f := Fighter.new(); add_child(f); f.setup(fid, self, team, tint)
	f.global_position = pos; f.heading = yaw; fighters.append(f)
	f.post_tick(0)
	return f

func remove(f: Fighter) -> void:
	fighters.erase(f); tokens.erase(f)
	for o in fighters:
		if o.target == f: o.target = null
	f.queue_free()

func clear() -> void:
	grapples.clear(); tokens.clear()
	for f: Fighter in fighters.duplicate(): remove(f)
	player = null

func enemies_of(f: Fighter) -> Array[Fighter]:
	var out: Array[Fighter] = []
	for o in fighters:
		if o.team != f.team and o.alive(): out.append(o)
	return out

func _physics_process(dt: float) -> void:
	if paused: return
	if time_scale_frames > 0:
		time_scale_frames -= 1; _slow += 1
		if _slow % 3 != 0:
			if cam: cam.step(dt)
			return
	step(1.0 / 60.0)
	if cam: cam.step(dt)

func step(dt: float) -> void:
	clock += 1
	_targets()
	for f: Fighter in fighters.duplicate():
		if f.brain and f.controllable: f.brain.think()
	for f in fighters: f.tick(dt)
	_run_grapples(dt)
	_push_apart()
	for f in fighters: f.post_tick(dt)
	if show_boxes: fx.draw_boxes(self)

# ------------------------------------------------------------------ targeting
func _targets() -> void:
	for f in fighters:
		if f.state in [Fighter.S.GRAPPLE, Fighter.S.HELD]: continue
		if f.target and (not is_instance_valid(f.target) or not f.target.alive()):
			f.target = null
		if f.target == null: f.target = nearest(f)
		if f == player:
			var near := f.target != null and f.dist(f.target) < 11.0
			if f.free_move == near:
				f.free_move = not near

func nearest(f: Fighter, from := Vector3.INF) -> Fighter:
	var best: Fighter = null; var bd := 1e9
	for o in enemies_of(f):
		var d := o.global_position.distance_to(f.global_position if from == Vector3.INF else from)
		# prefer standing enemies that are roughly in front
		if o.state == Fighter.S.DOWN: d += 1.2
		var a := absf(angle_difference(f.heading, atan2(o.global_position.x - f.global_position.x, o.global_position.z - f.global_position.z)))
		d += a * .5
		if d < bd: bd = d; best = o
	return best

## The enemy whose blow will reach f soonest.
func threat(f: Fighter) -> Fighter:
	var best: Fighter = null; var bt := 99
	for o in enemies_of(f):
		if o.state != Fighter.S.ATTACK or o.dist(f) > 3.2: continue
		var left := int(o.move.startup) + int(o.move.active) - o.frame
		if left >= 0 and left < bt: bt = left; best = o
	return best

func switch_target(f: Fighter, dir := 1) -> void:
	var l := enemies_of(f).filter(func(o: Fighter) -> bool: return f.dist(o) < 12.0)
	if l.size() < 2: return
	l.sort_custom(func(a: Fighter, b: Fighter) -> bool: return _ang(f, a) < _ang(f, b))
	f.target = l[posmod(l.find(f.target) + dir, l.size())]
	Sfx.play("ui_move")

func _ang(f: Fighter, o: Fighter) -> float:
	return fposmod(atan2(o.global_position.x - f.global_position.x, o.global_position.z - f.global_position.z), TAU)

## Attack someone else in the crowd by pointing the stick at them.
func redirect(f: Fighter) -> void:
	if f != player or f.pad.move.length() < .5 or f.target == null: return
	var w := stick_to_world(f.pad.move).normalized()
	var cur := f.flat(f.target.global_position - f.global_position).normalized()
	if w.dot(cur) > .35: return
	for o in enemies_of(f):
		var d := f.flat(o.global_position - f.global_position)
		if o != f.target and d.length() < 2.4 and d.normalized().dot(w) > .75:
			f.target = o; f.face(o.global_position); f.pad.rel = "n"; return

func stick_to_world(m: Vector2) -> Vector3:
	if cam == null: return Vector3(m.x, 0, -m.y)
	var y := cam.yaw
	return Vector3(sin(y), 0, cos(y)) * m.y + Vector3(-cos(y), 0, sin(y)) * m.x

# ------------------------------------------------------------------ hits
func strike(a: Fighter) -> void:
	var m := a.move
	for v: Fighter in fighters.duplicate():
		if v == a or a.hit_ids.has(v) or not v.targetable(): continue
		if v.team == a.team and v != a.target: continue
		var d := v.flat(v.global_position - a.global_position)
		var z := d.dot(a.fwd()); var x := absf(d.dot(a.side()))
		var wide: float = m.width
		if z < -.1 or z > float(m.reach) + v.radius or x > wide + v.radius * .75: continue
		var h: String = m.height
		if v.airborne():
			var top := v.air_y + 1.1
			if h == "low" and v.air_y > .7: continue
			if v.air_y > float(m.box_y) + .75: continue
			if top < .2: continue
		elif v.state == Fighter.S.DOWN:
			if not (h == "low" or m.get("ground", false)): continue
		else:
			if h == "high" and v.crouching(): continue
			if h == "low" and v.state == Fighter.S.JUMP: continue
			if v.state == Fighter.S.ATTACK and v.move.has("evade"):
				var e: Array = v.move.evade
				if e[0] == h and v.frame >= int(e[1]) and v.frame <= int(e[2]): continue
		a.hit_ids[v] = true
		_resolve(a, v, m)

func _resolve(a: Fighter, v: Fighter, m: Dictionary) -> void:
	var away := v.flat(v.global_position - a.global_position).normalized()
	var facing := v.fwd().dot(-away)
	var h: String = m.height
	var point := v.global_position + Vector3(0, clampf(float(m.box_y), .25, 1.6) + v.air_y * .6, 0) - away * v.radius
	var rest := MoveDef.total(m) - a.frame            # what is left of the attacker's move
	# reversal stances catch the limb and answer with a throw
	if v.state == Fighter.S.ATTACK and v.move.has("parry") and v.frame >= int(v.move.parry[0]) and v.frame <= int(v.move.parry[1]) and facing > .2 and a.air_y < .3:
		message.emit("REVERSAL", "counter"); stats.counters += int(v == player); Sfx.play("parry", point); fx.spark(point, "parry")
		v.target = a; v.face(a.global_position); start_grapple(v, a, v.move.parry[2]); return
	var held := v == player and v.pad.guard and v.controllable and not v.busy()      # holding Guard always counts, also on the frame between two states
	var guarding := held or v.state in [Fighter.S.GUARD, Fighter.S.BLOCKSTUN]
	var sure := v == player and v.easy and guarding                    # easy combos on: one Guard button stops high, low and hits from any side
	if not guarding and v.brain and not v.busy(): guarding = v.brain.wants_block(a, m)
	if guarding and (facing > .1 or sure) and not m.get("unblockable", false):
		var low_ok := (h == "low") == v.guard_low if h in ["low", "overhead", "mid"] else true
		if v.brain and v.state != Fighter.S.GUARD and v.state != Fighter.S.BLOCKSTUN: v.guard_low = h == "low"; low_ok = true
		if sure: v.guard_low = h == "low"; low_ok = true
		if h == "high" and v.guard_low: return
		if low_ok:
			if v.parry_t > 0 and v == player:         # last-moment guard: parry
				message.emit("PARRY", "counter"); stats.counters += 1; Sfx.play("parry", point); fx.spark(point, "parry")
				a.enter(Fighter.S.HITSTUN); a.stun = 34; a.once(a.an("hit_mid"), 0, .05); a.hitstop = 10; v.hitstop = 6; v.enter(Fighter.S.STAND, .05)
				if cam: cam.shake(.03)
				return
			v.state = Fighter.S.BLOCKSTUN; v.frame = 0; v.move = {}; v.stun = maxi(6, rest + int(m.on_block))
			v.once(v.an("guard_low") if v.guard_low else v.an("guard"), v.data.get("guard_t", .42), .04)
			v.face(a.global_position, 60); v.vel += away * float(m.push) * 5.0
			a.vel -= away * .6; a.hitstop = 5; v.hitstop = 5
			Sfx.play("block", point); fx.spark(point, "block")
			hit_landed.emit(a, v, {"blocked": true, "damage": 0, "adv": int(m.on_block), "move": m}); return
	# clean hit
	var counter := v.state in [Fighter.S.ATTACK, Fighter.S.GRAB] and v.frame <= int(v.move.get("startup", 12)) + 3 or a.charge
	var in_air := v.airborne()
	var dmg := float(m.damage) * float(a.data.get("power", 1.0))
	if a.charge: a.charge = false; dmg *= 1.5
	elif counter: dmg *= 1.2
	if in_air: dmg *= maxf(.3, .8 - .1 * v.juggle)
	if v.state == Fighter.S.DOWN: dmg *= .6
	if versus: dmg *= versus_scale(a)
	elif a.team != 0 and v == player: dmg *= Game.difficulty_damage()
	var hurt := maxi(1, roundi(dmg))
	if v.armored() and hurt < v.hp:
		_damage(a, v, hurt / 2, m); Sfx.play("hit_heavy", point); fx.spark(point, "block"); a.hitstop = 6; v.hitstop = 3; return
	var first := v.state != Fighter.S.HITSTUN and not in_air and v.state != Fighter.S.DOWN
	if first: v.combo = 0; v.combo_dmg = 0
	v.combo += 1; v.combo_dmg += hurt
	_damage(a, v, hurt, m)
	var res: String = m.result
	if counter and m.has("counter"): res = m.counter
	if counter and first and a == player and not v.brain == null: message.emit("COUNTER", "counter")
	var heavy: bool = m.fx == "heavy" or res in ["launch", "knock", "slam"]
	var stop := (11 if heavy else 7) + (4 if counter else 0)
	a.hitstop = stop; v.hitstop = stop + 1
	Sfx.play(m.sfx if Sfx.bank.has(m.sfx) else (("kick" if m.category == "kick" else "hit") + ("_heavy" if heavy else "")) , point); fx.spark(point, "counter" if counter else (m.fx if not m.fx in ["light", "heavy"] else ("heavy" if heavy else "light")), away)
	if v.alive(): v.voice("hurt", .7 if heavy else .22)
	if cam: cam.shake(float(m.shake) + (.03 if counter else 0.0))
	v.rig.set_flash(Color(1, .8, .5, .14)); get_tree().create_timer(.05).timeout.connect(func() -> void: if is_instance_valid(v): v.rig.set_flash(Color(0, 0, 0, 0)))
	var info := {"blocked": false, "damage": hurt, "counter": counter, "combo": v.combo, "total": v.combo_dmg, "adv": int(m.on_hit), "move": m, "juggle": in_air, "result": res}
	hit_landed.emit(a, v, info); v.last_hit = info
	if a == player: stats.hits += 1; stats.max_combo = maxi(stats.max_combo, v.combo); stats.damage += hurt; score += int(m.damage) * 10
	elif a.team == v.team and a.team != 0: score += 100
	if not v.alive(): _ko(a, v, away, heavy or in_air); return
	v.face(a.global_position, 25) if not in_air else null
	if v.data.get("heavy", false) and res in ["launch", "knock"] and not counter and v.hp > v.max_hp * .5 and not m.get("big", false): res = "crumple"
	var L: Array = m.launch
	match res:
		_ when in_air:
			v.juggle += 1
			var up := 3.6 - v.juggle * .42
			if res in ["knock", "slam"]: up = 1.6
			var out := (1.5 if res != "knock" else 6.5)
			if v.juggle > 6: up = .5; out = 3.0
			v.launch(maxf(.4, up), away * out)
			if res == "slam": v.vel.y = -9.0; v.air_bounce = true
		"launch": v.juggle = 0; v.launch(float(L[0]), away * float(L[1]))
		"knock": v.juggle = 1; v.launch(3.4, away * 7.0)
		"slam": v.juggle = 1; v.launch(4.2, away * 1.0)
		"sweep": v.fall("death_c", .1, 1.6); v.vel = away * 1.0
		"crumple": v.enter(Fighter.S.DIZZY); v.stun = 46; v.once("death_a", .55, .1); v.stun = 50
		"spin": v.enter(Fighter.S.DIZZY); v.stun = 44
		_:
			if v.state == Fighter.S.DOWN: v.frame = 0; return
			v.enter(Fighter.S.HITSTUN); v.stun = maxi(8, rest + int(m.on_hit) + (6 if counter else 0))
			v.once(v.an("hit_high") if h == "high" or float(m.box_y) > 1.25 else v.an("hit_mid"), 0.0, .03)
			v.vel += away * float(m.push) * 7.0
	a.vel -= away * .3

## One on one: difficulty shifts how hard each side hits.
func versus_scale(a: Fighter) -> float: return .72 * ([1.0, .82, .68] if a == player else [.72, 1.1, 1.45])[int(Game.settings.difficulty)]

func _damage(a: Fighter, v: Fighter, n: int, _m: Dictionary) -> void:
	if not v.immortal: v.hp = maxf(0.0, v.hp - n)
	elif v.hp - n > 1: v.hp -= n
	v.hurt.emit(n)

func _ko(a: Fighter, v: Fighter, away: Vector3, big: bool) -> void:
	v.die(away, big); tokens.erase(v)
	if a == player: stats.kos += 1
	Sfx.play("ko", v.global_position)
	knocked_out.emit(v, a)

func combo_over(v: Fighter) -> void: v.juggle = 0

func landed(v: Fighter) -> void:
	Sfx.play("fall", v.global_position); dust(v.global_position)
	if v.air_bounce and v.juggle < 5:
		v.air_bounce = false; v.vel.y = 4.6; v.vel.x *= .4; v.vel.z *= .4; v.air_y = .06; if cam: cam.shake(.06); return
	v.vel *= .35; v.fall("death_b", .62, 1.35)

func wall_hit(v: Fighter, n: Vector3) -> void:
	if v.vel.dot(n) > -1.5: return
	v.vel = n * 1.2; v.vel.y = 2.4; Sfx.play("wall", v.global_position); dust(v.global_position + Vector3(0, 1.0, 0)); if cam: cam.shake(.07)
	if v.juggle < 4: v.juggle += 1
	if v.alive(): v.hp = maxf(1.0, v.hp - 5)

func dust(p: Vector3) -> void: fx.dust(p)

func _push_apart() -> void:
	for i in fighters.size():
		var a := fighters[i]
		if a.state in [Fighter.S.GRAPPLE, Fighter.S.HELD, Fighter.S.KO]: continue
		for j in range(i + 1, fighters.size()):
			var b := fighters[j]
			if b.state in [Fighter.S.GRAPPLE, Fighter.S.HELD, Fighter.S.KO]: continue
			if a.state == Fighter.S.DOWN or b.state == Fighter.S.DOWN or absf(a.air_y - b.air_y) > 1.0: continue
			var d := a.flat(b.global_position - a.global_position); var r := a.radius + b.radius + .06
			var l := d.length()
			if l < r and l > .001:
				var p := d / l * (r - l) * .5
				a.move_and_collide(-p); b.move_and_collide(p)

# ------------------------------------------------------------------ throws
func try_grapple(a: Fighter, m: Dictionary) -> bool:
	var v := a.target
	if v == null or not v.targetable() or v.airborne() or v.state in [Fighter.S.DOWN, Fighter.S.GETUP, Fighter.S.JUMP, Fighter.S.KO]: return false
	var d := v.flat(v.global_position - a.global_position)
	if d.length() > float(m.get("range", 1.3)) + v.radius or d.normalized().dot(a.fwd()) < .5: return false
	if v.crouching() and not m.get("catch_low", false): return false
	if v.data.get("no_throw", false):
		_break(a, v); return true
	# throw breaks: the player has a moment to press a punch; the AI breaks by skill
	if v.brain:
		if not v.state in [Fighter.S.HITSTUN, Fighter.S.DIZZY] and randf() < float(v.data.get("break", 0.05)): _break(a, v); return true
	elif v.pad.held & 3 and v.pad.tick - v.pad._press_t < 14: _break(a, v); return true
	start_grapple(a, v, m.grapple, m.get("chain", []))
	return true

func _break(a: Fighter, v: Fighter) -> void:
	message.emit("THROW BREAK", "info")
	var d := v.flat(v.global_position - a.global_position).normalized()
	for p: Array in [[a, -d], [v, d]]:
		var f: Fighter = p[0]; f.enter(Fighter.S.HITSTUN); f.stun = 18; f.once("tm_palms", .3, .05); f.vel = p[1] * 5.0
	Sfx.play("block", a.global_position); fx.spark(a.global_position + Vector3(0, 1.2, 0) + d * .5, "block")

func start_grapple(a: Fighter, v: Fighter, gid: String, chain := []) -> void:
	var g: Dictionary = Lib.grapples.get(gid, {})
	if g.is_empty(): push_error("No grapple " + gid); return
	a.face(v.global_position)
	var yaw := a.heading
	# throw towards open space: turn the pair if a wall is in the way
	var need: float = g.get("space", 2.0)
	for k: float in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0, 135.0, -135.0, 180.0]:
		var y := yaw + deg_to_rad(k)
		if _clear(a.global_position, Vector3(sin(y), 0, cos(y)), need) and _clear(a.global_position, -Vector3(sin(y), 0, cos(y)), float(g.get("space_back", 0.0))): yaw = y; break
	a.enter(Fighter.S.GRAPPLE); v.enter(Fighter.S.HELD); a.hitstop = 0; v.hitstop = 0; v.combo = 0; v.combo_dmg = 0; a.air_y = 0; v.air_y = 0
	a.target = v
	grapples.append({"g": g, "a": a, "v": v, "f": 0, "yaw": yaw, "yaw0": a.heading, "pos": a.global_position, "vyaw": v.heading, "vpos": v.global_position, "done": {}, "chain": chain, "want": false, "soft": 8.0})
	if a == player: stats.throws += 1
	if cam and (a == player or v == player) and g.has("cam"): cam.cinematic(a, g.cam, int(g.frames))
	Sfx.play("grab", a.global_position)

func _clear(p: Vector3, d: Vector3, l: float) -> bool:
	if l <= 0: return true
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, .9, 0), p + Vector3(0, .9, 0) + d * l, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

static func track(keys: Array, f: float) -> Array:
	## keys: [[frame, a, b, c, ...], ...] smoothly interpolated
	if f <= keys[0][0]: return keys[0].slice(1)
	for i in range(1, keys.size()):
		if f <= keys[i][0]:
			var k: float = (f - keys[i - 1][0]) / maxf(1.0, keys[i][0] - keys[i - 1][0]); k = k * k * (3 - 2 * k)
			var o := []
			for j in range(1, keys[i].size()): o.append(lerpf(keys[i - 1][j], keys[i][j], k))
			return o
	return keys[-1].slice(1)

## Places both bodies for one frame of a throw. Also used by the preview tools.
static func grapple_pose(g: Dictionary, a: Fighter, v: Fighter, f: int, yaw: float, pos: Vector3, blend: float) -> void:
	var sc: float = a.data.get("height", 1.8) / 1.8
	var at: Array = track(g.get("atk_path", [[0, 0, 0]]), f)       # yaw, z
	a.heading = yaw + deg_to_rad(at[0])
	a.global_position = pos + Vector3(sin(yaw), 0, cos(yaw)) * float(at[1]) * sc
	_clip_at(a, g.atk, f); _clip_at(v, g.vic, f)
	var p: Array = track(g.path, f)                                # x, y, z, yaw, pitch, roll of the victim in the attacker's space
	var b := Basis(Vector3.UP, a.heading)
	var want := a.global_position + b * Vector3(p[0], 0, p[2]) * sc
	v.heading = a.heading + deg_to_rad(p[3])
	v.air_y = float(p[1]) * sc
	v.global_position = v.global_position.lerp(want, blend)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(p[4])) * Basis(Vector3.BACK, deg_to_rad(p[5]))
	var piv := Vector3(0, .95 * v.data.get("height", 1.8) / 1.8, 0)
	var full := Basis(Vector3.UP, v.heading) * tilt
	v.rig.basis = full if blend >= 1.0 else Basis(v.rig.basis.get_rotation_quaternion().slerp(full.get_rotation_quaternion(), maxf(blend, .3)))
	v.rig.position = Vector3(0, v.air_y, 0) + piv - v.rig.basis * piv

static func _clip_at(f: Fighter, seq: Array, fr: int) -> void:
	var cur: Dictionary = seq[0]; var end := 9999
	for i in seq.size():
		if fr >= int(seq[i].f): cur = seq[i]; end = int(seq[i + 1].f) if i + 1 < seq.size() else int(seq[i].get("to", 9999))
	var k := clampf((fr - int(cur.f)) / float(maxi(1, mini(end, int(cur.get("to", end))) - int(cur.f))), 0, 1)
	var t := lerpf(cur.t0, cur.t1, k)
	f.rig.pose(cur.clip, t, .1 if f.rig.clip_id != cur.clip else 0.0); f.anim_t = t

func _run_grapples(dt: float) -> void:
	for r: Dictionary in grapples.duplicate():
		var a: Fighter = r.a; var v: Fighter = r.v; var g: Dictionary = r.g
		if not is_instance_valid(a) or not is_instance_valid(v): grapples.erase(r); continue
		if a.hitstop > 0: continue
		r.f += 1
		var f: int = r.f
		var yaw := lerp_angle(r.yaw0, r.yaw, clampf(f / 8.0, 0, 1))
		# chain throws: press two buttons together again during the throw and the next one starts from it
		if r.chain.size() and f > 12 and not r.want:
			if a.brain: r.want = f == 20 and randf() < float(a.data.get("ai", {}).get("chain", .4))
			elif Pad.popc(a.pad.pressed()) >= 2: r.want = true; a.pad.use(); message.emit("CHAIN THROW", "info")
		if r.want and f == int(g.release.f) + 6 and v.alive() and not g.release.has("launch"):
			grapples.erase(r); v.juggle = 0; var c: int = v.combo; var cd: int = v.combo_dmg
			start_grapple(a, v, r.chain[0], r.chain.slice(1)); v.combo = c; v.combo_dmg = cd
			if grapples.size() and grapples[-1].a == a: grapples[-1].soft = 16.0
			continue
		if f < int(g.release.f): grapple_pose(g, a, v, f, yaw, r.pos, clampf(f / float(r.soft), .25 if r.soft < 10.0 else .08, 1))
		elif not r.done.has("rel"):
			r.done["rel"] = true
			v.rig.position = Vector3(0, v.air_y, 0); v.state = Fighter.S.STAND
			var rel: Dictionary = g.release
			var dir := Vector3(sin(v.heading), 0, cos(v.heading)) * -1.0 if rel.get("dir", "away") == "back" else v.flat(v.global_position - a.global_position).normalized()
			if v.alive():
				if rel.has("launch"): v.juggle = 3; v.launch(rel.launch[0], dir * float(rel.launch[1])); r.done["fly"] = dir
				else: v.air_y = 0; v.fall(rel.clip, rel.t, 1.2)
			else:
				if rel.has("launch"): v.air_y = maxf(v.air_y, .05); v.die(dir, true); v.vel = dir * float(rel.launch[1]); v.vel.y = rel.launch[0]
				else: v.air_y = 0; v.state = Fighter.S.KO; v.once(rel.clip, rel.t, .08); v.died.emit()
				tokens.erase(v)
				if a == player: stats.kos += 1
				Sfx.play("ko", v.global_position); knocked_out.emit(v, a)
		elif f < int(g.frames): _clip_at(a, g.atk, f); a.heading = yaw + deg_to_rad(track(g.get("atk_path", [[0, 0, 0]]), f)[0])
		for i in g.hits.size():
			var h: Dictionary = g.hits[i]
			if f >= int(h.f) and not r.done.has(i):
				r.done[i] = true
				var n := maxi(1, roundi(float(h.damage) * float(a.data.get("power", 1.0)) * (Game.difficulty_damage() if v == player and not versus else (versus_scale(a) * 1.1 if versus else 1.0))))
				v.combo += 1; v.combo_dmg += n; _damage(a, v, n, {})
				var pt := v.global_position + Vector3(0, .3 + v.air_y, 0) if h.get("ground", false) else v.global_position + Vector3(0, 1.1 + v.air_y, 0)
				Sfx.play(h.get("sfx", "hit_heavy"), pt); fx.spark(pt, h.get("fx", "heavy"))
				if h.get("ground", false): dust(v.global_position); _bowl(a, v, 1.1)
				if cam: cam.shake(float(h.get("shake", .06)))
				a.hitstop = int(h.get("stop", 5))
				if a == player: score += int(h.damage) * 200 / maxi(1, g.hits.size()); stats.damage += n; stats.hits += 1
				var info := {"blocked": false, "damage": n, "counter": false, "combo": v.combo, "total": v.combo_dmg, "adv": 0, "move": {"name": g.name, "height": "throw"}, "juggle": false, "result": "throw"}
				hit_landed.emit(a, v, info); v.last_hit = info
		if g.get("sweeps", false) and f > 20 and f < int(g.release.f): _bowl(a, v, .9)
		if r.done.has("fly") and is_instance_valid(v) and v.airborne(): _bowl(a, v, .8)
		if f >= int(g.frames) and (not r.done.has("fly") or not is_instance_valid(v) or not v.airborne() or f > int(g.frames) + 50):
			grapples.erase(r)
		if f == int(g.frames): a.enter(Fighter.S.STAND, .15)
	
## A thrown body knocks down whoever it hits.
func _bowl(a: Fighter, v: Fighter, r: float) -> void:
	for o in fighters:
		if o == a or o == v or o.team == a.team or not o.targetable() or o.state in [Fighter.S.DOWN, Fighter.S.AIR]: continue
		if o.dist(v) < r and v.air_y < 1.5:
			var d := o.flat(o.global_position - v.global_position).normalized()
			o.combo = 0; o.combo_dmg = 0; _damage(a, o, 8, {}); score += 500 if a == player else 0
			Sfx.play("hit_heavy", o.global_position); fx.spark(o.global_position + Vector3(0, 1, 0), "heavy")
			if o.alive(): o.juggle = 2; o.launch(3.0, d * 4.0)
			else: _ko(a, o, d, true)

# ------------------------------------------------------------------ crowd control
## Only a couple of enemies may attack at the same time; the rest keep their distance and circle.
func ask_token(f: Fighter) -> bool:
	if f in tokens: return true
	tokens = tokens.filter(func(t: Fighter) -> bool: return is_instance_valid(t) and t.alive())
	if tokens.size() >= max_attackers: return false
	tokens.append(f); return true
func give_token(f: Fighter) -> void: tokens.erase(f)
