class_name ForceCamera extends Camera3D
## The Force-mode camera. Numbers in REF come from measuring Tekken 4 screenshots
## (see documentation/REFERENCE.md): low three-quarter view from behind the fighter's shoulder.

const REF := {"fov": 42.0, "height": 2.15, "depth": 3.55, "pitch": 13.0, "angle_min": 24.0, "angle_max": 48.0,
	"explore_depth": 4.4, "explore_height": 2.25, "explore_pitch": 9.0}

const WALL := 8                # collision layer of walls and shut gates
var battle: Battle
var yaw := 0.0                 # direction the camera looks (0 = +Z)
var versus := false             # side view for one on one
var guide: Callable            # stage direction at a position (yaw), set by the stage
var roof: Callable             # ceiling height at a position, set by the stage
var ground: Callable           # floor height at a position, set by the stage
var inside: Callable           # is a point within the walls? set by the stage
var _stand := 0.0              # floor height under the fight, eased
var _fit := 1.0                # how much of the wanted distance the walls allow
var _side := 1.0
var _pos := Vector3.ZERO
var _focus := Vector3.ZERO
var _pitch := 11.0
var _depth := 4.4
var _height := 2.2
var _lat := 0.6
var _shake := 0.0
var sway := 0.0                # the train rocking, 0..1
var _cine := {}
var _cine_k := 0.0
var _t := 0.0

func _ready() -> void:
	fov = REF.fov; near = .08; far = 160; keep_aspect = Camera3D.KEEP_HEIGHT; current = true

func snap(p: Vector3, y: float) -> void:
	yaw = y; _focus = p; _stand = ground.call(p) if ground.is_valid() else 0.0; _depth = REF.explore_depth if not versus else 4.2; _place(1.0)

func shake(a: float) -> void: _shake = maxf(_shake, a * Game.settings.shake)

func cinematic(a: Fighter, c: Dictionary, frames: int) -> void:
	# use whichever side of the fighters the camera is already on
	var now := global_position - a.global_position; var at := atan2(now.x, now.z); var best := 1.0
	if absf(angle_difference(at, a.heading - deg_to_rad(c.from))) < absf(angle_difference(at, a.heading + deg_to_rad(c.from))): best = -1.0
	_cine = {"a": a, "c": c, "n": frames, "f": 0, "yaw": a.heading, "s": best}

func step(dt: float) -> void:
	_t += dt
	var p := battle.player if battle else null
	if p == null or not is_instance_valid(p): return
	if versus and p.target and is_instance_valid(p.target): _versus(p, p.target, dt); return
	var ground := p.global_position
	_focus = _focus.lerp(ground, 1.0 - exp(-9.0 * dt))
	var tgt := p.target
	var fight := tgt != null and is_instance_valid(tgt) and not p.free_move
	var d_want: float = REF.explore_depth; var h_want: float = REF.explore_height; var pi_want: float = REF.explore_pitch; var lat_want := .45 * _side
	if fight:
		var line := p.flat(tgt.global_position - ground); var dist := line.length()
		var fy := atan2(line.x, line.z) if dist > .3 else p.heading
		var off := rad_to_deg(angle_difference(fy, yaw))
		# stay on the side we are already on; only turn when the fight line leaves the comfortable band
		if absf(off) > 100.0: _side = signf(off) if off != 0.0 else _side
		elif absf(off) > 8.0: _side = signf(off)
		var a := clampf(absf(off) if signf(off) == _side else 0.0, REF.angle_min, REF.angle_max) * _side
		var want := _open(ground, fy + deg_to_rad(a), fy, REF.depth + .6)
		if absf(angle_difference(want, fy)) > .2: _side = signf(angle_difference(fy, want))
		var gap := absf(angle_difference(yaw, want))
		yaw = lerp_angle(yaw, want, 1.0 - exp(-(2.4 + gap * 2.0) * dt))
		# pull back when more enemies are close, so they stay in view
		var crowd := 0.0
		for o in battle.enemies_of(p):
			if o != tgt and o.dist(p) < 4.5: crowd += .28
		d_want = REF.depth + clampf(dist - 1.9, 0.0, 4.0) * .4 + minf(crowd, .85)
		h_want = REF.height + minf(crowd, .85) * .25; pi_want = REF.pitch
		lat_want = clampf(dist * sin(deg_to_rad(absf(a))) * .62 + .25, .5, 1.5) * _side
	elif guide.is_valid():
		var g: float = guide.call(ground); g = _open(ground, g, g, 3.0)
		yaw = lerp_angle(yaw, g, 1.0 - exp(-1.9 * dt))
	var k := 1.0 - exp(-4.0 * dt)
	_depth = lerpf(_depth, d_want, k); _height = lerpf(_height, h_want, k); _pitch = lerpf(_pitch, pi_want, k); _lat = lerpf(_lat, lat_want, k)
	_place(dt)

## One on one: the camera looks across the line between the fighters and keeps both in the picture.
func _versus(p: Fighter, t: Fighter, dt: float) -> void:
	var line := p.flat(t.global_position - p.global_position); var dist := line.length()
	if dist > .3:
		var fy := atan2(line.x, line.z); var a := fy + PI / 2; var b := fy - PI / 2
		var want := a if absf(angle_difference(yaw, a)) <= absf(angle_difference(yaw, b)) else b
		want = _open(_focus, want, want, _depth + .4, true)
		yaw = lerp_angle(yaw, want, 1.0 - exp(-4.5 * dt))
	_focus = _focus.lerp((p.global_position + t.global_position) / 2, 1.0 - exp(-10.0 * dt))
	var k := 1.0 - exp(-5.0 * dt); var up := maxf(p.air_y, t.air_y)
	_depth = lerpf(_depth, clampf(3.1 + dist * .55, 3.7, 7.0), k); _height = lerpf(_height, 1.42 + up * .25, k); _pitch = lerpf(_pitch, 4.0, k); _lat = lerpf(_lat, 0.0, k)
	_place(dt)

## Turns the wanted view away from walls: of all directions near it, take the one with room behind the camera.
func _open(from: Vector3, want: float, line: float, need: float, side_view := false) -> float:
	if not is_inside_tree(): return want
	var sp := get_world_3d().direct_space_state; var eye := from + Vector3(0, 1.3, 0); var best := 1e9; var out := want
	var list: Array = range(-85, 86, 10)
	if side_view: list = [0, -12, 12, -24, 24, -36, 36, -48, 48, 180, 168, 192, 156, 204]
	else: list.append(0)
	for d: int in list:
		var y := line + deg_to_rad(d)
		var q := PhysicsRayQueryParameters3D.create(eye, eye - Vector3(sin(y), 0, cos(y)) * need, WALL); var h := sp.intersect_ray(q)
		var free := need if h.is_empty() else eye.distance_to(h.position)
		var c := absf(angle_difference(y, want)) * .5 + absf(angle_difference(y, yaw)) * .25 + maxf(0.0, need - free) * 1.1
		if c < best: best = c; out = y
	if best >= 1e9 or _clear(eye, want, need, sp): return want
	return out
func _clear(eye: Vector3, y: float, need: float, sp: PhysicsDirectSpaceState3D) -> bool:
	return sp.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye - Vector3(sin(y), 0, cos(y)) * need, WALL)).is_empty()

## The last word on where the camera is: a ball rolled from the fighter to the camera stops at the first wall.
var _ball: PhysicsShapeQueryParameters3D
func _solid(from: Vector3, to: Vector3, dt: float) -> Vector3:
	if not is_inside_tree(): return to
	if _ball == null: _ball = PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = .3; _ball.shape = s; _ball.collision_mask = WALL
	var top: float = (roof.call(from) if roof.is_valid() else 99.0) - .3
	to.y = minf(to.y, top); _ball.transform = Transform3D(Basis(), from); _ball.motion = to - from
	var k: float = get_world_3d().direct_space_state.cast_motion(_ball)[0]
	_fit = k if k < _fit else minf(k, _fit + dt * 1.2)        # in at once, out gently
	var p := from.lerp(to, _fit); var d := Vector2(p.x - from.x, p.z - from.z).length()
	p.y = minf(lerpf(p.y, maxf(p.y, 3.0), clampf((2.3 - d) / 1.4, 0, 1)), top)      # short of room: look over the shoulder from higher up
	return p

func _place(dt: float) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw)); var r := Vector3(-cos(yaw), 0, sin(yaw))
	var base := _focus - f * _depth + r * _lat + Vector3(0, _height, 0)
	var pit := deg_to_rad(_pitch)
	var aim := base + Vector3(sin(yaw) * cos(pit), -sin(pit), cos(yaw) * cos(pit)) * _depth
	# throws get their own short camera move: it swings round the fighters, never through them
	if not _cine.is_empty():
		_cine.f += 1
		var a: Fighter = _cine.a
		if not is_instance_valid(a) or _cine.f > int(_cine.n): _cine_k = move_toward(_cine_k, 0.0, dt * 3.0)
		else: _cine_k = move_toward(_cine_k, 1.0, dt * 4.0)
		if (_cine_k <= 0.0 and _cine.f > int(_cine.n)) or not is_instance_valid(a): _cine = {}; _cine_k = 0.0
		else:
			var c: Dictionary = _cine.c; var u := clampf(_cine.f / float(_cine.n), 0, 1); var e := _cine_k * _cine_k * (3 - 2 * _cine_k)
			var ang: float = _cine.yaw + deg_to_rad(lerpf(c.from, c.to, u * u * (3 - 2 * u))) * float(_cine.s)
			var mid := a.global_position + Vector3(0, 1.0, 0)
			if a.target and is_instance_valid(a.target): mid = mid.lerp(a.target.global_position + Vector3(0, .8 + a.target.air_y, 0), .4)
			var piv := _focus.lerp(a.global_position, e); var d0 := base - _focus
			var ra := lerp_angle(atan2(d0.x, d0.z), ang, e); var rr := lerpf(Vector2(d0.x, d0.z).length(), maxf(float(c.dist), 3.0), e)
			base = Vector3(piv.x + sin(ra) * rr, lerpf(base.y, float(c.height), e), piv.z + cos(ra) * rr); aim = aim.lerp(mid, e)
	_shake = maxf(0.0, _shake - dt * .35)
	var s := Vector3(sin(_t * 61.0), sin(_t * 73.0 + 1.0), 0) * _shake + Vector3(sin(_t * 1.9) * .022 + sin(_t * 11.0) * .003, sin(_t * 23.0) * .0035 + sin(_t * 3.1) * .008, 0) * sway
	var who := battle.player if battle else null
	if who and is_instance_valid(who):
		var from := who.global_position if not versus else _focus
		base = _solid(Vector3(from.x, 1.35, from.z), base, dt)
		for i in 8: if inside.is_valid() and not inside.call(base): base = base.lerp(Vector3(from.x, base.y, from.z), .2)
	if ground.is_valid() and who and is_instance_valid(who):      # follow ramps and stairs: rise with the fight, look along the slope, never dip under the floor
		_stand = lerpf(_stand, who.floor_y, 1.0 - exp(-7.0 * dt)); var under: float = ground.call(base); var on: float = ground.call(Vector3(aim.x, 0, aim.z))
		base.y = maxf(base.y + lerpf(_stand, clampf(under, _stand - 1.2, _stand + 1.2), .45), clampf(under, _stand - 3.0, _stand + 1.6) + .9); aim.y += lerpf(_stand, clampf(on, _stand - 1.2, _stand + 1.2), .5)
	global_position = base + r * s.x + Vector3.UP * s.y
	if global_position.distance_to(aim) > .1: look_at(aim + r * s.x + Vector3.UP * s.y)
