extends "res://dev/phoneclick.gd"
## m.sh t1buttons click buttonclick --phone size=6 part=rewards
## Each part starts from a private fixture. Use sizes 5, 6 and 0 (sideways).
## Parts: rewards pets profile town guild gear raid settings windows depths start touch back upright clan.
## The inventory in user:// lists enabled and disabled controls on each visit.
var section := ""
var inventory: FileAccess
var checked := {}
var probes := 0
var fixture := "user://buttonclick.json"

func _ready() -> void:
	var a := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save=user://"): fixture = arg.trim_prefix("--save=")
		elif arg.contains("=") and not arg.begins_with("--"): a[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if not a.has("size"): a.size = 5 if "--window=1080x2400" in OS.get_cmdline_user_args() else 6
	if not a.has("stage"): a.stage = "fight"
	section = a.get("part", section if section != "" else "rewards")
	inventory = FileAccess.open("user://buttons_%s_%s.tsv" % [a.size, section], FileAccess.WRITE)
	inventory.store_line("page\tcontrol\tstate\twidth\theight\tprobe\taction")
	if section in ["rewards", "achievements", "pets", "profile", "town", "guild", "raid", "gear", "settings", "windows"]: a.part = "pages"
	await run_phone(a, fixture)

func pages() -> void:
	main.game.settings.notes = false; clear()
	main.game.feature("events").next = 1e9
	match section:
		"rewards": await rewards()
		"pets": await pets()
		"achievements": await achievements()
		"profile": await profile()
		"town": await yard(); await often()
		"guild": await one_page("company")
		"gear", "raid": await one_page(section)
		"settings": await settings()
		"windows": await windows()
		_: ok(false, "unknown part " + section)

func look(what: String, top: Node = null) -> void:
	await super.look(what, top)
	var root: Node = top if top else main
	for found in root.find_children("*", "Control", true, false):
		if not is_instance_valid(found): continue
		var c := found as Control
		if not c.is_visible_in_tree() or c.mouse_filter == Control.MOUSE_FILTER_IGNORE: continue
		if not (c is BaseButton or c is Slider or c is LineEdit): continue
		var off: bool = c is BaseButton and c.disabled
		var r := Fingers.seen(c)
		var action := PackedStringArray()
		var why := "drag"
		if c is BaseButton:
			for sig: Signal in [c.pressed, c.toggled, c.button_down, c.gui_input]:
				for link: Dictionary in sig.get_connections():
					var call_: Callable = link.callable
					if call_.is_valid(): action.append(str(call_.get_method()))
		if not c is BaseButton or c is Hud.Tap: why = "special"
		elif checked.has(c.get_instance_id()): why = "repeat"
		elif r.size.x < c.size.x - 1.0 or r.size.y < c.size.y - 1.0 or not safe().has_point(r.get_center()): why = "scrolled"
		elif not Fingers._is(Fingers.pick(main, r.get_center()), c): why = "behind"
		elif off: why = "disabled tap"
		inventory.store_line("%s\t%s\t%s\t%d\t%d\t%s\t%s" % [what, words(c), "disabled" if off else "enabled", c.size.x, c.size.y, why, ",".join(action)])
		if why not in ["drag", "disabled tap"]: continue
		checked[c.get_instance_id()] = true; probes += 1
		await probe(c, what)
		if probes % 12 == 0: await frames()
	inventory.flush()

## Press each visible control, then drag off it. No links are followed and no purchase is confirmed.
func probe(c: BaseButton, what: String) -> void:
	var label := what + " " + words(c); var at := mid(c); var count := [0]
	var listen_ := func() -> void: count[0] += 1
	var bar := Fingers.list(c); var old := bar.value if bar else 0.0
	c.pressed.connect(listen_); var off := c.disabled; var was := c.is_pressed()
	Fingers.one.last_tap = -1000; Fingers.one.tap_frame = -1; var stop: int = main.stop        # the walk may have tapped here a moment ago
	feed(at, true)
	if is_instance_valid(c):
		if off: ok(c.disabled and c.is_pressed() == was, label + " stays disabled")
		else:
			ok(c.offset_transform_enabled or c.has_meta("tap_tint"), label + " has press feedback")
			ok(Fingers.area(c).size.x >= 44 and Fingers.area(c).size.y >= 44, label + " has a finger target")
	if off:
		feed(at, false)
		if is_instance_valid(c): ok(c.disabled and c.is_pressed() == was, label + " stays disabled after release")
	else:
		var outside := at + Vector2(0, -28 if bar else -main._tall() * 2)
		var e := InputEventScreenDrag.new(); e.position = outside * main.K; e.relative = (outside - at) * main.K; e.screen_relative = e.relative
		Input.parse_input_event(e); Input.flush_buffered_events(); feed(outside, false)
	Fingers.one._stop()
	if main.stop != stop: main.sheet_to(stop); await wait(0.3)        # the drag may have pulled the upgrades up
	if is_instance_valid(bar): bar.value = old
	if is_instance_valid(c): c.pressed.disconnect(listen_)
	ok(count[0] == 0, label + " cannot fire from a drag or disabled tap")

func feed(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.pressed = down; e.position = at * main.K
	Input.parse_input_event(e); Input.flush_buffered_events()

func twice(c: BaseButton) -> void:
	await reach(c); var at := mid(c); var count := [0]; var hit := func() -> void: count[0] += 1
	c.pressed.connect(hit)
	# Deliver the pair in the same frame, even on a slow test host.
	for down: bool in [true, false, true, false]: feed(at, down)
	await frames(3)
	ok(count[0] == 1, "one activation from two quick taps at %s, got %d" % [at, count[0]])
	if is_instance_valid(c): c.pressed.disconnect(hit)
	await wait(0.32)

## Upgrades are bought as fast as you can tap.
func often() -> void:
	main._go("yard"); main.sheet_to(1); await wait(0.6); main.game.rules.bank = 1e300; await wait(0.8)
	var shop: Shop = main.side.shop; var c: ShopCard = shop.cards.values().filter(func(x: ShopCard) -> bool: return x.can and Fingers.seen(x).size.y > 60.0)[0]
	var at := mid(c); var count := [0]; var hit := func() -> void: count[0] += 1
	c.pressed.connect(hit)
	for i in 6: feed(at, true); await wait(0.04); feed(at, false); await wait(0.05)
	ok(count[0] == 6, "six quick taps on an upgrade all count, got %d" % count[0]); c.pressed.disconnect(hit)

func back_to(k: String) -> void:
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await wait(0.45)
	ok(main.opener == k and not main.pop.visible, "Back returns to " + k)

func rewards() -> void:
	var g: Game = main.game; var guild: Guild = g.feature("guild"); var goals: Goals = g.feature("goals")
	var medals: Achieve = g.feature("achieve")
	guild.waiting.append({kind = "quest", minutes = 12.0, at = g.now(), coins = 3, mats = 0})
	medals.look(); var earned := medals.have.duplicate(); var coins := guild.coins()
	await twice(main.icons.goals); await look("rewards")
	var p := page(GoalsPanel) as GoalsPanel; var list := p.rewards
	ok(p.tabs.size() == 3 and p.tabs.all(func(b: Button) -> bool: return b.visible), "three tabs")
	ok(list.cards.has("mail:quest") and list.grid.order[0].entry.group == 0, "guild rewards are first")
	ok(Achieve.all.all(func(a: Dictionary) -> bool: return list.cards.has(a.id)), "every achievement is listed")
	for q: Dictionary in guild.state().goals: if q.done == 0: ok(list.cards.has("task:" + q.kind), "active guild task " + q.kind)
	for i in range(1, list.grid.order.size()):
		var before: Dictionary = list.grid.order[i - 1].entry; var after: Dictionary = list.grid.order[i].entry
		ok(before.group < after.group or (before.group == after.group and before.share >= after.share), "finished then nearest, row %d" % i)
	await press(list.grid.order[0]); await wait(0.4); ok(main.pop.visible, "tap a reward for details"); await back_to("goals")
	var ready := goals.ready(); var gold := guild.waits() + float(goals.all_pay().cash); var bank := g.rules.bank
	await twice(list.all)
	ok(guild.waiting.is_empty() and guild.coins() == coins, "guild mail paid without issuing coins twice")
	ok(g.rules.bank >= bank + gold * 0.9999, "the advertised gold is paid")
	for q: Dictionary in ready: ok(goals.had.get(q.id, 0) >= q.goal, "collected " + q.id)
	for k: String in earned: ok(medals.have[k] == earned[k], "kept achievement " + k)
	for i in [1, 2, 0]:
		await press(p.tabs[i]); await wait(0.35)
		ok(GoalsPanel.tab == i and [list, p.log_, p.pass_][i].is_visible_in_tree(), "one tap opens tab %d" % i)
		await look("rewards tab %d" % i)
	await back_to("yard")

func pets() -> void:
	var g: Game = main.game; var f: Pets = g.feature("pets")
	f.have.dog = 0.0; f.have.cat = 0.0; f.with = "dog"; f.serial += 1; main.pet_spot.tick()
	await twice(main.pet_spot); await look("pets")
	var p := page(PetsPage) as PetsPage
	ok(p.cards.size() == Pets.all.size() and p.both.size() == 2, "all pets and expeditions")
	var cat := p.cards[1]; await twice(cat.button)
	ok(f.with == "cat" and cat.on and not cat.button.visible and p.cards[0].button.visible, "take a different pet")
	await press(p.both[1]); await wait(0.35); ok(p.trips_.is_visible_in_tree(), "expeditions")
	await look("expeditions"); await back_to("yard")
	main._collect_all("trips"); await wait(0.4)
	ok(main.opener == "pets" and PetsPage.part == 1, "the away report opens expeditions")

func profile() -> void:
	var g: Game = main.game; g.rules.rank = 9; g.rules.bank = 1e35; g.me.name = "W".repeat(int(GuildState.num.get("name", 20)))
	await wait(0.5)
	await twice(main.top.who); await look("portrait", main.pop)
	for id: String in ["Stats", "Mastery"]:
		var b := main.pop.find_child(id, true, false) as Button
		ok(b != null, id + " behind the portrait")
		if not b: continue
		await press(b); await wait(0.45)
		ok(main.opener == id.to_lower() and not main.pop.visible, id + " opens from the portrait")
		if main.opener != id.to_lower(): continue
		await look(id)
		if id == "Stats":
			var stats := page(StatsPage) as StatsPage
			ok(stats.values.clicks.text == Goals.count(g.clicks), "total taps")
		main._back(); await wait(0.4); ok(main.pop.kind == "class", "Back returns to the portrait")

func achievements() -> void:
	var a: Achieve = main.game.feature("achieve")
	a.look(); var kept := a.have.duplicate(); var serial := a.serial
	main._go("achieve"); await wait(0.5)
	var panel := page(GoalsPanel) as GoalsPanel; var list := panel.rewards
	ok(GoalsPanel.tab == 0 and a.fresh.is_empty(), "the achievement link opens rewards")
	var done := 0
	for x: Dictionary in Achieve.all:
		var row: Dictionary = list.cards[x.id].entry
		ok(row.info.has(x.name) and row.info.has(x.says), "name and requirements for " + x.id)
		ok(row.share == a.share(x) and row.info.has(a.progress(x)), "date or progress for " + x.id)
		if a.has(x): done += 1
	ok(done == a.count() and a.have == kept and a.serial == serial, "opening the list keeps every award")
	await press(list.cards[Achieve.all[0].id]); await wait(0.4)
	ok(main.pop.visible, "tap for the achievement details")
	await back_to("goals")
