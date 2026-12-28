extends "res://dev/shot_menus.gd"
## The upgrade cards with money for some of them: m.sh LANE pics shot_bars --phone --window=1080x2400 --dpi=420. Writes user://bars_*.png
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://bars_%s.png" % n); print("DONE ", n)
func _ready() -> void:
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://shot_bars.json"; g.reset(); _stand(g, "late", {}); g.settings.notes = false; g.feature("events").next = 1e9; g.save()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(4.0); main.toasts.visible = false; var r: Rules = main.game.rules
	var l: Array = []; for k in r.best + 1: l.append(r.price(k))
	l.sort(); r.bank = l[-4] * 1.5;
	main._go("yard"); main.sheet_to(2); await wait(1.5); print("DONE can ", main.find_children("*", "ShopCard", true, false).filter(func(c: ShopCard) -> bool: return c.can).map(func(c: ShopCard) -> String: return c.id)); await snap("many"); main.toasts.visible = true; main.toasts.add("goal", "Goal reached", "+1.2M gold waiting"); await wait(0.5); await snap("note")
	for q: Array in [["Training", "training"], ["Taps", "taps"]]:
		for b: Button in main.side.find_children("*", "Button", true, false): if b.text == q[0]: b.pressed.emit()
		await wait(1.0); await snap(q[1])
	get_tree().quit()
