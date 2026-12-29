class_name UI extends RefCounted
## Shared look: fonts, colours, buttons and the drawing of move commands.
const INK := Color("#0c1016"); const PAPER := Color("#eef2f0"); const ACC := Color("#ff6a2b"); const DIM := Color("#8d99a6"); const COOL := Color("#58c7e8"); const PANEL := Color("#141b24")
static var _f := {}
static func font(w := 600) -> Font:
	if not _f.has(w): _f[w] = load("res://assets/ui/saira%d.woff2" % w)
	return _f[w]

static func theme() -> Theme:
	var t := Theme.new(); t.default_font = font(600); t.default_font_size = 20
	var sb := func(c: Color, b: Color, bw: int) -> StyleBoxFlat:
		var s := StyleBoxFlat.new(); s.bg_color = c; s.border_color = b; s.border_width_left = bw; s.set_content_margin_all(10); s.content_margin_left = 16; s.content_margin_right = 16; s.corner_radius_bottom_right = 10; return s
	for k: String in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", k, sb.call(Color(PANEL, .92), DIM, 3)); t.set_stylebox("hover", k, sb.call(Color("#1f2a37"), ACC, 5)); t.set_stylebox("pressed", k, sb.call(ACC, PAPER, 5)); t.set_stylebox("focus", k, sb.call(Color("#223042"), ACC, 6)); t.set_stylebox("disabled", k, sb.call(Color(PANEL, .5), Color(DIM, .3), 3))
		t.set_color("font_color", k, PAPER); t.set_color("font_hover_color", k, Color.WHITE); t.set_color("font_focus_color", k, Color.WHITE); t.set_color("font_pressed_color", k, INK); t.set_color("font_disabled_color", k, Color(DIM, .5))
	t.set_stylebox("panel", "PanelContainer", sb.call(Color(INK, .9), Color(ACC, 0), 0)); t.set_color("font_color", "Label", PAPER)
	var le: StyleBoxFlat = sb.call(Color("#0a0e13"), COOL, 2); le.set_content_margin_all(6); t.set_stylebox("normal", "LineEdit", le); t.set_stylebox("focus", "LineEdit", le)
	return t

static func label(txt: String, size := 20, c := PAPER, w := 600) -> Label:
	var l := Label.new(); l.text = txt; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.add_theme_font_override("font", font(w)); return l

static func button(txt: String, fn: Callable, size := 22) -> Button:
	var b := Button.new(); b.text = txt; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", size); b.custom_minimum_size.y = 48
	b.pressed.connect(func() -> void: Sfx.play("ui_ok"); fn.call()); b.focus_entered.connect(func() -> void: Sfx.play("ui_move")); return b

## The big green one that starts the fight.
static func start_button(txt: String, fn: Callable) -> Button:
	var b := Button.new(); b.text = txt; b.add_theme_font_override("font", font(800)); b.add_theme_font_size_override("font_size", 58)
	for k: Array in [["normal", "#25c45a", "#0f7a34"], ["hover", "#33dd6b", "#0f7a34"], ["focus", "#33dd6b", "#eef2f0"], ["pressed", "#1a9c46", "#0b5a26"]]:
		var s := StyleBoxFlat.new(); s.bg_color = Color(k[1]); s.border_color = Color(k[2]); s.set_corner_radius_all(14); s.set_border_width_all(4 if k[0] == "focus" else 0); s.border_width_bottom = 4 if k[0] in ["focus", "pressed"] else 8; b.add_theme_stylebox_override(k[0], s)
	for k: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, Color("#04250f"))
	b.pressed.connect(func() -> void: Sfx.play("ui_ok"); fn.call()); return b

const BTN_COL := [Color("#3fa9ff"), Color("#ffd23f"), Color("#3fa9ff"), Color("#ffd23f")]      # light, medium; the Hard buttons are red
const BTN_TXT := ["LP", "MP", "LK", "MK"]

## Draws a command such as "df+2" or "1,2,4" as arrows and buttons. Returns the width used.
static func command(ci: CanvasItem, at: Vector2, input: String, s := 26.0, done := -1) -> float:
	var x := at.x; var steps := input.split(",")
	for i in steps.size():
		if i > 0: _tri(ci, Vector2(x + s * .28, at.y), s * .16, 0, Color(PAPER, .5)); x += s * .56
		var lit := done < 0 or i >= done
		for p in steps[i].strip_edges().split("+"):
			if p.is_valid_int():
				var c: Color = BTN_COL[int(p) - 1] if lit else Color(DIM, .4)
				ci.draw_circle(Vector2(x + s * .5, at.y), s * .48, c)
				var fs := int(s * .5); var tx: String = BTN_TXT[int(p) - 1]; var w := font(800).get_string_size(tx, 0, -1, fs).x
				ci.draw_string(font(800), Vector2(x + s * .5 - w / 2, at.y + fs * .36), tx, 0, -1, fs, INK); x += s * 1.04
			else:
				x += _dir(ci, Vector2(x, at.y), p, s, lit)
	return x - at.x

static func _dir(ci: CanvasItem, p: Vector2, d: String, s: float, lit: bool) -> float:
	var words := {"ff": "DASH", "cd": "CROUCH DASH", "ws": "RISING", "ss": "SIDESTEP", "run": "RUN", "ground": "DOWNED", "d": "DUCK", "u": "JUMP"}
	var c := PAPER if lit else Color(DIM, .4)
	var x := p.x
	var seq: Array = []
	match d:
		"df": seq = ["#DUCK", "f"]
		"db": seq = ["#DUCK", "b"]
		"f", "b": seq = [d]
		_: seq = ["#" + words.get(d, d.to_upper())]
	for q: String in seq:
		if q.begins_with("#"):
			var fs := int(s * .46); var w := font(800).get_string_size(q.substr(1), 0, -1, fs).x + s * .4
			ci.draw_rect(Rect2(x, p.y - s * .42, w, s * .84), Color(c, .18)); ci.draw_rect(Rect2(x, p.y - s * .42, w, s * .84), Color(c, .7), false, 1.5)
			ci.draw_string(font(800), Vector2(x + s * .2, p.y + fs * .36), q.substr(1), 0, -1, fs, c); x += w + s * .14
		else:
			ci.draw_rect(Rect2(x, p.y - s * .42, s * .84, s * .84), Color(c, .18)); _tri(ci, Vector2(x + s * .42, p.y), s * .27, -PI / 2 if q == "f" else PI / 2, c); x += s * .98
	return x - p.x

static func _tri(ci: CanvasItem, c: Vector2, r: float, a: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r, 0).rotated(a), c + Vector2(-r * .7, r * .85).rotated(a), c + Vector2(-r * .7, -r * .85).rotated(a)]), col)
