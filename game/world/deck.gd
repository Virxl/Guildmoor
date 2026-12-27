class_name Deck
## What hangs on the houses of your town: a look and nothing more. A bit for each, several together. Everything is laid into the one picture of its house (world/station.gd), so a decorated town costs no extra draw by day; at night each house gets one node with all its lights.
## The treasure chest is never covered. It has looks of its own: 1 silver, 2 carved, 3 golden.

const LANTERNS := 1; const GARLANDS := 2; const FLAGS := 4; const ROOFS := 8; const FLOWERS := 16; const LAMPS := 32; const BANNERS := 64; const FIREFLIES := 128
const ALL := 255
const PAPER: Array[Color] = [Color("e8502f"), Color("f6a72c"), Color("d8437a"), Color("f0d24a")]
const LEAF := Color("3f8a3e")

## Where they hang: for each business its four looks, each with [the line of the lanterns and garlands, the lines of the flags]. A line is a list of [x, height]; a third number means there is a post of its own, standing at that height.
const AT := {
	1: [[[[-37, 13], [-4, 13]], [[[-9, 28], [12, 27]]]], [[[-37, 13], [-4, 13]], [[[-34, 29], [-3, 29]]]], [[[-40, 16], [-3, 16]], [[[-33, 33], [-9, 33]]]], [[[-43, 13], [-5, 13]], [[[-42, 16], [-24, 32], [-6, 16]]]]],
	2: [[[[-26, 30], [26, 36]], [[[-38, 38, 0], [-20, 42, 0]], [[22, 47, 0], [38, 38, 0]]]], [[[-32, 33], [32, 33]], [[[-38, 56, 0], [38, 56, 0]]]], [[[-38, 36], [38, 36]], [[[-38, 40], [0, 66], [38, 40]]]], [[[-37, 36], [37, 36]], [[[-38, 48], [0, 72], [38, 48]]]]],
	3: [[[[-35, 28], [7, 28]], [[[-38, 50, 0], [38, 50, 0]]]], [[[-36, 18], [10, 18]], [[[-38, 46, 0], [24, 38]]]], [[[-33, 25], [11, 25]], [[[-39, 30, 0], [-10, 55], [19, 47]]]], [[[-35, 31], [13, 31]], [[[-41, 34, 0], [-11, 62], [20, 57]]]]],
	4: [[[[-38, 26, 0], [38, 26, 0]], [[[-38, 40, 0], [38, 40, 0]]]], [[[-38, 16], [7, 16]], [[[-34, 32], [20, 38]]]], [[[-38, 17], [9, 17]], [[[-35, 49], [24, 60]]]], [[[6, 25], [42, 25]], [[[-40, 62], [24, 60]]]]],
	5: [[[[-35, 21], [3, 21]], [[[-38, 46, 0], [38, 46, 0]]]], [[[-39, 21], [29, 21]], [[[-38, 50, 0], [38, 50, 0]]]], [[[-40, 22], [3, 22]], [[[-38, 43], [0, 56], [38, 43]]]], [[[-40, 22], [-13, 22]], [[[-37, 57], [0, 72], [37, 57]]]]],
	6: [[[[-4, 26], [37, 21]], [[[-12, 38], [35, 27]]]], [[[-15, 20], [37, 20]], [[[-20, 46], [35, 34]]]], [[[-15, 24], [40, 24]], [[[-18, 60], [34, 45]]]], [[[-15, 24], [40, 24]], [[[-18, 68], [27, 66]]]]],
	7: [[[[8, 36], [38, 22, 0]], [[[-38, 48, 0], [38, 48, 0]]]], [[[-17, 24], [25, 24]], [[[-38, 30, 0], [4, 56], [38, 34, 0]]]], [[[-26, 31], [21, 31]], [[[-39, 38, 0], [-1, 76], [38, 46, 0]]]], [[[-26, 31], [22, 31]], [[[-27, 62], [-1, 77], [39, 50, 0]]]]],
	8: [[[[-30, 21], [25, 21]], [[[-38, 48, 0], [14, 44]]]], [[[-33, 18], [28, 18]], [[[-38, 54, 0], [14, 52]]]], [[[-41, 37], [41, 37]], [[[-41, 38], [0, 66], [41, 38]]]], [[[-41, 37], [41, 37]], [[[-41, 38], [0, 66], [41, 38]]]]],
	9: [[[[-22, 23], [14, 23]], [[[-38, 30, 0], [-4, 46], [38, 30, 0]]]], [[[-6, 30], [38, 30]], [[[-20, 54], [16, 64], [39, 44, 0]]]], [[[-21, 34], [21, 34]], [[[-25, 55], [0, 74], [26, 55]]]], [[[-21, 34], [21, 34]], [[[-25, 62], [0, 79], [26, 62]]]]],
	10: [[[[-18, 28], [20, 28]], [[[-38, 30, 0], [9, 53], [38, 34, 0]]]], [[[-18, 48], [20, 48]], [[[-37, 22, 0], [7, 70], [38, 36, 0]]]], [[[-20, 62], [22, 62]], [[[-39, 44, 0], [8, 88], [39, 44, 0]]]], [[[-20, 62], [22, 62]], [[[-39, 44, 0], [8, 88], [29, 76]]]]],
	11: [[[[0, 28, 9], [31, 28]], [[[0, 40, 9], [34, 40, 9]]]], [[[4, 25], [38, 25]], [[[-32, 26], [10, 38]]]], [[[0, 31], [41, 31]], [[[-38, 35], [6, 50]]]], [[[-3, 46], [42, 46]], [[[-27, 80], [4, 65]]]]],
	12: [[[[-20, 10], [16, 10]], [[[-21, 10], [-4, 36], [17, 10]]]], [[[-20, 11], [13, 11]], [[[-36, 21], [-1, 62], [22, 17]]]], [[[-23, 14], [15, 14]], [[[-41, 26], [-1, 79], [26, 22]]]], [[[-23, 14], [15, 14]], [[[-41, 26], [-1, 79], [26, 22]]]]],
	13: [[[[-30, 39], [30, 39]], [[[-38, 54, 0], [38, 54, 0]]]], [[[-34, 35], [34, 35]], [[[-38, 60, 0], [38, 60, 0]]]], [[[-38, 41], [38, 41]], [[[-38, 47], [0, 74], [38, 47]]]], [[[-38, 41], [38, 41]], [[[-34, 80], [0, 74], [34, 80]]]]],
	14: [[[[-14, 21], [14, 21]], [[[-38, 40, 0], [38, 40, 0]]]], [[[-16, 23], [16, 23]], [[[-18, 53], [24, 49]]]], [[[-17, 27], [17, 27]], [[[-24, 73], [27, 66]]]], [[[-17, 27], [17, 27]], [[[-24, 73], [8, 86], [27, 66]]]]],
	15: [[[[-38, 26, 14], [38, 26, 14]], [[[-38, 40, 14], [38, 40, 14]]]], [[[-40, 24], [40, 24]], [[[-29, 46], [29, 46]]]], [[[-41, 26], [41, 26]], [[[-31, 70], [0, 75], [31, 70]]]], [[[-41, 26], [41, 26]], [[[-38, 104], [-14, 96], [14, 96], [38, 104]]]]],
	16: [[[[-22, 19], [7, 19]], [[[-38, 42, 0], [38, 42, 0]]]], [[[-25, 20], [10, 20]], [[[-12, 44], [24, 52]]]], [[[-29, 21], [1, 21]], [[[-14, 52], [20, 78]]]], [[[-29, 21], [1, 21]], [[[-16, 70], [20, 78]]]]],
	17: [[[[-27, 26], [27, 26]], [[[-38, 28, 0], [0, 45], [38, 28, 0]]]], [[[-31, 40], [31, 40]], [[[-35, 46], [0, 66], [35, 46]]]], [[[-40, 54], [40, 54]], [[[-42, 61], [0, 92], [42, 61]]]], [[[-40, 54], [40, 54]], [[[-42, 61], [0, 118], [42, 61]]]]],
	18: [[[[-25, 32], [25, 32]], [[[-38, 50, 0], [38, 50, 0]]]], [[[-20, 36], [20, 36]], [[[-29, 62], [29, 62]]]], [[[-24, 46], [24, 46]], [[[-33, 74], [0, 81], [33, 74]]]], [[[-24, 46], [24, 46]], [[[-33, 85], [0, 97], [33, 85]]]]],
	19: [[[[-38, 22, 0], [38, 22, 0]], [[[-38, 44, 0], [38, 44, 0]]]], [[[-26, 40], [26, 40]], [[[-38, 58, 0], [38, 58, 0]]]], [[[-37, 52], [37, 52]], [[[-35, 65], [35, 65]]]], [[[-37, 52], [37, 52]], [[[-35, 65], [35, 65]]]]]}
const LIT := {2: 3, 12: 1, 19: 3}        # these have street lamps of their own at this look


# ---- where things are. Nothing is drawn here, so the lights of the night find the same places

## Posts between two points hang through like a rope: every point of the line, about `each` apart.
static func rope(line: Array, each: float, sag: float) -> PackedVector2Array:
	var v := PackedVector2Array()
	for i in line.size() - 1:
		var a := Vector2(line[i][0], -line[i][1]); var b := Vector2(line[i + 1][0], -line[i + 1][1]); var n := maxi(2, roundi(a.distance_to(b) / each)); for j in n + (1 if i == line.size() - 2 else 0): var u := j / float(n); v.append(a.lerp(b, u) + Vector2(0, sag * 4.0 * u * (1.0 - u)))
	return v
## The middles of the lanterns.
static func lamps(k: int, s: int) -> PackedVector2Array:
	var v := PackedVector2Array(); var line: Array = AT[k][s][0]; var a := Vector2(line[0][0], -line[0][1]); var b := Vector2(line[1][0], -line[1][1]); var n := maxi(2, roundi(a.distance_to(b) / 12.5)); for i in n:
		var u := (i + 0.5) / n; var m := a.lerp(b, u) + Vector2(0, _sag(a, b) * 4.0 * u * (1.0 - u) + (5.4 if i % 2 == 0 else 6.8))
		if (k == 18 and s > 0 and absf(m.x) < 11.0) or (k == 19 and s > 1 and (absf(m.x) < 9.0 or (s == 3 and absf(m.x) > 24.0))): continue        # behind the medal, behind the banners
		v.append(m)
	return v
static func _sag(a: Vector2, b: Vector2) -> float: return 0.8 + 0.035 * a.distance_to(b)
static func _post(k: int) -> float: return 35.5 if k < 5 else 38.5
## Every light that burns at night: [where, how far it reaches, its colour].
static func bulbs(k: int, s: int, deck: int) -> Array:
	var out := []; if k == 0: return out
	if deck & LANTERNS: var l := lamps(k, s); for i in l.size(): out.append([l[i], 13.0, PAPER[(i + k) % 4].lerp(Color("ffb050"), 0.45)])
	if deck & LAMPS and LIT.get(k, -1) != s and k != 12: out.append([Vector2(_post(k), -28), 27.0, Color("ffc46a")])
	return out


# ---- drawing, into the house

static func dress(p: Station) -> void:
	if p.k == 0 or p.deck == 0: return
	if p.deck & ROOFS and p.k != 9: _roofs(p)        # the market has tents
	if p.k != 12: _hang(p, p.k, p.step, p.deck)
	if p.deck & FLOWERS: _flowers(p)
	if p.deck & BANNERS: _banner(p)
	if p.deck & LAMPS and LIT.get(p.k, -1) != p.step and p.k != 12: _lamp(p, _post(p.k))
## The lines on a house, or on the ship, which rocks and carries its own.
static func _hang(p: Build, k: int, s: int, deck: int) -> void:
	var at: Array = AT[k][s]
	if deck & FLAGS: for line: Array in at[1]: _posts(p, line); _flags(p, line)
	if deck & (LANTERNS | GARLANDS): _posts(p, at[0])
	if deck & GARLANDS: _garland(p, at[0])
	if deck & LANTERNS:
		if not deck & GARLANDS: var a := Vector2(at[0][0][0], -at[0][0][1]); var b := Vector2(at[0][1][0], -at[0][1][1]); p.band_(rope(at[0], 6.0, _sag(a, b)), Color("4a2f22"), 0.9)
		var l := lamps(k, s); for i in l.size(): _paper(p, l[i], PAPER[(i + k) % 4])
static func _posts(p: Build, line: Array) -> void:
	for q: Array in line: if q.size() > 2: p.line(q[0], -q[2] + 1.0, q[0], -q[1] - 1.0, Color("4a2f22"), 2.6); p.line(q[0] - 0.4, -q[2] + 0.6, q[0] - 0.4, -q[1] - 0.6, Color("a5744a"), 1.2); p.dot(q[0], -q[1] - 1.6, 1.7, Color("ffd45e"))
static func _paper(p: Build, m: Vector2, c: Color) -> void:
	p.line(m.x, m.y - 7.0, m.x, m.y - 2.6, Color("4a2f22"), 0.7); var v := PackedVector2Array(); var w := PackedVector2Array(); for i in 10: var d := Vector2.from_angle(i * TAU / 10 + 0.31); v.append(m + d * Vector2(3.5, 3.7)); w.append(m + d * Vector2(2.8, 3.0))
	p.flat_(v, Color("43201c")); p.flat_(w, c); p.flat_(PackedVector2Array([m + Vector2(-1.4, -2.5), m + Vector2(1.0, -2.6), m + Vector2(1.3, 0), m + Vector2(1.0, 2.6), m + Vector2(-1.4, 2.5), m + Vector2(-1.8, 0)]), c.lightened(0.42)); p.box(m.x - 1.5, m.y - 4.0, 3.0, 1.2, Color("43201c")); p.box(m.x - 1.5, m.y + 2.8, 3.0, 1.1, Color("43201c")); p.line(m.x, m.y + 3.6, m.x, m.y + 6.0, Color("f0b43a"), 0.9)
const CLOTH: Array[Color] = [Color("ffe9b8"), Color("f3b32f"), Color("4f8fd0"), Color("62a84a")]
static func _flags(p: Build, line: Array) -> void:
	for i in line.size() - 1:
		var part := [line[i], line[i + 1]]; var a := Vector2(line[i][0], -line[i][1]); var b := Vector2(line[i + 1][0], -line[i + 1][1]); var v := rope(part, 6.4, 1.0 + a.distance_to(b) * 0.055); p.band_(v, Color("4a2f22"), 0.8)
		for j in v.size() - 1:
			var m := v[j].lerp(v[j + 1], 0.14); var n := v[j].lerp(v[j + 1], 0.86); var c := Build.guild if j % 2 == 0 else CLOTH[(j / 2 + i) % 4]; var tip := v[j].lerp(v[j + 1], 0.5) + Vector2(0, 7.4)
			p.poly([m.x, m.y, n.x, n.y, tip.x, tip.y], c); p.poly([m.x + (n.x - m.x) * 0.55, lerpf(m.y, n.y, 0.55), n.x, n.y, tip.x, tip.y], c.darkened(0.20))
static func _garland(p: Build, line: Array) -> void:
	var v := PackedVector2Array(); var a := Vector2(line[0][0], -line[0][1]); var b := Vector2(line[1][0], -line[1][1]); var n := maxi(2, roundi(a.distance_to(b) / 15.0)); for i in n: var x := a.lerp(b, i / float(n)); var y := a.lerp(b, (i + 1.0) / n); for j in 7: var u := j / 7.0; v.append(x.lerp(y, u) + Vector2(0, 4.0 * 4.0 * u * (1.0 - u)))
	v.append(b); p.band_(v, Color("1f4a2a"), 3.9, false); p.band_(v, LEAF, 2.7, false)
	for i in v.size(): var m := v[i]; var s := 1.0 if i % 2 == 0 else -1.0; p.poly([m.x - 1.6, m.y, m.x + 0.4, m.y - 2.6 * s, m.x + 1.6, m.y + 0.2], LEAF.lightened(0.16) if i % 2 == 0 else LEAF.darkened(0.16)); if i % 7 in [2, 5]: p.dot(m.x, m.y, 1.5, [Color("e8453a"), Color("fff3dc"), Color("f6b53a")][(i / 3) % 3])
	for i in n + 1: var m := a.lerp(b, i / float(n)); p.poly([m.x, m.y, m.x - 3.6, m.y - 2.2, m.x - 3.2, m.y + 1.8], Color("d8402f")); p.poly([m.x, m.y, m.x + 3.6, m.y - 2.2, m.x + 3.2, m.y + 1.8], Color("b52f28")); p.line(m.x, m.y, m.x - 1.3, m.y + 4.6, Color("d8402f"), 1.1); p.line(m.x, m.y, m.x + 1.4, m.y + 4.2, Color("b52f28"), 1.1); p.dot(m.x, m.y, 1.3, Color("ffd45e"))


## Every blue roof becomes a red one: the same light and shade, another colour.
static func _roofs(p: Station) -> void:
	if p.ink == null: return
	var knows := {}
	for i in p.ink.c.size():
		var c := p.ink.c[i]; if not knows.has(c): knows[c] = _red(c)
		p.ink.c[i] = knows[c]
static func _red(c: Color) -> Color:
	var h := c.h; var s := c.s; if not ((h > 0.578 and h < 0.594 and s > 0.27) or (h > 0.598 and h < 0.612 and s > 0.3 and s < 0.45)): return c
	return Color.from_hsv(0.030 + 0.02 * c.v, clampf(s * 1.12 + 0.06, 0.0, 0.84), minf(1.0, c.v * 1.04), c.a)


const BLOOM: Array[Color] = [Color("ff6f7d"), Color("ffd84f"), Color("ff9ad0"), Color("fff6e8"), Color("ff8a3c")]
static func _flowers(p: Station) -> void:
	for r: Rect2 in p.panes:
		if r.size.x < 5.0 or r.size.x > 16.0 or r.size.y < 5.0: continue
		var x := r.position.x - 2.0; var w := r.size.x + 4.0; var y := r.end.y + 1.0; if y > -5.0: continue
		var n := maxi(3, roundi(w / 2.6)); p.box(x - 0.4, y, w + 0.8, 3.9, Color("3f2418")); p.box(x, y + 0.4, w, 3.0, Color("a5673a")); p.box(x, y + 0.4, w, 0.9, Color("cf9156"))
		for i in n: var fx := x + (i + 0.5) * w / n; var fy := y - 0.9 - 1.1 * Pal.hash1(i * 3.7 + r.position.x); p.dot(fx, y + 0.1, 1.7, LEAF.darkened(0.12 * (i % 2))); p.dot(fx, fy, 1.45, BLOOM[(i * 2 + p.k + int(r.position.x)) % 5]); p.dot(fx - 0.3, fy - 0.3, 0.5, Color("fff6d8"))
	if p.k in [11, 12]: return        # water in front
	for x: float in ([-31.0, 27.0] if p.k < 5 else [-33.0, 29.0]):
		if (p.k == 3 and x > 0.0) or (p.k == 6 and x < 0.0): continue        # the fire of the baker and of the smith
		p.oval(x, 2.4, 6.2, 1.6, Color(0.1, 0.12, 0.2, 0.22)); p.poly([x - 4.8, -4.6, x + 4.8, -4.6, x + 3.6, 2.4, x - 3.6, 2.4], Color("6b3420")); p.poly([x - 4.0, -4.2, x + 4.0, -4.2, x + 3.0, 1.7, x - 3.0, 1.7], Color("c8693c")); p.poly([x - 4.0, -4.2, x - 1.6, -4.2, x - 1.4, 1.7, x - 3.0, 1.7], Color("e8925c")); p.box(x - 5.2, -5.6, 10.4, 1.9, Color("8a4526"))
		for q: Array in [[-3.4, -7.0, 2.6], [0, -8.4, 3.2], [3.4, -7.0, 2.6]]: p.dot(x + q[0], q[1], q[2], LEAF.darkened(0.08))
		for i in 6: var q: Array = [[-4.2, -8.0], [-1.6, -10.4], [1.4, -8.0], [3.8, -9.2], [-1.8, -6.8], [4.6, -6.6]][i]; p.dot(x + q[0], q[1], 1.6, BLOOM[(i + p.k) % 5]); p.dot(x + q[0] - 0.3, q[1] - 0.4, 0.55, Color("fff6d8"))
static func _lamp(p: Build, x: float) -> void:
	var iron := Color("2f3346"); p.oval(x, 3.0, 5.0, 1.4, Color(0.1, 0.12, 0.2, 0.22)); p.box(x - 3.0, -0.6, 6.0, 3.6, iron); p.box(x - 2.0, -3.0, 4.0, 2.6, iron); p.line(x, 0, x, -24, iron, 2.2); p.line(x - 0.5, -2, x - 0.5, -24, Color("6b7190"), 0.7); p.line(x - 4.2, -21.4, x + 4.2, -21.4, iron, 1.3); for s: float in [-4.2, 4.2]: p.dot(x + s, -21.4, 1.0, Color("ffd45e"))
	p.poly([x - 2.6, -24.0, x + 2.6, -24.0, x + 3.9, -32.0, x - 3.9, -32.0], iron); p.poly([x - 1.8, -24.9, x + 1.8, -24.9, x + 2.9, -31.2, x - 2.9, -31.2], Color("ffe08a")); p.poly([x - 1.0, -25.4, x + 0.3, -25.4, x + 0.6, -30.8, x - 1.7, -30.8], Color("fffbe0")); p.poly([x - 5.0, -31.8, x, -36.4, x + 5.0, -31.8], iron); p.line(x - 4.2, -32.2, x - 0.4, -35.6, Color("6b7190"), 0.8); p.dot(x, -37.2, 1.3, Color("ffd45e"))
## A standing banner in the colour of your guild.
static func _banner(p: Station) -> void:
	var x := -36.0 if p.k < 5 else -40.0 if p.k != 12 else 45.0; var c := Build.guild; p.oval(x, 3.0, 4.4, 1.3, Color(0.1, 0.12, 0.2, 0.22)); p.line(x, 3.0, x, -44, Color("3f2418"), 2.6); p.line(x - 0.4, 2.4, x - 0.4, -43.6, Color("a5744a"), 1.2); p.line(x - 5.8, -40.4, x + 5.8, -40.4, Color("3f2418"), 1.9); for s: float in [-5.8, 5.8]: p.dot(x + s, -40.4, 1.3, Color("ffd45e"))
	p.dot(x, -45.4, 2.1, Color("a5701c")); p.dot(x - 0.2, -45.6, 1.6, Color("ffd45e"))
	p.poly([x - 5.2, -40.0, x + 5.2, -40.0, x + 5.2, -15.4, x, -11.4, x - 5.2, -15.4], c.darkened(0.62)); p.poly([x - 4.5, -39.6, x + 4.5, -39.6, x + 4.5, -15.9, x, -12.4, x - 4.5, -15.9], c); p.poly([x + 1.4, -39.6, x + 4.5, -39.6, x + 4.5, -15.9, x + 1.4, -13.5], c.darkened(0.20)); p.box(x - 4.5, -39.6, 9.0, 1.7, Color("ffd45e"))
	for i in 2: p.line(x - 4.4, -17.6 + i * 1.9 * 0.0 - i * 2.2, x, -14.2 - i * 2.2, Color("ffd45e"), 0.9); p.line(x, -14.2 - i * 2.2, x + 4.4, -17.6 - i * 2.2, Color("e0a83a"), 0.9)
	p.poly([x, -34.6, x + 3.0, -29.6, x, -24.6, x - 3.0, -29.6], Color("ffe9b0")); p.poly([x, -32.4, x + 1.7, -29.6, x, -26.8, x - 1.7, -29.6], c.darkened(0.12))


## All lights of the decoration of one house, drawn once and only made brighter or darker with the evening.
class Shine extends Daylight.Light:
	func _init(house: Node2D) -> void: super(house, 0.0, 0.0)
	func panes() -> Array: var s := from as Station; return Deck.bulbs(s.k, s.step, s.deck)
	func put(a: float) -> void: visible = a > 0.01 and (from as Station).deck & (Deck.LANTERNS | Deck.LAMPS) != 0; modulate.a = a
	func _draw() -> void:
		var s := from as Station; if s.k == 12: draw_set_transform(s.bob.position)
		for q: Array in panes():
			var m: Vector2 = q[0]; var r: float = q[1]; var c: Color = q[2]; glow(Rect2(m - Vector2(r, r), Vector2(r, r) * 2.0), Color(c, 0.72)); glow(Rect2(m - Vector2(4.2, 4.2), Vector2(8.4, 8.4)), Color(Color("ffe6a8"), 0.85))
			if r > 20.0: glow(Rect2(m.x - 24, -6, 48, 14), Color(c, 0.60))        # light on the ground


# ---- the town as a whole. Looked at every frame, but nothing is done until something is new

static func keep(m: Node, was: int) -> int:
	var w := m.game.feature("wardrobe") as Wardrobe; var v := m.world as Vista; if w == null or v == null: return was
	w.check()
	var now := (w.serial + 1) * 1000003 + v.stations.size() * 7919 + Build.guild.to_rgba32() + v.get_instance_id(); if not v.stations.is_empty(): now += v.stations[-1].get_instance_id()
	if not v.people.is_empty() and is_instance_valid(v.people[0]): now += v.people[0].get_instance_id()
	if now == was: return was
	v.wear(w.worn("town"), w.worn("chest"), w.worn("coins")); if not v.people.is_empty() and is_instance_valid(v.people[0]): v.people[0].sew(w.worn("cloak"))
	return now


# ---- the chest

const SILVER := 1; const CARVED := 2; const GOLDEN := 3
## Wood, metal, the light on the metal, the dark edge.
const CHEST: Array = [[], [Color("3a5590"), Color("b4c0d4"), Color("f2f6ff"), Color("18203f")], [Color("d59a58"), Color("a8652f"), Color("f0bf82"), Color("41240f")], [Color("e3a62c"), Color("b8741a"), Color("ffe89a"), Color("5c3008")]]
## On the two fields of the front, between the bands.
static func front(p: Build, box: int) -> void:
	match box:
		SILVER:
			var hi := Color("f2f6ff"); var c := Color("aebbd2")
			for x: float in [-22.7, 15.3]: p.flat_(Sewn.moon(Vector2(x, -11.4), 4.2), Color("18203f")); p.flat_(Sewn.moon(Vector2(x - 0.2, -11.6), 3.7), hi if x < 0.0 else c); p.flat_(Sewn.star(Vector2(x + 2.4, -12.8), 1.6), hi)
		CARVED:
			var dark := Color("7a4720"); var hi := Color("f3cf98")
			for x: float in [-22.7, 15.3]:
				p.band_(Limb.pts([x, -3.8, x - 0.6, -8.0, x + 0.6, -12.0, x, -18.6]), dark, 1.3)
				for i in 4: var y := -5.8 - i * 3.6; for s: float in [-1.0, 1.0]: p.flat_(Sewn.leaf(Vector2(x + s * 2.2, y), 2.3, s * 0.95), dark); p.flat_(Sewn.leaf(Vector2(x + s * 2.2 - 0.3, y - 0.35), 1.7, s * 0.95), hi if s < 0.0 else hi.darkened(0.12))
				p.dot(x, -19.0, 1.7, dark); p.dot(x, -19.2, 1.1, Color("e0523f"))
		GOLDEN:
			for q: Array in [[-27.2, 9.0], [11.2, 8.2]]:
				p.box(q[0], -20.2, q[1], 17.6, Color("7a4210")); p.grad(q[0] + 0.9, -19.3, q[1] - 1.8, 15.8, Color("c8323c"), Color("7d1828")); var m := Vector2(q[0] + q[1] * 0.5, -11.4)
				p.poly([m.x, m.y - 5.4, m.x + 3.0, m.y, m.x, m.y + 5.4, m.x - 3.0, m.y], Color("ffe89a")); p.poly([m.x, m.y - 4.0, m.x + 2.1, m.y, m.x, m.y + 4.0, m.x - 2.1, m.y], Color("3fc4ee")); p.poly([m.x, m.y - 4.0, m.x, m.y, m.x - 2.1, m.y], Color("c8f2ff"))
## And on the lid.
static func top(p: Build, box: int) -> void:
	match box:
		SILVER: for x: float in [-12.0, 12.0]: for q: Array in [[-5.0, -8.0, 1.5], [0.0, -11.0, 2.3], [5.2, -7.6, 1.5]]: p.flat_(Sewn.star(Vector2(x + q[0], q[1]), q[2]), Color("f2f6ff") if x < 0.0 else Color("c3cee2"))
		CARVED:
			var dark := Color("7a4720"); var hi := Color("f8dcae")
			for x: float in [-12.0, 12.0]:
				p.band_(Limb.pts([x - 8.4, -7.4, x - 4.2, -11.2, x, -9.2, x + 4.2, -11.2, x + 8.4, -7.4]), dark, 1.2); for i in 4: var s := -1.0 if i < 2 else 1.0; var a := Vector2(x + [-7.0, -3.4, 3.4, 7.0][i], [-10.4, -8.0, -8.0, -10.4][i]); p.flat_(Sewn.leaf(a, 2.5, s * 1.1), dark); p.flat_(Sewn.leaf(a + Vector2(-0.3, -0.3), 1.8, s * 1.1), hi)
				p.dot(x, -9.6, 2.3, dark); p.dot(x - 0.2, -9.8, 1.6, Color("e0523f")); p.dot(x - 0.6, -10.2, 0.6, Color("ffd9b0"))
		GOLDEN:
			for x: float in [-12.0, 12.0]: p.poly([x - 8.6, -4.6, x - 7.8, -15.4, x + 7.8, -15.4, x + 8.6, -4.6], Color("7a4210")); p.fan([x - 7.7, -5.4, x - 7.0, -14.6, x + 7.0, -14.6, x + 7.7, -5.4], [Color("8a1b2c"), Color("d8404a"), Color("c8323c"), Color("7d1828")]); p.poly([x - 4.2, -7.6, x - 5.0, -12.6, x - 2.2, -10.2, x, -13.4, x + 2.2, -10.2, x + 5.0, -12.6, x + 4.2, -7.6], Color("ffe07a")); p.box(x - 4.2, -8.0, 8.4, 1.3, Color("c98a24"))


## What jumps out of the chest instead of coins: 1 stars, 2 leaves. It flies as a coin does.
class Fly extends World.Coin:
	var what := 1; var c := Color.WHITE; var spin := randf_range(-5.0, 5.0)
	func like(o: World.Coin, n: int) -> Fly: position = o.position; foot = o.foot; scale = o.scale; v = o.v * (0.86 if n == 2 else 1.0); what = n; add_to_group("coins"); c = ([Color("ffd84f"), Color("fff3b8"), Color("ffb84a"), Color("9fd4ff")] if n == 1 else [Color("f08a2c"), Color("ffc843"), Color("d9482f"), Color("8db545")])[randi() % 4]; return self
	func _process(d: float) -> void: super(d); rotation += spin * d
	func _paint() -> void:
		if what == 1: flat_(Sewn.star(Vector2.ZERO, 6.6), Color("8a5310")); flat_(Sewn.star(Vector2(0, -0.1), 5.2), c); flat_(Sewn.star(Vector2(-0.5, -0.7), 2.5), c.lightened(0.55))
		else: flat_(Sewn.leaf(Vector2.ZERO, 7.4, 0.4), Color("5a2f16")); flat_(Sewn.leaf(Vector2.ZERO, 6.2, 0.4), c); band_(Limb.pts([2.2, -5.0, -2.2, 5.6]), c.darkened(0.35), 0.8)
