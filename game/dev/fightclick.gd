extends "res://dev/phoneclick.gd"
## Real touches on the fight and raid pages. --phone --save=user://fightclick.json [--pictures]
var raid: Raid
var gl: Guild

func _ready() -> void:
	var path := arg("--save", "user://fightclick.json")
	var g := Game.new(Phone.read("res://content.json")); g.path = path; g.reset()
	var by: Node = load("res://dev/shot_menus.gd").new(); by._stand(g, "late", {stage = "pick"}); by.free()
	g.settings.motion = true; g.save()
	(load("res://main.gd") as GDScript).set("inside", true); await frames()
	main = load("res://main.tscn").instantiate(); add_child(main)
	await wait(1.2); raid = main.game.feature("raid"); gl = raid.guild()
	main._go("raid"); await wait(0.5)
	var sizes := [[1080,2400,420], [720,1520,320], [720,1520,320]]
	for i in sizes.size():
		if arg("size", "") != "" and i != int(arg("size", "")): continue
		var size_: Array = sizes[i]
		Phone.dpi = size_[2]; get_window().size = Vector2i(size_[0], size_[1]); await wait(0.5)
		var narrow := i == 2
		tag = "%dx%d" % [main.W, main._tall()] if not narrow else "360"
		print("PHONE ", tag, " page ", main.panels.page)
		await _room(narrow); await _raid(narrow)
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)

func _picture(what: String) -> void:
	if "--pictures" not in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	var path := "user://fight_%s_%s.png" % [tag, what]
	get_viewport().get_texture().get_image().save_png(path); print(ProjectSettings.globalize_path(path))

func _fits(v: FightView) -> void:
	for c: Control in v.buttons.values() + [v.toggle]:
		ok(c.size.y >= 44 and fits(c.get_global_rect()), "move in reach " + str(c.get_global_rect()))
		if c is FightView.Choice: ok(Kit.sans(false).get_string_size(c.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x < c.size.x and Kit.sans(true).get_string_size(c.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x < c.size.x, c.title + " / " + c.hint)
	ok(v.column.get_combined_minimum_size().x <= v.size.x + 1, "column fits: %s in %s, %s" % [v.column.get_combined_minimum_size().x, v.size.x, v.column.get_children().map(func(c: Control) -> float: return c.get_combined_minimum_size().x)])
	for bar: FightView.Meter in v.bars:
		for line: String in [bar.title, bar.note]: ok(Kit.sans(true).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x < bar.size.x, line)
	await look("fight", v)

func _settle(v: FightView) -> void:
	for i in 150:
		if not v.busy: break
		await wait(0.01)
	ok(not v.busy, "the turn ends")

func _room(narrow: bool) -> void:
	var f := Fight.new(); var a := Fight.hero([100,100,100], 1, 1.0, 1)
	var z: Dictionary = Phone.read("res://play/depths.json").zones[0]
	f.begin(a, Fight.foe("goblin", a.power[0], 1, 3, 0.6), "cellar")
	var v := FightView.new(); v.setup(f, main.game.members()[0], {name = z.guard, scene = z, moves = Fight.MOVES, big = true}, not narrow)
	var panel: Panels = main.panels; panel.open("raid")
	for child in panel.body.get_children(): child.hide()
	panel.live.clear()
	if narrow: v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.custom_minimum_size.x = 332
	panel.body.add_child(v)
	v.move.connect(func(what: String) -> void: await v.show_turn(f.act(what)))
	await wait(0.3); await _fits(v)
	for key: String in ["attack", "magic", "guard", "potion", "attack", "skill"]:
		var turn := f.turn; await press(v.buttons[key]); ok(f.turn == turn + 1, "tap " + key); await _settle(v)
		if turn == 1: await wait(0.3); await _picture("depths")
	await press(v.toggle)
	for i in 60:
		if not f.on() and not v.busy: break
		await wait(0.05)
	ok(f.won() and not v.auto, "Auto finishes the fight")
	panel.open("raid"); await frames()

func _raid(narrow: bool) -> void:
	var g := gl.state(); g.raid = {}; g.renown = GuildState.renown_for(10); g._start_now(7, gl.now())
	var m := gl.me(); m.hits = 10; m.hits_at = gl.now(); m.charge = 4
	g.raid.hp = g.raid.most * 0.65; g.raid.quarters = 1; g.raid.damage.p1 = 7200; g.raid.hits.p1 = 4
	main.game.settings.motion = not narrow; Kit.motion = not narrow
	var p: Panels = main.panels; p.open("raid"); await wait(0.45)
	var page_: RaidFight = page(RaidFight); var v := page_.view
	if narrow: v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.custom_minimum_size.x = 332; await frames(6)
	await _fits(v); var held := raid.hits(); var hp: float = g.raid.hp
	await press(v.buttons.attack); await _settle(v); ok(raid.hits() == held - 1 and g.raid.hp < hp and raid.health < 1, "one attack and its answer")
	await press(v.buttons.skill); await _settle(v); ok(raid.charge() == 0 and raid.last.how == "skill", "skill")
	await wait(0.25); await _picture("raid")
	held = raid.hits(); hp = g.raid.hp; var before := raid.health
	await press(v.buttons.guard); await _settle(v); ok(raid.hits() == held and raid.charge() == 0 and g.raid.hp == hp and raid.health < before, "free guard")
	g.raid.spot[gl.link.me] = 1; page_._mark(); await frames(3); await press(page_.mark); await _settle(v)
	ok(raid.last.how == "spot" and raid.hits() == held - 1, "weak spot")
	for i in 9:
		if not raid.ready(): break
		await press(v.buttons.attack); await _settle(v)
	ok(raid.knocked_out() and raid.hits() > 0 and v.buttons.attack.disabled, "rest with attacks left")
	await wait(0.5); await _picture("rest"); await _fits(v); ok(v.person.doing == "kneel", "down until recovered")
	raid.passed(730, false); p.refresh(); ok(raid.ready() and not v.buttons.attack.disabled, "back at 30%")
	raid.passed(2400, false); m.hits = 10; m.hits_at = gl.now(); p.refresh()
	var turn := raid.fighter().turn; await press(v.toggle); await wait(0.32 if narrow else 0.15); await press(v.toggle); await _settle(v)
	ok(not v.auto and raid.fighter().turn > turn, "Auto acts and stops when pressed again")
	turn = raid.fighter().turn
	await press(v.buttons.attack); p.open("raid"); await frames(4)
	ok(raid.fighter().turn == turn + 1, "closing during the turn keeps it")
