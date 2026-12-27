class_name Market
## The shop, the Town pass and the looks belong together: on a phone held upright they are three tabs of one sheet, and the bar on top of the screen opens the first two from everywhere.

const ALL: Array[String] = ["store", "pass", "look"]


## Whether there is such a page now. The shop waits for the first raid or prestige: until then there is nobody to dress up for.
static func has(g: Game, k: String) -> bool:
	match k:
		"store": return Store.shop().open() and (g.rules.rank > 0 or not g.road.is_empty())
		"pass": var p := g.feature("pass") as TownPass; return p != null and p.open()
	return true
## Whether something waits there.
static func waits(g: Game, k: String) -> bool: return k == "pass" and has(g, k) and not (g.feature("pass") as TownPass).waiting().is_empty()
static func word(k: String) -> String: return TownPass.ui.tab if k == "pass" else Wardrobe.word("store" if k == "store" else "title")


## The head of one of the three pages: the name, or the tabs if there is more than one.
static func head(p: Panels, now: String, sub := "") -> void:
	p._head(word(now), sub); var there := ALL.filter(func(k: String) -> bool: return k == now or has(p.game, k)); if not Phone.tall_ or there.size() < 2: return
	var names := p.body.get_child(-1).get_child(0); var old := names.get_child(0); names.remove_child(old); old.queue_free(); var h := Kit.row(24); h.name = "Market"; names.add_child(h); names.move_child(h, 0)
	for k: String in there:
		var t := GuildBits.Tab.new(word(k), k == now); t.put(k != now and waits(p.game, k)); h.add_child(t); if k == now: continue
		t.pressed.connect(func() -> void: Phone.buzz("tap"); p.wants.emit("sound", "page"); p.open(k))


## One of the two buttons in the bar on top.
class Quick extends Button:
	var kind := ""; var word_ := ""; var mark := false
	func _init(k: String) -> void:
		kind = k; name = "Quick_" + k; word_ = Hud.words.phone.quick[k]; Hud._bare(self); focus_mode = FOCUS_NONE; size = Vector2(50, 50); custom_minimum_size = size; tooltip_text = Market.word(k); visible = false; button_down.connect(queue_redraw); button_up.connect(queue_redraw)
	func put(g: Game) -> void:
		visible = Phone.tall_ and Market.has(g, kind); var m := Market.waits(g, kind); if m != mark: mark = m; queue_redraw()
	func _draw() -> void:
		draw_style_box(Kit.flat(Color("483e40") if button_pressed else Color("352d2f"), 9, Color("584d4f")), Rect2(1, 1, 48, 48)); var m := Vector2(25, 18)
		if kind == "store":        # a stall
			draw_rect(Rect2(m + Vector2(-10, 0), Vector2(20, 11)), Color("8a5a34")); draw_rect(Rect2(m + Vector2(-7, 1), Vector2(14, 5)), Color("2a1a12"))
			for i in 4: var x := -12.0 + 6.0 * i; var c := Color("d9583f") if i % 2 == 0 else Color("fff0d2"); draw_colored_polygon(PackedVector2Array([m + Vector2(x * 0.8, -11), m + Vector2((x + 6.0) * 0.8, -11), m + Vector2(x + 6.0, -2), m + Vector2(x, -2)]), c); draw_circle(m + Vector2(x + 3.0, -2), 3.0, c, true, -1, true)
		else:        # a ticket with a star
			draw_colored_polygon(PackedVector2Array([m + Vector2(-13, -9), m + Vector2(13, -9), m + Vector2(13, -3), m + Vector2(10, 0), m + Vector2(13, 3), m + Vector2(13, 9), m + Vector2(-13, 9), m + Vector2(-13, 3), m + Vector2(-10, 0), m + Vector2(-13, -3)]), Pal.EMBER); draw_colored_polygon(Transform2D(0.0, m) * Kit.star(Vector2.ZERO, 7.0, 0.45), Color("7a4312"))
		draw_string(Kit.sans(true), Vector2(0, 44), word_, HORIZONTAL_ALIGNMENT_CENTER, 50, 14, Pal.CREAM)
		if mark: draw_circle(Vector2(44, 6), 6.5, Pal.INK, true, -1, true); draw_circle(Vector2(44, 6), 5.0, Color("e8383f"), true, -1, true)
