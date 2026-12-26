extends Node
## The moments that celebrate something: pics shot_cheer [tag=_P] [--phone]. A lucky click, a milestone, a new business, the first million, and a milestone while the list is pulled up. Writes user://c_<which><tag>.png
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(what: String, tag: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://c_%s%s.png" % [what, tag])
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var tag: String = a.get("tag", ""); var f := "user://shot_cheer.json"; for e in ["", ".bak"]: if FileAccess.file_exists(f + e): DirAccess.remove_absolute(f + e)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = f; g.reset(); var r := g.rules; g.made = true; g.me.name = "Wren"; g.me.role = 1; for q: Dictionary in g.first.goals: g.met.append(q.id)
	for k in 4: r.lv[k] = [14, 9, 4, 2][k]
	r.best = 3; g.yard_high = 3; g.clicks = 39; g.shifts_worked = 2; r.life = 4.0e4; g.heights = 1; g.save(); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(5.0)
	g = main.game; r = g.rules; r.bank = 1.0e9; await wait(0.6)
	main._gather(); await wait(0.35); await snap("lucky", tag); await wait(1.2)
	main._do("buy", [2, 1]); await wait(0.4); await snap("milestone", tag); await wait(1.6)
	main._do("buy", [4, 1]); await wait(0.45); await snap("new", tag); await wait(2.0)
	r.life = 1.2e6; await wait(1.1); await snap("million", tag); await wait(4.5)
	if Phone.tall_: main.sheet_to(2); await wait(0.6)
	main._do("buy", [0, 1]); await wait(0.4); await snap("list", tag); print("DONE"); get_tree().quit()
