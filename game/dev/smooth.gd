extends "res://dev/shot_menus.gd"
## Phone workload. Run res://dev/smooth.tscn -- --phone --offscreen --save=user://smooth.json --window=1080x2400 --dpi=420 [pictures=before]
## Run without VSync. Set a consistent 120 fps ceiling so an offscreen window measures work, not sleep.
var picture := ""
func _process(_d: float) -> void: Engine.max_fps = 120

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not "--save=user://smooth.json" in args or not Phone.on: get_tree().quit(1); return
	for arg in args: if arg.begins_with("pictures="): picture = arg.get_slice("=", 1)
	process_priority = 100
	seed(28)
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://smooth.json"; g.reset(); _stand(g, "late", {})
	g.feature("events").next = 1e9
	g.rules.rank = int(Improve.mastery.rank)
	g.save()
	(load("res://main.gd") as GDScript).set("inside", true)
	main = load("res://main.tscn").instantiate()
	var t := Time.get_ticks_usec(); add_child(main); _built("yard", t)
	await wait(2.0)
	print("RESULT glass ", get_window().size, " scale ", main.K)
	if picture != "":
		await _pictures()
	else:
		await _frames("idle")
		await _frames("taps")
		await wait(1.0)
		await _frames("upgrades", main.side.shop.roll)
		for k in ["company", "raid", "depths", "gear", "goals", "settings", "yard", "goals", "gear", "company"]:
			t = Time.get_ticks_usec(); main._go(k); _built(k, t)
			await wait(0.45)
			if k == "depths":
				for tab in ["Challenges", "Upgrades", "Journal", "Climb"]:
					var b := main.panels.find_child("Tab" + tab, true, false) as Button
					if b: t = Time.get_ticks_usec(); b.pressed.emit(); _built(tab, t); await wait(0.35)
			elif k == "company":
				var clan: GuildPage = main.panels.find_children("*", "GuildPage", true, false)[0]
				for tab: String in clan._tabs():
					if clan.tab == tab: continue
					t = Time.get_ticks_usec(); clan.turn(tab); _built(tab, t); await wait(0.35)
			elif k == "gear":
				var gear: GearPage = main.panels.find_children("*", "GearPage", true, false)[0]
				for slot: String in Armory.places:
					t = Time.get_ticks_usec(); gear.look_at_place(slot); _built(slot, t); await wait(0.35)
				await _frames("gear", gear.roll)
			elif k == "goals":
				var goals: GoalsPanel = main.panels.find_children("*", "GoalsPanel", true, false)[0]
				for i in goals.tabs.size():
					if not goals.tabs[i].visible: continue
					t = Time.get_ticks_usec(); goals.show_tab(i); _built("goals%d" % i, t); await wait(0.35)
					if i == 2 and goals.pets_.trips.open():
						t = Time.get_ticks_usec(); goals.pets_.show_part(1); _built("expeditions", t); await wait(0.35); goals.pets_.show_part(0)
					if i == 0: await _frames("goals", goals.bar)
			elif k == "settings":
				for part in ["display", "game"]:
					main.panels.part = part; t = Time.get_ticks_usec(); main.panels.open("settings"); _built(part, t); await wait(0.35)
		for k in ["class", "perks", "rebuild", "pass", "look", "away"]:
			t = Time.get_ticks_usec(); main.panels.open(k, {hours = 30.0, supplies = 4.2e18} if k == "away" else null); _built(k, t); await wait(0.35); main.pop.shut(false); await wait(0.1)
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	print("DONE"); get_tree().quit()

func _built(k: String, t: int) -> void:
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	print("BUILD %s %.2f ms %d nodes" % [k, ms, (main.pop if main.pop.visible else main.side if k == "yard" else main.panels).find_children("*", "", true, false).size()])

func _hit(down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = main._to_ui(main.vista.middle_of_chest() - Vector2(0, 80)) * main.K; e.pressed = down; Input.parse_input_event(e)

func _frames(k: String, list: ScrollContainer = null) -> void:
	var a := []; var t := Time.get_ticks_usec(); var start := t; var next := t; var clicks: int = main.game.clicks
	while t - start < 4000000:
		if list:
			var bar := list.get_v_scroll_bar(); bar.value = (bar.max_value - bar.page) * pingpong((t - start) / 1300000.0, 1.0)
		if k == "taps" and t >= next: _hit(true); _hit(false); next += 70000
		await get_tree().process_frame
		var now := Time.get_ticks_usec(); a.append((now - t) / 1000.0); t = now
	a.sort()
	print("FRAME %s n=%d median %.2f p95 %.2f p99 %.2f max %.2f ms taps %d scroll %d" % [k, a.size(), a[a.size()/2], a[int(a.size()*0.95)], a[int(a.size()*0.99)], a.back(), main.game.clicks - clicks, list.scroll_vertical if list else 0])

func _pictures() -> void:
	await _snap("town")
	for i in 6: _hit(true); _hit(false); await wait(0.07)
	await _snap("taps")
	await wait(1.5)
	main.panels.open("away", {hours = 30.0, supplies = 4.2e18}); await wait(1.5); await _snap("away")
	main.pop.shut(false); main._go("goals"); await wait(0.6); await _snap("goals")

func _snap(k: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s-%s.png" % [picture, k])
