extends Node
## The icon, drawn with the monsters of the game: godot --path . res://dev/logo.tscn -- --offscreen. Writes user://logo_<name>.png, 1024 wide. tools/icon/make_logo.py makes the files out of them.
const Z := 1024
class Back extends Node2D:
	var a := Color("d8323a"); var b := Color("2a0a0e"); var rays := true; var t: GradientTexture2D
	func _draw() -> void:
		draw_rect(Rect2(0, 0, Z, Z), b); var g := Gradient.new(); g.set_color(0, a); g.set_color(1, Color(b, 0.0)); t = GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 512; t.height = 512
		draw_texture_rect(t, Rect2(-180, -230, 1384, 1384), false)
		if rays: for i in 14: var w := TAU / 28.0; var at := i * TAU / 14.0 + 0.1; draw_colored_polygon(PackedVector2Array([Vector2(512, 470), Vector2(512, 470) + Vector2.from_angle(at) * 1100, Vector2(512, 470) + Vector2.from_angle(at + w) * 1100]), Color(1.0, 0.45, 0.35, 0.10))
func beast(k: String, second: bool, at: Vector2, s: float, act := "") -> Node2D:
	var h := Node2D.new(); var b := Monster.new().make(k, second); h.add_child(b); b.t = 1.2; b.step(0.0); b.shade.visible = false
	if act != "": b.do(act); b.step(0.62)
	for g in b.lights: g.visible = false        # their violet does not go with the red
	for l in b.find_children("*", "", true, false): if l is Limb: (l as Limb).unit = 0.12; (l as Limb).queue_redraw()        # edges as sharp as they should be at this size
	b.moves = false; h.scale = Vector2(s, s); h.position = at; return h
## back: with the red behind it, or the figure alone on glass.
func shoot(n: String, kids: Array, back := true) -> void:
	var v := SubViewport.new(); v.size = Vector2i(Z, Z); v.msaa_2d = Viewport.MSAA_8X; v.transparent_bg = not back; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	if back: var b := Back.new(); b.a = Color("ff5a40"); b.b = Color("8e101a"); v.add_child(b)
	for k: Node in kids: v.add_child(k)
	for i in 4: await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png("user://logo_%s.png" % n); v.queue_free()
## The Black Dragon, from close by. far: 1 fills the picture, less leaves room for the round and square masks of a phone.
func dragon(far := 1.0) -> Node2D: return beast("dragon", true, Vector2(512, 512) + (Vector2(1115, 1560) - Vector2(512, 512)) * far, 11.4 * far, "roar")
func _ready() -> void:
	await shoot("icon", [dragon()]); await shoot("back", []); await shoot("front", [dragon(0.66)], false); await shoot("front_red", [dragon(0.66)])
	print("DONE"); get_tree().quit()
