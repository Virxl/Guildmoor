extends SceneTree
## Looks: godot --headless --path . --script res://dev/test_looks.gd
## What there is, wearing, saving, damaged saves, buying, a refund and buying again, the Town pass, what the page shows, what others see, and that no look changes a number.
var n := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", what)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
class Fake extends Store:
	var there := false; var mine := {}
	func open() -> bool: return there or not mine.is_empty()
	func owns(p: String) -> bool: return mine.has(p)
	func price(p: String) -> String: return "3,99 €" if there else ""
	func state(p: String) -> String: return "owned" if mine.has(p) else "buy" if there and Store.product(p).get("on") == true else "none"
	func turn(p: String, yes := true) -> void:
		if yes: mine[p] = true
		else: mine.erase(p)
		serial += 1; changed.emit()
var shop := Fake.new()
const PATH := "user://test_looks.json"
func town() -> Game:
	var g := Game.new(data); g.path = PATH; g.reset(); g.made = true; for k in 12: g.rules.lv[k] = 20
	g.rules.best = 11; g.rules.bank = 1e8; g.boosts(); return g
func w(g: Game) -> Wardrobe: return g.feature("wardrobe")
func again(g: Game) -> Game: g.save(); var h := Game.new(data); h.path = PATH; ok(h.load_save(), "it loads"); return h
func clean() -> void: for e in ["", ".bak"]: if FileAccess.file_exists(PATH + e): DirAccess.remove_absolute(PATH + e)


func _init() -> void:
	Store.one = shop; clean()
	# what there is
	var most := {cloak = 13, pet = 7, town = 12, chest = 5, coins = 4, name = 5, title = 5, frame = 3}; var ids := {}; var places := {}
	for l: Dictionary in Wardrobe.looks():
		ok(not ids.has(l.id), "one %s" % l.id); ids[l.id] = true; ok(not places.has([l.slot, l.n]), "one %s %d" % [l.slot, l.n]); places[[l.slot, l.n]] = true
		ok(l.n >= 1 and l.n <= most[l.slot], "%s has a drawing" % l.id); ok(Wardrobe.data.slots.has(l.slot) and Wardrobe.data.tabs.any(func(t: Dictionary) -> bool: return l.slot in t.slots), "%s has a place on the page" % l.id); var s := Wardrobe.source(l)
		match s[0]:
			"product": ok(not Store.product(s[1]).is_empty(), "%s: there is a product %s" % [l.id, s[1]])
			"pass_1": ok(int(TownPass.data.looks.get(l.id, 0)) == int(s[1]), "%s: step %s, the pass says %s" % [l.id, s[1], TownPass.data.looks.get(l.id)]); ok(str(TownPass.data.names.get(l.id, l.name)) == l.name, "%s has one name: %s, %s" % [l.id, l.name, TownPass.data.names.get(l.id)])
			_: ok(s[0] == "free", "%s comes from somewhere" % l.id)
	for slot: String in most: ok(Wardrobe.of_slot(slot).size() == most[slot], "%s: all %d" % [slot, most[slot]])
	for k: String in TownPass.data.looks: ok(ids.has(k), "the pass gives a look that exists: " + k)
	for p: Dictionary in Store.products(): ok(p.id in ["banners", "pass_1"] or not Wardrobe.of_product(p.id).is_empty(), "something is in %s" % p.id)
	ok(Sewn.MOST == most.cloak and Pet.RIGS.size() == 12, "13 trims, 12 pets"); ok(Coat.MOST == most.pet and Deck.ALL == (1 << int(most.town)) - 1 and Deck.CHEST.size() == int(most.chest) + 1 and Sewn.FRAMES == most.frame and Wardrobe.PAINTS.size() == int(most.name) + 1, "as many drawings as looks")
	for q: Array in [["town_fountain", Deck.FOUNTAIN], ["town_skylanterns", Deck.SKY], ["town_market", Deck.MARKET], ["town_statue", Deck.STATUE]]: ok(1 << (int(Wardrobe.look(q[0]).n) - 1) == q[1] and Deck.ALONE & int(q[1]) > 0, "%s is the bit world/deck.gd has" % q[0])
	for i in Wardrobe.PAINTS.size(): for j in i: ok(Wardrobe.PAINTS[i] != Wardrobe.PAINTS[j], "each name colour is its own")
	# nothing owned
	var g := town(); var x := w(g); var bare := [g.rules.rate(), g.rules.click()] if g.rules.has_method("click") else [g.rules.rate()]
	for l: Dictionary in Wardrobe.looks(): x.wear(l.slot, l.id); ok(not x.has(l.id) and not x.wears(l.id) and x.worn(l.slot) == 0 and not x.shown(l), "%s is not there for nothing, and not shown without a shop" % l.id)
	ok(x.on.is_empty() and x.mine() == {trim = 0, paint = 0, tag = 0, frame = 0}, "plain")
	# the shop is there: shown, not yours
	shop.there = true; ok(x.shown(Wardrobe.look("trim_fur")) and not x.has("trim_fur"), "in the shop: shown"); x.wear("cloak", "trim_fur"); ok(x.worn("cloak") == 0, "but not worn")
	# bought
	var was := x.serial; shop.turn("cloaks"); ok(x.has("trim_fur") and not x.has("trim_gold"), "one product, its looks"); x.worn("cloak"); ok(x.serial > was, "and that is seen")
	was = x.serial; x.wear("cloak", "trim_fur"); ok(x.worn("cloak") == 5 and x.wears("trim_fur") and x.serial > was, "worn"); x.wear("cloak", "trim_stars"); ok(x.worn("cloak") == 3 and not x.wears("trim_fur"), "one cloak at a time"); x.wear("pet", "trim_stars"); ok(x.worn("pet") == 0, "only where it belongs"); x.wear("cloak", "nothing"); ok(x.worn("cloak") == 3, "nothing unknown")
	# the town: several together
	shop.turn("lights"); x.wear("town", "town_lanterns"); x.wear("town", "town_flags"); ok(x.worn("town") == Deck.LANTERNS | Deck.FLAGS, "two together: %d" % x.worn("town")); x.wear("town", "town_lanterns"); ok(x.worn("town") == Deck.FLAGS, "and one off again")
	x.wear("town", "town_garlands"); x.wear("town", "town_roofs"); ok(x.worn("town") == Deck.FLAGS | Deck.GARLANDS | Deck.ROOFS, "bits as world/deck.gd has them")
	# saved with the character
	var h := again(g); ok(w(h).worn("cloak") == 3 and w(h).worn("town") == 14, "saved"); var other := town(); ok(w(other).worn("cloak") == 0, "another character is plain"); other.let_go()
	# a refund, and bought again
	shop.turn("cloaks", false); ok(w(h).worn("cloak") == 0 and w(h).worn("town") == 14 and not w(h).wears("trim_stars"), "given back: plain, the rest stays"); h = again(h); shop.turn("cloaks"); ok(w(h).worn("cloak") == 3, "and it comes back with the purchase, also after a new start"); w(h).wear("cloak", ""); ok(w(h).worn("cloak") == 0, "plain can be chosen")
	# offline: what is owned does not need a seller
	shop.there = false; ok(w(h).worn("town") == 14 and w(h).shown(Wardrobe.look("trim_stars")) and not w(h).shown(Wardrobe.look("trim_gold")), "without the store what is yours stays, and nothing else is shown"); shop.there = true
	# the pass
	var t: TownPass = h.feature("pass"); shop.turn("pass_1"); h.rules.rank = 1; t.points = 1100; t._changed(); ok(w(h).has("trim_leaves") and w(h).has("trim_moon") and not w(h).has("trim_lantern"), "the pass gives what is reached"); w(h).wear("cloak", "trim_moon"); ok(w(h).worn("cloak") == 8, "worn"); shop.turn("pass_1", false); ok(w(h).worn("cloak") == 0, "and not without the pass")
	ok(not w(h).has("name_blue"), "the free step has to be collected"); t.took[10] = true; t.serial += 1; ok(w(h).has("name_blue"), "then it is yours for nothing"); w(h).wear("name", "name_blue"); ok(w(h).mine().paint == 2, "and others see it")
	# the later steps: four are for everybody, the rest is the paid side
	t.points = 6000; t._changed(); var gifts := ["name_blue", "title_delver", "coins_snow", "town_market"]
	for l: Dictionary in Wardrobe.looks():
		var from := Wardrobe.source(l); if from[0] != "pass_1": continue
		var free: bool = l.id in gifts; ok((TownPass.data.free[int(from[1]) - 1] as Dictionary).get("look", "") == (l.id if free else ""), "%s is on the %s side" % [l.id, "free" if free else "paid"]); t.took.erase(int(from[1])); t.serial += 1; ok(not w(h).has(l.id), "%s is not there by itself" % l.id)
		if free: t.took[int(from[1])] = true; t.serial += 1; ok(w(h).has(l.id), "%s is collected without paying" % l.id)
	shop.turn("pass_1"); for l: Dictionary in Wardrobe.looks(): if Wardrobe.source(l)[0] == "pass_1": ok(w(h).has(l.id), "with the pass: " + l.id); if not w(h).wears(l.id): w(h).wear(l.slot, l.id); ok(w(h).wears(l.id), "and it can be worn: " + l.id)
	var full := again(h); for slot: String in ["cloak", "pet", "chest", "town"]: ok(w(full).worn(slot) == w(h).worn(slot) and w(full).worn(slot) > 0, "saved: %s %d" % [slot, w(full).worn(slot)])
	ok(w(h).worn("town") & Deck.ALONE == Deck.ALONE, "all that stands by itself together"); full.let_go(); shop.turn("pass_1", false)
	# no numbers
	for p: String in ["supporter", "cloaks", "coats", "lights"]: shop.turn(p)
	for l: Dictionary in Wardrobe.looks(): if x.has(l.id) and not x.wears(l.id): x.wear(l.slot, l.id)
	g.boosts(); ok(bare[0] == g.rules.rate(), "no look changes the income"); ok(not FileAccess.get_file_as_string("res://play/wardrobe.gd").contains("_factor"), "and nothing else")
	# damaged
	for d: Variant in [{}, {on = 5}, {on = []}, {on = {cloak = 4}}, {on = {cloak = [7, null, {}]}}, {on = {cloak = ["trim_gone"]}}, {on = {cloak = ["coat_hat"]}}, {on = {nowhere = ["trim_fur"]}}, {on = {cloak = {}}}]: x.from_dict(d); ok(x.on.is_empty() and x.worn("cloak") == 0, "damaged: %s" % [d])
	x.from_dict({on = {cloak = ["trim_fur", "trim_stars"], town = ["town_flags", "town_flags", 3, "town_roofs"]}}); ok(x.on.cloak == ["trim_fur"] and x.worn("town") == Deck.FLAGS | Deck.ROOFS, "too many: %s" % [x.on])
	x.reset(); ok(x.on.is_empty(), "a new character is plain")
	# what you were made with
	was = x.serial; x.change("skin", int(g.me.skin) + 1); ok(x.serial > was, "another skin"); x.change("hat", -1); ok(g.me.hat == Wardrobe.BASE.hat - 1, "round to the last one"); x.change("hat", 5); ok(g.me.hat == 0, "and to the first"); x.change("name", 3); ok(g.me.name is String, "nothing else")
	ok(Wardrobe.BASE.skin == Pal.SKINS.size() and Wardrobe.BASE.tint == Pal.HAIRS.size() and Wardrobe.BASE.cloak == Pal.CLOAKS.size() and Wardrobe.BASE.flame == Pal.FLAMES.size(), "as many as there are colours")
	# others: nothing of theirs is taken for granted
	ok(Wardrobe.paint({paint = 1}) == Wardrobe.PAINTS[1] and Wardrobe.paint({paint = 1.0}) == Wardrobe.PAINTS[1] and Wardrobe.tag({tag = 1}) == "Supporter", "colour and title of somebody")
	for v: Variant in [null, 5, "x", {}, {paint = 0, tag = 0}, {paint = 99, tag = 98}, {paint = -1, tag = -3}, {paint = "2", tag = []}]: ok(Wardrobe.paint(v, Pal.MUTED) == Pal.MUTED and Wardrobe.tag(v) == "", "plain for %s" % [v])
	for v: Variant in [null, "x", -4, Sewn.MOST + 1, 1000, NAN]: ok(Sewn.of({trim = v}) == 0, "a trim nobody knows is plain: %s" % [v])
	for v in Sewn.MOST + 1: ok(Sewn.of({trim = v}) == v and Sewn.of({trim = float(v)}) == v, "trim %d" % v)
	# names can be read
	for c: Color in Wardrobe.PAINTS: for on: Color in [Pal.CARD, Pal.RAISED, Pal.PAGE, Pal.PANEL, Pal.HOVER, Color("2b3a68"), Color("24315a")]: ok(_read(c, on) >= 4.5, "%s on %s: %.1f" % [c.to_html(false), on.to_html(false), _read(c, on)])
	# words
	for k: String in Wardrobe.data.words: ok(not str(Wardrobe.data.words[k]).contains("!") and not str(Wardrobe.data.words[k]).to_lower().contains("best"), "calm words: " + k)
	ok(str(Store.product("pass_1").text).contains(str(TownPass.data.free.size())), "as many tiers as the pass has")
	x.reset(); g.let_go(); h.let_go(); clean(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
static func _lin(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
static func _l(c: Color) -> float: return 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b)
static func _read(a: Color, b: Color) -> float: var p := _l(a); var q := _l(b); return (maxf(p, q) + 0.05) / (minf(p, q) + 0.05)
