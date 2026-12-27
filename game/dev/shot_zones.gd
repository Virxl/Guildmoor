extends Control
## All ten rooms of the Depths as in a fight, and small as on the page.  -- [sheet]
func _ready() -> void:
	get_window().size = Vector2i(1500, 1160); var z: Array = JSON.parse_string(FileAccess.get_file_as_string("res://play/depths.json")).zones; var back := ColorRect.new(); back.color = Color("110d0e"); back.set_anchors_preset(PRESET_FULL_RECT); add_child(back)
	for i in z.size():
		var at := Vector2(10 + (i % 5) * 298, 10 + (i / 5) * 575)
		var s: Control = load("res://ui/depths_scene.gd").new(z[i], {kind = "room"}, false); add_child(s); s.position = at; s.size = Vector2(286, 316)
		var p := Person.new().setup("", Pal.CLOAKS[i % 12], Pal.FLAMES[i % 12], i).armed(); p.position = at + Vector2(90, 290); p.scale = Vector2.ONE * 1.5; add_child(p)
		var m := Monster.new().make(z[i].kind, true); m.position = at + Vector2(205, 290); m.scale = Vector2.ONE * minf(130.0 / Monster.tall(m.kind, true), 0.8); add_child(m)
		var x := 0.0; for kind: String in ["guardian", "spring", "vault"]: var t: Control = load("res://ui/depths_scene.gd").new(z[i], {kind = kind, monster = z[i].kind}, false); add_child(t); t.position = at + Vector2(x, 330); t.size = Vector2(90, 74); x += 97
		var wide: Control = load("res://ui/depths_scene.gd").new(z[i], {kind = "room"}, false); add_child(wide); wide.position = at + Vector2(0, 414); wide.size = Vector2(286, 130)
	await get_tree().create_timer(0.8).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://zones.png"); print("DONE zones"); get_tree().quit()
