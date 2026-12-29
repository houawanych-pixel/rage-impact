extends Node
## Pictures of a stage from chosen places: godot --fixed-fps 60 res://tests/tour.tscn -- stage=neon out=/tmp/t at="0,4;0,14;0,30,90"
var o := {"stage": "neon", "f": "mambo", "out": "/tmp/t", "at": ""}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	seed(2); get_window().size = Vector2i(1280, 720); var fm := ForceMode.new(); add_child(fm); fm.bot = func(_m: ForceMode) -> void: fm.player.pad.step(0)
	fm.start(o.stage, o.f); fm.def = fm.def.duplicate(); fm.def.encounters = []; var i := 0
	for q: String in o.at.split(";"):
		var c := q.split(","); RenderingServer.render_loop_enabled = false      # needs --fixed-fps
		var p := Vector3(float(c[0]), 0, float(c[1])); fm.player.global_position = p; var y: float = deg_to_rad(float(c[2])) if c.size() > 2 else fm.world.guide(p); fm.player.heading = y; fm.player.floor_y = fm.world.ground(p); fm.cam.guide = func(_p: Vector3) -> float: return y
		fm.cam.snap(p, y); fm.cam._fit = 1.0
		for n in 40: await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for n in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [o.out, i], .88); i += 1
	get_tree().quit()
