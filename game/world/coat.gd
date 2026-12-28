class_name Coat
## What a pet wears: 1 a winter coat, 2 a scarf, 3 a hat, 4 a collar with a bell, 5 a ribbon with many bells, 6 a cape, 7 a little crown, 0 nothing. Only a look. Drawn together with the parts of the animal in world/pet.gd, so it moves with them and costs nothing while it moves.

const WINTER := 1; const SCARF := 2; const HAT := 3; const COLLAR := 4; const BELLS := 5; const CAPE := 6; const CROWN := 7
const MOST := 7
const CREAM := Color("fff1d8")
const FELT := Color("4f8a4a")
## Wool that stands out from the fur of each.
const WOOL := {otter = Color("2f8a86"), dog = Color("3f78b8"), cat = Color("d24a3e"), goat = Color("c8463c"), fox = Color("2f8a86"), boar = Color("4a8f52"), wolf = Color("c9473d"), dragon = Color("3b6fb5"), hen = Color("3f78b8"), raven = Color("d9493c"), owl = Color("3d8a5a"), spider = Color("e0a030"), serpent = Color("d9553c")}
const YARN := {otter = Color("e3a52f"), dog = Color("d24a3e"), cat = Color("e3a52f"), goat = Color("3f78b8"), fox = Color("3f78b8"), boar = Color("d9493c"), wolf = Color("e3a52f"), dragon = Color("4a8f52"), hen = Color("c9473d"), raven = Color("e3a52f"), owl = Color("c9473d"), spider = Color("4fa35a"), serpent = Color("e3a52f")}
## Where the wool ends on the body: the area it is cut to, and its two hems.
const CUT := {
	otter = [[-7.6, -9, 5.4, -9, 5.0, -1, 5.8, 7, -6.0, 7, -7.0, -1], [-7.6, -9, -7.0, -1, -6.0, 7], [5.4, -9, 5.0, -1, 5.8, 7]],
	dog = [[-6.4, -9, 5.4, -9, 4.6, -2, 5.4, 7, -5.0, 7, -5.8, -1], [-6.4, -9, -5.8, -1, -5.0, 7], [5.4, -9, 4.6, -2, 5.4, 7]],
	cat = [[-5.8, -9, 4.4, -9, 3.8, -2, 4.4, 7, -4.4, 7, -5.2, -1], [-5.8, -9, -5.2, -1, -4.4, 7], [4.4, -9, 3.8, -2, 4.4, 7]],
	goat = [[-6.2, -9, 5.0, -9, 4.4, -2, 5.4, 7, -5.0, 7, -5.6, -1], [-6.2, -9, -5.6, -1, -5.0, 7], [5.0, -9, 4.4, -2, 5.4, 7]],
	fox = [[-5.8, -9, 4.8, -9, 4.2, -2, 4.8, 7, -4.4, 7, -5.2, -1], [-5.8, -9, -5.2, -1, -4.4, 7], [4.8, -9, 4.2, -2, 4.8, 7]],
	boar = [[-7.0, -9, 4.4, -9, 4.4, -1, 5.2, 7, -5.8, 7, -6.6, -1], [-7.0, -9, -6.6, -1, -5.8, 7], [4.4, -9, 4.4, -1, 5.2, 7]],
	wolf = [[-7.6, -9, 5.8, -9, 5.2, -2, 6.2, 7, -6.0, 7, -7.0, -1], [-7.6, -9, -7.0, -1, -6.0, 7], [5.8, -9, 5.2, -2, 6.2, 7]],
	dragon = [[-6.0, -9, 4.2, -9, 4.6, -2, 5.8, 7, -4.8, 7, -5.6, -1], [-6.0, -9, -5.6, -1, -4.8, 7], [4.2, -9, 4.6, -2, 5.8, 7]],
	hen = [[-4.2, -9, -3.6, 0, -2.6, 7, 9, 7, 9, -2.2, 5.0, -1.4, 1.6, -3.4, 0.6, -9], [-4.2, -9, -3.6, 0, -2.6, 7], [0.8, -5.0, 1.6, -3.4, 5.0, -1.4, 9, -2.2]],
	raven = [[-4.6, -9, -4.0, 0, -3.0, 7, 9, 7, 9, 0.2, 5.0, 0.6, 1.6, -1.2, 0.8, -9], [-4.6, -9, -4.0, 0, -3.0, 7], [0.9, -5.0, 1.6, -1.2, 5.0, 0.6, 9, 0.2]],
	owl = [[-9, -9, 9, -9, 9, 3.4, 4, 4.3, 0.4, 4.6, -3.4, 4.3, -9, 3.4], [-9, 3.4, -3.4, 4.3, 0.4, 4.6, 4, 4.3, 9, 3.4], []],
	spider = [[-4.8, -10, -7.2, -6.6, -7.8, -3, -7.0, 0.2, -4.6, 4, 4, 4, 4, -10], [-4.8, -10, -7.2, -6.6, -7.8, -3, -7.0, 0.2, -4.6, 4], []]}
## The neck, as seen from the head: where, how wide and high, and how it leans.
const NECK := {otter = [-2.0, 3.4, 4.4, 2.5, 0.5], dog = [-1.6, 4.4, 4.8, 2.7, 0.18], cat = [-0.8, 4.0, 4.6, 2.3, 0.10], goat = [-0.6, 5.6, 3.5, 1.5, 0.42], fox = [-1.2, 4.0, 4.8, 2.4, 0.14], boar = [-2.7, 2.0, 3.2, 3.3, 0.9], wolf = [-1.6, 5.0, 5.4, 2.4, 0.16], dragon = [0.2, 4.9, 3.6, 2.0, 0.06], hen = [0.0, 3.0, 3.4, 1.7, 0.0], raven = [-0.8, 3.0, 3.8, 1.9, 0.12], owl = [0.1, 4.4, 5.4, 2.3, 0.0], serpent = [0.3, -6.0, 3.0, 1.35, 0.0], spider = [3.3, 2.7, 3.4, 1.3, 0.0]}
## The top of the head: where the hat sits, how large and how much it leans.
const TOP := {otter = [0.4, -4.6, 0.92, -0.06], dog = [0.4, -5.0, 1.0, -0.10], cat = [0.5, -5.0, 0.84, -0.04], goat = [1.4, -4.4, 0.72, -0.06], fox = [0.3, -4.4, 0.90, -0.08], boar = [1.0, -4.4, 0.92, 0.10], wolf = [0.4, -5.0, 0.98, -0.06], dragon = [0.8, -4.9, 0.86, -0.04], hen = [0.0, -3.6, 0.72, -0.08], raven = [0.0, -3.4, 0.80, -0.10], owl = [0.1, -4.9, 1.0, 0.0], serpent = [0.6, -15.9, 0.86, -0.12], spider = [3.4, -4.3, 0.86, 0.04]}

## Where the ribbon with the bells runs over the body, and where on it they hang (0 is its beginning, 1 its end).
const STRAP := {
	otter = [[-9.8, -1.6, 0, -1.2, 9.4, -2.2], [0.12, 0.30, 0.48, 0.66]],
	dog = [[-8.6, -1.9, 0, -1.1, 8.6, -2.6], [0.14, 0.33, 0.52, 0.71]], cat = [[-7.8, -1.6, 0, -0.8, 7.6, -2.0], [0.14, 0.33, 0.52, 0.71]], goat = [[-8.4, -1.9, 0, -1.0, 8.4, -2.6], [0.14, 0.33, 0.52, 0.71]], fox = [[-8.0, -1.6, 0, -0.9, 8.2, -2.0], [0.14, 0.33, 0.52, 0.71]],
	boar = [[-9.6, -1.8, 0, -1.3, 9.0, -2.4], [0.12, 0.28, 0.44, 0.60]], wolf = [[-10.2, -1.8, 0, -1.4, 10.8, -2.8], [0.14, 0.32, 0.50, 0.68]], dragon = [[-8.2, -1.5, 0, -1.2, 9.0, -2.4], [0.12, 0.30, 0.48, 0.66]],
	hen = [[0.2, -3.6, 2.6, -0.4, 5.0, 0.6, 8.0, -0.6], [0.34, 0.62, 0.86]], raven = [[-0.4, -4.6, 2.0, -0.9, 4.6, 0.2, 8.0, -1.0], [0.34, 0.60, 0.84]], owl = [[-6.0, -1.8, -2.8, 0.2, 0.4, 0.8, 3.6, 0.2, 6.8, -1.8], [0.25, 0.5, 0.75]], spider = [[-9.2, -3.6, -4.4, -1.9, 1.8, -3.4], [0.16, 0.36, 0.56]]}
## A cape: from the neck over the back, its end behind the rump, and back along the hem. The last number says where the hem begins.
const BACK := {
	otter = [[4.4, -5.0, -0.6, -5.2, -7.6, -4.6, -10.4, -1.2, -11.4, 2.4, -7.8, 1.6, -3.8, 2.6, 0.4, 0.8, 4.0, -0.6], 4],
	dog = [[4.4, -5.2, 0, -5.2, -6.8, -5.0, -9.4, -1.6, -10.2, 2.2, -7.2, 1.6, -3.4, 2.6, 0.6, 0.8, 4.2, -0.6], 4], cat = [[3.6, -4.6, -0.4, -4.2, -6.2, -4.6, -8.6, -1.4, -9.4, 1.9, -6.6, 1.4, -3.0, 2.2, 0.4, 0.6, 3.6, -0.6], 4], goat = [[4.6, -5.4, 0, -5.4, -6.8, -5.2, -9.4, -1.4, -10.8, 3.6, -7.0, 2.0, -3.4, 2.8, 0.6, 1.0, 4.4, -0.6], 4], fox = [[4.0, -4.8, 0, -4.2, -6.2, -4.4, -8.8, -1.4, -9.6, 2.0, -6.8, 1.4, -3.2, 2.2, 0.4, 0.6, 3.8, -0.6], 4],
	boar = [[3.8, -6.6, -1.0, -6.8, -7.6, -5.4, -10.6, -1.0, -11.8, 3.4, -7.8, 2.0, -3.8, 2.8, 0.0, 1.0, 3.6, -0.8], 4], wolf = [[5.4, -6.8, -0.4, -5.6, -8.2, -5.2, -11.2, -1.4, -12.8, 3.8, -8.6, 2.0, -4.2, 3.0, 0.6, 1.0, 5.0, -0.8], 4], dragon = [[3.6, -4.9, -0.6, -5.0, -6.4, -4.4, -9.2, -1.0, -10.4, 3.4, -6.8, 1.8, -3.2, 2.6, 0.4, 0.8, 3.6, -0.6], 4],
	hen = [[1.8, -4.4, -0.6, -3.4, -4.4, -3.2, -7.4, -1.4, -9.0, 3.0, -5.8, 2.2, -2.8, 3.4, 0.2, 1.8, 2.0, -0.6], 4], raven = [[2.2, -4.8, -0.8, -3.6, -4.6, -3.2, -7.8, -0.8, -9.6, 3.6, -6.2, 2.6, -3.0, 3.6, 0.2, 1.8, 2.2, -0.8], 4], spider = [[0.8, -6.6, -2.4, -8.6, -7.4, -7.6, -10.2, -3.0, -11.0, 2.6, -7.6, 1.2, -4.6, 2.4, -1.8, 0.8, 0.2, -1.6], 4],
	serpent = [[1.8, -7.4, -1.4, -8.4, -4.0, -6.6, -6.6, -2.2, -8.8, 2.4, -5.6, 1.2, -3.0, 2.0, -1.0, -1.0, 2.0, -4.6], 4]}


## Before the part of the animal is drawn, and after it. Pet.Piece calls both, but only if there is something to wear.
static func under(p: Pet.Piece) -> void:
	if p.coat == CAPE and p.kind == "owl" and p.part == "body": _mantle(p); return        # it is seen from the front, so its cape hangs behind it
	if p.part != "head" or p.kind in ["serpent", "spider"] or (p.kind == "goat" and p.made.is_empty()): return        # a goat has a neck, which is drawn first
	if p.coat == SCARF: _scarf(p)
	elif p.coat == COLLAR: _collar(p)
static func over(p: Pet.Piece) -> void:
	if p.made.is_empty() and p.part != "ring" and not (p.kind == "spider" and p.part == "leg"): return
	match p.coat:
		WINTER: _winter(p)
		SCARF: if (p.kind == "serpent" and p.part == "head") or (p.kind == "spider" and p.part == "body"): _scarf(p)
		COLLAR: if (p.kind == "serpent" and p.part == "head") or (p.kind == "spider" and p.part == "body"): _collar(p)
		HAT: if p.part == "head" or (p.kind == "spider" and p.part == "body"): _hat(p)
		CROWN: if p.part == "head" or (p.kind == "spider" and p.part == "body"): _crown(p)
		BELLS: if p.part == "body" or (p.kind == "serpent" and p.part == "ring"): _bells(p)
		CAPE:
			if p.kind == "owl" and p.part == "body": _clasp(p, Vector2(0.4, -0.7), 1.1)
			elif p.kind != "owl" and p.part == ("head" if p.kind == "serpent" else "body"): _cape(p, Vector2.ZERO)
			elif p.kind != "owl" and p.part == "folded": _cape(p, -(Pet.RIGS[p.kind].wing as Vector2))        # a bird that stands has its wing over its back, and the cape over that


## Cloth over a piece of the animal: a little thicker than what is under it, with light and shade of its own.
static func _cloth(p: Pet.Piece, on: PackedVector2Array, cut: PackedVector2Array, c: Color, thick: float) -> Array:
	var out: Array = []
	for big: PackedVector2Array in Geometry2D.offset_polygon(on, thick, Geometry2D.JOIN_ROUND):
		for v: PackedVector2Array in Geometry2D.intersect_polygons(big, cut):
			if p.kind == "spider": var free_ := Geometry2D.clip_polygons(v, Geometry2D.offset_polygon(p.made[1], 0.7)[0]); v = free_[0] if not free_.is_empty() else PackedVector2Array()        # its head lies in front
			if v.size() < 3 or Geometry2D.triangulate_polygon(v).is_empty(): continue
			p.form(v, c, 1.0, 0.65); out.append(v)
	return out
## A line that stays on the cloth.
static func _along(p: Pet.Piece, on: Array, a: Array, c: Color, w: float) -> void:
	if a.is_empty(): return
	for v: PackedVector2Array in on:
		for l: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(Pet.Piece.smooth_line(a), v): if l.size() > 1: p.draw_polyline(l, c.darkened(0.24) if p.far else c, w)
static func _winter(p: Pet.Piece) -> void:
	var c: Color = WOOL[p.kind]; var dark := c.darkened(0.30)
	if p.kind == "serpent":
		if p.part == "ring" and p.n < 5:
			var r := 2.5 * (1.0 - pow(p.n / float(Pet.RINGS), 2.2) * 0.72) + 0.25; var v := Pet.Piece.oval(0, 0, r, r); var wool := CREAM if p.n == 4 else c if p.n % 2 == 0 else c.lightened(0.10)
			p.draw_colored_polygon(v, wool); p.mark(v, Pet.Piece.oval(-0.3, -r * 0.95, r * 0.8, r * 0.5), wool.lightened(0.22)); p.mark(v, Pet.Piece.plain([-4, r * 0.4, 4, r * 0.4, 4, 4, -4, 4]), wool.darkened(0.18))
			if p.n % 2 == 1: p.mark(v, Pet.Piece.plain([-0.9, -0.3, 0, -1.4, 0.9, -0.3, 0, 0.8]), CREAM)
		elif p.part == "head":
			var on := _cloth(p, p.made[1], Pet.Piece.plain([-7, -5.2, 7, -5.8, 7, 6, -7, 6]), c, 0.5); _along(p, on, [-6, -4.6, 0, -4.7, 6, -5.2], CREAM, 1.5); _along(p, on, [-6, -2.1, -2.6, -1.7, -1.2, -2.7, 0.2, -1.7, 1.6, -2.7, 6, -1.9], CREAM, 0.6)
		return
	if p.kind == "spider" and p.part == "leg":        # eight woolen socks
		var s := -1.0 if p.n < 4 else 1.0; var i := p.n % 4; var x: float = [3.4, 5.6, 7.8, 9.8][i]; var top: float = ([-3.0, -5.6, -6.4, -5.0][i]) * 0.35 + 0.4; var foot := Vector2(s * (x + 2.6), [5.6, 6.1, 5.7, 5.0][i]); var knee := Vector2(s * x * 0.98, top); var from := foot.lerp(knee, 0.62)
		p.draw_line(from, foot, Pet.EDGE, 2.4); p.spot(foot.x, foot.y, 1.2, Pet.EDGE); p.draw_line(from, foot, c, 1.25); p.spot(foot.x, foot.y, 0.62, c); p.draw_line(from.lerp(foot, 0.34), from.lerp(foot, 0.52), CREAM, 1.25); p.draw_line(from.lerp(knee, 0.12), from.lerp(foot, 0.14), Pet.EDGE, 2.9); p.draw_line(from.lerp(knee, 0.08), from.lerp(foot, 0.10), CREAM, 1.7); return
	if p.part == "leg" and p.kind not in ["hen", "raven", "owl"]:        # a short sleeve
		var long: float = Pet.RIGS[p.kind].legs; var on := _cloth(p, p.made[0], Pet.Piece.plain([-4, -4.0, 4, -4.0, 4, long * 0.36, -4, long * 0.36]), c, 0.35); _along(p, on, [-4, long * 0.30, 0, long * 0.30, 4, long * 0.30], CREAM, 1.1); return
	if p.part != "body": return
	var cut: Array = CUT[p.kind]; var trunk: PackedVector2Array = p.made[0] if p.kind == "spider" else p.made[-1]; var on := _cloth(p, trunk, Pet.Piece.smooth(cut[0]) if p.kind == "owl" else Pet.Piece.plain(cut[0]), c, 0.55)
	if p.kind == "owl":        # it is seen from the front
		_along(p, on, [-9, 2.9, -3.4, 3.7, 0.4, 4.0, 4, 3.7, 9, 2.9], CREAM, 1.7); _along(p, on, [0.5, -8, 0.6, -2, 0.5, 3.2], dark, 0.6); for y: float in [-0.9, 1.4]: p.spot(1.6, y, 0.72, Pet.EDGE); p.spot(1.6, y, 0.48, Color("ffd36b"))
		for x: float in [-2.6, 3.6]: p.mark(on[0], Pet.Piece.plain([x - 0.9, 0.6, x, -0.6, x + 0.9, 0.6, x, 1.8]), CREAM)
		return
	var bird := p.kind in ["hen", "raven"]; var mid := (-1.2 if not bird else 1.4) if p.kind != "spider" else -3.4
	if not bird:        # a knitted band of diamonds round the middle
		var y := -0.4 if p.kind != "spider" else -3.0; var l: float = cut[1][2]; var r: float = cut[2][2] if not cut[2].is_empty() else 0.4; var k := maxi(3, roundi((r - l) / 2.5)); for i in k: var x := lerpf(l, r, (i + 0.5) / k); for v: PackedVector2Array in on: p.mark(v, Pet.Piece.plain([x - 0.85, y - 0.4, x, y - 1.6, x + 0.85, y - 0.4, x, y + 0.8]), CREAM)
		_along(p, on, [l - 1, y + 1.7, mid, y + 1.7, r + 1, y + 1.7], dark, 0.45); _along(p, on, [l - 1, y - 2.4, mid, y - 2.4, r + 1, y - 2.4], dark, 0.45)
	else: for q: Array in [[2.8, 1.8], [4.6, 1.6]]: for v: PackedVector2Array in on: p.mark(v, Pet.Piece.plain([q[0] - 0.7, q[1], q[0], q[1] - 1.0, q[0] + 0.7, q[1], q[0], q[1] + 1.0]), CREAM)
	for e: int in [1, 2]: _along(p, on, cut[e], CREAM, 2.6 if not bird else 1.9)


static func _ring(p: Pet.Piece, wide := 1.0) -> Transform2D: var q: Array = NECK[p.kind]; return Transform2D(q[4], Vector2(wide, wide), 0.0, Vector2(q[0], q[1]))
static func _scarf(p: Pet.Piece) -> void:
	var q: Array = NECK[p.kind]; var c: Color = YARN[p.kind]; var t := _ring(p); var rx: float = q[2]; var ry: float = q[3]; var z := clampf(rx / 4.6, 0.74, 1.15)
	# the end that hangs down behind, then the wool round the neck
	var a := t * Vector2(-rx * 0.62, ry * 0.5); var end := PackedVector2Array([a + Vector2(-1.4, -0.6) * z, a + Vector2(1.2, 0.2) * z, a + Vector2(0.5, 5.6) * z, a + Vector2(-2.5, 5.0) * z]); p.form(end, c, 0.6, 0.65)
	for i in 2: var u := 0.42 + i * 0.30; p.draw_line(end[0].lerp(end[3], u), end[1].lerp(end[2], u), CREAM, 0.85 * z)
	for i in 4: var m := end[3].lerp(end[2], (i + 0.5) / 4.0); p.draw_line(m, m + Vector2(-0.15, 1.3) * z, Pet.EDGE, 1.1 * z); p.draw_line(m, m + Vector2(-0.13, 1.1) * z, CREAM, 0.5 * z)
	var v: PackedVector2Array = t * Pet.Piece.oval(0, 0, rx, ry); p.form(v, c, 0.8, 0.65)
	for i in 5: var x := lerpf(-0.74, 0.74, i / 4.0) * rx; p.mark(v, t * PackedVector2Array([Vector2(x - 0.55 * z, -ry), Vector2(x + 0.35 * z, -ry), Vector2(x + 0.75 * z, ry), Vector2(x - 0.15 * z, ry)]), CREAM)
static func _collar(p: Pet.Piece) -> void:
	var q: Array = NECK[p.kind]; var t := _ring(p); var rx: float = q[2] * 0.98; var ry: float = q[3]; var z := clampf(rx / 4.6, 0.74, 1.12); var leather := Color("8a3b2c")
	var line := PackedVector2Array(); for i in 15: line.append(t * (Vector2.from_angle(lerpf(-0.9, PI + 0.9, i / 14.0) if p.kind not in ["serpent", "spider"] else lerpf(0.0, PI, i / 14.0)) * Vector2(rx, ry * 0.92)))
	p.draw_polyline(line, Pet.EDGE, 2.9 * z); p.draw_polyline(line, leather, 1.7 * z); for i: int in [2, 5, 9, 12]: p.spot(line[i].x, line[i].y, 0.42 * z, Color("ffe08a"))
	var m := t * Vector2(rx * 0.10, ry * 0.92) + Vector2(0, 1.5) * z; p.spot(m.x, m.y, 1.75 * z, Pet.EDGE); p.spot(m.x, m.y, 1.25 * z, Color("e8ac35")); p.spot(m.x - 0.35 * z, m.y - 0.4 * z, 0.5 * z, Color("fff0b0")); p.draw_line(m + Vector2(-0.8, 0.35) * z, m + Vector2(0.8, 0.35) * z, Color("7a4a12"), 0.4 * z); p.spot(m.x, m.y + 0.7 * z, 0.32 * z, Pet.EDGE)
static func _hat(p: Pet.Piece) -> void:
	var q: Array = TOP[p.kind]; var t := Transform2D(q[3], Vector2.ONE * float(q[2]), 0.0, Vector2(q[0], q[1])); var put := func(a: Array) -> PackedVector2Array: return t * Pet.Piece.smooth(a)
	p.form(put.call([-1.2, -2.0, -3.6, -6.4, -5.6, -8.2, -4.6, -4.4, -2.6, -1.0]), Color("d9493c"), 0.5, 0.6); p.draw_line(t * Vector2(-1.8, -1.8), t * Vector2(-4.8, -7.0), CREAM, 0.4)
	p.form(put.call([-3.4, 0.4, -2.8, -3.6, -0.8, -5.4, 1.0, -4.6, 2.6, -4.6, 3.5, 0.4]), FELT, 0.9, 0.65)
	p.form(put.call([-5.6, 0.9, -3.6, -0.7, 0, -1.0, 3.8, -0.7, 5.8, 0.5, 3.4, 1.3, 0, 1.6, -3.4, 1.5]), FELT.darkened(0.12), 0.5, 0.65); p.draw_polyline(t * Pet.Piece.smooth_line([-3.2, -1.5, 0, -1.8, 3.4, -1.5]), Color("6b3a22"), 1.2 * float(q[2])); p.spot((t * Vector2(-1.9, -1.7)).x, (t * Vector2(-1.9, -1.7)).y, 0.6, Color("ffd36b"))


# ---- from the later steps of the Town pass

const BRASS := Color("f2b737")
static func _bell(p: Pet.Piece, m: Vector2, r: float) -> void: p.spot(m.x, m.y, r + 0.55, Pet.EDGE); p.spot(m.x, m.y, r, BRASS); p.spot(m.x - r * 0.3, m.y - r * 0.34, r * 0.42, Color("fff2b8")); p.draw_line(m + Vector2(-0.62, 0.42) * r, m + Vector2(0.62, 0.42) * r, Color("6e420f"), 0.36)
static func _bells(p: Pet.Piece) -> void:
	var c: Color = YARN[p.kind]
	if p.kind == "serpent":        # one on every second ring
		if p.n > 6 or p.n % 2 == 1: return
		var r := 2.5 * (1.0 - pow(p.n / float(Pet.RINGS), 2.2) * 0.72); p.mark(Pet.Piece.oval(0, 0, r, r), Pet.Piece.plain([-0.8, -4, 0.8, -4, 0.8, 4, -0.8, 4]), c); _bell(p, Vector2(0, r * 0.30), 1.25); return
	var trunk: PackedVector2Array = p.made[0] if p.kind in ["spider", "owl"] else p.made[-1]; var q: Array = STRAP[p.kind]; var line := Pet.Piece.smooth_line(q[0])
	for w: Array in [[Pet.EDGE, 2.3], [c, 1.35]]: _along(p, [trunk], q[0], w[0], w[1])
	for u: float in q[1]: var m := line[roundi(u * (line.size() - 1))]; _bell(p, m + Vector2(0, 1.0), 1.15)
static func _cape(p: Pet.Piece, at: Vector2) -> void:
	var q: Array = BACK[p.kind]; var c: Color = WOOL[p.kind] if p.kind != "spider" else YARN.spider; var on := Transform2D(0.0, at); var v := on * Pet.Piece.smooth(q[0]); p.form(v, c, 1.1, 0.7)
	var hem: Array = q[0].slice(int(q[1]) * 2); _along(p, [v], _moved(hem, at + Vector2(0.1, -0.5)), BRASS, 0.95)
	for i in 2: var a: Vector2 = v[(i + 1) * 9] + Vector2(-0.6, 2.2); p.draw_line(a, a + Vector2(-1.5, 3.0), c.darkened(0.24), 0.55)        # folds
	_clasp(p, at + Vector2(float(q[0][0]) - 0.5, (float(q[0][1]) + float(q[0][-1])) * 0.5 + 0.4), 0.95)
static func _moved(a: Array, by: Vector2) -> Array: return range(a.size()).map(func(i: int) -> float: return float(a[i]) + (by.x if i % 2 == 0 else by.y))
static func _clasp(p: Pet.Piece, m: Vector2, r: float) -> void: p.spot(m.x, m.y, r + 0.5, Pet.EDGE); p.spot(m.x, m.y, r, BRASS); p.spot(m.x - 0.25, m.y - 0.3, r * 0.45, Color("fff2b8"))
static func _mantle(p: Pet.Piece) -> void:
	var c: Color = WOOL.owl; var v := p.form(Pet.Piece.smooth([-5.8, -5.6, 0.4, -7.6, 6.6, -5.6, 9.0, 0.0, 9.8, 7.0, 6.0, 6.2, 3.2, 7.6, 0.4, 6.6, -2.4, 7.6, -5.2, 6.2, -9.0, 7.0, -8.2, 0.0]), c, 1.1); _along(p, [v], [9.8, 6.3, 6.0, 5.5, 3.2, 6.9, 0.4, 5.9, -2.4, 6.9, -5.2, 5.5, -9.0, 6.3], BRASS, 0.95)
static func _crown(p: Pet.Piece) -> void:
	var q: Array = TOP[p.kind]; var t := Transform2D(q[3], Vector2.ONE * float(q[2]), 0.0, Vector2(q[0], q[1])); var z: float = q[2]
	p.form(t * Pet.Piece.plain([-3.9, 0.9, -4.7, -4.4, -2.2, -2.2, 0, -5.8, 2.2, -2.2, 4.7, -4.4, 3.9, 0.9]), BRASS, 0.7, 0.65); p.form(t * Pet.Piece.plain([-4.0, 1.2, -4.2, -0.5, 4.2, -0.5, 4.0, 1.2]), Color("d9912a"), 0.0, 0.35)
	for m: Vector2 in [Vector2(-4.7, -4.6), Vector2(0, -6.0), Vector2(4.7, -4.6)]: var a := t * m; p.spot(a.x, a.y, 1.15 * z, Pet.EDGE); p.spot(a.x, a.y, 0.72 * z, Color("fff2b8"))
	var g := t * Vector2(0, 0.3); p.spot(g.x, g.y, 0.85 * z, Color("d8344a")); p.spot(g.x - 0.2, g.y - 0.25, 0.32 * z, Color("ffb3bd"))
