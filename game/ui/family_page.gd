class_name FamilyPage extends VBoxContainer
## Who came before you: a statue of each, what the family gives you, and what runs in it. The rules are in play/family.gd.

const WIDE := 124.0; const HIGH := 176.0


func setup(f: Family, p: Panels) -> void:
	var ui := Family.ui; var g := f.game; var all := f.all(); add_theme_constant_override("separation", 12); p._head(ui.title); var head := p.body.get_child(-1); p.body.move_child(head, 0); if not Phone.tall_: p.custom_minimum_size.x = 620
	add_child(row_(all, g.content.weeks))
	var list := Kit.col(8); add_child(list)
	if g.rules.legacy > 1.0: var h := Kit.row(8); list.add_child(h); h.add_child(Kit.text(ui.inherits, 17, Pal.CREAM, "bold")); h.add_child(Kit.push()); h.add_child(Kit.text("×" + Goals.count(g.rules.legacy), 19, Pal.GOLD_L, "bold"))
	if not f.traits.is_empty():
		list.add_child(Kit.text(ui.runs, 17, Pal.CREAM, "bold")); var v := Kit.col(8); for t: Dictionary in Family.data.traits: if f.level(t.id) > 0: v.add_child(trait_row(t, f.level(t.id)))
		list.add_child(PageBits.box(v, 12, 10))
	if g.can_rebirth(): var b := Kit.button(ui.rebirth, "go", 19); b.name = "Rebirth"; b.custom_minimum_size.y = 56; b.pressed.connect(func() -> void: p.open("rebuild")); add_child(b)
	elif f.line.is_empty(): list.add_child(Kit.wrap(ui.empty, 15, Pal.MUTED))


## The statues beside each other, the oldest on the left. It opens at the newest.
static func row_(all: Array[Dictionary], weeks: Array) -> Control:
	var back := PanelContainer.new(); back.add_theme_stylebox_override("panel", Kit.flat(Color("1d191a"), 8)); back.clip_contents = true; back.custom_minimum_size.y = HIGH + 86.0
	var land := Start.Vale.new(0.2); land.size_flags_vertical = SIZE_SHRINK_BEGIN; land.custom_minimum_size.y = HIGH + 8.0; back.add_child(land)
	var s := ScrollContainer.new(); s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; back.add_child(s); var h := Kit.row(0); h.size_flags_horizontal = SIZE_EXPAND_FILL; h.alignment = BoxContainer.ALIGNMENT_CENTER; s.add_child(h)
	for q: Dictionary in all: h.add_child(one(q, weeks))
	(func() -> void:
		if not s.is_inside_tree(): return
		await s.get_tree().process_frame
		if is_instance_valid(s): s.scroll_horizontal = 100000).call_deferred()
	return back
static func one(q: Dictionary, weeks: Array) -> Control:
	var v := Kit.col(1); v.custom_minimum_size.x = WIDE; v.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(Statue.Stand.new(q, Vector2(WIDE, HIGH), 2.55, 10.0)); v.add_child(Kit.gap(0, 10))
	v.add_child(PageBits.centred(Kit.text(q.name, 19, Pal.CREAM, "serif"))); var d := PageBits.centred(Kit.wrap(Family.deed(q, weeks), 14, Pal.GOLD_L)); d.custom_minimum_size = Vector2(WIDE - 10.0, 40); v.add_child(d); return v


static func trait_row(t: Dictionary, n: int) -> Control:
	var h := Kit.row(12); h.mouse_filter = MOUSE_FILTER_IGNORE; var m := PageBits.Medal.new(t.sign, 42.0, PageBits.GOLD); m.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(m); var v := Kit.col(0); v.mouse_filter = MOUSE_FILTER_IGNORE; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(v)
	v.add_child(Kit.text(t.name if n < 2 else "%s ×%d" % [t.name, n], 16, Pal.CREAM, "bold")); v.add_child(Kit.wrap(Family.says(t.id, n), 14, Pal.GOLD_L)); return h


## With the last rank the page of the ranks is this one: what a rebirth gives, what starts over, and the button.
class Offer extends VBoxContainer:
	var game: Game; var stay: Label; var bar: PageBits.Meter
	func setup(g: Game, p: Panels) -> void:
		game = g; var ui := Family.ui; var f: Family = g.feature("family"); var q := f.self_now(); add_theme_constant_override("separation", 12); if not Phone.tall_: p.custom_minimum_size.x = 620
		p._head(ui.rebirth); var head := p.body.get_child(-1); p.body.move_child(head, 0)
		var v := Kit.col(6); var see := Kit.row(4); see.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(see); var z := Vector2(118, 150)
		var me := Person.Portrait.new(z, 3.0, Vector2(z.x / 2 - 4.0, z.y - 10.0)); see.add_child(me); me.show_person(Person.new().setup("", Pal.CLOAKS[g.me.cloak], Pal.FLAMES[g.me.flame], 0, g.members()[0].look).armed(), 0.0, false); see.add_child(PrestigePage.Way.new()); see.add_child(Statue.Stand.new(q, z, 2.4, 6.0))
		v.add_child(PageBits.centred(Kit.wrap(ui.says % q.name, 16, Pal.CREAM))); v.add_child(PageBits.centred(Kit.wrap(ui.times % Goals.count(g.rules.leaves()), 19, Pal.EMBER, "bold")))
		if g.rules.longer_gold(g.rules.longer() + 1) > 0.0: stay = PageBits.centred(Kit.wrap("", 14, Pal.MUTED)); v.add_child(stay); bar = PageBits.Meter.new(8, Pal.GOLD); v.add_child(bar)
		add_child(PageBits.box(v, 14, 12))
		var two: BoxContainer = Kit.row(10) if not Phone.tall_ or p.page.x >= 600.0 else Kit.col(8); add_child(two)
		for x: Array in [[ui.again, ui.again_list, false], [ui.stays, ui.stays_list, true]]: two.add_child(PrestigePage.list_(x[0], x[1], x[2]))
		var b := Kit.button(ui.go, "go", 20); b.name = "Go"; b.custom_minimum_size.y = 56; b.pressed.connect(func() -> void: p.wants.emit("rebirth", 0)); add_child(b); refresh(); p.live.append(refresh)
	func refresh() -> void:
		if stay == null: return
		var r := game.rules; var n := r.longer(); var to := r.longer_gold(n + 1); var from := r.longer_gold(n) if n > 0 else r.need(Rules.RANK_GOLD.size()); stay.text = Family.ui.stay % [Kit.cost(to), Goals.count(r.leaves() * 2.0)]; bar.put(clampf(log(maxf(r.life, 1.0) / from) / log(to / from), 0.0, 1.0))
