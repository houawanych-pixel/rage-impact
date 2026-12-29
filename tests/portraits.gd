extends Node3D
## Makes the roster portraits: godot res://tests/portraits.tscn   (run again after adding a fighter)
func _ready() -> void:
	get_window().size = Vector2i(384, 428); DirAccess.make_dir_recursive_absolute("res://assets/ui/portraits")
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#b8c6da"); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; we.environment = e; add_child(we)
	for q: Array in [[Vector3(-1.6, 2.6, 2.4), "#fff1dc", 3.0], [Vector3(1.8, 1.9, -1.4), "#ff8a4a", 5.0], [Vector3(-2.0, 1.6, -1.2), "#58a8ff", 4.0]]:
		var l := OmniLight3D.new(); l.position = q[0]; l.light_color = Color(q[1]); l.light_energy = q[2]; l.omni_range = 7; add_child(l)
	var c := Camera3D.new(); c.fov = 24; add_child(c); c.current = true
	for id: String in Lib.chars:
		var d := Lib.fighter(id); e.background_color = Color(d.color).darkened(.72); var r := FighterRig.new(); add_child(r); r.setup(Lib.model(d.model), d.model, d.height); r.rotation.y = -.3
		r.pose("idle_a", .4); r.apply(.1); await get_tree().process_frame
		var head := r.bone_pos(Humanoid.LIMB.LP).lerp(r.bone_pos(Humanoid.LIMB.RP), .5); var top: float = r.bone_pos(5).y
		var hx: float = r.bone_pos(5).x; var hz: float = r.bone_pos(5).z; c.position = Vector3(hx, top + .02, hz + 1.75 * float(d.height) / 1.8); c.look_at(Vector3(hx, top - .07, hz)); print(id, " ", top, " ", head)
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://assets/ui/portraits/%s.jpg" % id, .9); r.queue_free()
	get_tree().quit()
