class_name PlayerInput extends RefCounted
## Turns keyboard, gamepad or touch into the fighter's pad, once per fight frame.
var battle: Battle
var touch: TouchPad
var _prev := {}
var device := "keyboard"
var enabled := true

func _down(n: String) -> bool:
	if Input.is_physical_key_pressed(Game.keys.get(n, KEY_NONE)): device = "keyboard"; return true
	for j in Input.get_connected_joypads():
		if Game.pads.has(n) and Input.is_joy_button_pressed(j, Game.pads[n]): device = "gamepad"; return true
		if n == "guard" and Input.get_joy_axis(j, JOY_AXIS_TRIGGER_LEFT) > .4: return true
		if n == "run" and Input.get_joy_axis(j, JOY_AXIS_TRIGGER_RIGHT) > .4: return true
		if n == "grab" and Input.is_joy_button_pressed(j, JOY_BUTTON_LEFT_STICK): return true
	return touch != null and touch.down(n)

func hit(n: String) -> bool:
	var d := _down(n); var was: bool = _prev.get(n, false); _prev[n] = d; return d and not was

func stick() -> Vector2:
	var v := Vector2(float(_down("right")) - float(_down("left")), float(_down("up")) - float(_down("down")))
	for j in Input.get_connected_joypads():
		var a := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), -Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if a.length() > .3: v = a; device = "gamepad"
		a = Vector2(float(Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_LEFT)), float(Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_UP)) - float(Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_DOWN)))
		if a.length() > .3: v = a; device = "gamepad"
	if touch and touch.stick.length() > .2: v = touch.stick; device = "touch"
	return v.limit_length(1.0)

func poll(f: Fighter) -> void:
	var p := f.pad
	if not enabled: p.move = Vector2.ZERO; p.rel = "n"; p.crouch = false; p.guard = false; p.run = false; p.step(0); return
	p.move = stick(); p.crouch = _down("crouch"); p.guard = _down("guard"); p.run = _down("run")
	p.rel = to_rel(p.move)
	if battle and battle.versus and f.target and battle.cam:
		# side view: left and right are towards and away, up sidesteps, down ducks, so down + towards is the uppercut diagonal
		var y := battle.cam.yaw; var to := f.flat(f.target.global_position - f.global_position); var s := 1.0 if to.dot(Vector3(-cos(y), 0, sin(y))) >= 0 else -1.0
		p.rel = "n"
		if p.move.y < -.45: p.crouch = true
		if absf(p.move.x) > .38: p.rel = "f" if p.move.x * s > 0 else "b"
		elif p.move.y > .55: p.rel = "l" if s > 0 else "r"
	if hit("jump"): p.jump = true
	if hit("target"): battle.switch_target(f)
	var b := 0
	for i in 4:
		if hit(str(i + 1)): p.hard = false
		if _prev[str(i + 1)]: b |= 1 << i
	for q: Array in [["5", Pad.B2], ["6", Pad.B4]]:      # Hard punch and Hard kick
		if hit(q[0]): p.hard = true; p.held &= ~int(q[1])
		if _prev[q[0]]: b |= q[1]
	if _down("grab"): b |= Pad.B1 | Pad.B3
	if touch: touch.seen()
	# two buttons + jump become a jumping attack
	p.step(b)

## Up = towards the opponent, down = away, sides = sidestep. (See documentation/REFERENCE.md)
static func to_rel(v: Vector2) -> String:
	if v.length() < .4: return "n"
	var a := rad_to_deg(atan2(v.x, v.y))
	if absf(a) <= 48: return "f"
	if absf(a) >= 132: return "b"
	return "r" if a > 0 else "l"
