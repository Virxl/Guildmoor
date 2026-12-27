class_name Sewn
## What is sewn on a cloak: a look and nothing more. look.trim says which one, 0 is the plain cloak, which is drawn by world/outfit.gd and folk.gd alone.
## Every one lies on the cape behind the back and on what the class wears of its cloak in front: a ranger the cloth over the shoulder, a mage the robe, a knight the tabard.
## The cloth keeps the colour of the cloak you have chosen. All of it is drawn once, in one mesh.

const GOLD := 1; const STRIPES := 2; const STARS := 3; const CHECKS := 4; const FUR := 5; const LANTERN := 6; const LEAVES := 7; const MOON := 8; const FLAMES := 9
const MOST := 9
const CREAM := Color("fff1d2")
## The border of each: its colour, and the light on it.
const EDGES: Array = [[], [Color("e2a732"), Color("ffe794")], [Color("fff1d2"), Color("ffffff")], [Color("e2b04a"), Color("ffe9a6")], [Color("fff1d2"), Color("ffffff")], [Color("f4efe6"), Color("ffffff")], [Color("d9812f"), Color("ffc873")], [Color("6f9a3f"), Color("b4d56e")], [Color("b9c6e8"), Color("f4f7ff")], [Color("e0592a"), Color("ffb54a")]]


## Which one somebody wears. A look can come from another player's game, so nothing in it is taken for granted.
static func of(look: Dictionary) -> int: var n: Variant = look.get("trim", 0); return clampi(int(n), 0, MOST) if n is int or n is float else 0
static func edge(n: int) -> Color: return EDGES[n][0]
## Night blue behind a moon, dark red behind flames: the rest keeps the colour of the cloak.
static func cloth(n: int, c: Color) -> Color:
	match n:
		LANTERN: return c.lerp(Color("1b2244"), 0.58)
		MOON: return c.lerp(Color("1c2358"), 0.76)
		FLAMES: return c.lerp(Color("33121a"), 0.62)
		LEAVES: return c.lerp(Color("4a2f22"), 0.18)
	return c
static func star(m: Vector2, r: float, turn := 0.0) -> PackedVector2Array:
	var v := PackedVector2Array(); for i in 10: v.append(m + Vector2.from_angle(-PI / 2 + turn + i * PI / 5) * (r if i % 2 == 0 else r * 0.45))
	return v


## The cloth `area` with its pattern. q is the frame the pattern hangs in: upper left, upper right, lower right, lower left; it leans and widens as the cloth does.
static func sew(p: Person.Part, n: int, area: PackedVector2Array, q: Array[Vector2], c: Color, near := true) -> void:
	var on := func(u: float, v: float) -> Vector2: return q[0].lerp(q[1], u).lerp(q[3].lerp(q[2], u), v)
	var put := func(v: PackedVector2Array, col: Color) -> void: for r: PackedVector2Array in Geometry2D.intersect_polygons(v, area): if r.size() > 2 and not Geometry2D.triangulate_polygon(r).is_empty(): p.flat_(r, col)
	var cell := func(a: float, b: float, d: float, e: float, col: Color) -> void: put.call(PackedVector2Array([on.call(a, d), on.call(b, d), on.call(b, e), on.call(a, e)]), col)
	var w := (q[0].distance_to(q[1]) + q[3].distance_to(q[2])) * 0.5; var h := q[0].distance_to(q[3]); var base := cloth(n, c) if near else cloth(n, c).darkened(0.12); p.flat_(area, base)
	match n:
		STRIPES:
			var k := maxi(3, roundi(w / 2.5)) | 1; for i in range(1, k, 2): cell.call(float(i) / k, float(i + 1) / k, -0.1, 1.2, base.lerp(CREAM, 0.82))
		CHECKS:
			var k := maxi(2, roundi(w / 2.5)); var r := maxi(2, roundi(h / 2.5)); for i in k: for j in r: if (i + j) % 2 == 0: cell.call(float(i) / k, float(i + 1) / k, float(j) / r, float(j + 1) / r + (0.2 if j == r - 1 else 0.0), base.lerp(CREAM, 0.78))
		STARS:
			var k := maxi(1, roundi(w / 4.6)); var r := maxi(2, roundi(h / 3.9)); for j in r: for i in k + j % 2: put.call(star(on.call((i + (0.5 if j % 2 == 0 else 0.0)) / k, (j + 0.45) / r), 1.55 if (i + j) % 2 == 0 else 1.1, 0.25 * (i - j)), Color("ffe08a") if (i + j) % 2 == 0 else CREAM)
		GOLD: for i in maxi(2, roundi(h / 3.4)): for x: float in [0.28, 0.72]: put.call(diamond(on.call(x + (0.22 if i % 2 else 0.0), (i + 0.7) / maxf(2.0, h / 3.4)), 0.62), Color("f0c55a"))
		LANTERN:
			var r := maxi(1, roundi(h / 5.6)); var k := maxi(1, roundi(w / 4.4))
			for j in r:
				var v := (j + 0.32) / r; var rope := PackedVector2Array(); for i in 9: rope.append(on.call(i / 8.0, v + 0.10 * sin(i * PI / 8.0 * k) ** 2 - 0.05))
				for i in 8: put.call(PackedVector2Array([rope[i], rope[i + 1], rope[i + 1] + Vector2(0, 0.4), rope[i] + Vector2(0, 0.4)]), Color("8d6a45"))
				for i in k: var m: Vector2 = on.call((i + 0.5) / k, v + 0.05) + Vector2(0, 1.5); put.call(blob(m, Vector2(2.3, 2.4)), Color(1.0, 0.62, 0.22, 0.30)); put.call(blob(m, Vector2(1.15, 1.5)), Color("ef7f2e")); put.call(blob(m, Vector2(0.55, 1.0)), Color("ffe9a0")); put.call(PackedVector2Array([m + Vector2(-0.8, -1.7), m + Vector2(0.8, -1.7), m + Vector2(0.8, -1.2), m + Vector2(-0.8, -1.2)]), Color("5a3520"))
		LEAVES:
			var k := maxi(1, roundi(w / 3.9)); var r := maxi(2, roundi(h / 3.3)); for j in r: for i in k + j % 2: var a := Pal.hash1(i * 3.1 + j * 7.7) * TAU; put.call(leaf(on.call((i + (0.5 if j % 2 == 0 else 0.0) + 0.16 * sin(a * 3.0)) / k, (j + 0.5) / r), 1.95, a), [Color("f08a2c"), Color("ffc843"), Color("d9482f"), Color("9dbb45")][(i * 2 + j) % 4])
		MOON:
			var m: Vector2 = on.call(0.42, 0.58) if near else on.call(0.23, 0.66); var r := clampf(minf(w * 0.27, h * 0.24), 1.3, 3.4 if near else 2.5); for i in 11: var s: Vector2 = on.call(Pal.hash1(i * 5.3 + 1.0), 0.06 + i / 11.0 * 0.92); if s.distance_to(m) > r * 1.5: put.call(star(s, 1.0) if i % 3 == 0 else diamond(s, 0.5), Color("ffffff") if i % 2 == 0 else Color("aebdf0"))
			put.call(blob(m, Vector2(r, r) * 1.55), Color(0.72, 0.80, 1.0, 0.16)); put.call(moon(m, r), Color("fff3c4"))
		FLAMES:
			var k := maxi(3, roundi(w / 2.7)); for z in 3:
				for i in k: var u := (i + 0.5) / k; var top := [0.34, 0.54, 0.74][z] as float + 0.17 * Pal.hash1(i * 4.7 + z); var half := [0.62, 0.44, 0.27][z] as float / k; var way := 0.5 / k * (1.0 if i % 2 == 0 else -1.0); put.call(PackedVector2Array([on.call(u - half, 1.15), on.call(u - half, 0.84 + 0.04 * z), on.call(u - half * 0.5 + way * 0.2, (top + 0.86) * 0.5), on.call(u + way * 0.6, top), on.call(u + half * 0.55, (top + 0.90) * 0.5), on.call(u + half, 0.84 + 0.04 * z), on.call(u + half, 1.15)]), [Color("d8431f"), Color("ff8f2a"), Color("ffdd62")][z])
	# folds, the light from the left and the shade at the right, over the pattern
	cell.call(-0.1, 0.17, -0.1, 1.2, Color(1.0, 0.98, 0.88, 0.20 if n in [STRIPES, CHECKS] else 0.13)); cell.call(0.74, 1.1, -0.1, 1.2, Color(0.06, 0.03, 0.16, 0.20)); if w > 6.0: for u: float in [0.38, 0.66]: cell.call(u, u + 0.055, 0.22, 1.2, Color(0.06, 0.03, 0.16, 0.17))


static func diamond(m: Vector2, r: float) -> PackedVector2Array: return PackedVector2Array([m + Vector2(0, -r * 1.3), m + Vector2(r, 0), m + Vector2(0, r * 1.3), m + Vector2(-r, 0)])
static func blob(m: Vector2, r: Vector2) -> PackedVector2Array:
	var v := PackedVector2Array(); for i in 14: v.append(m + Vector2.from_angle(i * TAU / 14) * r)
	return v
static func leaf(m: Vector2, r: float, a: float) -> PackedVector2Array:
	var t := Transform2D(a, m); var v := PackedVector2Array(); for q: Vector2 in [Vector2(0, -1), Vector2(0.42, -0.42), Vector2(0.46, 0.14), Vector2(0.12, 0.62), Vector2(0.08, 1.05), Vector2(-0.08, 1.05), Vector2(-0.12, 0.62), Vector2(-0.46, 0.14), Vector2(-0.42, -0.42)]: v.append(t * (q * r))
	return v
static func moon(m: Vector2, r: float) -> PackedVector2Array: return Geometry2D.clip_polygons(blob(m, Vector2(r, r)), blob(m + Vector2(0.52, -0.30) * r, Vector2(r, r) * 0.82))[0]


## The border along these points.
static func hem(p: Person.Part, n: int, line: PackedVector2Array, z := 1.0) -> void:
	if n == FUR: fur(p, line, 1.45 * z); return
	var wide := (2.1 if n == GOLD else 1.2) * z; p.band_(line, Outfit.EDGE, wide + 0.7, false); p.band_(line, EDGES[n][0], wide, false)
	var lit := line.duplicate(); for i in lit.size(): lit[i] += Vector2(-0.12, -0.22) * wide
	p.band_(lit, EDGES[n][1], wide * 0.36, false)
## White fur in soft tufts, with a dark tip here and there.
static func fur(p: Person.Part, line: PackedVector2Array, r: float) -> void:
	var at := PackedVector2Array(); for i in line.size() - 1: var long := line[i].distance_to(line[i + 1]); var k := maxi(1, roundi(long / (r * 1.12))); for j in k: at.append(line[i].lerp(line[i + 1], float(j) / k))
	at.append(line[-1]); for m in at: p.dot(m.x, m.y, r + 0.5, Outfit.EDGE)
	for i in at.size(): p.dot(at[i].x, at[i].y, r, Color("dcd3cb"))
	for i in at.size(): p.dot(at[i].x - r * 0.16, at[i].y - r * 0.24, r * 0.76, Color("fffaf2")); if i % 3 == 1: p.poly([at[i].x - 0.3, at[i].y - 0.1, at[i].x + 0.3, at[i].y - 0.1, at[i].x, at[i].y + r * 0.8], Color("4a3f48"))


## The cape with a trim: a little fuller than the plain one, so that it is seen, and every class has one. Its place is 0, 0 at the neck.
static func cape(p: Person.Part, n: int, w: float, y: float) -> void:
	var own := p.ink == null; if own: p.begin()
	var line := PackedVector2Array(); for i in 13: var u := i / 12.0; line.append(Vector2(lerpf(-w, 3.7, u), y - 2.2 * u + 0.55 * sin(u * PI * 4.0)))
	var side := Limb.pts([-3.4, -0.6, -5.9, 3.2, -w * 0.86, y * 0.60]); var area := side.duplicate(); area.append_array(line); area.append(Vector2(3.8, -0.6))
	var rim := area.duplicate(); rim.append(area[0]); p.band_(rim, Outfit.EDGE, 1.5, false); sew(p, n, area, [Vector2(-6.0, -0.6), Vector2(3.8, -0.6), Vector2(3.7, y - 2.0), Vector2(-w, y)], p.c, false)
	var out := side.duplicate(); out.append_array(line); if n == GOLD: hem(p, n, out, 0.92)
	else: hem(p, n, line)
	if own: p.lay()
## What lies in front. where: "shoulder" of a ranger, "robe" of a mage, "tabard" of a knight.
static func front(p: Person.Part, n: int, where: String) -> void:
	var own := p.ink == null; if own: p.begin()
	match where:
		"shoulder":
			sew(p, n, Limb.pts([-5.8, -9.6, -5.7, -14.4, -3.8, -19.0, 0.8, -19.0, -0.8, -14.6, -3.4, -8.6]), [Vector2(-4.6, -19.0), Vector2(0.8, -19.0), Vector2(-3.0, -8.6), Vector2(-6.2, -9.2)], p.c); hem(p, n, Limb.pts([0.6, -18.6, -0.9, -14.6, -3.4, -8.8, -5.8, -9.7]), 0.62)
		"tabard": sew(p, n, Limb.pts([-3.8, -10.0, 5.2, -10.0, 5.9, -4.2, -4.0, -4.2]), [Vector2(-3.8, -10.0), Vector2(5.2, -10.0), Vector2(5.9, -4.2), Vector2(-4.0, -4.2)], p.c); hem(p, n, Limb.pts([-3.9, -4.6, 5.8, -4.6]), 0.72)
	if own: p.lay()
## The robe of a mage reaches from the shoulders to the ground; w is how wide it is there, y where it ends.
static func robe(p: Person.Part, n: int, area: Array, w: float, y: float) -> void:
	var own := p.ink == null; if own: p.begin()
	sew(p, n, Limb.pts(area), [Vector2(-3.9, -19.0), Vector2(3.9, -19.0), Vector2(w, y), Vector2(-w, y)], p.c); if own: p.lay()
static func robe_hem(p: Person.Part, n: int, w: float, y: float) -> void:
	var own := p.ink == null; if own: p.begin()
	hem(p, n, Limb.pts([-w + 0.3, y - 0.7, w - 0.5, y - 0.7]), 0.95); if own: p.lay()
## Fur also lies round the neck, over the shoulders.
static func collar(p: Person.Part, n: int) -> void:
	if n != FUR and n != GOLD: return
	var own := p.ink == null; if own: p.begin()
	if n == FUR: fur(p, Limb.pts([-4.7, -17.9, -2.6, -16.7, 0.6, -15.9, 3.2, -16.6, 4.9, -17.9]), 1.35)
	else: hem(p, n, Limb.pts([-3.9, -18.3, -2.2, -17.0, 0.6, -16.3, 3.0, -17.0, 4.3, -18.4]), 0.5)
	if own: p.lay()


# ---- the frame round your picture

## A wooden frame with gold corners and a little lantern in each upper corner. on is what draws, r the place of the picture.
static func frame(on: CanvasItem, r: Rect2) -> void:
	var z := clampf(r.size.x / 46.0, 0.6, 3.0); var w := 3.2 * z; var a := r.grow(-w * 0.5)
	on.draw_rect(a, Color("2a1710"), false, w); on.draw_rect(a, Color("9a6230"), false, w - 1.4 * z); on.draw_rect(a.grow(0.5 * z), Color("cf9550"), false, 0.8 * z); on.draw_rect(a.grow(-w * 0.5), Color("efc65c"), false, maxf(1.0, 0.7 * z))
	for x: float in [0.0, 1.0]: for y: float in [0.0, 1.0]: var m := a.position + a.size * Vector2(x, y); on.draw_colored_polygon(diamond(m, 3.2 * z), Color("2a1710")); on.draw_colored_polygon(diamond(m, 2.4 * z), Color("efc65c"))
	for x: float in [0.0, 1.0]:
		var m := Vector2(lerpf(r.position.x + 7.2 * z, r.end.x - 7.2 * z, x), r.position.y + 7.6 * z); on.draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2(8, 8) * z, Vector2(16, 16) * z), false, Color(1.0, 0.68, 0.25, 0.75)); on.draw_line(m - Vector2(0, 6.0) * z, m - Vector2(0, 2.4) * z, Color("2a1710"), 0.9 * z)
		on.draw_colored_polygon(blob(m, Vector2(2.7, 3.2) * z), Color("5a2a16")); on.draw_colored_polygon(blob(m, Vector2(2.1, 2.7) * z), Color("ef7f2e")); on.draw_colored_polygon(blob(m, Vector2(1.0, 1.9) * z), Color("ffeaa6"))
