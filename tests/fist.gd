extends Node3D
## Close look at one hand, open to closed: godot res://tests/fist.tscn -- m=brick,rhee
func _ready() -> void:
	get_window().size = Vector2i(1500, 700); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#4a6a8a"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .6; we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, 25, 0); add_child(s); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 1.1; add_child(c); c.position.z = 5
	for m: String in OS.get_cmdline_user_args()[0].get_slice("=", 1).split(","):
		var all: Array = []
		for i in 8:
			var r := FighterRig.new(); add_child(r); all.append(r); r.setup(Lib.model(m), m, 2.0); r.grip = [0.0, .4, .8, 1.0][i % 4]; r.pose("fighting_idle", .3); r.apply(0); r.rotation.y = 1.57 if i < 4 else -.9; r.force_update_transform()
			r.position = Vector3(-.85 + (i % 4) * .57, .25 if i < 4 else -.3, 0) - r.transform.basis * (r.global_transform.affine_inverse() * r.bone_pos(13 if i < 4 else 9))
		for k in all.size(): all[k].position.z = 0
		for k in all.size(): all[k].position.z -= all[k].bone_pos(13 if k < 4 else 9).z
		c.near = 4.82; c.far = 5.2
		for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/fist_%s.png" % m)
		for k: Node in all: k.free()
	get_tree().quit()
