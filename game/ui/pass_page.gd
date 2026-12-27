class_name PassPage extends VBoxContainer
## The Town pass, a tab of the page Goals and a window of its own: where you are, how many points there are today, and the steps with what they give. Everybody has the free side. The paid side is shown only where it can be bought or is owned already.

const WIDE := 860.0                  # from here on the steps stand beside the rest
const SIDE := 300.0                  # and this is how wide the rest is
const TALL := 58.0                   # a step
var of: TownPass
var panels: Panels
var step := Kit.text("", 20, Pal.CREAM, "serif")
var next := Kit.text("", 14, Pal.MUTED)
var today := Kit.wrap("", 14, Pal.MUTED)
var meter := PageBits.Meter.new(10.0, Pal.GOLD)
var all := Kit.button("", "go", 16)
var how := Kit.button("", "soft", 14)
var ways := Kit.col(6)
var grid := PageBits.Tiles.new(1, TALL, 8.0)
var bar: ScrollContainer
var top: Control
var heads: Heads
var offer: Offer
var rows: Array[Row] = []
var beside := false                  # the rest is at the left of the steps
var open_ways := false
var shown := ""
var paid := false                    # whether there is a paid side to show
var told := 0                        # until when the line says what you have just got
## The page Goals makes this one every time, and mostly nobody looks at it: then its parts are in nothing that would free them.
func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE: for c: Node in [step, next, today, meter, all, how, ways, grid]: if is_instance_valid(c) and c.get_parent() == null: c.free()


func setup(town: TownPass, p: Panels, z: Vector2) -> void:
	of = town; panels = p; paid = of.offered(); beside = z.x >= WIDE and not Phone.tall_; add_theme_constant_override("separation", 10 if not Phone.tall_ else 8)
	var ui: Dictionary = TownPass.ui; all.text = ui.all; all.custom_minimum_size.y = 52.0 if Phone.tall_ else 44.0; all.pressed.connect(collect.bind(0)); how.text = ui.how; how.custom_minimum_size.y = Phone.tall(36.0); how.pressed.connect(func() -> void: open_ways = not open_ways; _ways()); meter.motion = of.game.settings.motion
	_fill_ways(); offer = Offer.new(of); heads = Heads.new(self); bar = p._scroll(grid, 200.0); bar.size_flags_horizontal = SIZE_EXPAND_FILL; bar.get_v_scroll_bar().custom_minimum_size.x = 5; bar.get_child(0).add_theme_constant_override("margin_right", 6 if Phone.tall_ else 10)
	var line := Kit.row(12); step.size_flags_horizontal = SIZE_EXPAND_FILL; next.size_flags_vertical = SIZE_SHRINK_END; line.add_child(step); line.add_child(next); top = Kit.col(8); top.add_child(line); top.add_child(meter); top.add_child(today)
	if beside: _beside(z)
	else: _below(z)
	for n in range(1, TownPass.size() + 1): var r := Row.new(); r.setup(self, n); rows.append(r)
	var list: Array[Control] = []; list.assign(rows); grid.put(list); refresh(); _see()


## Sideways and on the PC: where you are at the left, the steps at the right.
func _beside(z: Vector2) -> void:
	var h := Kit.row(18); add_child(h); var left := Kit.col(12); left.add_child(top); left.add_child(offer); left.add_child(ways); var hold := panels._scroll(left, z.y - 54.0); hold.custom_minimum_size.x = SIDE; hold.size_flags_horizontal = SIZE_SHRINK_BEGIN; hold.get_v_scroll_bar().custom_minimum_size.x = 5
	var a := Kit.col(10); a.custom_minimum_size.x = SIDE; a.add_child(hold); a.add_child(all); h.add_child(a); var b := Kit.col(6); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_child(heads); b.add_child(bar); h.add_child(b); b.custom_minimum_size.y = z.y; bar.custom_minimum_size.y = 160.0; bar.size_flags_vertical = SIZE_EXPAND_FILL; grid.cols = _cols(z.x - SIDE - 34.0); how.visible = false; add_child(how); open_ways = true
## Upright: one below the other. How points are earned takes the place of the steps while somebody reads it.
func _below(z: Vector2) -> void:
	add_child(top); add_child(how); add_child(ways); add_child(offer); add_child(heads); add_child(bar); add_child(all); grid.cols = _cols(z.x); grid.tall = 64.0; bar.size_flags_vertical = SIZE_EXPAND_FILL; custom_minimum_size.y = z.y; bar.custom_minimum_size.y = 160.0; ways.visible = false
func _cols(w: float) -> int: return clampi(int(w / (440.0 if paid else 300.0)), 1, 2)
func _ways() -> void:
	how.text = TownPass.ui.hide if open_ways else TownPass.ui.how; ways.visible = open_ways; bar.visible = not open_ways; heads.visible = bar.visible; refresh()


func _fill_ways() -> void:
	var ui: Dictionary = TownPass.ui; ways.add_child(Kit.text(ui.how, 15, Pal.CREAM, "bold"))
	for q: Array in ui.ways: var h := Kit.row(10); var l := Kit.wrap(q[1], 14, Pal.MUTED); var n := Kit.text("+%d" % int(TownPass.num.points[q[0]]), 15, Pal.GOLD_L, "bold"); n.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(l); h.add_child(n); ways.add_child(h)
	ways.add_child(Kit.wrap(ui.ways_foot, 14, Pal.FAINT)); if not beside: ways.size_flags_vertical = SIZE_EXPAND_FILL


## 0 is everything that waits.
func collect(n: int) -> void:
	var got := of.collect_all() if n == 0 else [of.collect(n)]; var s := of.said(got); if s == "": return
	Phone.buzz("good"); panels.wants.emit("sound", "goal" if got.size() > 1 else "coin"); panels.wants.emit("save", null); today.text = s; today.add_theme_color_override("font_color", Pal.GOLD_L); told = Time.get_ticks_msec() + 4000; refresh()


func refresh() -> void:
	var ui: Dictionary = TownPass.ui; var now_ := of.reached(); var left := of.left(); var key := "%d %d %d %s %s" % [of.serial, of.points, left, of.offered(), Store.shop().state(TownPass.PRODUCT) + Store.shop().price(TownPass.PRODUCT)]
	if told > 0 and Time.get_ticks_msec() > told: told = 0; shown = ""; today.add_theme_color_override("font_color", Pal.MUTED)
	if key == shown: return
	shown = key; step.text = ui.step % [now_, TownPass.size()]; var one := int(TownPass.num.step); meter.put(1.0 if of.full() else (of.points % one) / float(one)); next.text = "" if of.full() else ui.next % [one - of.points % one, now_ + 1]
	if told == 0: today.text = ui.full if of.full() else ui.today % left if left > 0 else ui.none % int(TownPass.num.a_day)
	if of.offered() != paid: paid = of.offered(); grid.cols = _cols(grid.size.x); grid._lay(false)
	all.visible = of.waiting().size() > 1; offer.show_(); offer.visible = offer.has and (beside or not open_ways); heads.queue_redraw(); heads.visible = paid and bar.visible
	for r in rows: r.show_()


## The first step that waits, or else the next one, is in sight when the page opens.
func _see() -> void:
	for i in 3: if is_inside_tree(): await get_tree().process_frame
	if not is_inside_tree() or rows.is_empty(): return
	var l := of.waiting(); var n: int = l[0] if not l.is_empty() else mini(of.reached() + 1, rows.size()); bar.scroll_vertical = int(maxf(0.0, rows[n - 1].position.y - TALL - 8.0))


## What the two sides are called, over the steps.
class Heads extends Control:
	var page: PassPage
	func _init(p: PassPage) -> void: page = p; custom_minimum_size.y = 20.0; mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(queue_redraw); p.grid.resized.connect(queue_redraw)
	func _draw() -> void:
		var g := page.grid; for i in g.cols:
			var w := (g.size.x - g.gap * (g.cols - 1)) / g.cols; var x := i * (w + g.gap); var c := Row.halves(w, true)
			draw_string(Kit.sans(true), Vector2(x + c[0].position.x, 15), TownPass.ui.free, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.CREAM); draw_string(Kit.sans(true), Vector2(x + c[1].position.x, 15), TownPass.ui.paid_own if page.of.own() else TownPass.ui.paid, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.CREAM)


## About the paid side: one quiet button where it can be bought, and what you should know before.
class Offer extends PanelContainer:
	var of: TownPass; var has := false; var lines := Kit.wrap("", 14, Pal.MUTED); var buy := Kit.button("", "soft", 15); var why := Kit.wrap("", 14, Pal.EMBER)
	func _init(p: TownPass) -> void:
		of = p; add_theme_stylebox_override("panel", PageBits.lit(12, 10)); var v := Kit.col(8); add_child(v); for c: Control in [lines, buy, why]: v.add_child(c)
		why.visible = false; buy.custom_minimum_size.y = Phone.tall(38.0); buy.pressed.connect(func() -> void: why.visible = false; Store.shop().buy(TownPass.PRODUCT)); Store.shop().failed.connect(_failed)
	func _failed(s: String) -> void: why.text = s; why.visible = s != ""
	func show_() -> void:
		var ui: Dictionary = TownPass.ui; var s := Store.shop(); var at := s.state(TownPass.PRODUCT); has = of.offered(); if not has: return
		lines.text = "%s %s" % [ui.own, ui.wear] if of.own() else "%s %s %s" % [ui.once, ui.fair, ui.training]
		buy.visible = not of.own(); buy.disabled = at != "buy"; buy.text = ui.pending if at == "pending" else ui.buy % s.price(TownPass.PRODUCT); if of.own(): why.visible = false


## One step: its number, what everybody gets, and what the paid side adds.
class Row extends Control:
	const DISC := 40.0
	var page: PassPage; var n := 0; var a: Cell; var b: Cell; var lit := false
	func setup(p: PassPage, step_: int) -> void:
		page = p; n = step_; mouse_filter = MOUSE_FILTER_PASS; a = Cell.new(TownPass.gift(n), n); b = Cell.new(TownPass.paid(n), n); add_child(a); add_child(b); a.pressed.connect(func() -> void: page.collect(n)); resized.connect(_fit)
	## Where the free and the paid side are in a row that is so wide.
	static func halves(w: float, both: bool) -> Array[Rect2]:
		var room := w - DISC; if not both: return [Rect2(DISC, 0, room, 0), Rect2(DISC, 0, 0, 0)]
		var x := floorf((room - 8.0) * 0.46); return [Rect2(DISC, 0, x, 0), Rect2(DISC + x + 8.0, 0, room - 8.0 - x, 0)]
	func _fit() -> void: var h := halves(size.x, page.paid); for i in 2: var c: Cell = [a, b][i]; c.position = h[i].position; c.size = Vector2(h[i].size.x, size.y)
	func show_() -> void:
		var t := page.of; lit = n <= t.reached(); a.put(("many" if page.all.visible else "wait") if t.ready(n) else "done" if t.took.has(n) else "far"); b.visible = page.paid and b.name_ != ""; b.put("done" if lit and t.own() else "far" if t.own() else "off"); _fit(); queue_redraw()
	func _draw() -> void:
		var m := Vector2(16, size.y / 2.0); draw_circle(m, 15, PageBits.DEEP, true, -1, true); draw_arc(m, 15, 0, TAU, 40, Pal.GOLD if lit else Pal.LINE, 1.6, true); draw_string(Kit.sans(true), m + Vector2(-15, 5), str(n), HORIZONTAL_ALIGNMENT_CENTER, 30, 14, Pal.GOLD_L if lit else Pal.FAINT)


## What one side of a step gives. The free one is a button while it waits.
class Cell extends Button:
	var x := {}; var n := 0; var state := ""; var name_ := ""; var sub := ""; var sign_ := ""
	func _init(what: Dictionary, step_: int) -> void:
		x = what; n = step_; focus_mode = FOCUS_NONE; clip_contents = true; Kit.give(self); var ui: Dictionary = TownPass.ui
		if x.has("gold"): name_ = ui.gold % int(x.gold); sub = ui.gold_sub; sign_ = "gold"
		elif x.has("mats"): name_ = ui.mats % int(x.mats); sub = ui.mats_sub; sign_ = "mats"
		elif x.has("look"): var w := TownPass.look_words(x.look); name_ = w[0]; sub = w[1]; sign_ = str(x.look).get_slice("_", 0)
		elif x.has("bonus"): var w := TownPass.bonus_words(x.bonus); name_ = w[0]; sub = w[1]; sign_ = x.bonus
	func waits() -> bool: return state in ["wait", "many"]
	func put(s: String) -> void:
		if s == state: return
		state = s; var go := waits(); disabled = not go; mouse_filter = MOUSE_FILTER_STOP if go else MOUSE_FILTER_PASS; focus_mode = FOCUS_ALL if go else FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND if go else CURSOR_ARROW
		if go: Kit.paint(self, "go" if s == "wait" else "pay")        # with a button for all of them these are not bright
		else: var box := Kit.level("card" if s == "done" else "off"); for k in ["normal", "hover", "pressed", "disabled"]: add_theme_stylebox_override(k, box)
		queue_redraw()
	func _draw() -> void:
		if name_ == "": return
		var go := state == "wait"; var y := size.y / 2.0; var c := Pal.ON if go else Pal.CREAM if state in ["done", "many"] else Pal.MUTED; var c2 := Pal.ON_2 if go else Pal.EMBER if state == "many" else Pal.GOOD if state == "done" else Pal.FAINT; PassPage.sign_of(self, sign_, Vector2(22, y), Pal.ON if go else PageBits.GOLD if state in ["done", "many"] else Pal.FAINT)
		var w := size.x - 52.0; draw_string(Kit.sans(true), Vector2(43, y - 4.0), Kit.cut(name_, w, 14, true), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
		draw_string(Kit.sans(), Vector2(43, y + 15.0), Kit.cut(TownPass.ui.collect if waits() else TownPass.ui.got if state == "done" and (x.has("gold") or x.has("mats")) else sub, w - (18.0 if state == "done" else 0.0), 14), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c2 if waits() or x.has("gold") or x.has("mats") else Pal.MUTED if state == "done" else Pal.FAINT)
		if state == "done": var o := Vector2(size.x - 22.0, y + 5.0); draw_polyline(PackedVector2Array([o + Vector2(0, 5), o + Vector2(4, 9), o + Vector2(12, 0)]), Pal.GOOD, 2.0, true)


## The small sign of a reward, about 28 wide.
static func sign_of(on: CanvasItem, kind: String, m: Vector2, c: Color) -> void:
	var d := Pal.INK; var c2 := c.darkened(0.32); var p := func(l: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, l.size(), 2): v.append(m + Vector2(l[i], l[i + 1]))
		return v
	match kind:
		"gold": Kit.coin(on, m, 10.0, 1.0 if c != Pal.FAINT else 0.55)
		"mats":        # two bars of metal, and one on top
			for o: Vector2 in [Vector2(-7, 5), Vector2(7, 5), Vector2(0, -4)]: on.draw_colored_polygon(p.call([o.x - 6, o.y + 4, o.x - 4, o.y - 4, o.x + 4, o.y - 4, o.x + 6, o.y + 4]), c if o.x == 0 else c2)
		"trim": on.draw_colored_polygon(p.call([-4, -11, 4, -11, 10, 9, 5, 7.5, 0, 11, -5, 7.5, -10, 9]), c); on.draw_polyline(p.call([-8.4, 5, -4.4, 3.4, 0, 6.6, 4.4, 3.4, 8.4, 5]), d, 1.8, true)
		"coat": PageBits.glyph(on, "paw", m, 0.78, c)
		"away": on.draw_arc(m, 9.5, 0, TAU, 28, c, 2.2, true); on.draw_polyline(p.call([0, -5.5, 0, 0.5, 4.5, 3]), c, 2.0, true)        # a clock
		"town": PageBits.glyph(on, "open", m, 0.74, c)
		"chest": on.draw_rect(Rect2(m + Vector2(-11, -1), Vector2(22, 10)), c); on.draw_colored_polygon(p.call([-11, -2.4, -11, -6, -8, -9.5, 8, -9.5, 11, -6, 11, -2.4]), c2); on.draw_rect(Rect2(m + Vector2(-2.4, -4), Vector2(4.8, 7)), d); on.draw_circle(m + Vector2(0, -0.6), 1.4, c, true, -1, true)
		"name", "title":        # a name plate, and one with a star
			on.draw_rect(Rect2(m + Vector2(-12, -6.5), Vector2(24, 13)), c, false, 1.8); if kind == "title": on.draw_colored_polygon(Kit.star(m, 5.4), c)
			else: for y: float in [-1.8, 2.4]: on.draw_line(m + Vector2(-7.5, y), m + Vector2(7.5 if y < 0.0 else 3.0, y), c, 1.8, true)
		"coins": for q: Array in [[-6, 4, 5], [5, -5, 4], [7, 6, 3]]: on.draw_circle(m + Vector2(q[0], q[1]), q[2], c, true, -1, true); on.draw_line(m + Vector2(q[0], q[1] - q[2] - 1.5), m + Vector2(q[0], q[1] - q[2] - 4.5), c2, 1.6, true)
		"frame": on.draw_rect(Rect2(m + Vector2(-9.5, -10), Vector2(19, 20)), c, false, 2.6); on.draw_circle(m + Vector2(0, -2), 3.6, c2, true, -1, true); on.draw_colored_polygon(p.call([-5.6, 7, -4, 3, 4, 3, 5.6, 7]), c2)
		"income": PageBits.glyph(on, "level", m, 0.72, c)
