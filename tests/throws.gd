extends Node3D
## Film strip of every throw:  godot res://tests/throws.tscn -- ids=powerbomb a=brick v=trooper out=/tmp/t.png
func _ready() -> void:
	var o := {"ids": "", "a": "brick", "v": "trooper", "out": "/tmp/t.png"}
	for x in OS.get_cmdline_user_args(): o[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var ids: Array = Array(o.ids.split(",")) if o.ids != "" else Lib.grapples.keys()
	var b := Battle.new(); add_child(b); b.paused = true
	var n := 9; var cw := 3.6; var rh := 2.9
	for r in ids.size():
		var g: Dictionary = Lib.grapples[ids[r]]
		for k in n:
			var a := b.spawn(o.a, Vector3.ZERO, 0); var v := b.spawn(o.v, Vector3.ZERO, 1)
			var rel := int(g.release.f); var f := int(lerpf(4, rel - 1, k / float(n - 1)))
			var p := Vector3(k * cw, -r * rh, 0)
			Battle.grapple_pose(g, a, v, f, PI / 2, p, 1.0)
			a.rig.rotation.y = a.heading; a.rig.pose(a.rig.clip_id, a.anim_t); a.rig.apply(9); v.rig.pose(v.rig.clip_id, v.anim_t); v.rig.apply(9); a.rig._fade = 0; v.rig._fade = 0; a.rig.apply(0); v.rig.apply(0)
			var l := Label3D.new(); l.text = "%s f%d" % [ids[r], f]; l.pixel_size = .006; l.position = p + Vector3(0, -.25, 1); add_child(l)
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.keep_aspect = Camera3D.KEEP_WIDTH
	var W := n * cw; var H := ids.size() * rh; cam.size = W; cam.position = Vector3(W / 2 - 1.6, -H / 2 + 2.55, 40); cam.far = 100
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; get_window().size = Vector2i(1900, int(1900 * H / W))
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-40, 30, 0); add_child(s)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.5, .54, .6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .8; w.environment = e; add_child(w)
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(o.out); get_tree().quit()
