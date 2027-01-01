class_name Fighter extends CharacterBody3D
## One martial artist: player, trooper or boss. All of them run this same 60-frames-a-second state machine.

enum S { STAND, WALK, RUN, DASH, BACKDASH, STEP, CROUCH, CROUCH_DASH, JUMP, ATTACK, GUARD, BLOCKSTUN, HITSTUN, AIR, DOWN, GETUP, GRAB, GRAPPLE, HELD, DIZZY, KO, INTRO, WIN }

signal hurt(amount: int)
signal died

var id := ""
var data := {}
var team := 0
var rig: FighterRig
var pad := Pad.new()
var battle: Battle
var target: Fighter
var brain: Brain

var hp := 130.0; var max_hp := 130.0
var state := S.STAND
var frame := 0                 # frames in this state
var stun := 0
var hitstop := 0
var move := {}
var hit_ids := {}              # who this move already hit
var next_move := {}
var heading := 0.0             # facing (yaw), 0 = +Z
var vel := Vector3.ZERO        # knock / launch speed
var air_y := 0.0               # height above the floor
var floor_y := 0.0             # height of the floor itself, as drawn; falls rather than snaps when the floor drops away
var _floor_v := 0.0
var juggle := 0                # air hits taken in this combo
var combo := 0; var combo_dmg := 0
var step_dir := 1
var step_repeat := 0
var guard_low := false
var parry_t := 0
var rising := 0                # frames since leaving a crouch (while-rising moves)
var air_bounce := false
var down_face := "death_d"
var invuln := 0
var charge := false            # power drink: next hit counts as a counter
var free_move := true          # exploring (no enemies near)
var controllable := true
var immortal := false
var easy := false              # easy combos: keep tapping one button
var _ez := []                  # [string id like "f2", button, step] while an easy string runs
var anim_t := 0.0
var move_speed := 0.0
var last_hit := {}             # for the training display
var _lunge_left := 0.0
var _lunge_rate := 0.0
var _clip_prev := 0.0
var _hold := ""                # grapple clip control
var radius := .36
var _shape: CollisionShape3D

func setup(fid: String, b: Battle, t: int, tint := Color.WHITE) -> void:
	id = fid; battle = b; team = t; data = Lib.fighter(fid)
	name = fid
	rig = FighterRig.new(); add_child(rig)
	var tc: Color = Color(data.tint) if data.has("tint") else tint
	var br: float = data.get("bright", 1.0); tc = Color(tc.r * br, tc.g * br, tc.b * br)
	rig.setup(Lib.model(data.model), data.model, data.get("height", 1.8), tc)
	for m in rig.meshes:
		for h: String in data.get("hide", []):
			if String(m.name).contains(h) or String(m.mesh.resource_name).contains(h): m.visible = false
	max_hp = data.get("hp", 130); hp = max_hp
	radius = data.get("radius", .36)
	_shape = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = radius; c.height = 1.6
	_shape.shape = c; _shape.position.y = .85; add_child(_shape)
	collision_layer = 0; collision_mask = 1 | Breakable.LAYER; floor_snap_length = .4; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; wall_min_slide_angle = 0.0
	enter(S.STAND)

func moves() -> Array: return Lib.move_list(data.get("moves", id))
func anims() -> Dictionary: return data.get("anims", {})
func an(k: String) -> String: return anims().get(k, DEFAULT_ANIMS.get(k, "fighting_idle"))
const DEFAULT_ANIMS := {"stance": "fighting_idle", "walk_f": "walk", "walk_b": "walk_backwards", "strafe_l": "strafe_left", "strafe_r": "strafe_right", "run": "sprint",
	"crouch": "crouch_idle", "step_l": "dodge_left", "step_r": "dodge_right", "backdash": "dodge_back", "guard": "sword_block", "guard_low": "defend",
	"hit_high": "hit_head", "hit_mid": "hit_chest", "getup": "laytoidle", "dizzy": "dizzy", "win": "victory_fist_pump", "lose": "death_a", "jump": "jump_start", "dash": "run_anime"}

func fwd() -> Vector3: return Vector3(sin(heading), 0, cos(heading))
func side() -> Vector3: return Vector3(cos(heading), 0, -sin(heading))   # the fighter's left
func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
func dist(o: Fighter) -> float: return flat(o.global_position - global_position).length()
func alive() -> bool: return hp > 0.0
func airborne() -> bool: return state == S.AIR or (state == S.JUMP and frame > 5 and frame < 34) or air_y > .25
func crouching() -> bool: return state in [S.CROUCH, S.CROUCH_DASH] or (state in [S.GUARD, S.BLOCKSTUN] and guard_low) or (state == S.ATTACK and move.get("crouching", false))
func busy() -> bool: return not (state in [S.STAND, S.WALK, S.RUN, S.CROUCH, S.GUARD, S.DASH, S.STEP, S.CROUCH_DASH, S.BACKDASH])
func targetable() -> bool: return alive() and state != S.HELD and state != S.GRAPPLE and invuln <= 0
func eye() -> Vector3: return global_position + Vector3(0, 1.5 + air_y, 0)

func enter(s: S, fade := .1) -> void:
	if (state == S.CROUCH or state == S.CROUCH_DASH) and s in [S.STAND, S.WALK]: rising = 14
	state = s; frame = 0; _hold = ""
	if s != S.ATTACK: move = {}; next_move = {}
	match s:
		S.STAND: loop_anim(an("stance") if not free_move else data.get("anims", {}).get("idle", an("stance")), fade)
		S.CROUCH: loop_anim(an("crouch"), fade)
		S.CROUCH_DASH: once(an("crouch"), 0, .06)
		S.DASH: loop_anim(an("dash"), .06)
		S.BACKDASH: once(an("backdash"), .05, .05)
		S.STEP: once(an("step_l") if step_dir > 0 else an("step_r"), .08, .06)
		S.JUMP: once(an("jump"), .1, .06)
		S.GETUP: once(an("getup"), 0.0, .12)
		S.DIZZY: loop_anim(an("dizzy"), .12)
		S.WIN: once(an("win"), 0, .2)

func loop_anim(c: String, fade := .12) -> void:
	if rig.clip_id != c: rig.pose(c, 0.0, fade); anim_t = 0.0
func once(c: String, t: float, fade := .08) -> void: rig.pose(c, t, fade); anim_t = t

# ------------------------------------------------------------------ per tick
func tick(dt: float) -> void:
	if hitstop > 0:
		hitstop -= 1
		return
	frame += 1
	if rising > 0: rising -= 1
	if parry_t > 0: parry_t -= 1
	if invuln > 0: invuln -= 1
	var v := Vector3.ZERO
	if _guard_now(): air_y = 0.0; enter(S.STAND, .05)
	match state:
		S.STAND, S.WALK, S.RUN, S.CROUCH, S.GUARD: v = _neutral(dt)
		S.DASH: v = _dash(dt)
		S.BACKDASH:
			anim_t += dt * 1.6; rig.pose(an("backdash"), anim_t)
			v = -fwd() * (5.2 * maxf(0.0, 1.0 - frame / 16.0))
			if frame >= 8 and pad.double_tap("b"): enter(S.BACKDASH)
			elif frame >= 20: enter(S.STAND)
			else: _try_attack()
		S.STEP: v = _step(dt)
		S.CROUCH_DASH:
			v = fwd() * (4.6 * maxf(0.0, 1.0 - frame / 20.0)); anim_t += dt
			if not _try_attack():
				if frame >= 9 and pad.double_tap("f", 24): enter(S.DASH)
				elif frame >= 18: enter(S.CROUCH if pad.crouch else S.STAND)
		S.JUMP: v = _jump(dt)
		S.ATTACK: v = _attack(dt)
		S.BLOCKSTUN, S.HITSTUN: v = _stun(dt)
		S.DIZZY:
			anim_t += dt; rig.pose(rig.clip_id, anim_t)
			if frame >= stun: enter(S.STAND)
		S.AIR: _air(dt); v = flat(vel)
		S.DOWN: v = _down(dt)
		S.GETUP:
			anim_t += dt * 1.9; rig.pose(an("getup"), anim_t); invuln = 2
			if anim_t >= rig.length(an("getup")) - .1: enter(S.STAND)
		S.GRAB: v = _grab(dt)
		S.GRAPPLE, S.HELD: pass       # the Battle runs grapples
		S.KO:
			_ko(dt); v = flat(vel)
		S.WIN, S.INTRO:
			anim_t = minf(anim_t + dt, rig.length(rig.clip_id)); rig.pose(rig.clip_id, anim_t)
	if state != S.GRAPPLE and state != S.HELD: _slide(v, dt)

func post_tick(dt: float) -> void:
	_footing(dt); rig.position.y = air_y + floor_y
	if state != S.HELD: rig.rotation = Vector3(0, heading, 0)
	rig.apply(dt if hitstop <= 0 else 0.0)

## Shouts and grunts. Small fighters sound higher, big ones deeper. Machines have no voice.
const WOMEN := ["jin", "tether", "cinder", "copper", "halo", "kite", "mercuria", "nettle", "anvil"]
var _voice_t := -9999
func voice(kind: String, chance := 1.0) -> void:
	if kind == "shout" and (self == battle.player or battle.versus) and move.has("big") and randf() < .35 and Sfx.say(str(data.get("id", "")) + "_big"): _voice_t = Engine.get_physics_frames(); return
	if data.get("model", "") in ["mech", "drone"] or Engine.get_physics_frames() - _voice_t < 40 or randf() > chance: return
	_voice_t = Engine.get_physics_frames(); var w: bool = data.get("model", "") in WOMEN
	Sfx.play(kind + ("_f" if w else "_m"), global_position, clampf(1.0 + ((1.72 if w else 1.82) - float(data.get("height", 1.8))) * .7, .78, 1.15))

var _stride := 0.0
func _steps(dt: float) -> void:
	if not state in [S.WALK, S.RUN] or air_y > .01: _stride = .3; return
	_stride += flat(vel).length() * dt; var reach := 1.25 if state == S.RUN else .75
	if _stride >= reach: _stride -= reach; Sfx.play("step", global_position, 1.1 if state == S.WALK else .95)

func _footing(dt: float) -> void:
	_steps(dt)
	var g := battle.lift(global_position)
	if dt > 0.0 and floor_y - g >= .22 or _floor_v < 0.0:
		_floor_v -= 18.0 * dt; floor_y = maxf(g, floor_y + _floor_v * dt)
	else: floor_y = g
	if floor_y <= g:
		if _floor_v < -3.0: battle.dust(global_position); Sfx.play("fall", global_position)
		_floor_v = 0.0

func _slide(v: Vector3, _dt: float) -> void:
	var was := global_position
	if not (state in [S.AIR, S.KO]): vel = vel * .82
	velocity = Vector3(v.x, 0, v.z)
	if not (state in [S.AIR, S.KO]): velocity += flat(vel)
	var sp := flat(vel).length()
	if (state in [S.AIR, S.KO] and sp > 1.2) or (state == S.HITSTUN and sp > 1.0) or (self == battle.player and state in [S.WALK, S.RUN, S.DASH]): battle.crash(self)
	move_and_slide()
	global_position.y = 0.0          # the plan is flat: air_y and floor_y carry height
	if battle.keep.is_valid(): global_position = battle.keep.call(global_position)
	if battle.lift(global_position) - battle.lift(was) > .4: global_position = was      # too high to step back up
	if is_on_wall() and state == S.AIR and flat(vel).length() > 2.5: battle.wall_hit(self, get_wall_normal())

func face(p: Vector3, max_deg := 360.0) -> void:
	var d := flat(p - global_position)
	if d.length() < .05: return
	var want := atan2(d.x, d.z)
	heading = wrapf(heading + clampf(angle_difference(heading, want), -deg_to_rad(max_deg), deg_to_rad(max_deg)), -PI, PI)

# ------------------------------------------------------------------ guard
## Pressing Guard answers at once for the player: it cuts dashes and sidesteps short, and the tail of a finished attack.
func _guard_now() -> bool:
	if self != battle.player or not pad.guard or not controllable: return false
	if state in [S.DASH, S.BACKDASH, S.CROUCH_DASH] or (state == S.STEP and frame > 3): return pad.pressed() == 0
	return easy and state == S.ATTACK and next_move.is_empty() and pad.pressed() == 0 and frame > int(move.startup) + int(move.active) + int(move.recovery) / 2

func _guard(dt: float) -> Vector3:
	if self == battle.player:          # turn to whoever is swinging, not only the one we were fighting
		var o := battle.threat(self)
		if o: target = o; face(o.global_position, 30.0)
	if state != S.GUARD or guard_low != pad.crouch:
		if state != S.GUARD: parry_t = 7       # a guard pressed at the last moment parries
		guard_low = pad.crouch; enter(S.GUARD)
		once(an("guard_low") if guard_low else an("guard"), 0.0, .05)
	anim_t = minf(anim_t + dt * 2.5, data.get("guard_t", .42)); rig.pose(rig.clip_id, anim_t)
	return Vector3.ZERO if pad.guard else -fwd() * .5

# ------------------------------------------------------------------ movement
func _neutral(dt: float) -> Vector3:
	if not controllable: _stance(dt); return Vector3.ZERO
	var locked := target != null and target.alive() and not free_move
	if _try_attack(): return Vector3.ZERO
	if pad.jump: pad.jump = false; enter(S.JUMP); return Vector3.ZERO
	if not locked: return _free(dt)
	face(battle.way(self) if brain else target.global_position, 9.0 if state != S.RUN else 6.0)
	if pad.crouch and not pad.guard and state != S.CROUCH and state != S.GUARD and pad.forward_then_crouch() and rising <= 0:
		enter(S.CROUCH_DASH); return Vector3.ZERO
	if not pad.guard and pad.double_tap("f"): enter(S.DASH); return Vector3.ZERO
	if not pad.guard and pad.double_tap("b"): enter(S.BACKDASH); return Vector3.ZERO
	if pad.rel in ["l", "r"] and not pad.guard and not pad.crouch and (state != S.WALK or step_repeat == 0):
		step_dir = 1 if pad.rel == "l" else -1; enter(S.STEP); return Vector3.ZERO
	if pad.guard or (pad.rel == "b" and _threatened()): return _guard(dt)
	if pad.crouch:
		if state != S.CROUCH: enter(S.CROUCH, .07)
		anim_t += dt; rig.pose(an("crouch"), anim_t)
		var cx := {"f": 1.0, "b": -1.0}
		return fwd() * cx.get(pad.rel, 0.0) * .8
	var sp: float = data.get("walk", 2.0)
	if pad.run and pad.rel == "f" and dist(target) > 1.7:
		if state != S.RUN: enter(S.RUN)
		return _loco(an("run"), fwd() * data.get("run", 5.6), dt, 5.2)
	match pad.rel:
		"f": state = S.WALK; return _loco(an("walk_f"), fwd() * sp, dt, 1.5)
		"b": state = S.WALK; return _loco(an("walk_b"), -fwd() * sp * .85, dt, 1.5)
		"l": state = S.WALK; return _loco(an("strafe_l"), side() * sp * .9, dt, 1.5)
		"r": state = S.WALK; return _loco(an("strafe_r"), -side() * sp * .9, dt, 1.5)
	step_repeat = 0
	_stance(dt)
	return Vector3.ZERO

func _stance(dt: float) -> void:
	if state != S.STAND: enter(S.STAND)
	loop_anim(an("stance") if not free_move else anims().get("idle", an("stance")), .2)
	anim_t += dt; rig.pose(rig.clip_id, anim_t)

func _loco(c: String, v: Vector3, dt: float, natural: float) -> Vector3:
	loop_anim(c, .13); anim_t += dt * v.length() / natural; rig.pose(c, anim_t)
	return v

func _threatened() -> bool:
	for o in battle.fighters:
		if o.team != team and o.state == S.ATTACK and o.dist(self) < 3.2 and o.frame <= int(o.move.startup) + int(o.move.active): return true
	return false

func _free(dt: float) -> Vector3:
	if pad.guard: return _guard(dt)
	if pad.crouch:
		if state != S.CROUCH: enter(S.CROUCH)
		anim_t += dt; rig.pose(an("crouch"), anim_t); return Vector3.ZERO
	var m := battle.stick_to_world(pad.move)
	if m.length() < .15: _stance(dt); return Vector3.ZERO
	var want := atan2(m.x, m.z)
	heading = lerp_angle(heading, want, 1.0 - exp(-14.0 * dt))
	var running := pad.run or m.length() > .85
	state = S.RUN if running else S.WALK
	var sp: float = data.get("run", 5.2) * .92 if running else data.get("walk", 2.0) * maxf(.6, m.length())
	return _loco(an("run") if running else an("walk_f"), fwd() * sp, dt, 5.2 if running else 1.4)

func _dash(dt: float) -> Vector3:
	if target: face(target.global_position, 6)
	if _try_attack(): return Vector3.ZERO
	if pad.crouch: enter(S.CROUCH_DASH); return Vector3.ZERO
	if frame >= 12:
		if pad.rel == "f" and target and dist(target) > 1.6: enter(S.RUN); pad.run = true; return Vector3.ZERO
		enter(S.STAND); return Vector3.ZERO
	var close := target != null and dist(target) < 1.05
	return _loco(an("dash"), fwd() * (0.0 if close else 6.8 * (1.0 - frame / 22.0)), dt, 6.0)

func _step(dt: float) -> Vector3:
	anim_t += dt * 1.9; rig.pose(rig.clip_id, anim_t)
	if target: face(target.global_position, 5)
	if frame > 6 and _try_attack(): return Vector3.ZERO
	if frame >= 17:
		if pad.rel == ("l" if step_dir > 0 else "r"): step_repeat = 1; state = S.WALK   # holding walks around the opponent
		else: enter(S.STAND)
	return side() * step_dir * (7.4 * maxf(.08, 1.0 - frame / 15.0))

func _jump(dt: float) -> Vector3:
	anim_t += dt * 1.25; rig.pose(an("jump"), anim_t)
	var t := clampf((frame - 5) / 30.0, 0, 1)
	air_y = 4.0 * t * (1.0 - t) * 1.05
	if frame > 5 and _try_attack(): air_y = 0; return Vector3.ZERO
	if frame >= 36: air_y = 0.0; enter(S.STAND)
	return fwd() * ({"f": 2.6, "b": -2.6}.get(pad.rel, 0.0) if not free_move else battle.stick_to_world(pad.move).length() * 3.0)

# ------------------------------------------------------------------ attacks
func situation() -> String:
	match state:
		S.STEP: return "ss"
		S.DASH: return "ff"
		S.RUN: return "run"
		S.CROUCH_DASH: return "cd"
		S.JUMP: return "u"
		S.CROUCH: return "d" + (pad.rel if pad.rel in ["f", "b"] else "")
	if rising > 0: return "ws"
	if step_repeat > 0 and state == S.WALK: return "ss"
	return pad.dir_name()

func _try_attack() -> bool:
	var p := pad.pressed()
	if p == 0 or not pad.settled(): return false
	battle.redirect(self)
	var sit := situation()
	if easy and Pad.popc(p) == 1 and sit in ["n", "f", "b", "d", "df", "db", "cd"] and not (target and target.state == S.DOWN and dist(target) < 1.7):
		var bn := str({1: 1, 2: 2, 4: 3, 8: 4}[p]); var k := "x" + bn if sit in ["df", "cd"] else sit[0] + bn
		if pad.hard: k = ("x2" if p == Pad.B2 else "d4") if k[0] in ["d", "x"] or (pad.guard and self == battle.player) else "h" + bn
		elif pad.guard and self == battle.player: k = "d" + bn      # Guard + attack is the ducking version
		var e := easy_step(k, 0)
		if e.is_empty() and sit in ["df", "cd"]: k = "d" + bn; e = easy_step(k, 0)
		if not e.is_empty(): pad.use(); start(e); _ez = [k, p, 0]; return true
	var m := pick("f" if pad.hard and sit == "n" else sit, p)
	if m.is_empty(): return false
	pad.use(); start(m)
	return true

## Easy combos: step i of a string (data/characters "easy"). The direction held on the first press picks the string: n, f, b, d (duck) or x (duck + towards, the God Fist way) + button. Every hit but the last just stuns, so the string holds together.
func easy_step(k: String, i: int) -> Dictionary:
	var l: Array = data.get("easy", {}).get(k, [])
	if i >= l.size(): return {}
	for m: Dictionary in moves():
		if m.id != l[i]: continue
		var e := m.duplicate(); var launcher: bool = m.result == "launch"
		var after_launch := false
		for j in i:
			for q: Dictionary in moves(): after_launch = after_launch or (q.id == l[j] and q.result == "launch" and l.size() <= 5)
		if l.size() > 5: e.damage = ceilf(float(m.damage) * (.36 if i < l.size() - 1 else .8))
		elif i > 0: e.damage = ceilf(float(m.damage) * .75)
		if i < l.size() - 1:
			if not (launcher and l.size() <= 5): e.result = "stun"
			e.erase("counter"); e.push = .06; e.on_hit = maxi(int(m.on_hit), 6); e.recovery = mini(int(m.recovery), 22)
		else: e.result = "knock" if m.result in ["stun", "launch"] else m.result; e.on_hit = 0
		if i > 0: e.startup = mini(int(m.startup), 14); e.height = "mid" if m.height in ["high", "low", "overhead"] and not after_launch else m.height; e.lunge = maxf(float(m.lunge), .7)
		e.tracking = maxf(float(m.tracking), 3.0); e.cancel = int(e.startup) + int(e.active) + 1; e.window = MoveDef.total(e) - 2
		e.clip_start = snappedf(maxf(0.0, float(m.clip_hit) - float(e.startup) / 60.0 * float(m.speed)), .001)
		return e
	return {}

## Best move for a situation and button press; falls back to simpler commands.
func pick(sit: String, btn: int) -> Dictionary:
	var order := [sit]
	match sit:
		"df", "db": order += ["d"]
		"run": order += ["ff", "f"]
		"ff": order += ["f"]
		"cd": order += ["df", "d"]
		"ss", "ws", "u", "l", "r", "b", "f": pass
	order.append("n")
	var downed := target != null and target.state == S.DOWN and dist(target) < 1.7
	if downed: order.push_front("ground")
	for d: String in order:
		for m: Dictionary in moves():
			if m.has("from"): continue
			if m.cmd_dir == d and m.cmd_btn == btn: return m
	if Pad.popc(btn) > 1:       # sloppy two-button press: use one of them
		for i in 4:
			if btn & (1 << i): return pick(sit, 1 << i)
	return {}

func start(m: Dictionary) -> void:
	if m.has("grapple"): _start_grab(m); return
	var from_run := state == S.RUN or state == S.DASH
	enter(S.ATTACK); move = m; hit_ids = {}; next_move = {}; _ez = []
	air_y = 0.0; step_repeat = 0
	if target and not free_move: face(target.global_position, 60)
	_clip_prev = m.clip_start
	# a little extra reach towards a falling body keeps juggles alive
	_lunge_left = float(m.lunge) + (.4 if from_run else 0.0) + (.6 if target and target.airborne() else 0.0); _lunge_rate = _lunge_left * 2.4 / float(m.startup)
	rig.pose(m.clip, m.clip_start, .055 if int(m.startup) < 14 else .08)
	anim_t = m.clip_start

func _attack(dt: float) -> Vector3:
	var m := move
	var t := MoveDef.clip_time(m, frame)
	var tr := rig.travel(m.clip, _clip_prev, t) * float(m.travel)
	_clip_prev = t; rig.pose(m.clip, t)
	var v := (fwd() * tr.y + side() * tr.x) / dt
	var su := int(m.startup)
	if frame == maxi(1, su - 5):
		var big := int(m.damage) >= 18
		Sfx.play(("swing_kick" if m.category == "kick" else "swing") + ("_heavy" if big else ""), global_position)
		if int(m.damage) >= 22 or m.has("big"): voice("shout", .75 if m.has("big") else .4)
	if frame <= su and target and not free_move:
		face(target.global_position, float(m.tracking))
		# step into range so the limb really connects
		var gap := dist(target) - (float(m.reach) * .92 + target.radius * .5) - v.dot(fwd()) * dt
		if gap > 0.0 and _lunge_left > 0.0:
			var s := minf(minf(gap, _lunge_left), _lunge_rate); _lunge_left -= s; v += fwd() * s / dt
		elif gap < -.05 and v.dot(fwd()) > 0: v -= fwd() * v.dot(fwd()) * .8
	if m.has("hop"):      # flying attacks leave the ground
		var k := clampf(frame / float(su + int(m.active) + 8), 0, 1); air_y = 4 * k * (1 - k) * float(m.hop)
	if frame >= su and frame < su + int(m.active): battle.strike(self)
	# follow-ups
	var p := pad.pressed()
	if p and next_move.is_empty() and pad.settled() and frame <= int(m.window) and not _ez.is_empty() and _ez[1] == p and not (hit_ids.is_empty() and frame > int(m.startup) + int(m.active)):
		var e := easy_step(_ez[0], int(_ez[2]) + 1)
		if not e.is_empty(): e.ez = [_ez[0], _ez[1], int(_ez[2]) + 1]; next_move = e; pad.use(); p = 0
	if p and next_move.is_empty() and pad.settled() and frame <= int(m.window):
		for n: Dictionary in moves():
			if n.get("from", "") == m.id and n.cmd_btn == p:
				var need: String = n.get("needs", "")
				if need == "hit" and hit_ids.is_empty(): continue
				next_move = n; pad.use(); break
	if not next_move.is_empty() and frame >= int(m.cancel):
		var n := next_move
		if n.has("ez") and hit_ids.is_empty(): next_move = {}      # a miss ends the string
		else: start(n); _ez = n.get("ez", []); return v
	if frame >= MoveDef.total(m):
		air_y = 0.0
		if m.get("ends", "") == "crouch": enter(S.CROUCH, .12)
		else: enter(S.STAND, .16)
	return v

func armored() -> bool: return state == S.ATTACK and move.has("armor") and frame >= int(move.armor[0]) and frame <= int(move.armor[1])

# ------------------------------------------------------------------ getting hit
func _stun(dt: float) -> Vector3:
	anim_t += dt * (1.0 if state == S.HITSTUN else 1.4)
	rig.pose(rig.clip_id, minf(anim_t, rig.length(rig.clip_id)))
	if frame >= stun:
		if state == S.HITSTUN: battle.combo_over(self)
		var was := state
		enter(S.STAND, .14)
		if was == S.BLOCKSTUN and pad.guard: state = S.GUARD; guard_low = pad.crouch; once(an("guard_low") if guard_low else an("guard"), data.get("guard_t", .42), .05)
	return Vector3.ZERO

func launch(vy: float, away: Vector3) -> void:
	vel = away; vel.y = vy; air_y = maxf(air_y, .05); air_bounce = false
	enter(S.AIR, .06); down_face = "death_b"; once("death_b", .18, .06)

func _air(dt: float) -> void:
	var g := 15.5 + juggle * 1.6
	vel.y -= g * dt; air_y += vel.y * dt
	vel.x *= .99; vel.z *= .99
	# rise with the body laid back, then turn over as it falls
	anim_t = move_toward(anim_t, .42 if vel.y > -1.0 else .62, dt * .8); rig.pose("death_b", anim_t)
	if air_y <= 0.0 and vel.y < 0.0:
		air_y = 0.0
		battle.landed(self)

func fall(clip: String, t: float, speed := 1.0) -> void:
	enter(S.DOWN); down_face = clip; once(clip, t, .07); move_speed = speed

func _down(dt: float) -> Vector3:
	var end := rig.length(down_face) - .03
	anim_t = minf(anim_t + dt * move_speed, end); rig.pose(down_face, anim_t)
	if frame == 1: battle.combo_over(self)
	if not alive(): state = S.KO; return Vector3.ZERO
	var settled := anim_t >= end - .02
	if settled and frame > 18:
		var quick := pad.rel != "n" or pad.held != 0 or pad.jump
		if (quick and controllable) or frame > int(data.get("down_time", 60)):
			invuln = 24; enter(S.GETUP)
			if pad.rel in ["l", "r"]: vel += side() * (4.5 if pad.rel == "l" else -4.5)
			elif pad.rel == "b": vel -= fwd() * 4.0
	return Vector3.ZERO

func _ko(dt: float) -> void:
	if air_y > 0.0 or vel.y > 0.0:
		vel.y -= 16.0 * dt; air_y = maxf(0.0, air_y + vel.y * dt)
		if air_y <= 0.0: vel = Vector3.ZERO; Sfx.play("fall", global_position); battle.dust(global_position)
	else: vel *= .85
	var end := rig.length(rig.clip_id) - .03
	anim_t = minf(anim_t + dt * 1.25, end); rig.pose(rig.clip_id, anim_t)

func die(from: Vector3, big: bool) -> void:
	hp = 0; combo = 0
	var was_down := state == S.DOWN
	state = S.KO; frame = 0; move = {}
	if not was_down and air_y <= .05 and rig.clip_id != "death_b":
		once("death_b" if big else ["death_d", "death_c", "death_b"].pick_random(), 0.0, .06)
	vel = from * (4.5 if big else 2.0); vel.y = 3.0 if big else 0.0
	died.emit()

# ------------------------------------------------------------------ grabs
func _start_grab(m: Dictionary) -> void:
	enter(S.GRAB); move = m; rig.pose("tm_palms", .05, .06); anim_t = .05
	if target: face(target.global_position, 90)

func _grab(dt: float) -> Vector3:
	var su := int(move.startup)
	anim_t = lerpf(.05, .27, minf(1.0, frame / float(su))) if frame <= su else anim_t + dt * .7
	rig.pose("tm_palms", anim_t)
	if frame >= su and frame < su + 3:
		if battle.try_grapple(self, move): return Vector3.ZERO
	if frame > su + 26: enter(S.STAND)
	return fwd() * (2.2 if frame <= su and (target == null or dist(target) > .85) else 0.0)
