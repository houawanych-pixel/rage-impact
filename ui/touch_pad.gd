class_name TouchPad extends Control
## On-screen controls: a stick on the left and eight buttons in two straight rows on the right.
##   Light punch   Medium punch   Hard punch   Grab
##   Light kick    Medium kick    Hard kick    Guard
## Guard + an attack is its ducking version. Lessons (extra) add Duck and Jump above the rows.
const ROWS := [["1", "2", "5", "grab"], ["3", "4", "6", "guard"]]
const LIGHT := Color("#3fa9ff"); const MEDIUM := Color("#ffd23f"); const HARD := Color("#ff4b3e")
const LOOK := {"1": ["LIGHT", LIGHT], "2": ["MEDIUM", MEDIUM], "5": ["HARD", HARD], "3": ["LIGHT", LIGHT], "4": ["MEDIUM", MEDIUM], "6": ["HARD", HARD],
	"grab": ["GRAB", Color("#e9eef2")], "guard": ["GUARD", Color("#e9eef2")], "crouch": ["DUCK", Color("#9fb0bf")], "jump": ["JUMP", Color("#9fb0bf")]}
var stick := Vector2.ZERO
var extra := false       # training: Duck and Jump as well
var _st := -1; var _so := Vector2.ZERO
var _held := {}          # touch index -> button
var btns := {}; var _u := 1.0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(_layout); _layout()
func _layout() -> void:
	_u = clampf(minf(size.y / 720.0, size.x / 1180.0), .7, 1.3); btns = {}; var gap := 116.0 * _u; var r := 51.0 * _u; var right := size.x - 82 * _u; var low := size.y - 84 * _u
	for y in 2:
		for x in 4: btns[ROWS[y][x]] = [Vector2(right - (3 - x) * gap, low - (1 - y) * gap), r]
	if extra: btns["crouch"] = [Vector2(right - gap, low - gap * 2 + 8 * _u), r * .78]; btns["jump"] = [Vector2(right, low - gap * 2 + 8 * _u), r * .78]
	queue_redraw()
func _home() -> Vector2: return Vector2(maxf(size.x * .12, 130 * _u), size.y - 150 * _u)
var _fresh := {}         # pressed since the fight last looked, so a tap shorter than a frame still counts
func down(n: String) -> bool: return n in _held.values() or _fresh.has(n)
func seen() -> void: _fresh.clear()
func _at(p: Vector2, slack: float) -> String:
	var best := ""; var bd := 1e9
	for b: String in btns:
		var d := p.distance_to(btns[b][0])
		if d < btns[b][1] * slack and d < bd: bd = d; best = b
	return best
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			var b := _at(p, 1.3)
			if b != "": _held[e.index] = b; _fresh[b] = true
			elif p.x < size.x * .42 and p.y > size.y * .3: _st = e.index; _so = p; stick = Vector2.ZERO
		else:
			_held.erase(e.index)
			if e.index == _st: _st = -1; stick = Vector2.ZERO
		queue_redraw()
	elif e is InputEventScreenDrag:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.index == _st:
			var d := (p - _so) / (70.0 * _u); stick = Vector2(d.x, -d.y).limit_length(1); queue_redraw()
		elif _held.has(e.index) and _held[e.index] != "guard":      # a thumb on Guard stays on Guard until it lifts
			var b := _at(p, 1.0)
			if b != "" and b != _held[e.index]: _held[e.index] = b; queue_redraw()
func _draw() -> void:
	var c := _so if _st >= 0 else _home(); var R := 78 * _u
	draw_circle(c, R, Color(UI.INK, .42)); draw_arc(c, R, 0, TAU, 56, Color(1, 1, 1, .5), 3, true); draw_circle(c + Vector2(stick.x, -stick.y) * R * .8, 34 * _u, Color(1, 1, 1, .7))
	for b: String in btns:
		var p: Vector2 = btns[b][0]; var r: float = btns[b][1]; var on := down(b); var col: Color = LOOK[b][1]; var hit := b.is_valid_int()
		draw_circle(p, r, Color(UI.INK, .45))
		if hit: draw_circle(p, r - 4 * _u, col.lightened(.35) if on else Color(col, .82))
		elif on: draw_circle(p, r - 4 * _u, Color(col, .85))
		draw_arc(p, r, 0, TAU, 48, Color.WHITE if on else (Color(col.darkened(.35), .95) if hit else Color(col, .8)), 3 * _u, true)
		var ink: Color = UI.INK if hit or on else Color.WHITE; var fs := int(r * .37)
		if hit: _icon(p - Vector2(0, r * .22), r * .3, int(b) in [1, 2, 5], ink); _word(LOOK[b][0], p + Vector2(0, r * .52), fs if fs * 4 < r * 1.6 else int(r * .37), ink)
		else: _word(LOOK[b][0], p + Vector2(0, r * .14), int(r * .42), ink)
func _word(t: String, p: Vector2, fs: int, c: Color) -> void:
	draw_string(UI.font(800), p - Vector2(UI.font(800).get_string_size(t, 0, -1, fs).x / 2, 0), t, 0, -1, fs, c)
## A fist or a foot, so the two rows read at a glance.
func _icon(p: Vector2, s: float, fist: bool, c: Color) -> void:
	var o := PackedVector2Array()
	for q: Array in ([[-.95, -.35], [-.8, -.72], [-.42, -.8], [-.36, -.72], [-.02, -.84], [.05, -.74], [.4, -.8], [.48, -.68], [.82, -.62], [.96, -.3], [.95, .3], [.72, .66], [.3, .86], [-.5, .86], [-.86, .5]] if fist else [[-.72, -1.0], [-.05, -1.0], [.0, -.2], [.28, .12], [.8, .26], [1.05, .5], [1.05, .78], [-.7, .78], [-.82, .4], [-.62, -.1]]): o.append(p + Vector2(q[0], q[1]) * s)
	draw_colored_polygon(o, c)
