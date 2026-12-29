extends "res://dev/phoneclick.gd"
## Shared offline fixtures. Run only with a scratch APPDATA and a private --save.
const GLASS := [[720, 1280, 320], [720, 1520, 320], [1080, 2340, 420], [1080, 2400, 420], [1080, 2520, 440], [1440, 3200, 560]]
var options := {}
var path := ""
var device := 0

func setup() -> bool:
	for x in OS.get_cmdline_user_args():
		if x.contains("="): options[x.get_slice("=", 0)] = x.get_slice("=", 1)
	path = options.get("--save", "")
	if not Phone.on or not "--offscreen" in OS.get_cmdline_user_args() or not path.begins_with("user://") or JSON.parse_string(FileAccess.get_file_as_string("res://guild/guild.json")).server != "":
		print("FAIL use --phone --offscreen --save=user://... in an offline test copy"); get_tree().quit(1); return false
	device = int(options.get("size", 0))
	return true

func screen(i: int) -> void:
	device = i
	var z: Array = GLASS[i]
	Phone.dpi = z[2]
	Phone.hole = Vector4(0, float(options.get("hole", roundi(z[1] * 0.04))), 0, 0)
	glass = Vector2i(z[0], z[1])
	get_window().size = glass

func stand(at: String, stage := "fight") -> void:
	if is_instance_valid(main): main.queue_free(); await frames(3)
	var g := Game.new(Phone.read("res://content.json"))
	g.path = Game.slot_path(path, 0); g.reset()
	if at == "fresh": g.begin({name = "Wren", role = 0})
	else:
		var by: Node = load("res://dev/shot_menus.gd").new()
		by._stand(g, at, {solo = "1"} if stage == "solo" else {stage = stage}); by.free()
	g.settings.motion = false
	g.settings.ui = int(options.get("ui", 1))
	g.feature("events").next = 1e9
	ok(g.save(), "fixture saved"); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true)
	screen(device)
	main = load("res://main.tscn").instantiate(); add_child(main)
	if get_window().size != glass: get_window().size = glass
	await wait(0.8)
	tag = "%s ui=%s %s %s" % [glass, main.game.settings.ui, at, stage]
	print("RESULT ", tag, " units ", main.W, " x ", main._tall(), " safe ", safe())
	ok(Phone.tall_ and get_window().size == glass, "portrait size")
	main.game.feature("events").next = 1e9
	main.game.settings.notes = false; clear()

func done() -> void:
	print("RESULT %d checks, %d failed" % [n, bad])
	get_tree().quit(1 if bad else 0)
