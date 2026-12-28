class_name Humanoid extends RefCounted
## The shared 22-bone humanoid standard. Any skeleton (Tripo, Mixamo, Quaternius, CMU,
## clip2motion...) is matched to these names, so one clip can play on every fighter.

const BONES: Array[String] = ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes",
	"RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes"]
const PARENT: Array[int] = [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 3, 10, 11, 12, 0, 14, 15, 16, 0, 18, 19, 20]
const N := 22
## bone -> child used to read the direction it points in
const AIM := {7: 8, 8: 9, 11: 12, 12: 13, 14: 15, 15: 16, 18: 19, 19: 20, 16: 17, 20: 21}
const MIRROR: Array[int] = [0, 1, 2, 3, 4, 5, 10, 11, 12, 13, 6, 7, 8, 9, 18, 19, 20, 21, 14, 15, 16, 17]
## Reference proportions (hip height = 1) for measuring clips without a model.
const REF: Array[Vector3] = [Vector3(0, 1, 0), Vector3(0, .1, 0), Vector3(0, .13, 0), Vector3(0, .13, 0), Vector3(0, .17, 0), Vector3(0, .1, 0),
	Vector3(.05, .12, 0), Vector3(.13, 0, 0), Vector3(.29, 0, 0), Vector3(.27, 0, 0),
	Vector3(-.05, .12, 0), Vector3(-.13, 0, 0), Vector3(-.29, 0, 0), Vector3(-.27, 0, 0),
	Vector3(.1, -.05, 0), Vector3(0, -.43, 0), Vector3(0, -.44, 0), Vector3(0, -.06, .15),
	Vector3(-.1, -.05, 0), Vector3(0, -.43, 0), Vector3(0, -.44, 0), Vector3(0, -.06, .15)]

const LIMB := {"LP": 9, "RP": 13, "LK": 16, "RK": 20}

static func t_dir(b: int) -> Vector3:
	match b:
		7, 8: return Vector3.RIGHT
		11, 12: return Vector3.LEFT
		14, 15, 18, 19: return Vector3.DOWN
	return Vector3.BACK

## Match bone names to the standard. Returns Array[int] (source bone index or -1).
static func map_names(names: Array, parents: Array) -> Array[int]:
	var out: Array[int] = []; out.resize(N); out.fill(-1)
	var spines: Array[int] = []
	for i in names.size():
		var raw := String(names[i])
		if raw.contains(":"): raw = raw.get_slice(":", raw.get_slice_count(":") - 1)
		raw = raw.replace("mixamorig", "").replace("DEF-", "").replace("Bip01", "").replace("Bip001", "").replace("CC_Base_", "").replace("ORG-", "")
		var low := raw.to_lower()
		var side := ""
		if low.begins_with("left"): side = "Left"; low = low.substr(4)
		elif low.begins_with("right"): side = "Right"; low = low.substr(5)
		elif low.begins_with("l_") or low.begins_with("l "): side = "Left"; low = low.substr(2)
		elif low.begins_with("r_") or low.begins_with("r "): side = "Right"; low = low.substr(2)
		else:
			for s: Array in [["left", "Left"], ["right", "Right"], [".l", "Left"], [".r", "Right"], ["_l", "Left"], ["_r", "Right"], ["-l", "Left"], ["-r", "Right"]]:
				if low.ends_with(s[0]): side = s[1]; low = low.substr(0, low.length() - s[0].length()); break
		var core := ""
		for ch in low:
			if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"): core += ch
		var name := ""
		if side == "":
			if core in ["hips", "hip", "pelvis"]: name = "Hips"
			elif core in ["neck", "neck1", "neck01", "necktwist01"]: name = "Neck"
			elif core == "head": name = "Head"
			elif core.begins_with("spine") or core in ["waist", "lowerback", "chest", "upperchest", "torso", "abdomen"]: spines.append(i)
		else:
			match core:
				"shoulder", "clavicle", "collar", "collarbone": name = "Shoulder"
				"upperarm", "arm", "uparm": name = "UpperArm"
				"lowerarm", "forearm", "elbow": name = "LowerArm"
				"hand", "wrist": name = "Hand"
				"upperleg", "upleg", "thigh": name = "UpperLeg"
				"lowerleg", "leg", "calf", "shin", "knee": name = "LowerLeg"
				"foot", "ankle": name = "Foot"
				"toes", "toe", "toebase", "ball": name = "Toes"
			if name != "": name = side + name
		if name != "":
			var k := BONES.find(name)
			if out[k] < 0: out[k] = i
	var depth := func(b: int) -> int:
		var d := 0
		while b >= 0: b = parents[b]; d += 1
		return d
	spines.sort_custom(func(a: int, b: int) -> bool: return depth.call(a) < depth.call(b))
	# drop spine-named bones that sit above the hips
	if out[0] >= 0: spines = spines.filter(func(b: int) -> bool: return depth.call(b) > depth.call(out[0]))
	match spines.size():
		0: pass
		1: out[3] = spines[0]
		2: out[1] = spines[0]; out[3] = spines[1]
		_: out[1] = spines[0]; out[2] = spines[spines.size() / 2]; out[3] = spines[-1]
	return out

static func missing(map: Array[int]) -> Array[String]:
	var m: Array[String] = []
	for i in [0, 5, 7, 8, 11, 12, 14, 15, 18, 19]:
		if map[i] < 0: m.append(BONES[i])
	return m
