extends "res://dev/screen_test.gd"
## monkey.tscn -- --offscreen --phone --save=user://monkey.json seed=571 size=0 steps=200
## steps is per life. Use steps=3000 for a soak. See screen_test.gd for the phone list.
var dice := RandomNumberGenerator.new()
var touch_count := 0
var history: Array[int] = []
var serial := 0
var recent: Array[String] = []
var acts := {}
var hits := []
var seen_pages := {}
var allowed := {}

func _ready() -> void:
	if not setup(): return
	# A random tap must never open a browser, even from a partly visible link.
	for f in ["ui/panels", "ui/start", "ui/guild_page", "main"]:
		if FileAccess.get_file_as_string("res://" + f + ".gd").contains("OS.shell_open("):
			print("FAIL stub OS.shell_open in the offline mirror first (see dev/screen_test.sh)"); get_tree().quit(1); return
	var start := int(options.get("seed", 571)); var first := device
	for at: String in str(options.get("life", "fresh,early,late")).split(","):
		seed(start); dice.seed = start; device = first; history.clear(); recent.clear()
		await stand(at); tag += " seed=%d" % start
		if at == "late":
			await interrupted_donation()
			for i in 20: main.game.rules.lv[i] = 1100 - i * 10
			main.game.rules.life = 1e150; main.game.rules.bank = 1e150; main.game.boosts()
		await wait(0.5)
		for i in int(options.get("steps", 200)):
			serial = i
			if i % 60 == 0: await home()
			await gesture()
			if bad > 24: break
		await home()
		print("RESULT ", tag, " nodes ", history, " touch_count ", touch_count, " actions ", acts)
	print("RESULT ", touch_count, " touch_count, pages ", seen_pages.keys())
	done()

func check(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1; print("FAIL ", tag, " step ", serial, " ", what, " ", recent)

func back() -> void:
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await frames(3)

func home() -> void:
	for i in 8:
		if not main._shuts() and main.stop != 2 and not main.siege.on(): break
		await back()
		if main.pop.visible or main._shuts(): await frames(5)
	await frames(5)
	check(not main._shuts() and main.opener == "yard", "Back stuck on " + main.opener + "/" + main.pop.kind)
	if main._shuts() or main.siege.on(): return
	var nodes := get_tree().get_node_count()
	history.append(nodes)
	if history.size() >= 5:
		var rising := true
		for i in range(1, 5): rising = rising and history[-i] > history[-i - 1]
		check(not rising or nodes - history[-5] < 60, "growing home tree " + str(history))
	var at: Vector2 = main._to_ui(main.world.slot(0) - Vector2(0, 20))
	if Fingers.one.meant(at)[0] == null and main._under(main._to_world(at), false).get("what") == "stone":
		var clicks: int = main.game.clicks
		finger(at); await frames(1)
		if main.game.clicks == clicks:
			await wait(0.3); finger(at); await frames(1)
		check(main.game.clicks > clicks, "chest stopped responding at %s, stop=%d, input=%s" % [at, main.stop, Fingers.one.state])

func touch(at: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.pressed = down; e.position = at * main.K
	Input.parse_input_event(e); Input.flush_buffered_events()

func slide(from: Vector2, to: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = to * main.K
	e.relative = (to - from) * main.K; e.screen_relative = e.relative
	Input.parse_input_event(e); Input.flush_buffered_events()

func finger(at: Vector2) -> void:
	touch_count += 1; touch(at, true); touch(at, false)

func choose(all: Array) -> Vector2:
	if dice.randf() < 0.65 and all:
		var c: Control = all[dice.randi_range(0, all.size() - 1)]
		return mid(c)
	var r := safe(); return r.position + Vector2(dice.randf(), dice.randf()) * r.size

func fired(b: BaseButton) -> void:
	hits.append(b.get_instance_id())

func level(kind: String, id: String) -> int:
	var g: Game = main.game
	match kind:
		"business": return g.rules.lv[int(id.substr(1))]
		"clicks": return (g.feature("clicks") as Clicks).level(id)
		"gear": return (g.feature("raid") as Raid).lv[RaidBits.ICONS.find(id)]
	return int((g.feature("perks") as Perks).levels.get(id, 0))

func gesture() -> void:
	var all := []
	var root: Node = main.pop if main.pop.visible else main
	for c: BaseButton in root.find_children("*", "BaseButton", true, false):
		if not Fingers.taps(c) or not Fingers.seen(c).has_area() or not safe().has_point(mid(c)): continue        # what lies below the glass cannot be tapped
		if c is Button and c.text in ["Change character", "Delete", "Sign in", "Sign out"]: continue
		all.append(c)
	for b: BaseButton in main.find_children("*", "BaseButton", true, false):
		if not b.pressed.is_connected(fired.bind(b)): b.pressed.connect(fired.bind(b))
	var at := choose(all)
	var target: Control = Fingers.one.meant(at)[0]
	if target is Button and target.text in ["Change character", "Delete", "Sign in", "Sign out"]: return
	var roll := dice.randi_range(0, 99)
	var action := "tap" if roll < 53 else "double" if roll < 62 else "hold" if roll < 65 else "drag" if roll < 76 else "scroll" if roll < 83 else "two" if roll < 90 else "back" if roll < 96 else "pause" if roll < 98 else "resize"
	if action == "back" and not main._shuts(): action = "tap"
	var where: String = main.pop.kind if main.pop.visible else main.opener
	seen_pages[where] = true; acts[action] = acts.get(action, 0) + 1
	recent.append("%s %s %s" % [where, action, at.round()]); if recent.size() > 6: recent.pop_front()
	hits.clear()
	var barrier: bool = main.pop.visible; allowed.clear()
	if barrier:
		for c: BaseButton in main.pop.find_children("*", "BaseButton", true, false): allowed[c.get_instance_id()] = true
	var before: int = main.game.clicks
	match action:
		"back": await back()
		"pause":
			for what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED]:
				main.propagate_notification(what); Fingers.one.notification(what); await frames(2)
		"resize": screen(dice.randi_range(0, GLASS.size() - 1)); await frames(5)
		"two":
			var other := choose(all); touch_count += 2
			touch(at, true); touch(other, true, 1); touch(other, false, 1); touch(at, false)
		"drag", "scroll":
			touch_count += 1
			var end := choose([]) if action == "drag" else Vector2(at.x, clampf(at.y + dice.randf_range(-300, 300), safe().position.y, safe().end.y))
			touch(at, true); slide(at, at.lerp(end, 0.5)); slide(at.lerp(end, 0.5), end); touch(end, false)
		"hold": touch_count += 1; touch(at, true); await wait(0.52); touch(at, false)
		"double": finger(at); finger(at)
		_:
			var buy: bool = target is ShopCard and target.can and target.state in [ShopCard.OPEN, ShopCard.NEXT]
			var kind: String = target.kind if buy else ""
			var id: String = target.id if buy else ""
			var lv := level(kind, id) if buy else 0
			touch(at, true)
			var aimed: bool = buy and Fingers.one.state == "down" and Fingers.one.on == target
			touch_count += 1; touch(at, false)
			if aimed and level(kind, id) <= lv:
				print("SHOP ", id, " level ", lv, " count ", target.n, " quote ", target.quote, " bank ", main.game.rules.bank, " rect ", Fingers.seen(target), " offset ", Fingers.one.off, " pressed ", hits.has(target.get_instance_id()), " at ", glass)
			if aimed: check(level(kind, id) > lv, "affordable " + id + " did nothing")
	await frames(1)
	check(Fingers.one.mouse < 0 and Fingers.one.others.is_empty(), "finger stuck")
	check(get_tree().get_node_count() < 12000, "runaway node count")
	check(main.is_inside_tree() and (main.dock.is_visible_in_tree() or (main.opener == "yard" and main.hud.is_visible_in_tree() and main.top.is_visible_in_tree()) or main._shuts() or main.front != null), "no navigation")
	if action == "tap":
		check(hits.size() <= 1, "one touch fired two buttons")
		if barrier: check(hits.all(func(id: int) -> bool: return allowed.has(id)) and main.game.clicks == before, "tap through sheet: %s, clicks %d to %d, hit %s, aimed at %s, now %s" % [where, before, main.game.clicks, hits.map(func(id: int) -> String: return str(instance_from_id(id)) if is_instance_id_valid(id) else "gone"), target, main.pop.kind])

## Android may pause before a finger lifts. The release may never arrive.
func interrupted_donation() -> void:
	await press(main.icons.company); await wait(0.5)
	await press(guild().words.hall); await wait(0.4)
	var h: Hall = main.game.feature("hall")
	main.game.rules.bank = h.price(0) * 100.0; await wait(0.4)
	var give := (guild().body as GuildHall).cards[0].give
	await reach(give); var at := mid(give)
	touch(at, true); await frames(2)
	ok(give.can and give.held >= 0, "holding an affordable donation %s / %s / %s" % [give.can, give.held, Fingers.one.state])
	var had := h.mine(0)
	for what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED]:
		main.propagate_notification(what); Fingers.one.notification(what); await frames(2)
	await wait(1.0)
	ok(give.held < 0 and h.mine(0) == had, "pause stops donations, %d then %d" % [had, h.mine(0)])
	touch(at, false); await frames(3)
	ok(h.mine(0) == had, "no purchase on late release")
	await back()
