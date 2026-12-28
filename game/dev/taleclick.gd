extends "res://dev/shot_menus.gd"
## The ending with fingers on a phone: m.sh LANE click taleclick --phone. It comes when the last boss is beaten, again if the game was closed in the middle, and never after it has been told.
var n := 0; var bad := 0; const FILE := "user://taleclick.json"
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func tap() -> void:
	for down: bool in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = get_viewport().get_visible_rect().size / 2; e.global_position = e.position; get_viewport().push_input(e, true); await get_tree().process_frame
func start() -> void: main = load("res://main.tscn").instantiate(); get_parent().add_child.call_deferred(main); await wait(2.5)
func stop() -> void: main.game.path = main.game.path; main.queue_free(); await wait(0.5)
func _ready() -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists(FILE + e): DirAccess.remove_absolute(FILE + e)
	var g := Game.new(Phone.read("res://content.json")); g.path = FILE; g.reset(); _stand(g, "late", {}); g.settings.notes = false; g.feature("events").next = 1e9; g.feature("guild").state().raid = {}
	for i in range(3, 12): g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now() - 9000.0 + i, first = true, part = 1.0, drops = [], roll = 5})
	var last: Dictionary = g.road.pop_back(); g.save(); g.let_go(); (load("res://main.gd") as GDScript).set("inside", true)
	await start(); ok(main.tale == null, "eleven are not enough"); main.game.road.append(last); for i in 24: if main.tale == null: await wait(0.5)
	ok(main.tale != null and main.tale.line_n == 0, "the last boss: it begins"); ok(main.sound.front, "with the music of the title and no other"); ok(main._shuts(), "and nothing else gets the back button")
	await tap(); await wait(1.0); ok(main.tale.line_n == 1 and main.tale.told.text == main.game.feature("raid").story.ending[1], "a touch goes on"); main._save(); await stop()
	await start(); await wait(1.0); ok(main.tale != null and main.tale.line_n == 0, "closed in the middle: from the first line"); ok(not main.world.banner.get_parent().has_node("Yard") or main.world.banner.get_parent().get_node("Yard").bits & Deck.TROPHY == 0, "no trophy yet")
	for i in 4: await tap(); await wait(1.0)
	await wait(1.0); ok(main.tale == null and main.game.feature("raid").ended, "four lines, and the town is back"); ok(not main.sound.front, "and its own music"); ok(main.world.banner.get_parent().get_node("Yard").bits & Deck.TROPHY != 0, "with the trophy"); await stop()
	await start(); await wait(1.0); ok(main.tale == null and main.game.feature("raid").ended, "not again"); ok(main.world.banner.get_parent().get_node("Yard").bits & Deck.TROPHY != 0, "and the trophy stays"); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit()
