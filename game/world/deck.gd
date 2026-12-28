class_name Deck
## What hangs on the houses of your town: a look and nothing more. A bit for each, several together. Everything is laid into the one picture of its house (world/station.gd), so a decorated town costs no extra draw by day; at night each house gets one node with all its lights.
## The later ones stand or fly by themselves, see Yard: a fountain, sky lanterns, market stalls and a statue, one draw each.
## The treasure chest is never covered. It has looks of its own: 1 silver, 2 carved, 3 golden, 4 crystal, 5 royal.

const LANTERNS := 1; const GARLANDS := 2; const FLAGS := 4; const ROOFS := 8; const FLOWERS := 16; const LAMPS := 32; const BANNERS := 64; const FIREFLIES := 128; const FOUNTAIN := 256; const SKY := 512; const MARKET := 1024; const STATUE := 2048
const ALL := 4095
const TROPHY := 4096        # the skull of the Black Dragon. Nobody can buy it: it is there once the ending has been told
const ALONE := FOUNTAIN | SKY | MARKET | STATUE        # these are not on a house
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
	if p.k == 0 or p.deck & ~ALONE == 0: return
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
	var told: bool = (m.game.feature("raid") as Raid).ended; now += int(told) * 7; var family := m.game.feature("family") as Family; now += (family.serial + 1) * 104729; if now == was: return was
	v.wear(w.worn("town"), w.worn("chest"), w.worn("coins")); Yard.keep(v, w.worn("town") | (TROPHY if told else 0)); if not v.people.is_empty() and is_instance_valid(v.people[0]): v.people[0].sew(w.worn("cloak"))
	remember(v, family.parent()); return now


# ---- the one who had the town before you

const KIN := Vector2(4.0, 654.0); const KIN_BIG := 3.0
static func kin(v: Variant) -> Statue: return v.banner.get_parent().get_node_or_null("Kin") as Statue if v is Vista else null
static func remember(v: Vista, q: Dictionary) -> void:
	var was := kin(v); if was and was.q == q: return
	var signs := v.banner.get_parent(); if was: signs.remove_child(was); was.queue_free()
	var s := Statue.new(q, KIN_BIG); s.name = "Kin"; s.position = KIN; s.z_index = 3; signs.add_child(s); signs.move_child(s, 0)


# ---- what stands or flies by itself

## On the grass in front of the road, so that the banner and the chest stay free. People walk past in front of it. On a phone the large chest hides the middle of the road, so they stand to the left and right of it.
## The trophy stands lower, on the free grass beside the chest.
const FOOT := 638.0
static var SPOTS := {FOUNTAIN: [103.0], MARKET: [601.0, -52.0], STATUE: [20.0], TROPHY: [72.0]} if Phone.on else {FOUNTAIN: [357.0], MARKET: [235.0, 601.0], STATUE: [479.0], TROPHY: [418.0]}
static var SKY_FROM := -50.0 if Phone.on else 150.0        # and the lanterns fly over all of the land that is seen
const BIG := {FOUNTAIN: 1.28, MARKET: 1.46, STATUE: 1.42, TROPHY: 1.6}
const LANTERNS_UP := 9
class Yard extends Node2D:
	var bits := 0; var v: Vista
	## Puts there what is worn, and takes away what is not. It has its place with the banner of the guild: before the houses, behind everybody who walks there. It is gone while a raid goes on.
	static func keep(vista: Vista, now: int) -> void:
		now &= ALONE | TROPHY; var signs := vista.banner.get_parent(); var y := signs.get_node_or_null("Yard") as Yard; if y == null and now == 0: return
		if y == null: y = Yard.new(); y.name = "Yard"; y.v = vista; signs.add_child(y); signs.move_child(y, 0)
		if now != y.bits: y._put(now)
	func _put(now: int) -> void:
		bits = now; for c in get_children(): remove_child(c); c.queue_free()
		for what: int in Deck.SPOTS: if bits & what: for i in Deck.SPOTS[what].size(): var p := Place.new().make(what, i); p.position = Vector2(Deck.SPOTS[what][i], FOOT if what != TROPHY else FOOT + 88.0); p.scale = Vector2.ONE * float(BIG[what]); p.z_index = 3 if what == TROPHY else 0; add_child(p); _light(p)
		if bits & SKY: for i in LANTERNS_UP: var p := Place.new().make(SKY, i); add_child(p); _light(p); p.drift(0.0)
	func _light(p: Place) -> void: if p.light: v.day.lights.append(p.light); p.light.put(v.day.lamp)
	func _process(d: float) -> void:
		visible = not v.playing; if not visible or not v.motion: return
		for c in get_children(): (c as Place).move(d)
## One of them. Drawn once; the water and the lanterns are only moved.
class Place extends Build:
	var what := 0; var i := 0; var t := 0.0; var light: Glow; var water: Water
	func make(kind: int, n := 0) -> Place:
		what = kind; i = n; t = n * 7.3
		if what == FOUNTAIN: water = Water.new(); add_child(water)
		if what == SKY: material = _bright(); light = Glow.new(self, [[Vector2(0, 0), 15.0, PAPER[i % 4].lerp(Color("ffb050"), 0.45)]])
		if what == MARKET: light = Glow.new(self, [[Vector2(0, -27.4), 15.0, Color("ffc46a")]])
		if light: add_child(light)
		return self
	func move(d: float) -> void:
		t += d; if water: water.scale = Vector2(1.0 + 0.03 * sin(t * 5.0), 1.0 + 0.05 * sin(t * 3.1))
		if what == SKY: drift(t)
	## A sky lantern goes up slowly, comes into sight below and is lost above. Never over the chest.
	func drift(at: float) -> void: var u := fposmod(i * 0.381 + at * 0.0085, 1.0); position = Vector2(Deck.SKY_FROM + 780.0 * fposmod(i * 0.618, 1.0) + 9.0 * sin(at * 0.4 + i * 2.0), 500.0 - 470.0 * u); modulate.a = smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.88, 1.0, u)); rotation = 0.07 * sin(at * 0.7 + i); scale = Vector2.ONE * (1.45 + 0.45 * Pal.hash1(i * 3.3))
	static var _own: CanvasItemMaterial
	## The night does not darken a lantern that burns.
	static func _bright() -> CanvasItemMaterial:
		if _own == null: _own = CanvasItemMaterial.new(); _own.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		return _own
	func _paint() -> void:
		match what:
			FOUNTAIN: _fountain()
			SKY: _sky(PAPER[i % 4])
			MARKET: _stall()
			STATUE: _statue()
			TROPHY: _trophy()
	func _ground(w: float) -> void: oval(2.0, 0.4, w, w * 0.11, Color(0.1, 0.12, 0.2, 0.24))
	func _fountain() -> void:
		var o := Color("4b4a5e"); var c := Color("cfc8bb"); var hi := Color("f2ede2"); var low := Color("9a94a0"); _ground(28.0)
		poly([-26.4, -9.6, 26.4, -9.6, 23.6, 1.4, -23.6, 1.4], o); poly([-25.0, -9.0, 25.0, -9.0, 22.6, 0.4, -22.6, 0.4], c); poly([9.0, -9.0, 25.0, -9.0, 22.6, 0.4, 8.0, 0.4], low); for x: float in [-15.0, -5.0, 5.0, 15.0]: line(x, -7.6, x * 0.94, 0.0, low.darkened(0.12), 0.8)
		oval(0, -10.4, 27.6, 4.6, o); oval(0, -10.6, 26.4, 3.8, hi); oval(0, -10.4, 23.4, 2.8, Color("2f7fb8")); oval(-3.0, -10.0, 17.0, 1.7, Color("5fb8e6"))
		poly([-3.6, -10.0, -2.4, -24.0, 2.4, -24.0, 3.6, -10.0], o); poly([-2.7, -10.0, -1.6, -24.0, 1.6, -24.0, 2.7, -10.0], c); poly([0.4, -10.0, 0.4, -24.0, 1.6, -24.0, 2.7, -10.0], low)
		poly([-11.6, -27.4, 11.6, -27.4, 6.0, -22.0, -6.0, -22.0], o); poly([-10.2, -27.0, 10.2, -27.0, 5.4, -22.8, -5.4, -22.8], c); poly([3.0, -27.0, 10.2, -27.0, 5.4, -22.8, 2.0, -22.8], low); oval(0, -27.6, 12.0, 2.5, o); oval(0, -27.8, 11.0, 1.9, hi); oval(0, -27.7, 9.0, 1.2, Color("5fb8e6"))
	func _sky(c: Color) -> void:
		var o := Color("5a2a1c"); poly([-5.0, -6.6, -3.0, -8.6, 3.0, -8.6, 5.0, -6.6, 4.2, 5.6, -4.2, 5.6], o); poly([-4.2, -6.2, -2.6, -7.8, 2.6, -7.8, 4.2, -6.2, 3.5, 4.8, -3.5, 4.8], c); poly([-1.8, -7.8, 1.8, -7.8, 1.5, 4.8, -1.5, 4.8], c.lightened(0.32)); poly([-3.1, 4.8, -2.4, -0.6, 0.0, -2.4, 2.4, -0.6, 3.1, 4.8], Color("ffe9a0", 0.75)); box(-4.0, 4.6, 8.0, 1.4, o); dot(0, 7.0, 0.8, Color("ffd45e"))
	const AWNING: Array = [["d8453a", "fff1d8"], ["3f7fc4", "fff1d8"], ["4f9a4c", "ffe9b0"]]
	func _stall() -> void:
		var wood := Color("8a5a36"); var o := Color("3d2417"); var a := Color(AWNING[i % 3][0]); var b := Color(AWNING[i % 3][1]); _ground(22.0)
		box(-16.0, -31.0, 32.0, 24.0, Color("53321f")); for x: float in [-18.2, 15.4]: box(x - 0.6, -34.0, 4.0, 34.6, o); box(x, -34.0, 2.8, 34.0, wood.lightened(0.10))
		box(-3.2, -31.0, 0.6, 2.0, o); box(-1.6, -30.4, 3.2, 1.2, o); oval(0, -27.4, 2.1, 2.3, Color("ffd98a")); oval(-0.5, -27.8, 1.0, 1.3, Color("fff6d0"))        # its lamp
		for q: Array in [[-11.0, 0], [-4.0, 1], [4.0, 2], [11.0, 0]]: _goods(q[0], -13.4, (int(q[1]) + i) % 3)
		box(-20.4, -13.8, 40.8, 14.4, o); box(-19.4, -12.8, 38.8, 12.6, wood); box(-19.4, -12.8, 38.8, 2.6, wood.lightened(0.28)); for x: float in [-9.8, 0.0, 9.8]: line(x, -9.8, x, -0.4, wood.darkened(0.28), 0.8)
		box(9.8, -10.2, 9.6, 10.0, Color(0.10, 0.06, 0.20, 0.20))
		poly([-19.6, -41.6, 19.6, -41.6, 24.0, -30.0, -24.0, -30.0], o); for j in 6:        # the cloth, with a round end to each stripe
			var x0 := lerpf(-18.8, 18.8, j / 6.0); var x1 := lerpf(-18.8, 18.8, (j + 1) / 6.0); var y0 := lerpf(-23.0, 23.0, j / 6.0); var y1 := lerpf(-23.0, 23.0, (j + 1) / 6.0); var c := a if j % 2 == 0 else b; if j > 3: c = c.darkened(0.14)
			oval((y0 + y1) * 0.5, -30.6, 4.5, 3.8, o, 0.0, PI); oval((y0 + y1) * 0.5, -30.8, 3.7, 3.0, c.darkened(0.12), 0.0, PI); poly([x0, -40.8, x1, -40.8, y1, -30.8, y0, -30.8], c)
		line(-18.6, -40.8, 18.6, -40.8, Color(1, 1, 1, 0.45), 1.0)
	func _goods(x: float, y: float, kind: int) -> void:
		match kind:
			0: for q: Array in [[-2.2, 0.0], [2.2, 0.0], [0.0, -2.8]]: dot(x + q[0], y + q[1] - 1.4, 2.0, Color("7d1f20")); dot(x + q[0] - 0.2, y + q[1] - 1.6, 1.5, Color("e8503f"))
			1: oval(x, y - 1.6, 3.8, 2.6, Color("6d3d15")); oval(x - 0.2, y - 1.9, 3.1, 2.0, Color("e2a552")); line(x - 1.4, y - 3.2, x - 0.6, y - 1.0, Color("8a5320"), 0.6); line(x + 0.8, y - 3.2, x + 1.4, y - 1.0, Color("8a5320"), 0.6)
			2: poly([x - 2.6, y, x - 2.8, y - 4.2, x - 1.1, y - 5.6, x - 1.1, y - 7.6, x + 1.1, y - 7.6, x + 1.1, y - 5.6, x + 2.8, y - 4.2, x + 2.6, y], Color("1f3f52")); poly([x - 1.9, y - 0.4, x - 2.1, y - 3.8, x + 2.1, y - 3.8, x + 1.9, y - 0.4], Color("57c0b4")); box(x - 0.9, y - 8.6, 1.8, 1.6, Color("b98a52"))
	## Somebody with a cloak who holds a lantern up, cast in bronze, on a stone of its own.
	func _statue() -> void:
		var o := Color("2b2f38"); var st := Color("c9c3b8"); var hi := Color("eee9de"); var low := Color("948f9c"); _ground(18.0)
		poly([-16.4, 1.4, -16.4, -4.6, 16.4, -4.6, 16.4, 1.4], o); box(-15.4, -3.8, 30.8, 4.4, st); box(-15.4, -3.8, 30.8, 1.2, hi); box(6.0, -2.6, 9.4, 3.2, low)
		poly([-12.6, -4.0, -11.6, -18.0, 11.6, -18.0, 12.6, -4.0], o); poly([-11.6, -4.4, -10.6, -17.2, 10.6, -17.2, 11.6, -4.4], st); poly([4.0, -4.4, 4.0, -17.2, 10.6, -17.2, 11.6, -4.4], low); box(-13.0, -19.8, 26.0, 3.0, o); box(-12.2, -19.2, 24.4, 1.9, hi)
		box(-6.6, -14.2, 13.2, 6.6, Color("6b4310")); box(-5.8, -13.4, 11.6, 5.0, Color("f0bd45")); flat_(Sewn.crown(Vector2(0, -10.8), 2.5), Color("8a5413"))
		var d := Color("7f5128"); var c := Color("b57d3c"); var l := Color("e6ba70")
		poly([-6.6, -19.2, -8.6, -20.2, -5.4, -36.0, -2.8, -40.6, 3.0, -40.6, 5.2, -36.0, 7.6, -19.2], o); poly([-7.2, -20.0, -4.6, -35.6, -2.2, -39.6, 2.4, -39.6, 4.4, -35.6, 6.6, -20.0], d); poly([-3.4, -20.0, -3.0, -37.0, 2.6, -37.0, 3.6, -20.0], c); poly([-3.4, -20.0, -3.0, -37.0, -1.4, -37.0, -1.4, -20.0], l); line(0.6, -28.0, 0.8, -20.4, d, 1.0); line(-3.0, -29.0, 3.0, -29.0, d, 1.4)
		line(3.0, -36.0, 9.4, -43.6, o, 4.2); line(3.0, -36.0, 9.4, -43.6, c, 2.7); line(-3.4, -35.6, -6.4, -28.0, o, 3.8); line(-3.4, -35.6, -6.2, -28.2, c, 2.3)        # one arm up, one down
		oval(0.0, -44.6, 5.0, 5.2, o); oval(0.0, -44.6, 4.1, 4.3, c); oval(-1.3, -45.6, 1.9, 2.2, l); poly([-3.6, -40.2, -5.8, -44.6, -8.6, -52.2, -1.0, -50.8, 3.8, -48.6, 5.6, -44.0, 4.0, -40.4, 2.6, -46.0, -1.6, -46.4], o); poly([-3.6, -41.6, -4.9, -44.8, -7.2, -51.0, -1.0, -49.8, 3.2, -47.8, 4.6, -44.0, 4.0, -42.6, 2.8, -46.8, -2.0, -47.2], d); poly([-4.9, -44.8, -7.2, -51.0, -1.0, -49.8, -2.0, -47.2], c)
		line(9.4, -43.6, 9.4, -48.0, o, 1.2); poly([6.2, -48.0, 12.6, -48.0, 12.0, -56.0, 9.4, -58.8, 6.8, -56.0], o); poly([7.3, -49.0, 11.5, -49.0, 11.0, -55.2, 7.8, -55.2], Color("ffd45e")); poly([7.3, -49.0, 9.0, -49.0, 9.0, -55.2, 7.8, -55.2], Color("fff2b8"))
	## The horned skull of a dragon on a low stone, with a red cloth under it.
	func _trophy() -> void:
		var o := Color("2b2f38"); var st := Color("a9a4a6"); var hi := Color("d9d4cf"); var low := Color("77737f"); _ground(17.0)
		poly([-15.4, 1.4, -13.6, -13.4, 13.6, -13.4, 15.4, 1.4], o); poly([-14.2, 0.4, -12.6, -12.6, 12.6, -12.6, 14.2, 0.4], st); poly([5.0, 0.4, 5.0, -12.6, 12.6, -12.6, 14.2, 0.4], low); box(-15.0, -16.0, 30.0, 3.8, o); box(-14.0, -15.2, 28.0, 2.2, hi)
		poly([-10.6, -16.4, 10.6, -16.4, 11.4, -10.4, 7.0, -8.0, 3.4, -10.2, 0.0, -6.4, -3.4, -10.2, -7.0, -8.0, -11.4, -10.4], Color("4a0f16")); poly([-9.6, -15.6, 9.6, -15.6, 10.2, -10.8, 7.0, -9.2, 3.4, -11.4, 0.0, -7.8, -3.4, -11.4, -7.0, -9.2, -10.2, -10.8], Color("b3262f"))
		var b := Color("e9dfc8"); var d := Color("b7a98c"); var h := Color("4c4048"); var k := Color("2a1d1f")
		for s: float in [-1.0, 1.0]:        # two long horns and a short one below, on either side
			poly([s * 6.0, -33.0, s * 11.4, -36.4, s * 16.6, -43.0, s * 17.6, -52.6, s * 21.0, -42.4, s * 18.4, -34.4, s * 12.0, -28.6, s * 7.0, -27.6], k); poly([s * 6.8, -32.2, s * 12.0, -35.4, s * 17.0, -42.0, s * 18.0, -48.0, s * 19.8, -42.4, s * 17.4, -35.0, s * 11.6, -29.8, s * 7.4, -28.8], h); line(s * 11.6, -34.4, s * 13.8, -31.2, k, 0.8); line(s * 15.2, -39.0, s * 18.0, -36.6, k, 0.8)
			poly([s * 8.0, -26.0, s * 16.0, -26.6, s * 9.0, -21.6], k); poly([s * 8.4, -25.2, s * 13.6, -25.7, s * 9.0, -22.8], h)
		poly([-5.0, -36.0, 5.0, -36.0, 10.4, -30.0, 9.8, -23.6, 6.6, -20.4, 5.4, -15.4, 0.0, -13.8, -5.4, -15.4, -6.6, -20.4, -9.8, -23.6, -10.4, -30.0], k)
		poly([-4.5, -35.0, 4.5, -35.0, 9.4, -29.6, 8.8, -24.2, 5.7, -21.0, 4.6, -16.3, 0.0, -14.9, -4.6, -16.3, -5.7, -21.0, -8.8, -24.2, -9.4, -29.6], b); poly([2.0, -35.0, 4.5, -35.0, 9.4, -29.6, 8.8, -24.2, 5.7, -21.0, 4.6, -16.3, 1.4, -15.3, 3.4, -24.0], d)
		for s: float in [-1.0, 1.0]: poly([s * 2.0, -25.0, s * 7.8, -29.4, s * 7.2, -25.0, s * 3.8, -23.0], k); dot(s * 5.2, -26.0, 0.9, Color("ff5a45")); poly([s * 0.8, -19.4, s * 2.6, -21.0, s * 2.2, -18.2], k); poly([s * 2.0, -15.8, s * 4.2, -16.4, s * 3.2, -12.6], b)
		line(0.0, -34.0, 0.0, -24.0, d, 0.9)
## The water of the fountain, from the upper bowl down. Its place is the foot of the fountain.
class Water extends Build:
	func _paint() -> void:
		var c := Color("8fd6f4", 0.92); var w := Color("f2fcff")
		for s: float in [-1.0, 1.0]: band_(Limb.pts([s * 9.4, -27.6, s * 12.4, -25.6, s * 14.2, -20.0, s * 15.0, -11.4]), c, 2.4); band_(Limb.pts([s * 9.4, -28.0, s * 12.0, -26.0, s * 13.7, -20.0, s * 14.4, -12.0]), w, 0.8); oval(s * 15.0, -10.8, 3.6, 1.2, w)
		for s: float in [-1.0, 1.0]: band_(Limb.pts([0, -38.0, s * 3.0, -39.6, s * 5.4, -36.0, s * 6.6, -28.4]), c, 1.7)
		band_(Limb.pts([0, -28.0, 0, -40.6]), c, 3.0); band_(Limb.pts([-0.4, -28.0, -0.4, -40.8]), w, 1.2); dot(0, -41.4, 1.9, w)
## The light of one of them by night. at: [where, how far, its colour].
class Glow extends Daylight.Light:
	var at: Array = []
	func _init(of: Node2D, where: Array) -> void: super(of, 0.0, 0.0); at = where
	func panes() -> Array: return at
	func _draw() -> void: for q: Array in at: var m: Vector2 = q[0]; var r: float = q[1]; glow(Rect2(m - Vector2(r, r), Vector2(r, r) * 2.0), Color(q[2], 0.80)); glow(Rect2(m - Vector2(5, 5), Vector2(10, 10)), Color(Color("ffe6a8"), 0.80))


# ---- the chest

const SILVER := 1; const CARVED := 2; const GOLDEN := 3; const ICE := 4; const ROYAL := 5
## Wood, metal, the light on the metal, the dark edge.
const CHEST: Array = [[], [Color("3a5590"), Color("b4c0d4"), Color("f2f6ff"), Color("18203f")], [Color("d59a58"), Color("a8652f"), Color("f0bf82"), Color("41240f")], [Color("e3a62c"), Color("b8741a"), Color("ffe89a"), Color("5c3008")],
	[Color("2787a4"), Color("a9b8ee"), Color("f0f6ff"), Color("10304a")], [Color("642c8c"), Color("d9982a"), Color("ffeaa2"), Color("270d38")]]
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
		ICE:        # crystals that grow on the wood
			for x: float in [-22.7, 15.3]: for q: Array in [[-2.7, 9.6, 1.7, -0.9, "8f7ae6"], [2.7, 11.0, 1.7, 0.9, "62c9ec"], [0.0, 15.4, 2.3, 0.0, "8feaf6"]]: _crystal(p, Vector2(x + q[0], -2.8), q[1], q[2], q[3], Color(q[4]))
		ROYAL:
			for q: Array in [[-27.2, 9.0], [11.2, 8.2]]:
				p.box(q[0], -20.2, q[1], 17.6, Color("8a5413")); p.box(q[0] + 0.9, -19.3, q[1] - 1.8, 15.8, Color("44195f")); p.box(q[0] + 0.9, -19.3, q[1] - 1.8, 5.0, Color("5a2380")); var m := Vector2(q[0] + q[1] * 0.5, -13.4)
				p.flat_(Sewn.crown(m + Vector2(0.2, 0.4), 3.5), Color("270d38")); p.flat_(Sewn.crown(m, 3.3), Color("ffdc72")); p.box(m.x - 2.6, m.y + 1.4, 5.2, 1.0, Color("c98a24")); p.poly([m.x, -8.8, m.x + 1.7, -6.4, m.x, -4.0, m.x - 1.7, -6.4], Color("e0455a")); p.poly([m.x, -8.8, m.x, -6.4, m.x - 1.7, -6.4], Color("ffb0b8"))
static func _crystal(p: Build, m: Vector2, h: float, w: float, lean: float, c: Color) -> void:
	p.poly([m.x - w - 0.7, m.y + 0.3, m.x - w - 0.7 + lean, m.y - h * 0.72, m.x + lean * 1.4, m.y - h - 1.0, m.x + w + 0.7 + lean, m.y - h * 0.72, m.x + w + 0.7, m.y + 0.3], Color("10304a")); p.poly([m.x - w, m.y, m.x - w + lean, m.y - h * 0.70, m.x + lean * 1.4, m.y - h, m.x + w + lean, m.y - h * 0.70, m.x + w, m.y], c); p.poly([m.x - w, m.y, m.x - w + lean, m.y - h * 0.70, m.x + lean * 1.4, m.y - h, m.x + lean - w * 0.1, m.y - h * 0.62, m.x - w * 0.1, m.y], c.lightened(0.50))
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
		ICE: for x: float in [-12.0, 12.0]: for q: Array in [[-5.6, 5.4, 1.5, -0.8, "8f7ae6"], [5.4, 5.8, 1.5, 0.8, "8f7ae6"], [-2.6, 7.6, 1.7, -0.4, "62c9ec"], [2.8, 7.2, 1.7, 0.5, "62c9ec"], [0.0, 9.6, 2.0, 0.0, "8feaf6"]]: _crystal(p, Vector2(x + q[0], -4.4), q[1], q[2], q[3], Color(q[4]))
		ROYAL:        # quilted velvet, a gold thread across it and a pearl where the threads meet
			for x: float in [-12.0, 12.0]:
				p.poly([x - 9.0, -4.2, x - 8.2, -15.8, x + 8.2, -15.8, x + 9.0, -4.2], Color("8a5413")); p.poly([x - 8.1, -5.0, x - 7.4, -15.0, x + 7.4, -15.0, x + 8.1, -5.0], Color("8a45b8")); p.poly([x + 1.0, -5.0, x + 1.0, -15.0, x + 7.4, -15.0, x + 8.1, -5.0], Color("71349c"))
				for q: Array in [[-7.6, -10.0, -4.0, -15.0], [-7.9, -5.2, 0.0, -15.0], [-4.0, -5.0, 4.0, -15.0], [0.0, -5.0, 7.5, -14.6], [4.0, -5.0, 7.7, -10.0]]: for s: float in [-1.0, 1.0]: p.line(x + q[0] * s, q[1], x + q[2] * s, q[3], Color("e9b444"), 0.7)
				for q: Array in [[-3.8, -10.0], [0.0, -5.6], [0.0, -14.6], [3.8, -10.0], [0.0, -10.0]]: p.dot(x + q[0], q[1], 1.35, Color("4a1d66")); p.dot(x + q[0], q[1] - 0.1, 0.95, Color("fff3df"))


## What jumps out of the chest instead of coins: 1 stars, 2 leaves, 3 gems, 4 snowflakes. It flies as a coin does.
const FLYING: Array = [[], [Color("ffd84f"), Color("fff3b8"), Color("ffb84a"), Color("9fd4ff")], [Color("f08a2c"), Color("ffc843"), Color("d9482f"), Color("8db545")], [Color("e8455c"), Color("3f9fe8"), Color("3fbf74"), Color("a267e0")], [Color("ffffff"), Color("dff0ff"), Color("bfe0fb"), Color("ffffff")]]
class Fly extends World.Coin:
	var what := 1; var c := Color.WHITE; var spin := randf_range(-5.0, 5.0)
	func like(o: World.Coin, n: int) -> Fly: position = o.position; foot = o.foot; scale = o.scale; v = o.v * (0.86 if n in [2, 4] else 1.0); what = n; add_to_group("coins"); c = FLYING[n][randi() % 4]; return self
	func _process(d: float) -> void: super(d); rotation += spin * d
	func _paint() -> void:
		match what:
			1: flat_(Sewn.star(Vector2.ZERO, 6.6), Color("8a5310")); flat_(Sewn.star(Vector2(0, -0.1), 5.2), c); flat_(Sewn.star(Vector2(-0.5, -0.7), 2.5), c.lightened(0.55))
			2: flat_(Sewn.leaf(Vector2.ZERO, 7.4, 0.4), Color("5a2f16")); flat_(Sewn.leaf(Vector2.ZERO, 6.2, 0.4), c); band_(Limb.pts([2.2, -5.0, -2.2, 5.6]), c.darkened(0.35), 0.8)
			3: poly([-6.0, -1.7, -3.6, -5.4, 3.6, -5.4, 6.0, -1.7, 0, 6.4], c.darkened(0.62)); poly([-4.7, -1.8, -3.0, -4.4, 3.0, -4.4, 4.7, -1.8, 0, 4.8], c); poly([-4.7, -1.8, -3.0, -4.4, -0.6, -4.4, -1.7, -1.8], c.lightened(0.62)); poly([-4.7, -1.8, -1.7, -1.8, 0, 4.8], c.lightened(0.30)); poly([1.7, -1.8, 4.7, -1.8, 0, 4.8], c.darkened(0.24))
			4:
				for q: PackedVector2Array in Sewn.flake(Vector2.ZERO, 6.8, 0.0, 0.26, false): flat_(q, Color("2f6096"))
				for q: PackedVector2Array in Sewn.flake(Vector2.ZERO, 6.0, 0.0, 0.13): flat_(q, c)
