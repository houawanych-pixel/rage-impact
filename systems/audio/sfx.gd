extends Node
## Sound database: data/sounds.json maps a sound name to a list of files. A random one plays, slightly re-pitched.
var bank := {}
var _p3: Array[AudioStreamPlayer3D] = []
var _p2: Array[AudioStreamPlayer] = []
var _i := 0
var _music: Array[AudioStreamPlayer] = []
var _track := ""

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n: String in ["SFX", "Music"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	var d: Dictionary = Lib.read_json("res://data/sounds.json")
	for k: String in d:
		bank[k] = {"files": d[k].files.map(func(f: String) -> AudioStream: return load("res://assets/audio/" + f)), "db": d[k].get("db", 0.0), "pitch": d[k].get("pitch", 1.0), "vary": d[k].get("vary", .08)}
	for i in 14: var p := AudioStreamPlayer3D.new(); p.bus = "SFX"; p.unit_size = 7; p.max_distance = 60; p.attenuation_filter_cutoff_hz = 20500; add_child(p); _p3.append(p)
	for i in 4: var p := AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); _p2.append(p)
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = "Music"; add_child(p); _music.append(p)
	volumes()

func volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(.0001, Game.settings.sfx)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(.0001, Game.settings.music)))

func names() -> Array: return bank.keys()

func play(n: String, at := Vector3.INF, tune := 1.0) -> void:
	if not bank.has(n): return
	var b: Dictionary = bank[n]; _i += 1
	var pitch: float = b.pitch * tune * randf_range(1.0 - b.vary, 1.0 + b.vary)
	if at == Vector3.INF:
		var p := _p2[_i % _p2.size()]; p.stream = b.files.pick_random(); p.volume_db = b.db; p.pitch_scale = pitch; p.play()
	else:
		var p := _p3[_i % _p3.size()]; p.stream = b.files.pick_random(); p.volume_db = b.db; p.pitch_scale = pitch; p.global_position = at; p.play()

## A spoken line from assets/voice (made by tools/voice/make.py). One at a time: a new line waits its turn or is skipped.
var _say := AudioStreamPlayer.new()
var said := ""
func say(n: String, over := false) -> bool:
	var p := "res://assets/voice/%s.mp3" % n
	if not ResourceLoader.exists(p) or (_say.playing and not over): return false
	if not _say.is_inside_tree(): _say.bus = "SFX"; add_child(_say)
	_say.stream = load(p); _say.volume_db = 2.0; _say.play(); said = n; return true

## Cross-fades to a music category (assets/music/<category>*.mp3|ogg). Silent until tracks are added.
func music(cat: String) -> void:
	if cat == _track: return
	_track = cat
	var files := Array(Lib._files("res://assets/music/", "mp3") + Lib._files("res://assets/music/", "ogg")).filter(func(f: String) -> bool: return f.begins_with(cat))
	_music.reverse()
	var tw := create_tween().set_parallel(); tw.tween_property(_music[1], "volume_db", -50.0, 1.2)
	if files.is_empty(): return
	var s: AudioStream = load("res://assets/music/" + files.pick_random()); s.set("loop", true)
	_music[0].stream = s; _music[0].volume_db = -40; _music[0].play(); tw.tween_property(_music[0], "volume_db", 0.0, 1.0)
