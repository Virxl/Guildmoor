class_name GuildCrest extends Control
## The banner of a clan: a cloth in its color, perhaps with a pattern, and its crest on it. GuildCrest.paint() draws one anywhere, at any size.
## The last three crests and patterns are the banner set from the shop, see GuildState.data.banner_set. With it the guild can also have lights: a string of them on its banner, and Garland over its pages.

const COLOURS: Array[int] = [0, 5, 2, 3, 8, 1, 6, 10]        # which of Pal.CLOAKS there are to choose from
var colour := 0; var crest := 0; var pattern := ""; var lights := false; var moves := false; var t := 0.0; var glow := 0.0


func _init(z: Vector2, c := 0, sign_ := 0, motion := false, cut := "") -> void: custom_minimum_size = z; colour = c; crest = sign_; pattern = cut; moves = motion; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER; set_process(motion)
func put(c: int, sign_: int, cut := "", lit := false) -> void: if c != colour or sign_ != crest or cut != pattern or lit != lights: colour = c; crest = sign_; pattern = cut; lights = lit; queue_redraw()
func shine() -> void: glow = 1.0; set_process(true)
func _process(d: float) -> void: t += d; glow = maxf(0.0, glow - d * 0.5); queue_redraw(); if not moves and glow <= 0.0: set_process(false)
func _draw() -> void:
	if glow > 0.0: draw_texture_rect(Pal.glow_tex(), Rect2(Vector2.ZERO, size).grow(size.x * 0.7), false, Color(1.0, 0.85, 0.5, glow * 0.8))
	paint(self, Rect2(Vector2.ZERO, size), colour, crest, t, pattern, lights)


static func cloth(c: int) -> Color: var x := Pal.CLOAKS[clampi(c, 0, Pal.CLOAKS.size() - 1)]; return Color.from_hsv(x.h, minf(1.0, x.s * 1.22), minf(1.0, x.v * 1.08))
static func paint(on: CanvasItem, r: Rect2, c: int, sign_: int, time := 0.0, cut := "", lit := false) -> void:
	var w := r.size.x; var rod := maxf(2.0, w * 0.045); var top := r.position.y + rod * 1.4; var a := r.position.x + w * 0.09; var b := r.end.x - w * 0.09; var notch := w * 0.20; var foot := r.end.y - 1.0; var n := 24 if w > 90.0 else 12; var col := cloth(c); var up := PackedVector2Array(); var low := PackedVector2Array(); var light: Array[Color] = []
	for i in n + 1:        # the cloth hangs in soft folds
		var u := i / float(n); var fold := sin(u * TAU * 1.5 + 0.7 + time * 0.9); up.append(Vector2(lerpf(a, b, u), top)); low.append(Vector2(lerpf(a, b, u), foot - notch * (1.0 - absf(u * 2.0 - 1.0)) + sin(u * 4.0 + time * 1.3) * w * 0.006)); light.append(col.lightened(0.10 + 0.10 * fold) if fold > 0.0 else col.darkened(-0.16 * fold))
	for i in n: on.draw_polygon(PackedVector2Array([up[i], up[i + 1], low[i + 1], low[i]]), PackedColorArray([light[i].darkened(0.10), light[i + 1].darkened(0.10), light[i + 1], light[i]]))
	var mid := Vector2((a + b) / 2.0, top + (foot - notch - top) * 0.50)
	if cut in SEWN: var all := up.duplicate(); var back := low.duplicate(); back.reverse(); all.append_array(back); _sewn(on, cut, all, col, mid, w, top, foot, notch)
	elif cut != "":        # a second tone on the cloth
		var rows := 6 if cut == "checks" else 1
		for i in n:
			var u := (i + 0.5) / n; for q in rows:
				if not (u > 0.5 if cut == "split" else int(u * 6.0) % 2 == 1 if cut == "stripes" else (int(u * 4.0) + q) % 2 == 1): continue
				var y0 := q / float(rows); var y1 := (q + 1) / float(rows); var tone := light[i].darkened(0.46); on.draw_colored_polygon(PackedVector2Array([up[i].lerp(low[i], y0), up[i + 1].lerp(low[i + 1], y0), up[i + 1].lerp(low[i + 1], y1), up[i].lerp(low[i], y1)]), tone)
	var line := maxf(1.2, w * 0.022); var gold := Color("e2bd72"); var edge := PackedVector2Array([up[0]]); edge.append_array(low); edge.append(up[n]); on.draw_polyline(edge, gold, line, true)
	if w > 40.0:        # a second fine line inside
		var inner := PackedVector2Array(); var m := w * 0.055; inner.append(Vector2(a + m, top + m)); inner.append(Vector2(a + m, foot - m * 1.55)); inner.append(Vector2((a + b) / 2.0, foot - notch - m * 1.05)); inner.append(Vector2(b - m, foot - m * 1.55)); inner.append(Vector2(b - m, top + m)); inner.append(inner[0]); on.draw_polyline(inner, Color(gold, 0.45), maxf(1.0, line * 0.5), true)
	on.draw_line(Vector2(r.position.x + rod, top), Vector2(r.end.x - rod, top), Color("6b4a2c"), rod * 1.5, true); on.draw_line(Vector2(r.position.x + rod, top - rod * 0.3), Vector2(r.end.x - rod, top - rod * 0.3), Color("a87a50"), rod * 0.5, true); for x: float in [r.position.x + rod, r.end.x - rod]: on.draw_circle(Vector2(x, top), rod * 1.15, gold, true, -1, true)
	var k := w * 0.56 / 32.0; sign_on(on, sign_, mid + Vector2(0, 1.6) * k, k, Color(0.02, 0.03, 0.09, 0.45)); sign_on(on, sign_, mid, k, Color("fbeecb"))
	if lit: bulbs(on, Vector2(a, top + rod * 0.5), Vector2(b, top + rod * 0.5), w * 0.11, 2, 7 if w > 60.0 else 4, maxf(1.3, w * 0.017), time)


## A crest alone, in a box 32 wide and 32 high.
static func sign_on(on: CanvasItem, n: int, m: Vector2, k: float, c: Color) -> void:
	var all: Array = GuildState.data.crests; var kind: String = all[clampi(n, 0, all.size() - 1)]
	match kind:
		"star": on.draw_colored_polygon(Kit.star(m + Vector2(0, 1) * k, 15.0 * k, 0.44), c)
		"crown":
			var v := PackedVector2Array(); for q: Array in [[-13, -7], [-6.6, 0.4], [0, -11], [6.6, 0.4], [13, -7], [10.6, 7], [-10.6, 7]]: v.append(m + Vector2(q[0], q[1]) * k)
			on.draw_colored_polygon(v, c); for q: Array in [[-13, -8.4], [0, -12.4], [13, -8.4]]: on.draw_circle(m + Vector2(q[0], q[1]) * k, 2.3 * k, c, true, -1, true)
			on.draw_rect(Rect2(m + Vector2(-10.6, 8.8) * k, Vector2(21.2, 3.4) * k), c)
		"stag", "eagle", "dragon": _figure(on, kind, m, k, c)
		_: Kit.emblem(on, kind, m, k, c)


# ---- the crests of the banner set. Each is one outline and a few marks on it, in the same box of 32. "fill" is a shape, "limb" a line with a width at both ends, "dot" a round one. both: also mirrored

const FIGURES := {
	stag = {body = [
		["fill", true, "0 -2.6 L 2.0 -2.8 L 3.6 -1.4 Q 7.6 -4.8 11.8 -2.8 Q 9.8 2.0 5.0 2.0 Q 4.8 4.6 3.4 7.2 L 2.9 10.0 Q 3.4 14.4 0 14.8 L -0.6 14.0 L -0.6 -2.0"],
		["limb", true, "2.2 -1.2 C 2.6 -6.0 9.8 -4.4 10.6 -9.4 Q 11.0 -12.4 8.8 -15.6", 2.6, 0.3], ["limb", true, "4.0 -4.4 Q 5.4 -7.2 3.4 -11.4", 2.1, 0.2], ["limb", true, "8.8 -6.3 Q 12.8 -6.0 15.2 -10.2", 2.1, 0.2], ["limb", true, "6.8 -5.3 Q 8.2 -8.4 6.6 -13.0", 2.1, 0.2]],
		marks = [["fill", true, "1.7 2.4 Q 3.2 1.4 4.2 3.0 Q 2.8 4.8 1.7 2.4"], ["fill", false, "-2.0 10.2 Q 0 10.6 2.0 10.2 Q 1.6 12.2 0 12.9 Q -1.6 12.2 -2.0 10.2"], ["fill", true, "5.4 -0.5 Q 7.8 -2.8 9.8 -2.0 Q 8.2 0.5 5.4 0.6"]],
		fine = [["limb", true, "1.0 -0.6 Q 2.0 4.0 1.5 8.2", 0.9, 0.3]]},
	eagle = {body = [
		["fill", true, "0 -5.4 L 2.4 -3.6 Q 5.0 -3.4 6.8 -8.2 Q 8.6 -13.8 14.6 -14.0 Q 12.8 -12.0 13.4 -9.8 L 15.6 -4.4 Q 14.0 -5.4 12.6 -7.0 L 14.4 0.4 Q 12.4 -1.2 11.0 -3.4 L 12.0 4.0 Q 9.8 2.0 8.7 -0.6 L 8.8 6.2 Q 6.8 4.0 6.0 1.2 L 5.2 5.6 Q 3.8 4.8 3.4 3.4 Q 3.0 6.2 1.6 7.8 L 6.0 13.0 L 3.2 12.4 L 2.8 14.8 L 1.3 13.2 L 0 15.8 L -0.6 14.6 L -0.6 -5.0"],
		["fill", false, "-2.4 -4.0 Q -1.5 -6.0 -1.9 -7.6 Q -3.4 -8.2 -4.6 -7.8 Q -5.5 -7.4 -5.5 -5.8 Q -7.4 -7.4 -6.6 -9.2 Q -5.8 -10.8 -3.6 -11.0 Q -2.0 -14.2 0.8 -13.0 L 3.6 -13.6 L 2.8 -11.8 L 4.6 -10.6 L 3.0 -9.6 L 4.2 -7.4 L 2.6 -7.4 Q 2.4 -6.0 3.0 -4.0"],
		["limb", true, "2.0 5.8 L 5.6 8.6", 1.9, 1.3], ["limb", true, "5.4 8.4 Q 7.8 7.0 9.4 8.8", 1.4, 0.2], ["limb", true, "5.2 8.2 Q 8.0 8.8 8.0 11.4", 1.4, 0.2], ["limb", true, "5.2 8.2 Q 6.2 9.8 5.0 11.8", 1.4, 0.2]],
		marks = [["dot", false, "-2.0 -10.2", 0.75]],
		fine = [["limb", true, "10.6 -11.0 Q 11.2 -9.0 12.6 -7.0", 0.3, 0.8], ["limb", true, "8.9 -9.0 Q 9.4 -6.0 11.0 -3.4", 0.3, 0.8], ["limb", true, "7.2 -6.2 Q 7.4 -3.0 8.7 -0.6", 0.3, 0.8], ["limb", true, "5.4 -3.4 Q 5.0 -1.0 6.0 1.2", 0.3, 0.8], ["fill", false, "-1.6 -0.2 L 0 -1.9 L 1.6 -0.2 L 0 -1.0"], ["fill", false, "-1.6 2.6 L 0 0.9 L 1.6 2.6 L 0 1.8"], ["fill", false, "-1.5 5.4 L 0 3.7 L 1.5 5.4 L 0 4.6"], ["limb", true, "0.9 9.6 L 1.3 13.2", 0.3, 0.7]]},
	dragon = {body = [
		["fill", false, "-9.4 15.0 L -9.6 11.0 L -12.6 11.6 L -9.6 7.6 L -12.4 7.0 L -8.6 4.0 L -10.6 2.2 L -6.6 1.0 Q -9.6 -1.8 -15.0 -1.6 Q -11.0 -4.6 -7.0 -3.4 Q -9.2 -8.8 -15.0 -11.8 Q -7.0 -12.2 -2.6 -8.0 Q 0.6 -9.8 3.8 -7.8 L 5.6 -10.4 L 6.8 -6.6 Q 9.2 -6.4 11.0 -5.0 L 13.2 -6.8 L 14.2 -3.2 Q 15.2 -0.6 13.2 0.4 L 12.2 2.8 L 10.8 0.7 L 8.6 3.4 L 7.4 1.0 Q 4.6 0.8 3.8 2.2 Q 6.0 4.8 9.4 4.3 L 10.6 2.4 L 11.6 4.1 L 13.8 3.4 Q 13.4 7.4 9.0 7.8 L 7.4 10.4 L 6.2 7.8 Q 4.0 7.8 2.4 6.8 Q 1.6 9.6 5.6 13.2 L 2.0 12.4 L 1.2 15.4 L -2.2 12.6 L -4.6 15.6 L -6.6 12.6"]],
		marks = [["fill", false, "0.4 -4.4 Q 3.6 -6.0 6.4 -3.0 Q 3.0 -1.8 0.4 -4.4"]],
		fine = [["dot", false, "12.2 -2.6", 0.75], ["limb", false, "-6.6 -7.4 Q -4.6 -5.4 -3.8 -2.8", 0.3, 1.0], ["limb", false, "-3.6 1.0 Q -0.6 1.4 0.4 4.4", 0.3, 0.9], ["limb", false, "-7.0 8.6 Q -3.4 8.8 -0.8 7.0", 0.3, 0.9], ["limb", false, "-7.4 11.8 Q -3.4 12.2 -0.2 10.4", 0.3, 0.9], ["limb", false, "-6.2 5.4 Q -3.4 5.4 -1.2 3.8", 0.3, 0.9]]},
}
static var _shapes := {}             # what has been worked out once: "stag": {body, marks, fine}, each a list of outlines

## Numbers in pairs. L: straight on to each point, Q: a bend round one point, C: round two.
static func _bend(s: String) -> PackedVector2Array:
	var out := PackedVector2Array(); var how := "L"; var x: Array[float] = []; var p := Vector2.ZERO
	for q in s.split(" "):
		if q in ["L", "Q", "C"]: how = q; continue
		x.append(float(q)); if x.size() < {"L": 2, "Q": 4, "C": 6}[how]: continue
		var to := Vector2(x[-2], x[-1]); var a := Vector2(x[0], x[1]); var b := Vector2(x[2], x[3]) if how == "C" else a
		if how == "L": out.append(to)
		elif how == "Q": for i in range(1, 8): var u := i / 7.0; out.append(p.lerp(a, u).lerp(a.lerp(to, u), u))
		else: for i in range(1, 11): out.append(p.bezier_interpolate(a, b, to, i / 10.0))
		p = to; x.clear()
	return out
static func _outline(q: Array) -> PackedVector2Array:
	if q[0] == "fill": return _bend(q[2])
	if q[0] == "dot":
		var m := _bend(q[2])[0]; var o := PackedVector2Array(); for i in 14: o.append(m + Vector2.from_angle(i * TAU / 14.0) * float(q[3]))
		return o
	var v := _bend(q[2]); var one := PackedVector2Array(); var two := PackedVector2Array(); var n := v.size()
	for i in n: var side := (v[mini(n - 1, i + 1)] - v[maxi(0, i - 1)]).normalized().orthogonal() * lerpf(q[3], q[4], i / float(n - 1)) / 2.0; one.append(v[i] + side); two.append(v[i] - side)
	two.reverse(); one.append_array(two); return one
## All of it as outlines, and what touches is put together to one, so that a shadow of it is the same everywhere.
static func _shape(kind: String) -> Dictionary:
	if _shapes.has(kind): return _shapes[kind]
	var out := {}
	for part: String in FIGURES[kind]:
		var all: Array[PackedVector2Array] = []; for q: Array in FIGURES[kind][part]:
			for m in ([1.0, -1.0] if q[1] else [1.0]):
				var o := _outline(q); if m < 0.0: for i in o.size(): o[i].x = -o[i].x
				if Geometry2D.is_polygon_clockwise(o): o.reverse()
				if part == "body": for i in range(all.size() - 1, -1, -1): var one := Geometry2D.merge_polygons(all[i], o); if one.size() == 1: o = one[0]; all.remove_at(i)
				all.append(o)
		out[part] = all
	_shapes[kind] = out; return out
static func _figure(on: CanvasItem, kind: String, m: Vector2, k: float, c: Color) -> void:
	var s := _shape(kind); var to := Transform2D(0.0, Vector2(k, k), 0.0, m); for o: PackedVector2Array in s.body: _solid(on, to * o, c)
	if c.a < 1.0: return        # a shadow
	var dark := c.darkened(0.55); for part: String in ["marks", "fine"]: if k > (0.45 if part == "marks" else 0.8): for o: PackedVector2Array in s[part]: _solid(on, to * o, dark)
## Filled, with a soft edge if it is not see-through.
static func _solid(on: CanvasItem, v: PackedVector2Array, c: Color) -> void: on.draw_colored_polygon(v, c); if c.a >= 1.0: v.append(v[0]); on.draw_polyline(v, c, 0.7 if v[0].distance_to(v[v.size() / 2]) > 16.0 else 0.35, true)


# ---- the patterns of the banner set. They are laid over the cloth, half see-through, so that its folds stay

const SEWN: Array[String] = ["rays", "scales", "chevrons"]
static func _sewn(on: CanvasItem, cut: String, area: PackedVector2Array, col: Color, mid: Vector2, w: float, top: float, foot: float, notch: float) -> void:
	var dark := Color(col.darkened(0.78), 0.52); var gold := Color(Color("f0cf86"), 0.62); var fine := maxf(0.9, w * 0.0085); var big := w > 44.0; var left := mid.x - w * 0.41; var right := mid.x + w * 0.41
	match cut:
		"rays":        # a sun behind the crest
			var n := 16 if big else 12; var far := (foot - top) * 1.1
			for i in n:
				var at := (i + 0.5) * TAU / n; var half := TAU / n * 0.25; _piece(on, PackedVector2Array([mid, mid + Vector2.from_angle(at - half) * far, mid + Vector2.from_angle(at + half) * far]), area, dark)
				if big: for s: float in [-1.0, 1.0]: _thread(on, PackedVector2Array([mid, mid + Vector2.from_angle(at + half * s) * far]), area, gold, fine)
			on.draw_circle(mid, w * 0.335, col.darkened(0.30), true, -1, true); on.draw_circle(mid, w * 0.335, Color("e2bd72"), false, maxf(1.0, w * 0.014), true)
			if big: on.draw_circle(mid, w * 0.312, Color(gold, 0.45), false, fine, true); for i in n * 2: on.draw_circle(mid + Vector2.from_angle(i * TAU / (n * 2)) * w * 0.365, w * 0.0085, Color("e2bd72"), true, -1, true)
		"scales":        # rows of round scales, each darker at the top where the next one lies over it
			var s := w * 0.82 / (4.0 if big else 3.0); var rows := ceili((foot - top) / (s * 0.5)) + 1
			for q in rows:
				var y := top + s * 0.5 * q; var x := left + (0.0 if q % 2 else s * 0.5)
				while x < right + s * 0.4:
					var o := PackedVector2Array(); for i in 9: o.append(Vector2(x, y) + Vector2.from_angle(PI - i * PI / 8.0) * s * 0.5)
					var rim := o.duplicate(); for i in range(1, 5): o.append(Vector2(x + s * 0.5, y - s * 0.5) + Vector2.from_angle(PI / 2.0 + i * PI / 8.0) * s * 0.5)
					for i in range(1, 4): o.append(Vector2(x - s * 0.5, y - s * 0.5) + Vector2.from_angle(i * PI / 8.0) * s * 0.5)
					_piece(on, o, area, Color(dark, 0.72), y - s * 0.5, s); _thread(on, rim, area, Color(gold, 0.62 if big else 0.34), fine * 1.15); x += s
			_calm(on, mid, w, col)
		"chevrons":        # as steep as the cut at the foot
			var step := w * 0.30; var y := foot - notch - step * 0.92; var at := foot
			while at > top - step:
				at = y; var o := PackedVector2Array([Vector2(left, at + notch), Vector2(mid.x, at), Vector2(right, at + notch), Vector2(right, at + notch + step * 0.5), Vector2(mid.x, at + step * 0.5), Vector2(left, at + notch + step * 0.5)]); _piece(on, o, area, dark)
				if big: _thread(on, o.slice(0, 3), area, gold, fine * 1.3); _thread(on, o.slice(3, 6), area, gold, fine * 1.3)
				y -= step
			_calm(on, mid, w, col)
## Quiet cloth behind the crest.
static func _calm(on: CanvasItem, m: Vector2, w: float, col: Color) -> void: on.draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2.ONE * w * 0.52, Vector2.ONE * w * 1.04), false, Color(col.darkened(0.55), 0.80))
## What of a shape lies on the cloth. With high it gets lighter from y0 down.
static func _piece(on: CanvasItem, v: PackedVector2Array, area: PackedVector2Array, c: Color, y0 := 0.0, high := 0.0) -> void:
	for o in Geometry2D.intersect_polygons(v, area):
		if o.size() < 3 or Geometry2D.triangulate_polygon(o).is_empty(): continue
		if high <= 0.0: on.draw_colored_polygon(o, c); continue
		var all := PackedColorArray(); for p in o: all.append(Color(c, c.a * clampf(1.0 - (p.y - y0) / high, 0.0, 1.0)))
		on.draw_polygon(o, all)
static func _thread(on: CanvasItem, v: PackedVector2Array, area: PackedVector2Array, c: Color, wide: float) -> void: for o in Geometry2D.intersect_polyline_with_polygon(v, area): if o.size() > 1: on.draw_polyline(o, c, wide, true)


# ---- lights

const WARM: Array[Color] = [Color("ffd27a"), Color("ffb95e"), Color("ffe6a8")]
## A string that hangs in so many bows from p to q, with bulbs on each.
static func bulbs(on: CanvasItem, p: Vector2, q: Vector2, sag: float, bows: int, each: int, r: float, time := 0.0) -> void:
	for b in bows:
		var from := p.lerp(q, b / float(bows)); var to := p.lerp(q, (b + 1) / float(bows)); var line := PackedVector2Array(); for i in 13: var u := i / 12.0; line.append(from.lerp(to, u) + Vector2(0, sag * 4.0 * u * (1.0 - u)))
		on.draw_polyline(line, Color("2a2320"), maxf(1.0, r * 0.45), true)
		for i in each:
			var u := (i + 0.5) / each; var m := from.lerp(to, u) + Vector2(0, sag * 4.0 * u * (1.0 - u) + r * 0.9); var c: Color = WARM[(b * each + i) % 3]; var on_ := 0.80 + 0.20 * sin(time * 2.1 + (b * each + i) * 2.4)
			on.draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2.ONE * r * 4.6, Vector2.ONE * r * 9.2), false, Color(1.0, 0.72, 0.36, 0.60 * on_)); on.draw_circle(m, r, c.darkened(0.16 * (1.0 - on_)), true, -1, true); if r > 1.6: on.draw_circle(m - Vector2(r, r) * 0.28, r * 0.38, Color(1, 1, 0.94, 0.9), true, -1, true)


## A string of lights along the upper edge of something. It takes no clicks and no room.
class Garland extends Control:
	var t := 0.0; var step := 0.0; var r := 3.0; var out := 0.0        # out: how far the edge is outside, if what it is in has a margin
	func _init(size_ := 3.0, margin := 0.0) -> void: r = size_; out = margin; mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_TOP_WIDE); set_process(Kit.motion)
	func _process(d: float) -> void: t += d; step += d; if step > 0.1 and is_visible_in_tree(): step = 0.0; queue_redraw()        # ten times a second is enough for them
	func _draw() -> void: var bows := maxi(2, roundi(size.x / (r * 44.0))); GuildCrest.bulbs(self, Vector2(2.0 - out, 1.0 - out), Vector2(size.x - 2.0 + out, 1.0 - out), r * 3.6, bows, 5, r, t)


# ---- the banner set, for whoever bought it

## Beside the banner on the page Edit, and in the shop: whether the set can be given to this guild now, and the button for it. It says what that means before anything happens.
class Gift extends BoxContainer:
	signal given
	var of: Guild; var ask: Callable; var says: Label; var row: HBoxContainer; var sure := false
	## ask_ sends the request: main.gd does, and saves.
	func _init(guild: Guild, ask_: Callable) -> void:
		of = guild; ask = ask_; vertical = Phone.tall_; add_theme_constant_override("separation", 10); mouse_filter = MOUSE_FILTER_PASS; says = Kit.wrap("", 14, Pal.CREAM); says.size_flags_horizontal = SIZE_EXPAND_FILL; says.size_flags_vertical = SIZE_SHRINK_CENTER; add_child(says); row = Kit.row(8); row.size_flags_vertical = SIZE_SHRINK_CENTER; add_child(row); show_()
	static func at(guild: Guild) -> Array: return Store.shop().gift(guild.link, guild.now()) if guild else ["none", 0.0]
	## Whether it would be of any use to this player: they are in a guild whose server knows the set, and the guild does not have it.
	static func useful(guild: Guild) -> bool: return guild != null and guild.has() and guild.link.can("banner_set")
	static func day(t: float) -> String: var d := Time.get_date_dict_from_unix_time(int(ceilf(t / 86400.0) * 86400.0)); return "%s %d, %d" % [GuildState.data.ui.months[d.month - 1], d.day, d.year]
	func show_() -> void:
		var x := Gift.at(of); for c in row.get_children(): row.remove_child(c); c.queue_free()
		visible = x[0] != "none"; row.visible = x[0] == "give"; if x[0] != "give": sure = false
		if x[0] == "none": return
		says.text = Store.word("gift_sure") % [of.state().name, Gift.day(of.now() + Store.PLACE)] if sure else Store.word("gift_" + x[0]) % Gift.day(x[1]) if x[0] == "wait" else Store.word("gift_" + x[0]); says.add_theme_color_override("font_color", Pal.CREAM if x[0] == "give" else Pal.MUTED)
		if x[0] != "give": return
		if sure: _button(str(GuildState.data.ui.cancel), "soft", func() -> void: sure = false; show_())
		_button(Store.word("gift_yes" if sure else "gift_go"), "go" if sure else "soft", _go).set_meta("gift", sure)
	func _button(word: String, kind: String, act: Callable) -> Button: var b := Kit.button(word, kind, 15); b.custom_minimum_size.y = Phone.tall(40.0, 48.0); b.pressed.connect(act); row.add_child(b); return b
	func _go() -> void:
		if not sure: sure = true; show_(); return
		sure = false; ask.call(); if of.has() and of.state().get("banner_set") == true: given.emit()
		show_()
