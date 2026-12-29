extends Node
## Opens a screen and saves pictures at given frames: -- go=training at=30,90 out=/tmp/x [tab=Combos]
var o := {"go": "menu", "at": "40", "out": "/tmp/x", "do": ""}; var n := 0; var main: Node
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	get_window().size = Vector2i(int(o.get("w", 1280)), 720); seed(3); Game.settings.touch = int(o.get("touch", 0)); main = load("res://scenes/main.tscn").instantiate(); add_child(main)
func _process(_d: float) -> void:
	n += 1; var soon := false
	for k: String in o.at.split(","): soon = soon or (int(k) - n <= 4 and int(k) - n >= 0)
	RenderingServer.render_loop_enabled = soon or n < 3      # needs --fixed-fps 60
	if n == 6 and o.do != "":
		var e := Expression.new(); e.parse(o.do, ["w", "main", "Lib"]); e.execute([main.world, main, Lib]); if e.has_execute_failed(): print("ERR ", e.get_error_text())
	var at: Array = Array(o.at.split(","))
	if str(n) in at:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%04d.jpg" % [o.out, n], .88)
		if str(n) == at[-1]: get_tree().quit()
