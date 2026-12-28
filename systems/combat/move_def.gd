class_name MoveDef extends RefCounted
## A move is plain data (see data/moves/*.json). complete() fills in everything a short entry leaves out,
## measuring reach, timing and height from the animation itself.
##
## Notation:  1 = left punch  2 = right punch  3 = left kick  4 = right kick
##   f b d u = forward back crouch jump   df = crouch+forward   ff = dash   cd = crouch dash
##   ws = while rising   ss = sidestep   run = running   "1,2" = follow-up of "1"

const HEIGHTS := ["high", "mid", "low", "overhead"]
const RESULTS := ["stun", "launch", "knock", "sweep", "crumple", "spin", "slam"]

static func complete(m: Dictionary, char_id: String) -> void:
	m.character = char_id
	var c: MotionClip = Lib.clip(m.get("clip", ""))
	var limb: String = m.get("limb", c.strike_limb if c else "RP")
	var kick := limb.length() > 1 and limb[1] == "K"
	var cmd := parse(m.get("input", "")); m.cmd_dir = cmd.dir; m.cmd_btn = cmd.btn
	_d(m, "name", m.id); _d(m, "input", ""); _d(m, "category", "kick" if kick else "punch"); _d(m, "limb", limb)
	_d(m, "startup", 16 if kick else 12); _d(m, "active", 3); _d(m, "recovery", 24 if kick else 18)
	_d(m, "damage", 16 if kick else 9); _d(m, "height", "mid"); _d(m, "result", "stun")
	_d(m, "on_hit", 3); _d(m, "on_block", -10 if kick else -4)
	var ht: float = Lib.fighter(char_id).get("height", 1.8)
	_d(m, "reach", snappedf((c.strike_reach if c and c.strike_reach > 0 else .8) * .95 * ht / 1.8 + .12, .01))
	_d(m, "width", .34); _d(m, "lunge", 1.15 if m.cmd_dir in ["u", "run"] or m.has("hop") else .45); _d(m, "travel", 1.0)
	_d(m, "push", .35 if kick else .2); _d(m, "launch", [6.2, .5]); _d(m, "tracking", 3.5 if float(m.width) >= .5 else .35)
	_d(m, "speed", 1.45); _d(m, "sfx", "heavy" if int(m.damage) >= 18 else "light"); _d(m, "fx", "heavy" if int(m.damage) >= 18 else "light"); _d(m, "shake", .05 if int(m.damage) >= 18 else 0.0)
	var hit: float = m.get("clip_hit", c.strike_time if c else .3)
	m.clip_hit = hit
	_d(m, "clip_start", snappedf(maxf(0.0, hit - float(m.startup) / 60.0 * float(m.speed)), .001))
	_d(m, "clip_end", snappedf(c.length() if c else hit + .4, .001))
	var bh: float = (c.strike_height if c and c.strike_height > 0 else 1.2) * .95 * ht / 1.8
	_d(m, "box_y", snappedf(clampf(bh, .15, 1.8), .01)); _d(m, "box_h", .5)
	_d(m, "cancel", int(m.startup) + int(m.active) + 1); _d(m, "window", total(m) - 2)

static func _d(m: Dictionary, k: String, v: Variant) -> void:
	if not m.has(k): m[k] = v

static func total(m: Dictionary) -> int: return int(m.startup) + int(m.active) + int(m.recovery)

## Animation time for a fight frame: the hit pose always lands on the first active frame.
static func clip_time(m: Dictionary, frame: float) -> float:
	var s := float(m.startup)
	if frame <= s: return lerpf(m.clip_start, m.clip_hit, pow(frame / s, 1.15))
	var hold := minf(frame - s, float(m.active)) * .35
	var after := maxf(0.0, frame - s - float(m.active))
	var left: float = maxf(.05, float(m.clip_end) - float(m.clip_hit))
	var rate := clampf(left / (float(m.recovery) / 60.0 + .1), .8, 1.7)
	return minf(float(m.clip_end), float(m.clip_hit) + (hold + after) / 60.0 * rate)

## Splits "df+2" / "1,2" / "ss+3+4" into {dir, btn}. For strings only the last step counts.
static func parse(input: String) -> Dictionary:
	var last := input.get_slice(",", input.get_slice_count(",") - 1).strip_edges()
	var dir := "n"; var btn := 0
	for p in last.split("+"):
		if p.is_valid_int():
			for ch in p: btn |= 1 << (int(ch) - 1)
		else: dir = p
	return {"dir": dir, "btn": btn, "steps": input.get_slice_count(",")}
