extends Node
## Aurora's eyes in the game, for the web page. Twice a second it hands the page what is going on as window.RAGE,
## and does what the page asks through window.RAGE_DO. The other half is tools/web/guide.js. Does nothing outside a browser.
const S := ["stand", "walk", "run"]
var web := OS.has_feature("web"); var _t := 0.0; var _muted := false; var _paused_by_me := false

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; set_process(web)

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0: return
	_t = .4
	var ask: Variant = JavaScriptBridge.eval("(()=>{const q=window.RAGE_DO||[];window.RAGE_DO=[];return JSON.stringify(q)})()", true)
	if ask is String:
		var l: Variant = JSON.parse_string(ask)
		if l is Array:
			for q: Dictionary in l: _do(q)
	JavaScriptBridge.eval("window.RAGE=" + JSON.stringify(look()), true)

func look() -> Dictionary:
	var m := get_tree().current_scene
	if m == null or not "mode" in m: return {"screen": "loading", "buttons": []}
	var o := {"screen": m.mode, "paused": m.paused, "fighter": Lib.fighter(Game.fighter).name, "style": Lib.fighter(Game.fighter).get("style", ""), "difficulty": ["Easy", "Normal", "Hard"][int(Game.settings.difficulty)], "touch": Game.touch(), "fps": Engine.get_frames_per_second(), "buttons": _buttons()}
	o.moves = Lib.move_list(Game.fighter).map(func(q: Dictionary) -> Array: return [q.name, str(q.get("input", "")), int(q.damage)])
	if m.mode == "force" and is_instance_valid(m.world):
		var f: ForceMode = m.world
		if f.player and is_instance_valid(f.player):
			var foes := f.battle.fighters.filter(func(x: Fighter) -> bool: return x.team == 1 and x.alive())
			o.merge({"stage": f.def.name, "hp": int(100.0 * maxf(f.player.hp, 0) / f.player.max_hp), "state": f.state, "lives": f.lives, "score": f.battle.score, "clock": int(f.clock) if f.active >= 0 else -1, "area": f.done.size(), "areas": f.def.encounters.size(),
				"room": f.world.room_at(f.player.global_position).get("id", ""), "stats": f.battle.stats, "charge": f.player.charge, "foes": foes.map(func(x: Fighter) -> Array: return [x.data.name, int(100.0 * x.hp / x.max_hp)])})
	elif m.mode == "versus" and is_instance_valid(m.world):
		var w: VersusMode = m.world
		if is_instance_valid(w.player) and is_instance_valid(w.foe): o.merge({"stage": w.def.name, "foe": w.foe.data.name, "hp": int(100.0 * maxf(w.player.hp, 0) / w.player.max_hp), "foe_hp": int(100.0 * maxf(w.foe.hp, 0) / w.foe.max_hp), "wins": "%d to %d" % w.wins})
	elif m.mode == "training" and is_instance_valid(m.world):
		o.lesson = str(m.world.lesson.get("name", "")); o.training = m.world.mode; o.note = m.world.note if m.world.note_t > 0 else ""
	return o

## What can be tapped now, and where it is on the page (0 to 1 across and down).
func _buttons() -> Array:
	var out := []; var v := get_viewport().get_visible_rect().size
	for b: Button in get_tree().current_scene.find_children("*", "Button", true, false):
		if out.size() > 30: break
		if not b.is_visible_in_tree() or b.text == "": continue
		var r := b.get_global_rect(); out.append({"t": b.text.replace("\n", " "), "off": b.disabled, "r": [snappedf(r.position.x / v.x, .001), snappedf(r.position.y / v.y, .001), snappedf(r.size.x / v.x, .001), snappedf(r.size.y / v.y, .001)]})
	return out

func _do(q: Dictionary) -> void:
	var m := get_tree().current_scene
	match q.get("do", ""):
		"pause":
			if q.on and m.mode in ["force", "training", "versus"] and not get_tree().paused: get_tree().paused = true; _paused_by_me = true
			elif not q.on and _paused_by_me:
				_paused_by_me = false
				if not m.paused: get_tree().paused = false
		"duck": AudioServer.set_bus_volume_db(0, -14.0 if q.on else 0.0)
