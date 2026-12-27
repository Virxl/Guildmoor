extends Control
## A look into one room of The Depths: the wall and floor of its zone, and who or what is there. Plain shapes; only the creature moves, and only while Animations is on.
const Rooms := preload("res://ui/depths_rooms.gd")
const DOWN := 1.05                   # when a fallen creature lies, in its own time, see Monster.LONG
const BLOWS: Array[Vector2] = [Vector2(-0.16, -0.10), Vector2(0.14, 0.02), Vector2(-0.02, -0.02)]
var zone := {}
var kind := ""
var still := false
var monster: Monster
var wall: Color
var stone: Color
var tint: Color
var speed := 1.0
var cut := -1                        # which blow shows, and since when
var since := 0.0

func _init(z: Dictionary, door: Dictionary, motion: bool) -> void:
	zone = z; kind = door.kind; wall = Color(z.wall); stone = Color(z.stone); tint = Color(z.tint); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; size_flags_horizontal = SIZE_EXPAND_FILL
	if kind in ["fight", "guardian"]: monster = Monster.new().make(door.monster, kind == "guardian"); add_child(monster)
	resized.connect(_fit); still = not motion
func _ready() -> void: set_process(monster != null and not still)
func _fit() -> void:
	queue_redraw(); if monster == null: return
	var s := minf(size.y * (0.80 if kind == "guardian" else 0.70) / Monster.tall(monster.kind, kind == "guardian"), size.x * 0.80 / 175.0)
	monster.position = Vector2(size.x * 0.5, size.y * 0.90); monster.scale = Vector2.ONE * s
func _process(delta: float) -> void:
	monster.step(delta * speed)
	if cut >= 0: since += delta; queue_redraw()

## A short fight: one blow for an ordinary creature, three for a guardian with a held breath before the last.
func fight(guardian: bool) -> void:
	var many := 3 if guardian else 1
	for i in many:
		if i == 2: speed = 0.15; await get_tree().create_timer(0.32).timeout; speed = 1.0
		if not is_inside_tree(): return
		cut = i if guardian else 2; since = 0.0
		if i < many - 1: monster.do("hurt"); Phone.buzz("hit"); await get_tree().create_timer(0.34).timeout
		else: speed = 1.7 if guardian else 3.2; monster.do("fall"); Phone.buzz("hard" if guardian else "hit"); await get_tree().create_timer(DOWN / speed).timeout
		if not is_inside_tree(): return

func _draw() -> void:
	var w := size.x; var h := size.y; var g := h * 0.86; var r := Rect2(Vector2.ZERO, size); draw_rect(r, wall)
	if kind == "dark":
		draw_rect(r, Color("151214")); draw_string(Kit.serif(), Vector2(0, h * 0.62), "?", HORIZONTAL_ALIGNMENT_CENTER, w, int(h * 0.42), Color("5a5054")); return
	Rooms.draw(self, str(zone.id), size, g, wall, stone, tint)
	var m := Vector2(w / 2.0, g); var k := h / 100.0
	match kind:
		"spring": _spring(m, k)
		"vault": _vault(m, k)
		"trader": _trader(m, k)
		"shaft": _shaft(m, k)
		"supply": _supply(m, k)
	if cut >= 0 and since < 0.22: _blow.call_deferred()
## The blow lies over the creature, which is a child and so in front of what is drawn here.
var over: Node2D
func _blow() -> void:
	if over == null: over = Node2D.new(); add_child(over); over.draw.connect(_streak)
	over.queue_redraw()
func _streak() -> void:
	if since >= 0.22: return
	var a := size * (Vector2(0.5, 0.52) + BLOWS[cut]); var d := Vector2(size.y * 0.34, -size.y * 0.30) * (Vector2(-1, 1) if cut == 1 else Vector2.ONE); var fade := 1.0 - since / 0.22; var n := d.orthogonal().normalized() * size.y * 0.045 * fade
	over.draw_colored_polygon(PackedVector2Array([a - d, a + n, a + d, a - n]), Color(Pal.CREAM, 0.35 + 0.65 * fade))

func _spring(m: Vector2, k: float) -> void:
	var water := Color("81e9e0"); draw_rect(Rect2(m.x - 5 * k, m.y - 24 * k, 10 * k, 24 * k), Color("8a93a3")); draw_colored_polygon(PackedVector2Array([m + Vector2(-26, -34) * k, m + Vector2(26, -34) * k, m + Vector2(17, -22) * k, m + Vector2(-17, -22) * k]), Color("bcc4d0")); draw_rect(Rect2(m.x - 24 * k, m.y - 36 * k, 48 * k, 4 * k), water)
	for s: float in [-1.0, 1.0]: draw_arc(m + Vector2(s * 8, -37) * k, 8 * k, PI, TAU, 14, water, 2.6 * k, true)
	draw_line(m + Vector2(0, -56) * k, m + Vector2(0, -36) * k, water, 3.2 * k, true); draw_rect(Rect2(m.x - 16 * k, m.y - 4 * k, 32 * k, 5 * k), Color("59637a"))
func _vault(m: Vector2, k: float) -> void:
	var gold := Color("e3b65a"); var dark := Color("5b3a28"); draw_rect(Rect2(m.x - 24 * k, m.y - 26 * k, 48 * k, 26 * k), Color("8a5a38")); draw_rect(Rect2(m.x - 24 * k, m.y - 44 * k, 48 * k, 16 * k), Color("9c6a44")); draw_rect(Rect2(m.x - 22 * k, m.y - 30 * k, 44 * k, 5 * k), gold)
	for i in 5: draw_circle(m + Vector2(-16 + i * 8, -30 - i % 2 * 2) * k, 4.6 * k, Color("ffd05e") if i % 2 == 0 else gold, true, -1, true)
	for x: float in [-24.0, 19.0]: draw_rect(Rect2(m.x + x * k, m.y - 44 * k, 5 * k, 16 * k), gold); draw_rect(Rect2(m.x + x * k, m.y - 24 * k, 5 * k, 24 * k), gold)
	draw_rect(Rect2(m.x - 24 * k, m.y - 25 * k, 48 * k, 3 * k), dark); draw_rect(Rect2(m.x - 5 * k, m.y - 25 * k, 10 * k, 11 * k), gold); draw_circle(m + Vector2(0, -20) * k, 2 * k, dark, true, -1, true)
func _trader(m: Vector2, k: float) -> void:
	var cloth := Color("6d4f6e"); draw_colored_polygon(PackedVector2Array([m + Vector2(-19, 0) * k, m + Vector2(-13, -34) * k, m + Vector2(-9, -50) * k, m + Vector2(0, -58) * k, m + Vector2(9, -50) * k, m + Vector2(13, -34) * k, m + Vector2(19, 0) * k]), cloth); draw_circle(m + Vector2(0, -44) * k, 8 * k, Color("1c1626"), true, -1, true)
	for s: float in [-3.0, 3.0]: draw_circle(m + Vector2(s, -44) * k, 1.4 * k, Color("ffd05e"), true, -1, true)
	draw_line(m + Vector2(0, -32) * k, m + Vector2(0, -2) * k, cloth.darkened(0.3), 1.6 * k, true); draw_line(m + Vector2(12, -30) * k, m + Vector2(24, -36) * k, cloth.lightened(0.12), 5 * k, true); draw_rect(Rect2(m.x + 20 * k, m.y - 34 * k, 9 * k, 12 * k), Color("ffd05e")); draw_rect(Rect2(m.x + 19 * k, m.y - 36 * k, 11 * k, 3 * k), Color("4a4f60")); draw_rect(Rect2(m.x + 19 * k, m.y - 22 * k, 11 * k, 3 * k), Color("4a4f60"))
	draw_rect(Rect2(m.x - 34 * k, m.y - 14 * k, 18 * k, 14 * k), Color("97704c")); draw_line(m + Vector2(-34, -7) * k, m + Vector2(-16, -7) * k, Color("6b4a33"), 1.6 * k)
func _shaft(m: Vector2, k: float) -> void:
	draw_colored_polygon(PackedVector2Array([m + Vector2(-28, 0) * k, m + Vector2(-20, -9) * k, m + Vector2(20, -9) * k, m + Vector2(28, 0) * k, m + Vector2(22, 9) * k, m + Vector2(-22, 9) * k]), Color("0a0d18")); var wood := Color("a9764a")
	for x: float in [-8.0, 8.0]: draw_line(m + Vector2(x, 6) * k, m + Vector2(x, -50) * k, wood, 3.4 * k, true)
	for i in 6: draw_line(m + Vector2(-8, 0 - i * 9) * k, m + Vector2(8, 0 - i * 9) * k, wood.lightened(0.15), 2.8 * k, true)
## A shelf with three bottles.
func _supply(m: Vector2, k: float) -> void:
	var wood := Color("97704c"); draw_rect(Rect2(m.x - 30 * k, m.y - 22 * k, 60 * k, 5 * k), wood); draw_rect(Rect2(m.x - 30 * k, m.y - 17 * k, 60 * k, 2 * k), wood.darkened(0.35))
	for x: float in [-25.0, 20.0]: draw_rect(Rect2(m.x + x * k, m.y - 17 * k, 5 * k, 17 * k), wood.darkened(0.2))
	for q: Array in [[-18.0, Color("ff8289"), 0.85], [0.0, Color("81e9e0"), 1.15], [18.0, Color("b5d879"), 0.85]]:
		var b := m + Vector2(q[0], -22) * k; var z: float = k * q[2]; draw_circle(b + Vector2(0, -8) * z, 8 * z, Color("dfe8f5"), true, -1, true); draw_circle(b + Vector2(0, -7.4) * z, 6.4 * z, q[1], true, -1, true)
		draw_rect(Rect2(b.x - 2.6 * z, b.y - 21 * z, 5.2 * z, 7 * z), Color("dfe8f5")); draw_rect(Rect2(b.x - 3.4 * z, b.y - 23.5 * z, 6.8 * z, 3.4 * z), wood)


# ---- what the cards of the page share

static func box(on: bool) -> StyleBoxFlat:
	var s := Kit.flat(Color("3a1b1f") if on else Color("1b1516"), 10, Pal.GOLD_L if on else Color("4d3033"))
	if on: s.set_border_width_all(3)
	return s
