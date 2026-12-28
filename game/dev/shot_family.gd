extends "res://dev/shot_menus.gd"
## Pictures of the family: m.sh LANE pics shot_family --phone --window=1080x2400 --dpi=420 only=town,later,page0,page,offer,bye,trait,maker,name,after,old,new
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://fam_%s.png" % n); print("DONE ", n)
static func past(f: Family, n: int) -> void:
	var names := ["Bram", "Mara", "Tobin", "Isla", "Otto", "Greta"]
	for i in n: f.line.append(Family._clean({name = names[i % 6], role = i % 3, look = {skin = 1 + i % 3, hair = 1 + i % 6, tint = 7 - i % 2, hat = 0, beard = 2 if i % 2 == 0 else 0, cloak = i * 3, flame = i}, gear = {weapon = 4 + i % 4, armor = 4 + i % 4, helmet = 0 if i % 2 == 0 else 5, boots = 5, amulet = 3, ring = 3}, gave = "money", days = 9 + i, boss = [4, 11, 1, 11, 7, 8][i % 6], raids = 12, fish = [3, 40, 212, 9, 2, 77][i % 6], monsters = 14, floors = 80, clicks = 4000}))
	f.traits = {} if n == 0 else {money = mini(n, 3), taps = 1, lucky = 1} if n > 2 else {money = n}; f.game.rules.lives = n; f.game.rules.legacy = pow(100.0, n); f.serial += 1
func _ready() -> void:
	var only: Array = []; for x in OS.get_cmdline_user_args(): if x.begins_with("only="): only = Array(x.get_slice("=", 1).split(","))
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://shot_family.json"; g.reset(); _stand(g, "late", {role = "2"}); g.feature("events").next = 1e9; g.rules.rank = 8; g.rules.life = Rules.RANK_GOLD[-1] * 4.0; g.settings.notes = false; for i in 60: g.reach()
	g.feature("newyear").had = 9999; g.me.merge({name = "Bram", hat = 0, hair = 1, beard = 1, tint = 2, cloak = 0}, true); g.started = g.now() - 86400.0 * 11.0
	for i in 5: g.road.append({n = i, star = 1, cash = 1000.0, bags = 0, at = g.now() - 90000.0})
	g.last_seen = g.now(); g.last_touch = g.now(); g.save()
	if only.is_empty(): get_tree().quit(); return
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(5.0); main.toasts.visible = false; var f: Family = main.game.feature("family")
	for k: String in only:
		if main.pop.visible: main.pop.shut(false); await wait(0.3)
		if k == "new": await _new(); continue
		match k:
			"town", "later": main._go("yard"); main.sheet_to(0); if k == "later": past(f, 2)
			"up": main._go("yard"); main.sheet_to(1)
			"page0": main.panels.open("family")
			"page": past(f, 5); main.panels.open("family")
			"offer": main.panels.open("rebuild")
			"bye", "trait", "maker", "name", "after":
				if main.heir == null: main._heir(); await wait(0.8)
				if k == "trait": main.heir.show_page(1); main.heir.cards[1].pressed.emit()
				if k in ["maker", "after"] and main.heir.maker == null: main.heir.pick = "money"; main.heir.family.pool.assign(["money", "taps", "lucky"]); main.heir.show_page(2); await wait(0.6); main.heir.maker._next()
				if k == "name": main.heir.maker.step = 2; main.heir.maker._fill()
				if k == "after": main.heir.maker.step = 2; main.heir.maker._next(); await wait(1.0); main.sheet_to(0); main.toasts.visible = true
			"class": main.panels.open("class")
		await wait(1.3); await snap(k); if k in ["town", "up"]: print("DONE at ", main._to_ui(Vector2(0, 600)), main._to_ui(Vector2(100, 700)), main.pet_spot.position, main.size)
	get_tree().quit()
func _new() -> void:
	main.hud.visible = false; var s := Start.new(); main.add_child(s); var g := Game.new(Phone.read("res://content.json")); g.reset(); s.size = main.size; s.setup(g, [null, null, null, null]); s.who = {name = "Wren", role = 1, company = "", skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 1, flame = 1}; s.open("opening"); await wait(2.6); await snap("new"); s.queue_free(); main.hud.visible = true; await wait(0.2)
