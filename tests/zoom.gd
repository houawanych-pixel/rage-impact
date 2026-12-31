extends Node3D
## Close look at a fighter in many poses: godot res://tests/zoom.tscn -- m=granite,brick p=rest@0,idle_a@.3 [y=.5] [s=_name]
func _ready() -> void:
	get_window().size = Vector2i(1800, 1000); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#ff00ff"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .7; we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, 25, 0); add_child(s)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 5.0; add_child(c); c.position = Vector3(0, 1.0, 12); c.far = 50
	var a := {}
	for x in OS.get_cmdline_user_args(): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	c.size = float(a.get('size', '5')); c.position.x += float(a.get('x', '0')); c.position.y += float(a.get('yy', '0'))
	for m: String in a.m.split(","):
		var i := 0; var rs: Array = []
		for p: String in a.p.split(","):
			var r := FighterRig.new(); add_child(r); rs.append(r); r.setup(Lib.model(m), m, 2.0)
			var id := p.get_slice("@", 0); var t := float(p.get_slice("@", 1))
			if id != "rest": r.pose(id, r.length(id) * t); r.apply(0)
			r.position = Vector3(-3.6 + (i % 5) * 1.8, 1.2 if i < 5 else -1.3, 0); r.rotation.y = float(a.get("y", "0")); i += 1
		for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/z_%s%s.png" % [m, a.get("s", "")])
		for k: Node in rs: k.free()
	get_tree().quit()
