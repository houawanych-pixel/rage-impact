extends Node3D
## Contact sheet:  godot res://tests/sheet.tscn -- cat=kick model=mambo out=/tmp/x.png [ids=a,b]
func _ready() -> void:
	var o := {"cat": "kick", "model": "mambo", "out": "/tmp/sheet.png", "cols": "3", "ids": ""}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var list: Array = []
	for id: String in Lib.clips:
		if (o.ids != "" and id in o.ids.split(",")) or (o.ids == "" and Lib.clips[id].category == o.cat): list.append(id)
	var cols := int(o.cols); var rows := ceili(list.size() / float(cols))
	var cw := 7.4; var rh := 2.45
	for i in list.size():
		var c: MotionClip = Lib.clips[list[i]]
		var L := c.length(); var h := c.strike_time if c.strike_time > 0 else L * .5
		var ts := [0.0, h * .6, h, lerpf(h, L, .4), L * .98]
		for k in 5:
			var r := FighterRig.new(); add_child(r); r.setup(Lib.model(o.model), o.model, 1.8)
			var b := r.travel(list[i], 0, ts[k])
			r.pose(list[i], ts[k]); r.apply(0)
			r.position = Vector3((i % cols) * cw + k * 1.35, -(i / cols) * rh, b.y * 0.0); r.rotation.y = PI / 2
		var l := Label3D.new(); l.text = "%s  %.2fs  %s@%.2f" % [list[i], L, c.strike_limb, c.strike_time]; l.pixel_size = .006; l.font_size = 40; l.outline_size = 8
		l.position = Vector3((i % cols) * cw + 2.2, -(i / cols) * rh - .2, 2); add_child(l)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(cam); cam.keep_aspect = Camera3D.KEEP_WIDTH
	var W := cols * cw; var H := rows * rh + .3
	cam.size = W; cam.position = Vector3(W / 2 - 1, -H / 2 + 2.15, 30); cam.far = 100
	get_window().size = Vector2i(1900, int(1900 * H / W)); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-40, 30, 0); add_child(s)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.5, .54, .6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .8; w.environment = e; add_child(w)
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(o.out); get_tree().quit()
