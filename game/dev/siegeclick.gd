extends "res://dev/shot_menus.gd"
## An attack on the town with a finger: m.sh LANE click siegeclick --phone --window=720x1520 --dpi=320. The sign, the fight, the rings, the chest, leaving, losing, other pages, a second finger, the back button and the golden goblin.
var n := 0; var bad := 0; const FILE := "user://siegeclick.json"; var s: Siege; var spot: SiegeSpot
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func mid(c: Control) -> Vector2: return c.get_global_transform_with_canvas() * (c.size / 2.0)
func press(at: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = at * main.K; e.pressed = down; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func touch(at: Vector2, i := 0) -> void: await press(at, true, i); await press(at, false, i)
func tap(c: Control) -> void: ok(c != null and c.is_visible_in_tree() and minf(c.size.x, c.size.y) >= 43.0, "%s can be touched" % [c.name if c else &"nothing"]); if c: await touch(mid(c)); await wait(0.25)
func on_ring(m: Dictionary) -> Vector2: return spot.stage.global_position + spot.stage.spot(m)
func until(f: Callable, long := 12.0) -> bool:
	var t := 0.0; while not f.call() and t < long: await wait(0.05); t += 0.05
	return f.call()
## Nobody but the test puts rings on the monster.
func calm() -> void: var b := spot.stage.b; b.marks.clear(); b._weak = 99.0; b._blow = 99.0; b._web = 99.0; b._shift = 99.0; b.left = b.long
func start(wave: int) -> void:
	s.won = wave - 1; s.charge = 2.0; await wait(0.5); await tap(spot); ok(spot.on(), "attack %d begins" % wave); if spot.on(): ok(await until(func() -> bool: return spot.stage.state == "fight"), "the monster is there"); calm()
func _ready() -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists(FILE + e): DirAccess.remove_absolute(FILE + e)
	var g := Game.new(Phone.read("res://content.json")); g.path = FILE; g.reset(); _stand(g, "late", {}); g.settings.notes = false; g.feature("events").next = 1e9; g.feature("siege").told = true; g.last_seen = g.now(); g.last_touch = g.now(); g.save(); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child.call_deferred(main); await wait(4.0); g = main.game; s = g.feature("siege"); spot = main.siege; s.runner = 500.0
	main.view.process_mode = Node.PROCESS_MODE_INHERIT; ok(spot.visible and s.charge >= 1.0, "the sign is up"); var box := Rect2(spot.global_position, spot.size); ok(box.position.x >= 0.0 and box.end.x <= main.W and box.end.y < main.free_rect().end.y, "on the screen: %s" % box)
	for c: Control in [main.plaque, main.fish, main.pet_spot, main.fest, main.shifts, main.tracker, main.clan, main.head]: ok(not c.is_visible_in_tree() or not c.get_global_rect().intersects(box), "%s does not lie on the sign" % c.name)
	# a whole fight
	var stop: int = main.stop; await start(1); var st := spot.stage; var b := st.b; ok(main.stop == 0 and not main.act.visible, "the upgrades go down and the signs are away"); ok(main._fighting() == "raid", "with music")
	var clicks: int = g.clicks; var hp := b.hp; var beast := st.global_position + st.centre - Vector2(0, st.box.y * 0.3); await touch(beast); ok(b.hp < hp and g.clicks == clicks, "a finger hits the monster and not the chest"); var one := hp - b.hp
	hp = b.hp; await press(beast, true); await wait(0.9); ok(g.clicks == clicks and hp - b.hp < one * 4.5, "holding does not hit again"); await press(beast, false)
	hp = b.hp; await press(beast, true, 0); await wait(0.1); await press(beast + Vector2(30, 0), true, 1); ok(b.hits >= 4 and b.hp < hp - one * 1.5, "a second finger counts"); await press(beast, false, 0); await press(beast + Vector2(30, 0), false, 1)
	calm(); b.hp = b.most; b._put("weak", Vector2(-0.2, 0.6), 9.0); hp = b.hp; await wait(0.1); await touch(on_ring(b.marks[0])); ok(not b.has("weak") and hp - b.hp > one * 4.0, "the weak spot"); b._put("blow", Vector2(0.25, 0.5), 9.0); await wait(0.1); await touch(on_ring(b.marks[0]) + Vector2(30, 0)); ok(not b.has("blow") and b.hurt == 0, "the block, a little beside it")
	# other pages and windows
	main._go("gear"); await wait(0.3); var left := b.left; await wait(0.5); ok(absf(b.left - left) < 0.02 and spot.on(), "the fight waits while you look at another page"); main._go("yard"); await wait(0.3); ok(b.left < left and st.is_visible_in_tree(), "and goes on")
	calm(); b.hp = 0.4; var bank: float = g.rules.bank; await wait(0.1); await touch(beast); ok(st.state == "end" and s.won == 1 and s.charge < 1.1, "beaten"); ok(await until(func() -> bool: return st.go.visible), "the chest comes down"); ok(st.go.text == Siege.ui.open, "it can be opened"); await tap(st.go); ok(await until(func() -> bool: return st.state == "loot"), "it opens")
	await wait(0.6); var loot: Control = st.find_children("Loot", "", true, false)[0]; ok(loot.get_child_count() >= 2 and loot.get_global_rect().position.x >= 0.0 and loot.get_global_rect().end.x <= main.W and loot.get_global_rect().end.y < mid(st.go).y - 30.0, "what was in it fits: %s" % loot.get_global_rect()); var words := st.words.global_position.y + st.words.size.y; ok(st.chest.get_global_transform_with_canvas().origin.y - 78.0 * st.chest.full.y >= words - 6.0, "the chest stands under the words: %s, %s, %s" % [st.chest.get_global_transform_with_canvas().origin.y, st.chest.full.y, words]); ok(g.rules.bank > bank, "and is yours")
	await tap(st.go); await wait(0.4); ok(not spot.on() and main.act.visible and main.stop == stop and main.vista.square.visible, "back in the town as it was"); ok(FileAccess.get_file_as_string(FILE).contains("\"beaten\":{\"goblin\":1}"), "saved")
	# every monster, large too
	for w in [2, 3, 4, 5, 6, 10, 20, 30]: await start(w); st = spot.stage; ok(st.beast != null and st.box.x <= main.W * 0.86 and st.centre.y - st.box.y > 40.0 and st.box.x > 90.0, "%s has a good size: %s" % [Siege.title(w), st.box]); st.b.hp = 0.0; st._over(); ok(st.got.won, "won"); st.close(); await wait(0.2)
	# leaving, back, losing
	await start(1); var had := s.charge; await tap(spot.stage.leave); ok(not spot.on() and s.charge == had, "leaving costs nothing"); await start(1); main._back(); await wait(0.3); ok(not spot.on() and main.opener == "yard", "the back button leaves the fight and not the game")
	await start(1); st = spot.stage; st.b.left = 0.05; ok(await until(func() -> bool: return st.state == "lost"), "too slow"); ok(s.won == 0 and st.go.visible and st.go.text == Siege.ui.back, "it got away"); await wait(0.4); await tap(st.go); await wait(0.3); ok(not spot.on(), "back to the town")
	s.charge = 0.2; await wait(0.6); ok(not spot.visible, "no sign while nobody is there")
	# without animation
	g.settings.motion = false; main._apply(); await wait(0.3); await start(3); st = spot.stage; st.b.hp = 0.0; st._over(); ok(await until(func() -> bool: return st.go.visible, 2.0), "without animation the chest is there quickly"); await tap(st.go); ok(await until(func() -> bool: return st.state == "loot", 2.0), "and open"); await tap(st.go); g.settings.motion = true; main._apply(); await wait(0.3); s.charge = 0.0
	# the golden goblin
	s.runner = 0.0; ok(await until(func() -> bool: return is_instance_valid(spot.runner)), "the goblin comes"); var r := spot.runner; await wait(1.6); bank = g.rules.bank; clicks = g.clicks; var i := 0
	while is_instance_valid(r) and r.done == 0.0 and i < 12: i += 1; await touch(mid(r))
	ok(s.caught == 1 and i <= 7 and g.rules.bank > bank, "caught after %d taps" % i); ok(g.clicks <= clicks + 1, "and the chest stays out of it"); await wait(2.2); ok(not is_instance_valid(spot.runner), "gone")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
