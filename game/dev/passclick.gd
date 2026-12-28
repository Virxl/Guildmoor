extends "res://dev/winhands.gd"
## The Town pass with a real finger on a phone held upright: godot --path . res://dev/passclick.tscn -- --offscreen --save=user://passclick.json --phone --window=1080x2400 --dpi=420 [part=free|paid|all]
## free: the page as a tab of the goals, the six chapters, collecting, without a shop. paid: the shop, buying, a refund, and the page as a window. pics=TAG: only pictures, as user://pass_<state><TAG>.png; show=free,buy says which
class Fake extends Store:
	var there := false; var at := "buy"; var asked := 0
	func open() -> bool: return there
	func owns(p: String) -> bool: return p == "pass_1" and at == "owned"
	func state(p: String) -> String: return at if there and p == "pass_1" else "none"
	func price(p: String) -> String: return "5,99 €" if there and p == "pass_1" else ""
	func buy(_p: String) -> void: asked += 1; turn("pending")
	func turn(x: String) -> void: at = x; changed.emit()
var fake := Fake.new(); var pics := ""; var part := "all"; var show_ := PackedStringArray()
func f() -> TownPass: return main.game.feature("pass")
func page() -> PassPage:
	for p: PassPage in main.find_children("*", "PassPage", true, false): if p.is_visible_in_tree() and p.of != null: return p
	return null
func goals() -> GoalsPanel: return main.panels.find_children("*", "GoalsPanel", true, false)[0]
func seen(c: Control) -> bool: return c.is_visible_in_tree() and on_screen(c.get_global_rect())
## Every word of the page has room, and nothing sticks out at the side.
func whole(p: PassPage, what: String) -> void:
	var r := p.get_global_rect().grow(1.5); ok(on_screen(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4))), "%s: on screen %s" % [what, r])
	for c: Control in p.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Control and x.is_visible_in_tree()):
		if c.get_parent() is PassPage.Cell or _in_picture(c): continue
		var q := c.get_global_rect(); if q.position.x < r.position.x or q.end.x > r.end.x: ok(false, "%s: %s sticks out %s of %s" % [what, c, q, r])
	for c: PassPage.Cell in p.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is PassPage.Cell and x.is_visible_in_tree() and x.pic != null):
		for l: Label in [c.name_, c.sub]: if l.visible and l.text != "": ok(Kit.sans(l == c.name_).get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, 14).y <= l.size.y + 3.0, "%s: room for %s in %s" % [what, l.text, l.size])
		ok(c.pic.position.y >= 0.0 and c.pic.position.y + c.pic.size.y <= c.size.y + 0.5, "%s: the picture of %s fits" % [what, c.name_.text])
	if Phone.tall_: for b: BaseButton in p.find_children("*", "BaseButton", true, false): if b.is_visible_in_tree() and not b.disabled: ok(b.size.y >= 44.0, "%s: %s is tall enough for a finger" % [what, b])
func _in_picture(c: Node) -> bool:
	while c and not c is PassPage: c = c.get_parent(); if c is PassPage.Cell or c is Pet.Portrait or c is TripsPage.View: return true
	return false
func buying(p: PassPage) -> bool: return p.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.is_visible_in_tree() and (b.text.contains("€") or b.text == TownPass.ui.pending)) or p.offer.is_visible_in_tree() or p.cap.b.is_visible_in_tree() or p.rows.any(func(r: PassPage.Row) -> bool: return r.b.is_visible_in_tree())
func save_pic(state: String) -> void: await wait(0.5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://pass_%s%s.png" % [state, pics])
func show_pass() -> void: main._go("goals"); await wait(0.3); goals().show_tab(2 if Phone.on else 6); await wait(0.4)
func into(p: PassPage, c: Control) -> void: p.bar.ensure_control_visible(c); await wait(0.15)


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("pics="): pics = x.trim_prefix("pics=")
		if x.begins_with("part="): part = x.trim_prefix("part=")
		if x.begins_with("show="): show_ = x.trim_prefix("show=").split(",")
	Store.one = fake; var file := "user://passclick.json"; for e in ["", ".bak"]: if FileAccess.file_exists(file + e): DirAccess.remove_absolute(file + e)
	await get_tree().process_frame; var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = file; g.reset(); var stand: Node = load("res://dev/shot_menus.gd").new(); stand._stand(g, "late", {calm = "1", stage = "prepare"}); stand.free(); g.reach(); g.settings.notes = false; g.save(); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(2.0 if pics != "" else 1.2); g = main.game; var t := f()
	for i in 5: (g.feature("goals") as Goals).collect_all()
	g.heights = 13; t.points = 640; t._changed()
	if pics != "": await _pictures(); print("DONE"); get_tree().quit(); return
	if part != "paid": await _free(g, t)
	if part != "free": await _paid(g, t)
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)


func _free(g: Game, t: TownPass) -> void:
	# a tab beside the goals, with its mark
	ok(g.features.any(func(x: Feature) -> bool: return x.mark("goals")), "something waits"); GoalsPanel.tab = 0; main._go("goals"); await wait(0.5); var gp := goals(); ok(seen(gp.tabs[2 if Phone.on else 6]) and gp.tabs[2 if Phone.on else 6].get_index() == 1 and gp.tabs[2 if Phone.on else 6].mark, "the tab stands beside the goals and has its mark"); await click(mid(gp.tabs[2 if Phone.on else 6])); await wait(0.5); var p := page(); ok(p != null and GoalsPanel.tab == (2 if Phone.on else 6) and not gp.tabs[2 if Phone.on else 6].mark, "a click opens it"); whole(p, "no shop")
	ok(not buying(p) and not p.paid, "without a shop nothing about buying is shown"); ok(p.step.text == TownPass.ui.step % [6, 60] and p.next.text == TownPass.ui.next % [700 - t.points, 7], "where you are: %s, %s" % [p.step.text, p.next.text]); ok(p.today.text == TownPass.ui.today % t.left(), p.today.text)
	# how points are earned
	if not p.beside: await click(mid(p.how)); await wait(0.2); ok(p.ways.is_visible_in_tree() and not p.bar.is_visible_in_tree(), "how points are earned"); whole(p, "ways"); await click(mid(p.how)); await wait(0.2)
	ok(p.bar.is_visible_in_tree() and (not p.beside or p.ways.is_visible_in_tree()), "and the tiers")
	# collecting one
	ok(p.open_ == 0 and p.rows.size() == 9 and p._now() == 1, "the first chapter"); var r := p.rows[0]; await into(p, r); ok(r.a.waits() and seen(r.a), "the first step waits: " + r.a.state); var had := g.rules.charges; await click(mid(r.a)); await wait(0.1); ok(t.took.has(1) and g.rules.charges + g.shifts_worked >= had + 4.9 and r.a.state == "done", "one click collects it"); ok(p.today.text.contains("5 quests"), "and says what it was: " + p.today.text)
	await click(mid(r.a)); ok(t.took.size() == 1, "only once"); ok(seen(p.all), "one button for all"); await click(mid(p.all)); await wait(0.3); ok(t.waiting().is_empty() and not p.all.visible and t.took.size() == 6, "Collect all takes the rest"); ok(not t.mark("goals"), "and the mark is gone")
	# the end of the chapter, and from chapter to chapter
	await into(p, p.cap); ok(seen(p.cap) and p.cap.size.y > PassPage.TALL * 1.4 and not p.cap.button.visible, "the perk at the end is large")
	for c in 6: await click(mid(p.chips.get_child(c))); await wait(0.2); p = page(); ok(p.open_ == c and p.rows.size() == 9 and p.rows[0].n == c * 10 + 1 and p.cap.n == c * 10 + 10, "chapter %d" % (c + 1)); ok(seen(p.chips.get_child(c)), "its button is on screen"); whole(p, "chapter %d" % (c + 1)); await into(p, p.cap); ok(p.bar.get_global_rect().grow(2.0).encloses(p.cap.get_global_rect()), "its end can be reached and seen whole")
	p.see(7); await wait(0.4); ok(p.open_ == 0 and seen(p.rows[6]), "the next tier is in sight"); ok(p.head.is_visible_in_tree() and not p.heads.visible, "the chapter has its name")
	# the perk
	t.points = 1000; t._changed(); await wait(1.2); await click(mid(p.all)); await wait(0.3); ok(t.lasting("room") == 1 and p.head.is_visible_in_tree() and p.rows.all(func(x: PassPage.Row) -> bool: return x.a.state == "done") and p.cap.small.text == TownPass.ui.yours, "a finished chapter"); main._go("yard"); await wait(0.3); await show_pass(); p = page(); ok(p.open_ == 1 and p._now() == 11, "afterwards the page opens with the next one"); await click(mid(p.chips.get_child(0))); await wait(0.2); ok(p.rows.all(func(x: PassPage.Row) -> bool: return x.size.y < PassPage.TALL), "and the finished one is quiet and short"); whole(p, "finished")
	t.points = 2000; t._changed(); for k in range(11, 20): t.collect(k)
	await click(mid(p.chips.get_child(1))); await wait(1.2); p = page(); await into(p, p.cap.button); ok(seen(p.cap.button) and not p.all.visible, "the last step has a button"); await click(mid(p.cap.button)); await wait(0.2); ok(t.lasting("pets") == 1 and not p.cap.button.visible and p.today.text.contains("faster pet growth"), "and one click collects the perk: " + p.today.text)


func _paid(g: Game, t: TownPass) -> void:
	t.took.clear(); t.points = 640; t._changed(); t.collect_all(); await show_pass(); var p := page(); if p.open_ != 0: p.turn(0)
	fake.there = true; fake.turn("buy"); await wait(1.3); p = page(); ok(p.paid and p.offer.is_visible_in_tree(), "with a shop the paid side is there"); whole(p, "shop"); ok(not t.mark("goals") and not t.mark("pass"), "but no mark for something to buy"); ok(p.offer.lines.text == TownPass.ui.about and p.heads.is_visible_in_tree() and p.offer.buy.text == TownPass.ui.buy % "5,99 €", "what it is and what it costs: " + p.offer.buy.text)
	var many := 0; for c in 6: p.turn(c); await wait(0.15); many += p.rows.filter(func(x: PassPage.Row) -> bool: return x.b.is_visible_in_tree()).size() + int(p.cap.b.is_visible_in_tree()); whole(p, "shop, chapter %d" % (c + 1))
	ok(many == range(1, 61).filter(func(n_: int) -> bool: return not TownPass.paid(n_).is_empty()).size(), "every paid reward is shown: %d" % many); ok(p.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text.contains("€")).size() == 1, "one button to buy"); p.turn(0); await wait(0.1); ok(p.rows[0].b.state == "off" and p.rows[0].b.disabled, "and not yours yet"); var rate := g.rules.rate()
	await into(p, p.offer.buy); ok(seen(p.offer.buy), "the button is on screen"); await click(mid(p.offer.buy)); await wait(0.9); ok(fake.asked == 1 and p.offer.buy.disabled and p.offer.buy.text == TownPass.ui.pending, "a click asks the store, and then it waits"); await click(mid(p.offer.buy)); ok(fake.asked == 1, "once"); fake.failed.emit("No."); await wait(0.1); ok(p.offer.why.visible and p.offer.why.text == "No.", "a refusal is said here")
	fake.turn("owned"); await wait(1.2); ok(t.own() and t.gives("trim_leaves") and not t.gives("trim_moon") and is_equal_approx(g.rules.rate(), rate * (1.0 + t.income())) and t.income() > 0.0, "bought: everything up to the step at once"); ok(not p.offer.visible and p.rows[0].b.state == "done" and p.rows[8].b.state == "far", "and the page says so"); whole(p, "owned")
	fake.turn("buy"); await wait(1.2); ok(not t.own() and is_equal_approx(g.rules.rate(), rate) and t.points >= 640 and t.took.size() == 6 and p.offer.visible, "a refund takes the paid side, the steps stay: %s" % [[g.rules.rate() / rate, t.points, t.took.size()]]); fake.there = false; fake.turn("none"); await wait(1.2); ok(not buying(p), "and without the shop nothing is left of it")
	# as a window of its own
	fake.there = true; fake.turn("owned"); t.points = 6000; t._changed(); main._go("yard"); await wait(0.3); main.panels.open("pass"); await wait(0.7); p = page(); ok(p != null and main.over().visible and main.over().kind == "pass", "a window of its own"); whole(p, "window"); ok(p.step.text == TownPass.ui.step % [60, 60] and p.next.text == "" and p.all.is_visible_in_tree() and seen(p.all), "at the end: " + p.step.text); await click(mid(p.all)); await wait(0.3); ok(t.waiting().is_empty() and t.gives("name_blue") and t.gives("trim_crown"), "all of it collected"); whole(p, "all collected")
	main.over().shut(); await wait(0.2); g.save(); var h := Game.new(g.content); h.path = g.path; ok(h.load_save() and (h.feature("pass") as TownPass).points == 6000 and (h.feature("pass") as TownPass).took.size() == 60, "saved, and read again"); h.let_go()


func g_() -> Game: return main.game
func _pictures() -> void:
	var t := f(); var on := func(s: String) -> bool: return show_.is_empty() or s in show_
	if on.call("free"): await show_pass(); await save_pic("free")
	if on.call("ways"): await show_pass(); page().how.pressed.emit(); await save_pic("ways")
	t.collect_all(); fake.there = true; fake.turn("buy")
	for q: Array in [["buy", 640, 0, 0], ["end", 640, 0, 9999], ["two", 1390, 1, 0], ["three", 2540, 2, 0], ["four", 3260, 3, 0], ["four2", 3260, 3, 560], ["five", 4450, 4, 0], ["five2", 4450, 4, 9999], ["six", 5120, 5, 0], ["six2", 5120, 5, 9999], ["done", 5120, 0, 0], ["own", 3260, 3, 0]]:
		if not on.call(q[0]): continue
		t.took.clear(); t.points = q[1]; t._changed(); t.collect_all(); if q[0] == "own": fake.turn("owned")
		await show_pass(); page().turn(q[2]); await wait(0.6); page().bar.scroll_vertical = q[3]; await save_pic(q[0])
	if on.call("window"): main._go("yard"); await wait(0.3); main.panels.open("pass"); await save_pic("window"); main.over().shut(false)
