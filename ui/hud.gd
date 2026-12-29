class_name Hud extends Control
## Fight display. Layout follows the reference: both life bars meet at the clock, score over the player's bar,
## and the enemy's name and small bar float beside them.
var battle: Battle
var time_left := -1.0
var mode := "force"
var title := ""; var sub := ""; var title_t := 0.0
var _shown := {}        # fighter -> delayed bar
var _msgs: Array = []
var _combo := {"n": 0, "dmg": 0, "t": 0.0}
var versus: VersusMode          # set in one on one
var training: Callable
var show_enemy_bar := true

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func bind(b: Battle) -> void:
	battle = b
	b.hit_landed.connect(func(a: Fighter, v: Fighter, i: Dictionary) -> void:
		if a == b.player and not i.blocked: _combo = {"n": v.combo, "dmg": v.combo_dmg, "t": 1.5})
	b.message.connect(func(t: String, k: String) -> void: _msgs.append({"t": t, "k": k, "l": 1.1}); if _msgs.size() > 3: _msgs.pop_front())
func banner(t: String, s := "", l := 2.2) -> void: title = t; sub = s; title_t = l
func _process(dt: float) -> void:
	title_t = maxf(0, title_t - dt); _combo.t = maxf(0.0, _combo.t - dt)
	for m: Dictionary in _msgs.duplicate():
		m.l -= dt
		if m.l <= 0: _msgs.erase(m)
	if is_instance_valid(battle):
		for f in battle.fighters: _shown[f] = move_toward(_shown.get(f, f.hp), f.hp, dt * maxf(12.0, f.max_hp * .35)) if f.hp < _shown.get(f, f.hp) else f.hp
		for k: Variant in _shown.keys():
			if not is_instance_valid(k): _shown.erase(k)
	queue_redraw()

func _txt(p: Vector2, t: String, s: int, c := UI.PAPER, w := 800, al := 0, out := 5) -> void:
	var f := UI.font(w); var x := f.get_string_size(t, 0, -1, s).x; if al == 1: p.x -= x / 2
	elif al == 2: p.x -= x
	if out: draw_string_outline(f, p, t, 0, -1, s, out, Color(UI.INK, .85 * c.a))
	draw_string(f, p, t, 0, -1, s, c)

## Slanted life bar. flip = the right-hand one.
func _bar(p: Vector2, w: float, h: float, k: float, lag: float, flip: bool, col: Color) -> void:
	var sl := h * .8
	var quad := func(a: float, b: float, g: float) -> PackedVector2Array:
		var x0 := p.x + (w - w * b if flip else w * a); var x1 := p.x + (w - w * a if flip else w * b)
		return PackedVector2Array([Vector2(x0 - g, p.y - g), Vector2(x1 + g, p.y - g), Vector2(x1 + (sl if not flip else -sl) + g, p.y + h + g), Vector2(x0 + (sl if not flip else -sl) - g, p.y + h + g)])
	draw_colored_polygon(quad.call(0, 1, 3.0), Color("#dfe8ee")); draw_colored_polygon(quad.call(0, 1, 0.0), Color("#1b2129"))
	if lag > .003: draw_colored_polygon(quad.call(1 - lag if not flip else 1 - lag, 1, -2.0), Color("#ffe9c9", .8))
	if k > .003:
		var q: PackedVector2Array = quad.call(1 - k, 1, -2.0); var lo := col.lerp(Color("#ff2a1f"), 1.0 - clampf(k * 1.7, 0, 1))
		draw_polygon(q, PackedColorArray([lo.lightened(.35), lo.lightened(.35), lo.darkened(.12), lo.darkened(.12)]))

func _draw() -> void:
	if not is_instance_valid(battle): return
	var W := size.x; var H := size.y; var p := battle.player
	var top := Game.touch() or mode == "versus"; var y := 34.0 if top else H - 62.0
	if p and is_instance_valid(p) and mode != "training":
		var bw := minf(W * .36, 480.0); var cx := W / 2
		_bar(Vector2(cx - 62 - bw, y), bw, 20, p.hp / p.max_hp, _shown.get(p, p.hp) / p.max_hp, false, Color("#ffb52e"))
		_txt(Vector2(cx - 62 - bw, y + 46), p.data.name.to_upper(), 19, UI.PAPER, 800)
		if mode == "force": _txt(Vector2(cx - 62 - bw, y - 12 if not top else y + 68), "SCORE  %06d" % battle.score, 21, Color("#9db8ff"), 800)
		if p.charge: _txt(Vector2(cx - 70, y + 46), "CHARGED", 18, UI.ACC, 800, 2)
		var t := p.target
		if versus and is_instance_valid(versus): t = versus.foe
		if t and is_instance_valid(t) and (versus or not p.free_move) and show_enemy_bar:
			_bar(Vector2(cx + 62, y), bw, 20, t.hp / t.max_hp, _shown.get(t, t.hp) / t.max_hp, true, Color("#ff7a3a") if t.data.get("boss", false) else Color("#ffcf5a"))
			_txt(Vector2(cx + 62 + bw, y + 46), t.data.name.to_upper(), 19, UI.PAPER, 800, 2)
		if versus and is_instance_valid(versus):
			for i in VersusMode.ROUNDS:
				for sd: float in [-1.0, 1.0]:
					var c := Vector2(cx + sd * (74 + i * 24), y - 14); var on: bool = versus.wins[0 if sd < 0 else 1] > i
					draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8)]), UI.ACC if on else Color(UI.INK, .8)); draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)]), UI.PAPER, 1.5, true)
		if time_left >= 0:
			var s := ceili(time_left); _txt(Vector2(cx, y + 32), str(s), 46, Color.WHITE if s > 10 else Color("#ff5040"), 800, 1, 8)
	if p and is_instance_valid(p) and mode != "versus":
		var t := p.target
		var cam := get_viewport().get_camera_3d()
		if cam:
			for f in battle.fighters:
				if f.team == p.team or not f.alive() or p.free_move: continue
				var w3 := f.global_position + Vector3(0, 1.98 * f.data.get("height", 1.8) / 1.8 + f.air_y + f.floor_y, 0)
				if cam.is_position_behind(w3): continue
				var s := cam.unproject_position(w3)
				if f == t:
					_txt(s + Vector2(16, -8), f.data.name, 18, UI.PAPER, 600, 0, 4)
					draw_rect(Rect2(s + Vector2(16, -2), Vector2(74, 7)), Color(UI.INK, .8)); draw_rect(Rect2(s + Vector2(17, -1), Vector2(72 * f.hp / f.max_hp, 5)), Color("#ff5a34"))
					draw_colored_polygon(PackedVector2Array([s + Vector2(-7, -14), s + Vector2(7, -14), s + Vector2(0, -3)]), UI.ACC)
				else:
					draw_rect(Rect2(s + Vector2(-19, -4), Vector2(38, 5)), Color(UI.INK, .7)); draw_rect(Rect2(s + Vector2(-18, -3), Vector2(36 * f.hp / f.max_hp, 3)), Color("#d9836a"))
	if _combo.t > 0 and _combo.n > 1:
		var a := clampf(_combo.t * 2.5, 0, 1); _txt(Vector2(48, H * .40), str(_combo.n), 78, Color(UI.ACC, a), 800, 0, 10); var nx := UI.font(800).get_string_size(str(_combo.n), 0, -1, 78).x
		_txt(Vector2(58 + nx, H * .40), "HITS", 30, Color(UI.PAPER, a)); _txt(Vector2(52, H * .40 + 34), "%d damage" % _combo.dmg, 22, Color(UI.PAPER, a * .9), 600)
	for i in _msgs.size():
		var m: Dictionary = _msgs[i]; var c: Color = {"counter": Color("#ff5a4d"), "boss": Color("#ff8a3c")}.get(m.k, UI.COOL); _txt(Vector2(W - 48, H * .36 + i * 38), m.t, 32, Color(c, clampf(m.l * 3, 0, 1)), 800, 2, 7)
	if title_t > 0:
		var a := clampf(title_t * 2, 0, 1); draw_rect(Rect2(0, H * .30, W, 104 if sub != "" else 78), Color(UI.INK, .55 * a)); draw_rect(Rect2(0, H * .30, W, 3), Color(UI.ACC, a))
		_txt(Vector2(W / 2, H * .30 + 56), title, 50, Color(UI.PAPER, a), 800, 1, 0)
		if sub != "": _txt(Vector2(W / 2, H * .30 + 88), sub, 22, Color(UI.PAPER, a * .85), 600, 1, 0)
	if training.is_valid(): training.call(self)
