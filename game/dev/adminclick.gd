extends "res://dev/guildclick.gd"
## The Admin page with real clicks, against a server on this PC: adminclick.tscn -- --offscreen --save=user://adminclick.json --phone --window=720x1520 --dpi=320. Writes user://admin_*.png
var s: ClanServer
func _process(_d: float) -> void: if s: s.poll()
func hall() -> GuildHall: return null
func snap(k: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://admin_%s.png" % k)
func till(f: Callable, what: String, sec := 10.0) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while not f.call() and Time.get_ticks_msec() < end: await wait(0.05)
	ok(f.call(), what)
func find_(k: String) -> Button:
	for q: Control in [main.pop, main.panels]: for b: Button in q.find_children(k, "Button", true, false): if b.is_visible_in_tree(): return b
	return null
func press_(k: String) -> void: var b := find_(k); ok(b != null, "there is " + k); if b: await show_(b); await click(mid(b)); await wait(0.5)
func show_(c: Control) -> void:
	var up := c.get_parent(); while up and not up is ScrollContainer: up = up.get_parent()
	if up: (up as ScrollContainer).ensure_control_visible(c); await wait(0.1)
func word_(t: String) -> Button: var l: Array = main.panels.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == t and b.is_visible_in_tree()); return l[0] if not l.is_empty() else null
func _ready() -> void:
	for f in ["user://adminclick.json", "user://adminclick.json.bak", "user://adminclick_account.json"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var port := 20700 + randi() % 700; OnlineGuild.address = "ws://127.0.0.1:%d" % port; s = ClanServer.new(); ok(s.start(port, ProjectSettings.globalize_path("user://adminclick_%d" % Time.get_ticks_usec())), "the server")
	var x: RefCounted = load("res://server/store.gd").new(); x.s = s; x._catalogue(); x.key = Crypto.new().generate_rsa(2048); x.voided_at = s.now(); s.store = x
	for q: Array in [["Fern_22", "Fern"], ["Holly", ""], ["Oakley", "Oak the Tall"]]:
		var id: String = q[0].to_lower() + "_player"; s.accounts.all[q[0].to_lower()] = {name = q[0], salt = "", hash = "", spare = "", made = 1.0, seen = s.now(), chars = [id if q[1] != "" else "", "", ""], devices = {}}; if q[1] != "": s.players[id] = s.somebody(s.now()); s.players[id].name = q[1]; s.players[id].account = q[0].to_lower()
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(1.0)
	g = main.game; g.made = true; g.me.name = "Rowan"; g.met.append("grown"); g.feature("events").next = 1e9; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.boosts(); await wait(0.4); var a := Account.one; var r := await a.enter("signup", "Boss-1", "long enough"); ok(r.ok and not a.admin and a.gifts.is_empty(), "an account like any other")
	main._go("settings"); await wait(0.6); ok(word_("Admin") == null, "no way to the Admin page"); r = await a.ask("admin", {do = "find", text = ""}); ok(not r.ok and a.linked, "and the server says no: " + str(r.get("why")))
	s.admin.order(s, ["admin", "boss-1"]); await till(func() -> bool: return a.admin, "the server made it an admin"); main._go("yard"); await wait(0.3); main._go("settings"); await wait(0.6); await snap("settings"); var b := word_("Admin"); ok(b != null, "now there is"); await show_(b); await click(mid(b)); await wait(0.9)
	ok(main.pop.visible and main.pop.kind == "admin" and find_("Acc_Fern_22") != null and find_("Acc_Boss-1") != null, "everybody is there"); await snap("list")
	var f: LineEdit = main.pop.find_children("*", "LineEdit", true, false)[0]; f.text = "oak the"; await press_("Find"); ok(find_("Acc_Oakley") != null and find_("Acc_Fern_22") == null, "found by the character"); f.text = "nobody at all"; await press_("Find"); ok(main.pop.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Hud.words.admin.nobody), "or nobody"); f.text = "boss"; await press_("Find")
	await press_("Acc_Boss-1"); await snap("one"); ok(not Store.shop().owns("pass_1"), "not owned"); await press_("Do_pass_1"); await till(func() -> bool: return a.gifts == ["pass_1"] and Store.shop().owns("pass_1") and Store.shop().state("pass_1") == "owned", "given, and it is there at once"); ok((g.feature("pass") as TownPass).own(), "the pass knows"); await snap("given"); ok(a.news.is_empty() and main.toasts.all.any(func(t: Variant) -> bool: return t.title == Hud.words.admin.got), "and says so")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a._file())); ok(d.gifts == ["pass_1"], "kept for when there is no connection"); await press_("Do_pass_1"); await till(func() -> bool: return a.gifts.is_empty() and not Store.shop().owns("pass_1"), "and taken back"); ok(not (g.feature("pass") as TownPass).own(), "the pass too")
	await press_("Do_supporter"); await till(func() -> bool: return Store.shop().owns("supporter"), "another"); await press_("Back"); ok(find_("Acc_Boss-1") != null, "back to the list"); await a.logout(); ok(not Store.shop().owns("supporter") and not a.admin and a.gifts.is_empty(), "logged out: it stays with the account")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
