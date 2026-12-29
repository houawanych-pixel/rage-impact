extends Node
## Throws an enemy through a window and off the ledge behind it, and has the player follow. Checks it and takes pictures: godot --fixed-fps 60 res://tests/smash.tscn -- out=/tmp/s
func _ready() -> void:
	var out := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	seed(4); get_window().size = Vector2i(1280, 720); var fm := ForceMode.new(); var bad := 0
	var cl := CanvasLayer.new(); add_child(cl); fm.hud = Hud.new(); fm.hud.theme = UI.theme(); cl.add_child(fm.hud); add_child(fm)
	var go := [Vector2.ZERO]; fm.bot = func(_m: ForceMode) -> void:
		fm.player.pad.move = go[0]; fm.player.pad.rel = "n"; fm.player.pad.step(0)
	fm.start("palace", "brick"); fm.def = fm.def.duplicate(); fm.def.encounters = []; fm.world.gates.gallery.is_open = false
	var p := fm.player; p.global_position = Vector3(0, 0, 37.8); p.heading = 0; p.floor_y = 2.4; fm.cam.snap(p.global_position, 0)
	var e := fm.battle.spawn("jadeguard", Vector3(0, 0, 38.9), 1, PI); e.target = p; e.floor_y = 2.4
	RenderingServer.render_loop_enabled = out != ""
	for n in 260:
		if n == 20: e.launch(3.0, Vector3(0, 0, 8.0))
		if n == 100: e.hp = 0; e.die(Vector3(0, 0, 1), false); fm.world.gates.gallery.open()
		if n == 130: go[0] = Vector2(0, 1)
		await get_tree().physics_frame
		if out != "" and n in [18, 27, 33, 42, 60, 165, 185, 200, 230]: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s_%03d.jpg" % [out, n], .88)
		if n == 80 and (not fm.world.gates.gallery.broken or e.global_position.z < 42 or absf(e.floor_y - 1.4) > .05): bad += 1; print("FAIL thrown through the window: ", e.global_position, " ", e.floor_y)
	if p.global_position.z < 42.5 or absf(p.floor_y - fm.world.ground(p.global_position)) > .3: bad += 1; print("FAIL player follows: ", p.global_position, " ", p.floor_y)
	go[0] = Vector2(0, -1)
	for n in 120: await get_tree().physics_frame
	if p.global_position.z < 41.9: bad += 1; print("FAIL walked back up the drop: ", p.global_position)
	print("SMASH ", "PASSED" if bad == 0 else "FAILED"); get_tree().quit(bad)
