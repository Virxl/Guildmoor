extends "res://dev/shot_menus.gd"
## The pages as somebody in the middle of the game finds them, with everything that asks for something: res://dev/shot_calm.tscn -- --offscreen --save=user://shot_calm.json --phone --window=1080x2400 --dpi=420 [only=raid,town]. Writes user://calm_*.png
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://calm_%s.png" % n); print("DONE ", n)
func _ready() -> void:
	var only: Array = []; for x in OS.get_cmdline_user_args(): if x.begins_with("only="): only = Array(x.get_slice("=", 1).split(","))
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://shot_calm.json"; g.reset(); _stand(g, "late", {}); g.feature("events").next = 1e9; g.settings.notes = false; g.rules.rank = 5; g.rules.bank = 4e15
	if "new" in only:        # somebody who has just begun
		g.reset(); _stand(g, "first", {}); g.met.clear(); g.save(); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(6.0); await snap("new"); get_tree().quit(); return
	var raid: Raid = g.feature("raid"); var s: Variant = g.feature("guild").state(); s.raid = {}; s.renown = 900; for i in range(3, 5): s.won[str(i)] = 1; g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now() - 9000.0, first = true, part = 1.0, drops = [], roll = 5})
	if not raid.start(5): print("FAIL start ", raid.why); s.tick(g.now())
	s.members[g.feature("guild").link.me].hits = 9.0
	for i in 2: s.act(g.feature("guild").link.me, "hit", {gear = raid.strengths()}, g.now())
	for i in 4: s.act("p%d" % (i + 1), "hit", {gear = [90 - i * 12, 80, 70]}, g.now())
	s.tick(g.now()); s.raid.brought = [s.raid.need, s.raid.need, s.raid.need]
	if not s.raid.is_empty(): s.raid.most = 52000.0; s.raid.hp = 21000.0
	var pets: Variant = g.feature("pets"); var n := 0
	for p: String in ["dog", "cat", "hen", "goat", "boar", "owl", "wolf", "fox", "raven", "spider"]: pets.have[p] = [2700.0, 1700.0, 900.0, 1250.0, 700.0, 400.0, 2100.0, 200.0, 90.0, 380.0][n]; n += 1
	pets.with = "wolf"; g.save()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(5.0); main.toasts.visible = false; var h: Game = main.game
	for k: String in ["town", "guild", "raid", "depths", "climb", "gear", "goals", "pets", "hall", "settings", "portrait", "note", "log"]:
		if not only.is_empty() and k not in only: continue
		match k:
			"town": main._go("yard")
			"guild", "hall": main._go("company"); await wait(0.5); main.panels.find_children("*", "GuildPage", true, false)[0].turn("clan" if k == "guild" else "hall")
			"depths":
				var by: Node = load("res://dev/shot_depths.gd").new(); var d: Variant = h.feature("depths"); by._far(d, 34); d.begin(); d.run.hp = 0.84; d.run.most = 1.0; d.run.rested = d.guild().now(); by._at(d, 28, false, 0); by.free(); main._go("depths")
			"climb": var d: Variant = h.feature("depths"); d.run = {}; d._fight = null; main._go("yard"); await wait(0.3); main._go("depths")
			"goals": GoalsPanel.tab = 0; main._go("goals")
			"pets": main._go("pets")
			"portrait": main._go("yard"); main.panels.open("class")
			"log": main._go("log")
			"note": main._go("yard"); main.pop.shut(false); main.toasts.visible = true; h.settings.notes = true; main.note("bags", Hud.words.toast.found, "Silver ring", "log")
			_: main._go(k)
		await wait(1.3)
		if is_instance_valid(main.milestone): main.milestone.visible = false
		await snap(k)
	for q: String in only:        # page:what to tap, for the sheets: raid:FightMore, gear:Worn
		if not q.contains(":"): continue
		main._go(q.get_slice(":", 0)); await wait(0.8)
		if q.begins_with("goals"): main.panels.find_children("*", "GoalsPanel", true, false)[0].show_tab(int(q.get_slice(":", 2)))
		if q.begins_with("company"): main.panels.find_children("*", "GuildPage", true, false)[0].turn(q.get_slice(":", 2))
		if q.get_slice(":", 1) == "class": main.panels.open("class")
		elif q.get_slice(":", 1) != "": await wait(0.4); var b: BaseButton = main.panels.find_child(q.get_slice(":", 1), true, false); if b: b.pressed.emit()
		else: pass
		await wait(1.0); await snap(q.replace(":", "_")); if main.pop.visible: main.pop.shut(false)
	get_tree().quit()
