class_name FighterCard extends Button
## One fighter on the roster: portrait, name and a frame in their colour. Portraits come from tests/portraits.tscn.
var id := ""; var chosen := false; var pic: Texture2D; var col := UI.ACC
static func make(c: String) -> FighterCard:
	var b := FighterCard.new(); b.id = c; b.name = c; b.custom_minimum_size = Vector2(115, 143); b.col = Color(Lib.fighter(c).get("color", "#ff6a2b"))
	var p := "res://assets/ui/portraits/%s.jpg" % c
	if ResourceLoader.exists(p): b.pic = load(p)
	b.tooltip_text = ""; b.set_meta("label", Lib.fighter(c).name)
	for k: String in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.focus_entered.connect(func() -> void: Sfx.play("ui_move")); return b
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-2); draw_rect(r, UI.PANEL)
	if pic: draw_texture_rect(pic, r, false, Color.WHITE if chosen or is_hovered() else Color(.62, .66, .72))
	draw_rect(Rect2(r.position.x, r.end.y - 27, r.size.x, 27), col if chosen else Color(UI.INK, .86))
	var nm: String = Lib.fighter(id).name; var fs := 15
	while fs > 9 and UI.font(800).get_string_size(nm, 0, -1, fs).x > r.size.x - 6: fs -= 1
	draw_string(UI.font(800), Vector2(r.position.x, r.end.y - 13.5 + fs * .36), nm, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, UI.INK if chosen else UI.PAPER)
	if chosen: draw_rect(r, col, false, 4)
	elif is_hovered(): draw_rect(r, Color(UI.PAPER, .6), false, 3)
