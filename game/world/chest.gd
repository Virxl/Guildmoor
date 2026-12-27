extends RefCounted
## What belongs to the large chest you tap on a phone: the stone square it stands on, the gold that rises in it while you tap fast, the light of a lucky tap,
## what flies up to your gold, and the small button with its next upgrade. The chest itself is a Station, see world/station.gd. Everything here is drawn once and then only moved.


## A round paved square with a step. The foot of the chest is at 0, 0.
class Stand extends Build:
	func _paint() -> void:
		var c := Color("c9c1b3"); oval(0, 27, 238, 33, Color("4d5a45", 0.45)); oval(0, 23, 230, 30, c.darkened(0.42))
		for q: Array in [[0.80, 0.985, 26], [0.56, 0.785, 19]]:
			for i in int(q[2]):
				var a: float = (i + 0.04) * TAU / q[2]; var b: float = (i + 0.96) * TAU / q[2]; var v := PackedVector2Array()
				for u: float in [a, (a + b) / 2, b]: v.append(Vector2(cos(u) * 230 * q[1], 22 + sin(u) * 30 * q[1]))
				for u: float in [b, (a + b) / 2, a]: v.append(Vector2(cos(u) * 230 * q[0], 22 + sin(u) * 30 * q[0]))
				flat_(v, c.lightened(0.20 * Pal.hash1(i * 3.7 + q[2])).darkened(0.10 * Pal.hash1(i * 7.1 + q[2])))
		for q: Array in [[176.0, 10.0, 15.0], [162.0, -4.0, 14.0]]:        # two steps, each stone cut on its own
			var w: float = q[0]; var y: float = q[1]; var h: float = q[2]; box(-w - 1.5, y - 1.5, w * 2 + 3, h + 3, Color("4a4038")); var x := -w; var i := 0
			while x < w:
				var z := minf(44.0 + 26.0 * Pal.hash1(i * 5.3 + w), w - x); if w - x - z < 18.0: z = w - x
				var s := Color("d9d1c3").darkened(0.12 * Pal.hash1(i * 2.9 + w) + 0.10 * (x + w) / (w * 2)); grad(x, y, z - 1.6, h, s, s.darkened(0.16)); box(x, y, z - 1.6, 3.0, Color("fff6e4")); x += z; i += 1


## The gold inside. It is flat while the lid is down, and rises over the edge as the chest gets warm.
class Heap extends Build:
	func _paint() -> void:
		poly([-26, 0.6, -24, -6, -17, -11, -8, -15, 0, -16.5, 8, -15, 17, -11, 24, -6, 26, 0.6], Color("c98a24")); poly([-24, 0.6, -21, -6, -12, -11, -2, -14.4, 6, -13, 14, -9, 20, -4, 22, 0.6], Color("ffcf52"))
		for q: Array in [[-2, -14.6, 4.0], [-11, -11.4, 4.2], [8, -12.2, 4.2], [-18, -6.8, 4.4], [17, -8.0, 4.4], [-3, -8.6, 4.8], [7, -5.6, 4.6], [-12, -4.4, 4.8], [21, -2.4, 4.0], [-22, -1.8, 4.0], [1, -1.6, 4.8], [13, -1.0, 4.6]]: coin(q[0], q[1], q[2])
		gem(-7, -9.4, 2.8, 7.0, -1.2, Color("4fb4ff")); gem(12, -8.4, 2.6, 6.4, 1.0, Color("ff5d6e"))


## Flat rays behind the chest: this tap was a lucky one.
class Rays extends Build:
	func _paint() -> void:
		for i in 14:
			var a := i * TAU / 14; var far := 400.0 if i % 2 == 0 else 300.0; var w := 0.13; var p := Vector2.from_angle(a - w) * far * 0.52; var q := Vector2.from_angle(a + w) * far * 0.52; var tip := Vector2.from_angle(a) * far; poly([0, 0, p.x, p.y, tip.x, tip.y, q.x, q.y], Color("ffe07a") if i % 2 == 0 else Color("fff6d8"))
	func shine() -> Rays:
		scale = Vector2.ONE * 0.3; modulate.a = 0.92; var t := create_tween(); t.tween_property(self, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.parallel().tween_property(self, "rotation", 0.30, 0.85); t.parallel().tween_property(self, "modulate:a", 0.0, 0.50).set_delay(0.35); t.tween_callback(queue_free); return self


## What the chest is set to throw out, on its way to your gold: stars, leaves and so on. Plain coins are drawn by Hud.Coins.
class Flock extends Control:
	const LONG := 0.7
	var all: Array[Dictionary] = []
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; set_process(false)
	func fly(from: Vector2, to: Vector2, many: int, what: int) -> void:
		for i in mini(many, 40 - all.size()):
			var o := World.Coin.new(); var f := Deck.Fly.new().like(o, what); o.free(); f.remove_from_group("coins"); f.scale = Vector2.ONE * 1.25; f.visible = false; add_child(f); f.set_process(false)        # it is moved from here
			all.append({n = f, t = -0.05 * i, a = from + Vector2(randf_range(-26, 26), randf_range(-8, 8)), b = to, up = randf_range(50, 150), side = randf_range(-90, 90), turn = randf_range(-5, 5)})
		set_process(not all.is_empty())
	func _process(d: float) -> void:
		for c in all:
			c.t += d / LONG; var f: Node2D = c.n; f.visible = c.t >= 0.0; if c.t < 0.0: continue
			var u: float = c.t * c.t * (3.0 - 2.0 * c.t); f.position = (c.a as Vector2).lerp(c.b, u) + Vector2(c.side * sin(PI * u), -c.up * sin(PI * u) * (1.0 - u)); f.rotation = c.turn * c.t
			if c.t >= 1.0: f.queue_free()
		all.assign(all.filter(func(c: Dictionary) -> bool: return c.t < 1.0)); set_process(not all.is_empty())


## The next upgrade of the chest, beside the sign over it. Only there while you can pay for it.
class Next extends Button:
	const HIGH := 42.0
	var id_ := ""; var cost := ""; var room := 9999.0        # so wide it may be
	var clicks: Clicks
	var quote := 0.0
	var many := 1:
		# A second finger may already have bought it at this price.
		get: return many if clicks and clicks.price(id_, many) == quote else 0
	func _init() -> void: name = "ChestNext"; Hud._bare(self); focus_mode = FOCUS_NONE; visible = false; size = Vector2(90, HIGH); for s: Signal in [button_down, button_up]: s.connect(queue_redraw)
	## shop: the cards that are there. What has no card yet is not offered here either.
	func put(game: Game, cards: Dictionary) -> void:
		if button_pressed: return
		var c: Clicks = game.feature("clicks"); var to := ""
		for k in c.list(): if to == "" and cards.has(k) and c.can_buy(k): to = k
		visible = to != ""; if to == "": return
		var n := ShopGoods.for_click(c, to, many if to == id_ else 1, true); var price := c.price(to, n)
		if to == id_ and price == quote and many == n: visible = size.x <= room; return
		clicks = c; quote = price; var s := Kit.cost(price)
		id_ = to; many = n; cost = s; tooltip_text = "%s +%d" % [c.name_(to), many]; size = Vector2(62.0 + Kit.sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, HIGH); visible = size.x <= room; queue_redraw()
	func _draw() -> void:
		draw_style_box(Kit.plate("go", "pressed" if button_pressed else "normal"), Rect2(Vector2.ZERO, size)); var ink := Color("3a2410"); PageBits.glyph(self, id_, Vector2(19, size.y / 2), 0.66, ink)
		var m := Vector2(39, size.y / 2); draw_colored_polygon(PackedVector2Array([m + Vector2(-5.5, 0), m + Vector2(0, -6), m + Vector2(5.5, 0)]), ink); draw_rect(Rect2(m + Vector2(-1.8, -0.5), Vector2(3.6, 6)), ink); draw_string(Kit.sans(true), Vector2(50, size.y / 2 + 5), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
