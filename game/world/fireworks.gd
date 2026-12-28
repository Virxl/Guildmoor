class_name Fireworks extends Node2D
## Rockets that go up and open into sparks, one after another, while go is on. Drawn as light, so the night does not darken them.

const COLOURS: Array[Color] = [Color("ff5a4d"), Color("ffc24a"), Color("6fd3ff"), Color("9dff7a"), Color("ff8ad8"), Color("fff1c4")]
const RISE := 0.9; const LONG := 1.9
var go := false
var area := Rect2(0, 0, 600, 300)    # where they open
var floor_ := 600.0                  # and where they come from
var big := 1.0
var next := 0.0
var all: Array[Dictionary] = []


func _init() -> void: material = Daylight.shine()
func _process(d: float) -> void:
	if not go and all.is_empty(): return
	d = minf(d, 0.05); next -= d; if go and next <= 0.0: next = randf_range(0.25, 1.1); _up()
	for r in all: r.t += d
	all.assign(all.filter(func(r: Dictionary) -> bool: return r.t < RISE + LONG)); queue_redraw()
func _up() -> void:
	var at := area.position + area.size * Vector2(randf(), randf()); all.append({t = 0.0, at = at, from = Vector2(at.x + randf_range(-40, 40) * big, floor_), c = COLOURS.pick_random(), c2 = COLOURS.pick_random(), n = randi_range(18, 30), r = randf_range(60.0, 105.0) * big, kind = randi() % 3, seed = randf() * 99.0})
func _draw() -> void:
	for r in all:
		if r.t < RISE:
			var u: float = r.t / RISE; u = 1.0 - pow(1.0 - u, 2.0); var p: Vector2 = (r.from as Vector2).lerp(r.at, u); var q: Vector2 = (r.from as Vector2).lerp(r.at, maxf(0.0, u - 0.07)); draw_line(q, p, Color(1.0, 0.85, 0.55, 0.8 * (1.0 - u * 0.6)), 2.2 * big, true); continue
		var u: float = (r.t - RISE) / LONG; var far: float = r.r * (1.0 - pow(1.0 - u, 3.2)); var fade := pow(1.0 - u, 1.4); var glow_ := far * 1.6 + 20.0 * big; draw_texture_rect(Pal.glow_tex(), Rect2(r.at - Vector2(glow_, glow_), Vector2(glow_, glow_) * 2.0), false, Color(r.c, 0.34 * fade))
		for i: int in r.n:
			var a: float = TAU * i / r.n + r.seed; var z := far * (1.0 if r.kind == 0 else 0.62 + 0.38 * (i % 2) if r.kind == 1 else 0.45 + 0.55 * Pal.hash1(i + r.seed)); var p: Vector2 = r.at + Vector2.from_angle(a) * z + Vector2(0, 34.0 * big * u * u); var back: Vector2 = r.at + Vector2.from_angle(a) * z * (0.80 + 0.12 * u) + Vector2(0, 26.0 * big * u * u); var c: Color = r.c if i % 2 == 0 or r.kind == 0 else r.c2; var on := fade * (1.0 if u < 0.6 or sin(r.t * 40.0 + i * 2.0) > -0.2 else 0.25)
			draw_line(back, p, Color(c, 0.55 * on), 1.7 * big, true); draw_circle(p, 2.1 * big, Color(c.lightened(0.4), on), true, -1, true)
