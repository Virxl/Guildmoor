extends "res://dev/shot_menus.gd"
## The pictures for the page on Google Play, without the captions: res://dev/shot_play.tscn -- --offscreen --save=user://shot_play.json --phone --window=1080x2000 --dpi=420 [only=raid,town]. Writes user://play_*.png
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://play_%s.png" % n); print("DONE ", n)
func _ready() -> void:
	var only: Array = []; for x in OS.get_cmdline_user_args(): if x.begins_with("only="): only = Array(x.get_slice("=", 1).split(","))
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://shot_play.json"; g.reset(); _stand(g, "late", {calm = "1"}); g.feature("events").next = 1e9; g.rules.rank = 5; g.rules.bank = 4e21
	var raid: Raid = g.feature("raid"); var s: Variant = g.feature("guild").state(); s.raid = {}; s.renown = 100000; for i in range(3, 11): s.won[str(i)] = 1; g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now() - 9000.0, first = true, part = 1.0, drops = [], roll = 5})
	if not raid.start(11): print("FAIL start ", raid.why); s.tick(g.now())
	s.members[g.feature("guild").link.me].hits = 9.0
	for i in 2: s.act(g.feature("guild").link.me, "hit", {gear = raid.strengths()}, g.now())
	for i in 4: s.act("p%d" % (i + 1), "hit", {gear = [90 - i * 12, 80, 70]}, g.now())
	s.tick(g.now()); s.raid.brought = [s.raid.need, s.raid.need, s.raid.need]
	if not s.raid.is_empty(): s.raid.most = 52000.0; s.raid.hp = 21000.0
	var pets: Variant = g.feature("pets"); var n := 0
	for p: String in ["dog", "cat", "hen", "goat", "boar", "owl", "wolf", "fox", "raven", "spider"]: pets.have[p] = [2700.0, 1700.0, 900.0, 1250.0, 700.0, 400.0, 2100.0, 200.0, 90.0, 380.0][n]; n += 1
	pets.with = "wolf"; pets.fresh.clear(); g.save()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(14.0); main.toasts.visible = false; h_off(); var h: Game = main.game
	for k: String in ["raid", "town", "guild", "hall", "depths", "class", "gear", "pets"]:
		if not only.is_empty() and k not in only: continue
		if main.pop.visible: main.pop.shut(false)
		match k:
			"town": main._go("yard"); await wait(0.4); main.sheet_to(0)
			"guild", "hall": main._go("company"); await wait(0.5); main.panels.find_children("*", "GuildPage", true, false)[0].turn("clan" if k == "guild" else "hall")
			"depths":
				var by: Node = load("res://dev/shot_depths.gd").new(); var d: Variant = h.feature("depths"); by._far(d, 34); d.begin(); d.run.hp = 0.84; d.run.most = 1.0; d.run.rested = d.guild().now(); by._at(d, 28, false, 0); by.free(); main._go("depths")
			"class": main._go("yard"); var t: Variant = h.feature("talents"); t.xp = 3000; t.picks.assign([0, 1, 0, -1, -1, -1]); h.feature("pets").news.clear(); await wait(0.3); main.panels.open("class")
			"pets":
				main._go("goals"); await wait(0.5); main.panels.find_children("*", "GoalsPanel", true, false)[0].show_tab(2)
			_: main._go(k)
		await wait(1.3)
		if is_instance_valid(main.milestone): main.milestone.visible = false
		main.plaque.visible = false; await snap(k)
		if k == "raid": for x: Node in main.find_children("*", "Button", true, false): if x is RaidBits.Spot: x.visible = false
		if k == "raid": await wait(0.2); await snap("scene")
	get_tree().quit()
func h_off() -> void: main.game.feature("goals").hints = false; for i in 6: main.game.feature("goals").collect_all()
