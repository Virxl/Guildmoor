extends Node
## The icon, drawn with the people and monsters of the game: godot --path . res://dev/logo.tscn -- --offscreen. Writes user://logo_<name>.png, 1024 wide.
const Z := 1024
class Back extends Node2D:
	var a := Color("d8323a"); var b := Color("2a0a0e"); var rays := true; var t: GradientTexture2D
	func _draw() -> void:
		draw_rect(Rect2(0, 0, Z, Z), b); var g := Gradient.new(); g.set_color(0, a); g.set_color(1, Color(b, 0.0)); t = GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 512; t.height = 512
		draw_texture_rect(t, Rect2(-180, -230, 1384, 1384), false)
		if rays: for i in 14: var w := TAU / 28.0; var at := i * TAU / 14.0 + 0.1; draw_colored_polygon(PackedVector2Array([Vector2(512, 470), Vector2(512, 470) + Vector2.from_angle(at) * 1100, Vector2(512, 470) + Vector2.from_angle(at + w) * 1100]), Color(1.0, 0.45, 0.35, 0.10))
func somebody(role: int, hat: int, cloak: Color, at: Vector2, s: float, look := {}) -> Node2D:
	var p := Person.new().setup("", cloak, Color("ff6b62"), 0, {skin = 1, hair = 1, tint = 1, hat = hat, beard = 0, role = role}.merged(look, true)).armed().fine(); p.scale = Vector2(s, s); p.position = at; p.lamp.visible = false; return p
func beast(k: String, second: bool, at: Vector2, s: float, act := "") -> Node2D:
	var h := Node2D.new(); var b := Monster.new().make(k, second); h.add_child(b); b.t = 1.2; b.step(0.0); b.shade.visible = false
	if act != "": b.do(act); b.step(0.62)
	b.moves = false; h.scale = Vector2(s, s); h.position = at; return h
func shoot(n: String, kids: Array, rays := true, a := Color("d8323a"), c := Color("2a0a0e")) -> void:
	var v := SubViewport.new(); v.size = Vector2i(Z, Z); v.msaa_2d = Viewport.MSAA_8X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var b := Back.new(); b.rays = rays; b.a = a; b.b = c; v.add_child(b); for k: Node in kids: v.add_child(k)
	for i in 4: await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png("user://logo_%s.png" % n); v.queue_free()
func _ready() -> void:
	var red := Color("c9252e")
	await shoot("a_red_dark", [beast("dragon", false, Vector2(1075, 1560), 13.0, "roar")], false, Color("8a1c23"), Color("120608"))
	await shoot("c_black_1", [beast("dragon", true, Vector2(1075, 1600), 11.7, "roar")], true, Color("ff4a3d"), Color("a3141f"))
	await shoot("c_black_2", [beast("dragon", true, Vector2(1130, 1500), 11.7, "roar")], true, Color("ff5a40"), Color("8e101a"))
	await shoot("c_black_3", [beast("dragon", true, Vector2(1090, 1420), 10.8, "roar")], true, Color("ff5a40"), Color("8e101a"))
	print("DONE"); get_tree().quit()
