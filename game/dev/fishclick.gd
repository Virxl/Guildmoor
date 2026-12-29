extends "res://dev/shot_menus.gd"
## Fishing with a finger: m.sh LANE click fishclick --phone --window=720x1520 --dpi=320. From the button in the town to a fish, a broken line, the book and the present at New Year.
var n := 0; var bad := 0; const FILE := "user://fishclick.json"; var page: FishPage; var f: Fishing
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func mid(c: Control) -> Vector2: return c.get_global_transform_with_canvas() * (c.size / 2.0)
func finger(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0; e.position = at; e.global_position = at; get_viewport().push_input(e, true); await get_tree().process_frame
func tap(c: Control) -> void: ok(c.is_visible_in_tree() and minf(c.size.x, c.size.y) >= 43.0, "%s can be touched" % c.name); await finger(mid(c), true); await finger(mid(c), false); await wait(0.15)
func find(k: String) -> Control: var all: Array = main.find_children(k, "", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()); return all[0] if all.size() > 0 else null
## Throw, wait and pull when it bites.
func hook() -> void:
	await wait(0.7); await tap(page.act); ok(page.line != null and page.line.state == "wait", "the line is out"); if page.line == null: return
	page.line.left = 0.2; var i := 0
	while page.line.state != "bite" and i < 200: i += 1; await get_tree().process_frame
	ok(page.act.text == Fishing.ui.bite, "the button says so: " + page.act.text); await finger(mid(page.act), true); ok(page.line.state == "fight" and page.held, "a finger on the button pulls")
func _ready() -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists(FILE + e): DirAccess.remove_absolute(FILE + e)
	var g := Game.new(Phone.read("res://content.json")); g.path = FILE; g.reset(); _stand(g, "late", {}); g.settings.notes = false; g.feature("events").next = 1e9; g.skip = next_year(Time.get_unix_time_from_system(), "02-01T12:00:00") - g.now(); g.last_seen = g.now(); g.last_touch = g.now(); g.save(); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child.call_deferred(main); await wait(3.0); f = main.game.feature("fishing"); f.rng.seed = 5
	var spot := find("FishSpot"); ok(f.told, "the town has told about it"); await tap(spot); await wait(0.5); page = find("FishPage"); if page == null: page = main.find_children("*", "FishPage", true, false)[0]
	ok(page.is_visible_in_tree(), "the button in the town opens the water"); ok(f.bait == 10.0 and page.fact.text == Fishing.ui.count % [0, 24], "ten bait and an empty book")
	var low := mid(page.to_book).y + page.to_book.size.y / 2.0; ok(low < get_viewport().get_visible_rect().size.y, "everything is on the screen: %d" % low)
	ok(page.places[1].disabled, "the lake is closed"); await finger(mid(page.places[1]), true); await finger(mid(page.places[1]), false); ok(f.water == 0, "and stays closed")
	# too early
	await tap(page.act); await tap(page.act); ok(page.line.state == "early" and page.says == Fishing.ui.early and f.bait == 10.0, "too early costs nothing")
	# one fish, reeling with a light hand
	await hook(); ok(f.bait < 9.1, "a bite takes one bait"); var down := true; var i := 0
	while not page.line.over() and i < 3000:
		i += 1; await get_tree().process_frame; if page.line.over(): break
		if down and page.line.strain > 0.66: down = false; await finger(mid(page.act), false); ok(not page.held, "lifted")
		elif not down and page.line.strain < 0.25: down = true; await finger(mid(page.act), true); ok(page.held, "down again")
	if down: await finger(mid(page.act), false)
	ok(page.line.state == "caught" and f.caught == 1 and f.have.size() == 1, "landed: " + page.line.state); await wait(1.0); ok(page.act.text == Fishing.ui.again and page.fact.text == Fishing.ui.count % [1, 24], "and it is in the book")
	# a line that breaks, with the finger slipping off the button and on the water itself
	await hook(); page.line.hard = 0.4; await finger(mid(page.scene), false); await wait(0.1); ok(not page.held, "letting go beside the button counts"); await finger(mid(page.scene), true); ok(page.held, "the water works like the button"); page.line.runs = true; page.line.turn = 9.0; i = 0
	while not page.line.over() and i < 2000: i += 1; await get_tree().process_frame
	await finger(mid(page.scene), false); ok(page.line.state == "snap" and page.says == Fishing.ui.snap and f.caught == 1, "held too long: " + page.line.state)
	# no bait
	f.bait = 0.5; await wait(0.3); ok(page.act.disabled and page.act.text == Fishing.ui.none, "without bait there is no throw"); f.bait = 5.0; await wait(0.3); ok(not page.act.disabled, "and with bait there is")
	# the lake
	f.xp = Fishing.start_of(5); page.refresh(); await tap(page.places[1]); ok(f.water == 1, "the lake opens at level 5")
	# the book
	await tap(find("FishBook")); ok(page.book != null and not page.play.visible and find("FishList") != null, "the book opens"); await tap(find("FishBack")); ok(page.play.visible, "and closes")
	# the way out in the middle of a fight, and what was kept
	await hook(); main._notification(NOTIFICATION_WM_GO_BACK_REQUEST); await wait(0.8); await finger(Vector2(5, 5), false); ok(not is_instance_valid(page) or not page.is_visible_in_tree(), "back closes it"); main._save(); var again := Game.new(Phone.read("res://content.json")); again.path = FILE; ok(again.load_save() and (again.feature("fishing") as Fishing).have.size() == 1 and (again.feature("fishing") as Fishing).caught == 1, "all of it is saved"); again.let_go()
	# New Year
	ok(not (main.game.feature("newyear") as NewYear).ready(), "no present in February"); main.game.skip += next_year(Time.get_unix_time_from_system(), "12-31T20:00:00") - main.game.now(); main.game.last_seen = main.game.now(); await wait(4.0)
	for j in 6:
		if find("Present"): break
		main._notification(NOTIFICATION_WM_GO_BACK_REQUEST); await wait(1.5)
	var b := find("Present"); ok(b != null, "a present on the last day of the year"); await wait(0.6); main._notification(NOTIFICATION_WM_GO_BACK_REQUEST); await wait(1.5); ok((find("Present") == null or not find("Present").is_visible_in_tree()) and (main.game.feature("newyear") as NewYear).ready(), "closed, it stays closed for a while and is not lost"); main.offered = -1e9; await wait(1.5); b = find("Present"); ok(b != null and b.is_visible_in_tree(), "and it comes back")
	if b: var had: float = main.game.rules.life; await wait(0.5); await tap(b); await wait(0.8); ok(main.game.rules.life > had * 1.0 and f.bait == f.room() and not (main.game.feature("newyear") as NewYear).ready(), "taken, once"); ok(find("Present") == null or not find("Present").is_visible_in_tree(), "and gone")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit()
