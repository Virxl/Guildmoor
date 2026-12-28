extends VBoxContainer
## The page The Depths. Between runs: the climb with its ten zones and what each guardian pays, the challenges, the Delver upgrades and the journal.
## In a run: one floor after the other, a fight, a room or a relic to choose. The rules are in play/depths.gd and have settled everything before anything moves here, so closing the page loses nothing.
const Depths = preload("res://play/depths.gd")
const Scene = preload("res://ui/depths_scene.gd")
const ROSE := Color("ff8289")
const WATER := Color("81e9e0")
const STONE := Color("312d2e")
const WEAK: Array[Color] = [Color("ffae8c"), Color("c8adff"), Color("8fdafa")]
const TABS: Array[String] = ["climb", "challenges", "upgrades", "journal"]
const DRAWN := {rest = "spring", trader = "trader", vault = "vault", shaft = "shaft", supply = "supply"}
static var tab := "climb"            # the page is made anew each time it opens, this is where you were
static var times := 0                # how many loot runs the next one uses
static var told: Dictionary = Phone.read("res://ui/depths_page.json")
var depths: Depths
var panels: Panels
var view: FightView
var auto := false                    # only carries between consecutive, previously cleared fights
var busy := false
var news := ""                       # what the last floor paid
var seen := []                       # what the page was drawn from, so that it is only made again when that changes
var tabs := {}
var small := false


func _init(d: Depths, p: Panels) -> void:
	depths = d; panels = p; add_theme_constant_override("separation", 10); size_flags_vertical = SIZE_EXPAND_FILL; size_flags_horizontal = SIZE_EXPAND_FILL
	small = p.page.y < 620.0; if not Phone.tall_: custom_minimum_size = Vector2(440, minf(p.page.y, 700.0))
	_show(); p.live.append(_live)


## Four times a second. Between fights your health comes back, and the day may change.
func _live() -> void:
	if busy: return
	if view and view.fight and view.fight.turn == 0: view.fight = depths.fight(); view.refresh()
	if depths.run.is_empty() and _state() != seen: _show()
	for k: String in tabs: (tabs[k] as GoalsPanel.Tab).put(_waits(k))
func _state() -> Array:
	depths.refresh(); return [depths.runs, depths.best, depths.record, depths.waiting(), depths.delver().points, depths.day, depths.challenges().map(func(c: Dictionary) -> int: return c.now)]
func _waits(k: String) -> bool:
	if Phone.on and k == tab: return false
	match k:
		"climb": return depths.milestones().any(func(m: Dictionary) -> bool: return m.done and not m.got)
		"challenges": return depths.challenges().any(func(c: Dictionary) -> bool: return c.done and not c.got)
		"upgrades": return not Phone.on and depths.delver().points > 0
	return false

func _show(sound := "") -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	view = null; tabs.clear(); seen = _state()
	if depths.run.is_empty(): _camp()
	else: _run()
	if sound != "": panels.wants.emit("sound", sound)

func _line(on: Control, s: String, z := 15, c := Pal.MUTED, bold := false) -> Label:
	var l := PageBits.centred(Kit.wrap(s, z, c, "bold" if bold else "sans")); l.size.x = panels.page.x - 12.0; on.add_child(l); return l        # its width beforehand, or it asks for too much height at first
func _title(on: Control, one: String, two: String, c: Color) -> void:
	var v := Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; on.add_child(v)
	v.add_child(Kit.text(one, 24, Pal.CREAM, "serif")); var l := Kit.text(two, 14, c); l.clip_text = true; v.add_child(l)
## Everything between the head and the foot, which scrolls when it has to.
func _list(gap := 8) -> VBoxContainer:
	var v := Kit.col(gap); v.size_flags_horizontal = SIZE_EXPAND_FILL; var s := panels._scroll(v, 120.0); s.size_flags_vertical = SIZE_EXPAND_FILL; s.name = "List"; add_child(s); return v


# ---- between runs

func _camp() -> void:
	auto = false; busy = false; news = ""
	var h := Kit.row(8); add_child(h); _title(h, Depths.words.title, told.level % (depths.level() + 1) if not Phone.tall_ else "" if depths.record < 1 else told.best % depths.best if depths.best else told.fresh, Pal.GOLD_L if not Phone.tall_ else Pal.MUTED)
	var row := Kit.row(18); var strip := PageBits.Strip.new(row); strip.custom_minimum_size.y = 44; add_child(strip)
	for k in TABS:
		var t := GoalsPanel.Tab.new(told.tabs[k], k == tab); t.name = "Tab" + k.capitalize(); t.add_theme_font_size_override("font_size", 20); t.custom_minimum_size.y = 44; row.add_child(t); tabs[k] = t; t.put(_waits(k))
		t.pressed.connect(func() -> void: tab = k; _show("tick"))
	match tab:
		"challenges": _challenges()
		"upgrades": _upgrades()
		"journal": _journal()
		_: _climb()

func _climb() -> void:
	var d := depths; var best := d.best
	if d.record > 0 and not Phone.tall_: _line(self, told.best % best if best else told.fresh, 17, Pal.CREAM, true).name = "Best"; var bar := PageBits.Meter.new(10, Pal.GOLD); bar.put(best / 100.0, true); add_child(bar)
	var v := _list()
	if not d.last.is_empty(): _result(v)
	elif d.record == 0: for s: String in told.how: _line(v, s)
	if d.thanks != "": _line(v, d.thanks, 15, Pal.GOLD_L)
	var here: Control = null; var all := d.milestones()
	var rest: VBoxContainer = Kit.col(8) if Phone.tall_ else null; var later := 0        # upright: what pays now, the zone you are in and the one after it. The others unfold
	for i in all.size():
		var m: Dictionary = all[i]; var z := ZoneRow.new(d, m, i, best, told); var near: bool = (m.done and not m.got) or (i >= best / Depths.ZONE and i <= best / Depths.ZONE + 1)
		if rest and not near: rest.add_child(z); later += 1
		else: v.add_child(z)
		if best / Depths.ZONE == i: here = z
		if m.done and not m.got: z.add_collect(func() -> void: if d.collect_milestone(m.floor).ok: Phone.buzz("good"); panels.wants.emit("save", null); _keep("coin"))
	if rest and later: v.add_child(PageBits.Fold.new("zones", Kit.text(told.zones % later, 16, Pal.CREAM, "bold"), rest))
	elif rest: rest.queue_free()
	elif best >= Depths.ZONE and d.last.is_empty(): _bring.call_deferred(here)
	var foot := Kit.col(7); add_child(foot); var most := 0 if d.fresh() else mini(Depths.TIMES, d.runs); times = clampi(times, 0, most)
	if d.record > 0 and Phone.tall_: _uses(foot, most)
	elif d.record > 0:
		var have: String = told.have % [d.runs, d.cap()] if d.runs <= d.cap() else told.have_many % d.runs
		_line(foot, (told.all_new + "\n" if d.fresh() else told.loot + " ") + have, 14).name = "Loot"
		var row := Kit.row(8); if not d.fresh(): foot.add_child(row)
		for n in 0 if d.fresh() else Depths.TIMES + 1:
			var b := Kit.button(told.uses[n], "pay" if n == times else "soft", 15); b.name = "Times%d" % n; b.custom_minimum_size.y = 46; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.disabled = n > most; row.add_child(b)
			b.pressed.connect(func() -> void: times = n; _keep("tick"))
	var starts := Kit.row(8); foot.add_child(starts)
	for from: int in [1] if d.deep() == 1 else [1, d.deep()]:
		var go := Kit.button(told.begin % from, "go" if from == d.deep() else "soft", 18 if d.deep() == 1 else 16); go.name = "Begin" if from == 1 else "Deep"; go.custom_minimum_size.y = 56; go.size_flags_horizontal = SIZE_EXPAND_FILL; starts.add_child(go)
		go.pressed.connect(func() -> void: if d.begin(times, from): times = 0; panels.wants.emit("save", null); Phone.buzz("buy"); _show("page"))

## Upright: how many loot runs the next one uses, in one row. A tap on the words says what they are.
func _uses(foot: Control, most: int) -> void:
	var d := depths; var have: String = told.have % [d.runs, d.cap()] if d.runs <= d.cap() else told.have_many % d.runs; var row := Kit.row(4); foot.add_child(row)
	var two := Kit.col(0); var one := Kit.text(told.new_pays if d.fresh() else told.runs, 15, Pal.CREAM if not d.fresh() else Pal.MUTED, "bold" if not d.fresh() else "sans"); one.name = "Loot"; two.add_child(one); if not d.fresh(): two.add_child(Kit.text(told.left % d.runs, 14, Pal.MUTED))
	var o := PageBits.Open.new(two, 46.0); o.name = "LootMore"; o.size_flags_horizontal = SIZE_EXPAND_FILL; row.add_child(o); o.pressed.connect(func() -> void: PageBits.about(panels, told.runs, [told.all_new if d.fresh() else told.loot, have, told.level % (d.level() + 1)]))
	for n in 0 if d.fresh() else Depths.TIMES + 1:
		var b := Kit.button(str(n), "pay" if n == times else "quiet", 16); b.name = "Times%d" % n; b.custom_minimum_size = Vector2(46, 46); b.disabled = n > most; row.add_child(b)
		b.pressed.connect(func() -> void: times = n; _keep("tick"))

## The same view again, where the list was.
func _keep(sound: String) -> void:
	var s: ScrollContainer = get_node_or_null("List"); var y := s.scroll_vertical if s else 0; _show(sound); s = get_node_or_null("List"); if s and y > 0: await get_tree().process_frame; if is_instance_valid(s): s.scroll_vertical = y
## The zone you are in is on the glass, with the one before it.
func _bring(c: Control) -> void:
	if not is_inside_tree(): return
	await get_tree().process_frame; await get_tree().process_frame
	var s: ScrollContainer = get_node_or_null("List"); if s and is_instance_valid(c) and s.is_ancestor_of(c): s.scroll_vertical = int(c.position.y - 90.0)

func _result(on: Control) -> void:
	var l := depths.last; var a := RaidBits.board(5); on.add_child(a[0]); a[0].name = "Result"; var v: Control = a[1]; var new_: bool = l.at > l.was
	_line(v, l.reason, 20, Pal.CREAM if not l.get("fell", false) else ROSE, true)
	if l.fell and l.get("advice", "") != "": _line(v, l.advice, 15, Pal.CREAM, true)
	_line(v, told.new_best % l.at if new_ else told.cleared % (l.at - l.start), 16, Pal.GOLD_L if new_ else Pal.MUTED, new_)
	_line(v, told.brought % _loot(l) if l.gold > 0 or not l.bag.is_empty() else told.nothing, 15, Pal.CREAM)
	var fresh: Array = Depths.data.relics.filter(func(x: Dictionary) -> bool: return x.floor > l.was and x.floor <= l.at and x.floor >= depths.record - (l.at - l.was)); if new_ and l.at == depths.record and not fresh.is_empty(): _line(v, told.found % ", ".join(fresh.map(func(x: Dictionary) -> String: return x.name)), 15, WATER)
	if l.lamp: _line(v, told.lamp % l.lamp, 14, WATER)
func _loot(r: Dictionary) -> String:
	var s: Array[String] = []; if r.gold > 0: s.append(Kit.cash(r.gold))
	for m: String in r.bag: s.append("%d %s" % [r.bag[m], Armory.name_of(m)])
	return ", ".join(s)


## One zone of the climb: its guardian, how far you are, and what beating it pays.
class ZoneRow extends PanelContainer:
	var far := false; var line := Kit.row(10); var pay: Control; var says := {}
	func _init(d: Depths, m: Dictionary, i: int, best: int, words_: Dictionary) -> void:
		says = words_
		var z: Dictionary = Depths.data.zones[i]; var won: bool = best >= m.floor; far = best < i * Depths.ZONE; mouse_filter = MOUSE_FILTER_IGNORE; name = "Zone%d" % i
		var known: bool = d.record >= i * Depths.ZONE; var box := PageBits.lit(8, 7); if not won and not far and not Phone.on: box.frame = Color(z.tint)
		add_theme_stylebox_override("panel", box); add_child(line)
		var s := Scene.new(z, {kind = "guardian", monster = z.kind} if known else {kind = "dark"}, false); s.custom_minimum_size = Vector2(76, 62); s.size_flags_horizontal = SIZE_SHRINK_BEGIN; line.add_child(s)
		var v := Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; line.add_child(v)
		var one := Kit.text(z.name if known else says.dark, 16, Color(z.tint) if known and not far else Pal.MUTED, "bold"); one.clip_text = true; v.add_child(one)
		var two := Kit.text(says.guard % [m.floor, z.guard] if known else says.floor % m.floor, 14, Pal.MUTED); two.clip_text = true; v.add_child(two)
		if not won and not far and best > i * Depths.ZONE: var bar := PageBits.Meter.new(6, Color(z.tint)); bar.put((best - i * Depths.ZONE) / float(Depths.ZONE), true); v.add_child(Kit.gap(0, 4)); v.add_child(bar)
		pay = Kit.row(5); pay.size_flags_vertical = SIZE_SHRINK_CENTER; line.add_child(pay); if m.got: pay.add_child(Kit.Tick.new())
		var w := Kit.text("\n".join(m.words), 14, Pal.FAINT if m.got else Pal.GOLD_L, "bold"); w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; pay.add_child(w)
	func add_collect(act: Callable) -> void:
		var pays: Label = pay.get_child(-1); var v := Kit.col(2); v.alignment = BoxContainer.ALIGNMENT_CENTER; line.remove_child(pay); pay.remove_child(pays); pay.queue_free(); pays.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(pays)
		var b := Kit.button(says.collect, "go", 15); b.name = "Collect"; b.custom_minimum_size = Vector2(92, 44); b.pressed.connect(act); v.add_child(b); line.add_child(v)


# ---- challenges, upgrades, journal

func _challenges() -> void:
	var v := _list(); var all := depths.challenges(); var gl := depths.guild()
	for part: bool in [false, true]:
		var day := fposmod(gl.now(), GuildState.DAY); var left := GuildState.DAY - day; if part: left += (6 - (depths.today() + 3) % 7) * GuildState.DAY
		var h := Kit.row(8); v.add_child(h); h.add_child(Kit.text(told.week if part else told.today, 18, Pal.CREAM, "bold")); h.add_child(Kit.push()); h.add_child(Kit.text(told.fresh_in % Game.span(ceilf(left)), 14, Pal.MUTED))
		for c: Dictionary in all: if c.weekly == part: v.add_child(_challenge(c))
func _challenge(c: Dictionary) -> Control:
	var h := Kit.row(12); var box := PageBits.box(h, 14, 10); box.name = "Challenge_" + str(c.id); box.custom_minimum_size.y = 78; if c.got: box.modulate.a = 0.62
	var v := Kit.col(5); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); v.add_child(Kit.wrap(c.text, 16, Pal.CREAM, "bold"))
	if not c.done and int(c.of) > 1: var r := Kit.row(8); v.add_child(r); var m := PageBits.Meter.new(8, WATER); m.size_flags_horizontal = SIZE_EXPAND_FILL; m.put(c.now / float(c.of), true); r.add_child(m); r.add_child(Kit.text("%d / %d" % [c.now, c.of], 14, Pal.MUTED))
	v.add_child(Kit.text(", ".join(c.words), 14, Pal.GOLD_L))
	if c.got: h.add_child(Kit.Tick.new())
	elif c.done:
		var b := Kit.button(told.collect, "go", 15); b.name = "Collect"; b.custom_minimum_size = Vector2(96, 46); b.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(b)
		b.pressed.connect(func() -> void: if depths.collect_challenge(c.id).ok: Phone.buzz("good"); panels.wants.emit("save", null); _keep("coin"))
	return box

func _upgrades() -> void:
	var d := depths.delver(); var v := _list(); var a := RaidBits.board(6); v.add_child(a[0]); var top: Control = a[1]
	var h := Kit.row(8); top.add_child(h); h.add_child(Kit.text(told.delver % d.level, 18, Pal.CREAM, "bold")); h.add_child(Kit.push()); h.add_child(Kit.text("%d / %d XP" % [d.xp, d.need], 14, Pal.MUTED))
	var bar := PageBits.Meter.new(10, WATER); bar.put(d.xp / float(d.need), true); top.add_child(bar); top.add_child(Kit.wrap(told.xp, 14, Pal.MUTED))
	_line(v, told.points % d.points if d.points != 1 else told.point, 16, Pal.GOLD_L if d.points else Pal.MUTED, true).name = "Points"
	for u: Dictionary in depths.upgrades():
		var r := Kit.row(12); var box := PageBits.box(r, 14, 8); box.name = "Upgrade_" + str(u.id); v.add_child(box); var full: bool = u.level >= u.most
		var w := Kit.col(2); w.size_flags_horizontal = SIZE_EXPAND_FILL; r.add_child(w); w.add_child(Kit.text(u.name, 16, Pal.CREAM, "bold")); w.add_child(Kit.wrap(u.text, 14, Pal.MUTED)); w.add_child(Pips.new(u.level, u.most))
		if full: var t := Kit.text(told.full, 15, Pal.GOOD, "bold"); t.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(t); continue
		var b := Kit.button(told.buy, "go" if d.points > 0 else "soft", 16); b.name = "Buy"; b.disabled = d.points < 1; b.custom_minimum_size = Vector2(64, 46); b.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(b)
		b.pressed.connect(func() -> void: if depths.upgrade(u.id): Phone.buzz("buy"); panels.wants.emit("save", null); _keep("build"))
class Pips extends Control:
	var n := 0; var most := 1
	func _init(a: int, b: int) -> void: n = a; most = b; custom_minimum_size.y = 14; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void: for i in most: draw_style_box(Kit.flat(WATER if i < n else Color("4a383a"), 3), Rect2(i * 24.0, 5, 20, 6))

func _journal() -> void:
	var d := depths; var n := d.sum; var v := _list()
	_line(v, told.sum % [Kit.num(n.trips), Kit.num(n.floors), Kit.num(n.guards)], 15)
	if d.record: _line(v, told.record % d.record, 15, Pal.CREAM, true)
	var lamps := d.lamps(); if not lamps.is_empty(): _line(v, told.lamps % ", ".join(lamps.slice(0, 3).map(func(x: Array) -> String: return told.lamp_on % x)), 14, WATER)
	v.add_child(Kit.text(told.relics, 18, Pal.CREAM, "bold"))
	for x: Dictionary in Depths.data.relics:
		var on := d.known(x); var h := Kit.row(12); v.add_child(h); var icon := Relic.new(x.id, on); icon.custom_minimum_size = Vector2(44, 44); h.add_child(icon)
		var w := Kit.col(0); w.size_flags_horizontal = SIZE_EXPAND_FILL; w.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(w)
		w.add_child(Kit.text(x.name if on else told.unknown, 16, Pal.CREAM if on else Pal.FAINT, "bold")); w.add_child(Kit.wrap(x.text if on else told.unlock % int(x.floor), 14, Pal.MUTED if on else Pal.FAINT))


# ---- in a run

func _run() -> void:
	var d := depths; var r := d.run; var z := Depths.zone(r.at); var h := Kit.row(8); add_child(h); _title(h, told.floor % r.at, z.name, Color(z.tint))
	if Phone.on: var bag := Kit.button(told.bag, "soft", 15); bag.name = "Bag"; bag.custom_minimum_size = Vector2(72, 46); h.add_child(bag); bag.pressed.connect(_bag)
	var end := Kit.button(told.end, "soft" if not Phone.on else "quiet", 15); end.name = "End"; end.custom_minimum_size = Vector2(104, 46); h.add_child(end); var sure := [false]
	end.pressed.connect(func() -> void:
		if busy: return
		if not sure[0]:
			if view: view.auto = false
			sure[0] = true; end.text = told.sure; Kit.paint(end, "pay"); return
		d.finish(); auto = false; panels.wants.emit("save", null); _show("page"))
	add_child(Steps.new(r.at, Color(z.tint)))
	var line: String = r.note if r.note != "" else news; var l := _line(self, line if line != "" else told.in_bag % _loot(r) if r.gold > 0 or not r.bag.is_empty() else told.go_on, 15, WATER if r.note != "" else Pal.GOLD_L if news != "" else Pal.MUTED); l.name = "Note"; if not Phone.on: _carried(l)
	elif line == "": l.visible = r.at < 2        # what you found is in the bag
	match str(r.stage):
		"fight": _fight()
		"room": _rooms()
		"relic": _relics()

func _fight() -> void:
	var d := depths; var f := d.fight(); if f == null: return
	var at: int = d.run.at; view = FightView.new(); view.name = "Fight"
	view.setup(f, d.game.members()[0], {name = d.foe_name(at), scene = Depths.zone(at), moves = Fight.MOVES, big = Depths.guardian(at), speed = d.speed}, d.game.settings.motion)
	view.speed_changed.connect(d.set_speed); view.move.connect(_act)
	view.toggle.pressed.connect(func() -> void: if not busy: _pause_low())
	add_child(view); view.auto = auto

func _pause_low() -> void:
	if view.auto and depths.auto_stop(false) == "low":
		view.auto = false; $Note.show(); $Note.text = told.stop.low; $Note.add_theme_color_override("font_color", ROSE)
## The rules answer first, then it is shown, and then comes the next floor.
func _act(what: String) -> void:
	if busy or view == null: return
	busy = true; var v := view; var floor_: int = depths.run.at; var guard := Depths.guardian(floor_); var out := depths.act(what); if out.events.is_empty(): busy = false; return
	panels.wants.emit("sound", "strike" if what in ["attack", "magic", "skill"] else "tick"); if out.won or out.over: panels.wants.emit("save", null)
	await v.show_turn(out.events)
	busy = false; if not is_inside_tree() or view != v: return
	if not out.won and not out.over:
		_pause_low()
		return
	var stop := depths.auto_stop(true) if v.carry else ""
	auto = v.carry and stop == ""
	news = "" if out.n == 0 and out.gold <= 0 else told.found_mat % [floor_, out.n, Armory.name_of(out.mat)] if out.n > 0 else told.found_gold % [floor_, Kit.cash(out.gold)]
	Phone.buzz("hard" if out.over and not out.won else "good" if guard else "hit"); _show("goal" if guard or (out.over and out.won) else "coin" if news != "" else "")
	if stop != "": $Note.show(); $Note.text = told.stop[stop]; $Note.add_theme_color_override("font_color", ROSE if stop == "low" else Pal.GOLD_L)

## On a phone: what you found and carry, and what to know about the one in front of you.
func _bag() -> void:
	if busy: return
	if view: view.auto = false
	var d := depths; var r := d.run; panels.sheet(told.bag, "", func(v: VBoxContainer, pop: Panels) -> void:
		var list := Kit.col(12); list.size_flags_horizontal = SIZE_EXPAND_FILL; var say := func(s: String, c: Color) -> void: var l := Kit.wrap(s, 15, c); l.size.x = pop.page.x; list.add_child(l)
		say.call(told.in_bag % _loot(r) if r.gold > 0 or not r.bag.is_empty() else told.empty, Pal.CREAM)
		if r.stage == "fight" and d.fight(): var f := d.fight(); say.call(told.foe % [d.foe_name(r.at), FightView.words.bars[f.it.weak].name], Pal.CREAM); say.call(told.moves % [roundi(100 * (1.0 - f.guard_part())), Kit.num(roundf(f.you.most * f.potion_part()))], Pal.MUTED)
		for id_: String in r.relics:
			var x := Depths.relic(id_); var h := Kit.row(12); h.name = "Has_" + id_; list.add_child(h); var icon := Relic.new(id_, true); icon.custom_minimum_size = Vector2(44, 44); h.add_child(icon)
			var w := Kit.col(0); w.size_flags_horizontal = SIZE_EXPAND_FILL; w.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(w); w.add_child(Kit.text(x.name, 16, Pal.CREAM, "bold")); var t := Kit.wrap(x.text, 14, Pal.MUTED); t.size.x = pop.page.x - 60.0; w.add_child(t)
		if r.relics.size() > 4: v.add_child(pop._scroll(list, minf(pop.page.y - 60.0, 480.0)))
		else: v.add_child(list))

func _health() -> void:
	var h := depths.health(); var m := FightView.Meter.new(told.you, true); m.put(h.hp, h.most, told.potions % depths.run.potions if depths.run.potions != 1 else told.potion); add_child(m)
func _rooms() -> void:
	_health(); _line(self, told.room, 18, Pal.GOLD_L, true); var all := depths.rooms(); var v := _list(10); var tall := 100.0 if small else 128.0
	for i in all.size():
		var x: Dictionary = all[i]; var c := _card(v, tall, "Room%d" % i, x.name, x.text, func() -> void: if depths.choose(i): news = ""; panels.wants.emit("save", null); Phone.buzz("buy"); _show("bag"))
		var s := Scene.new(Depths.zone(depths.run.at), {kind = DRAWN[x.kind]}, false); s.custom_minimum_size = Vector2(tall * 1.1, tall - 14.0); s.size_flags_horizontal = SIZE_SHRINK_BEGIN; c.line.add_child(s); c.line.move_child(s, 0)
func _relics() -> void:
	_health(); _line(self, told.relic, 18, Pal.GOLD_L, true); var v := _list(10)
	for x: Dictionary in depths.offer():
		var c := _card(v, 86.0, "Relic_" + str(x.id), x.name, x.text, func() -> void: if depths.pick(x.id): news = ""; panels.wants.emit("save", null); Phone.buzz("good"); _show("goal"))
		var icon := Relic.new(x.id, true); icon.custom_minimum_size = Vector2(54, 54); c.line.add_child(icon); c.line.move_child(icon, 0)
func _card(on: Control, tall: float, name_: String, one: String, two: String, act: Callable) -> Card:
	var c := Card.new(tall); c.name = name_; on.add_child(c); c.pressed.connect(func() -> void: if not busy: act.call())
	var v := Kit.col(2); v.mouse_filter = MOUSE_FILTER_IGNORE; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; c.line.add_child(v)
	v.add_child(Kit.text(one, 18, Pal.CREAM, "bold")); var t := Kit.wrap(two, 15, Pal.MUTED); t.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(t); return c
## What you carry. A tap says what it does.
func _carried(says: Label) -> void:
	if depths.run.relics.is_empty(): return
	var many: int = depths.run.relics.size(); var row := HFlowContainer.new(); row.alignment = FlowContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("h_separation", 6 if many < 9 else 2); row.add_theme_constant_override("v_separation", 2); add_child(row); move_child(row, says.get_index())
	for id_: String in depths.run.relics:
		var b := Relic.new(id_, true); b.name = "Has_" + id_; b.custom_minimum_size = Vector2(46, 46) if many > 7 else Vector2(48, 48); b.mouse_filter = MOUSE_FILTER_STOP; row.add_child(b)
		b.pressed.connect(func() -> void: var x := Depths.relic(id_); says.text = "%s: %s" % [x.name, x.text]; says.add_theme_color_override("font_color", Pal.CREAM))


# ---- the parts

## The ten floors of this zone, with the guardian at the end.
class Steps extends Control:
	var at := 1; var tint: Color
	func _init(f: int, c: Color) -> void: at = (f - 1) % 10; tint = c; custom_minimum_size.y = 16; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := minf(size.x - 24.0, 330.0); var x := (size.x - w) / 2.0; draw_line(Vector2(x, 8), Vector2(x + w, 8), STONE, 2.0); draw_line(Vector2(x, 8), Vector2(x + w * at / 9.0, 8), tint, 2.0)
		for i in 10:
			var p := Vector2(x + w * i / 9.0, 8); var c := tint if i <= at else STONE
			if i == 9: draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 6), p + Vector2(-8, -6), p + Vector2(-4, -1), p + Vector2(0, -7), p + Vector2(4, -1), p + Vector2(8, -6), p + Vector2(8, 6)]), c)
			else: draw_circle(p, 6.0 if i == at else 3.5, c, true, -1, true)

## A row that can be chosen.
class Card extends BaseButton:
	var line := Kit.row(14)
	func _init(tall: float) -> void:
		focus_mode = FOCUS_NONE; custom_minimum_size.y = tall; size_flags_horizontal = SIZE_EXPAND_FILL; Kit.give(self); line.mouse_filter = MOUSE_FILTER_IGNORE; var m := Kit.pad(line, 8, 7, 14, 7); m.mouse_filter = MOUSE_FILTER_IGNORE; add_child(m); m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	func _draw() -> void: draw_style_box(Scene.box(button_pressed), Rect2(Vector2.ZERO, size))

## A relic: a few plain shapes on a dark coin. Also a button, for those you carry.
class Relic extends BaseButton:
	var kind := ""; var known := true
	func _init(id_: String, on: bool) -> void: kind = id_; known = on; focus_mode = FOCUS_NONE; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; Kit.give(self)
	func _draw() -> void:
		var m := size / 2.0; var r := minf(size.x, size.y) / 2.0; var k := r / 24.0; draw_circle(m, r, Color("110e0f"), true, -1, true); draw_arc(m, r - 1.0, 0, TAU, 40, Pal.GOLD if known else STONE, 1.6, true)
		if not known: draw_string(Kit.sans(true), m + Vector2(-r, 6), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18, STONE); return
		var p := func(a: Array) -> PackedVector2Array:
			var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(m + Vector2(a[i], a[i + 1]) * k)
			return v
		var gold := Pal.GOLD_L; var iron := Color("d6cfd0"); var dark := Color("433f40"); var wood := Color("a9764a")
		match kind:
			"sun":
				for i in 8:
					var ray := Vector2.from_angle(i * TAU / 8) * k
					draw_line(m + ray * 10, m + ray * 15, gold, 2 * k, true)
				draw_circle(m, 8 * k, Pal.EMBER, true, -1, true); draw_circle(m - Vector2(2, 2) * k, 5 * k, gold, true, -1, true)
			"spur":
				draw_arc(m - Vector2(2, 2) * k, 10 * k, -0.9, 2.4, 16, iron, 5 * k, true)
				draw_colored_polygon(p.call([8, 0, 10, 6, 16, 8, 10, 10, 8, 16, 6, 10, 0, 8, 6, 6]), gold)
			"echo":
				draw_circle(m + Vector2(0, 10) * k, 3 * k, iron, true, -1, true)
				draw_colored_polygon(p.call([-12, 7, -8, 2, -7, -7, 0, -12, 7, -7, 8, 2, 12, 7]), gold)
				for i in [-1, 1]: draw_arc(m, 15 * k, i * PI / 2 - 1.95, i * PI / 2 - 1.19, 12, WATER, 2 * k, true)
			"bloom":
				for i in 5: draw_circle(m + Vector2.from_angle(i * TAU / 5 - PI / 2) * 8 * k, 6 * k, ROSE, true, -1, true)
				draw_circle(m, 5 * k, gold, true, -1, true)
			"shard":
				draw_colored_polygon(p.call([-12, 14, -7, -6, 12, -14, 6, 6]), WATER)
				draw_colored_polygon(p.call([-12, 14, 12, -14, 6, 6]), WEAK[1])
				draw_line(m + Vector2(-7, -5) * k, m + Vector2(10, -12) * k, Pal.CREAM, 2 * k, true)
			"whetstone": draw_colored_polygon(p.call([-14, 4, 8, -6, 14, 0, -8, 11]), dark); draw_colored_polygon(p.call([-14, 4, 8, -6, 8, -10, -14, 0]), iron); draw_line(m + Vector2(-2, -12) * k, m + Vector2(14, -13) * k, WEAK[0], 3 * k, true)
			"prism": draw_colored_polygon(p.call([0, -14, 12, 8, -12, 8]), WEAK[1]); draw_colored_polygon(p.call([0, -14, 12, 8, 2, 8]), WEAK[1].darkened(0.3)); draw_line(m + Vector2(-19, 0) * k, m + Vector2(-6, -2) * k, Pal.CREAM, 1.6 * k, true)
			"ward": Kit.emblem(self, "shield", m, 0.95 * k, WEAK[2])
			"purse": draw_circle(m + Vector2(0, 4) * k, 10.5 * k, wood, true, -1, true); draw_colored_polygon(p.call([-7, -13, 7, -13, 4, -5, -4, -5]), wood); draw_line(m + Vector2(-5, -5) * k, m + Vector2(5, -5) * k, gold, 2.6 * k, true); draw_circle(m + Vector2(0, 5) * k, 4 * k, gold, true, -1, true)
			"satchel": draw_arc(m + Vector2(0, -4) * k, 9 * k, PI, TAU, 16, wood.darkened(0.3), 2.4 * k, true); draw_colored_polygon(p.call([-13, -5, 13, -5, 11, 12, -11, 12]), wood); draw_colored_polygon(p.call([-13, -5, 13, -5, 9, 4, -9, 4]), wood.lightened(0.2)); draw_circle(m + Vector2(0, 4) * k, 2.4 * k, gold, true, -1, true)
			"flask": draw_colored_polygon(p.call([-3, -13, 3, -13, 3, -5, 10, 9, 7, 13, -7, 13, -10, 9, -3, -5]), iron); draw_colored_polygon(p.call([-6.5, 2, 6.5, 2, 9, 9, 6, 12, -6, 12, -9, 9]), WATER); draw_line(m + Vector2(-4, -14) * k, m + Vector2(4, -14) * k, wood, 3 * k, true)
			"crowbar": draw_polyline(p.call([-13, 12, 8, -9, 13, -9, 14, -4]), iron, 3.6 * k, true); draw_line(m + Vector2(-13, 12) * k, m + Vector2(-9, 13) * k, iron, 3.6 * k, true)
			"torch": draw_line(m + Vector2(-5, 14) * k, m + Vector2(1, 0) * k, wood, 4 * k, true); draw_colored_polygon(p.call([-5, -1, -6, -7, -1, -15, 2, -9, 5, -12, 8, -4, 5, 1]), Color("ff9a5c")); draw_colored_polygon(p.call([-1, 0, -2, -4, 1, -8, 4, -3, 3, 0]), gold)
			"heart":
				for q: Array in [[Vector2(4, -3), ROSE.darkened(0.35)], [Vector2(-3, 1), ROSE]]:
					var v := PackedVector2Array(); for i in 32: var t := i * TAU / 32; v.append(m + (q[0] + Vector2(16 * pow(sin(t), 3), -13 * cos(t) + 5 * cos(2 * t) + 2 * cos(3 * t) + cos(4 * t)) * 0.62) * k)
					draw_colored_polygon(v, q[1])
			"map": draw_colored_polygon(p.call([-13, -9, -4, -12, 5, -9, 13, -12, 13, 9, 5, 12, -4, 9, -13, 12]), Color("e6d3a5")); draw_line(m + Vector2(-4, -12) * k, m + Vector2(-4, 9) * k, Color("b39a66"), 1.4 * k); draw_line(m + Vector2(5, -9) * k, m + Vector2(5, 12) * k, Color("b39a66"), 1.4 * k); draw_polyline(p.call([-10, 5, -6, 0, 0, 3, 4, -3, 9, -5]), Color("a8452f"), 2 * k, true)
			"crown": draw_colored_polygon(p.call([-13, 9, -14, -7, -7, 0, -2, -11, 1, -3, 4, 1, 6, -4, 10, 1, 13, -6, 12, 9]), gold); draw_line(m + Vector2(3, 9) * k, m + Vector2(6, 0) * k, Color("110e0f"), 1.6 * k, true)
