extends SceneTree
## Pages must let go of their controls, including those never shown on a phone.
var n := 0; var bad := 0
class Glass extends Control:
	var reads := 0
	var K: float:
		get: reads += 1; return 1.0
	func _tall() -> float: return 600.0

func _init() -> void: run()
func run() -> void:
	await process_frame
	Phone.on = true; Phone.tall_ = true
	var glass := Glass.new(); root.add_child(glass)
	var fingers := Fingers.new(); fingers.main = glass; glass.add_child(fingers)
	var field := LineEdit.new(); glass.add_child(field); field.grab_focus()
	fingers._room(0.1)
	n += 1; if not field.has_focus() or glass.reads != 0: bad += 1; print("FAIL measuring the keyboard every frame without one")
	Phone.keys = 250; fingers._room(0.1)
	n += 1; if glass.reads != 1: bad += 1; print("FAIL ignoring a simulated keyboard")
	Phone.keys = 0; glass.free()
	var g := Game.new(Phone.read("res://content.json")); g.reset()
	var stand := preload("res://dev/shot_menus.gd").new(); stand._stand(g, "late", {}); stand.free()
	g.settings.rules = true
	var main: Node = load("res://main.gd").new(); main.game = g; main.world = World.new(); main.pic = Sprite2D.new(); main.pic.hide()
	var walker := Pet.Walker.new(); walker.main = main; walker._process(0.1)
	n += 1; if walker.visible: bad += 1; print("FAIL the town pet stays visible behind a page")
	walker.free(); main.pic.free(); main.world.free(); main.free()
	for k in ["company", "goals", "gear", "raid", "depths", "settings", "yard", "fish"]:
		var before := Node.get_orphan_node_ids()
		var p := Panels.new(); root.add_child(p); p.setup(g); p.fixed = Vector2(430, 820) if k != "fish" else Vector2.ZERO; p.due = k; p.open(k)
		for i in 3: await process_frame
		if k == "company":
			var company: GuildPage = p.body.get_child(0); company.turn("chat")
			var row := GuildChat.Row.new(company.body, {id = 1, who = company.me(), name = "Ren", what = GuildState.SAY, text = "Hi"}, true)
			row.put({at = company.guild.now() - 720.0}); row.free()
		if k == "goals":
			var pass_ := PassPage.new(); pass_.of = g.feature("pass"); pass_.paid = true
			for step in range(1, 61):
				if not TownPass.paid(step).is_empty(): continue
				var row := PassPage.Row.new(); row.setup(pass_, step); row.show_()
				n += 1; if row.b.visible: bad += 1; print("FAIL an empty reward is visible")
				row.free()
			pass_.free()
		if k == "fish":
			var page: FishPage = p.body.get_child(0)
			page.press(); p.shut(false); var left := page.line.left; page._process(0.05)
			n += 1; if page.line.left != left: bad += 1; print("FAIL a closed fishing page kept playing")
		p.close(); p.free()
		for i in 3: await process_frame
		n += 1
		for id in Node.get_orphan_node_ids():
			var node := instance_from_id(id) as Node
			if id not in before and node and not node.get_parent(): bad += 1; print("FAIL ", k, " left ", node.get_class(), " ", node.text if node is Label else "")
	g.let_go()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
