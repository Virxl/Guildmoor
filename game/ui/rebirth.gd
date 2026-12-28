class_name Rebirth extends Control
## The rebirth itself, over the whole screen: the statue of who you were, one trait for the child, and then the maker of characters (Start) for the child. Nothing has happened to the game until `done` says so.

signal done(trait_: String, child: Dictionary)      # nobody, if you went back
var game: Game
var family: Family
var page := 0
var pick := ""
var veil := ColorRect.new()
var box := Kit.col(12)
var frame := Kit.pad(box, 16, 16, 16, 16)        # it keeps to the glass, however long a line is before it wraps
var maker: Start
var child := {}
var cards: Array[Card] = []
var back_: Button; var next_: Button
var over := false


func setup(g: Game) -> void:
	game = g; family = g.feature("family"); mouse_filter = MOUSE_FILTER_STOP; veil.color = Color(0.028, 0.012, 0.013, 0.86); veil.set_anchors_preset(PRESET_FULL_RECT); veil.mouse_filter = MOUSE_FILTER_IGNORE; add_child(veil); frame.mouse_filter = MOUSE_FILTER_IGNORE; add_child(frame); frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT); child = family.child(); resized.connect(_fit); show_page(0)
func _fit() -> void:
	var e := Phone.edge; var side := maxf(16.0, (size.x - 520.0) / 2.0); for q: Array in [["left", side], ["right", side], ["top", e.y + 16.0], ["bottom", e.w + 16.0]]: frame.add_theme_constant_override("margin_" + q[0], int(q[1]))


func show_page(n: int) -> void:
	page = n; for c in box.get_children(): box.remove_child(c); c.queue_free()
	cards.clear(); frame.visible = n < 2; if n == 0: _farewell()
	elif n == 1: _traits()
	else: _maker()
	_fit(); if n < 2 and game.settings.motion: box.modulate.a = 0.0; create_tween().tween_property(box, "modulate:a", 1.0, 0.25)
func _title(a: String, b := "") -> void: box.add_child(PageBits.down()); box.add_child(PageBits.centred(Kit.wrap(a, 30, Color("fff3d6"), "serif"))); if b != "": box.add_child(PageBits.centred(Kit.wrap(b, 16, Pal.MUTED)))
func _foot(no: String, on: String) -> void:
	box.add_child(PageBits.down()); var h := Kit.row(12); box.add_child(h); back_ = Kit.button(no, "soft", 17); back_.pressed.connect(back); next_ = Kit.button(on, "go", 19); next_.pressed.connect(go_on)
	for b: Button in [back_, next_]: b.custom_minimum_size.y = 56; b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b)
	next_.size_flags_stretch_ratio = 1.6


func _farewell() -> void:
	var ui := Family.ui; var q := family.self_now(); var gold := Family.golden(q); _title(ui.farewell % q.name, ui.farewell_gold if gold else ui.farewell_line)
	var tall := clampf(size.y * 0.40, 200.0, 330.0); var see := Control.new(); see.custom_minimum_size.y = tall; see.clip_contents = true; box.add_child(see); var land := Start.Vale.new(0.2); land.set_anchors_preset(PRESET_FULL_RECT); see.add_child(land); var s := Statue.Stand.new(q, Vector2(100, tall), tall / 64.0, tall * 0.07); s.set_anchors_and_offsets_preset(PRESET_FULL_RECT); see.add_child(s)
	var v := Kit.col(4); v.add_child(PageBits.centred(Kit.text(q.name, 23, Pal.CREAM, "serif"))); v.add_child(PageBits.centred(Kit.text(ui.days[0 if q.days == 1 else 1] % q.days, 15, Pal.MUTED)))
	for d: String in Family.deeds(q, game.content.weeks).slice(0, 4): v.add_child(PageBits.centred(Kit.text(d, 16, Pal.GOLD_L)))
	box.add_child(PageBits.box(v, 14, 12)); _foot(ui.not_yet, ui.next)


func _traits() -> void:
	var ui := Family.ui; _title(ui.pick, ui.pick_line)
	for k in family.offers(): var c := Card.new(Family.trait_(k), family.level(k)); c.pressed.connect(func() -> void: Phone.buzz("turn"); pick = k; _show()); box.add_child(c); cards.append(c)
	_foot(game.first.maker.back, ui.next); _show()
func _show() -> void:
	for c in cards: c.put(c.id == pick)
	next_.disabled = pick == ""


## The child, with the maker every character comes from.
func _maker() -> void:
	maker = Start.new(); add_child(maker); maker.size = size; maker.set_anchors_and_offsets_preset(PRESET_FULL_RECT); maker.heir = true; maker.setup(game, []); maker.who = child; maker.chosen.connect(_said); maker.open("maker")
func _said(what: String, who: Dictionary) -> void:
	child = who; if what == "heir": _finish(pick)
	else: maker.queue_free(); maker = null; show_page(1)


func go_on() -> void:
	if over or page > 1 or (page == 1 and pick == ""): return
	Phone.buzz("tap"); show_page(page + 1)
func back() -> void:
	if over: return
	if page == 2: maker._step_back()
	elif page == 1: show_page(0)
	else: _finish("")
func _finish(k: String) -> void: if not over: over = true; done.emit(k, child)


## One trait to choose.
class Card extends Button:
	var id := ""; var on := false
	func _init(t: Dictionary, had: int) -> void:
		id = t.id; name = "Trait_" + id; custom_minimum_size.y = 84 if had == 0 else 104; for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		var h := FamilyPage.trait_row(t.merged({name = t.name}), 1); if had > 0: h.get_child(1).add_child(Kit.wrap(Family.ui.has % Family.says(id, had), 14, Pal.MUTED))
		PageBits.fill(self, h, 16, 10); PageBits.through(h)
	func put(yes: bool) -> void: on = yes; queue_redraw()
	func _draw() -> void:
		var s := Kit.flat(Color("362f30") if on else Color("231e1f"), 8, Pal.EMBER if on else Color("5d5254")); if on: s.set_border_width_all(2)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
