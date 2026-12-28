extends SceneTree
## Build step (needs the source motion folders):  godot --headless -s tools/animation_importer/build_library.gd
## Reads tools/animation_importer/catalog.json, retargets every source to the shared standard and packs it.
const CMU := "/home/claude/src/cmu/data/"
const M2M := "/home/claude/src/m2mu/"
var old := {}
var cache := {}
func _init() -> void:
	var cat: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/animation_importer/catalog.json"))
	old = JSON.parse_string(FileAccess.get_file_as_string("/home/claude/cc_ex/clips_cc.json"))
	var packs := {}
	for e: Dictionary in cat:
		var c := make(e)
		if c == null: print("FAIL ", e.id, " ", MotionImport.last_error); continue
		c.id = e.id; c.category = e.get("cat", "misc")
		if e.get("loop", false): c.make_loop(int(e.get("blend", 6)))
		if e.has("limb") or c.category in ["punch", "kick"]: c.analyze(e.get("limb", ""))
		if e.has("hit"): c.strike_time = e.hit
		var grp: String = c.category
		if not packs.has(grp): packs[grp] = MotionPack.new()
		packs[grp].clips.append(c)
		print("%-18s %-6s %5.2fs  %s hit %.2f reach %.2f high %.2f" % [c.id, c.category, c.length(), c.strike_limb, c.strike_time, c.strike_reach, c.strike_height])
	for g: String in packs: ResourceSaver.save(packs[g], "res://assets/animations/%s.res" % g, ResourceSaver.FLAG_COMPRESS)
	quit()

func make(e: Dictionary) -> MotionClip:
	var s: String = e.src; var c: MotionClip
	if cache.has(s): c = cache[s]
	elif s.begins_with("cmu:"):
		var n := s.substr(4); var r := MotionImport.load_file(CMU + "%03d/%s.bvh" % [n.get_slice("_", 0).to_int(), n], 30.0)
		if r.is_empty(): return null
		c = r[0]; c.license = "CMU Graphics Lab Motion Capture Database (free for commercial use)"
	elif s.begins_with("m2m:"):
		var r := MotionImport.load_file(M2M + s.substr(4) + ".glb", 30.0)
		if r.is_empty(): return null
		c = r[0]; c.license = "Mesh2Motion / Quaternius (CC0)"
	elif s.begins_with("own:"): c = from_old(old[s.substr(4)]); c.license = "Hova shared motion library"
	c.source = s; cache[s] = c
	if e.has("a"): c = c.trimmed(e.a, e.b)
	else: c = c.duplicate(true)
	if e.has("yaw"): c = c.turned(e.yaw)
	if e.get("mirror", false): c = c.mirrored()
	if e.get("inplace", false):
		for f in c.frames(): c.hips[f] = Vector3(0, c.hips[f].y, 0)
	return c

func v(a: Array) -> Vector3: return Vector3(-a[2], a[1], a[0])
func qq(a: Array) -> Quaternion: return Quaternion(-a[2], a[1], a[0], a[3]).normalized()
## The older direction-based clips from Cross Collision / Chronicle Clash.
func from_old(o: Dictionary) -> MotionClip:
	var c := MotionClip.new(); c.fps = o.frames.size() / float(o.length) if o.loop else (o.frames.size() - 1) / float(o.length)
	var n: int = o.frames.size(); c.rot.resize(n * Humanoid.N * 4); c.hips.resize(n)
	var lim := {7: "L_Upperarm", 8: "L_Forearm", 11: "R_Upperarm", 12: "R_Forearm", 14: "L_Thigh", 15: "L_Calf", 18: "R_Thigh", 19: "R_Calf"}
	var tor := {0: "Hip", 1: "Waist", 2: "Spine01", 3: "Spine02", 5: "Head"}
	for f in n:
		var fr: Dictionary = o.frames[f]
		c.hips[f] = Vector3(0, 1.0 + fr.lift, 0)
		for b in Humanoid.N:
			var p := Quaternion.IDENTITY if b == 0 else c.q(f, Humanoid.PARENT[b])
			var q := p
			if tor.has(b) and fr.t.has(tor[b]): q = p * qq(fr.t[tor[b]])
			elif lim.has(b):
				var cur := (p * Humanoid.t_dir(b)).normalized()
				q = Quaternion(cur, v(fr.d[lim[b]]).normalized()) * p
			elif b == 16 or b == 20:   # keep feet level-ish
				var e := p.get_euler(EULER_ORDER_YXZ); q = p.slerp(Quaternion(Vector3.UP, e.y), .6)
			c.set_q(f, b, q.normalized())
	MotionImport._finish(c)
	return c
