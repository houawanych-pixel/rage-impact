extends Node
## Plays a full stage with the test bot.  godot [--headless] res://tests/run_stage.tscn -- f=mambo seed=1 shots=/tmp/s speed=1 max=900
var fm: ForceMode; var bot: TestBot; var o := {"f": "mambo", "seed": "1", "skill": ".5", "shots": "", "every": "240", "max": "900", "boxes": "0", "at": "", "diff": "1", "touch": "0", "tall": "0", "stage": "blackgate", "easy": "1", "from": "0"}
var n := 0; var out_n := 0; var low_n := 0; var t0 := 0; var near_cam := 99.0
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	seed(int(o.seed)); Game.settings.difficulty = int(o.diff)
	get_window().size = Vector2i(1280, 720); t0 = Time.get_ticks_msec()
	if o.tall == "1": get_window().size = Vector2i(1080, 1920)      # portrait pictures without the bars, for covers
	fm = ForceMode.new()
	if o.shots != "":
		var cl := CanvasLayer.new(); add_child(cl); fm.hud = Hud.new(); fm.hud.theme = UI.theme(); cl.add_child(fm.hud); cl.visible = o.tall != "1"
	add_child(fm); bot = TestBot.new(int(o.seed), float(o.skill)); fm.bot = bot.play; Game.settings.easy = o.easy == "1"; fm.start(o.stage, o.f)
	fm.battle.show_boxes = o.boxes == "1"
	fm.finished.connect(func(r: Dictionary) -> void: _done(r))
	RenderingServer.render_loop_enabled = o.shots != ""   # only draw when pictures are wanted (needs --fixed-fps 60)
func _physics_process(_d: float) -> void:
	n += 1
	if n > 5 and is_instance_valid(fm.player):      # the camera must stay inside the walls
		var cp := fm.cam.global_position
		if not Geometry2D.is_point_in_polygon(Vector2(cp.x, cp.z), fm.world.outline): out_n += 1; if out_n < 4: print("CAMERA OUTSIDE at ", n, " ", cp, " player ", fm.player.global_position)
		if cp.distance_to(fm.player.global_position + Vector3(0, 1.2 + fm.player.floor_y, 0)) < 1.3: low_n += 1
	if n > 5: near_cam = minf(near_cam, fm.cam.global_position.distance_to(fm.player.global_position + Vector3(0, 1.2 + fm.player.floor_y, 0)))
	if o.shots != "":
		var ev := int(o.every); var want := n % ev == 0
		if o.at != "": want = str(n) in o.at.split(",")
		RenderingServer.render_loop_enabled = want or (n + 1) % ev == 0 or (n + 2) % ev == 0 or (o.at != "" and (str(n + 1) in o.at.split(",") or str(n + 2) in o.at.split(",")))
		if want: _shot(n)
	if n > int(o.max) * 60: _done({"cleared": false, "timeout": true})
func _shot(k: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%05d.jpg" % [o.shots, k], .85)
func _done(r: Dictionary) -> void:
	for l: String in fm.log_lines: print(l)
	for q in fm.battle.fighters: print("CAMERA fighter ", q.id, " ", q.global_position, " state ", Fighter.S.keys()[q.state], " hp ", q.hp, " plan ", q.brain.plan if q.brain else "", " heading ", q.heading, " target ", q.target.id if q.target else "-", " free ", q.free_move, " active ", fm.active, " wave ", fm.wave)
	print("TAKEN ", fm.taken); print("CLOSEST CAMERA %.2f m" % near_cam)
	print("CAMERA outside the walls %d, very close %d, of %d frames" % [out_n, low_n, n]); print("RESULT ", o.f, " seed ", o.seed, " ", JSON.stringify(r), " pos ", fm.player.global_position, " moves used ", bot.used.size(), " real ms ", Time.get_ticks_msec() - t0)
	get_tree().quit()
