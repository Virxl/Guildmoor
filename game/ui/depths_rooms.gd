extends RefCounted
## The rooms of the Depths: ten zones, each with its own wall, way in, light and things on the floor. Nothing here moves.
const INK := Color("120c11")
const BRICK: Array[String] = ["cellar", "flood", "bones", "forge", "throne"]        # the others are cut out of the rock

static func draw(on: CanvasItem, id: String, z: Vector2, g: float, wall: Color, stone: Color, tint: Color) -> void:
	var k := z.y / 100.0; var fine := z.y > 90.0; var o := Vector2(z.x / 2.0, g * 0.62); var a := minf(z.x * 0.30, g * 0.42)
	_fade(on, Rect2(0, 0, z.x, g), wall.darkened(0.45), wall.lightened(0.05))
	if id in BRICK: _bricks(on, z.x, g, wall, fine)
	else: _rock(on, id, z.x, g, wall, k)
	_way(on, id, o, a, g, wall, stone, tint, fine)
	_floor(on, z, g, stone, fine)
	_things(on, id, z, g, k, wall, stone, tint)
	_fade(on, Rect2(0, 0, z.x, z.y * 0.38), Color(0.02, 0.01, 0.02, 0.50), Color(0.02, 0.01, 0.02, 0.0))
	for s: float in [0.0, 1.0]:
		var e := z.x * s; var i := z.x * (0.22 if s == 0.0 else 0.78); var dark := Color(0.02, 0.01, 0.02, 0.38); var none := Color(dark, 0.0)
		on.draw_polygon(PackedVector2Array([Vector2(e, 0), Vector2(i, 0), Vector2(i, z.y), Vector2(e, z.y)]), PackedColorArray([dark, none, none, dark]))


# ---- small tools

## Always the same number for the same place, so a wall looks the same each time.
static func _dice(a: int, b := 0) -> float: return fposmod(sin(a * 12.9898 + b * 78.233 + 4.1) * 43758.5453, 1.0)
static func _fade(on: CanvasItem, r: Rect2, top: Color, low: Color) -> void:
	on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, low, low]))
static func _glow(on: CanvasItem, at: Vector2, r: float, c: Color, much := 0.34) -> void:
	for i in 7: on.draw_circle(at, r * (1.0 - i / 7.5), Color(c, much / 7.0), true, -1, true)
static func _shape(on: CanvasItem, p: PackedVector2Array, c: Color, line := 1.4) -> void:
	on.draw_colored_polygon(p, c)
	if line > 0.0: var q := p.duplicate(); q.append(p[0]); on.draw_polyline(q, INK, line, true)
static func _box(on: CanvasItem, r: Rect2, c: Color, line := 1.4) -> void:
	_shape(on, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), c, line)
static func _ring(o: Vector2, r: float, from: float, to: float, n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1: p.append(o + Vector2.from_angle(lerpf(from, to, float(i) / n)) * r)
	return p


# ---- the walls

static func _bricks(on: CanvasItem, w: float, g: float, wall: Color, fine: bool) -> void:
	var rows := 9 if fine else 5; var h := g / rows; var long := h * 2.2; var gap := maxf(1.0, h * 0.07)
	for y in rows:
		var x := -long * (0.5 if y % 2 else 0.0); var n := 0
		while x < w:
			var d := _dice(y, n); var c := wall.lightened(0.13 * (d - 0.3)) if d > 0.3 else wall.darkened(0.5 * (0.3 - d))
			on.draw_rect(Rect2(x + gap, y * h + gap, long - gap * 2.0, h - gap * 2.0), Color(c, 0.62))
			if fine: on.draw_line(Vector2(x + gap, y * h + gap), Vector2(x + long - gap, y * h + gap), Color(c.lightened(0.16), 0.55), 1.0)
			x += long; n += 1

## Three layers of rock that hang from the roof and close in from the sides.
static func _rock(on: CanvasItem, id: String, w: float, g: float, wall: Color, k: float) -> void:
	for i in 16:
		var at := Vector2(w * _dice(i, 3), g * (0.15 + 0.75 * _dice(i, 5))); var r := (4.0 + 7.0 * _dice(i, 7)) * k; var p := PackedVector2Array()
		for j in 6: p.append(at + Vector2.from_angle(j * TAU / 6.0 + _dice(i, j)) * r * (0.7 + 0.5 * _dice(i + j, 9)) * Vector2(1.5, 0.8))
		on.draw_colored_polygon(p, Color(wall.lightened(0.12) if i % 2 else wall.darkened(0.22), 0.45))
	for layer in 3:
		var c := wall.darkened(0.25 + 0.17 * layer); var p := PackedVector2Array([Vector2(-2, -2), Vector2(w + 2, -2)]); var n := 11 + layer * 2; var low := g * (0.30 - 0.075 * layer)
		for i in n + 1:
			var x := w * (1.0 - float(i) / n); var side := pow(absf(x / w - 0.5) * 2.0, 3.0); var long := low * (0.35 + 0.9 * _dice(i, layer + 20)) * (1.0 if i % 2 else 0.35)
			p.append(Vector2(x, long + side * g * (0.34 - 0.08 * layer)))
		on.draw_colored_polygon(p, c)
	if id == "ice":
		for i in 12: var x := w * (0.04 + 0.085 * i); var long := g * (0.08 + 0.20 * _dice(i, 31)); on.draw_colored_polygon(PackedVector2Array([Vector2(x - 2.2 * k, 0), Vector2(x + 2.2 * k, 0), Vector2(x, long)]), Color("9ad4ee", 0.55)); on.draw_line(Vector2(x - 0.6 * k, 0), Vector2(x - 0.2 * k, long * 0.7), Color("e8fbff", 0.7), 0.5 * k, true)


# ---- the way in: a stone arch, or a hole in the rock. Behind it the passage goes on

static func _way(on: CanvasItem, id: String, o: Vector2, a: float, g: float, wall: Color, stone: Color, tint: Color, fine: bool) -> void:
	var built := id in BRICK or id == "mine"; var deep := wall.darkened(0.72)
	var hole := func(r: float, c: Color) -> void:
		var p := _ring(o, r, PI, TAU, 22)
		if not built: for i in p.size(): p[i] = o + (p[i] - o) * (0.93 + 0.15 * _dice(i, 41))
		p.append(Vector2(o.x + r, g)); p.append(Vector2(o.x - r, g)); on.draw_colored_polygon(p, c)
	hole.call(a * (1.22 if built else 1.16), INK); if not built: hole.call(a * 1.11, stone.darkened(0.32))
	hole.call(a, deep); hole.call(a * 0.74, deep.lerp(tint.darkened(0.55), 0.22)); hole.call(a * 0.50, deep.lerp(tint.darkened(0.45), 0.40)); hole.call(a * 0.28, deep.lerp(tint.darkened(0.25), 0.55))
	_glow(on, Vector2(o.x, g - a * 0.35), a * 0.95, tint, 0.20)
	if not built: return
	var n := 11; var out := a * 1.19; var ins := a * 1.0
	for i in n:
		var p := _ring(o, out, PI + PI * i / n, PI + PI * (i + 1) / n, 3); var q := _ring(o, ins, PI + PI * (i + 1) / n, PI + PI * i / n, 3); p.append_array(q)
		_shape(on, p, stone.lightened(0.05) if i == n / 2 else stone.darkened(0.05 + 0.20 * _dice(i, 51)), 1.3 if fine else 0.0)
	for s: float in [-1.0, 1.0]:
		for i in 3: var h := (g - o.y) / 3.0; var x := o.x + (ins if s > 0 else -out); _box(on, Rect2(x, o.y + i * h, out - ins, h), stone.darkened(0.06 + 0.2 * _dice(i, int(s) + 60)), 1.3 if fine else 0.0)


static func _floor(on: CanvasItem, z: Vector2, g: float, stone: Color, fine: bool) -> void:
	_fade(on, Rect2(0, g, z.x, z.y - g), stone.darkened(0.12), stone.darkened(0.55)); on.draw_line(Vector2(0, g), Vector2(z.x, g), INK, 2.0); on.draw_line(Vector2(0, g + 2), Vector2(z.x, g + 2), Color(stone.lightened(0.25), 0.6), 1.2)
	if not fine: return
	var line := Color(INK, 0.38); var eye := Vector2(z.x / 2.0, g - z.y * 0.20); on.draw_line(Vector2(0, lerpf(g, z.y, 0.38)), Vector2(z.x, lerpf(g, z.y, 0.38)), line, 1.4)
	for i in range(-8, 9): var top := z.x / 2.0 + i * z.x * 0.105; var d := Vector2(top, g) - eye; on.draw_line(Vector2(top, g), Vector2(top, g) + d * (z.y - g) / d.y, line, 1.4, true)


# ---- what makes each zone its own

static func _things(on: CanvasItem, id: String, z: Vector2, g: float, k: float, wall: Color, stone: Color, tint: Color) -> void:
	var w := z.x; var ends := [w * 0.09, w * 0.91]
	match id:
		"cellar":
			for x: float in ends: _torch(on, Vector2(x, g * 0.44), k, tint)
			for q: Array in [[0.06, 1.0], [0.95, 1.12], [0.17, 0.78]]: _barrel(on, Vector2(w * q[0], g + 2 * k), k * q[1])
		"flood":
			for x: float in [0.18, 0.46, 0.80]: on.draw_polygon(PackedVector2Array([Vector2(w * x, 0), Vector2(w * x + 8 * k, 0), Vector2(w * x + 20 * k, g), Vector2(w * x + 2 * k, g)]), PackedColorArray([Color(tint, 0.20), Color(tint, 0.20), Color(tint, 0.0), Color(tint, 0.0)]))
			_fade(on, Rect2(0, g - 3 * k, w, z.y - g + 3 * k), Color("4fb0b8"), Color("123c4a")); on.draw_line(Vector2(0, g - 3 * k), Vector2(w, g - 3 * k), Color("b9f4ee"), 0.9 * k)
			for i in 9: var x := w * _dice(i, 71); var y := g + (z.y - g) * (0.05 + 0.75 * _dice(i, 73)); on.draw_line(Vector2(x, y), Vector2(x + (6 + 7 * _dice(i, 75)) * k, y), Color("b9f4ee", 0.5), 0.8 * k, true)
			for x: float in ends: for i in 4: var top := Vector2(x + (i - 1.5) * 2.6 * k, 0); on.draw_line(top, top + Vector2(0, g * (0.16 + 0.22 * _dice(i, int(x)))), Color("3f7f5c"), 1.3 * k, true)
		"roots":
			for q: Array in [[0.03, 0.80, 4.6], [0.13, 0.50, 2.8], [0.24, 0.26, 1.8], [0.97, 0.86, 4.6], [0.87, 0.44, 2.8], [0.74, 0.24, 1.8]]:
				var v := PackedVector2Array(); for i in 13: v.append(Vector2(w * q[0] + sin(i * 0.8 + q[1] * 9.0) * 3.4 * k, g * q[1] * i / 12.0))
				on.draw_polyline(v, INK, (q[2] + 1.2) * k, true); on.draw_polyline(v, Color("6b4c33"), q[2] * k, true); for i in v.size(): v[i].x -= q[2] * 0.22 * k
				on.draw_polyline(v, Color("93704b"), q[2] * 0.28 * k, true)
			for q: Array in [[0.06, 1.0], [0.13, 0.65], [0.93, 1.1], [0.86, 0.6]]: _mushroom(on, Vector2(w * q[0], g + 2 * k), k * q[1], tint)
		"bones":
			for x: float in ends:
				for i in 3: _box(on, Rect2(x - 6 * k, g * (0.20 + 0.19 * i), 12 * k, 9 * k), wall.darkened(0.62), 0.5 * k); _skull(on, Vector2(x, g * (0.20 + 0.19 * i) + 5.6 * k), 0.55 * k, tint.darkened(0.25))
			for q: Array in [[0.05, 1.0], [0.15, 0.8], [0.96, 1.05], [0.86, 0.7]]: _skull(on, Vector2(w * q[0], g - 2 * k * q[1]), k * q[1], tint)
			for q: Array in [[0.22, 6.0], [0.78, 5.0]]: _candle(on, Vector2(w * q[0], g + k), q[1] * k, k)
		"forge":
			_glow(on, Vector2(w / 2.0, z.y), w * 0.62, Color("ff6a2c"), 0.42)
			_fade(on, Rect2(0, g + 6 * k, w, z.y - g - 6 * k), Color("ffd05e"), Color("e04a1e")); on.draw_line(Vector2(0, g + 6 * k), Vector2(w, g + 6 * k), Color("fff0b0"), 0.8 * k)
			for i in 8: var x := w * _dice(i, 81); on.draw_rect(Rect2(x, g + (8 + 4 * _dice(i, 83)) * k, (5 + 6 * _dice(i, 85)) * k, 1.6 * k), Color("5a2320", 0.75))
			for x: float in ends:
				var y := 0.0; while y < g * 0.42: on.draw_arc(Vector2(x, y + 2 * k), 1.8 * k, 0, TAU, 14, INK, 1.9 * k, true); on.draw_arc(Vector2(x, y + 2 * k), 1.8 * k, 0, TAU, 14, Color("6a5a5c"), 0.9 * k, true); y += 3.6 * k
				_shape(on, PackedVector2Array([Vector2(x - 6 * k, g * 0.42), Vector2(x + 6 * k, g * 0.42), Vector2(x + 4 * k, g * 0.42 + 7 * k), Vector2(x - 4 * k, g * 0.42 + 7 * k)]), Color("4b3436"), 0.6 * k); _glow(on, Vector2(x, g * 0.42), 11 * k, Color("ff9a4c"), 0.6); on.draw_rect(Rect2(x - 5 * k, g * 0.42, 10 * k, 1.6 * k), Color("ffc860"))
		"dark":
			for i in 26: on.draw_circle(Vector2(w * _dice(i, 91), g * 0.62 * _dice(i, 93)), (0.35 + 0.5 * _dice(i, 95)) * k, Color(tint.lightened(0.4), 0.35 + 0.6 * _dice(i, 97)), true, -1, true)
			for q: Array in [[0.05, 1.1, -0.1], [0.12, 0.7, 0.25], [0.95, 1.2, 0.1], [0.87, 0.7, -0.25]]: _crystal(on, Vector2(w * q[0], g + 2 * k), k * q[1], q[2], tint)
		"ice":
			for q: Array in [[0.05, 1.2, -0.12], [0.13, 0.75, 0.2], [0.95, 1.25, 0.12], [0.86, 0.7, -0.2]]: _crystal(on, Vector2(w * q[0], g + 2 * k), k * q[1], q[2], tint)
			_fade(on, Rect2(0, g, w, z.y - g), Color("c5ecfa", 0.55), Color("4f7ba0", 0.35)); for i in 6: var x := w * _dice(i, 101); var y := g + (z.y - g) * (0.15 + 0.6 * _dice(i, 103)); on.draw_line(Vector2(x, y), Vector2(x + 9 * k, y - 1.5 * k), Color(1, 1, 1, 0.5), 0.6 * k, true)
		"mine":
			var wood := Color("8a6140")
			for x: float in [w * 0.16, w * 0.84]: _box(on, Rect2(x - 3 * k, g * 0.16, 6 * k, g * 0.84 + 2 * k), wood, 0.6 * k); on.draw_line(Vector2(x - 1.2 * k, g * 0.24), Vector2(x - 1.2 * k, g * 0.94), wood.lightened(0.18), 0.7 * k)
			_box(on, Rect2(w * 0.08, g * 0.12, w * 0.84, 6 * k), wood.lightened(0.05), 0.6 * k); on.draw_line(Vector2(w * 0.10, g * 0.12 + 1.8 * k), Vector2(w * 0.90, g * 0.12 + 1.8 * k), wood.lightened(0.24), 0.7 * k)
			for x: float in [w * 0.28, w * 0.72]: on.draw_line(Vector2(x, g * 0.12 + 6 * k), Vector2(x, g * 0.30), INK, 0.8 * k); _glow(on, Vector2(x, g * 0.34), 15 * k, tint, 0.6); _box(on, Rect2(x - 2.4 * k, g * 0.30, 4.8 * k, 6.5 * k), Color("ffe2a0"), 0.8 * k)
			for q: Array in [[0.06, 1.0], [0.95, 1.15]]:
				for i in 3: var at := Vector2(w * q[0] + (i - 1) * 6 * k, g + 2 * k); _shape(on, PackedVector2Array([at + Vector2(-5, 0) * k * q[1], at + Vector2(-3.4, -6 - i % 2 * 3) * k * q[1], at + Vector2(1.5, -8 - i % 2 * 3) * k * q[1], at + Vector2(5, 0) * k * q[1]]), stone.darkened(0.1 * i), 0.5 * k); on.draw_circle(at + Vector2(-0.6, -4) * k * q[1], 1.2 * k, Color("ffcf5c"), true, -1, true)
		"silk":
			for s: float in [0.0, 1.0]: _web(on, Vector2(w * s, 0), minf(w * 0.40, g * 0.5), s == 0.0, Color("f2d9e6", 0.55), 0.45 * k)
			for q: Array in [[0.15, 0.40, 1.0], [0.85, 0.46, 1.1], [0.27, 0.22, 0.7]]:
				var at := Vector2(w * q[0], g * q[1]); var r: float = k * q[2]; on.draw_line(Vector2(at.x, 0), at, Color("f2d9e6", 0.7), 0.5 * k, true)
				var p := PackedVector2Array(); for i in 18: p.append(at + Vector2(cos(i * TAU / 18) * 4.4, 8 + sin(i * TAU / 18) * 8) * r)
				_shape(on, p, Color("d9b7c9"), 0.6 * k); for i in 4: on.draw_line(at + Vector2(-3.6, 3 + i * 3.4) * r, at + Vector2(3.6, 4.6 + i * 3.4) * r, Color("a57f95"), 0.6 * k, true)
			for x: float in ends: _glow(on, Vector2(x, g - 4 * k), 12 * k, tint, 0.45)
		"throne":
			for x: float in [w * 0.12, w * 0.88]:
				_box(on, Rect2(x - 5 * k, g * 0.10, 10 * k, g * 0.90), stone.darkened(0.08), 0.7 * k); for i in 3: on.draw_line(Vector2(x + (i - 1) * 2.8 * k, g * 0.16), Vector2(x + (i - 1) * 2.8 * k, g * 0.92), stone.darkened(0.38), 0.7 * k)
				for y: float in [g * 0.08, g * 0.95]: _box(on, Rect2(x - 7 * k, y, 14 * k, 5 * k), stone.lightened(0.10), 0.7 * k)
				_shape(on, PackedVector2Array([Vector2(x - 3.6 * k, g * 0.22), Vector2(x + 3.6 * k, g * 0.22), Vector2(x + 3.6 * k, g * 0.56), Vector2(x, g * 0.51), Vector2(x - 3.6 * k, g * 0.56)]), Color("a92a34"), 0.6 * k); on.draw_circle(Vector2(x, g * 0.35), 1.9 * k, Color("e9b95c"), true, -1, true)
			for x: float in [w * 0.25, w * 0.75]: _candle(on, Vector2(x, g + k), 9 * k, k)

static func _torch(on: CanvasItem, at: Vector2, k: float, tint: Color) -> void:
	_glow(on, at + Vector2(0, -3) * k, 22 * k, tint, 0.62); _shape(on, PackedVector2Array([at + Vector2(-1.8, 0) * k, at + Vector2(1.8, 0) * k, at + Vector2(0.8, 11) * k, at + Vector2(-0.8, 11) * k]), Color("7a5236"), 0.6 * k)
	for q: Array in [[4.0, Color("f2782e")], [2.6, Color("ffb648")], [1.3, Color("fff0b8")]]: var r: float = q[0] * k; on.draw_colored_polygon(PackedVector2Array([at + Vector2(-r, -r * 0.4), at + Vector2(-r * 0.55, -r * 1.5), at + Vector2(0, -r * 2.5), at + Vector2(r * 0.65, -r * 1.4), at + Vector2(r, -r * 0.4), at + Vector2(r * 0.5, r * 0.35), at + Vector2(-r * 0.5, r * 0.35)]), q[1])
static func _barrel(on: CanvasItem, m: Vector2, k: float) -> void:
	var p := PackedVector2Array([m + Vector2(-6, 0) * k, m + Vector2(-8, -7) * k, m + Vector2(-8, -12) * k, m + Vector2(-6, -19) * k, m + Vector2(6, -19) * k, m + Vector2(8, -12) * k, m + Vector2(8, -7) * k, m + Vector2(6, 0) * k])
	_shape(on, p, Color("8a5d3b"), 0.8 * k); for x: float in [-3.2, 0.0, 3.2]: on.draw_line(m + Vector2(x, -18) * k, m + Vector2(x, -1) * k, Color("6a4329"), 0.6 * k)
	for y: float in [-15.0, -4.6]: _box(on, Rect2(m + Vector2(-7.6, y) * k, Vector2(15.2, 2.2) * k), Color("565c6c"), 0.4 * k)
static func _mushroom(on: CanvasItem, m: Vector2, k: float, tint: Color) -> void:
	_glow(on, m + Vector2(0, -9) * k, 13 * k, tint, 0.55); _box(on, Rect2(m + Vector2(-1.6, -8) * k, Vector2(3.2, 8) * k), Color("e8dcc0"), 0.5 * k)
	var p := _ring(m + Vector2(0, -7) * k, 6.4 * k, PI, TAU, 12); _shape(on, p, tint.darkened(0.12), 0.7 * k); for q: Vector2 in [Vector2(-2.6, -9.4), Vector2(1.6, -11), Vector2(3.4, -8.6)]: on.draw_circle(m + q * k, 0.9 * k, tint.lightened(0.55), true, -1, true)
static func _skull(on: CanvasItem, m: Vector2, k: float, c: Color) -> void:
	on.draw_circle(m + Vector2(0, -3) * k, 6.4 * k, INK, true, -1, true); _box(on, Rect2(m + Vector2(-3.4, 0) * k, Vector2(6.8, 4.6) * k), c, 0.8 * k); on.draw_circle(m + Vector2(0, -3) * k, 5.7 * k, c, true, -1, true)
	for s: float in [-2.2, 2.2]: on.draw_circle(m + Vector2(s, -2.4) * k, 1.6 * k, INK, true, -1, true)
	for x: float in [-1.2, 1.2]: on.draw_line(m + Vector2(x, 2) * k, m + Vector2(x, 4.2) * k, INK, 0.5 * k)
static func _candle(on: CanvasItem, m: Vector2, h: float, k: float) -> void:
	_glow(on, m - Vector2(0, h + 2 * k), 11 * k, Color("ffc060"), 0.6); _box(on, Rect2(m.x - 1.5 * k, m.y - h, 3 * k, h), Color("efe3c8"), 0.5 * k); on.draw_colored_polygon(PackedVector2Array([m + Vector2(-1.1 * k, -h - 1.2 * k), m + Vector2(0, -h - 4.6 * k), m + Vector2(1.1 * k, -h - 1.2 * k), m + Vector2(0, -h)]), Color("ffd05e"))
static func _crystal(on: CanvasItem, m: Vector2, k: float, lean: float, tint: Color) -> void:
	_glow(on, m + Vector2(0, -9) * k, 15 * k, tint, 0.45)
	for q: Array in [[-4.5, 10.0, -0.28, 2.6], [4.4, 8.5, 0.32, 2.4], [0.0, 17.0, 0.0, 3.6]]:
		var d := Vector2.UP.rotated(lean + float(q[2])); var n: Vector2 = d.orthogonal() * float(q[3]) * k; var b: Vector2 = m + Vector2(q[0], 0) * k; var t: Vector2 = b + d * q[1] * k
		_shape(on, PackedVector2Array([b - n * 0.7, b.lerp(t, 0.72) - n, t, b.lerp(t, 0.72) + n, b + n * 0.7]), tint.darkened(0.18), 0.6 * k); on.draw_colored_polygon(PackedVector2Array([b, b.lerp(t, 0.72), t, b.lerp(t, 0.72) + n, b + n * 0.7]), tint.lightened(0.25))
static func _web(on: CanvasItem, at: Vector2, r: float, right: bool, c: Color, line: float) -> void:
	var ways: Array[Vector2] = []; for i in 5: var a := PI / 2.0 * i / 4.0; ways.append(Vector2(cos(a) * (1.0 if right else -1.0), sin(a)))
	for d in ways: on.draw_line(at, at + d * r, c, line, true)
	for j in range(1, 6):
		var p := PackedVector2Array(); for i in ways.size(): p.append(at + ways[i] * r * j / 5.4); if i < ways.size() - 1: p.append(at + (ways[i] + ways[i + 1]).normalized() * r * j / 5.4 * 0.86)
		on.draw_polyline(p, c, line, true)
