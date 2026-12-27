class_name StorePage extends VBoxContainer
## The shop: one card for each thing that can be bought, what is in it, and its price as the store sends it. Quiet on purpose: no countdowns, no crossed-out prices, nothing that comes up by itself. Only opened by a click, and only where there is a shop.

const WIDE := 780.0
var w: Wardrobe
var panels: Panels
var list := Kit.col(10)
var says := Kit.wrap("", 14, Pal.MUTED)
var bar: ScrollContainer
var cards := {}                      # product: its card
var had := {}                        # what was owned when the page was opened: the rest gets a thank you


func setup(of: Wardrobe, p: Panels) -> void:
	w = of; panels = p; add_theme_constant_override("separation", 10); Market.head(p, "store"); var head: Control = p.body.get_child(-1); p.body.move_child(head, 0); if not Phone.tall_: p.custom_minimum_size.x = WIDE
	var s := Store.shop(); var pass_ := of.game.feature("pass") as TownPass
	var goods := Store.products().duplicate(); goods.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id == TownPass.PRODUCT and b.id != TownPass.PRODUCT)        # the pass stands first: it is what you play with every day
	for q: Dictionary in goods:
		if s.owns(q.id): had[q.id] = true
		if s.state(q.id) == "none" or (q.id == TownPass.PRODUCT and (pass_ == null or not pass_.open())): continue
		if q.id == "banners" and not s.owns(q.id) and not GuildCrest.Gift.useful(guild()): continue        # nobody buys what they cannot use: they need a guild, and a server that knows it
		var c := Card.new(self, q); cards[q.id] = c; list.add_child(c)
	bar = p._scroll(list, 100.0); bar.get_v_scroll_bar().custom_minimum_size.x = 5; bar.size_flags_vertical = SIZE_EXPAND_FILL; add_child(bar)
	var again := Kit.button(Store.word("restore"), "quiet", 14); again.custom_minimum_size.y = Phone.tall(38.0); again.size_flags_horizontal = SIZE_SHRINK_CENTER; again.tooltip_text = Store.word("restore_long"); again.pressed.connect(_restore); says.visible = false; add_child(says); if Phone.tall_: list.add_child(again)        # at the end of the goods, so that more of them can be seen
	else: add_child(again)
	var g := p.glass(); custom_minimum_size.y = p.page.y - 106.0 if Phone.tall_ else 0.0
	if not Phone.tall_: bar.custom_minimum_size.y = clampf(minf(list.get_combined_minimum_size().y, g.y - (28.0 if Phone.on else 112.0 if w.game.settings.strip else 44.0) - (30.0 if Phone.on else 52.0) - 160.0), 160.0, 560.0)
	s.changed.connect(_changed); s.failed.connect(_failed)
func _exit_tree() -> void:
	var s := Store.shop(); if s.changed.is_connected(_changed): s.changed.disconnect(_changed)
	if s.failed.is_connected(_failed): s.failed.disconnect(_failed)
func guild() -> Guild: return w.game.feature("guild") as Guild
func _restore() -> void: _say(Wardrobe.word("asked"), Pal.MUTED); Phone.buzz("tap"); Store.shop().restore()
func _failed(why: String) -> void: _say(why, GuildBits.BAD)
func _say(s: String, c: Color) -> void: says.text = s; says.visible = s != ""; says.add_theme_color_override("font_color", c)
func _changed() -> void: says.visible = false; for id: String in cards: (cards[id] as Card).show_()


## Wears everything that is in it. In a slot that can only hold one it is the first.
func wear(product: String) -> void:
	var done := {}; for l: Dictionary in Wardrobe.of_product(product): if not done.has(l.slot) or l.slot == Wardrobe.MANY: done[l.slot] = true; if not w.wears(l.id): w.wear(l.slot, l.id)
	Phone.buzz("good"); panels.wants.emit("sound", "goal"); panels.wants.emit("save", null); _changed()


class Card extends PanelContainer:
	var page: StorePage; var q := {}; var foot := Kit.row(10); var was := ""
	func _init(p: StorePage, product: Dictionary) -> void:
		page = p; q = product; add_theme_stylebox_override("panel", PageBits.lit(12, 12)); mouse_filter = MOUSE_FILTER_PASS; set_meta("product", q.id)
		var pics := Kit.row(6); pics.mouse_filter = MOUSE_FILTER_IGNORE; for c: Control in _pictures(): pics.add_child(c)
		var v := Kit.col(4); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Kit.text(q.name, 20 if q.id != TownPass.PRODUCT else 24, Pal.CREAM, "serif")); if q.id == TownPass.PRODUCT: add_theme_stylebox_override("panel", _first()); _way(v)
		v.add_child(Kit.wrap(q.text if q.id != TownPass.PRODUCT else _pass(), 14, Pal.CREAM.darkened(0.06))); if q.id == TownPass.PRODUCT and not Store.shop().owns(q.id): v.add_child(Kit.wrap(TownPass.ui.about, 14, Pal.MUTED))
		foot.size_flags_vertical = SIZE_SHRINK_END; var out: BoxContainer = Kit.col(10) if Phone.tall_ else Kit.row(16); add_child(out); out.add_child(pics)
		if Phone.tall_: out.add_child(v); out.add_child(foot)
		else: pics.size_flags_vertical = SIZE_SHRINK_CENTER; var fill := PageBits.down(); v.add_child(fill); v.add_child(foot); out.add_child(v)
		show_()
	## The first card has a gold edge.
	func _first() -> StyleBox: var s := Kit.flat(Color("2c3a68"), 12, Pal.GOLD, 12, 12); s.set_border_width_all(2); return s
	## How far you are on the pass.
	func _way(v: Control) -> void:
		var town := page.w.game.feature("pass") as TownPass; var n := town.reached(); var m := PageBits.Meter.new(10.0, Pal.GOLD); m.motion = false; m.put(float(n) / TownPass.size(), false); m.size_flags_horizontal = SIZE_EXPAND_FILL
		var h := Kit.row(10); m.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(m); h.add_child(Kit.text(TownPass.ui.step % [n, TownPass.size()], 14, Pal.GOLD_L, "bold")); v.add_child(h)
	## What the paid side of the pass has, added up.
	func _pass() -> String:
		var looks := 0; var sum := {income = 0, away = 0}; for i in range(1, TownPass.size() + 1): var p := TownPass.paid(i); looks += int(p.has("look")); if p.has("bonus"): sum[p.bonus] = int(sum.get(p.bonus, 0)) + 1
		return Wardrobe.word("inside_pass") % [looks, roundi(sum.income * float(TownPass.num.income)), roundi(sum.away * float(TownPass.num.away))]
	func _pictures() -> Array:
		var w := page.w; var wide := page.panels.page.x - 34.0 if Phone.tall_ else 336.0; var four := Vector2(floorf((wide - 18.0) / 4.0), 104)
		match str(q.id):
			"supporter": return [LookPage.portrait(Vector2(four.x * 2.0, 112), LookPage.you(w, 1, true), 3.1), _name(Vector2(wide - four.x * 2.0 - 6.0, 112))]
			"cloaks": return Wardrobe.of_product(q.id).map(func(l: Dictionary) -> Control: return LookPage.portrait(four, LookPage.you(w, int(l.n)), 2.8))
			"banners":
				var g := page.guild().state() if page.guild() and page.guild().has() else null; var pics := []
				for i in 3: var b := GuildCrest.new(Vector2(74, 112), g.colour if g else GuildCrest.COLOURS[i * 2], int(GuildState.data.banner_set.free_crests) + i, false, GuildState.data.banner_set.patterns[i].id); b.lights = true; b.size_flags_horizontal = SIZE_SHRINK_CENTER | SIZE_EXPAND; pics.append(b)
				return pics
			"coats":
				var with := (w.game.feature("pets") as Pets).with; var kinds: Array = Pet.RIGS.keys().filter(func(k: Variant) -> bool: return str(k) != with); if with != "": kinds.push_front(with)
				var g := GridContainer.new(); g.columns = 6; g.add_theme_constant_override("h_separation", 4); g.add_theme_constant_override("v_separation", 4); var s := floorf((wide - 20.0) / 6.0); for k: String in kinds: g.add_child(Pet.Portrait.new(k, Vector2(s, s), 1))
				return [g]
			"lights": var t := LookPage.Town_.new(); var z := Vector2(wide, 140); t.size = z; t.custom_minimum_size = z; var u := z.x / 268.0; t.put([[3, 2, Vector2(z.x * 0.17, 122), u], [8, 2, Vector2(z.x * 0.5, 122), u], [7, 2, Vector2(z.x * 0.83, 122), u]], 15, 0, true); return [t]
			"pass_1": return ["trim_crown", "coat_cape", "chest_royal", "town_fountain"].map(func(id: String) -> Control: return LookPage.picture(w, Wardrobe.look(id), four))
		return []
	func _name(z: Vector2) -> Control:
		var b := Panel.new(); b.custom_minimum_size = z; b.mouse_filter = MOUSE_FILTER_IGNORE; b.add_theme_stylebox_override("panel", Kit.flat(Pal.PANEL, 6, Pal.SOFT)); var me: Dictionary = page.w.game.me; for x: Array in [[me.name if me.name != "" else "You", 20, Wardrobe.PAINTS[1], "bold", z.y / 2.0 - 27.0], [Wardrobe.look("title_supporter").name, 15, Pal.GOLD_L, "sans", z.y / 2.0 + 3.0]]: var l := PageBits.centred(Kit.text(x[0], x[1], x[2], x[3])); l.position = Vector2(4, x[4]); l.size = Vector2(z.x - 8.0, 26); l.clip_text = true; b.add_child(l)
		return b


	func show_() -> void:
		var s := Store.shop(); var at := s.state(q.id); var all := Wardrobe.of_product(q.id); var worn := not all.is_empty() and all.any(func(l: Dictionary) -> bool: return page.w.wears(l.id)); var gift: Array = GuildCrest.Gift.at(page.guild()) if q.id == "banners" else []; var key := "%s %s %s %s" % [at, s.price(q.id), worn, gift]; if key == was: return
		was = key; for c in foot.get_children(): foot.remove_child(c); c.queue_free()
		var is_pass: bool = q.id == TownPass.PRODUCT; var new_ := at == "owned" and not page.had.has(q.id)
		if at == "buy" and q.id == "banners" and page.guild().state() and page.guild().state().banner_set: foot.add_child(_wide(Kit.wrap(Store.word("gift_theirs"), 14, Pal.MUTED)))
		elif at == "buy":
			var b := _button(Store.word("buy") % s.price(q.id), "go", func() -> void: page._say("", Pal.MUTED); s.buy(q.id)); b.set_meta("buy", q.id); foot.add_child(_wide(b))
			if q.id != "banners": foot.add_child(_wide(_button(Wardrobe.word("pass_see" if is_pass else "try"), "soft", _try)))
		elif at == "pending": foot.add_child(_wide(Kit.wrap(Store.word("pending_long"), 14, Pal.GOLD_L)))
		elif at == "owned":
			var t := Kit.row(8); t.size_flags_vertical = SIZE_SHRINK_CENTER; t.add_child(Kit.Tick.new()); t.add_child(_wide(Kit.wrap(Wardrobe.word("thanks") if new_ else Store.word("owned"), 15, Pal.GOOD))); foot.add_child(_wide(t))
			if q.id == "banners": var x := GuildCrest.Gift.new(page.guild(), func() -> void: page.panels.wants.emit("guild", ["banner_set", {}])); x.given.connect(page._changed); foot.add_child(_wide(x)); (t as Control).size_flags_horizontal = SIZE_FILL; (t.get_child(1) as Label).custom_minimum_size.x = 60
			elif is_pass: foot.add_child(_button(Wardrobe.word("pass_see"), "soft", _try))
			elif worn: foot.add_child(_button(Wardrobe.word("change"), "soft", _try))
			else: var b := _button(Wardrobe.word("wear_now"), "go" if new_ else "soft", page.wear.bind(q.id)); b.set_meta("wear", q.id); foot.add_child(b)
	func _wide(c: Control) -> Control: c.size_flags_horizontal = SIZE_EXPAND_FILL; return c
	func _button(word: String, kind: String, act: Callable) -> Button: var b := Kit.button(word, kind, 15); b.custom_minimum_size.y = Phone.tall(40.0, 48.0); b.pressed.connect(act); return b
	func _try() -> void:
		if q.id == TownPass.PRODUCT: page.panels.open("pass"); return
		var l: Dictionary = Wardrobe.of_product(q.id)[0]; page.panels.open("look", {"tab": LookPage._tab_of(l.slot), "try": l.id if not page.w.has(l.id) else ""})
