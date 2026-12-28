class_name MoveTimeline extends Control
## Frame bar: yellow = start-up, red = active, blue = recovery. Drag to scrub.
signal scrub(frame: float)
var m := {}; var frame := 0.0; var total := 60; var marks: Array = []
func _ready() -> void: custom_minimum_size.y = 54; mouse_filter = MOUSE_FILTER_STOP
func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventMouseMotion and e.button_mask & 1) or e is InputEventScreenDrag:
		scrub.emit(clampf((e.position.x - 10) / (size.x - 20), 0, 1) * total)
func _draw() -> void:
	var w := size.x - 20; var k := w / maxf(1, total); draw_rect(Rect2(10, 14, w, 24), Color("#0a0e13"))
	if m.has("startup"):
		var x := 10.0
		for p: Array in [[m.startup, Color("#e8b93a")], [m.active, Color("#ff4d3a")], [m.recovery, Color("#3f7fc4")]]: draw_rect(Rect2(x, 14, float(p[0]) * k, 24), p[1]); x += float(p[0]) * k
	for i in range(0, total + 1, 5): draw_line(Vector2(10 + i * k, 38), Vector2(10 + i * k, 44 if i % 10 == 0 else 41), UI.DIM, 1.0)
	for f: float in marks: draw_circle(Vector2(10 + f * k, 8), 5, UI.ACC)
	draw_line(Vector2(10 + frame * k, 4), Vector2(10 + frame * k, 48), Color.WHITE, 3)
	draw_string(UI.font(800), Vector2(minf(14 + frame * k, size.x - 40), 12), str(int(frame)), 0, -1, 14, Color.WHITE)
