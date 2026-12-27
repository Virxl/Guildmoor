extends "res://dev/winhands.gd"
## The pages Looks and Shop with a real mouse: godot --path . res://dev/lookclick.tscn -- --offscreen --save=user://lookclick.json [--phone --window=1080x2400 --dpi=420]
## From Settings to Looks, changing yourself, trying something on, to the shop, a purchase that fails, one that waits, one that is paid, wearing it, a refund, and the game where there is no shop.
var account := {}; var cost := {supporter = "4,99 €", cloaks = "3,99 €", coats = "2,99 €", lights = "3,99 €", pass_1 = "5,99 €"}
var seller: Store.Seller
func w() -> Wardrobe: return main.game.feature("wardrobe")
func page(kind: String) -> Control:
	for p: Control in main.find_children("*", kind, true, false): if p.is_visible_in_tree(): return p
	return null
func looks() -> LookPage: return page("LookPage")
func shop_() -> StorePage: return page("StorePage")
func seen(c: Control) -> bool: return c != null and c.is_visible_in_tree() and on_screen(c.get_global_rect())
func inside(p: Control, words: String) -> Button:
	for b: Button in p.find_children("*", "Button", true, false): if b.is_visible_in_tree() and b.text == words: return b
	return null
## Scrolls to something in a list and clicks it.
func press(bar: ScrollContainer, c: Control) -> void:
	if bar: bar.ensure_control_visible(c); await wait(0.15)
	ok(on_screen(Rect2(mid(c), Vector2.ZERO)) and (bar == null or bar.get_global_rect().has_point(mid(c))), "%s can be reached" % c); await click(mid(c)); await wait(0.15)
func tile(id: String) -> LookPage.Tile:
	for t in looks().tiles: if t.l.id == id: return t
	return null
func tab(id: String) -> void:
	var i := 0; for q: Dictionary in Wardrobe.data.tabs:
		if q.id == id: for b: Button in looks().tabs.get_children(): if b.text == q.name or str(b.get("word")) == q.name: await click(mid(b)); await wait(0.25); i = 1; break
	ok(i == 1 and looks().tab == id, "tab " + id)
## Every word has room, everything is on the screen and large enough for a finger.
func whole(p: Control, what: String) -> void:
	var r := p.get_global_rect().grow(1.5); ok(on_screen(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4))), "%s: on screen %s" % [what, r]); var small: Array[Rect2] = []
	for c: Control in p.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree(): continue
		var q := c.get_global_rect(); if (c is BaseButton or c is Label) and (q.position.x < r.position.x or q.end.x > r.end.x): ok(false, "%s: %s sticks out %s of %s" % [what, c, q, r])
		if c is Label and c.text != "" and c.autowrap_mode == TextServer.AUTOWRAP_OFF: var z: float = c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x; ok(z <= c.size.x + 1.0, "%s: room for %s, %.0f in %.0f" % [what, c.text, z, c.size.x])
		if c is Label: ok(c.get_theme_font_size("font_size") >= 14, "%s: %s is large enough to read" % [what, c.text])
		if c is BaseButton and Phone.tall_: ok(c.size.y >= 44.0 and c.size.x >= 44.0, "%s: %s is large enough for a finger %s" % [what, c, c.size]); small.append(q)
	for i in small.size(): for j in i: ok(small[i].get_center().distance_to(small[j].get_center()) >= 46.0, "%s: buttons lie apart %s %s" % [what, small[i], small[j]])
func settings() -> void: main.panels.part = "game"; main._go("settings"); await wait(0.5)
func shut() -> void: if main.over().visible: main.over().shut(); await wait(0.35)


func _ready() -> void:
	seller = load("res://dev/fake_seller.gd").new(account, {}); Store.file = "user://lookclick_store.json"; if FileAccess.file_exists(Store.file): DirAccess.remove_absolute(Store.file)
	Store.one = Store.new(); Store.one.sell_with(seller); var file := "user://lookclick.json"; for e in ["", ".bak"]: if FileAccess.file_exists(file + e): DirAccess.remove_absolute(file + e)
	await get_tree().process_frame; var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = file; g.reset(); var stand: Node = load("res://dev/shot_menus.gd").new(); stand._stand(g, "late", {calm = "1", stage = "prepare"}); stand.free(); g.reach(); g.save(); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(2.0); g = main.game; var s := Store.shop()
	# no shop: only Looks
	await settings(); var b := find(Wardrobe.word("title")); ok(b != null and find(Wardrobe.word("store")) == null, "Settings: Looks, and no Shop without a shop"); if b: await click(mid(b)); await wait(0.6)
	var p := looks(); ok(p != null, "the page opens"); whole(p, "you"); ok(inside(p, Wardrobe.word("shop_line")) == null and p.find_children("*", "Tile", true, false).is_empty() and p.tabs.get_children().map(func(q: Button) -> String: return q.text) == ["You", "Name"], "without a shop only what everybody can have"); main.panels.open("store"); await wait(0.3); ok(shop_() == null, "the shop does not open")
	await shut()
	# the shop is there, but not before the first prestige
	seller.cost = cost; s.restore(); ok(s.open(), "prices"); await settings(); ok(find(Wardrobe.word("store")) == null, "not before the first prestige"); g.rules.rank = 1; g.rules.best = 19; var pass_: TownPass = g.feature("pass"); pass_.points = 450; pass_._changed(); main._go("yard"); await wait(0.2); await settings(); ok(find(Wardrobe.word("store")) != null, "then there is a line for it")
	b = find(Wardrobe.word("title")); await click(mid(b)); await wait(0.6); p = looks()
	# you
	var skin := int(g.me.skin); for c: Control in p.list.find_children("*", "", true, false): if c is LookPage.Swatch and c.get_meta("key") == "skin" and c.get_meta("i") == 4: await press(p.bar, c); ok(g.me.skin == 4 and c.on and skin != 4, "another skin")
	var hair := int(g.me.hair); for c: Control in p.list.find_children("*", "", true, false): if c is Kit.Arrow and c.get_meta("key", "") == "hair": await press(p.bar, c); ok(int(g.me.hair) != hair, "an arrow changes the hair"); hair = int(g.me.hair)
	whole(p, "you, with a shop"); await wait(0.3); var folk := main.find_children("*", "Person", true, false).filter(func(q: Person) -> bool: return int((q.body as Person.Part).look.get("skin", -1)) == 4 and q.is_visible_in_tree()); ok(not folk.is_empty(), "and you walk through the town like that")
	# a look that is not yours
	await tab("cloak"); whole(p, "cloak"); await press(p.bar, tile("trim_fur")); ok(p.trying == "trim_fur" and p.number("cloak") == 5 and w().worn("cloak") == 0 and seen(p.way), "tried on, not worn"); ok(p.line.text.contains("Cloak set"), p.line.text); await press(p.bar, tile("trim_fur")); ok(p.trying == "", "and off again"); await press(p.bar, tile("trim_moon")); ok(p.line.text.contains("step 11") and p.way.text == Wardrobe.word("to_pass"), p.line.text)
	if p.turn.visible: await click(mid(p.turn)); ok(p.geared, "with equipment"); await click(mid(p.turn)); ok(not p.geared, "and without")
	for id: String in ["pet", "town", "chest", "name"]: await tab(id); whole(p, id); ok(p.trying == "", "nothing tried on in " + id)
	await tab("town"); ok(not p.night, "day"); await click(mid(p.turn)); ok(p.night, "night"); await click(mid(p.turn)); ok(not p.night, "and day"); await press(p.bar, tile("town_lanterns")); ok(p.night and p.number("town") == 1, "lanterns are shown by night"); await click(mid(p.way)); await wait(0.6)
	# the shop
	var q := shop_(); ok(q != null, "from there to the shop"); whole(q, "shop"); ok(q.cards.keys() == ["supporter", "cloaks", "coats", "lights", "pass_1"], "what is for sale: %s" % [q.cards.keys()]); var bar: ScrollContainer = q.bar
	for id: String in q.cards: var buy: Button = inside(q.cards[id], Store.word("buy") % cost[id]); ok(buy != null, "%s has its price" % id)
	var card: StorePage.Card = q.cards.cloaks; seller.way = "cancel"; await press(bar, inside(card, "Buy for 3,99 €")); ok(not s.owns("cloaks") and not q.says.visible, "changed your mind: nothing is said"); s.skew += 10.0
	seller.way = "no_play"; await press(bar, inside(card, "Buy for 3,99 €")); ok(q.says.visible and q.says.text == Store._why("no_play"), "a purchase that fails says why"); s.skew += 10.0
	seller.way = "pending"; await press(bar, inside(card, "Buy for 3,99 €")); await wait(0.2); ok(s.state("cloaks") == "pending" and inside(card, "Buy for 3,99 €") == null and not q.says.visible, "waiting for the payment"); whole(q, "pending"); account.cloaks.paid = true; s.skew += 10.0; await press(null, inside(q, Store.word("restore"))); await wait(0.2); ok(s.owns("cloaks"), "Restore asks again")
	var now := inside(card, Wardrobe.word("wear_now")); ok(now != null and card.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Wardrobe.word("thanks")), "thank you"); ok(w().worn("cloak") == 0, "nothing is put on by itself"); whole(q, "bought"); await press(bar, now); ok(w().worn("cloak") == 2 and inside(card, Wardrobe.word("change")) != null, "Wear it now")
	card = q.cards.lights; seller.way = "paid"; await press(bar, inside(card, "Buy for 3,99 €")); await wait(0.2); await press(bar, inside(card, Wardrobe.word("wear_now"))); ok(w().worn("town") == 15, "all of the lights")
	await press(bar, inside(card, Wardrobe.word("change"))); await wait(0.5); p = looks(); ok(p != null and p.tab == "town" and p.trying == "", "to the page Looks"); await press(p.bar, tile("town_roofs")); ok(w().worn("town") == 7, "one of them off")
	await click(mid(inside(p, Wardrobe.word("shop_line")))); await wait(0.5); q = shop_(); ok(q != null, "and back to the shop"); bar = q.bar; await press(bar, inside(q.cards.pass_1, Wardrobe.word("pass_see"))); await wait(0.6); ok(page("PassPage") != null, "the pass has its own page"); await shut()
	await wait(0.4); var st: Array = main.find_children("*", "Station", true, false).filter(func(z: Station) -> bool: return z.is_visible_in_tree() and z.deck == 7); ok(not st.is_empty(), "the town wears it")
	# a refund
	account.erase("cloaks"); account.erase("lights"); s.skew += 10.0; s.restore(); await wait(0.6); ok(w().worn("cloak") == 0 and w().worn("town") == 0, "given back: plain"); st = main.find_children("*", "Station", true, false).filter(func(z: Station) -> bool: return z.is_visible_in_tree() and z.deck > 0); ok(st.is_empty(), "the town too")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
