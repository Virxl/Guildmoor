extends VBoxContainer
## A sheet on a phone. Closing it pauses a descent. Only Go home ends it early.
const Depths = preload("res://play/depths.gd")
const WATER := Color("81e9e0")
const ROSE := Color("ff8289")
const STONE := Color("404760")
var depths: Depths
var panels: Panels
var chosen := -1
var paths := []
var hearts: Life
var enter: Button
var compact := false
var detail: Label
var options := []

func _init(d: Depths, p: Panels) -> void:
	depths = d; panels = p
	compact = not Phone.tall_ and p.glass().y < 510
	add_theme_constant_override("separation", 5 if compact else 10)
	if not Phone.tall_: custom_minimum_size.x = 440
	var header := Kit.row(8); add_child(header)
	var active := not d.run.is_empty()
	var title := Kit.text("Floor %d" % d.run.at if active else "The Depths", 24, Pal.CREAM, "serif")
	title.size_flags_vertical = SIZE_SHRINK_CENTER
	header.add_child(title); header.add_child(Kit.push())
	var best := Kit.text("Best %d" % d.record, 15, Pal.GOLD_L, "bold")
	best.size_flags_vertical = SIZE_SHRINK_CENTER; header.add_child(best)
	var back := Kit.button("Go home" if active else "Close", "soft", 15)
	back.name = "Home"; back.custom_minimum_size.y = 46; back.pressed.connect(_back); header.add_child(back)
	if active: _floor()
	else: _camp()

func _line(s: String, z := 16, color := Pal.CREAM, bold := false) -> Label:
	var l := Kit.wrap(s, z, color, "bold" if bold else "sans")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(l)
	return l

func _camp() -> void:
	var d := depths
	if d.last.is_empty():
		var gate := Gate.new(5, true, false, Kit.motion)
		gate.custom_minimum_size.y = 82 if compact else 158
		add_child(gate)
		_line("10 hearts to spend. Keep every find.", 18, Pal.GOLD_L, true)
		_line("Choose a door, then enter. Costlier doors pay more. Springs restore 2 hearts. Beat a guardian every 10 floors to save your place.")
		_line("Leave a lantern for your guild. Find one for an extra heart, up to twice per run.", 15, WATER)
	else:
		_line("%s   ·   Cleared %d" % [d.last.reason, d.last.at], 19, Pal.GOLD_L, true)
		_line("You brought home", 15, Pal.MUTED)
		_line(_loot(d.last), 18, Pal.CREAM, true)
		if d.last.lamp: _line("Your lantern shines on floor %d" % d.last.lamp, 16, WATER)
	if d.thanks != "": _line(d.thanks, 15, Pal.GOLD_L)
	_line("%d / 6 runs   ·   One new run daily" % d.runs, 15, Pal.MUTED)
	enter = Kit.button("Start at floor %d" % (d.checkpoint() + 1) if d.runs else "Back to town", "go", 18)
	enter.name = "Begin"; enter.custom_minimum_size.y = 54; enter.pressed.connect(_begin); add_child(enter)
	var initial := d.runs
	panels.live.append(func() -> void:
		d.refresh()
		if d.runs != initial: panels.open.call_deferred("depths"))

func _loot(r: Dictionary) -> String:
	var s: Array[String] = []
	if r.gold > 0: s.append(Kit.cash(r.gold))
	for m: String in r.bag: s.append("%d %s" % [r.bag[m], Armory.name_of(m)])
	return "No loot yet" if s.is_empty() else "  ·  ".join(s)

func _floor() -> void:
	var d := depths
	hearts = Life.new(); hearts.left = d.run.hearts; add_child(hearts)
	if d.run.at % 10 == 0:
		var rare := d.bonus()
		_line("Guardian   ·   " + ("+1 " + Armory.name_of(rare) if rare != "" else "Checkpoint"), 16, Pal.GOLD_L, true)
	elif d.run.note != "": _line(d.run.note, 15, WATER, true)
	else: _line("All loot is yours to keep", 15, WATER)
	var row := Kit.row(10); add_child(row)
	options = d.doors()
	for i in options.size():
		var q: Dictionary = options[i]
		var b := PathDoor.new(q, compact, q.cost > d.run.hearts, Kit.motion)
		b.name = "Door%d" % i; b.pressed.connect(_select.bind(i))
		row.add_child(b); paths.append(b)
	detail = _line("", 14, Pal.MUTED)
	enter = Kit.button("Choose a door", "go", 17)
	enter.name = "Enter"; enter.custom_minimum_size.y = 50 if compact else 56
	enter.disabled = true; enter.pressed.connect(_step); add_child(enter)
	_detail()
	if options.size() == 1: _select(0)

func _detail() -> void:
	detail.text = "Bag   ·   " + _loot(depths.run)

func _select(i: int) -> void:
	chosen = i
	for n in paths.size(): paths[n].pick(n == i)
	var d: Dictionary = options[i]; hearts.cost = d.cost; hearts.queue_redraw()
	enter.disabled = false
	enter.text = "Drink at the spring" if d.spring else "Enter for %d heart%s" % [d.cost, "" if d.cost == 1 else "s"] if d.cost else "Enter for free"
	panels.wants.emit("sound", "tick")

func _step() -> void:
	if chosen < 0 or not depths.enter(chosen): return
	var guard: bool = options[chosen].guardian
	Phone.buzz("good" if guard else "buy")
	_redraw("goal" if guard else "bag" if options[chosen].mat != "" else "coin")

func _redraw(sound: String) -> void:
	panels.wants.emit("sound", sound); panels.wants.emit("save", null)
	panels.open("depths")

func _back() -> void:
	if depths.run.is_empty(): panels.shut(); return
	depths.finish(); _redraw("page")

func _begin() -> void:
	if depths.runs == 0:
		panels.shut(); panels.wants.emit("page", "yard"); return
	if depths.begin(): _redraw("page")

class Life extends Control:
	var left := 10
	var cost := 0
	func _init() -> void:
		custom_minimum_size.y = 29; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var gap := minf(33, size.x / 10.0)
		for i in 10:
			var p := Vector2(size.x / 2 + (i - 4.5) * gap, 14)
			var color := ROSE if i < left - cost else Pal.GOLD_L if i < left else STONE
			var points := PackedVector2Array()
			for k in 41:
				var t := k * TAU / 40
				points.append(p + Vector2(16 * pow(sin(t), 3), -13 * cos(t) + 5 * cos(2*t) + 2 * cos(3*t) + cos(4*t)) * minf(0.7, gap / 42))
			if i < left - cost: draw_colored_polygon(points.slice(0, 40), color)
			draw_polyline(points, color, 1.8, true)

class PathDoor extends BaseButton:
	var selected := false
	var color: Color
	func _init(d: Dictionary, compact_: bool, blocked: bool, motion: bool) -> void:
		disabled = blocked; focus_mode = FOCUS_NONE; clip_contents = true
		size_flags_horizontal = SIZE_EXPAND_FILL; Kit.give(self)
		color = WATER if d.spring else Pal.GOLD_L if d.guardian else [Color("ffae8c"), Color("c8adff"), Color("8fdafa")][d.weak]
		var v := Kit.col(3); v.mouse_filter = MOUSE_FILTER_IGNORE
		var m := Kit.pad(v, 6, 7, 6, 9); m.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(m); m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		var gate := Gate.new(d.monster, d.guardian, d.spring, motion and not blocked)
		gate.custom_minimum_size.y = 62 if compact_ else 134 if Phone.tall_ else 92
		v.add_child(gate)
		var price := "%d heart%s" % [d.cost, "" if d.cost == 1 else "s"]
		_label(v, "Spring" if d.spring else "Weak to " + Depths.WEAK[d.weak], 14, color)
		_label(v, "Needs " + price if blocked else price if d.cost else "Free", 17, ROSE if d.cost else WATER)
		_label(v, "+2 hearts" if d.spring else "+%d min gold" % d.count if d.mat == "" else "+%d %s" % [d.count, Armory.name_of(d.mat)], 16, Pal.GOLD_L)
		_label(v, "Ahead   " + d.ahead, 14, Pal.MUTED)
		custom_minimum_size = Vector2(0, gate.custom_minimum_size.y + 116)
		if blocked: modulate = Color(0.74, 0.74, 0.78)
	func _label(v: VBoxContainer, s: String, z: int, c: Color) -> void:
		var l := Kit.text(s, z, c, "bold" if z > 14 else "sans")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.clip_text = true; v.add_child(l)
	func pick(on: bool) -> void: selected = on; queue_redraw()
	func _draw() -> void:
		var style := Kit.flat(Color("303043") if selected else Color("161c31"), 13, Pal.GOLD_L if selected else STONE)
		if selected: style.set_border_width_all(3)
		draw_style_box(style, Rect2(Vector2.ZERO, size))

class Gate extends Control:
	var monster: Monster
	var spring := false
	var tint: Color
	func _init(index: int, guardian: bool, water: bool, motion: bool) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; spring = water
		tint = WATER if water else Pal.GOLD_L if guardian else Color("9385da")
		if not spring:
			monster = Monster.new().make(["goblin", "spider", "serpent", "troll", "skeleton", "dragon"][index], guardian)
			add_child(monster); resized.connect(_fit)
		set_process(motion and not spring)
	func _fit() -> void:
		var s := minf(size.y * 0.76 / Monster.TOPS[monster.kind], size.x * 0.77 / 180.0)
		monster.position = Vector2(size.x * 0.5, size.y * 0.91); monster.scale = Vector2.ONE * s
	func _process(delta: float) -> void: monster.step(delta)
	func _draw() -> void:
		var r := minf(size.y * 0.43, size.x * 0.32)
		var o := Vector2(size.x / 2, size.y * 0.52)
		for i in 11:
			var a := PI + PI * i / 11
			draw_arc(o, r, a + 0.014, a + PI / 11 - 0.014, 9, STONE.lightened(0.15 if i == 5 else 0.04), r * 0.18, true)
		for sign_: int in [-1, 1]:
			var x := o.x + sign_ * r
			draw_line(Vector2(x, o.y), Vector2(x, size.y), STONE, r * 0.18)
			draw_rect(Rect2(x - r * 0.15, o.y, r * 0.3, r * 0.1), tint)
		for j in 12: draw_circle(o, r * (1.0 - j / 13.0), Color(tint, 0.042))
		draw_line(Vector2(o.x - r, size.y - 2), Vector2(o.x + r, size.y - 2), tint, 2)
		if spring:
			for k in 4:
				var p := o + Vector2(0, r * (0.24 + k * 0.17))
				draw_line(p - Vector2(r * (0.7 - k * 0.1), 0), p + Vector2(r * (0.7 - k * 0.1), 0), WATER, 3, true)
			draw_colored_polygon(Kit.star(o - Vector2(0, r * 0.25), r * 0.35), Pal.CREAM)
