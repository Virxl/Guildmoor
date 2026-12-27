extends Node
## Pictures of the banners. what=sheet: every pattern of the set with every crest in all colours; what=big: the new crests and patterns large; what=small: at the sizes the game uses; what=old: only what was there before, to compare. (user://banners_*.png)
## The real pages: what=game show=edit,head,members,store,store.0 own=0|1 (the banner set is bought) set=0|1 (the guild has it) lead=0|1 with --window= and so on, as shot_menus (user://banner_*.png)
const NEW: Array[String] = ["rays", "scales", "chevrons"]
const OLD: Array[String] = ["", "split", "stripes", "checks"]
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	for w: String in str(a.get("what", "sheet")).split(","):
		match w:
			"sheet": await _save(_sheet, Vector2i(1840, 1150), "sheet")
			"big": await _save(_big, Vector2i(1560, 1040), "big")
			"small": await _save(_small, Vector2i(1200, 640), "small")
			"game": await _game(a)
			"old": await _save(_old, Vector2i(1400, 1000), "old")
	print("DONE"); get_tree().quit()
func _game(a: Dictionary) -> void:
	Store.file = "user://banners_store.json"; if FileAccess.file_exists(Store.file): DirAccess.remove_absolute(Store.file)
	Store.one = Store.new(); Store.one.sell_with(load("res://dev/fake_seller.gd").new({} if a.get("own", "1") == "0" else {banners = {token = "t-b", paid = true, thanked = true}}, {supporter = "4,99 €", banners = "4,99 €"})); Store.one.poll()
	var f := "user://shot_banners.json"; for e in ["", ".bak"]: if FileAccess.file_exists(f + e): DirAccess.remove_absolute(f + e)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = f; g.reset(); var stand: Node = load("res://dev/shot_menus.gd").new(); stand._stand(g, "late", a); stand.free(); g.rules.rank = 1
	if a.get("set", "0") == "1": var s := (g.feature("guild") as Guild).state(); s.act("nobody", "", {}, 0.0); s._banner_set("", {}, g.now()); s.crest = int(a.get("crest", "8")); s.pattern = str(a.get("cut", "scales"))
	g.save(); g.let_go(); (load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main); await get_tree().create_timer(4.0).timeout
	for p: String in str(a.get("show", "edit")).split(","):
		main._go("company"); await get_tree().create_timer(0.3).timeout; var pg: GuildPage = main.panels.find_children("*", "GuildPage", true, false)[0]
		if p == "members": pg.turn("members")
		if p == "edit": pg.editing = true; pg._build()
		if p.begins_with("store"): main.panels.open("store")
		await get_tree().create_timer(0.8).timeout; if a.has("press"): for b: Node in main.find_children("*", "Button", true, false): if b.has_meta("gift") and b.is_visible_in_tree(): b.pressed.emit(); break
		await get_tree().create_timer(0.4).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://banner_%s%s.png" % [p, a.get("tag", "")])
func _save(draw: Callable, z: Vector2i, file: String) -> void:
	var v := SubViewport.new(); v.size = z; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var bg := ColorRect.new(); bg.color = Color("1b2442"); bg.size = z; v.add_child(bg); var c := Control.new(); c.size = z; v.add_child(c); c.draw.connect(draw.bind(c))
	await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("user://banners_%s.png" % file); v.queue_free()
func _sheet(c: Control) -> void:
	for i in 8:
		for p in 3: for s in 3: GuildCrest.paint(c, Rect2(16 + i * 228 + s * 72, 16 + p * 112, 66, 96), GuildCrest.COLOURS[i], 6 + s, 0.0, NEW[p], false)
		for p in 3: for s in 6: GuildCrest.paint(c, Rect2(16 + i * 228 + (s % 3) * 72, 370 + p * 210 + (s / 3) * 102, 66, 96), GuildCrest.COLOURS[i], s, 0.0, NEW[p], s >= 3)
		for s in 3: GuildCrest.paint(c, Rect2(16 + i * 228 + s * 72, 1010, 66, 96), GuildCrest.COLOURS[i], 6 + s, 0.0, OLD[s], s == 1)
func _big(c: Control) -> void:
	for i in 5: GuildCrest.paint(c, Rect2(20 + i * 306, 16, 290, 460), GuildCrest.COLOURS[[0, 3, 5, 7, 1][i]], [6, 7, 8, 6, 7][i], 0.0, ["rays", "scales", "chevrons", "", "rays"][i], i > 1)
	for i in 5: GuildCrest.paint(c, Rect2(20 + i * 306, 500, 290, 460), GuildCrest.COLOURS[[2, 6, 4, 0, 3][i]], [8, 6, 7, 8, 1][i], 0.0, ["scales", "rays", "chevrons", "scales", "chevrons"][i], i < 2)
func _small(c: Control) -> void:
	var y := 14.0
	for z: Vector2 in [Vector2(19, 28), Vector2(24, 32), Vector2(28, 40), Vector2(35, 48), Vector2(42, 60), Vector2(52, 74), Vector2(70, 100)]:
		for i in 14: GuildCrest.paint(c, Rect2(14 + i * maxf(48, z.x + 12), y, z.x, z.y), GuildCrest.COLOURS[i % 8], 6 + i % 3 if i < 12 else i - 12, 0.0, NEW[(i / 3) % 3] if i < 9 else "" if i < 12 else "rays", i % 2 == 1)
		y += z.y + 14.0
func _old(c: Control) -> void:
	for i in 8: for p in 4: for s in 6: GuildCrest.paint(c, Rect2(10 + i * 172 + (s % 3) * 56, 10 + p * 170 + (s / 3) * 80, 52, 76), GuildCrest.COLOURS[i], s, 1.3 * s, OLD[p])
	for i in 6: GuildCrest.paint(c, Rect2(10 + i * 200, 700, 180, 280), GuildCrest.COLOURS[i], i, 0.7 * i, OLD[i % 4])
