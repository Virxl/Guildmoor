extends SceneTree
## Pages must let go of their controls, including those never shown on a phone.
var n := 0; var bad := 0
func _init() -> void: run()
func run() -> void:
	await process_frame
	Phone.on = true; Phone.tall_ = true
	var g := Game.new(Phone.read("res://content.json")); g.reset()
	var stand := preload("res://dev/shot_menus.gd").new(); stand._stand(g, "late", {}); stand.free()
	g.settings.rules = true
	for k in ["company", "goals", "gear", "raid", "depths", "settings", "yard", "fish"]:
		var before := Node.get_orphan_node_ids()
		var p := Panels.new(); root.add_child(p); p.setup(g); p.fixed = Vector2(430, 820) if k != "fish" else Vector2.ZERO; p.due = k; p.open(k)
		for i in 3: await process_frame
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
