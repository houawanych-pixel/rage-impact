extends Node
## Plays stage 1 and a versus match and lists the lines that were spoken.
var said := []
func _process(_d: float) -> void:
	if Sfx.said != "": said.append(Sfx.said); Sfx.said = ""
func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate(); add_child(main); await get_tree().process_frame
	Game.fighter = "kite"; main._after = "force"; main._chosen(); await get_tree().create_timer(.5).timeout
	var fm: ForceMode = main.world; var bot := TestBot.new(2, .6); fm.bot = bot.play; fm.player.immortal = true
	for i in 60 * 420:
		await get_tree().physics_frame
		if not is_instance_valid(fm) or fm.state == "won" and fm._end_t > 2.4: break
	print("SAID ", said); print("QUOTES ", "PASSED" if "kite_intro" in said and "boss_drakus" in said and said.any(func(s: String) -> bool: return s.begins_with("kite_win")) else "FAILED"); get_tree().quit()
