extends "res://dev/shot_menus.gd"
## Pictures of what is new in 0.28: res://dev/shot_v28.tscn -- --offscreen --save=user://shot_v28.json --phone --window=1080x2400 --dpi=420. Writes user://v28_*.png
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://v28_%s.png" % n)
func _ready() -> void:
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://shot_v28.json"; g.reset(); _stand(g, "late", {}); g.feature("events").next = 1e9; g.rules.rank = 3; g.save()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(2.0)
	var a: Armory = main.game.feature("armory"); main.toasts.visible = false
	main._go("gear"); await wait(0.6); await snap("suggest")
	var x := a.closest(); for y: Dictionary in Armory.all: if a.crafted(y.id) and not a.owned(y.id) and int(y.tier) >= 4: x = y.id; break
	a.set_goal(x); await wait(0.6); await snap("goal")
	(main.panels.find_children("*", "GearPage", true, false)[0] as GearPage).show_piece(Armory.by_id[x]); await wait(0.7); await snap("piece")
	main._go("yard"); await wait(0.4); main.game.rules.rank = Game.GUIDED
	for q: Dictionary in main.game.first.goals:
		var kept: Array = main.game.met.duplicate(); main.game.met.erase(q.id)
		if main.game.goal_now().get("id") == q.id: break
		main.game.met.assign(kept)
	main.done_step = {}; await wait(2.5); await snap("hint")
	main.panels.open("away", {hours = 9.0, supplies = 4.2e18}); await wait(1.6); await snap("away")
	get_tree().quit()
