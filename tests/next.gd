extends Node
## After a won stage the next one starts by itself: godot --headless --fixed-fps 60 res://tests/next.tscn
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; go.call_deferred()
func go() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); get_tree().root.add_child(m); await get_tree().create_timer(1.0).timeout
	var r := {"cleared": true, "rank": "A", "base": 1, "clear": 1, "health": 1, "score": 1, "time": 9.0, "lives": 2, "stats": {"kos": 1, "max_combo": 1, "throws": 1, "counters": 1}}; var bad := 0
	for q: Array in [["neon", "depths"], ["depths", "harbor"], ["frost", "palace"]]:
		Game.stage = q[0]; m.play_force(); await get_tree().create_timer(.5).timeout; m.results(r); await get_tree().create_timer(8.0).timeout
		var ok: bool = Game.stage == q[1] and m.mode == "force" and not get_tree().paused; print(q, " ok" if ok else " WRONG", " ", Game.stage, " ", m.mode); bad += int(not ok)
	Game.stage = "palace"; m.play_force(); await get_tree().create_timer(.5).timeout; m.results(r); await get_tree().create_timer(9.0).timeout; var end: bool = Game.stage == "palace" and m.mode == "results"; print("after the last stage it waits: ", end)
	print("NEXT PASSED" if bad == 0 and end else "NEXT FAILED"); get_tree().quit()
