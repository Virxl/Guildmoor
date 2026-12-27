extends "res://dev/winhands.gd"
## The Town pass with a real mouse, in the window and on the phone: godot --path . res://dev/passclick.tscn -- --offscreen --save=user://passclick.json [--phone --window=1080x2400 --dpi=420]
## The page as a tab of the goals and as a window, collecting, the shop that is not there, buying, a refund. pics=TAG: only pictures of it in every state, as user://pass_<state><TAG>.png
class Fake extends Store:
	var there := false; var at := "buy"; var asked := 0
	func open() -> bool: return there
	func owns(p: String) -> bool: return p == "pass_1" and at == "owned"
	func state(p: String) -> String: return at if there and p == "pass_1" else "none"
	func price(p: String) -> String: return "5,99 €" if there and p == "pass_1" else ""
	func buy(_p: String) -> void: asked += 1; turn("pending")
	func turn(x: String) -> void: at = x; changed.emit()
var fake := Fake.new(); var pics := ""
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
		var q := c.get_global_rect(); if q.position.x < r.position.x or q.end.x > r.end.x: ok(false, "%s: %s sticks out %s of %s" % [what, c, q, r])
		if c is PassPage.Cell and c.name_ != "": ok(Kit.sans(true).get_string_size(c.name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x <= c.size.x - 52.0 and Kit.sans().get_string_size(c.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x <= c.size.x - 52.0 - (18.0 if c.state == "done" else 0.0), "%s: room for %s / %s in %d" % [what, c.name_, c.sub, c.size.x])
	if Phone.tall_: for b: BaseButton in p.find_children("*", "BaseButton", true, false): if b.is_visible_in_tree() and not b.disabled: ok(b.size.y >= 44.0, "%s: %s is tall enough for a finger" % [what, b])
func buying(p: PassPage) -> bool: return p.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.is_visible_in_tree() and (b.text.contains("€") or b.text == TownPass.ui.pending)) or p.offer.is_visible_in_tree() or p.rows.any(func(r: PassPage.Row) -> bool: return r.b.is_visible_in_tree())
func save_pic(state: String) -> void: await wait(0.6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://pass_%s%s.png" % [state, pics])
func show_pass() -> void: main._go("goals"); await wait(0.4); goals().show_tab(6); await wait(0.5)


func _ready() -> void:
	for x in OS.get_cmdline_user_args(): if x.begins_with("pics="): pics = x.trim_prefix("pics=")
	Store.one = fake; var file := "user://passclick.json"; for e in ["", ".bak"]: if FileAccess.file_exists(file + e): DirAccess.remove_absolute(file + e)
	await get_tree().process_frame; var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = file; g.reset(); var stand: Node = load("res://dev/shot_menus.gd").new(); stand._stand(g, "late", {calm = "1", stage = "prepare"}); stand.free(); g.reach(); g.save(); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(6.5 if pics != "" else 1.2); g = main.game; var t := f()
	for i in 5: (g.feature("goals") as Goals).collect_all()
	g.heights = 13; t.points = 640; t._changed()
	if pics != "": await _pictures(); print("DONE"); get_tree().quit(); return
	# a tab beside the goals, with its mark
	ok(g.features.any(func(x: Feature) -> bool: return x.mark("goals")), "something waits"); GoalsPanel.tab = 0; main._go("goals"); await wait(0.5); var gp := goals(); ok(seen(gp.tabs[6]) and gp.tabs[6].get_index() == 1 and gp.tabs[6].mark, "the tab stands beside the goals and has its mark"); await click(mid(gp.tabs[6])); await wait(0.5); var p := page(); ok(p != null and GoalsPanel.tab == 6 and not gp.tabs[6].mark, "a click opens it"); whole(p, "no shop")
	ok(not buying(p) and not p.paid, "without a shop nothing about buying is shown"); ok(p.step.text == TownPass.ui.step % [6, 30] and p.next.text == TownPass.ui.next % [60, 7], "where you are: %s, %s" % [p.step.text, p.next.text]); ok(p.today.text == TownPass.ui.today % t.left(), p.today.text)
	# how points are earned
	if not p.beside: await click(mid(p.how)); await wait(0.2); ok(p.ways.is_visible_in_tree() and not p.bar.is_visible_in_tree(), "how points are earned"); whole(p, "ways"); await click(mid(p.how)); await wait(0.2)
	ok(p.bar.is_visible_in_tree() and (not p.beside or p.ways.is_visible_in_tree()), "and the steps")
	# collecting one, and all
	var r := p.rows[0]; p.bar.scroll_vertical = 0; await wait(0.2); ok(r.a.waits() and seen(r.a), "the first step waits: " + r.a.state); var bank := g.rules.bank; var pay := t.gold(1); await click(mid(r.a)); await wait(0.1); ok(t.took.has(1) and g.rules.bank >= bank + pay * 0.99 and r.a.state == "done", "one click collects it"); ok(p.today.text.contains(Kit.cash(pay)), "and says what it was: " + p.today.text)
	bank = g.rules.life; await click(mid(r.a)); ok(t.took.size() == 1, "only once"); ok(seen(p.all), "one button for all"); await click(mid(p.all)); await wait(0.3); ok(t.waiting().is_empty() and not p.all.visible and t.took.size() == 6, "Collect all takes the rest"); ok(not t.mark("goals"), "and the mark is gone")
	p.bar.scroll_vertical = 99999; await wait(0.3); ok(seen(p.rows[29].a) and p.bar.get_global_rect().grow(2.0).encloses(p.rows[29].get_global_rect()), "the last step can be reached")
	# the shop opens
	fake.there = true; fake.turn("buy"); await wait(1.4); p = page(); ok(p.paid and p.offer.is_visible_in_tree(), "with a shop the paid side is there"); whole(p, "shop"); ok(not t.mark("goals") and not t.mark("pass"), "but no mark for something to buy"); ok(p.offer.lines.text.contains(TownPass.ui.once) and p.offer.lines.text.contains(TownPass.ui.fair) and p.offer.buy.text == TownPass.ui.buy % "5,99 €", "what it is and what it costs: " + p.offer.buy.text)
	p.bar.scroll_vertical = 0; await wait(0.2); ok(p.rows.filter(func(x: PassPage.Row) -> bool: return x.b.name_ != "" and x.b.is_visible_in_tree()).size() == range(1, 31).filter(func(n_: int) -> bool: return not TownPass.paid(n_).is_empty()).size(), "every paid reward is shown"); ok(p.rows[0].b.state == "off" and p.rows[0].b.disabled, "and not yours yet"); var rate := g.rules.rate()
	if p.beside: (p.offer.get_parent().get_parent().get_parent() as ScrollContainer).ensure_control_visible(p.offer.buy); await wait(0.2)
	ok(seen(p.offer.buy), "the button is on screen"); await click(mid(p.offer.buy)); await wait(0.9); ok(fake.asked == 1 and p.offer.buy.disabled and p.offer.buy.text == TownPass.ui.pending, "a click asks the store, and then it waits"); await click(mid(p.offer.buy)); ok(fake.asked == 1, "once"); fake.failed.emit("No."); await wait(0.1); ok(p.offer.why.visible and p.offer.why.text == "No.", "a refusal is said here")
	fake.turn("owned"); await wait(1.2); ok(t.own() and t.gives("trim_leaves") and not t.gives("trim_moon") and is_equal_approx(g.rules.rate(), rate * (1.0 + t.income())) and t.income() > 0.0, "bought: everything up to the step at once"); ok(not p.offer.buy.visible and p.rows[0].b.state == "done" and p.rows[20].b.state == "far", "and the page says so"); whole(p, "owned")
	fake.turn("buy"); await wait(1.2); ok(not t.own() and is_equal_approx(g.rules.rate(), rate) and t.points == 640 and p.offer.buy.visible, "a refund takes the paid side, the steps stay"); fake.there = false; fake.turn("none"); await wait(1.2); ok(not buying(p), "and without the shop nothing is left of it")
	# as a window of its own
	fake.there = true; fake.turn("owned"); t.points = 3000; t._changed(); main._go("yard"); await wait(0.3); main.panels.open("pass"); await wait(0.7); p = page(); ok(p != null and main.over().visible and main.over().kind == "pass", "a window of its own"); if p: whole(p, "window"); ok(p.step.text == TownPass.ui.step % [30, 30] and p.next.text == "" and p.all.is_visible_in_tree() and seen(p.all), "at the end: " + p.step.text); await click(mid(p.all)); await wait(0.3); ok(t.waiting().is_empty() and t.gives("name_blue"), "all of it collected")
	main.over().shut(); await wait(0.2)
	if not Phone.on: main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; ok(f().points == 3000 and f().took.size() == 30, "saved, and read again")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)


func g_() -> Game: return main.game
func _pictures() -> void:
	var t := f(); await show_pass(); await save_pic("free"); if not page().beside: page().how.pressed.emit(); await save_pic("ways"); page().how.pressed.emit()
	g_().heights = 13; t.collect_all(); fake.there = true; fake.turn("buy"); await wait(1.0); await save_pic("buy"); page().bar.scroll_vertical = 700; await save_pic("buy2")
	fake.turn("owned"); t.points = 1890; t._changed(); await wait(1.0); page().bar.scroll_vertical = 480; await save_pic("own"); main._go("yard"); await wait(0.3); main.panels.open("pass"); await save_pic("window"); main.over().shut(false); t.points = 3000; t._changed(); t.collect_all(); await show_pass(); await save_pic("full")
	main._go("goals"); goals().show_tab(0); await save_pic("tabs")
