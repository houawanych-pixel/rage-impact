extends Node
## Central library: clips, characters, moves, grapples, enemies and stages.
## Everything is data. New files in data/ or user:// show up without code changes.

signal changed

var clips := {}          # id -> MotionClip
var chars := {}          # id -> Dictionary
var moves := {}          # character id -> Array[Dictionary]
var grapples := {}       # id -> Dictionary
var enemies := {}        # id -> Dictionary
var stages := {}         # id -> Dictionary
var combos := {}         # character id -> Array
var _scenes := {}

const USER_CLIPS := "user://clips/"
const USER_MOVES := "user://moves/"
const USER_THROWS := "user://grapples/"

func _enter_tree() -> void: reload()

func reload() -> void:
	clips.clear(); chars.clear(); moves.clear(); grapples.clear(); enemies.clear(); stages.clear(); combos.clear()
	_load_clips("res://assets/animations/"); _load_clips(USER_CLIPS)
	for f in _files("res://data/characters/", "json"):
		var d: Dictionary = read_json("res://data/characters/" + f); chars[d.id] = d
	for f in _files("res://data/moves/", "json"):
		var d: Dictionary = read_json("res://data/moves/" + f)
		moves[d.character] = d.moves; combos[d.character] = d.get("combos", [])
	for f in _files("res://data/grapples/", "json"):
		var d: Dictionary = read_json("res://data/grapples/" + f)
		for g: Dictionary in d.grapples: grapples[g.id] = g
	for f in _files(USER_THROWS, "json"):
		var g: Variant = read_json(USER_THROWS + f)
		if g is Dictionary and g.has("id"): grapples[g.id] = g
	for f in _files("res://data/enemies/", "json"):
		var d: Dictionary = read_json("res://data/enemies/" + f)
		for e: Dictionary in d.enemies: enemies[e.id] = e
	for f in _files("res://data/stages/", "json"):
		var d: Dictionary = read_json("res://data/stages/" + f); stages[d.id] = d
	# moves made in the Move Editor are laid over the built-in ones
	for f in _files(USER_MOVES, "json"):
		var d: Variant = read_json(USER_MOVES + f)
		if d is Dictionary and d.has("character"):
			if not moves.has(d.character): moves[d.character] = []
			for m: Dictionary in d.moves: _merge(moves[d.character], m)
	for c: String in moves:
		for m: Dictionary in moves[c]: MoveDef.complete(m, c)

func _files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null: return out
	for f in d.get_files():
		var n := f.trim_suffix(".remap").trim_suffix(".import")
		if n.get_extension() == ext and not out.has(n): out.append(n)
	out.sort()
	return out

func _load_clips(dir: String) -> void:
	for f in _files(dir, "res"):
		var r := ResourceLoader.load(dir + f)
		if r is MotionClip: clips[r.id] = r
		elif r is MotionPack:
			for c: MotionClip in r.clips: clips[c.id] = c

func read_json(path: String) -> Variant:
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("%s line %d: %s" % [path, j.get_error_line(), j.get_error_message()]); return {}
	return j.data

func clip(id: String) -> MotionClip:
	return clips.get(id)

func model(key: String) -> PackedScene:
	if not _scenes.has(key): _scenes[key] = load("res://assets/characters/%s.glb" % key)
	return _scenes[key]

func fighter(id: String) -> Dictionary:
	return chars.get(id, enemies.get(id, {}))

func move_list(char_id: String) -> Array:
	return moves.get(char_id, [])

func find_move(char_id: String, move_id: String) -> Dictionary:
	for m: Dictionary in move_list(char_id):
		if m.id == move_id: return m
	return {}

func _merge(list: Array, m: Dictionary) -> void:
	for i in list.size():
		if list[i].id == m.id: list[i] = m; return
	list.append(m)

# ---- saving from the Move Editor ----
func save_clip(c: MotionClip) -> void:
	DirAccess.make_dir_recursive_absolute(USER_CLIPS)
	ResourceSaver.save(c, USER_CLIPS + c.id.validate_filename() + ".res", ResourceSaver.FLAG_COMPRESS)
	clips[c.id] = c; FighterRig.forget(c.id); changed.emit()

func save_move(char_id: String, m: Dictionary) -> void:
	MoveDef.complete(m, char_id)
	if not moves.has(char_id): moves[char_id] = []
	_merge(moves[char_id], m)
	DirAccess.make_dir_recursive_absolute(USER_MOVES)
	var path := USER_MOVES + char_id + ".json"
	var d := {"character": char_id, "moves": []}
	if FileAccess.file_exists(path):
		var old: Variant = read_json(path)
		if old is Dictionary and old.has("moves"): d = old
	_merge(d.moves, m)
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(JSON.stringify(d, "  ")); f.close()
	changed.emit()

func save_grapple(g: Dictionary) -> void:
	grapples[g.id] = g; DirAccess.make_dir_recursive_absolute(USER_THROWS)
	var f := FileAccess.open(USER_THROWS + String(g.id).validate_filename() + ".json", FileAccess.WRITE); f.store_string(JSON.stringify(g, "  ")); f.close()

func delete_user_move(char_id: String, move_id: String) -> void:
	var path := USER_MOVES + char_id + ".json"
	if FileAccess.file_exists(path):
		var d: Dictionary = read_json(path)
		d.moves = d.moves.filter(func(m: Dictionary) -> bool: return m.id != move_id)
		var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(JSON.stringify(d, "  ")); f.close()
	reload(); changed.emit()
