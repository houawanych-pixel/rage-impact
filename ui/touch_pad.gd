class_name TouchPad extends Control
## On-screen controls: a stick on the left and the four limbs on the right.
var stick := Vector2.ZERO
var _st := -1; var _so := Vector2.ZERO
var _held := {}          # touch index -> button
var btns := {}
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(_layout); _layout()
func _layout() -> void:
	var w := size.x; var h := size.y; var u := clampf(h / 720.0, .8, 1.3)
	btns = {"1": [Vector2(w - 236 * u, h - 196 * u), 50 * u], "2": [Vector2(w - 116 * u, h - 214 * u), 50 * u], "3": [Vector2(w - 222 * u, h - 78 * u), 50 * u], "4": [Vector2(w - 102 * u, h - 96 * u), 50 * u],
		"grab": [Vector2(w - 344 * u, h - 150 * u), 36 * u], "guard": [Vector2(w - 338 * u, h - 56 * u), 38 * u], "crouch": [Vector2(w - 430 * u, h - 70 * u), 38 * u], "jump": [Vector2(w - 176 * u, h - 316 * u), 36 * u], "target": [Vector2(w - 70 * u, h - 326 * u), 34 * u]}
	queue_redraw()
func down(n: String) -> bool: return n in _held.values()
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			for b: String in btns:
				if p.distance_to(btns[b][0]) < btns[b][1] * 1.18: _held[e.index] = b; queue_redraw(); return
			if p.x < size.x * .42 and p.y > size.y * .3: _st = e.index; _so = p; stick = Vector2.ZERO
		else:
			_held.erase(e.index)
			if e.index == _st: _st = -1; stick = Vector2.ZERO
		queue_redraw()
	elif e is InputEventScreenDrag:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.index == _st:
			var d := (p - _so) / 70.0; stick = Vector2(d.x, -d.y).limit_length(1); queue_redraw()
		elif _held.has(e.index):
			for b: String in btns:
				if p.distance_to(btns[b][0]) < btns[b][1]: _held[e.index] = b; queue_redraw()
func _draw() -> void:
	var c := _so if _st >= 0 else Vector2(size.x * .13, size.y * .76)
	draw_circle(c, 72, Color(0, 0, 0, .25)); draw_arc(c, 72, 0, TAU, 48, Color(1, 1, 1, .35), 2, true); draw_circle(c + Vector2(stick.x, -stick.y) * 60, 30, Color(1, 1, 1, .5))
	var names := {"grab": "GRAB", "guard": "GUARD", "crouch": "DUCK", "jump": "JUMP", "target": "SWITCH"}
	for b: String in btns:
		var p: Vector2 = btns[b][0]; var r: float = btns[b][1]; var on := down(b)
		var col: Color = UI.BTN_COL[int(b) - 1] if b.is_valid_int() else UI.PAPER
		draw_circle(p, r, Color(col, .75 if on else .22)); draw_arc(p, r, 0, TAU, 40, Color(col, .85), 2.5, true)
		var t: String = UI.BTN_TXT[int(b) - 1] if b.is_valid_int() else names[b]; var fs := int(r * (.56 if b.is_valid_int() else .42)); var w := UI.font(800).get_string_size(t, 0, -1, fs).x
		draw_string(UI.font(800), p + Vector2(-w / 2, fs * .36), t, 0, -1, fs, UI.INK if on else Color.WHITE)
