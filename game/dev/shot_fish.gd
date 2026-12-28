extends "res://dev/shot_menus.gd"
## Pictures of the fishing, the fish and New Year: m.sh LANE pics shot_fish --phone --window=1080x2000 --dpi=420 only=sheet,town,wait,bite,fight,hot,caught,rare,boot,book,lake,sea,cave,year,party,pets
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://fish_%s.png" % n); print("DONE ", n)
func _ready() -> void:
	var only: Array = []; for x in OS.get_cmdline_user_args(): if x.begins_with("only="): only = Array(x.get_slice("=", 1).split(","))
	if "sheet" in only: await _all(); only.erase("sheet")
	if only.is_empty(): get_tree().quit(); return
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://shot_fish.json"; g.reset(); _stand(g, "late", {calm = "1"}); g.feature("events").next = 1e9; g.rules.rank = 3; g.settings.notes = false
	var f: Fishing = g.feature("fishing"); f.xp = 530.0; f.caught = 90; f.bait = 7.4; for q: Dictionary in Fishing.all.slice(0, 15): f.have[q.id] = [3 + randi() % 20, lerpf(q.kg[0], q.kg[1], 0.6)]
	if "year" not in only: g.feature("newyear").had = 9999
	if "year" in only or "party" in only: g.skip = Time.get_unix_time_from_datetime_string("2027-01-01T20:00:00") - g.now()
	var pets: Pets = g.feature("pets"); for p: String in ["dog", "cat", "wolf", "otter", "dragon"]: pets.have[p] = Pets.most() if p != "cat" else 700.0
	pets.with = "otter"; pets.gold = {wolf = true, dragon = true}; pets.fresh.clear(); g.last_seen = g.now(); g.last_touch = g.now(); g.save()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(6.0 if "year" in only else 5.0); f = main.game.feature("fishing"); main.toasts.visible = false
	for k: String in only:
		if main.pop.visible and k != "year": main.pop.shut(false)
		if k in ["town", "party", "gold"]:
			main._go("yard"); main.sheet_to(0); if k == "gold": main.game.feature("pets").take("wolf")
			if k == "party": main.vista.day.stand(0.88); main.vista.day.show_(); await wait(3.5)
			await wait(1.2); main.plaque.visible = false; await snap(k); continue
		if k == "pets": main._go("goals"); await wait(0.5); main.panels.find_children("*", "GoalsPanel", true, false)[0].show_tab(2); await wait(1.0); await snap(k); main._go("yard"); continue
		if k == "year": await wait(3.0); await snap(k); continue
		f.water = {lake = 1, sea = 2, cave = 3}.get(k, 0); f.bait = 7.4; main.panels.open("fish"); await wait(0.5); var p: FishPage = main.find_children("*", "FishPage", true, false)[0]
		if k == "book": p._book(true); await wait(0.6); await snap(k); continue
		if k in ["idle", "lake", "sea", "cave"]: await wait(0.4); await snap(k); continue
		p.press(); p.release(); await wait(2.0); p.line.state = "wait"; p.line.left = 9.0; if k == "wait": await snap(k); continue
		p.line.state = "bite"; p.line.left = 9.0; await wait(0.3); if k == "bite": await snap(k); continue
		p.line.catch_ = {fish = Fishing.by_id("salmon" if k in ["rare", "hot"] else "pike"), kg = 11.4, u = 0.8} if k != "boot" else {fish = {}, kg = 0.0, u = 0.0}; f.have.erase("pike"); p.line.state = "fight"; p.line.gap = 0.55; p.line.strain = 0.35 if k != "hot" else 0.8; p.line.runs = k == "hot"; p.line.turn = 9.0; if k == "hot": p.held = true; p.line.hard = 0.02
		await wait(0.25); if k in ["fight", "hot"]: await snap(k); continue
		p.line.gap = 0.0; p.line.state = "caught"; p._end(); await wait(2.6); await snap(k)
	get_tree().quit()
func _all() -> void:
	var v := SubViewport.new(); v.size = Vector2i(1500, 1180); v.msaa_2d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var bg := ColorRect.new(); bg.color = Color("221e20"); bg.size = Vector2(1500, 1180); v.add_child(bg); var n := 0
	for q: Dictionary in Fishing.all + [{}]: var a := FishArt.new(q, Vector2(290, 150)); a.position = Vector2(5 + 298 * (n % 5), 5 + 195 * (n / 5)); bg.add_child(a); n += 1
	for i in 7: var p := Pet.new().setup("otter", i); p.scale = Vector2.ONE * 3.6; p.position = Vector2(110 + i * 205, 1150); bg.add_child(p); for j in 60: p.step(0.05, 14.0 if i == 1 else 0.0) 
	await wait(0.6); await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("user://fish_sheet.png"); print("DONE sheet"); v.queue_free()
