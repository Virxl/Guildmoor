extends "res://dev/shot_menus.gd"
## A whole rebirth by finger: m.sh LANE click familyclick --phone --window=720x1520 --dpi=320. The statue in the town, the page of the family, the rebirth with every way back, and what is left afterwards.
var n := 0; var bad := 0; const FILE := "user://familyclick.json"
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func mid(c: Control) -> Vector2: return c.get_global_transform_with_canvas() * (c.size / 2.0)
func finger(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0; e.position = at; e.global_position = at; get_viewport().push_input(e, true); await get_tree().process_frame
func tap(c: Control) -> void:
	if c == null: ok(false, "something to tap"); return
	var z := get_viewport().get_visible_rect().size; ok(c.is_visible_in_tree() and minf(c.size.x, c.size.y) >= 43.0 and Rect2(Vector2.ZERO, z).has_point(mid(c)), "%s can be touched" % c.name); await finger(mid(c), true); await finger(mid(c), false); await wait(0.45)
func find(k: String) -> Control: var all: Array = main.find_children(k, "", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c.is_visible_in_tree()); return all[0] if all.size() > 0 else null
func said(s: String) -> bool: return main.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text == s)
func _ready() -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists(FILE + e): DirAccess.remove_absolute(FILE + e)
	var g := Game.new(Phone.read("res://content.json")); g.path = FILE; g.reset(); _stand(g, "late", {}); g.settings.notes = true; g.feature("events").next = 1e9; g.feature("newyear").had = 9999; g.rules.rank = 7; g.rules.life = Rules.RANK_GOLD[-1] * 1.01; g.last_seen = g.now(); g.last_touch = g.now(); g.save(); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child.call_deferred(main); await wait(3.0); var h: Game = main.game; var f: Family = h.feature("family"); main.sheet_to(0); await wait(0.6)
	var spot := find("StatueSpot"); await tap(spot); ok(main.pop.visible and main.pop.kind == "family" and said(Family.data.founder.name) and said(Family.ui.empty), "the statue opens the family"); ok(find("Rebirth") == null, "no rebirth before Legend"); main.pop.shut(); await wait(0.3)
	# the last rank, by its own page
	main.panels.open("rebuild"); await wait(0.4); ok(h.can_prestige(), "a rank is due"); main.panels.wants.emit("rebuild", 0); await wait(1.2); if main.crown: main.crown.finish()
	await wait(0.8); if main.pop.visible: main.pop.shut()
	ok(h.rules.rank == 8 and h.can_rebirth() and not h.can_prestige(), "Legend"); await wait(0.4)
	# the card on the upgrades
	main.sheet_to(1); await wait(0.9); var card := find("card_move"); ok(card != null and card.ready_ and card.title == Family.ui.card, "the card says rebirth"); await tap(card); ok(main.pop.visible and said(Family.ui.says % h.me.name), "and opens its page")
	await tap(find("Go")); ok(main.heir != null and main.heir.page == 0, "goodbye")
	await tap(main.heir.back_); await wait(0.5); ok(main.heir == null and h.rules.lives == 0 and f.line.is_empty(), "not yet: nothing has happened")
	main.panels.open("rebuild"); await wait(0.5); await tap(find("Go")); await tap(main.heir.next_); ok(main.heir.page == 1 and main.heir.cards.size() == 3 and main.heir.next_.disabled, "three traits, none chosen"); var had := f.offers().duplicate()
	main._back(); await wait(0.6); ok(main.heir.page == 0, "the back button goes one page back"); await tap(main.heir.next_); ok(f.offers() == had, "and the traits stay the same")
	await tap(main.heir.cards[0]); await tap(main.heir.cards[2]); ok(main.heir.pick == had[2] and not main.heir.next_.disabled, "one is chosen"); await tap(main.heir.next_); await wait(0.6); var m: Start = main.heir.maker; ok(m != null and m.page == "maker" and m.step == 0 and m.head_.text == Family.ui.steps[0], "who takes over")
	await tap(m.back_); await wait(0.4); ok(main.heir.page == 1 and main.heir.pick == had[2] and is_same(main.heir.maker, null), "back to the traits"); await tap(main.heir.next_); await wait(0.6); m = main.heir.maker
	await tap(m.littles[2]); await tap(m.go); await tap(m.go); ok(m.step == 2 and m.who.name != "", "the child has a name already"); ok(m.go.text == Family.ui.start, "the last button"); var guild := h.feature("guild"); var fish: Fishing = h.feature("fishing"); fish.caught = 5; var train: Array = (h.feature("raid") as Raid).lv.duplicate(); var parent_: String = h.me.name; var child: String = m.who.name
	await tap(m.go); await wait(1.0); ok(main.heir == null and h.rules.lives == 1 and h.rules.rank == 0 and h.me.name == child and h.me.role == 2, "the child runs the town"); ok(h.rules.legacy == Rules.LIFE_TIMES and f.level(had[2]) == 1, "with the income and the trait"); ok(f.line.size() == 1 and f.line[0].name == parent_, "and a statue of the parent")
	ok(guild.has() and fish.caught == 5 and (h.feature("raid") as Raid).lv == train, "guild, fish and training stay"); ok(h.levels() <= 2 and h.rules.bank < 1e9, "gold and businesses begin again"); await wait(0.6); var kin := Deck.kin(main.world); ok(kin != null and kin.q.name == parent_, "the new statue stands in the town")
	if main.pop.visible: main.pop.shut()
	main.sheet_to(0); await wait(0.8); await tap(find("StatueSpot")); ok(main.pop.kind == "family" and said(parent_) and said(Family.data.founder.name) and said(Family.ui.inherits), "both are on the page"); main.pop.shut(); await wait(0.3)
	ok(h.click() > 0.0, "the chest pays"); main._save(); var again := Game.new(Phone.read("res://content.json")); again.path = FILE; ok(again.load_save(), "it loads"); ok(again.rules.lives == 1 and (again.feature("family") as Family).line.size() == 1 and again.me.name == child and again.rules.legacy == h.rules.legacy and is_equal_approx(again.rules.past, h.rules.past) and (again.feature("family") as Family).traits == f.traits, "all of it is saved"); again.let_go()
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit()
