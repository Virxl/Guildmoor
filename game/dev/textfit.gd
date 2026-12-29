extends "res://dev/screen_test.gd"
## Run bash dev/screen_test.sh once in the scratch mirror, then:
## textfit.tscn -- --phone --offscreen --save=user://textfit.json size=0 ui=1 [long] [skip_quests]
## long adds phoneclick's interaction routes, including the maker and the dungeon.
const Probe = preload("res://dev/draw_probe.gd")
const VALUES := [999.0, 557000.0, 999000.0, 1e6, 9.994e45, 9.999e299]
var painted := 0
var visits := 0
var issues := {}
var context := ""
var ink := []
var buttons := []
var count := 0

func test(yes: bool, issue: String) -> void:
	n += 1
	if yes or issues.has(issue): return
	issues[issue] = true; bad += 1; print("FAIL ", tag, " ", context, " ", issue)

func rect(c: Control, box: Rect2, s: String) -> void:
	var r := c.get_global_transform() * box
	var p := c.get_parent()
	while p is Control:
		if p.clip_contents or p is ScrollContainer:
			var limit: Rect2 = p.get_global_rect()
			if p is ScrollContainer:
				if not in_strip(c): test(r.position.x >= limit.position.x - 2 and r.end.x <= limit.end.x + 2, "list crops " + s)
				r = r.intersection(limit)
				if not r.has_area(): return
			else: test(limit.grow(2).encloses(r), "cropped " + s + " " + str(r) + " in " + str(limit))
		p = p.get_parent()
	test(safe().grow(2).encloses(r), "edge " + s + " " + str(r))
	if main.panels.is_ancestor_of(c) or main.side.is_ancestor_of(c):
		test(r.end.y <= main.dock.global_position.y + 1, "under menu " + s)
	if r.size.x <= 4 or r.size.y <= 4: return
	for q: Array in ink:
		if q[0] == c and q[1] == r and q[2] == s: continue # a second repaint in one frame
		if r.grow(-2).intersects(q[1]): test(false, "overlap " + s + " / " + q[2])
	for b: BaseButton in buttons:
		if b != c and not b.is_ancestor_of(c) and not c.is_ancestor_of(b) and r.grow(-2).intersects(Fingers.seen(b)): test(false, s + " overlaps " + words(b))
	ink.append([c, r, s])

func drawn(c: Control, q: Array) -> void:
	painted += 1
	var f: Font = q[0]; var at: Vector2 = q[1]; var s: String = q[2]; var w: float = q[4]; var z: int = q[5]
	if q[6] != 0:
		var para := TextParagraph.new()
		para.width = w; para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
		para.add_string(s, f, z)
		test(para.get_line_count() <= q[6], "missing wrapped line " + s)
		for i in para.get_line_count():
			var span := para.get_line_range(i)
			drawn(c, [f, at, s.substr(span.x, span.y - span.x).strip_edges(), q[3], w, z, 0])
			at.y += para.get_line_size(i).y
		return
	var width := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var x := at.x
	if w >= 0:
		test(width <= w + 1, "'%s' needs %.1f of %.1f" % [s, width, w])
		if q[3] == HORIZONTAL_ALIGNMENT_CENTER: x += (w - width) / 2
		elif q[3] == HORIZONTAL_ALIGNMENT_RIGHT: x += w - width
	var box := Rect2(x, at.y - z * 0.8, width, z * (0.8 if s.is_valid_int() or s.ends_with("%") else 1.0))
	if c is Hud.Job and "each" in s and "skip_quests" in OS.get_cmdline_user_args(): return # owner tracks this box separately
	if c is Hud.Height: return # transformed milestone overlay, only check the width
	test(Rect2(Vector2.ZERO, c.size).grow(2).encloses(box), "'%s' outside %s in %s" % [s, box, c.size])
	rect(c, box, s)

func printed(c: Control) -> void:
	var s: String = c.text
	if s.strip_edges().is_empty(): return
	var f := c.get_theme_font("font"); var z := c.get_theme_font_size("font_size")
	var w := c.size.x; var align: int = c.horizontal_alignment if c is Label else c.alignment
	if c is Button and not c.flat: w -= c.get_theme_stylebox("normal").get_minimum_size().x
	var dim := f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z)
	if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF:
		test(c.get_line_count() <= c.get_visible_line_count(), "missing line " + s)
		dim = Vector2(w, c.get_line_count() * z)
	else:
		var ellipsis: bool = c.text_overrun_behavior in [TextServer.OVERRUN_TRIM_ELLIPSIS, TextServer.OVERRUN_TRIM_WORD_ELLIPSIS]
		test(dim.x <= w + 1 or ellipsis, "%s '%s' needs %.1f of %.1f" % [c.get_class(), s, dim.x, w])
		dim.x = minf(dim.x, w); dim.y = z * s.split("\n").size()
	test(dim.y <= c.size.y + 2, "too short " + s)
	var x: float = (c.size.x - dim.x) * [0.0, 0.5, 1.0, 0.0][align]
	var y := (c.size.y - dim.y) / 2
	if c is Label and c.vertical_alignment == VERTICAL_ALIGNMENT_TOP: y = 0
	# Font size includes leading. Keep that out of the ink bounds of stacked labels.
	var lead := 0.1 * z if c is Label else 0.0
	rect(c, Rect2(Vector2(x, y + lead), dim - Vector2(0, 2 * lead)), s)

func look(what: String, top: Node = null) -> void:
	await frames(4)
	context = what; visits += 1; ink.clear(); buttons.clear()
	if main.pop.visible and main.pop.kind == "away": test(absf(main.pop.size.x - main.W) < 1.0, "welcome back width %s on %s" % [main.pop.size.x, main.W])
	var root: Node = top if top else main.pop if main.pop.visible else main
	var all := []
	for c: Control in root.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c.modulate.a < 0.1 or c.is_queued_for_deletion(): continue
		if root == main and main.panels.visible and not (main.panels.is_ancestor_of(c) or main.dock.is_ancestor_of(c) or main.top.is_ancestor_of(c)): continue
		if not c.size.x or not c.size.y: continue
		if c is BaseButton and Fingers.seen(c).has_area(): buttons.append(c)
		all.append(c)
	for c: Control in all:
		if c is Label or c is Button: printed(c)
		for q: Array in c.get_meta(&"_lines", []): drawn(c, q)
	count += ink.size()
	print("VISIT ", what, " ", ink.size(), " lines")

func _ready() -> void:
	if not setup(): return
	Probe.active = true; seed(571)
	await stand("late")
	var g: Game = main.game; var gl: Guild = g.feature("guild")
	g.me.name = "W".repeat(16)
	gl.state().name = "W".repeat(20); gl.state().members.p1.name = "Ж".repeat(16)
	gl.state().version += 1
	await look("town")
	for i in VALUES.size():
		g.rules.bank = VALUES[i]; g.rules.lv[0] = [1, 999, 1000, 1001, 1200, 1500][i]
		g.rules.charges = [1, 2, 3, 9, 10, 99][i]; g.boosts(); main.side.shop.refresh()
		await wait(0.24); await look("town " + Kit.num(VALUES[i]))
	main.sheet_to(2); await wait(0.4)
	var shop: Shop = main.side.shop
	for i in range(0, int(shop.roll.get_v_scroll_bar().max_value), maxi(120, int(shop.roll.size.y * 0.8))):
		shop.roll.go(i, false); await look("upgrades %d" % i, main.side)
	main.sheet_to(1); await wait(0.4)
	for i in range(1, 100):
		main.toasts.add("jobs", Trips.ui.done % Trips.place("cavern").name, "+%s in %s" % [Kit.cash(VALUES[-1]), Game.span(1e11)])
		if i in [1, 2, 9, 10, 99]: await look("toast x%d" % i, main.toasts)
	clear()
	for k: String in ["company", "raid", "gear", "goals", "pets", "depths", "stats", "mastery", "settings"]:
		main._go(k); await wait(0.4); await look(k)
		match k:
			"company":
				var p := guild()
				for t: String in p._tabs(): p.turn(t); await look("guild " + t)
				p.editing = true; p._build(); await look("guild edit")
				p.editing = false; p._build()
			"gear":
				var p := page(GearPage) as GearPage
				for s: String in GearPage.LEFT + GearPage.RIGHT: p.look_at_place(s); await look("gear " + s)
				p.show_sets(); await look("sets")
			"goals":
				var p := page(GoalsPanel) as GoalsPanel
				for i in 3: p.show_tab(i); await look("rewards %d" % i)
			"pets": await trips(page(PetsPage))
	main._go("yard"); await wait(0.4)
	main.panels.open("fish"); await wait(0.4); await look("fishing")
	var fish := main.pop.body.get_child(0) as FishPage
	if fish: fish._book(true); await look("fish book")
	main.pop.shut(false)
	await windows()
	if "long" in OS.get_cmdline_user_args():
		await stand("late"); await one_page("company"); await one_page("raid"); await one_page("gear"); await one_page("goals")
		await stand("late"); await depths()
		await stand("late"); await clan()
		await stand("late"); await start()
	for stage in ["prepare", "pick", "solo"]:
		await stand("late", stage)
		main._go("raid"); await wait(0.4); await look("raid " + stage)
		if stage == "solo":
			main._go("company"); await wait(0.4); await look("find")
			var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
			await full_finder()
			guild().turn("create"); await look("create")
			test(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= before, "guild search left orphan nodes")
	test(painted > 100, "draw probe missing, run dev/screen_test.sh in scratch mirror")
	print("RESULT %d views, %d visible lines, %d draw calls" % [visits, count, painted])
	done()

func pulls(_what: String, _top: Node = null) -> void:
	await frames(1)
