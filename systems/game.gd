extends Node
## Settings, saved progress and which screen is showing.
const PATH := "user://save.json"
var settings := {"sfx": .9, "music": .7, "shake": 1.0, "difficulty": 1, "touch": -1, "shadows": true, "easy": true, "scale": 1.0}
var progress := {"cleared": {}, "best": {}, "training": {}}
var keys := {"1": KEY_U, "2": KEY_I, "3": KEY_J, "4": KEY_K, "5": KEY_P, "6": KEY_SEMICOLON, "up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D, "crouch": KEY_SPACE, "jump": KEY_F, "guard": KEY_L, "grab": KEY_O, "run": KEY_SHIFT, "target": KEY_TAB, "pause": KEY_ESCAPE}
var pads := {"1": JOY_BUTTON_X, "2": JOY_BUTTON_Y, "3": JOY_BUTTON_A, "4": JOY_BUTTON_B, "crouch": JOY_BUTTON_LEFT_SHOULDER, "jump": JOY_BUTTON_RIGHT_SHOULDER, "target": JOY_BUTTON_RIGHT_STICK, "pause": JOY_BUTTON_START}
var fighter := "mambo"
var stage := "blackgate"
var rival := "jinhua"
var arena := "vs_roof"

func _enter_tree() -> void:
	if DisplayServer.is_touchscreen_available(): settings.scale = .8      # phones start a little softer and smoother
	if FileAccess.file_exists(PATH):
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(PATH)) == OK and j.data is Dictionary:
			settings.merge(j.data.get("settings", {}), true); progress.merge(j.data.get("progress", {}), true)
			for k: String in j.data.get("keys", {}): keys[k] = int(j.data.keys[k])
			for k: String in j.data.get("pads", {}): pads[k] = int(j.data.pads[k])

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"settings": settings, "progress": progress, "keys": keys, "pads": pads}))

func difficulty_damage() -> float: return [.35, .5, .85][int(settings.difficulty)]
func touch() -> bool: return settings.touch == 1 or (settings.touch == -1 and DisplayServer.is_touchscreen_available())

func trained(c: String, m: String) -> void:
	if not progress.training.has(c): progress.training[c] = {}
	progress.training[c][m] = true; save()
func is_trained(c: String, m: String) -> bool: return progress.training.get(c, {}).has(m)
