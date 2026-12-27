class_name LookPage extends VBoxContainer
## The page Looks: how you, your pet, your town and your name look. On top or at the left you see it at once, below or beside it is what there is to choose.
## A look that is yours is worn with one click. One that is not can be tried on here, and the page says plainly where it comes from.

const WIDE := 880.0                  # the window on the PC
const SEE := 300.0                   # how wide the picture is there
var w: Wardrobe
var panels: Panels
var tab := "you"
var trying := ""                     # a look that is only tried on
var geared := false                  # the picture shows your equipment
var night := false                   # and the town at night
var scene := Scene.new()
var tabs: Container
var list := Kit.col(10)
var bar: ScrollContainer
var line := Kit.wrap("", 14, Pal.MUTED)
var way := Kit.button("", "soft", 14)        # to the shop or to the pass
var turn := Kit.button("", "soft", 14)       # equipment, day and night
var foot := Kit.col(4)
var tiles: Array[Tile] = []
var seen := -1


func setup(of: Wardrobe, p: Panels) -> void:
	w = of; panels = p; add_theme_constant_override("separation", 10 if not Phone.tall_ else 8); Market.head(p, "look", Wardrobe.word("sub") if not Phone.tall_ else ""); var head: Control = p.body.get_child(-1); p.body.move_child(head, 0)
	if p.last is Dictionary: tab = str(p.last.get("tab", tab)); trying = str(p.last.get("try", ""))
	if trying != "": tab = _tab_of(str(Wardrobe.look(trying).get("slot", "")))
	if not Phone.tall_: p.custom_minimum_size.x = WIDE
	_dusk()
	turn.custom_minimum_size = Vector2(0, Phone.tall(34.0)); way.custom_minimum_size.y = Phone.tall(36.0); way.size_flags_horizontal = SIZE_SHRINK_BEGIN; line.size_flags_horizontal = SIZE_EXPAND_FILL
	turn.pressed.connect(func() -> void: Phone.buzz("turn"); if tab == "town": night = not night; _show() else: geared = not geared; _show())
	way.pressed.connect(func() -> void: panels.open("store" if Wardrobe.source(Wardrobe.look(trying))[0] == "product" else "pass"))
	bar = p._scroll(list, 120.0); bar.size_flags_vertical = SIZE_EXPAND_FILL; bar.size_flags_horizontal = SIZE_EXPAND_FILL; bar.get_v_scroll_bar().custom_minimum_size.x = 5
	var room := _room()
	if Phone.tall_: _below(room)
	else: _beside(room)
	Store.shop().changed.connect(_later); _open(tab)
func _exit_tree() -> void: if Store.shop().changed.is_connected(_later): Store.shop().changed.disconnect(_later)
func _later() -> void: if is_inside_tree(): _open.call_deferred(tab, false)
## How tall this page may be: the window minus what is round it.
func _room() -> float:
	if Phone.tall_: return panels.page.y - 58.0
	var g := panels.glass(); return clampf(g.y - (28.0 if Phone.on else 112.0 if w.game.settings.strip else 44.0) - (30.0 if Phone.on else 52.0) - (44.0 if Phone.on else 62.0) - 12.0, 230.0, 520.0)
func _below(room: float) -> void:
	custom_minimum_size.y = room; var z := Vector2(panels.page.x, clampf(room * 0.36, 190.0, 400.0)); scene.setup(self, z); add_child(scene); scene.add_child(turn); turn.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 8); turn.grow_horizontal = GROW_DIRECTION_BEGIN; turn.grow_vertical = GROW_DIRECTION_END
	var info := Kit.row(8); info.custom_minimum_size.y = 46.0; line.size_flags_vertical = SIZE_SHRINK_CENTER; way.size_flags_vertical = SIZE_SHRINK_CENTER; info.add_child(line); info.add_child(way); add_child(info); tabs = Kit.row(0); add_child(tabs); add_child(bar); add_child(foot)
func _beside(room: float) -> void:
	var h := Kit.row(18); h.custom_minimum_size.y = room; add_child(h); var a := Kit.col(8); a.custom_minimum_size.x = SEE; h.add_child(a); scene.setup(self, Vector2(SEE, room - 104.0)); a.add_child(scene)
	var two := Kit.row(8); a.add_child(two); two.add_child(turn); two.add_child(way); two.custom_minimum_size.y = Phone.tall(36.0); turn.size_flags_vertical = SIZE_SHRINK_CENTER; a.add_child(line); var b := Kit.col(10); b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b); tabs = Kit.row(24); b.add_child(tabs); b.add_child(bar); b.add_child(foot)


static func _tab_of(slot: String) -> String:
	for t: Dictionary in Wardrobe.data.tabs: if slot in t.slots: return t.id
	return "you"
func _slots() -> Array:
	for t: Dictionary in Wardrobe.data.tabs: if t.id == tab: return t.slots
	return []
## The looks of a slot this page shows.
func _shown(slot: String) -> Array: return Wardrobe.of_slot(slot).filter(w.shown)


## fresh: a tab was chosen, so the list starts at its top and nothing is tried on any more.
func _open(t: String, fresh := true) -> void:
	if t != tab: trying = ""; geared = false
	tab = t; seen = w.serial; for c in tabs.get_children() + list.get_children() + foot.get_children(): c.get_parent().remove_child(c); c.queue_free()
	tiles.clear(); if trying != "" and w.has(trying): trying = ""
	for q: Dictionary in Wardrobe.data.tabs:
		if q.slots.any(func(s: String) -> bool: return not _shown(s).is_empty()) or q.id == "you":
			var b := GuildBits.Tab.new(q.name, q.id == tab); b.pressed.connect(func() -> void: Phone.buzz("tap"); panels.wants.emit("sound", "page"); _open(q.id)); if Phone.tall_: b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 18)
			tabs.add_child(b)
	if tab == "you": _you()
	for s: String in _slots(): _grid(s)
	if Store.shop().open() and not Phone.tall_: var l := Kit.button(Wardrobe.word("shop_line"), "quiet", 14); l.custom_minimum_size.y = Phone.tall(32.0); l.size_flags_horizontal = SIZE_SHRINK_BEGIN; l.pressed.connect(func() -> void: panels.open("store")); foot.add_child(l)
	foot.visible = foot.get_child_count() > 0; if fresh: bar.scroll_vertical = 0
	_show()


## A slot as cards: plain first, then every look.
func _grid(slot: String) -> void:
	var all := _shown(slot); if all.is_empty(): return
	if _slots().size() > 1: list.add_child(Kit.text(Wardrobe.data.slots[slot], 16, Pal.CREAM, "bold"))
	var room := panels.page.x if Phone.tall_ else WIDE - SEE - 90.0; var text := slot in ["name", "title"]; var cols := maxi(3, int(room / 150.0)) if not text else maxi(2, int(room / 200.0)); var pic := Vector2(96, 92) if not text else Vector2(150, 34)
	var g := PageBits.Tiles.new(cols, pic.y + (52.0 if not text else 34.0), 10.0 if not Phone.tall_ else 9.0); g.size_flags_horizontal = SIZE_EXPAND_FILL; var cards: Array[Control] = []
	for l: Dictionary in [{id = "", slot = slot, n = 0, name = Wardrobe.word("plain")}] + all: var c := Tile.new(self, l, pic); c.pressed.connect(func() -> void: _choose(l)); cards.append(c); tiles.append(c)
	list.add_child(g); g.put(cards)
func _choose(l: Dictionary) -> void:
	if l.id == "" or w.has(l.id): trying = ""; w.wear(l.slot, l.id); Phone.buzz("turn"); panels.wants.emit("sound", "tick"); panels.wants.emit("save", null)
	else: trying = "" if trying == l.id else str(l.id); Phone.buzz("tap")
	if trying == l.id or (l.id != "" and w.wears(l.id)): _dusk(l)
	_show()
## Lights are shown by night.
func _dusk(l := Wardrobe.look(trying)) -> void: if l.get("slot", "") == Wardrobe.MANY and int(l.n) in [1, 6, 8, 10]: night = true


## The number of a slot in the picture: what is worn, and what is tried on.
func number(slot: String) -> int:
	var n := w.worn(slot); if trying == "": return n
	var l := Wardrobe.look(trying); if l.slot != slot: return n
	return n | 1 << (int(l.n) - 1) if slot == Wardrobe.MANY else int(l.n)


func _show() -> void:
	seen = w.serial; for t in tiles: t.show_()
	scene.show_(tab); var gear: Dictionary = (w.game.feature("armory") as Armory).gear(); turn.visible = tab == "town" or (tab in ["you", "cloak"] and gear.values().any(func(x: Variant) -> bool: return float(x) > 0.0 if x is int or x is float else x != null))
	turn.text = Wardrobe.word("day" if night else "night") if tab == "town" else Wardrobe.word("gear_off" if geared else "gear_on")
	var l := Wardrobe.look(trying); var s := Wardrobe.source(l); way.visible = trying != "" and (s[0] != "product" or Store.shop().open())
	if trying != "": line.text = "%s %s" % [Wardrobe.word("trying"), Wardrobe.from_line(l)]; way.text = Wardrobe.word("to_product" if s[0] == "product" else "to_pass")
	else:
		line.text = ""; for t: Dictionary in Wardrobe.data.tabs: if t.id == tab: line.text = t.get("line", "")
		if tab == "pet" and (w.game.feature("pets") as Pets).with == "": line.text = Wardrobe.word("no_pet")
	if Phone.tall_: line.get_parent().visible = line.text != ""


# ---- what you were made with

func _you() -> void:
	for key: String in Wardrobe.data.you:
		var name_: String = Wardrobe.data.you[key]; var many: int = Wardrobe.BASE[key]; var cols: Array[Color] = []
		match key: 
			"skin": cols = Pal.SKINS
			"tint": cols = Pal.HAIRS
			"cloak": cols = Pal.CLOAKS
			"flame": cols = Pal.FLAMES
		if cols.is_empty():
			var h := Kit.row(8); var l := Kit.text(name_, 15); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); h.add_child(Kit.push()); var n := Kit.text("", 14, Pal.MUTED); n.custom_minimum_size.x = 58; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.size_flags_vertical = SIZE_SHRINK_CENTER
			var say := func() -> void: n.text = Wardrobe.word("of") % [int(w.game.me[key]) + 1, many]
			for d: int in [-1, 1]: var a := Kit.Arrow.new(d); a.custom_minimum_size = Vector2(52, Phone.tall(36.0)); a.size_flags_vertical = SIZE_SHRINK_CENTER; a.set_meta("key", key); a.pressed.connect(func() -> void: _pick(key, int(w.game.me[key]) + d); say.call()); h.add_child(a); if d < 0: h.add_child(n)
			say.call(); list.add_child(h); continue
		var v := Kit.col(6); v.add_child(Kit.text(name_, 15)); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", int(clampf((panels.page.x - 364.0) / 7.0, 3.0, 9.0)) if Phone.tall_ else 9); f.add_theme_constant_override("v_separation", 9); v.add_child(f); list.add_child(v)
		for i in many: var b := Swatch.new(cols[i], int(w.game.me[key]) == i); b.set_meta("key", key); b.set_meta("i", i); b.pressed.connect(func() -> void: _pick(key, i); for o in f.get_children(): (o as Swatch).put(o.get_index() == i)); f.add_child(b)
func _pick(key: String, i: int) -> void: w.change(key, i); Phone.buzz("turn"); panels.wants.emit("sound", "tick"); panels.wants.emit("save", null); _show()


## A round spot of colour that can be chosen. The one you have gets a ring and a tick, so it is never shown by colour alone.
class Swatch extends Button:
	var c := Color.WHITE; var on := false
	func _init(col: Color, now_: bool) -> void:
		c = col; on = now_; custom_minimum_size = Vector2(44, 44); mouse_default_cursor_shape = CURSOR_POINTING_HAND; for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: s.connect(queue_redraw)
	func put(yes: bool) -> void: if yes != on: on = yes; queue_redraw()
	func _draw() -> void:
		var m := size / 2; draw_circle(m, 17, Pal.INK, true, -1, true); draw_circle(m, 15.5, c, true, -1, true); draw_arc(m, 13.0, PI * 1.05, PI * 1.7, 16, Color(1, 1, 1, 0.35), 2.0, true)
		if on: draw_arc(m, 20, 0, TAU, 40, Pal.EMBER, 2.4, true); draw_polyline(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(-1.5, 4.8), m + Vector2(6.5, -5)]), Pal.INK, 5.0, true); draw_polyline(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(-1.5, 4.8), m + Vector2(6.5, -5)]), Color.WHITE, 2.4, true)
		elif is_hovered() or has_focus(true): draw_arc(m, 20, 0, TAU, 40, Pal.CREAM, 1.6, true)


## One look as a card: a small picture, its name, and below it whether you wear it or where it comes from.
class Tile extends Button:
	var page: LookPage; var l := {}; var pic: Control; var name_ := Kit.text("", 15, Pal.CREAM, "bold"); var sub := Kit.text("", 14, Pal.MUTED); var was := ""; var text_ := false
	func _init(p: LookPage, of: Dictionary, z: Vector2) -> void:
		page = p; l = of; mouse_default_cursor_shape = CURSOR_POINTING_HAND; clip_contents = true; text_ = l.slot in ["name", "title"]; pic = LookPage.picture(p.w, l, z); add_child(pic); PageBits.through(pic)
		for x: Label in [name_, sub]: x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; x.clip_text = true; x.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; x.mouse_filter = MOUSE_FILTER_IGNORE; add_child(x)
		name_.text = l.name; name_.visible = not text_; resized.connect(_fit); set_meta("look", l.id)
	func _fit() -> void: pic.position = Vector2((size.x - pic.size.x) / 2.0, 4.0).round(); name_.position = Vector2(4, pic.size.y + 5.0); name_.size = Vector2(size.x - 8.0, 21); sub.position = Vector2(3, size.y - 24.0); sub.size = Vector2(size.x - 6.0, 20)
	func show_() -> void:
		var w := page.w; var mine: bool = l.id == "" or w.has(l.id); var on: bool = w.wears(l.id) if l.id != "" else w.worn(l.slot) == 0; var tried: bool = page.trying != "" and page.trying == l.id; var key := "%s %s %s" % [mine, on, tried]; if key == was: return
		was = key; Kit.card(self, on or tried); var s := Wardrobe.source(l); sub.text = Wardrobe.word("worn") if on else Wardrobe.word("yours") if mine and l.id != "" else "" if mine else str(Store.product(s[1]).get("name", "")) if s[0] == "product" else Wardrobe.word("pass") % int(s[1]); sub.add_theme_color_override("font_color", Pal.GOOD if on else Pal.MUTED); tooltip_text = "" if mine else Wardrobe.from_line(l); if sub.get_theme_font("font").get_string_size(sub.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > size.x - 6.0 and s[0] == "pass_1" and size.x > 1.0: sub.text = "Tier %s" % s[1]


# ---- the pictures. The shop shows the same

## You, as you look now, with another cloak or without your equipment.
static func you(w: Wardrobe, n := -1, gear := false) -> Person:
	var m: Dictionary = w.game.members()[0]; var look: Dictionary = m.look.duplicate(); look.trim = w.worn("cloak") if n < 0 else n; if not gear: look.erase("gear")
	return Person.new().setup("", m.cloak, m.flame, 0, look)
static func portrait(z: Vector2, p: Person, k: float) -> Control:
	var box := Control.new(); box.custom_minimum_size = z; box.size = z; box.clip_contents = true; box.mouse_filter = MOUSE_FILTER_IGNORE; var land := Start.Vale.new(0.16, z.y < 130.0); land.size = z; box.add_child(land); var pic := Person.Portrait.new(z, k, Vector2(z.x * 0.5 + 1.0 * k, z.y - 3.0 * k)); pic.size = z; box.add_child(pic); pic.show_person(p, 0.0, false); return box
## The small picture of a look. n 0 is plain.
static func picture(w: Wardrobe, l: Dictionary, z: Vector2) -> Control:
	var n := int(l.n)
	match str(l.slot):
		"cloak": return portrait(z, you(w, n), z.y / 36.0)
		"pet": var with := (w.game.feature("pets") as Pets).with; var q := Pet.Portrait.new(with if with != "" else "dog", z, n); return q
		"name": var c := PageBits.centred(Kit.text(w.game.me.name if w.game.me.name != "" else "You", 18, Wardrobe.PAINTS[n], "bold")); c.size = z; c.custom_minimum_size = z; c.clip_text = true; c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; return c
		"title": var c := PageBits.centred(Kit.text(l.name, 16, Pal.GOLD_L if n > 0 else Pal.MUTED)); c.size = z; c.custom_minimum_size = z; c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; return c
		"frame": return face(w, z, n)
	var t := Town_.new(); t.size = z; t.custom_minimum_size = z; t.small(str(l.slot), n); return t
## Your face in its frame.
static func face(w: Wardrobe, z: Vector2, n: int) -> Control:
	var box := Control.new(); box.custom_minimum_size = z; box.size = z; box.mouse_filter = MOUSE_FILTER_IGNORE; var m: Dictionary = w.game.members()[0]; m.look = m.look.duplicate(); m.look.erase("gear"); m.look.trim = w.worn("cloak"); m.look.erase("frame"); var s := minf(z.x, z.y) - 14.0; var f := Kit.Face.new(m, s); f.size = Vector2(s, s); f.position = ((z - Vector2(s, s)) / 2.0).round(); box.add_child(f)
	if n > 0: var o := Control.new(); o.size = f.size; o.position = f.position; o.mouse_filter = MOUSE_FILTER_IGNORE; o.draw.connect(func() -> void: Sewn.frame(o, Rect2(Vector2.ZERO, o.size), n)); box.add_child(o)
	return box


## A corner of the town, by day or by night.
class Town_ extends Control:
	var houses := Node2D.new(); var lights := Node2D.new(); var dark := false; var hill := 0.0; var sky := Control.new(); var stars: Array[Vector2] = []
	func _init() -> void:
		clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; sky.set_anchors_preset(PRESET_FULL_RECT); sky.mouse_filter = MOUSE_FILTER_IGNORE; sky.draw.connect(_sky); add_child(sky); add_child(houses); add_child(lights); for i in 22: stars.append(Vector2(Pal.hash1(i * 3.3), Pal.hash1(i * 7.9) * 0.55))
	## What flies when you click, standing still.
	static func coin(n: int) -> World.Coin:
		var o := World.Coin.new()
		if n > 0: var c := o; o = Deck.Fly.new().like(c, n); c.free()
		o.process_mode = PROCESS_MODE_DISABLED; return o
	func small(slot: String, n: int) -> void:
		if slot == "coins":
			for i in 3:
				var o := coin(n); o.scale = Vector2.ONE * 2.1; o.position = Vector2(size.x * [0.24, 0.52, 0.78][i], size.y * [0.62, 0.36, 0.66][i]); houses.add_child(o)
			return
		if slot == "chest": put([[0, 2, Vector2(size.x * 0.53, size.y - 12.0), size.y / 62.0]], 0, n, false); return
		var bits := 1 << (n - 1) if n > 0 else 0; if bits & (Deck.ALONE ^ Deck.SKY): put([], 0, 0, false); stand(bits, [[size.x * 0.5, size.y - 9.0, size.y / 66.0]], false); return        # large and by itself
		put([[8, 2, Vector2(size.x * 0.5, size.y - 10.0), size.x / 104.0]], bits, 0, n in [1, 6, 8, 10])
		if bits & Deck.SKY: fly(size.x / 62.0, 4)
	## The fountain, a stall or the statue: at is a list of [x, y, how large]. More of them than places go round.
	func stand(bits: int, at: Array, night: bool) -> void:
		var n := 0; for what: int in [Deck.MARKET, Deck.FOUNTAIN, Deck.STATUE]: if bits & what: var many: int = mini(Deck.SPOTS[what].size(), 2 if at.size() > 1 else 1); for i in many: _one(Deck.Place.new().make(what, i), at[(n if at.size() == 1 else [0, 3][i] if what == Deck.MARKET else 1 if what == Deck.FOUNTAIN else 2)], night)
	func _one(p: Deck.Place, at: Array, night: bool) -> void: p.position = Vector2(at[0], at[1]); p.scale = Vector2.ONE * float(at[2]); houses.add_child(p); if p.light: p.light.put(1.0 if night else 0.0)
	## Sky lanterns, so many of them.
	func fly(u: float, many: int) -> void: for i in many: _one(Deck.Place.new().make(Deck.SKY, i), [size.x * (0.10 + 0.80 * fposmod(0.12 + i * 0.618, 1.0)), size.y * (0.14 + 0.42 * fposmod(0.10 + i * 0.381, 1.0)), u * (0.8 + 0.3 * Pal.hash1(i * 3.3))], dark)
	## all: [business, look, where, how large].
	func put(all: Array, bits: int, chest: int, night: bool) -> void:
		dark = night; hill = 0.0; for q: Array in all: if q[2].y < size.y * 0.7: hill = q[2].y        # a second row of houses stands on a hill
		for c in houses.get_children() + lights.get_children(): c.get_parent().remove_child(c); c.queue_free()
		for q: Array in all:
			var s := Station.new().setup(q[0], q[1]); s.motion = false; s.position = q[2]; s.scale = Vector2.ONE * q[3]; s.wear(bits, chest); houses.add_child(s)
			if night: for l: Daylight.Light in [Daylight.Light.new(s, 15.0, 42.0), Deck.Shine.new(s)]: l.position = s.position; l.scale = s.scale; lights.add_child(l); l.put(1.0); _late(l)
		if night and bits & Deck.FIREFLIES: var g := Node2D.new(); g.material = Daylight.shine(); g.draw.connect(func() -> void: for i in 16: var m := Vector2(Pal.hash1(i * 5.1), 0.25 + 0.70 * Pal.hash1(i * 2.7)) * size; var r := size.y * 0.045 * (0.8 + Pal.hash1(i * 9.0)); g.draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.95, 0.45))); lights.add_child(g)
		houses.modulate = Color(0.42, 0.50, 0.82) if night else Color.WHITE; sky.queue_redraw()
	## Its windows are known once the house has been drawn.
	func _late(l: Daylight.Light) -> void:
		await RenderingServer.frame_post_draw
		if is_instance_valid(l): l.queue_redraw()
	func _sky() -> void:
		var a := Color("0f1d4a") if dark else Color("5b9bd0"); var b := Color("36508f") if dark else Color("cfe6ef"); var z := size; sky.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]), PackedColorArray([a, a, b, b])); if dark: for s in stars: sky.draw_circle(s * z, 0.9, Color(1, 1, 1, 0.8))
		var g := Color("6aa256") if not dark else Color("26415a"); var y := z.y * 0.80
		if hill > 0.0: var h := hill - z.y * 0.035; var c := Color("86b872") if not dark else Color("2c4a68"); sky.draw_polygon(PackedVector2Array([Vector2(0, h + 4.0), Vector2(z.x * 0.5, h), Vector2(z.x, h + 4.0), z, Vector2(0, z.y)]), PackedColorArray([c, c, c, c.darkened(0.2), c.darkened(0.2)]))
		sky.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(z.x * 0.5, y - z.y * 0.05), Vector2(z.x, y), z, Vector2(0, z.y)]), PackedColorArray([g.lightened(0.12), g.lightened(0.12), g.lightened(0.12), g.darkened(0.12), g.darkened(0.12)]))


## The large picture of the page.
class Scene extends Control:
	var page: LookPage; var z := Vector2.ZERO; var inside: Control; var was := ""
	func setup(p: LookPage, s: Vector2) -> void:
		page = p; z = s.floor(); custom_minimum_size = z; size = z; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; var rim := Start.edge_(z, Color("a5854a")); rim.z_index = 1; add_child(rim)
	func show_(tab: String) -> void:
		var w := page.w; var with := (w.game.feature("pets") as Pets).with; var key := "%s %s %s %s %s" % [tab, w.game.me, page.trying, [page.geared, page.night, with], Wardrobe.data.slots.keys().map(func(s: String) -> int: return page.number(s))]; if key == was: return
		was = key; var k := z.y / 41.0; var new_: Control
		match tab:
			"you", "cloak": new_ = LookPage.portrait(z, LookPage.you(w, page.number("cloak"), page.geared) if not page.geared else LookPage.you(w, page.number("cloak"), true).armed(), k)
			"pet":
				new_ = Control.new(); new_.size = z; var land := Start.Vale.new(0.20); land.size = z; new_.add_child(land); var s := minf(z.y * 1.02, z.x * 0.92); var p := Pet.Portrait.new(with if with != "" else "dog", Vector2(s, s), page.number("pet")); p.position = Vector2((z.x - s) / 2.0, z.y - s * 0.93); new_.add_child(p)
			"town":
				var t := Town_.new(); t.size = z; new_ = t; var f := z.y * 0.86
				if z.x > z.y * 1.7: var u := z.x / 260.0; t.put([[3, 2, Vector2(z.x * 0.17, f), u], [8, 2, Vector2(z.x * 0.5, f), u], [17, 1, Vector2(z.x * 0.83, f), u]], page.number("town"), 0, page.night)
				else: var tall := z.x < z.y * 1.1; var u := z.x / (176.0 if tall else 260.0); t.put([[13, 2, Vector2(z.x * 0.27, z.y * 0.48), u * 0.9], [16, 2, Vector2(z.x * 0.75, z.y * 0.48), u * 0.9], [3, 2, Vector2(z.x * 0.26, f), u], [8, 2, Vector2(z.x * 0.74, f), u]] if tall else [[13, 2, Vector2(z.x * 0.18, z.y * 0.46), u * 0.9], [16, 2, Vector2(z.x * 0.5, z.y * 0.46), u * 0.9], [6, 2, Vector2(z.x * 0.82, z.y * 0.46), u * 0.9], [3, 2, Vector2(z.x * 0.17, f), u], [8, 2, Vector2(z.x * 0.5, f), u], [17, 1, Vector2(z.x * 0.83, f), u]], page.number("town"), 0, page.night)
				var bits := page.number("town"); var one := z.y / 150.0; t.stand(bits, [[z.x * 0.11, z.y * 0.97, one], [z.x * 0.36, z.y * 0.97, one], [z.x * 0.64, z.y * 0.97, one], [z.x * 0.89, z.y * 0.97, one]], page.night); if bits & Deck.SKY: t.fly(one * 1.1, 7)
			"chest":
				var t := Town_.new(); t.size = z; new_ = t; var u := minf(z.y / 86.0, z.x / 100.0); t.put([[0, w.game.rules.lv[0] and Station.look_at_level(0, w.game.rules.lv[0]), Vector2(z.x * 0.51, z.y * 0.88), u]], 0, page.number("chest"), false); var n := page.number("coins")
				for i in 5:
					var o := Town_.coin(n); o.scale = Vector2.ONE * u * 0.9; o.position = Vector2(z.x * (0.18 + 0.16 * i), z.y * [0.30, 0.16, 0.10, 0.18, 0.32][i]); o.rotation = 0.3 * (i - 2); t.houses.add_child(o)
			"name":
				new_ = Control.new(); new_.size = z; var back := Panel.new(); back.size = z; back.add_theme_stylebox_override("panel", Kit.flat(Pal.CARD, 0)); new_.add_child(back); var s := minf(130.0, z.y * 0.52); var f := LookPage.face(w, Vector2(s, s), page.number("frame")); f.position = Vector2((z.x - s) / 2.0, z.y * 0.10); new_.add_child(f)
				var tag: String = str(Wardrobe.by_number("title", page.number("title")).get("name", "")); var y := z.y * 0.10 + s + 6.0; for q: Array in [[w.game.me.name if w.game.me.name != "" else "You", 24, Wardrobe.PAINTS[page.number("name")], "serif", y], [tag, 16, Pal.GOLD_L, "sans", y + 32.0]]: var l := PageBits.centred(Kit.text(q[0], q[1], q[2], q[3])); l.position = Vector2(8, q[4]); l.size = Vector2(z.x - 16.0, 30); l.clip_text = true; new_.add_child(l)
		if inside: remove_child(inside); inside.queue_free()
		inside = new_; inside.mouse_filter = MOUSE_FILTER_IGNORE; add_child(inside); move_child(inside, 0)
