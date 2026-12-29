class_name Pad extends RefCounted
## One fighter's controls. The player, the AI and training playback all fill in the same pad.

const B1 := 1; const B2 := 2; const B3 := 4; const B4 := 8
var move := Vector2.ZERO        # x = right, y = up on the screen (free movement)
var rel := "n"                  # n f b l r, as seen in the fight
var crouch := false
var guard := false
var run := false
var jump := false               # pressed this tick
var held := 0
var history: Array = []         # [{t, dir, btn}] newest last
var tick := 0
var _press := 0
var _press_t := -99
var _last_rel := "n"
var _taps: Array = []           # [[dir, tick]]
var consumed := false
var hard := false                # the last press was a Hard button
var strict := false              # AI: never merge two separate presses into one

const BUFFER := 9               # frames a press stays alive
const PLINK := 3                # frames allowed between two buttons pressed together

func step(buttons: int) -> void:
	tick += 1
	var new := buttons & ~held
	held = buttons
	if new:
		_press = (_press | new) if tick - _press_t <= PLINK and not consumed and not strict else new
		_press_t = tick; consumed = false
	if rel != _last_rel:
		_taps.append([rel, tick]); if _taps.size() > 8: _taps.pop_front()
		_last_rel = rel
	if new or history.is_empty() or history[-1].dir != dir_name():
		history.append({"t": tick, "dir": dir_name(), "btn": new}); if history.size() > 24: history.pop_front()

static func popc(b: int) -> int: return (b & 1) + (b >> 1 & 1) + (b >> 2 & 1) + (b >> 3 & 1)

func dir_name() -> String:
	if crouch: return "d" + (rel if rel in ["f", "b"] else "")
	return rel

func pressed() -> int:
	return 0 if consumed or tick - _press_t > BUFFER else _press

## Two buttons rarely land on the same frame, so single presses wait a moment.
func settled() -> bool: return popc(_press) > 1 or tick - _press_t >= 2
func use() -> void: consumed = true
func clear() -> void: consumed = true; _taps.clear()

func double_tap(d: String, window := 16) -> bool:
	# d, something else, d
	if rel != d or _taps.size() < 3: return false
	var a: Array = _taps[-1]; var b: Array = _taps[-3]
	return a[0] == d and b[0] == d and a[1] == tick and a[1] - b[1] <= window

func forward_then_crouch() -> bool:
	for t: Array in _taps:
		if t[0] == "f" and tick - t[1] <= 14: return true
	return rel == "f"
