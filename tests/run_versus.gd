extends Node
## Plays a one on one match, computer against computer.  godot res://tests/run_versus.tscn -- a=mambo b=jinhua arena=vs_roof seed=1 shots=/tmp/v at=60,300 [mash=1]
var o := {"a": "mambo", "b": "jinhua", "arena": "vs_roof", "seed": "1", "shots": "", "at": "", "every": "240", "mash": "0", "diff": "1", "touch": "0"}
var vm: VersusMode; var n := 0; var out_n := 0; var low_n := 0; var mb := 1
func _ready() -> void:
	for x in OS.get_cmdline_user_args(): o[x.get_slice("=", 0)] = x.get_slice("=", 1)
	seed(int(o.seed)); Game.settings.difficulty = int(o.diff); get_window().size = Vector2i(1280, 720)
	vm = VersusMode.new()
	if o.shots != "": var cl := CanvasLayer.new(); add_child(cl); vm.hud = Hud.new(); vm.hud.theme = UI.theme(); cl.add_child(vm.hud)
	add_child(vm); vm.bot = _bot; vm.start(o.arena, o.a, o.b)
	vm.finished.connect(func(r: Dictionary) -> void: print("CAMERA outside the walls %d, very close %d, of %d frames" % [out_n, low_n, n]); print("RESULT ", o.a, " ", o.b, " ", o.arena, " ", JSON.stringify(r)); get_tree().quit())
	RenderingServer.render_loop_enabled = o.shots != "" and false
func _bot(v: VersusMode) -> void:
	if o.mash == "1":      # a beginner: walks in and keeps tapping one button, now and then with a direction or a grab
		var p := v.player.pad; p.rel = "n"; p.crouch = false; var t := v.player.target; var b := 0
		if v.player.controllable and t:
			if v.player.dist(t) > 1.5: p.rel = "f"; mb = [1, 2, 4, 8][randi() % 4]
			elif n % 12 < 5: b = mb if n % 300 > 40 else 5
			if v.player._ez.is_empty() and n % 200 > 120: p.rel = ["f", "b"][n / 200 % 2]
		p.step(b); return
	if v.player.brain == null and v.player.controllable: v.player.data.ai = VersusMode.skill(o.a, int(o.diff)); v.player.brain = Brain.new(v.player, v.battle); v.player.easy = true
func _physics_process(_d: float) -> void:
	n += 1
	if n > 5 and is_instance_valid(vm.player):      # the camera must stay inside the walls
		var cp := vm.cam.global_position
		if not Geometry2D.is_point_in_polygon(Vector2(cp.x, cp.z), vm.world.outline): out_n += 1; if out_n < 4: print("CAMERA OUTSIDE at ", n, " ", cp, " player ", vm.player.global_position)
		if cp.distance_to(vm.player.global_position + Vector3(0, 1.2, 0)) < 1.3: low_n += 1
	if o.shots == "": return
	var ev := int(o.every); var hit := func(k: int) -> bool: return (str(k) in o.at.split(",")) if o.at != "" else k % ev == 0
	RenderingServer.render_loop_enabled = hit.call(n) or hit.call(n + 1) or hit.call(n + 2)      # needs --fixed-fps 60
	if hit.call(n): var k := n; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s_%05d.jpg" % [o.shots, k], .85)
	if n > 60 * 60 * 5: get_tree().quit()
