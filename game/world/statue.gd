class_name Statue extends Node2D
## Somebody of your family in stone, or in gold if they beat the Black Dragon, on a plinth. Its place is the middle of the plinth's foot. The person is rendered once and kept as a picture.

const TALL := 13.0                   # the plinth, in the units of a person
const PIC := Vector2(72, 64); const FOOT := Vector2(34, 57); const FINE := 7.0
const STONE := "shader_type canvas_item; uniform vec3 lo; uniform vec3 hi; void fragment(){ vec4 c = texture(TEXTURE, UV); float g = 0.16 + 0.84 * pow(dot(c.rgb, vec3(0.32, 0.5, 0.18)), 0.8); COLOR = vec4(mix(lo, hi, g), c.a); }"
static var _pics := {}
static var _looks: Array[ShaderMaterial] = []
var q := {}
var gold := false
var pic := Sprite2D.new()


static func _stone(golden: bool) -> ShaderMaterial:
	if _looks.is_empty():
		var s := Shader.new(); s.code = STONE
		for c: Array in [[Vector3(0.20, 0.21, 0.27), Vector3(0.90, 0.91, 0.94)], [Vector3(0.36, 0.22, 0.07), Vector3(1.0, 0.86, 0.45)]]: var m := ShaderMaterial.new(); m.shader = s; m.set_shader_parameter("lo", c[0]); m.set_shader_parameter("hi", c[1]); _looks.append(m)
	return _looks[int(golden)]
func _init(of: Dictionary, k := 1.0) -> void:
	q = of; gold = Family.golden(q); scale = Vector2.ONE * k; pic.material = _stone(gold); pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; pic.centered = false; pic.scale = Vector2.ONE / FINE; pic.position = -FOOT - Vector2(0, TALL - 1.0); add_child(pic)
func _ready() -> void:
	var look: Dictionary = q.look.duplicate(); look.role = int(q.role); look.age = 3; look.gear = {plus = {weapon = 0, armor = 0}}.merged(q.gear)
	if DisplayServer.get_name() == "headless": return
	var key := str(look); if _pics.has(key): pic.texture = _pics[key]; return
	var v := SubViewport.new(); v.disable_3d = true; v.transparent_bg = true; v.size = Vector2i(PIC * FINE); var p := Person.new().setup("", Pal.CLOAKS[int(look.get("cloak", 0))], Pal.FLAMES[int(look.get("flame", 0))], 1, look).fine().armed(); p.lamp.hide(); p.get_child(0).hide(); p.scale = Vector2.ONE * FINE; p.position = FOOT * FINE; v.add_child(p); add_child(v); v.render_target_update_mode = SubViewport.UPDATE_ONCE; pic.texture = v.get_texture()
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var m := v.get_texture().get_image(); if m == null or m.is_empty() or m.is_invisible(): return
	m.fix_alpha_edges(); m.generate_mipmaps(); if _pics.size() > 60: _pics.clear()
	_pics[key] = ImageTexture.create_from_image(m); pic.texture = _pics[key]; v.queue_free()


func _slab(r: Rect2, c: Color) -> void: draw_rect(r.grow(0.7), Color("1a1c2c")); draw_rect(r, c); draw_rect(Rect2(r.position, Vector2(r.size.x * 0.3, r.size.y)), c.lightened(0.12)); draw_rect(Rect2(r.position, Vector2(r.size.x, 0.9)), c.lightened(0.3))
func _draw() -> void:
	var t := PackedVector2Array(); for i in 24: t.append(Vector2(0, 0.6) + Vector2.from_angle(i * TAU / 24) * Vector2(18, 2.6))
	draw_colored_polygon(t, Color(0.05, 0.06, 0.12, 0.28)); _slab(Rect2(-11.5, -TALL + 3, 23, TALL - 5), Color("8b8c98")); _slab(Rect2(-14, -TALL, 28, 3.2), Color("a4a5b0")); _slab(Rect2(-15.5, -3, 31, 3), Color("787985"))
	draw_rect(Rect2(-6, -8.6, 12, 4), Color("4b4a52")); draw_rect(Rect2(-5.4, -8.0, 10.8, 2.8), Color("e0b04a") if gold else Color("b9bac4"))


## The same on a page: a place of its own size, with the statue in the middle of its foot.
class Stand extends Control:
	func _init(of: Dictionary, z: Vector2, k: float, up := 6.0) -> void: custom_minimum_size = z; size = z; mouse_filter = MOUSE_FILTER_IGNORE; var s := Statue.new(of, k); s.position = Vector2(z.x / 2, z.y - up); add_child(s); resized.connect(func() -> void: s.position = Vector2(size.x / 2, size.y - up))
