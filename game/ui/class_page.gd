class_name ClassPage extends VBoxContainer
## Your class, behind your portrait: its level, what it gives, and the talents. The rules are in play/talents.gd.

var game: Game
var panels: Panels
var talents: Talents
var list := Kit.col(14)
var seen := []
var bar: ScrollContainer

static func build(g: Game, to: Panels) -> void: var p := ClassPage.new(); to.body.add_child(p); p.setup(g, to)

func setup(g: Game, to: Panels) -> void:
	game = g; panels = to; talents = g.feature("talents"); add_theme_constant_override("separation", 10); if not Phone.tall_: to.custom_minimum_size.x = 620
	to._head(Hud.words.class_page.change); var head := to.body.get_child(-1); to.body.move_child(head, 0)
	var s := to._scroll(list, 0.0); s.name = "List"; bar = s; add_child(s); list.minimum_size_changed.connect(_fit); _show(); to.live.append(_live)
func _state() -> Array: return [talents.level(), talents.xp, talents.picks.duplicate(), range(Talents.ROWS).map(talents.locked)]
func _live() -> void: if _state() != seen: _show()

func _show() -> void:
	seen = _state(); for c in list.get_children(): list.remove_child(c); c.queue_free()
	var u := Talents.ui; var c: Dictionary = game.first.maker.classes[game.me.role]; var way := talents.way()
	var top := Kit.row(12); top.add_child(PageBits.Medal.new("e:" + str(c.emblem), 54.0, PageBits.GOLD)); list.add_child(top); var v := Kit.col(3); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; top.add_child(v)
	var h := Kit.row(8); v.add_child(h); h.add_child(Kit.text(c.name, 24, Pal.CREAM, "serif")); h.add_child(Kit.push()); var l := Kit.text(u.level % talents.level(), 16, Pal.GOLD_L, "bold"); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l)
	var bar := PageBits.Meter.new(8, Pal.GOLD); bar.put(way[0] / float(way[1]), true); v.add_child(bar); v.add_child(Kit.text(u.xp % [Goals.count(way[0]), Goals.count(way[1])], 14, Pal.MUTED))
	list.add_child(_wrap("%s. %s." % [c.raid, c.daily] + (" +%d %s." % [talents.extra(), u.strengths[game.me.role]] if talents.extra() > 0 else ""), 16, Pal.CREAM))
	list.add_child(_wrap(u.where if talents.rows() < Talents.ROWS else u.after % u.strengths[game.me.role], 14, Pal.MUTED))
	if Phone.tall_ and game.prestige_shown(): var r := PageBits.way("Your rank", PrestigePage.mine(game), func() -> void: panels.open("rebuild")); r.name = "Rank"; list.add_child(r)
	if Phone.tall_: var l_ := PageBits.way(Family.ui.title, "×" + Goals.count(game.rules.legacy) + " income" if game.rules.lives > 0 else "", func() -> void: panels.open("family")); l_.name = "Family"; list.add_child(l_)
	if Phone.on and game.page_open("goals"):
		var links := Kit.row(8); list.add_child(links)
		for k: String in ["stats", "mastery"]:
			if k == "mastery" and not (game.feature("improve") as Improve).mastery_open(): continue
			var b := Kit.button(Stats.data.tab if k == "stats" else Improve.mastery.ui.tab)
			b.name = k.capitalize(); b.custom_minimum_size.y = 48; b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.pressed.connect(func() -> void: panels.open(k)); links.add_child(b)
	for i in Talents.ROWS: list.add_child(_row(i))
	_fit()
## As tall as what it says, as long as there is room.
func _fit() -> void: bar.custom_minimum_size.y = minf(list.get_combined_minimum_size().y + 4.0, maxf(180.0, panels.page.y - (70.0 if Phone.tall_ else 110.0)))

func _wrap(s: String, z: int, c: Color) -> Label: var l := Kit.wrap(s, z, c); l.size.x = panels.page.x - 12.0; return l
func _row(i: int) -> Control:
	var u := Talents.ui; var open := i < talents.rows(); var on := talents.picks[i]; var v := Kit.col(6); v.name = "Row%d" % i; var h := Kit.row(8); v.add_child(h)
	h.add_child(Kit.text(u.names[i], 16, Pal.CREAM if open else Pal.FAINT, "bold")); h.add_child(Kit.push())
	var raid: Raid = game.feature("raid"); var fact: String = u.opens % (i + 2) if not open else u.pick if on < 0 else u.locked if talents.locked(i) else u.raid if i in Talents.RAID_ROWS and raid.phase() == "fight" else ""
	var l := Kit.text(fact, 14, Pal.GOLD_L if open and on < 0 else Pal.MUTED if open else Pal.FAINT); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l)
	if not open: return v
	var two := Kit.row(8); v.add_child(two); var w := ((panels.page.x if Phone.tall_ else 600.0) - 12.0 - 8.0) / 2.0 - 24.0
	for k in 2: var t := Pick.new(talents.pair(i)[k], on == k, talents.locked(i), w); t.name = "Pick%d" % k; t.pressed.connect(_take.bind(i, k)); two.add_child(t)
	return v
func _take(i: int, k: int) -> void:
	if not talents.pick(i, k): return
	Phone.buzz("good"); panels.wants.emit("sound", "goal"); panels.wants.emit("save", null); _show()


## One of the two talents of a row. The one that counts is lit.
class Pick extends PageBits.Open:
	var on := false
	func _init(t: Dictionary, yes: bool, shut: bool, w: float) -> void:
		var v := Kit.col(3); var name_ := Kit.wrap(t.name, 15, Pal.GOLD_L if yes else Pal.CREAM, "bold"); var line := Kit.wrap(t.text, 14, Pal.CREAM if yes else Pal.MUTED); for l: Label in [name_, line]: l.size.x = w; v.add_child(l)
		on = yes; super(Kit.pad(v, 12, 10, 12, 10), 64.0); size_flags_vertical = SIZE_FILL; disabled = shut or yes; if shut and not yes: modulate.a = 0.6
	func _draw() -> void: draw_style_box(Kit.flat(Color("3b1f23") if on else PageBits.BOARD, 8, Pal.GOLD if on else Color.TRANSPARENT), Rect2(Vector2.ZERO, size))
