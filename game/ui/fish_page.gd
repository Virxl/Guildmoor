class_name FishPage extends VBoxContainer
## Fishing, in a sheet over the town: the water with you on the dock, one large button that is held to reel in, and the fish book as the second part.

var f: Fishing
var panels: Panels
var line: Fishing.Pull               # in the water now
var got := {}                        # what was landed last, until the next throw
var says := ""                       # one line about what just went wrong
var held := false
var scene: Water
var act: Button
var tip := PageBits.centred(Kit.text("", 14, Pal.MUTED))
var bait := Kit.text("", 15, Pal.CREAM, "bold")
var next := Kit.text("", 14, Pal.MUTED)
var level := Kit.text("", 15, Pal.CREAM, "bold")
var meter := PageBits.Meter.new(6.0, Pal.EMBER)
var places: Array[Button] = []
var play := Kit.col(10)
var book: Book
var to_book: PageBits.Open
var fact: Label
var _reel := 0.0
var _word := ""


func setup(of: Fishing, p: Panels) -> void:
	f = of; panels = p; add_theme_constant_override("separation", 8); add_child(play); f.told = true
	var top := Kit.row(4); play.add_child(top)
	for i in Fishing.waters.size():
		var b := Kit.button("", "quiet", 14); b.custom_minimum_size.y = 46; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.clip_text = true; b.pressed.connect(go.bind(i)); top.add_child(b); places.append(b)
	var tall := clampf(p.page.y - 330.0, 190.0, 440.0) if Phone.tall_ else clampf(p.page.y - 300.0, 150.0, 300.0) if Phone.on else 320.0
	scene = Water.new(self); scene.custom_minimum_size = Vector2(0, tall); play.add_child(scene)
	act = Kit.button("", "go", 18); act.name = "Cast"; act.custom_minimum_size.y = 62; act.button_down.connect(press); act.button_up.connect(release); play.add_child(act); play.add_child(tip)
	var h := Kit.row(8); play.add_child(h); h.add_child(bait); next.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(next); meter.custom_minimum_size.x = 84; h.add_child(level); h.add_child(meter); meter.motion = f.game.settings.motion
	to_book = PageBits.way(Fishing.ui.book, "", _book.bind(true)); to_book.name = "FishBook"; fact = to_book.find_child("Fact", true, false); play.add_child(to_book); refresh(); p.live.append(refresh)


# ---- what a finger does. The large button and the water do the same

func press() -> void:
	held = true; if line == null or line.over(): _throw(); return
	var was := line.state; if was in ["wait", "bite"]: line.pull()
	if was == "bite": Phone.buzz("good"); _say("spell"); f.game.touch()
	elif was == "wait": _end()
func release() -> void: held = false
func _throw() -> void:
	if not is_same(got.get("shown", true), true): return        # nobody taps the fish away before they have seen it
	line = f.cast(); got = {}; says = ""; if line == null: refresh(); return
	f.game.touch(); _say("arrow"); scene.thrown(); refresh()
func _say(k: String) -> void: panels.wants.emit("sound", k)


func _notification(what: int) -> void: if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]: held = false
func _ready() -> void: set_process(true)
func _process(d: float) -> void:
	if not play.is_visible_in_tree(): return
	if line and not line.over():
		d = minf(d, 0.05); var was := line.state; line.step(d, held)
		if line.state == "bite" and was == "wait": Phone.buzz("hit"); _say("wood"); refresh()
		elif line.state == "wait" and was == "bite": says = Fishing.ui.missed; refresh()
		elif line.state == "fight" and held: _reel += d * (1.0 if not line.runs else 0.4); if _reel > 0.13: _reel = 0.0; _say("tick")
		if line.over(): _end()
	_words(); scene.queue_draws()
func _end() -> void:
	match line.state:
		"caught":
			got = f.land(line.catch_); got.shown = false; var r := int(got.fish.get("rare", 0)); _say("find" if r == 2 or got.new else "bonus" if got.best or got.up > 0 else "coin"); Phone.buzz("good"); scene.landed(got)
			get_tree().create_timer(0.55).timeout.connect(func() -> void: got.shown = true; if is_inside_tree(): refresh()); panels.wants.emit("save", null)
		"snap": says = Fishing.ui.snap; _say("shot"); Phone.buzz("hard")
		"away": says = Fishing.ui.away
		"early": says = Fishing.ui.early
	refresh()
func go(i: int) -> void:
	if line and line.state == "fight": return
	if not f.go(i): return
	line = null; got = {}; says = ""; _say("tick"); scene.place(); refresh()


# ---- in words

func _words() -> void:
	var u := Fishing.ui; var w: String = u.cast; var on := true
	if line and not line.over(): w = u.wait if line.state == "wait" else u.bite if line.state == "bite" else u.ease if line.strain > 0.66 and held else u.reel
	elif f.bait < 1.0: w = u.none; on = false
	elif line: w = u.again
	if w == _word and act.disabled != on: return
	_word = w; act.text = w; act.disabled = not on; var calm: bool = w in [u.wait, u.ease]; Kit.paint(act, "soft" if calm else "go")
func refresh() -> void:
	_words(); var u := Fishing.ui; bait.text = u.bait % [int(f.bait), f.room()]; next.text = "" if f.full() else u.next % Game.span(ceilf(f.next())); var n := f.level(); level.text = u.level % n; meter.put(f.share())
	for i in places.size():
		var yes := f.reached(i); var b := places[i]; b.text = Fishing.waters[i].name if yes else u.opens % int(Fishing.waters[i].level); b.disabled = not yes
		if b.get_meta("on", []) != [i == f.water, yes]: b.set_meta("on", [i == f.water, yes]); Kit.paint(b, "soft" if i == f.water else "quiet")
	var s := says; if s == "": s = u.how if f.caught < 6 or line and line.state == "fight" else ""
	tip.text = s if s != "" else " "; fact.text = u.count % [f.have.size(), Fishing.all.size()]
func _book(on: bool) -> void:
	if on and line and line.state == "fight": return
	line = null; got = {}; play.visible = not on; if book: book.queue_free(); book = null
	if on: book = Book.new(); add_child(book); book.setup(self)
	_say("page"); refresh()


## The water, the dock and you. What stands still is drawn once, the rest in a layer over it.
class Water extends Control:
	const LANDS := {river = ["7fb4e6", "d8ecf5", "7ba65a", "4f8a4e", "3f86b8", "1d4f7c"], lake = ["5b7fc0", "f3c9a8", "7f8fb8", "4e6d63", "4f82a8", "20466e"], sea = ["4d95e0", "e6f4fa", "", "", "2f86b0", "0f4a72"], cave = ["17121f", "2c2140", "241b33", "1b1427", "2b4f74", "0e1a33"]}
	var page: FishPage; var top := Node2D.new(); var person: Person; var t := 0.0; var since := 9.0; var show_ := {}; var at := 9.0; var splash := 9.0; var where := Vector2.ZERO; var last := ""
	func _init(p: FishPage) -> void:
		page = p; clip_contents = true; mouse_filter = MOUSE_FILTER_STOP; var m: Dictionary = p.f.game.members()[0]; person = Person.new().setup("", m.cloak, m.flame, 0, m.get("look", {})); person.lamp.hide(); person.hold("arm"); person.pose("stand", 0.0); add_child(person); add_child(top); top.draw.connect(_over); resized.connect(_fit)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and not page.act.disabled: page.press()
			elif not e.pressed: page.release()
			accept_event()
	func _fit() -> void: var k := size.y * 0.30 / 34.0; person.scale = Vector2(k, k); person.position = Vector2(size.x * 0.15, sea() - 5.0); queue_redraw(); where = far(1.0)
	func place() -> void: since = 9.0; at = 9.0; show_ = {}; queue_redraw()
	func thrown() -> void: since = 0.0; at = 9.0; show_ = {}
	func landed(x: Dictionary) -> void: show_ = x; at = 0.0
	func sea() -> float: return size.y * 0.50
	func far(gap: float) -> Vector2: return Vector2(size.x * lerpf(0.42, 0.76, gap), lerpf(sea() + size.y * 0.10, size.y * 0.72, gap))
	func rod() -> Vector2: return Vector2(size.x * 0.40, sea() - size.y * 0.33 + bend() * size.y * 0.10)
	func bend() -> float: return page.line.strain if page.line and page.line.state == "fight" else 0.0
	func queue_draws() -> void: top.queue_redraw()
	func _process(d: float) -> void:
		if not is_visible_in_tree(): return
		d = minf(d, 0.05); t += d; since += d; at += d; splash += d; var l := page.line; var now := l.state if l else ""; if now != last: last = now; if now in ["bite", "fight", "snap"]: splash = 0.0
		person.pose("cheer" if at < 1.6 and not show_.is_empty() else "stand", d if page.f.game.settings.motion else 0.0)
		if not (at < 1.6 and not show_.is_empty()): person.arm.rotation = -1.25 - 0.35 * bend() - (0.9 * (1.0 - since / 0.25) if since < 0.25 else 0.0)
		var to := far(l.gap) if l and l.state == "fight" else far(0.72); if l and l.state == "fight": to += Vector2(sin(t * (9.0 if l.runs else 3.0)) * (14.0 if l.runs else 6.0), cos(t * 5.0) * 4.0)
		where = where.lerp(to, 1.0 - exp(-d * 7.0))
	func _draw() -> void:
		var id: String = Fishing.waters[page.f.water].id; var c: Array = LANDS[id]; var w := size.x; var h := size.y; var y := sea(); var cave := id == "cave"; _band(0, y, Color(c[0]), Color(c[1])); var hill := func(base: float, up: float, s: float, col: Color) -> void:
			var v := PackedVector2Array([Vector2(0, y)]); for i in 41: var x := i / 40.0; v.append(Vector2(w * x, y - base - up * (0.5 + 0.5 * sin(x * s + base)) - up * 0.3 * sin(x * s * 2.7)))
			v.append(Vector2(w, y)); draw_colored_polygon(v, col)
		if id == "sea":
			draw_texture_rect(Pal.glow_tex(), Rect2(w * 0.60, y - h * 0.46, h * 0.5, h * 0.5), false, Color(1, 0.96, 0.75, 0.9)); draw_circle(Vector2(w * 0.60 + h * 0.25, y - h * 0.21), h * 0.05, Color("fff6d0"), true, -1, true)
			var b := Vector2(w * 0.86, y - 2); draw_colored_polygon(PackedVector2Array([b + Vector2(-22, -6), b + Vector2(22, -6), b + Vector2(15, 4), b + Vector2(-15, 4)]), Color("7a4a30")); draw_colored_polygon(PackedVector2Array([b + Vector2(1, -40), b + Vector2(22, -10), b + Vector2(1, -10)]), Color("f4ead8")); draw_colored_polygon(PackedVector2Array([b + Vector2(-2, -34), b + Vector2(-17, -10), b + Vector2(-2, -10)]), Color("d9483f"))
		elif cave:
			hill.call(h * 0.05, h * 0.10, 9.0, Color(c[2])); var i := 0; for x: float in [0.08, 0.22, 0.31, 0.47, 0.58, 0.74, 0.83, 0.95]: i += 1; var z := h * (0.08 + 0.16 * Pal.hash1(i * 3.3)); draw_colored_polygon(PackedVector2Array([Vector2(w * x - z * 0.25, 0), Vector2(w * x + z * 0.25, 0), Vector2(w * x, z)]), Color(c[3]))
			for q: Array in [[0.55, 0.0, 1.0], [0.60, 0.02, 0.6], [0.90, 0.0, 1.2], [0.96, 0.01, 0.7]]: var m := Vector2(w * q[0], y - 3 - h * q[1]); var s: float = h * 0.035 * q[2]; draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2(s, s) * 4.0, Vector2(s, s) * 8.0), false, Color(0.35, 0.95, 0.90, 0.5)); draw_rect(Rect2(m.x - s * 0.2, m.y - s, s * 0.4, s * 1.2), Color("cfe9e4")); draw_colored_polygon(PackedVector2Array([m + Vector2(-s, -s), m + Vector2(-s * 0.6, -s * 1.7), m + Vector2(s * 0.6, -s * 1.7), m + Vector2(s, -s)]), Color("5fe0d2"))
		else:
			if id == "lake": var v := PackedVector2Array([Vector2(0, y)]); for q: Array in [[0.0, 0.16], [0.12, 0.30], [0.22, 0.20], [0.40, 0.40], [0.54, 0.22], [0.68, 0.34], [0.84, 0.18], [1.0, 0.30]]: v.append(Vector2(w * q[0], y - h * q[1]))
			hill.call(h * 0.10, h * 0.09, 7.0, Color(c[2]).lerp(Color(c[1]), 0.30)); 
			if id == "lake": for q: Array in [[0.40, 0.36, 0.24], [0.72, 0.30, 0.20], [0.12, 0.27, 0.18]]: var m := Vector2(w * q[0], y - h * q[1]); var s: float = w * q[2]; draw_colored_polygon(PackedVector2Array([m, m + Vector2(s, h * q[1]), m + Vector2(-s, h * q[1])]), Color(c[2])); draw_colored_polygon(PackedVector2Array([m, m + Vector2(s * 0.24, h * q[1] * 0.24), m + Vector2(s * 0.05, h * q[1] * 0.18), m + Vector2(-s * 0.08, h * q[1] * 0.28), m + Vector2(-s * 0.24, h * q[1] * 0.24)]), Color("f3f6fb"))
			hill.call(h * 0.03, h * 0.07, 5.0, Color(c[2]) if id == "river" else Color(c[3])); for i in 15: var x := w * (0.02 + 0.07 * i + 0.03 * Pal.hash1(i * 2.7)); var z := h * (0.09 + 0.07 * Pal.hash1(i * 4.9)); var g := Color(c[3]).darkened(0.12 * Pal.hash1(i * 1.9)); for j in 3: var u := y - 2 - z * 0.26 * j; draw_colored_polygon(PackedVector2Array([Vector2(x - z * (0.30 - 0.06 * j), u), Vector2(x + z * (0.30 - 0.06 * j), u), Vector2(x, u - z * 0.46)]), g)
		_band(y, h, Color(c[4]), Color(c[5])); draw_rect(Rect2(0, y, w, 2), Color(1, 1, 1, 0.35))
		# the dock
		var e := w * 0.27; for x: float in [0.05, 0.24]: draw_rect(Rect2(w * x, y - 4, 9, h * 0.22), Pal.WOOD_D); draw_rect(Rect2(w * x, y - 4, 3, h * 0.22), Pal.WOOD)
		draw_rect(Rect2(-4, y - 8, e + 4, 13), Pal.WOOD_D); draw_rect(Rect2(-4, y - 8, e + 4, 7), Pal.WOOD_L); var x := 16.0; while x < e: draw_rect(Rect2(x, y - 8, 1.6, 7), Pal.WOOD_D); x += 19.0
	func _band(a: float, b: float, c: Color, d: Color) -> void: draw_polygon(PackedVector2Array([Vector2(0, a), Vector2(size.x, a), Vector2(size.x, b), Vector2(0, b)]), PackedColorArray([c, c, d, d]))


	func _over() -> void:
		var l := page.line; var y := sea(); var w := size.x; var h := size.y; var o := top; var now := l.state if l and not l.over() else ""
		for i in 16: var u := Pal.hash1(i * 2.9); var q := Vector2(fposmod(w * Pal.hash1(i * 5.7) + t * (5.0 + 9.0 * u), w + 60.0) - 30.0, y + 10.0 + (h - y - 16.0) * u); o.draw_line(q, q + Vector2(14.0 + 22.0 * u, 0), Color(1, 1, 1, 0.10 + 0.08 * sin(t * 1.5 + i)), 1.6, true)
		for i in 3: var s := 1.0 if i != 1 else -1.0; var u := fposmod(t * (0.028 + 0.012 * i) + i * 0.37, 1.0); FishArt.paint(o, Fishing.of(page.f.water)[i], Vector2(w * (u if s > 0.0 else 1.0 - u) * 1.2 - w * 0.1, h * (0.80 + 0.06 * i)), 34.0 + 12.0 * i, 0.0, Color(0.02, 0.06, 0.13, 0.22), sin(t * 4.0 + i), s < 0.0)
		# the rod, from the hand, and the line
		var hand := person.position + Vector2(9.0, -14.0) * person.scale.x; var tip := rod(); var on := now != ""; if since < 0.25: tip = tip.lerp(Vector2(size.x * 0.06, y - h * 0.42), 1.0 - since / 0.25)
		var mid := hand.lerp(tip, 0.55) + Vector2(-6, -10 - 26.0 * bend()); o.draw_polyline(_bow(hand - (tip - hand) * 0.12, mid, tip), Pet.EDGE, 6.0, true); o.draw_polyline(_bow(hand - (tip - hand) * 0.12, mid, tip), Color("b98553"), 3.4, true)
		if on:
			var float_ := where; if since < 0.55: var u := clampf((since - 0.15) / 0.40, 0.0, 1.0); float_ = tip.lerp(far(0.72), u) - Vector2(0, sin(u * PI) * h * 0.14); where = far(0.72)
			var tight := now == "fight"; var hot := l.strain if tight else 0.0; o.draw_polyline(_bow(tip, tip.lerp(float_, 0.5) + Vector2(0, 0 if tight else h * 0.07), float_), Color(1, 1, 1, 0.8).lerp(Color("ff4038"), smoothstep(0.35, 0.8, hot)), 1.6 + 1.2 * hot, true)
			if tight:
				var c := l.catch_; var big := 58.0 + 54.0 * float(c.u) + 16.0 * int(c.fish.get("rare", 0)); FishArt.paint(o, c.fish, float_ + Vector2(big * 0.36, 9), big, 0.10 * sin(t * 10.0), Color(0.02, 0.05, 0.11, 0.72), sin(t * (16.0 if l.runs else 7.0)), true)
				if l.runs: for i in 7: var a := -PI * (0.1 + 0.8 * Pal.hash1(i * 3.1 + floorf(t * 9.0))); o.draw_circle(float_ + Vector2.from_angle(a) * (8.0 + 20.0 * fmod(t * 3.0 + i * 0.3, 1.0)), 2.4, Color(0.9, 0.97, 1.0, 0.8), true, -1, true)
			else:
				var bob := 2.4 * sin(t * 2.4); var under := now == "bite"; _rings(float_, t, 0.5); if under: float_.y += 7.0 + 2.0 * sin(t * 30.0)
				if since >= 0.55: FishArt.paint(o, {look = ["fish", 0.28, "", "", "", ""]}, float_ + Vector2(52.0 if not under else 26.0, 24), 46.0, 0.0, Color(0.02, 0.05, 0.11, 0.42 if l.left < 1.0 or under else 0.0), sin(t * 6.0), true)
				o.draw_circle(float_ + Vector2(0, bob - 4), 6.6, Pet.EDGE, true, -1, true); o.draw_circle(float_ + Vector2(0, bob - 4), 5.2, Color("f6f1df"), true, -1, true); if not under: o.draw_colored_polygon(_half(float_ + Vector2(0, bob - 4), 5.2), Color("e2362f")); o.draw_line(float_ + Vector2(0, bob - 9), float_ + Vector2(0, bob - 15), Pet.EDGE, 2.0, true)
				if under: var z := Vector2(float_.x, float_.y - 46.0 - 4.0 * absf(sin(t * 12.0))); o.draw_string_outline(Kit.sans(true), z + Vector2(-20, 14), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 40, 10, Pet.EDGE); o.draw_string(Kit.sans(true), z + Vector2(-20, 14), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 40, Color("ffd45e"))
		if splash < 0.5: for i in 9: var a := -PI * (0.12 + 0.76 * i / 8.0); var u := splash / 0.5; o.draw_circle(where + Vector2.from_angle(a) * 46.0 * u + Vector2(0, 40.0 * u * u), 3.2 * (1.0 - u) + 0.6, Color(0.92, 0.98, 1.0, 1.0 - u), true, -1, true)
		if now == "fight": _gauge(l)
		if at < 9.0 and not show_.is_empty() or not page.got.is_empty() and page.got == show_: _card(show_)
	static func _bow(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in 13: var u := i / 12.0; v.append(a.lerp(b, u).lerp(b.lerp(c, u), u))
		return v
	static func _half(m: Vector2, r: float) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in 13: v.append(m + Vector2.from_angle(PI + PI * i / 12.0) * r)
		return v
	func _rings(m: Vector2, u: float, a: float) -> void: for i in 2: var s := fmod(u * 0.6 + i * 0.5, 1.0); top.draw_set_transform(m, 0.0, Vector2(1.0, 0.34)); top.draw_arc(Vector2.ZERO, 8.0 + 26.0 * s, 0, TAU, 30, Color(1, 1, 1, a * (1.0 - s)), 2.0, true); top.draw_set_transform(Vector2.ZERO)
	## How much the line still takes.
	func _gauge(l: Fishing.Pull) -> void:
		var r := Rect2(size.x * 0.5 - minf(size.x * 0.40, 170.0), 14, minf(size.x * 0.80, 340.0), 16); var c := Pal.GOOD.lerp(Pal.BEST, smoothstep(0.2, 0.55, l.strain)).lerp(Color("ff3b34"), smoothstep(0.5, 0.75, l.strain)); if l.strain > 0.66: r.position.x += 2.0 * sin(t * 50.0)
		top.draw_style_box(Kit.flat(Color(0.03, 0.02, 0.03, 0.80), 11), r.grow(4)); if l.strain > 0.02: top.draw_style_box(Kit.flat(c, 8), Rect2(r.position, Vector2(maxf(16.0, r.size.x * minf(1.0, l.strain)), r.size.y)))
	func _card(x: Dictionary) -> void:
		var u := minf(at / 0.45, 1.0); var ease_ := 1.0 - pow(1.0 - u, 3.0); var m := where.lerp(Vector2(size.x * 0.5, size.y * 0.40), ease_); var o := top; o.draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.015, 0.02, 0.66 * ease_)); var rare := int(x.fish.get("rare", 0)); var warm := [Color("8fb7d9"), Color("ffc24a"), Color("ff6b62")][rare] as Color
		PrestigePage.rays(o, m, minf(size.x * 0.44, size.y * 0.44) * ease_, t * 0.25, 0.30 if rare == 0 else 0.55); o.draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2(150, 110) * ease_, Vector2(300, 220) * ease_), false, Color(warm, 0.55)); FishArt.paint(o, x.fish, m, minf(size.x * 0.56, size.y * (0.78 if not x.boot else 0.40)) * (0.4 + 0.6 * ease_), -0.12 + 0.05 * sin(t * 2.0), Color.TRANSPARENT, sin(t * 5.0))
		if u < 1.0: return
		var w := size.x; var line_ := func(s: String, y: float, z: int, c: Color, bold := true) -> void: o.draw_string_outline(Kit.sans(bold), Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, z, 7, Color(0.03, 0.015, 0.02, 0.85)); o.draw_string(Kit.sans(bold), Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, z, c)
		var ui := Fishing.ui; if x.boot: line_.call(ui.boot, size.y - 58, 24, Pal.CREAM); line_.call(ui.boot_line % int(Fishing.num.boot_bait), size.y - 30, 15, Pal.MUTED); return
		if x.new or x.best: line_.call(ui.new + "  ·  " + ui.gain % int(Fishing.num.gain) if x.new else ui.best, 30, 16, Color("ffd45e"))
		line_.call("%s, %s" % [x.fish.name, Fishing.weight(x.kg)], size.y - 44, 22, Pal.CREAM); var pays: String = ui.pays % Kit.cash(x.gold); if x.up > 0: pays += "  ·  " + ui.up % x.up + _more(x.up)
		line_.call(pays, size.y - 18, 15, Pal.COIN)
	func _more(n: int) -> String:
		for q: Dictionary in Fishing.waters: if int(q.level) == n: return "  ·  " + Fishing.ui.up_water % q.name
		return ""


## Every fish there is, by water. What you have not caught is a dark shape.
class Book extends VBoxContainer:
	func setup(page: FishPage) -> void:
		var f := page.f; add_theme_constant_override("separation", 10); var ui := Fishing.ui; add_child(Kit.text(ui.count % [f.have.size(), Fishing.all.size()], 18, Pal.CREAM, "bold")); var l := Kit.wrap(ui.book_line % [int(Fishing.num.gain), f.gain()], 14, Pal.MUTED); l.size.x = page.panels.page.x; add_child(l)
		var all := Kit.col(8); for w in Fishing.waters.size():
			all.add_child(Kit.text(Fishing.waters[w].name + ("" if f.reached(w) else "  ·  " + ui.opens % int(Fishing.waters[w].level)), 16, Pal.CREAM, "bold")); var g := GridContainer.new(); g.columns = 2 if Phone.tall_ or page.panels.page.x < 700.0 else 3; for k: String in ["h_separation", "v_separation"]: g.add_theme_constant_override(k, 8)
			for x: Dictionary in Fishing.of(w): g.add_child(Entry.new(f, x))
			all.add_child(g)
		var bar := page.panels._scroll(all, clampf(page.panels.page.y - 190.0, 160.0, 560.0)); bar.name = "FishList"; add_child(bar)
		var b := Kit.button(Hud.words.get("back_word", "Back"), "soft", 16); b.name = "FishBack"; b.custom_minimum_size.y = 52; b.pressed.connect(page._book.bind(false)); add_child(b)
class Entry extends PanelContainer:
	func _init(f: Fishing, x: Dictionary) -> void:
		var had: Array = f.have.get(x.id, []); add_theme_stylebox_override("panel", Kit.flat(Pal.CARD if not had.is_empty() else Color("171416"), 9, Color.TRANSPARENT, 8, 8)); size_flags_horizontal = SIZE_EXPAND_FILL; mouse_filter = MOUSE_FILTER_PASS; var v := Kit.col(2); v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v); var pic := FishArt.new(x, Vector2(96, 54), had.is_empty()); pic.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(pic)
		var name_ := PageBits.centred(Kit.text(x.name if not had.is_empty() else "???", 15, Pal.CREAM if not had.is_empty() else Pal.FAINT, "bold")); v.add_child(name_); var rare: String = Fishing.ui.rare[int(x.rare)]
		v.add_child(PageBits.centred(Kit.text(("×%s, best %s" % [Goals.count(had[0]), Fishing.weight(had[1])]) if not had.is_empty() else rare if rare != "" else Fishing.ui.unknown, 14, Pal.MUTED)))
