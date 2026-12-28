extends "res://dev/shot_menus.gd"
## Pictures of an attack on the town: m.sh LANE pics shot_siege --phone --window=720x1520 --dpi=320 [only=town,fight,runner,all]. Writes user://siege_*.png
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://siege_%s.png" % n); print("DONE ", n)
func _ready() -> void:
	var only := "town,fight,runner"; for x in OS.get_cmdline_user_args(): if x.begins_with("only="): only = x.get_slice("=", 1)
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://shot_siege.json"; g.reset(); _stand(g, "late", {}); g.feature("events").next = 1e9; g.settings.notes = false; var s: Siege = g.feature("siege"); s.won = 3; s.told = true; g.save()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(5.0); s = main.game.feature("siege"); if is_instance_valid(main.milestone): main.milestone.visible = false
	var spot: SiegeSpot = main.siege
	if "town" in only: await snap("town")
	if "runner" in only: s.runner = 0.0; await wait(2.6); spot.runner._hit(); await wait(0.15); await snap("runner"); for i in 4: spot.runner._hit(); await wait(0.1)
	if "fight" in only:
		s.charge = 2.0; s.won = 3; s.beaten.clear(); spot.begin(); await wait(0.6); await snap("in"); await wait(3.2)
		for i in 9: spot.stage.hit(spot.stage.global_position + spot.stage.centre - Vector2(randf_range(-60, 60), 90)); await wait(0.09)
		await snap("fight"); spot.stage.b.hp = 0.5; spot.stage.b.stun = 0.0; await wait(0.1); spot.stage.hit(spot.stage.global_position + spot.stage.centre - Vector2(0, 90)); await wait(1.0); await snap("fall"); while not spot.stage.go.visible: await wait(0.1)
		await wait(0.4); await snap("chest"); spot.stage._go(); while spot.stage.state != "loot": await wait(0.1)
		await wait(1.0); await snap("loot"); spot.stage._go(); await wait(0.8); await snap("after")
	if "all" in only:
		for k in 6:
			s.charge = 2.0; s.won = [6, 1, 2, 9, 4, 5][k]; spot.begin(); await wait(2.2); var b := spot.stage.b; b.marks.clear(); b._put("weak", Vector2(-0.2, 0.6), 1.2); b._put("blow", Vector2(0.25, 0.45), 1.0)
			if k == 1: b._put("web", Vector2(0.0, 0.3), 5.0, 3)
			await wait(0.3); await snap("m%d" % k); spot.stage.close(); await wait(0.6)
	get_tree().quit()
