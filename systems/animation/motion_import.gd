class_name MotionImport extends RefCounted
## Reads BVH, GLB/GLTF and FBX motion files at runtime and turns them into MotionClips.
## Used by both the build tools and the in-game Move Editor.

static var last_error := ""

static func load_file(path: String, fps := 30.0) -> Array[MotionClip]:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		last_error = "Could not read " + path.get_file(); return []
	return load_bytes(bytes, path.get_file(), fps)

static func load_bytes(bytes: PackedByteArray, file_name: String, fps := 30.0) -> Array[MotionClip]:
	last_error = ""
	var out: Array[MotionClip] = []
	match file_name.get_extension().to_lower():
		"bvh":
			var c := _bvh(bytes.get_string_from_utf8(), fps)
			if c: out.append(c)
		"glb", "gltf": out = _scene(GLTFDocument.new(), GLTFState.new(), bytes, fps)
		"fbx":
			if ClassDB.can_instantiate("FBXDocument"): out = _scene(ClassDB.instantiate("FBXDocument"), ClassDB.instantiate("FBXState"), bytes, fps)
			else: last_error = "FBX is not supported in this build. Export BVH or GLB instead."
		_: last_error = "Use a BVH, GLB, GLTF or FBX file."
	for c in out:
		if c.id == "" or out.size() == 1: c.id = file_name.get_basename().to_snake_case().replace(" ", "_")
		c.source = file_name
	if out.is_empty() and last_error == "": last_error = "No motion found in " + file_name
	return out

# ---- GLB / FBX ----
static func _scene(doc: GLTFDocument, st: GLTFState, bytes: PackedByteArray, fps: float) -> Array[MotionClip]:
	var out: Array[MotionClip] = []
	if doc.append_from_buffer(bytes, "", st) != OK:
		last_error = "The file could not be opened."; return out
	var root := doc.generate_scene(st)
	if root == null: last_error = "The file is empty."; return out
	var players := root.find_children("*", "AnimationPlayer", true, false)
	var skels := root.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty() or players.is_empty():
		last_error = "The file has no skeleton with motion."; root.free(); return out
	var skel: Skeleton3D = skels[0]
	var rig := RigMap.from_skeleton(skel, root)
	if rig.error != "": last_error = rig.error; root.free(); return out
	var ap: AnimationPlayer = players[0]
	for an in ap.get_animation_list():
		var a := ap.get_animation(an)
		var n := maxi(2, int(a.length * fps) + 1)
		var rt := {}; var pt := {}; var nt := {}
		for t in a.get_track_count():
			var tp := a.track_get_path(t)
			var bone := String(tp.get_concatenated_subnames())
			var bi := skel.find_bone(bone) if bone != "" else -1
			var ty := a.track_get_type(t)
			if bi < 0: continue
			if ty == Animation.TYPE_ROTATION_3D: rt[bi] = t
			elif ty == Animation.TYPE_POSITION_3D: pt[bi] = t
		if rt.is_empty(): continue
		var c := MotionClip.new(); c.fps = fps; c.id = String(an).to_snake_case().replace(" ", "_")
		c.rot.resize(n * Humanoid.N * 4); c.hips.resize(n)
		var bc := skel.get_bone_count()
		var g: Array[Transform3D] = []; g.resize(bc)
		for f in n:
			var time := minf(f / fps, a.length)
			for b in bc:
				var r := skel.get_bone_rest(b)
				var l := Transform3D(Basis(a.rotation_track_interpolate(rt[b], time)) if rt.has(b) else r.basis, a.position_track_interpolate(pt[b], time) if pt.has(b) else r.origin)
				var p := skel.get_bone_parent(b)
				g[b] = l if p < 0 else g[p] * l
			rig.capture(c, f, func(b: int) -> Quaternion: return g[b].basis.get_rotation_quaternion(), g[rig.map[0]].origin)
		_finish(c); out.append(c)
	root.free()
	return out

# ---- BVH ----
static func _bvh(text: String, fps: float) -> MotionClip:
	var parts := text.split("MOTION")
	if parts.size() < 2: last_error = "This BVH has no MOTION part."; return null
	var names: Array = []; var par: Array = []; var off: Array = []; var chans: Array = []
	var st: Array[int] = []; var cur := -1; var is_end := false
	for line in parts[0].split("\n"):
		var w := line.strip_edges().replace("\t", " ").split(" ", false)
		if w.is_empty(): continue
		match w[0]:
			"ROOT", "JOINT":
				names.append(" ".join(w.slice(1))); par.append(st[-1] if st.size() else -1); off.append(Vector3.ZERO); chans.append([]); cur = names.size() - 1
			"End": is_end = true
			"{":
				if is_end: st.append(-2)
				else: st.append(cur)
			"}":
				if st.pop_back() == -2: is_end = false
				cur = st[-1] if st.size() else -1
			"OFFSET": if not is_end: off[cur] = Vector3(w[1].to_float(), w[2].to_float(), w[3].to_float())
			"CHANNELS": chans[cur] = Array(w.slice(2))
	var ls := parts[1].strip_edges().split("\n")
	var ft := ls[1].strip_edges().get_slice(":", 1).to_float()
	var total := ls.size() - 2
	if total < 2 or ft <= 0.0: last_error = "This BVH has no frames."; return null
	var rig := RigMap.from_offsets(names, par, off)
	if rig.error != "": last_error = rig.error; return null
	var n := maxi(2, int((total - 1) * ft * fps) + 1)
	var c := MotionClip.new(); c.fps = fps
	c.rot.resize(n * Humanoid.N * 4); c.hips.resize(n)
	var gq: Array[Quaternion] = []; gq.resize(names.size())
	var gp: Array[Vector3] = []; gp.resize(names.size())
	for f in n:
		var v := ls[2 + mini(total - 1, roundi(f / fps / ft))].strip_edges().replace("\t", " ").split_floats(" ", false)
		var k := 0
		for b in names.size():
			var lq := Quaternion.IDENTITY; var lp: Vector3 = off[b]; var has_pos := false; var pos := Vector3.ZERO
			for ch: String in chans[b]:
				var x := v[k]; k += 1
				match ch:
					"Xposition": pos.x = x; has_pos = true
					"Yposition": pos.y = x; has_pos = true
					"Zposition": pos.z = x; has_pos = true
					"Xrotation": lq = lq * Quaternion(Vector3.RIGHT, deg_to_rad(x))
					"Yrotation": lq = lq * Quaternion(Vector3.UP, deg_to_rad(x))
					"Zrotation": lq = lq * Quaternion(Vector3.BACK, deg_to_rad(x))
			if has_pos: lp = pos
			if par[b] < 0: gq[b] = lq; gp[b] = lp
			else: gq[b] = gq[par[b]] * lq; gp[b] = gp[par[b]] + gq[par[b]] * lp
		rig.capture(c, f, func(b: int) -> Quaternion: return gq[b], gp[rig.map[0]])
	_finish(c)
	return c

## Keep quaternions on one side (clean blending) and put feet on the floor.
static func _finish(c: MotionClip) -> void:
	ArmFix.clean(c)
	for f in range(1, c.frames()):
		for b in Humanoid.N:
			var a := c.q(f - 1, b); var v := c.q(f, b)
			if a.dot(v) < 0.0: c.set_q(f, b, -v)
	ground(c)

## Lift or lower the whole clip so its lowest planted foot rests on the floor.
static func ground(c: MotionClip) -> void:
	var lows: Array[float] = []
	for f in c.frames():
		var p := c.ref_pose(f); lows.append(minf(minf(p[17].y, p[21].y), minf(p[16].y - .06, p[20].y - .06)))
	lows.sort()
	var low := lows[lows.size() / 10] + .04
	for f in c.frames(): c.hips[f].y -= low
