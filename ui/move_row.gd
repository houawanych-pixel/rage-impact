class_name MoveRow extends Button
## One line in a move list: name, command, damage and frames.
var m := {}; var done := false; var frames := true
static func make(mv: Dictionary, d := false) -> MoveRow:
	var r := MoveRow.new(); r.m = mv; r.done = d; r.custom_minimum_size = Vector2(0, 46); r.focus_mode = Control.FOCUS_ALL; r.focus_entered.connect(func() -> void: Sfx.play("ui_move")); return r
func _draw() -> void:
	var w := size.x; var y := size.y / 2
	if done: draw_circle(Vector2(14, y), 5, Color("#5fe08a"))
	draw_string(UI.font(600), Vector2(28, y + 7), m.name, 0, w * .44 - 28, 19 if String(m.name).length() < 22 else 15, UI.PAPER)
	UI.command(self, Vector2(w * .46, y), m.input, 25)
	if m.has("grapple"): draw_string(UI.font(600), Vector2(w - 62, y + 7), "throw", 0, -1, 16, UI.DIM)
	else: draw_string(UI.font(800), Vector2(w - 44, y + 7), str(int(m.damage)), 0, -1, 20, UI.ACC)
