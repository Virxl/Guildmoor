class_name FishArt extends Control
## Every fish there is, in plain shapes with a dark edge like the animals of the town. It looks to the right and is measured in a body of 100 from nose to tail.

var fish := {}; var dark := false
func _init(f: Dictionary, z: Vector2, missing := false) -> void: fish = f; dark = missing; custom_minimum_size = z; size = z; mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(queue_redraw)
func put(missing: bool) -> void: if missing != dark: dark = missing; queue_redraw()
func _draw() -> void: paint(self, fish, size / 2.0, minf(size.x, size.y * 1.9) * 0.92, 0.0, Color("3a3234") if dark else Color.TRANSPARENT)


static var _on: CanvasItem; static var _c := Color.TRANSPARENT
static func _shape(p: Array, c: Color, edge := 2.6) -> PackedVector2Array: return _fill(Pet.Piece.smooth(p), c, edge)
static func _flat(p: Array, c: Color, edge := 0.0) -> PackedVector2Array: return _fill(Pet.Piece.plain(p), c, edge)
static func _fill(v: PackedVector2Array, c: Color, edge := 0.0) -> PackedVector2Array:
	if edge > 0.0: for q in Geometry2D.offset_polygon(v, edge, Geometry2D.JOIN_ROUND): if not Geometry2D.triangulate_polygon(q).is_empty(): _on.draw_colored_polygon(q, _c if _c.a > 0.0 else Pet.EDGE)
	if not Geometry2D.triangulate_polygon(v).is_empty(): _on.draw_colored_polygon(v, _c if _c.a > 0.0 else c)
	return v
## Only what lies on the body.
static func _mark(on_: PackedVector2Array, v: PackedVector2Array, c: Color) -> void:
	if _c.a > 0.0: return
	for q in Geometry2D.intersect_polygons(v, on_): if q.size() > 2 and not Geometry2D.triangulate_polygon(q).is_empty(): _on.draw_colored_polygon(q, c)
static func _dot(x: float, y: float, r: float, c: Color) -> void: if _c.a <= 0.0: _on.draw_circle(Vector2(x, y), r, c, true, -1.0, true)
static func _eye(x: float, y: float, r := 3.6) -> void: _dot(x, y, r + 1.4, Color("f6f1df")); _dot(x + 0.6, y, r, Pet.INK); _dot(x + 1.6, y - 1.3, r * 0.34, Color.WHITE)
static func _line(p: Array, c: Color, w: float) -> void: if _c.a <= 0.0: _on.draw_polyline(Pet.Piece.smooth_line(p), c, w, true)


## One fish at m, long from nose to tail. turned: in radians. flat colour: only its shape in that colour. An empty fish is an old boot.
static func paint(on_: CanvasItem, f: Dictionary, m: Vector2, long: float, turned := 0.0, one := Color.TRANSPARENT, wag := 0.0, flip := false) -> void:
	_on = on_; _c = one; var k := long / 104.0; on_.draw_set_transform(m, turned, Vector2(-k if flip else k, k))
	if f.is_empty(): _boot()
	else:
		var l: Array = f.look; var a := Color(l[2]); var b := Color(l[3]); var fin := Color(l[4])
		match str(l[0]):
			"eel": _eel(a, b, wag)
			"flat": _round(a, b, fin)
			"squid": _squid(a, b, fin, wag)
			"crab": _crab(a, b, fin)
			"ray": _ray(a, b, fin, wag)
			_: _fish(str(l[0]), float(l[1]) * 100.0, a, b, fin, str(l[5]), wag)
	on_.draw_set_transform(Vector2.ZERO)


static func _fish(kind: String, h: float, a: Color, b: Color, fin: Color, pattern: String, wag: float) -> void:
	var u := h * 0.5; var t := -32.0; var w := wag * 6.0; var nose := 48.0 if kind != "sword" else 34.0; var back := 6.0
	# tail, then the fins behind the body
	if kind == "cat": _shape([t + 4, -4, t - 14, -11 + w, t - 20, w, t - 14, 11 + w, t + 4, 4], fin)
	else: _shape([t + 6, -3, t - 8, -u * 0.55 - 5 + w, t - 21, -u * 0.75 - 9 + w, t - 13, w, t - 21, u * 0.75 + 9 + w, t - 8, u * 0.55 + 5 + w, t + 6, 3], fin)
	if kind == "sword": _shape([-2, -u * 0.8, 4, -u - 15, 10, -u - 17, 14, -u * 0.8], fin)
	elif kind == "long": _shape([-24, -u * 0.55, -20, -u - 6, -9, -u - 5, -4, -u * 0.80], fin)
	else: _shape([back - 16, -u * 0.62, back - 9, -u - 8, back + 6, -u - 9, back + 15, -u * 0.72], fin)
	_shape([-16, u * 0.55, -20, u + 8, -11, u + 6, -5, u * 0.7], fin)
	var body := _shape([t, 0, t + 6, -u * 0.36, -14, -u * 0.86, 6, -u, 26, -u * 0.80, 41 if kind != "sword" else 30, -u * 0.36, nose, 1, 41 if kind != "sword" else 30, u * 0.42, 24, u * 0.84, 4, u, -14, u * 0.80, t + 6, u * 0.34], a)
	_mark(body, Pet.Piece.smooth([-40, u * 0.10, 0, u * 0.24, 30, u * 0.12, 60, u * 0.2, 50, u * 1.3, 0, u * 1.4, -40, u * 0.9]), b)
	_mark(body, Pet.Piece.smooth([-34, -u * 0.5, 6, -u * 1.2, 40, -u * 0.8, 24, -u * 0.72, 4, -u * 0.80, -16, -u * 0.58]), a.lightened(0.24))
	var d := a.darkened(0.34)
	match pattern:
		"bars": for x: float in [-20.0, -8.0, 4.0, 16.0]: _mark(body, Pet.Piece.plain([x, -u * 1.2, x + 5, -u * 1.2, x + 3.4, u * 0.18, x + 1.2, u * 0.18]), d)
		"spots": for i in 15: var q := Vector2(-26.0 + 3.6 * i + 2.0 * Pal.hash1(i * 7.1), -u * (0.12 + 0.62 * fposmod(i * 0.382, 1.0))); _mark(body, Pet.Piece.oval(q.x, q.y, 1.0 + 0.9 * Pal.hash1(i * 3.7), 1.2), d)
		"line": _line([-30, 0, -8, -u * 0.12, 14, -u * 0.16, 28, -u * 0.05], d, 1.8)
		"scales": for r in 3: for i in 6: var q := Vector2(-20.0 + 7.4 * i + 3.6 * (r % 2), -u * 0.52 + r * u * 0.36); if _c.a <= 0.0: _on.draw_arc(q, 4.2, -PI * 0.42, PI * 0.42, 8, d, 1.2, true)
		"patches": _mark(body, Pet.Piece.smooth([-26, -u, -8, -u * 1.2, -4, -u * 0.2, -14, u * 0.2, -26, -u * 0.1]), fin.darkened(0.05)); _mark(body, Pet.Piece.smooth([8, -u * 1.2, 26, -u * 1.1, 30, -u * 0.3, 18, u * 0.1, 8, -u * 0.3]), fin.darkened(0.05))
		"plates": for i in 7: var x := -26.0 + i * 8.0; _mark(body, Pet.Piece.plain([x, -u * 0.3, x + 4, -u * 0.62, x + 8, -u * 0.3, x + 4, 0]), a.lightened(0.34))
	_shape([8, u * 0.22, -4, u * 0.92, -9, u * 0.80, 0, u * 0.10], fin.lightened(0.08), 1.6)
	_line([27, -u * 0.62, 23.4, 0, 27, u * 0.60], d, 1.6)
	var ex := 34.0 if kind != "sword" else 25.0
	if pattern == "blind": _line([ex - 3, -u * 0.18, ex, -u * 0.08, ex + 3, -u * 0.18], d, 1.8)
	else: _eye(ex, -u * 0.20, 3.4 if h > 18.0 else 2.6)
	match kind:
		"sword": _flat([31, -2.6, 60, -0.6, 60, 0.4, 31, 3.0], a.darkened(0.12), 1.8)
		"cat": for y: float in [2.0, 6.0]: _line([44, y, 53, y + 7, 50, y + 17], Pet.EDGE, 1.7)
		"lamp":
			_line([24, -u * 0.8, 32, -u - 13, 46, -u - 9], fin, 2.0); if _c.a <= 0.0: _on.draw_texture_rect(Pal.glow_tex(), Rect2(30, -u - 24, 34, 34), false, Color(fin, 0.75))
			_dot(47, -u - 7, 4.4, fin.lightened(0.5))
	if kind != "sword": _line([nose - 2, 2.6, nose - 8, 4.4], d, 1.7)
static func _eel(a: Color, b: Color, wag: float) -> void:
	var up := PackedVector2Array(); var low := PackedVector2Array(); var n := 26
	for i in n + 1: var x := i / float(n); var m := Vector2(-50.0 + 94.0 * x, 11.0 * sin(x * 7.4 + wag * 2.0) * (1.0 - 0.45 * x)); var r := 7.4 * pow(x, 0.45) if x < 0.94 else 5.4; up.append(m - Vector2(0, r)); low.append(m + Vector2(0, r))
	var v := up.duplicate(); v.append(low[n] + Vector2(6, -5)); low.reverse(); v.append_array(low); _fill(v, a, 2.6); var belly := PackedVector2Array(); for q in v: belly.append(q + Vector2(0, 8.0))
	_mark(v, belly, b); _eye(low[0].x - 3.0, low[0].y - 7.4, 2.4)
static func _round(a: Color, b: Color, fin: Color) -> void:
	_shape([-30, -4, -48, -13, -44, 0, -48, 13, -30, 4], fin); _shape([-38, 0, -18, -27, 8, -31, 34, -18, 48, 0, 34, 18, 8, 31, -18, 27], fin); var v := _shape([-32, 0, -16, -19, 8, -23, 30, -13, 46, 0, 30, 13, 8, 23, -16, 19], a, 0.0)
	_mark(v, Pet.Piece.smooth([-32, 6, 8, 12, 44, 4, 34, 22, 8, 32, -20, 24]), a.lightened(0.12)); for i in 11: _dot(-20.0 + 4.6 * i, -12.0 + 24.0 * Pal.hash1(i * 5.3), 1.5 + 1.4 * Pal.hash1(i * 2.1), b if i % 2 == 0 else a.darkened(0.32))
	_line([-30, 0, 0, 0, 26, 0], a.darkened(0.28), 1.5); _eye(33, -6.6, 2.9); _eye(35, 5.6, 2.9)
static func _squid(a: Color, b: Color, fin: Color, wag: float) -> void:
	for i in 5: var y := -8.0 + i * 4.0; var s := 5.0 * sin(i * 1.9 + wag * 3.0); if _c.a > 0.0: _on.draw_polyline(Pet.Piece.smooth_line([14, y, 30, y * 1.4 + s, 48 - absf(i - 2) * 4, y * 1.7 - s]), _c, 5.0, true)
	else: _line([14, y, 30, y * 1.4 + s, 48 - absf(i - 2) * 4, y * 1.7 - s], Pet.EDGE, 6.4); _line([14, y, 30, y * 1.4 + s, 48 - absf(i - 2) * 4, y * 1.7 - s], a if i % 2 == 0 else fin, 3.6)
	_shape([-52, 0, -36, -20, -20, -10, -20, 10, -36, 20], fin); var v := _shape([-50, 0, -26, -11, 4, -13, 18, -9, 22, 0, 18, 9, 4, 13, -26, 11], a); _mark(v, Pet.Piece.smooth([-50, 4, 0, 5, 24, 3, 20, 16, -10, 18]), b)
	for i in 8: _dot(-34.0 + 5.0 * i, -7.0 + 7.0 * Pal.hash1(i * 4.1), 1.5, fin.darkened(0.12))
	_eye(13, -1.6, 4.0)
static func _crab(a: Color, b: Color, fin: Color) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 3: var p := [s * 20.0, 6.0 + i * 4.0, s * (36.0 + i * 1.0), 1.0 + i * 8.0, s * (42.0 - i * 5.0), 14.0 + i * 6.0]; if _c.a > 0.0: _on.draw_polyline(Pet.Piece.plain(p), _c, 6.0)
		else: _on.draw_polyline(Pet.Piece.plain(p), Pet.EDGE, 6.6); _on.draw_polyline(Pet.Piece.plain(p), fin, 3.6)
		_shape([s * 20, 0, s * 32, -12, s * 38, -14, s * 34, -4, s * 24, 6], fin); _shape([s * 32, -12, s * 27, -26, s * 34, -34, s * 37, -25, s * 42, -35, s * 48, -22, s * 42, -11], a)
	var v := _shape([-30, 4, -24, -10, 0, -16, 24, -10, 30, 4, 20, 18, 0, 22, -20, 18], a); _mark(v, Pet.Piece.smooth([-30, 10, 0, 14, 30, 10, 20, 26, -20, 26]), b)
	for q: Array in [[-14, -13, 15], [2, -15, 21], [16, -12, 14]]: _flat([q[0] - 5, q[1] + 4, q[0] - 2, q[1] - q[2], q[0] + 4, q[1] - q[2] * 0.7, q[0] + 6, q[1] + 4], b, 1.8); if _c.a <= 0.0: _flat([q[0] + 1, q[1] + 4, q[0] - 2, q[1] - q[2], q[0] + 4, q[1] - q[2] * 0.7, q[0] + 6, q[1] + 4], a.lightened(0.3))
	for s: float in [-9.0, 9.0]: _eye(s, 0, 3.4)
	_line([-5, 9, 0, 11, 5, 9], Pet.EDGE, 1.8)
static func _ray(a: Color, b: Color, fin: Color, wag: float) -> void:
	var w := 5.0 * wag; var tail := [-22, 0, -38, 5 + w, -54, -3 - w]; if _c.a > 0.0: _on.draw_polyline(Pet.Piece.smooth_line(tail), _c, 5.0, true)
	else: _line(tail, Pet.EDGE, 6.4); _line(tail, fin, 3.4)
	var v := _shape([-24, 0, -8, -14, 2, -34 + w, 18, -20, 42, -6, 48, 0, 42, 6, 18, 20, 2, 34 - w, -8, 14], a); _mark(v, Pet.Piece.smooth([-14, 0, 6, -10, 30, -7, 44, 0, 30, 7, 6, 10]), b)
	for i in 8: _dot(-4.0 + 4.6 * i, (-1.0 if i % 2 == 0 else 1.0) * (12.0 + 5.0 * Pal.hash1(i * 3.0) - i * 0.9), 1.9, Color("5fe0e6")); 
	_eye(36, -5.4, 2.7); _eye(36, 5.4, 2.7)
static func _boot() -> void:
	var c := Color("7a5234"); _shape([-22, -38, 6, -40, 8, -4, 30, 4, 42, 14, 40, 24, -22, 26, -24, 6], c); _flat([-26, 22, 42, 20, 43, 29, -26, 31], Color("3a2a20"), 2.0); _flat([-25, -41, 9, -43, 9, -33, -25, -31], c.lightened(0.18), 2.2)
	for i in 3: _line([2, -24 + i * 10, 9, -21 + i * 10], Color("d8c69c"), 2.4)
	_line([-14, -10, -10, 0, -16, 8], c.darkened(0.3), 2.0); _shape([-34, 10, -28, -8, -23, 6, -25, 20], Color("4f7d4a"), 1.8)
