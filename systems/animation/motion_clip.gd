class_name MotionClip extends Resource
## One motion, stored on the shared humanoid standard (never tied to one character).
## rot: frames x 22 quaternions = turn away from a T-pose, in body space (+Z forward, +X left).
## hips: hip position in hip-heights, including the travel over the floor.

@export var id := ""
@export var category := "misc"
@export var fps := 30.0
@export var loop := false
@export var rot: PackedFloat32Array
@export var hips: PackedVector3Array
@export var source := ""
@export var license := ""
## Set by analyze(): which limb strikes, when, how far and how high (in hip-heights).
@export var strike_limb := ""
@export var strike_time := 0.0
@export var strike_reach := 0.0
@export var strike_height := 0.0

func frames() -> int: return hips.size()
func length() -> float: return maxf(0.0, (hips.size() - (0 if loop else 1)) / fps)

func q(f: int, b: int) -> Quaternion:
	var o := (f * Humanoid.N + b) * 4
	return Quaternion(rot[o], rot[o + 1], rot[o + 2], rot[o + 3])

func set_q(f: int, b: int, v: Quaternion) -> void:
	var o := (f * Humanoid.N + b) * 4
	rot[o] = v.x; rot[o + 1] = v.y; rot[o + 2] = v.z; rot[o + 3] = v.w

func trimmed(from: float, to: float) -> MotionClip:
	var a := clampi(roundi(from * fps), 0, frames() - 1)
	var b := clampi(roundi(to * fps), a + 1, frames() - 1)
	var c: MotionClip = duplicate()
	c.rot = rot.slice(a * Humanoid.N * 4, (b + 1) * Humanoid.N * 4)
	c.hips = hips.slice(a, b + 1)
	var o := c.hips[0]
	for i in c.hips.size(): c.hips[i] -= Vector3(o.x, 0, o.z)
	return c

func turned(deg: float) -> MotionClip:
	var c: MotionClip = duplicate(); var y := Quaternion(Vector3.UP, deg_to_rad(deg))
	c.rot = rot.duplicate(); c.hips = hips.duplicate()
	for f in frames():
		for b in Humanoid.N: c.set_q(f, b, y * q(f, b))
		c.hips[f] = y * hips[f]
	return c

func mirrored() -> MotionClip:
	var c: MotionClip = duplicate()
	c.rot = rot.duplicate(); c.hips = hips.duplicate()
	for f in frames():
		for b in Humanoid.N:
			var v := q(f, Humanoid.MIRROR[b]); c.set_q(f, b, Quaternion(v.x, -v.y, -v.z, v.w))
		c.hips[f].x = -hips[f].x
	if strike_limb != "": c.strike_limb = ("R" if strike_limb[0] == "L" else "L") + strike_limb[1]
	return c

## Make a loop meet itself: fades the last few frames into the first ones.
func make_loop(blend := 6) -> void:
	loop = true
	var n := frames(); blend = mini(blend, n / 3)
	var drift := hips[n - 1] - hips[0]; drift.y = 0
	for f in n: hips[f] -= drift * (float(f) / (n - 1))
	for i in blend:
		var f := n - blend + i; var k := float(i + 1) / (blend + 1)
		for b in Humanoid.N: set_q(f, b, q(f, b).slerp(q(0, b), k))
		hips[f] = hips[f].lerp(hips[0], k)

## Joint positions on the reference body.
func ref_pose(f: int) -> Array[Vector3]:
	var p: Array[Vector3] = []; p.resize(Humanoid.N); p[0] = hips[f]
	for b in range(1, Humanoid.N):
		var par := Humanoid.PARENT[b]
		p[b] = p[par] + q(f, par) * Humanoid.REF[b]
	return p

## Finds the hit: the limb that is furthest forward right after moving fastest.
func analyze(limb_hint := "") -> void:
	var n := frames(); if n < 4: return
	var best := -1.0
	var poses := []
	for f in n: poses.append(ref_pose(f))
	for l: String in Humanoid.LIMB:
		if limb_hint != "" and l != limb_hint: continue
		var b: int = Humanoid.LIMB[l]
		var kick := l[1] == "K"
		for f in range(1, n - 1):
			var p: Vector3 = poses[f][b] - poses[f][0]
			var ext := Vector2(p.x, p.z).length()
			var before: Vector3 = poses[f - 1][b] - poses[f - 1][0]; var after: Vector3 = poses[f + 1][b] - poses[f + 1][0]
			if Vector2(before.x, before.z).length() > ext or Vector2(after.x, after.z).length() > ext: continue
			var sp := 0.0
			for g in range(maxi(1, f - 6), f + 1): sp = maxf(sp, poses[g][b].distance_to(poses[g - 1][b]) * fps)
			var h: float = poses[f][b].y
			if kick and h < .3 and limb_hint == "": continue
			var score := ext * (sp if sp < 12.0 else 12.0) * (0.75 if kick else 1.0) * (1.0 + 0.25 * signf(p.z))
			if score > best:
				best = score; strike_limb = l; strike_time = f / fps; strike_reach = maxf(ext, p.z); strike_height = h
