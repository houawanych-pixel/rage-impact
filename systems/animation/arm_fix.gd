class_name ArmFix extends RefCounted
## Cleans the arms of a motion clip. The hands and elbows stay where they are, only the roll changes:
## the elbow works as a hinge, the palm turns within what a wrist can do, and sudden flips are gone.

const SIDES := [[7, 8, 9, 1.0], [11, 12, 13, -1.0]]      # upper arm, forearm, hand, side
const ROLL_MIN := -1.75                                  # palm up
const ROLL_MAX := .45                                    # palm down and a little further

static func clean(c: MotionClip) -> void:
	var n := c.frames()
	for s: Array in SIDES:
		var sd: float = s[3]; var ax := Vector3.RIGHT * sd; var hy := Vector3.UP * -sd      # elbow hinge in the T-pose
		var up: Array[Vector3] = []; var fo: Array[Vector3] = []; var hi: Array[Vector3] = []; var wt: Array[float] = []
		for f in n:
			var u := (c.q(f, s[0]) * ax).normalized(); var d := (c.q(f, s[1]) * ax).normalized(); up.append(u); fo.append(d)
			var x := u.cross(d); var w := smoothstep(.2, .65, x.length())
			var own := c.q(f, s[0]) * hy; own = (own - u * own.dot(u)).normalized()
			if x.length() > .02:
				x = x.normalized()
				if x.dot(own) < 0.0: w = smoothstep(.6, .9, up[f].cross(d).length())      # a nearly straight arm that seems to bend backwards: noise
				own = (own * (1.0 - w) + x * w * 1.001)
			hi.append(own.normalized() if own.length() > .01 else x.normalized()); wt.append(.08 + w)
		# the roll as one running angle, measured from a direction carried along with the arm; then the smoothest line through it
		var pad := mini(n - 1, 12) if c.loop else 0; var m := n + pad * 2; var ref: Array[Vector3] = []; var an: Array[float] = []; var ww: Array[float] = []; var last := 0.0
		for i in m:
			var f := posmod(i - pad, n)
			if i == 0: ref.append(hi[f])
			else:
				var p := posmod(i - 1 - pad, n); var r := Quaternion(up[p], up[f]) * ref[-1] if up[p].dot(up[f]) > -.98 else ref[-1]; r -= up[f] * r.dot(up[f]); ref.append(r.normalized())
			var t := last + wrapf(ref[i].signed_angle_to(hi[f], up[f]) - last, -PI, PI); an.append(t); ww.append(wt[f])
			last = lerpf(last, t, clampf(wt[f] * 1.5, .05, 1.0)) if i > 0 else t
		var st := smooth(an, ww, 2.5); var sm: Array[Vector3] = []
		for f in n: sm.append(ref[f + pad].rotated(up[f], st[f + pad]))
		var roll: Array[float] = []; var qu: Array[Quaternion] = []; var qf: Array[Quaternion] = []; var sw: Array[Quaternion] = []
		for f in n:
			var h := sm[f]; var x := up[f] * sd; var y := h * -sd; var q := Basis(x, y, x.cross(y)).orthonormalized().get_rotation_quaternion(); qu.append(q)
			var fx := fo[f] * sd; var fy := y - fx * y.dot(fx); fy = fy.normalized() if fy.length() > .05 else y; var e := Basis(fx, fy, fx.cross(fy)).orthonormalized().get_rotation_quaternion(); qf.append(e)
			var r := (e.inverse() * c.q(f, s[2])).normalized(); if r.w < 0.0: r = -r
			var t := Quaternion(r.x, 0, 0, r.w); t = t.normalized() if t.length() > .05 else Quaternion.IDENTITY
			roll.append(wrapf(2.0 * atan2(t.x, t.w), -PI - .6, PI - .6)); sw.append(r * t.inverse())
		for f in n:      # middle value of 7, then a soft average
			var a: Array[float] = []
			for k in range(-3, 4): a.append(clampf(roll[posmod(f + k, n) if c.loop else clampi(f + k, 0, n - 1)], ROLL_MIN, ROLL_MAX))
			a.sort(); wt[f] = a[3]
		var rel: Array[Quaternion] = []
		for f in n:
			var t := 0.0; var z := 0.0
			for k in range(-2, 3): var w := exp(-k * k / 3.0); t += wt[posmod(f + k, n) if c.loop else clampi(f + k, 0, n - 1)] * w; z += w
			# a wrist bends about 70 degrees at most
			var b := sw[f]; if b.w < 0.0: b = -b
			var turn := b.get_angle(); if turn > .9: b = Quaternion.IDENTITY.slerp(b, .9 / turn)
			rel.append((b * Quaternion(Vector3.RIGHT, t / z)).normalized())
		for f in n:
			var v := Vector4.ZERO; var mid := rel[f]
			for k in range(-2, 3):
				var r := rel[posmod(f + k, n) if c.loop else clampi(f + k, 0, n - 1)]; v += Vector4(r.x, r.y, r.z, r.w) * exp(-k * k / 2.5) * (1.0 if r.dot(mid) >= 0.0 else -1.0)
			c.set_q(f, s[0], qu[f]); c.set_q(f, s[1], qf[f]); c.set_q(f, s[2], (qf[f] * Quaternion(v.x, v.y, v.z, v.w).normalized()).normalized())
	for f in range(1, n):
		for b in Humanoid.N:
			if c.q(f - 1, b).dot(c.q(f, b)) < 0.0: c.set_q(f, b, -c.q(f, b))

## The line that stays close to v where the weight is high and changes as little as possible in between.
static func smooth(v: Array[float], w: Array[float], stiff: float) -> Array[float]:
	var n := v.size(); var cp: Array[float] = []; var dp: Array[float] = []
	for i in n:
		var lo := -stiff if i > 0 else 0.0; var hi := -stiff if i < n - 1 else 0.0; var d := w[i] - lo - hi
		var k := d - (lo * cp[i - 1] if i > 0 else 0.0); cp.append(hi / k); dp.append((w[i] * v[i] - (lo * dp[i - 1] if i > 0 else 0.0)) / k)
	for i in range(n - 2, -1, -1): dp[i] -= cp[i] * dp[i + 1]
	return dp
