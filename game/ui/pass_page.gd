class_name PassPage extends VBoxContainer
## The Town pass, a tab of the page Goals and a window of its own. On top is where you are, then the six chapters, and below one chapter at a time: nine tiers, and at its end the perk you are playing for.
## Everybody has the free side. The paid side is shown only where it can be bought or is owned already. The pictures are those of the game itself, see picture().

const WIDE := 860.0                  # from here on the steps stand beside the rest
const SIDE := 300.0                  # and this is how wide the rest is
const TALL := 62.0                   # a step
const LOW := 50.0                    # and one that was collected before the page was opened
var of: TownPass
var panels: Panels
var step := Kit.text("", 20, Pal.CREAM, "serif")
var next := Kit.text("", 14, Pal.MUTED)
var today := Kit.wrap("", 14, Pal.MUTED)
var meter := PageBits.Meter.new(10.0, Pal.GOLD)
var all := Kit.button("", "go", 16)
var how := Kit.button("", "quiet", 14)
var ways := Kit.col(6)
var list := Kit.col(8)               # the chapter that is open
var chips := Kit.row(6)
var bar: ScrollContainer
var top: Control
var offer: Offer
var head: Control                    # the name of the chapter, and over the tiers what the two sides are called
var heads: Control
var cap: Cap
var rows: Array[Row] = []            # the nine steps before the last one of the chapter
var open_ := -1                      # which chapter it is
var beside := false                  # the rest is at the left of the steps
var open_ways := false
var shown := ""
var paid := false                    # whether there is a paid side to show
var told := 0                        # until when the line says what you have just got
## The page Goals makes this one every time, and mostly nobody looks at it: then its parts are in nothing that would free them.
func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE: for c: Node in [step, next, today, meter, all, how, ways, list, chips, offer]: if is_instance_valid(c) and c.get_parent() == null: c.free()


func setup(town: TownPass, p: Panels, z: Vector2) -> void:
	of = town; panels = p; paid = of.offered(); beside = z.x >= WIDE and not Phone.tall_; add_theme_constant_override("separation", 10 if not Phone.tall_ else 8); meter.motion = of.game.settings.motion
	var ui: Dictionary = TownPass.ui; all.text = ui.all; all.custom_minimum_size.y = 52.0 if Phone.tall_ else 44.0; all.pressed.connect(collect.bind(0)); how.text = ui.how; how.custom_minimum_size.y = Phone.tall(36.0); how.size_flags_vertical = SIZE_SHRINK_CENTER; how.pressed.connect(func() -> void: open_ways = not open_ways; _ways())
	_fill_ways(); offer = Offer.new(of); bar = p._scroll(list, 160.0); bar.size_flags_horizontal = SIZE_EXPAND_FILL; bar.size_flags_vertical = SIZE_EXPAND_FILL; bar.get_v_scroll_bar().custom_minimum_size.x = 5; bar.get_child(0).add_theme_constant_override("margin_right", 6 if Phone.tall_ else 10)
	for c in TownPass.chapters(): var x := Chip.new(self, c); x.pressed.connect(_pick.bind(c)); chips.add_child(x)
	var line := Kit.row(12); step.size_flags_horizontal = SIZE_EXPAND_FILL; next.size_flags_vertical = SIZE_SHRINK_END; line.add_child(step); line.add_child(next); top = Kit.col(8); top.add_child(line); top.add_child(meter)
	var say := Kit.row(8); say.custom_minimum_size.y = 44.0; today.size_flags_vertical = SIZE_SHRINK_CENTER; today.max_lines_visible = 3; today.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; say.add_child(today); if not beside: say.add_child(how)
	top.add_child(say)
	if beside: _beside(z)
	else: _below(z)
	see(_now())


## Sideways and on the PC: where you are at the left, the steps at the right.
func _beside(z: Vector2) -> void:
	var h := Kit.row(18); add_child(h); var left := Kit.col(12); left.add_child(top); left.add_child(ways); var hold := panels._scroll(left, z.y - 54.0); hold.custom_minimum_size.x = SIDE; hold.size_flags_horizontal = SIZE_SHRINK_BEGIN; hold.get_v_scroll_bar().custom_minimum_size.x = 5
	var a := Kit.col(10); a.custom_minimum_size.x = SIDE; a.add_child(hold); a.add_child(all); h.add_child(a); var b := Kit.col(8); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_child(chips); b.add_child(bar); h.add_child(b); b.custom_minimum_size.y = z.y; how.visible = false; add_child(how); open_ways = true
## Upright: one below the other. How points are earned takes the place of the steps while somebody reads it.
func _below(z: Vector2) -> void:
	for c: Control in [top, chips, ways, bar, all]: add_child(c)
	ways.size_flags_vertical = SIZE_EXPAND_FILL; custom_minimum_size.y = z.y; ways.visible = false
func _ways() -> void: how.text = TownPass.ui.hide if open_ways else TownPass.ui.how; ways.visible = open_ways; bar.visible = not open_ways; refresh()


func _fill_ways() -> void:
	var ui: Dictionary = TownPass.ui; ways.add_child(Kit.text(ui.how, 15, Pal.CREAM, "bold"))
	for q: Array in ui.ways: var h := Kit.row(10); var l := Kit.wrap(q[1], 14, Pal.MUTED); var n := Kit.text("+%d" % int(TownPass.num.points[q[0]]), 15, Pal.GOLD_L, "bold"); n.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(l); h.add_child(n); ways.add_child(h)
	ways.add_child(Kit.wrap(ui.ways_foot, 14, Pal.FAINT))


## The step it is about: the first that waits, or else the next one.
func _now() -> int: var l := of.waiting(); return l[0] if not l.is_empty() else mini(of.reached() + 1, TownPass.size())


## Open a chapter. Only this one is built, so there are never more than ten steps to look through.
func turn(c: int) -> void:
	if open_ways and not beside: open_ways = false; _ways()
	open_ = clampi(c, 0, TownPass.chapters() - 1); paid = of.offered(); rows.clear(); if offer.get_parent(): offer.get_parent().remove_child(offer)
	for q in list.get_children(): list.remove_child(q); q.queue_free()
	var all_ := TownPass.steps(open_); _heads(all_)
	for n: int in all_.slice(0, -1): var r := Row.new(); r.setup(self, n); rows.append(r); list.add_child(r)
	cap = Cap.new(self, all_[-1]); list.add_child(cap); list.add_child(offer); bar.scroll_vertical = 0; shown = ""; refresh()
## The name of the chapter, and what the two sides are called.
func _heads(l: Array) -> void:
	var a := Kit.row(8); a.add_child(Kit.text(TownPass.data.chapters[open_].name, 20, PassPage.tone(open_).lightened(0.35), "serif")); var t := Kit.text(TownPass.ui.tiers % [l[0], l[-1]], 14, Pal.MUTED); t.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_END; t.size_flags_vertical = SIZE_SHRINK_CENTER; a.add_child(t); head = a; list.add_child(a)
	var b := Kit.row(8); var gap := Control.new(); gap.custom_minimum_size.x = Row.DISC - 8.0; b.add_child(gap); for k: String in ["free", "paid"]: var x := Kit.text(TownPass.ui[k], 14, Pal.MUTED if k == "free" else Pal.GOLD_L, "bold"); x.size_flags_horizontal = SIZE_EXPAND_FILL; x.custom_minimum_size.x = 10; b.add_child(x)
	heads = b; list.add_child(b)
func _pick(c: int) -> void:
	Phone.buzz("tap"); panels.wants.emit("sound", "page"); turn(c)
## Open the chapter of a step, with the step in sight and the one before it as well.
func see(n: int) -> void:
	if TownPass.chapter(n) != open_ or open_ways: turn(TownPass.chapter(n))
	for i in 3: if is_inside_tree(): await get_tree().process_frame
	if not is_inside_tree() or rows.is_empty() or TownPass.chapter(n) != open_: return
	var c := place(n); bar.scroll_vertical = int(maxf(0.0, c.position.y - (LOW + 16.0 if n > TownPass.steps(open_)[0] else 200.0)))
func place(n: int) -> Control: var i := (n - 1) % int(TownPass.num.chapter); return rows[i] if i < rows.size() else cap


## 0 is everything that waits.
func collect(n: int) -> void:
	var got := of.collect_all() if n == 0 else [of.collect(n)]; var s := of.said(got); if s == "": return
	Phone.buzz("good"); panels.wants.emit("sound", "goal" if got.size() > 1 or got[0].has("lasting") else "coin"); panels.wants.emit("save", null); today.text = s; today.add_theme_color_override("font_color", Pal.GOLD_L); told = Time.get_ticks_msec() + 5000; refresh()


func refresh() -> void:
	if of == null or cap == null: return
	var ui: Dictionary = TownPass.ui; var now_ := of.reached(); var left := of.left(); var key := "%d %d %d %s %s %s" % [of.serial, of.points, left, of.offered(), Store.shop().state(TownPass.PRODUCT) + Store.shop().price(TownPass.PRODUCT), of.material()]
	if told > 0 and Time.get_ticks_msec() > told: told = 0; shown = ""; today.add_theme_color_override("font_color", Pal.MUTED)
	if key == shown: return
	if of.offered() != paid: turn(open_); return
	shown = key; var one := int(TownPass.num.step); step.text = ui.step % [now_, TownPass.size()]; meter.tint(tone(TownPass.chapter(mini(now_ + 1, TownPass.size())))); meter.put(1.0 if of.full() else (of.points % one) / float(one)); next.text = "" if of.full() else ui.next % [one - of.points % one, now_ + 1]
	if told == 0: today.text = ui.full if of.full() else ui.today % left if left > 0 else ui.none
	all.visible = of.waiting().size() > 1; offer.show_(); offer.visible = offer.has; heads.visible = paid; for c: Chip in chips.get_children(): c.queue_redraw()
	for r in rows: r.show_()
	cap.show_()


# ---- colours and pictures

static func tone(c: int) -> Color: return Color(str(TownPass.data.chapters[c].color))
## A flat ground in the colour of a chapter.
static func ground(c: int, much := 0.20, edge := 0.55) -> Kit.Plate: var s := Kit.level("card", 12, 10); s.bg = Pal.CARD.lerp(tone(c), much); s.frame = Pal.CARD.lerp(tone(c), edge); return s


## What a reward looks like: the look itself, the pet that is with you, the material you get. What has not been drawn yet is a sign.
static func picture(town: TownPass, x: Dictionary, z: float) -> Control:
	var g := town.game; var v := Vector2(z, z); var pets := g.feature("pets") as Pets
	if x.has("lasting"):
		match str(x.lasting):
			"room", "quests": return Thumb_.new("room" if x.lasting == "room" else "first", v)
			"pets": return Pet.Portrait.new(pets.with if pets.with != "" else "dog", v, (g.feature("wardrobe") as Wardrobe).worn("pet"))
			"trips": return _place(town, v)
	for k: String in x:
		match k:
			"look": return _look(town, str(x.look), v)
			"mats": return GearIcon.new(town.material(), z)
			"gems": return GearIcon.new("gem", z)
			"pet": return Pet.Portrait.new(pets.learner() if pets.learner() != "" else "dog", v, (g.feature("wardrobe") as Wardrobe).worn("pet"))
			"trip": return _place(town, v)
			"map": return LogIcon.new("find:map", v)
			"luck": return Thumb_.new("luck", v)
			"quests": return Thumb_.new("quick", v)
	return Sign_.new(str(x.get("lasting", x.get("bonus", x.keys()[0] if not x.is_empty() else ""))), v)
static func _look(town: TownPass, id_: String, v: Vector2) -> Control:
	var l := Wardrobe.look(id_); var slot := id_.get_slice("_", 0); if l.is_empty() or l.slot == "title" or (l.slot == "name" and int(l.n) >= Wardrobe.PAINTS.size()): return Sign_.new(slot, v)
	if l.slot == "name": var s := Sign_.new("name", v); s.c = Wardrobe.PAINTS[int(l.n)]; s.word = town.game.me.name if town.game.me.name != "" else "You"; return s
	return LookPage.picture(town.game.feature("wardrobe"), l, v)
## The furthest place the pets can go to.
static func _place(town: TownPass, v: Vector2) -> Control:
	var t := town.game.feature("trips") as Trips; var n := 0; for p: Dictionary in Trips.places: if t.place_open(p): n = int(p.lair)
	var w := TripsPage.View.new(n, v); w.size = v; w.custom_minimum_size = v; return w


## The picture of a card, square and whole.
class Thumb_ extends Thumb:
	func _init(k: String, v: Vector2) -> void: super(k, v); size = v; radius = 6.0


## A drawing for what has no picture of its own in the game.
class Sign_ extends Control:
	var kind := ""; var c := PageBits.GOLD; var word := ""
	func _init(k: String, v: Vector2) -> void: kind = k; size = v; custom_minimum_size = v; mouse_filter = MOUSE_FILTER_IGNORE
	func _p(l: Array, k: float) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, l.size(), 2): v.append(size / 2.0 + Vector2(l[i], l[i + 1]) * k)
		return v
	func _draw() -> void:
		var m := size / 2.0; var k := size.x / 56.0
		match kind:
			"gold": for q: Array in [[-10, 9, 11], [11, 10, 11], [1, -7, 13]]: Kit.coin(self, m + Vector2(q[0], q[1]) * k, q[2] * k)
			"runs", "depth_runs":        # a gate with steps that lead down
				draw_colored_polygon(_p([-24, 25, -24, -8, -17, -20, 0, -26, 17, -20, 24, -8, 24, 25], k), Color("595354")); draw_colored_polygon(_p([-16, 25, -16, -5, -11, -13, 0, -17, 11, -13, 16, -5, 16, 25], k), Color("151213"))
				for i in 4: var w := 15.0 - i * 3.0; draw_rect(Rect2(m + Vector2(-w, 20.0 - i * 7.0) * k, Vector2(w * 2.0, 5.0) * k), Color("baafb1").darkened(0.16 * i))
				for x: float in [-20.0, 20.0]: draw_circle(m + Vector2(x, 2) * k, 3.6 * k, Color("ffb347"), true, -1, true); draw_circle(m + Vector2(x, 3) * k, 1.8 * k, Color("fff0b8"), true, -1, true)
			"relic":        # a stone on a stand
				draw_colored_polygon(_p([-17, 24, -12, 15, 12, 15, 17, 24], k), Color("595354")); draw_rect(Rect2(m + Vector2(-9, 10) * k, Vector2(18, 5) * k), Color("baafb1"))
				draw_colored_polygon(_p([0, -25, 13, -10, 8, 8, -8, 8, -13, -10], k), Color("52c7bd")); draw_colored_polygon(_p([0, -25, 3, -8, 0, 8, -8, 8, -13, -10], k), Color("8ff0e2")); draw_colored_polygon(_p([0, -25, 3, -8, -13, -10], k), Color("c8fff5"))
			"point":        # the shield of a rank
				draw_colored_polygon(_p([0, -25, 9, -20, 21, -18, 21, 0, 16, 13, 0, 25, -16, 13, -21, 0, -21, -18, -9, -20], k), Pal.GOLD); draw_colored_polygon(_p([0, -20, 8, -16, 17, -14, 17, 0, 13, 10, 0, 20, -13, 10, -17, 0, -17, -14, -8, -16], k), Color("473c3e")); draw_colored_polygon(Kit.star(m, 11.0 * k), Pal.GOLD_L)
			"away":        # a clock and the moon
				draw_circle(m, 23 * k, Pal.GOLD, true, -1, true); draw_circle(m, 19 * k, Color("2e2729"), true, -1, true); draw_polyline(_p([0, -12, 0, 1, 9, 6], k), Pal.CREAM, 3.2 * k, true); for i in 12: var a := Vector2.from_angle(i * TAU / 12.0); draw_line(m + a * 15.0 * k, m + a * 17.5 * k, Pal.GOLD_L, 1.4 * k, true)
			"income": for i in 3: Kit.coin(self, m + Vector2(-15.0 + i * 15.0, 15.0 - i * 5.0) * k, 9.0 * k); if i > 0: for j in i: Kit.coin(self, m + Vector2(-15.0 + i * 15.0, 15.0 - i * 5.0 - (j + 1) * 7.0) * k, 9.0 * k)
			"name", "title":
				draw_style_box(Kit.flat(Pal.DEEP, 5, Pal.GOLD if kind == "title" else c), Rect2(m + Vector2(-26, -13) * k, Vector2(52, 26) * k)); if kind == "title": draw_colored_polygon(Kit.star(m, 9.0 * k), Pal.GOLD_L)
				else:
					var s := word if Kit.sans(true).get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x <= 47.0 * k else word.left(1)        # the whole name or its first letter, never half a word
					draw_string(Kit.sans(true), Vector2(0, m.y + 5.0), s, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, c)
			_: draw_set_transform(m, 0.0, Vector2(k, k) * 1.5); PassPage.sign_of(self, kind, Vector2.ZERO, c); draw_set_transform(Vector2.ZERO)


## The small sign of a kind of look, about 28 wide.
static func sign_of(on_: CanvasItem, kind: String, m: Vector2, c: Color) -> void:
	var d := Pal.INK; var c2 := c.darkened(0.32); var p := func(l: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, l.size(), 2): v.append(m + Vector2(l[i], l[i + 1]))
		return v
	match kind:
		"trim": on_.draw_colored_polygon(p.call([-4, -11, 4, -11, 10, 9, 5, 7.5, 0, 11, -5, 7.5, -10, 9]), c); on_.draw_polyline(p.call([-8.4, 5, -4.4, 3.4, 0, 6.6, 4.4, 3.4, 8.4, 5]), d, 1.8, true)
		"chest": on_.draw_rect(Rect2(m + Vector2(-11, -1), Vector2(22, 10)), c); on_.draw_colored_polygon(p.call([-11, -2.4, -11, -6, -8, -9.5, 8, -9.5, 11, -6, 11, -2.4]), c2); on_.draw_rect(Rect2(m + Vector2(-2.4, -4), Vector2(4.8, 7)), d); on_.draw_circle(m + Vector2(0, -0.6), 1.4, c, true, -1, true)
		"coins": for q: Array in [[-6, 4, 5], [5, -5, 4], [7, 6, 3]]: on_.draw_circle(m + Vector2(q[0], q[1]), q[2], c, true, -1, true); on_.draw_line(m + Vector2(q[0], q[1] - q[2] - 1.5), m + Vector2(q[0], q[1] - q[2] - 4.5), c2, 1.6, true)
		"frame": on_.draw_rect(Rect2(m + Vector2(-9.5, -10), Vector2(19, 20)), c, false, 2.6); on_.draw_circle(m + Vector2(0, -2), 3.6, c2, true, -1, true); on_.draw_colored_polygon(p.call([-5.6, 7, -4, 3, 4, 3, 5.6, 7]), c2)
		"coat": on_.draw_circle(m + Vector2(0, 3), 6.0, c, true, -1, true); for q: Array in [[-7, -3, 3], [-2.6, -7, 3.2], [2.6, -7, 3.2], [7, -3, 3]]: on_.draw_circle(m + Vector2(q[0], q[1]), q[2], c, true, -1, true)
		_: on_.draw_rect(Rect2(m + Vector2(-8, -2), Vector2(16, 12)), c); on_.draw_colored_polygon(p.call([-11, -1, 0, -11, 11, -1]), c2); on_.draw_rect(Rect2(m + Vector2(-2, 3), Vector2(4, 7)), d)        # a house


## The sign of a chapter, about 28 wide.
static func emblem(on_: CanvasItem, chapter: int, m: Vector2, k: float, c: Color) -> void:
	var p := func(l: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, l.size(), 2): v.append(m + Vector2(l[i], l[i + 1]) * k)
		return v
	var c2 := c.darkened(0.30)
	match chapter:
		0: on_.draw_rect(Rect2(m + Vector2(-1.6, -13) * k, Vector2(3.2, 26) * k), c2); on_.draw_colored_polygon(p.call([-9, -11, 8, -11, 13, -7, 8, -3, -9, -3]), c); on_.draw_colored_polygon(p.call([9, 0, -7, 0, -12, 3.5, -7, 7, 9, 7]), c)
		1:
			var v := PackedVector2Array(); for i in 25: v.append(m + Vector2.from_angle(PI * 0.32 + i * PI * 1.36 / 24.0) * 12.5 * k)
			for i in 25: v.append(m + (Vector2(6.0, 0) + Vector2.from_angle(PI * 1.60 - i * PI * 1.20 / 24.0) * 10.2) * k)
			on_.draw_colored_polygon(v, c); on_.draw_colored_polygon(Kit.star(m + Vector2(8, -3) * k, 4.4 * k), c)
		2: on_.draw_arc(m + Vector2(0, -9) * k, 4.0 * k, PI, TAU, 14, c2, 2.0 * k, true); on_.draw_rect(Rect2(m + Vector2(-7, -9) * k, Vector2(14, 3) * k), c2); on_.draw_colored_polygon(p.call([-6, -6, 6, -6, 9, 2, 6, 10, -6, 10, -9, 2]), c); on_.draw_rect(Rect2(m + Vector2(-6, 10) * k, Vector2(12, 3) * k), c2); on_.draw_colored_polygon(p.call([0, -3, 3.4, 3, 0, 7.4, -3.4, 3]), Color("fff3cc"))
		3:
			for q: Array in [[-13, 12, -11, 0, -7, -4, -3, 1, -2, 12], [13, 12, 11, 2, 7.6, -2, 3, 2, 2, 12]]: on_.draw_colored_polygon(p.call(q), c2)
			on_.draw_colored_polygon(p.call([-5.6, 12, -5.6, -7, 0, -14, 5.6, -7, 5.6, 12]), c); on_.draw_colored_polygon(p.call([0, 12, 0, -14, 5.6, -7, 5.6, 12]), c.lightened(0.35))
		4: for i in 6: var a := Vector2.from_angle(i * TAU / 6.0 + PI / 6.0); on_.draw_line(m, m + a * 13.0 * k, c, 2.4 * k, true); for s: float in [-0.75, 0.75]: on_.draw_line(m + a * 7.4 * k, m + (a * 7.4 + a.rotated(s) * 4.6) * k, c, 2.0 * k, true)
		5: on_.draw_colored_polygon(p.call([-13, 7, -13, -8, -6, -1, 0, -12, 6, -1, 13, -8, 13, 7]), c); on_.draw_rect(Rect2(m + Vector2(-13, 8.4) * k, Vector2(26, 3.6) * k), c2); for x: float in [-13.0, 0.0, 13.0]: on_.draw_circle(m + Vector2(x, -13.0 if x == 0.0 else -9.0) * k, 2.2 * k, c, true, -1, true)
static func tick(on_: CanvasItem, o: Vector2, k := 1.0, c := Pal.GOOD) -> void: on_.draw_polyline(PackedVector2Array([o + Vector2(-6, 0) * k, o + Vector2(-2, 4) * k, o + Vector2(6, -5) * k]), c, 2.2 * k, true)


# ---- the parts

## One chapter in the row of all six: its sign, and how far you are in it.
class Chip extends Button:
	var page: PassPage; var c := 0
	func _init(p: PassPage, chapter: int) -> void:
		page = p; c = chapter; custom_minimum_size = Vector2(44, 52); size_flags_horizontal = SIZE_EXPAND_FILL; mouse_default_cursor_shape = CURSOR_POINTING_HAND; tooltip_text = TownPass.data.chapters[c].name; Kit.give(self); for k in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(k, StyleBoxEmpty.new())
	func _draw() -> void:
		var t := page.of; if t == null: return
		var l := TownPass.steps(c); var got := l.filter(func(n: int) -> bool: return t.took.has(n)).size(); var done := got == l.size(); var here := page.open_ == c; var far: bool = t.reached() + 1 < int(l[0]); var col := PassPage.tone(c)
		var box := Kit.level("card" if here else "off"); if here: box.bg = Pal.CARD.lerp(col, 0.28); box.frame = col; box.thick = 2
		draw_style_box(box, Rect2(Vector2.ZERO, size)); PassPage.emblem(self, c, Vector2(size.x / 2.0, 20), 0.86, col if here or not (done or far) else col.lerp(Pal.CARD, 0.45))
		if done: PassPage.tick(self, Vector2(size.x / 2.0, 42), 0.8, Pal.GOOD if here else Pal.GOOD.darkened(0.25))
		else: var w := size.x - 20.0; PageBits.bar(self, Rect2(10, 39, w, 6), clampi(t.reached() - l[0] + 1, 0, l.size()) / float(l.size()), col)
		if l.any(t.ready): draw_circle(Vector2(size.x - 9, 9), 4.5, Color("e8383f"), true, -1, true)


## About the paid side: one quiet button where it can be bought, and what you should know before.
class Offer extends PanelContainer:
	var of: TownPass; var has := false; var lines := Kit.wrap(TownPass.ui.about, 14, Pal.MUTED); var buy := Kit.button("", "soft", 15); var why := Kit.wrap("", 14, Pal.EMBER)
	func _init(p: TownPass) -> void:
		of = p; add_theme_stylebox_override("panel", PageBits.lit(12, 10)); var v := Kit.col(8); add_child(v); for c: Control in [buy, lines, why]: v.add_child(c)
		why.visible = false; buy.custom_minimum_size.y = Phone.tall(38.0); buy.pressed.connect(func() -> void: why.visible = false; Store.shop().buy(TownPass.PRODUCT)); Store.shop().failed.connect(_failed)
	func _failed(s: String) -> void: why.text = s; why.visible = s != ""
	func show_() -> void:
		var ui: Dictionary = TownPass.ui; var s := Store.shop(); var at := s.state(TownPass.PRODUCT); has = of.offered() and not of.own(); if not has: why.visible = false; return
		buy.disabled = at != "buy"; buy.text = ui.pending if at == "pending" else ui.buy % s.price(TownPass.PRODUCT)


## One step on the way: its number, what everybody gets, and what the paid side adds. With nothing on the paid side the free one has all the room.
class Row extends Control:
	const DISC := 38.0
	var page: PassPage; var n := 0; var a: Cell; var b: Cell; var lit := false
	func setup(p: PassPage, step_: int) -> void:
		page = p; n = step_; mouse_filter = MOUSE_FILTER_PASS; size_flags_horizontal = SIZE_EXPAND_FILL; var low := p.of.took.has(n); custom_minimum_size.y = PassPage.LOW if low else PassPage.TALL
		a = Cell.new(p.of, p.of.gift(n) if low else p.of.fits(n), low); add_child(a); a.pressed.connect(func() -> void: page.collect(n)); b = Cell.new(p.of, TownPass.paid(n), low); add_child(b); resized.connect(_fit)
	## Where the free and the paid side are in a row that is so wide.
	static func halves(w: float, both: bool) -> Array[Rect2]:
		var room := w - DISC; if not both: return [Rect2(DISC, 0, room, 0), Rect2(DISC, 0, 0, 0)]
		var x := floorf((room - 8.0) * 0.5); return [Rect2(DISC, 0, x, 0), Rect2(DISC + x + 8.0, 0, room - 8.0 - x, 0)]
	func _fit() -> void: var h := halves(size.x, b.visible); for i in 2: var c: Cell = [a, b][i]; c.position = h[i].position; c.size = Vector2(h[i].size.x, size.y)
	func show_() -> void:
		var t := page.of; lit = n <= t.reached(); a.put(("many" if page.all.visible else "wait") if t.ready(n) else "done" if t.took.has(n) else "far"); b.visible = page.paid and b.pic != null and b.name_.text != ""; b.put("done" if lit and t.own() else "far" if t.own() else "off"); _fit(); queue_redraw()
	func _draw() -> void:
		var m := Vector2(15, size.y / 2.0); var col := PassPage.tone(TownPass.chapter(n)); var i := (n - 1) % int(TownPass.num.chapter); var t := page.of; var next_ := n == t.reached() + 1
		if i > 0: draw_line(Vector2(15, -8), m, col.lerp(Pal.CARD, 0.35) if lit else Pal.LINE, 3.0)
		draw_line(m, Vector2(15, size.y + 1.0), col.lerp(Pal.CARD, 0.35) if n < t.reached() else Pal.LINE, 3.0)
		draw_circle(m, 15, col.lerp(Pal.INK, 0.45) if lit else PageBits.DEEP, true, -1, true); draw_arc(m, 15, 0, TAU, 40, col if lit or next_ else Pal.LINE, 2.4 if next_ else 1.6, true); draw_string(Kit.sans(true), m + Vector2(-15, 5), str(n), HORIZONTAL_ALIGNMENT_CENTER, 30, 14, Pal.CREAM if lit or next_ else Pal.FAINT)


## What one side of a tier gives, with its picture. The free one is a button while it waits.
class Cell extends Button:
	var x := {}; var state := ""; var low := false; var pic: Control; var name_: Label; var sub: Label
	func _init(town: TownPass, what: Dictionary, small: bool) -> void:
		x = what; low = small; focus_mode = FOCUS_NONE; clip_contents = true; Kit.give(self); if x.is_empty(): return
		name_ = Kit.wrap("", 14, Pal.CREAM, "bold"); sub = Kit.text("", 14, Pal.MUTED)
		var w := TownPass.bonus_words(x.bonus) if x.has("bonus") else TownPass.gift_words(x); name_.text = w[0] if not str(x.get("look", "")).begins_with("title") else "%s: %s" % [Wardrobe.data.slots.title, w[0]]; pic = PassPage.picture(town, x, 38.0 if low else 46.0); add_child(pic); PageBits.through(pic)
		for l: Label in [name_, sub]: l.add_theme_constant_override("line_spacing", -1); l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; add_child(l)
		resized.connect(_fit)
	func waits() -> bool: return state in ["wait", "many"]
	static func lines_(s: String, w: float, bold: bool) -> int: return clampi(roundi(Kit.sans(bold).get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, 14).y / Kit.sans(bold).get_height(14)), 1, 3)
	func _fit() -> void:
		if pic == null or size.x < 80.0: return
		pic.position = Vector2(7, (size.y - pic.size.y) / 2.0).round(); var o := pic.size.x + 14.0; var w := size.x - o - (26.0 if state == "done" else 6.0); var h := Kit.sans().get_height(14) - 1.0; var a := lines_(name_.text, w, true); var b := int(sub.text != "" and a < 3); var y := (size.y - (a + b) * h) / 2.0 - 1.0
		name_.position = Vector2(o, y); name_.size = Vector2(w, a * h + 2.0); sub.visible = b > 0; sub.position = Vector2(o, y + a * h); sub.size = Vector2(w, b * h + 2.0)
	func put(s: String) -> void:
		if s == state or pic == null: return
		state = s; var go := waits(); disabled = not go; mouse_filter = MOUSE_FILTER_STOP if go else MOUSE_FILTER_PASS; focus_mode = FOCUS_ALL if go else FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND if go else CURSOR_ARROW
		if go: Kit.paint(self, "go" if s == "wait" else "pay")        # with a button for all of them these are not bright
		else: var box := Kit.level("card" if s == "far" else "off"); for k in ["normal", "hover", "pressed", "disabled"]: add_theme_stylebox_override(k, box)
		pic.modulate = Color(1, 1, 1, 0.55) if s == "done" else Color.WHITE; name_.add_theme_color_override("font_color", Pal.ON if s == "wait" else Pal.MUTED if s in ["done", "off"] else Pal.CREAM); sub.text = TownPass.ui.collect if go else ""; sub.add_theme_color_override("font_color", Pal.ON_2 if s == "wait" else Pal.EMBER); _fit(); queue_redraw()
	func _draw() -> void: if state == "done" and pic: PassPage.tick(self, Vector2(size.x - 15.0, size.y / 2.0))


## The end of a chapter: the perk that stays, as large as what you are playing for should be, and what comes with it.
class Cap extends PanelContainer:
	var page: PassPage; var n := 0; var small := Kit.text("", 14); var button := Kit.button("", "go", 16); var more := Kit.row(8); var look: Cell; var b: Cell; var was := ""
	func _init(p: PassPage, step_: int) -> void:
		page = p; n = step_; var c := TownPass.chapter(n); var box := PassPage.ground(c, 0.24, 1.0); box.thick = 2; add_theme_stylebox_override("panel", box); var x := TownPass.gift(n); var w := TownPass.gift_words(x); var v := Kit.col(10); add_child(v); var h := Kit.row(14); v.add_child(h)
		var pic := PassPage.picture(p.of, {lasting = x.lasting}, 72.0); pic.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(pic); var t := Kit.col(3); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(t); t.add_child(small); t.add_child(Kit.wrap(w[0], 19, Pal.CREAM, "serif")); t.add_child(Kit.wrap(w[1], 14, Pal.CREAM.darkened(0.06)))
		more.custom_minimum_size.y = TALL; v.add_child(more); look = Cell.new(p.of, {look = x.look} if x.has("look") else {}, false); b = Cell.new(p.of, TownPass.paid(n), false)
		for q: Cell in [look, b]: q.size_flags_horizontal = SIZE_EXPAND_FILL; more.add_child(q)
		button.text = TownPass.ui.collect; button.custom_minimum_size.y = 50.0; button.pressed.connect(func() -> void: page.collect(n)); v.add_child(button)
	func show_() -> void:
		var t := page.of; var ui: Dictionary = TownPass.ui; var mine := t.took.has(n); var lit := n <= t.reached(); small.text = ui.yours if mine else ui.last % n; small.add_theme_color_override("font_color", Pal.GOOD if mine else PassPage.tone(TownPass.chapter(n)).lightened(0.3))
		button.visible = t.ready(n); var k := "pay" if page.all.visible else "go"; if k != was: was = k; Kit.paint(button, k)
		look.visible = look.pic != null; look.put("done" if mine else "far"); b.visible = page.paid and b.pic != null; b.put("done" if lit and t.own() else "far" if t.own() else "off"); more.visible = look.visible or b.visible
