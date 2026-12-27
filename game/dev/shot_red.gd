extends "res://dev/shot_menus.gd"
## A picture of each page in turn: res://dev/shot_red.tscn -- --offscreen --save=user://shot_red.json --phone --window=1080x2400 --dpi=420 [only=yard,raid]. Writes user://red_*.png
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://red_%s.png" % n)
func _ready() -> void:
	var only: Array = []; for x in OS.get_cmdline_user_args(): if x.begins_with("only="): only = Array(x.get_slice("=", 1).split(","))
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://shot_red.json"; g.reset(); _stand(g, "late", {}); g.save()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(2.5)
	for k: String in ["yard", "company", "raid", "depths", "gear", "goals", "settings"]:
		if not only.is_empty() and k not in only: continue
		main._go(k); await wait(0.9); await snap(k)
	for k: String in ["pass", "class", "rebuild"]:
		if not only.is_empty() and k not in only: continue
		main._go("yard"); main.panels.open(k); await wait(5.0 if k == "pass" else 0.9); await snap(k); main.panels.shut()
	if only.is_empty() or "early" in only:        # early on, with cards that can be paid for, and a hint
		main._go("yard"); var h: Game = main.game; h.rules.rank = Game.GUIDED; h.road.clear(); h.met.erase("fight"); h.rules.bank = 1e60; main.done_step = {}; await wait(4.0)
		for x: Toasts.Toast in main.toasts.all: x.left = 0.0
		await wait(1.5); await snap("early"); main.sheet_to(0); await wait(0.8); await snap("town"); main._go("gear"); await wait(0.5); (main.panels.find_children("*", "GearPage", true, false)[0] as GearPage).look_at_place("weapon"); await wait(0.6); await snap("weapon")
		var d: Variant = h.feature("depths"); d.begin(0); GoalsPanel.tab = 0; main._go("depths"); await wait(0.9); await snap("climb"); main._go("raid"); await wait(0.6); main.panels.open("festival"); await wait(0.7); await snap("festival")
	get_tree().quit()
