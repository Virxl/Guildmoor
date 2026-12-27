extends VBoxContainer
## The Depths: the camp before a descent, the relics to choose from, the doors of a floor, and the journal. Closing it pauses a descent. Only Go home ends it early.
## What happens is decided in play/depths.gd before anything moves here, so nothing is lost when the page is shut in the middle of a fight.
const Depths = preload("res://play/depths.gd")
const Scene = preload("res://ui/depths_scene.gd")
const ROSE := Color("ff8289")
const WATER := Color("81e9e0")
const STONE := Color("404760")
const WEAK: Array[Color] = [Color("ffae8c"), Color("c8adff"), Color("8fdafa")]
const SIGN: Array[String] = ["sword", "staff", "shield"]
static var journal := false          # the page is made anew each time, this says which side of it
static var times := 1
var depths: Depths
var panels: Panels
var chosen := -1
var cards := []
var hearts: Life
var enter: Button
var compact := false
var detail: Label
var options := []
var gate: Scene
var busy := false

func _init(d: Depths, p: Panels) -> void:
	depths = d; panels = p
	compact = not Phone.tall_ and p.glass().y < 510
	add_theme_constant_override("separation", 5 if compact else 10)
	if not Phone.tall_: custom_minimum_size.x = 440
	var active := not d.run.is_empty()
	if active: journal = false
	var header := Kit.row(8); add_child(header)
	var names := Kit.col(0); names.size_flags_vertical = SIZE_SHRINK_CENTER; names.size_flags_horizontal = SIZE_EXPAND_FILL; header.add_child(names)
	names.add_child(Kit.text("Floor %d" % d.run.at if active else "Journal" if journal else Depths.words.title, 24, Pal.CREAM, "serif"))
	var under := Kit.text(Depths.zone_name(d.run.at) if active else "Best floor %d" % d.record if d.record else "Below the second boss", 14, Color(Depths.zone(d.run.at).tint) if active else Pal.GOLD_L); under.clip_text = true; names.add_child(under)
	if not active and not journal: _head_button(header, "Journal", "Journal", func() -> void: journal = true; _redraw("page"))
	_head_button(header, "Go home" if active else "Back" if journal else "Close", "Home", _back)
	if journal: _journal()
	elif not active: _camp()
	elif d.run.due > 0: _relics()
	else: _floor()

func _head_button(on: Control, s: String, name_: String, act: Callable) -> void:
	var b := Kit.button(s, "soft", 15); b.name = name_; b.custom_minimum_size.y = 46; b.pressed.connect(act); on.add_child(b)
func _line(s: String, z := 16, color := Pal.CREAM, bold := false) -> Label:
	var l := Kit.wrap(s, z, color, "bold" if bold else "sans")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(l)
	return l
func _scene(f: int, door: Dictionary, tall: float) -> Scene:
	var s := Scene.new(Depths.zone(f), door, Kit.motion); s.custom_minimum_size.y = tall; return s


# ---- before and after

func _camp() -> void:
	var d := depths; var from := d.checkpoint() + 1; var z := Depths.zone(from)
	add_child(_scene(from, {kind = "guardian", monster = z.kind}, 76.0 if compact else 168.0 if Phone.tall_ else 110.0))
	if d.last.is_empty():
		if d.record == 0:
			for s: String in Depths.words.how: _line(s, 15)
		else:
			_line("%s, floors %d to %d" % [Depths.zone_name(from), from, from + 9], 18, Color(z.tint), true); _line(z.rule, 15)
	else:
		var l := d.last; var new_: bool = l.at > l.was
		_line("New best: floor %d" % l.at if new_ else "%s on floor %d" % [l.reason, l.at], 20, Pal.GOLD_L, true)
		_line("%d floor%s cleared. You brought home:" % [l.at - l.start, "" if l.at - l.start == 1 else "s"], 15, Pal.MUTED)
		_line(_loot(l), 17, Pal.CREAM, true)
		var fresh: Array = Depths.data.relics.filter(func(x: Dictionary) -> bool: return x.floor > l.was and x.floor <= l.at)
		if not fresh.is_empty(): _line("New relic to find: " + ", ".join(fresh.map(func(x: Dictionary) -> String: return x.name)), 15, Pal.GOLD_L)
		if l.lamp: _line("Your lantern shines on floor %d" % l.lamp, 15, WATER)
	if d.thanks != "": _line(d.thanks, 15, Pal.GOLD_L)
	var lamps := d.lamps()
	if not lamps.is_empty(): _line("Lanterns of your guild: " + ", ".join(lamps.slice(0, 3).map(func(x: Array) -> String: return "%s on %d" % x)), 14, WATER)
	if d.picks > 0: _line("You may pick one more relic this time", 15, Pal.GOLD_L)
	var most := mini(Depths.TIMES, d.runs) if d.record else 1; times = clampi(times, 1, maxi(1, most))
	if most > 1:
		_line("Put saved runs together for more loot from one descent", 14, Pal.MUTED)
		var row := Kit.row(8); add_child(row)
		for n in range(1, most + 1):
			var t := Kit.button("1 run" if n == 1 else "%d runs, %dx" % [n, n], "pay" if n == times else "soft", 15); t.name = "Times%d" % n; t.custom_minimum_size.y = 46; t.size_flags_horizontal = SIZE_EXPAND_FILL
			t.pressed.connect(func() -> void: times = n; _redraw("tick")); row.add_child(t)
	enter = Kit.button("Go down to floor %d" % from if d.runs else "Back to town", "go", 18)
	enter.name = "Begin"; enter.custom_minimum_size.y = 54; enter.pressed.connect(_begin); add_child(enter)
	_line("%d of %d runs. One more every day." % [d.runs, d.cap()] if d.runs <= d.cap() else "%d runs" % d.runs, 14, Pal.MUTED)
	var initial := d.runs
	panels.live.append(func() -> void:
		d.refresh()
		if d.runs != initial: panels.open.call_deferred("depths"))

func _loot(r: Dictionary) -> String:
	var s: Array[String] = []
	if r.gold > 0: s.append(Kit.cash(r.gold))
	for m: String in r.bag: s.append("%d %s" % [r.bag[m], Armory.name_of(m)])
	return "Nothing yet" if s.is_empty() else ", ".join(s)


# ---- what there is to find, and what was found

func _journal() -> void:
	var d := depths; var n := d.sum
	_line("%d descents, %d floors, %d guardians, %d lanterns found" % [n.trips, n.floors, n.guards, n.lamps], 14, Pal.MUTED)
	var zones := GridContainer.new(); zones.columns = 3; add_child(zones); for k in ["h_separation", "v_separation"]: zones.add_theme_constant_override(k, 8)
	for i in Depths.data.zones.size():
		var z: Dictionary = Depths.data.zones[i]; var been: bool = d.record >= i * Depths.ZONE; var won: bool = d.record >= (i + 1) * Depths.ZONE
		var v := Kit.col(2); v.size_flags_horizontal = SIZE_EXPAND_FILL; zones.add_child(v)
		var s := _scene(i * Depths.ZONE + 1, {kind = "guardian", monster = z.kind} if been else {kind = "dark"}, 58.0 if compact else 78.0); s.still = true; v.add_child(s)
		for q: Array in [[z.name if been else "Floor %d" % (i * Depths.ZONE + 1), Color(z.tint) if been else Pal.FAINT], [z.guard if won else "Guardian" if been else "Not found", Pal.CREAM if won else Pal.FAINT]]:
			var l := Kit.wrap(q[0], 14, q[1]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	_line("Relics", 17, Pal.CREAM, true)
	for x: Dictionary in Depths.data.relics:
		var on := d.known(x); var h := Kit.row(12); add_child(h); var icon := Relic.new(x.id, on); icon.custom_minimum_size = Vector2(40, 40); h.add_child(icon)
		var v := Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(v)
		v.add_child(Kit.text(x.name if on else "Unknown relic", 15, Pal.CREAM if on else Pal.FAINT, "bold")); v.add_child(Kit.wrap(x.text if on else "Beat the guardian on floor %d." % x.floor, 14, Pal.MUTED if on else Pal.FAINT))


# ---- a relic to take along

func _relics() -> void:
	var d := depths; options = d.offer()
	if d.run.note != "": _line(d.run.note, 15, WATER, true)
	_line("Pick a relic for this descent", 18, Pal.GOLD_L, true)
	for i in options.size():
		var x: Dictionary = options[i]; var c := Card.new(64.0 if compact else 78.0); c.name = "Relic%d" % i; c.pressed.connect(_select.bind(i)); cards.append(c); add_child(c)
		var icon := Relic.new(x.id, true); icon.custom_minimum_size = Vector2(50, 50); c.line.add_child(icon)
		var v := Kit.col(1); v.mouse_filter = MOUSE_FILTER_IGNORE; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; c.line.add_child(v)
		v.add_child(Kit.text(x.name, 17, Pal.CREAM, "bold")); var t := Kit.wrap(x.text, 14, Pal.MUTED); t.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(t)
	_carried()
	_button("Choose a relic")

func _button(s: String) -> void:
	enter = Kit.button(s, "go", 17); enter.name = "Enter"; enter.custom_minimum_size.y = 50 if compact else 56
	enter.disabled = true; enter.pressed.connect(_step); add_child(enter)
## What you carry. A tap says what it does.
func _carried() -> void:
	if depths.run.relics.is_empty(): return
	var row := Kit.row(8); row.alignment = BoxContainer.ALIGNMENT_CENTER; add_child(row)
	for id_: String in depths.run.relics:
		var b := Relic.new(id_, true); b.custom_minimum_size = Vector2(46, 44); b.mouse_filter = MOUSE_FILTER_STOP; row.add_child(b)
		b.pressed.connect(func() -> void: if detail: var x := Depths.relic(id_); detail.text = "%s: %s" % [x.name, x.text]; detail.add_theme_color_override("font_color", Pal.CREAM))


# ---- a floor

func _floor() -> void:
	var d := depths; options = d.doors(); var guard: bool = options[0].kind == "guardian"; var z := Depths.zone(d.run.at)
	hearts = Life.new(d.run.hearts, d.room()); add_child(hearts); add_child(Steps.new(d.run.at, Color(z.tint)))
	var note: String = d.run.note if d.run.note != "" else z.rule if (d.run.at - 1) % Depths.ZONE == 0 or d.run.at == d.run.start + 1 else ""
	if guard: _guardian(z)
	else:
		if note != "": _line(note, 15, WATER, true)
		var row := Kit.row(10); add_child(row)
		for i in options.size():
			var c := Door.new(options[i], d.run.at, compact, options[i].cost > d.run.hearts, d.guild()); c.name = "Door%d" % i; c.pressed.connect(_select.bind(i)); row.add_child(c); cards.append(c)
	_carried()
	detail = _line("In your bag: " + _loot(d.run), 14, Pal.MUTED)
	_button("Choose a door" if not guard else "Choose how to fight")

func _guardian(z: Dictionary) -> void:
	var d := depths; gate = _scene(d.run.at, options[0], 84.0 if compact else 190.0 if Phone.tall_ else 120.0); add_child(gate)
	var rare := d.bonus()
	_line(z.guard + (". First win: +1 " + Armory.name_of(rare) if rare != "" else ". First win" if d.first_time() else ""), 17, Pal.GOLD_L, true)
	for i in options.size():
		var q: Dictionary = options[i]; var no: bool = q.cost > d.run.hearts; var c := Card.new(46.0 if compact else 56.0, no); c.name = "Door%d" % i; c.pressed.connect(_select.bind(i)); add_child(c); cards.append(c)
		var m := Kit.Mark.new(SIGN[i], WEAK[i], 26); m.mouse_filter = MOUSE_FILTER_IGNORE; m.size_flags_vertical = SIZE_SHRINK_CENTER; c.line.add_child(m)
		var v := Kit.col(0); v.mouse_filter = MOUSE_FILTER_IGNORE; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; c.line.add_child(v)
		v.add_child(Kit.text(Depths.WEAK[i] + (", its weak spot" if q.spot else ""), 16, WEAK[i], "bold")); v.add_child(Kit.text(Scene.pays(q, d.guild()), 14, Pal.GOLD_L))
		var p := Kit.text(Scene.price(q.cost, no), 16, ROSE, "bold"); p.size_flags_vertical = SIZE_SHRINK_CENTER; c.line.add_child(p)

func _select(i: int) -> void:
	if busy: return
	chosen = i; enter.disabled = false
	for n in cards.size(): cards[n].choose(n == i)
	panels.wants.emit("sound", "tick")
	if depths.run.due > 0: enter.text = "Take the " + str(options[i].name).to_lower(); return
	var d: Dictionary = options[i]; hearts.cost = d.cost; hearts.queue_redraw()
	enter.text = {spring = "Drink at the spring", trader = "Trade %s for a relic" % Scene.price(d.cost), shaft = "Climb down"}.get(d.kind, "Fight with " + Depths.WEAK[i] if d.kind == "guardian" else "Open the vault" if d.kind == "vault" else "Enter")
	if d.kind != "spring" and d.kind != "trader": enter.text += ", free" if d.cost == 0 else " for " + Scene.price(d.cost)
	if depths.run.at >= Depths.LIMIT: detail.text = "The last floor. You keep all your loot."; return
	var left := "%d heart%s left" % [d.left, "" if d.left == 1 else "s"]
	detail.text = left + (", nobody knows what comes next" if d.next_cost < 0 else ", the way on is free" if d.next_cost == 0 else ", the next floor needs %d" % d.next_cost)
	detail.add_theme_color_override("font_color", ROSE if d.left < d.next_cost else Pal.CREAM)

func _step() -> void:
	if chosen < 0 or busy: return
	if depths.run.due > 0:
		if depths.pick(options[chosen].id): Phone.buzz("good"); _redraw("goal")
		return
	var d: Dictionary = options[chosen]; if not depths.enter(chosen): return
	busy = true; enter.disabled = true; panels.wants.emit("save", null)
	var at: Scene = gate if gate else cards[chosen].scene; var fight: bool = d.kind in ["fight", "guardian"]
	if fight and Kit.motion and is_inside_tree():
		panels.wants.emit("sound", "strike"); Phone.buzz("hit"); await at.fight(d.kind == "guardian")
		if not is_inside_tree() or not is_visible_in_tree(): return
	Phone.buzz("good" if d.kind in ["guardian", "vault"] else "buy")
	_redraw("goal" if d.kind in ["guardian", "vault"] else "bag" if d.n > 0 else "coin")

func _redraw(sound: String) -> void:
	panels.wants.emit("sound", sound); panels.wants.emit("save", null)
	panels.open("depths")
func _back() -> void:
	if busy: return
	if journal: journal = false; _redraw("page"); return
	if depths.run.is_empty(): panels.shut(); return
	depths.finish(); _redraw("page")
func _begin() -> void:
	if depths.runs == 0: panels.shut(); panels.wants.emit("page", "yard"); return
	if depths.begin(times): times = 1; _redraw("page")


# ---- the parts

class Life extends Control:
	var left := 10; var most := 10; var cost := 0
	func _init(n: int, m: int) -> void: left = n; most = m; custom_minimum_size.y = 29; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var gap := minf(33, size.x / most)
		for i in most:
			var p := Vector2(size.x / 2 + (i - (most - 1) / 2.0) * gap, 14); var color := ROSE if i < left - cost else Pal.GOLD_L if i < left else STONE; var points := PackedVector2Array()
			for k in 41: var t := k * TAU / 40; points.append(p + Vector2(16 * pow(sin(t), 3), -13 * cos(t) + 5 * cos(2 * t) + 2 * cos(3 * t) + cos(4 * t)) * minf(0.7, gap / 42))
			if i < left - cost: draw_colored_polygon(points.slice(0, 40), color)
			draw_polyline(points, color, 1.8, true)

## The ten floors of this zone, with the guardian at the end.
class Steps extends Control:
	var at := 1; var tint: Color
	func _init(f: int, c: Color) -> void: at = (f - 1) % 10; tint = c; custom_minimum_size.y = 16; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := minf(size.x - 24.0, 330.0); var x := (size.x - w) / 2.0; draw_line(Vector2(x, 8), Vector2(x + w, 8), STONE, 2.0); draw_line(Vector2(x, 8), Vector2(x + w * at / 9.0, 8), tint, 2.0)
		for i in 10:
			var p := Vector2(x + w * i / 9.0, 8); var c := tint if i <= at else STONE
			if i == 9: draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 6), p + Vector2(-8, -6), p + Vector2(-4, -1), p + Vector2(0, -7), p + Vector2(4, -1), p + Vector2(8, -6), p + Vector2(8, 6)]), c)
			else: draw_circle(p, 6.0 if i == at else 3.5, c, true, -1, true)

## A row that can be chosen.
class Card extends BaseButton:
	var on := false; var line := Kit.row(12)
	func _init(tall: float, no := false) -> void:
		disabled = no; focus_mode = FOCUS_NONE; custom_minimum_size.y = tall; Kit.give(self); line.mouse_filter = MOUSE_FILTER_IGNORE; var m := Kit.pad(line, 12, 4, 14, 4); m.mouse_filter = MOUSE_FILTER_IGNORE; add_child(m); m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		if no: modulate = Color(0.74, 0.74, 0.78)
	func choose(yes: bool) -> void: on = yes; queue_redraw()
	func _draw() -> void: draw_style_box(Scene.box(on), Rect2(Vector2.ZERO, size))
class Door extends BaseButton:
	var on := false; var scene: Scene
	func _init(d: Dictionary, f: int, compact_: bool, no: bool, g: Guild) -> void:
		disabled = no; focus_mode = FOCUS_NONE; clip_contents = true; size_flags_horizontal = SIZE_EXPAND_FILL; Kit.give(self)
		var v := Kit.col(3); v.mouse_filter = MOUSE_FILTER_IGNORE; var m := Kit.pad(v, 6, 6, 6, 9); m.mouse_filter = MOUSE_FILTER_IGNORE; add_child(m); m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		scene = Scene.new(Depths.zone(f), d, Kit.motion and not no); scene.custom_minimum_size.y = 62 if compact_ else 142 if Phone.tall_ else 92; v.add_child(scene)
		var plain: bool = d.kind == "fight"
		_label(v, "Weak to " + Depths.WEAK[d.weak] if plain else Depths.words.kinds[d.kind], 15, WEAK[d.weak] if plain else Pal.CREAM)
		_label(v, Scene.price(d.cost, no) if d.kind != "spring" else "+%d hearts" % (d.left - _now(d)), 17, WATER if d.cost == 0 else ROSE)
		_label(v, Scene.pays(d, g), 16, Pal.GOLD_L)
		_label(v, "Then " + d.ahead if d.ahead != "" else "Then darkness", 14, Pal.MUTED)
		custom_minimum_size = Vector2(0, scene.custom_minimum_size.y + 116)
		if no: modulate = Color(0.74, 0.74, 0.78)
	## A spring that can only fill what is missing says so.
	func _now(d: Dictionary) -> int: return int(d.get("had", d.left))
	func _label(v: VBoxContainer, s: String, z: int, c: Color) -> void:
		var l := Kit.text(s, z, c, "bold" if z > 14 else "sans"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.clip_text = true; v.add_child(l)
	func choose(yes: bool) -> void: on = yes; queue_redraw()
	func _draw() -> void: draw_style_box(Scene.box(on), Rect2(Vector2.ZERO, size))

## A relic: a few plain shapes on a dark coin. Also a button, for those you carry.
class Relic extends BaseButton:
	var kind := ""; var known := true
	func _init(id_: String, on: bool) -> void: kind = id_; known = on; focus_mode = FOCUS_NONE; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; Kit.give(self)
	func _draw() -> void:
		var m := size / 2.0; var r := minf(size.x, size.y) / 2.0; var k := r / 24.0; draw_circle(m, r, Color("0f1428"), true, -1, true); draw_arc(m, r - 1.0, 0, TAU, 40, Pal.GOLD if known else STONE, 1.6, true)
		if not known: draw_string(Kit.sans(true), m + Vector2(-r, 6), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18, STONE); return
		var p := func(a: Array) -> PackedVector2Array:
			var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(m + Vector2(a[i], a[i + 1]) * k)
			return v
		var gold := Pal.GOLD_L; var iron := Color("b9c2d6"); var dark := Color("59637a"); var wood := Color("a9764a")
		match kind:
			"whetstone": draw_colored_polygon(p.call([-14, 4, 8, -6, 14, 0, -8, 11]), dark); draw_colored_polygon(p.call([-14, 4, 8, -6, 8, -10, -14, 0]), iron); draw_line(m + Vector2(-2, -12) * k, m + Vector2(14, -13) * k, WEAK[0], 3 * k, true)
			"prism": draw_colored_polygon(p.call([0, -14, 12, 8, -12, 8]), WEAK[1]); draw_colored_polygon(p.call([0, -14, 12, 8, 2, 8]), WEAK[1].darkened(0.3)); draw_line(m + Vector2(-19, 0) * k, m + Vector2(-6, -2) * k, Pal.CREAM, 1.6 * k, true)
			"ward": Kit.emblem(self, "shield", m, 0.95 * k, WEAK[2])
			"purse": draw_circle(m + Vector2(0, 4) * k, 10.5 * k, wood, true, -1, true); draw_colored_polygon(p.call([-7, -13, 7, -13, 4, -5, -4, -5]), wood); draw_line(m + Vector2(-5, -5) * k, m + Vector2(5, -5) * k, gold, 2.6 * k, true); draw_circle(m + Vector2(0, 5) * k, 4 * k, gold, true, -1, true)
			"satchel": draw_arc(m + Vector2(0, -4) * k, 9 * k, PI, TAU, 16, wood.darkened(0.3), 2.4 * k, true); draw_colored_polygon(p.call([-13, -5, 13, -5, 11, 12, -11, 12]), wood); draw_colored_polygon(p.call([-13, -5, 13, -5, 9, 4, -9, 4]), wood.lightened(0.2)); draw_circle(m + Vector2(0, 4) * k, 2.4 * k, gold, true, -1, true)
			"flask": draw_colored_polygon(p.call([-3, -13, 3, -13, 3, -5, 10, 9, 7, 13, -7, 13, -10, 9, -3, -5]), iron); draw_colored_polygon(p.call([-6.5, 2, 6.5, 2, 9, 9, 6, 12, -6, 12, -9, 9]), WATER); draw_line(m + Vector2(-4, -14) * k, m + Vector2(4, -14) * k, wood, 3 * k, true)
			"crowbar": draw_polyline(p.call([-13, 12, 8, -9, 13, -9, 14, -4]), iron, 3.6 * k, true); draw_line(m + Vector2(-13, 12) * k, m + Vector2(-9, 13) * k, iron, 3.6 * k, true)
			"torch": draw_line(m + Vector2(-5, 14) * k, m + Vector2(1, 0) * k, wood, 4 * k, true); draw_colored_polygon(p.call([-5, -1, -6, -7, -1, -15, 2, -9, 5, -12, 8, -4, 5, 1]), Color("ff9a5c")); draw_colored_polygon(p.call([-1, 0, -2, -4, 1, -8, 4, -3, 3, 0]), gold)
			"heart":
				for q: Array in [[Vector2(4, -3), ROSE.darkened(0.35)], [Vector2(-3, 1), ROSE]]:
					var v := PackedVector2Array(); for i in 32: var t := i * TAU / 32; v.append(m + (q[0] + Vector2(16 * pow(sin(t), 3), -13 * cos(t) + 5 * cos(2 * t) + 2 * cos(3 * t) + cos(4 * t)) * 0.62) * k)
					draw_colored_polygon(v, q[1])
			"map": draw_colored_polygon(p.call([-13, -9, -4, -12, 5, -9, 13, -12, 13, 9, 5, 12, -4, 9, -13, 12]), Color("e6d3a5")); draw_line(m + Vector2(-4, -12) * k, m + Vector2(-4, 9) * k, Color("b39a66"), 1.4 * k); draw_line(m + Vector2(5, -9) * k, m + Vector2(5, 12) * k, Color("b39a66"), 1.4 * k); draw_polyline(p.call([-10, 5, -6, 0, 0, 3, 4, -3, 9, -5]), Color("a8452f"), 2 * k, true)
			"crown": draw_colored_polygon(p.call([-13, 9, -14, -7, -7, 0, -2, -11, 1, -3, 4, 1, 6, -4, 10, 1, 13, -6, 12, 9]), gold); draw_line(m + Vector2(3, 9) * k, m + Vector2(6, 0) * k, Color("0f1428"), 1.6 * k, true)
