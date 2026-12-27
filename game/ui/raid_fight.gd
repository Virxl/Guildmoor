class_name RaidFight extends VBoxContainer
## The fight: the boss with the health everybody attacks, the big button, the supplies that make attacks stronger, what your damage is made of, and who did how much.

var raid: Raid; var panels: Panels; var hero: RaidBits.Hero; var health: RaidBits.Health; var hit: RaidBits.Hit; var pips: RaidBits.Pips; var left: Label; var next: Label; var go_on: Label; var sum: Label; var parts: Array = []; var links: Array[Button] = []; var ranks: Array = []; var none: Label; var u: Dictionary = GuildState.data.raid; var small := false; var waits := 0.0; var shown_ := 0
const NOISE: Array[String] = ["arrow", "spell", "strike"]
const THUD: Array[String] = ["roar", "blast", "fall"]        # what a special attack sounds like when it lands
var view: FightView; var settling := false; var rewards: Array[Label] = []
var skill: RaidBits.Skill; var mark: RaidBits.Spot; var opened: Label; var side: Control; var stock: Stock; var most_: Label


func _init(r: Raid, p: Panels, room: Vector2, less: bool, fresh: bool) -> void:
	raid = r; panels = p; small = less; var gap := 12 if not small else 8; add_theme_constant_override("separation", gap); var n := raid.target(); var low := clampf(floorf(room.y * 0.30), 164.0 if small else 196.0, 236.0); var bar := 28.0 if not small else 24.0
	if Phone.on: _upright(room, n, fresh); return
	var bring := raid.levels() and raid.gathering(); var strip := bring and room.y >= 420.0        # on a low glass the supplies take the place of the list of damage
	if strip: stock = Stock.new(raid, panels, 0, small)
	hero = RaidBits.Hero.new(raid, n, Vector2(room.x, room.y - low - gap - (stock.custom_minimum_size.y + gap if strip else 0.0)), 0.0, bar + 40.0, RaidBits.people(raid)); add_child(hero); _level(n); hero.weakness(raid, n); opened = hero.line(RaidBits.Sign.new("shield", 22.0, Pal.EMBER), " ", Pal.EMBER); hero.plate(); hero.pic.wild = true; hero.pic.steady = not raid.game.settings.shake; hero.pic.put(1.0); hero.mouse_filter = MOUSE_FILTER_STOP; hero.gui_input.connect(_on_boss)
	health = RaidBits.Health.new(bar); health.moves = raid.game.settings.motion; hero.band.add_child(health); health.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); health.offset_top = 6; health.offset_bottom = 6 + health.custom_minimum_size.y
	if strip: add_child(stock)
	var h := Kit.row(gap); h.custom_minimum_size.y = low; add_child(h); _attack(h); _damage(h, n)
	if bring and not strip: stock = Stock.new(raid, panels, 1, small); h.add_child(stock)
	elif raid.state().members.size() > 1: _ranks(h, low)
	_live(true); panels.live.append(_live); if fresh: _begin()
	if raid.state().spot(raid.guild().link.me): hero.ready.connect(func() -> void: await get_tree().process_frame; await get_tree().process_frame; if is_inside_tree() and raid.phase() == "fight": _mark(), CONNECT_ONE_SHOT)


## The picture and moves stay in reach. Supplies and the damage list share the space between them.
func _upright(room: Vector2, n: int, fresh: bool) -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	var host: Container = self
	var wide := not Phone.tall_
	if wide: host = Kit.row(12); host.size_flags_vertical = SIZE_EXPAND_FILL; host.custom_minimum_size.y = room.y - 4.0; add_child(host)        # without a height of its own the lists beside the fight would not show
	var mid := Kit.col(5); var list := Kit.col(8); var scroll := panels._scroll(list, 0)
	var high := 84.0 if wide else 132.0
	hero = RaidBits.Hero.new(raid, n, Vector2(0, high), 0, 0, RaidBits.people(raid))
	hero.words.hide(); hero.pic.steady = not raid.game.settings.shake; hero.pic.put(1)
	hero.size_flags_vertical = SIZE_EXPAND_FILL
	if not wide: scroll.queue_free(); list = mid
	if raid.levels() and raid.gathering(): stock = Stock.new(raid, panels, 2, false); list.add_child(stock)
	opened = Kit.wrap("", 14, Pal.EMBER, "bold"); var bonus := Kit.row(0); bonus.add_child(opened); list.add_child(bonus)
	if wide: _beside(list, scroll, n)
	else: more_ = PageBits.way(u.damage, "", _sheet.bind(n)); more_.name = "FightMore"; mid.add_child(more_)
	var row := Kit.row(8); mid.add_child(row); left = Kit.text("", 15, Pal.CREAM, "bold"); row.add_child(left)
	if wide: go_on = PageBits.centred(Kit.wrap("", 14, Pal.MUTED)); mid.add_child(go_on); mid.move_child(go_on, 0); pips = RaidBits.Pips.new(14); row.add_child(pips)
	else: row.add_child(Kit.push())
	next = Kit.text("", 14, Pal.MUTED); row.add_child(next)
	var title: String = raid.game.week_info(n).tower
	if raid.state().raid_level() > 1: title += "  ·  " + raid.words.fight.level % raid.state().raid_level()
	view = FightView.new()
	var depths := raid.game.feature("depths")
	view.setup(raid.fighter(), {}, {name = title, moves = ["attack", "guard", "skill"] if raid.skills() else ["attack", "guard"], raid = raid, hero = hero, middle = mid, speed = depths.speed}, raid.game.settings.motion)
	view.speed_changed.connect(depths.set_speed)
	view.move.connect(_turn); host.add_child(view)
	if wide: scroll.size_flags_horizontal = SIZE_EXPAND_FILL; host.add_child(scroll)
	_live(true); panels.live.append(_live)
	if fresh and raid.game.settings.motion: hero.ready.connect(func() -> void: hero.pic.arrive(); panels.wants.emit("sound", "roar"), CONNECT_ONE_SHOT)
	if raid.state().spot(raid.guild().link.me): hero.ready.connect(func() -> void: await get_tree().process_frame; await get_tree().process_frame; if is_inside_tree() and raid.phase() == "fight": _mark(), CONNECT_ONE_SHOT)

var more_: PageBits.Open        # upright: the way to who did how much, what your damage is made of, and what the fight pays
## Upright the lists are in a sheet, so that the page is the boss and your moves.
func _sheet(n: int) -> void:
	panels.sheet(raid.words.fight.details, "", func(v: VBoxContainer, pop: Panels) -> void:
		_forget(); var page_ := panels.page; page_.y = pop.page.y - 60.0; var list := Kit.col(10); list.size_flags_horizontal = SIZE_EXPAND_FILL
		_about(list, n)
		if raid.state().members.size() > 1: _ranks(list, 162)
		_damage(list, n); _pays(list); if raid.skills(): var tip := Kit.wrap(raid.words.fight.tip % roundi(100 * (1.0 - Fight.GUARD)), 14, Pal.MUTED); tip.size.x = pop.page.x; list.add_child(tip)
		for b in links: b.custom_minimum_size.y = 46; b.pressed.connect(pop.shut)
		v.add_child(pop._scroll(list, minf(page_.y, 560.0))); list.tree_exiting.connect(_forget); _live(true)
		pop.live.append(func() -> void: if is_instance_valid(self) and is_inside_tree(): _live()))
## What this boss is like, and what the guild is up against.
func _about(on: Control, n: int) -> void:
	var g := raid.state(); var own := RaidBits.trait_says(raid, n); if own != "": on.add_child(Kit.wrap(own, 15, Pal.CREAM))
	on.add_child(Kit.wrap(u.needs % [int(g.raid.need), Kit.num(g.raid.most)], 14, Pal.MUTED))
## The boss has changed: what that means stands over the picture for a moment.
var stage_ := -1; var says_: Control
func _turning(g: GuildState, n: int) -> void:
	var now := g.stage(); var new_ := stage_ >= 0 and now > stage_; stage_ = now; if not new_ or not hero: return
	if is_instance_valid(says_): says_.queue_free()
	var p := PanelContainer.new(); says_ = p; p.name = "Turning"; p.mouse_filter = MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", Kit.flat(Color(Pal.INK, 0.86), 8, Color.TRANSPARENT, 12, 8)); var l := Kit.wrap(RaidBits.turn_says(raid, n), 18, Pal.EMBER, "bold"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.x = minf(340.0, hero.size.x - 48.0); p.add_child(l); hero.add_child(p); p.reset_size(); p.position = Vector2((hero.size.x - p.size.x) / 2.0, 8.0); panels.wants.emit("sound", "roar")
	var t := p.create_tween(); t.tween_interval(2.6); t.tween_property(p, "modulate:a", 0.0, 0.4 if raid.game.settings.motion else 0.01); t.tween_callback(p.queue_free)
func _forget() -> void: sum = null; most_ = null; none = null; parts = []; links = []; ranks = []; rewards = []
func _pays(on: Control) -> void:
	var q := RaidBits.board(4, true); on.add_child(q[0]); q[1].add_child(Kit.text(u.rewards, 16, Pal.CREAM, "bold"))
	for i in 4:
		var line := Kit.row(6); q[1].add_child(line)
		line.add_child(RaidBits.grow(Kit.text(u.at % (75 - 25 * i) if i < 3 else u.at_end, 14, Pal.MUTED)))
		var amount := Kit.text("", 14, Pal.EMBER, "bold"); line.add_child(amount); rewards.append(amount)
## On its side the lists stand beside the fight.
func _beside(list: Control, scroll: ScrollContainer, n: int) -> void:
	var details := Kit.col(6)
	if raid.state().members.size() > 1:
		var team := Kit.col(0); list.add_child(team); _ranks(team, 162)
		var more := Kit.button(raid.words.fight.details, "soft", 15); more.custom_minimum_size.y = 46; list.add_child(more)
		details.hide()
		more.pressed.connect(func() -> void:
			details.visible = not details.visible; team.visible = not details.visible
			more.text = raid.words.fight.team if details.visible else raid.words.fight.details
			scroll.ensure_control_visible.call_deferred(more))
	list.add_child(details); _damage(details, n); _pays(details)
	for b in links: b.custom_minimum_size.y = 46

func _turn(what: String) -> void:
	if view.busy or settling or raid.phase() != "fight" or (what != "guard" and not raid.ready()): return
	raid.game.touch(); settling = true
	var quarters := int(raid.state().raid.quarters)
	if what == "guard": raid.guard()
	else: panels.wants.emit("attack", "" if what == "attack" else what)
	settling = false
	if raid.phase() != "fight" or not is_inside_tree(): return
	if raid.events.is_empty(): view.auto = false; view.refresh(); return
	var e: Dictionary = raid.events[0]
	panels.wants.emit("sound", "strike" if what == "guard" else THUD[raid.role()] if e.what == "skill" else NOISE[raid.role()])
	if e.what == "spot" and is_instance_valid(mark): mark.queue_free()
	for i in range(quarters, int(raid.state().raid.quarters)):
		panels.wants.emit("sound", "coin")
		if raid.game.settings.motion: hero.pop(u.quarter % [75 - 25 * i, Kit.cash(raid.pay(raid.target()) * float(GuildState.num.quarter))], hero.size / 2, 18, RaidBits.GOLD)
	await view.show_turn(raid.events)
	if not is_inside_tree() or raid.phase() != "fight": return
	if what != "guard" and raid.last.get("spot", false): _mark()
	panels.refresh()


## How strong the boss has come back stands beside its name.
func _level(_n: int) -> void:
	var l := raid.state().raid_level(); if l < 2: return
	var name_ := hero.words.get_child(0); var h := Kit.row(10); h.mouse_filter = MOUSE_FILTER_IGNORE; hero.words.remove_child(name_); h.add_child(name_); hero.words.add_child(h); var t := RaidBoard.Tag.new(u.level % l, 14, Pal.BEST); t.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(t)


# ---- your attack

func _attack(h: Control) -> void:
	var q := RaidBits.board(0, small); h.add_child(q[0]); var v: Control = q[1]; hit = RaidBits.Hit.new(84.0 if not small else 66.0); hit.act.connect(_strike); v.add_child(PageBits.down()); var two := Kit.row(gap_()); v.add_child(two); two.add_child(hit); skill = RaidBits.Skill.new(hit.custom_minimum_size.y); skill.act.connect(_strike.bind("skill")); two.add_child(skill); side = q[0]; v.add_child(PageBits.down()); var t := Kit.row(8); left = RaidBits.grow(Kit.text("", 17 if not small else 15, Pal.CREAM, "bold")); t.add_child(left); next = Kit.text("", 15, Pal.MUTED); t.add_child(next); v.add_child(t); v.add_child(Kit.gap(0, 5 if not small else 3)); pips = RaidBits.Pips.new(18.0 if not small else 14.0); v.add_child(pips)
	go_on = PageBits.centred(Kit.text("", 14, Pal.MUTED)); if not small: v.add_child(Kit.gap(0, 6)); v.add_child(go_on)
	v.add_child(PageBits.down())


func _on_boss(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and hit.can: hit.bump(); _strike()
func gap_() -> int: return 10 if not small else 8
## how: "" is a plain attack, "skill" the special one of your class, "spot" one on the weak spot.
func _strike(how := "") -> void:
	if not raid.ready(): return
	var g := raid.state(); var hp: float = g.raid.hp; var quarters := int(g.raid.quarters); var most: float = g.raid.most; var role := raid.role(); if how != "skill": hit.bump()
	panels.wants.emit("attack", how); g = raid.state()
	if raid.phase() != "fight" or not is_inside_tree(): return        # it has fallen
	var dealt := hp - float(g.raid.hp); if dealt <= 0.0: return
	var lucky: bool = raid.last.get("critical", false); how = raid.last.get("how", ""); panels.wants.emit("sound", NOISE[role if how == "skill" else int(raid.game.me.role)]); if lucky and how != "skill": panels.wants.emit("sound", "roar")
	hero.pic.weaken(1.0 - g.raid.hp / most); hero.pic.strike(lucky, _shown.bind(dealt, lucky, how, role), role if how == "skill" else -1); if how == "spot" and is_instance_valid(mark): mark.queue_free()
	if raid.last.get("spot", false): _mark()
	panels.refresh()
	for i in range(quarters, int(g.raid.quarters)): panels.wants.emit("sound", "coin"); hero.pop(u.quarter % [75 - 25 * i, Kit.cash(raid.pay(int(g.raid.n)) * float(GuildState.num.quarter))], Vector2(hero.size.x * (0.75 - 0.25 * i), hero.size.y - 120.0), 24, RaidBits.GOLD)
## The number rises before its face, each one a little beside the last, so that quick attacks can still be read.
func _shown(dealt: float, lucky: bool, how := "", role := 0) -> void:
	if how == "skill": panels.wants.emit("sound", THUD[role])
	var under: String = u.skills[role].name if how == "skill" else u.spot if how == "spot" else u.critical if lucky else ""; var large := lucky or how == "skill"
	shown_ += 1; if raid.game.settings.floats: hero.pop(Kit.num(dealt), hero.pic.beside() + Vector2([0, -52, -20][shown_ % 3], [0, 14, 34][shown_ % 3]) * (1.0 if not small else 0.7), (62 if large else 50 if how == "spot" else 42) - (10 if small else 0), Color("a9d4ff") if how == "skill" else Pal.EMBER if under != "" else Pal.CREAM, "bold", under)
## A weak spot on the body of the boss. It is there again when you come back to the page.
func _mark() -> void:
	if is_instance_valid(mark): mark.queue_free()
	if not raid.skills(): return
	mark = RaidBits.Spot.new(raid.game.settings.motion, raid.state().spot_more())
	if Phone.tall_: mark.custom_minimum_size = Vector2(64, 64); mark.size = mark.custom_minimum_size; mark.pivot_offset = mark.size / 2
	mark.pressed.connect(_turn.bind("spot") if view else _strike.bind("spot")); hero.add_child(mark); mark.position = (hero.pic.body() - mark.size / 2).clamp(Vector2.ZERO, (hero.size - Vector2(0, hero.pic.foot) - mark.size).max(Vector2.ZERO))


# ---- what your damage is made of

func _damage(h: Control, n: int) -> void:
	var q := RaidBits.board(5 if not small else 2, small); h.add_child(q[0]); var v: Control = q[1]; var t := Kit.row(8); v.add_child(t); t.add_child(RaidBits.grow(Kit.text(u.gear, 18 if not small else 16, Pal.CREAM, "bold"))); sum = Kit.text("", 22 if not small else 18, Pal.CREAM, "bold"); t.add_child(sum); var w := RaidBits.weak_now(raid, n); var best := w.find(w.max())
	for b in Raid.BARS:
		var r := Kit.row(5 if Phone.on else 9); r.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(r); var c := Pal.BEST if b == best else Pal.CREAM; r.add_child(RaidBits.Sign.new(RaidBits.ICONS[b], 24.0 if not small else 20.0, c)); var a := Kit.text(raid.words.bars[b].name, 16, c, "bold"); a.custom_minimum_size.x = 66; var num := Kit.text("", 16, c, "bold"); num.custom_minimum_size.x = 44
		var m := Kit.text(u.counts % RaidBits.times(w[b]), 14, c if b == best else Pal.MUTED); m.custom_minimum_size.x = 40; var line := RaidBits.Track.new(9.0); line.mine = 1.0; var d := Kit.text("", 15, c, "bold"); d.custom_minimum_size.x = 52; d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; for x: Control in [a, num, m, line, d]: x.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(x)
		parts.append([num, line, d, m, a, r.get_child(0)]); r.mouse_filter = MOUSE_FILTER_PASS
	most_ = Kit.wrap(u.most, 14, Pal.MUTED) if Phone.on else RaidBits.short(Kit.text(u.most, 14, Pal.MUTED)); most_.visible = false; v.add_child(most_)
	var f := Kit.row(8); v.add_child(f)
	for i in 2:
		if i == 1 and raid.game.feature("armory") == null: continue
		var b := RaidBits.grow(Kit.button([u.train, u.equip][i], "soft", 15)); b.custom_minimum_size.y = 38 if not small or Phone.on else 30; b.tooltip_text = [u.to_train, u.to_equip][i]; b.pressed.connect(func() -> void: panels.wants.emit(["training", "page"][i], "gear")); f.add_child(b); links.append(b)


# ---- who did how much

func _ranks(h: Control, low: float) -> void:
	var q := RaidBits.board(5 if not small else 2, small); h.add_child(q[0]); var v: Control = q[1]; v.add_child(Kit.text(u.damage, 18 if not small else 16, Pal.CREAM, "bold")); none = Kit.text(u.damage_none, 15, Pal.MUTED); v.add_child(none)
	for i in clampi(int((low - 60.0) / 34.0), 3, 6):
		var r := Kit.row(8); v.add_child(r); r.visible = false; var hold := Control.new(); hold.custom_minimum_size = Vector2(28, 28); r.add_child(hold); var t := RaidBits.grow(Kit.col(2)); t.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(t); var top := Kit.row(6); t.add_child(top); var name_ := RaidBits.grow(RaidBits.short(Kit.text("", 14, Pal.CREAM, "bold"))); top.add_child(name_); var num := Kit.text("", 14, Pal.CREAM, "bold"); top.add_child(num); var line := RaidBits.Track.new(6.0); t.add_child(line); ranks.append([r, hold, name_, num, line, ""])
func _live_ranks(g: GuildState, first: bool) -> void:
	var by := RaidBits.ranked(g.raid.damage, g); var me: String = raid.guild().link.me; none.visible = by.is_empty()
	if not by.is_empty(): for x: String in g.members: if not g.raid.damage.has(x): by.append([x, 0.0])        # who has not attacked yet stands below
	var at := -1; for i in by.size(): if by[i][0] == me: at = i
	for i in ranks.size():
		var e: Array = ranks[i]; var k: int = at if i == ranks.size() - 1 and at >= ranks.size() else i; e[0].visible = k < by.size(); if k >= by.size(): continue        # your own line is always there
		var id: String = by[k][0]; if id != e[5]: e[5] = id; for c: Node in e[1].get_children(): c.queue_free()
		if e[1].get_child_count() == 0 or e[1].get_child(0).is_queued_for_deletion(): e[1].add_child(Kit.Face.new(RaidBits.person(raid, id), 28.0))
		var many := int(g.raid.hits.get(id, 0)); RaidBits.say(e[2], "%d. %s" % [k + 1, g.members[id].name]); RaidBits.say(e[3], Kit.num(by[k][1]) if by[k][1] > 0.0 else "–"); e[0].modulate.a = 1.0 if by[k][1] > 0.0 else 0.62; e[2].add_theme_color_override("font_color", RaidBits.MINE if id == me else Pal.CREAM); e[4].put(by[k][1] / maxf(1.0, by[0][1]), first or not raid.game.settings.motion); e[0].tooltip_text = u.attacks_one if many == 1 else u.attacks % many


# ---- as time passes

func _process(d: float) -> void: waits += d; if waits > 0.2: waits = 0.0; _clock()
func _clock() -> void:
	if raid.phase() != "fight": return
	var n := raid.hits(); var most := raid.hits_most(); var wait_ := raid.next_hit(); var share := 1.0 - wait_ / float(GuildState.num.hit_every) if n < most else 0.0; var can := raid.skills(); if skill: skill.visible = can
	if side: for i in side.get_parent().get_child_count(): (side.get_parent().get_child(i) as Control).size_flags_stretch_ratio = [1.3, 1.08, 0.82][i] if can else 1.0
	if skill: skill.put(raid.role(), raid.skill_ready(), raid.charge(), raid.skill_every(), raid.game.settings.motion)
	if is_instance_valid(mark): mark.visible = raid.ready() and (not view or not view.busy)
	var open := raid.state().opened(); opened.get_parent().visible = open > 0; if open > 0: var alike := raid.state().opened_alike(); RaidBits.say(opened, u.open_one % raid.state().open_more() if alike == 1 else u.open % [alike, raid.state().open_more()])
	if view:
		if not settling: view.refresh()
		if pips: pips.put(n, most, share)
		RaidBits.say(left, u.hits % [n, most]); RaidBits.say(next, "" if n >= most else u.hits_next % Game.span(ceilf(wait_)))
		return
	var can_hit := raid.ready(); hit.put(can_hit, u.hit_for % Kit.num(raid.damage_now()) if can_hit else GuildState.data.why.no_connection if n > 0 else u.hits_none % Game.span(ceilf(wait_)), share if n < 1 else 0.0, raid.game.settings.motion); pips.put(n, most, share)
	RaidBits.say(left, u.hits % [n, most]); RaidBits.say(next, "" if n >= most or n < 1 else u.hits_next % Game.span(ceilf(wait_))); for b in links: var kind := "soft" if n > 0 else "go"; if b.get_meta("kind", "") != kind: b.set_meta("kind", kind); Kit.paint(b, kind)        # without attacks left, a better one is what you can work on


func _live(first := false) -> void:
	if raid.phase() != "fight": return
	var g := raid.state(); var n := int(g.raid.n)
	for i in rewards.size():
		RaidBits.say(rewards[i], u.got if i < int(g.raid.quarters) else Kit.cash(raid.pay(n) * (float(GuildState.num.quarter) if i < 3 else 1.0)))
	if health:
		var pays: Array[String] = []; for i in 4: pays.append(Kit.num(raid.pay(n) * (float(GuildState.num.quarter) if i < 3 else 1.0)))
		health.put(g.raid.hp / g.raid.most, u.health % [Kit.num(g.raid.hp), Kit.num(g.raid.most)], pays, int(g.raid.quarters), first)
	hero.pic.weaken(1.0 - g.raid.hp / g.raid.most); var more := RaidBits.attacks(raid, n, g.raid.hp); RaidBits.say(more_.find_child("Fact", true, false) if more_ else go_on, u.to_go_one if more == 1 else u.to_go_many % Kit.num(more) if more > 200 else u.to_go % more)
	if stock: stock.live(first)
	_turning(g, n); _clock(); if sum == null: return
	var have := raid.strengths(); var all := raid.damage_now(); var w := RaidBits.weak_now(raid, n); var bare := maxf(1e-9, GuildState.damage_of(have, n, raid.weak(n))); RaidBits.say(sum, Kit.num(all))
	var best := w.find(w.max())
	for b in Raid.BARS:
		var c := Pal.BEST if b == best else Pal.CREAM; RaidBits.say(parts[b][3], u.counts % RaidBits.times(w[b])); for i in [0, 2, 4]: parts[b][i].add_theme_color_override("font_color", c)
		parts[b][3].add_theme_color_override("font_color", c if b == best else Pal.MUTED); parts[b][5].tint(c)
		var x := GuildState.gear_worth(have[b]) * float(w[b]) / bare; RaidBits.say(parts[b][0], str(have[b])); parts[b][1].put(x * 0.998, first or not raid.game.settings.motion); RaidBits.say(parts[b][2], Kit.num(x * all))
	most_.visible = raid.levels() and raid.at_most()
	if none: _live_ranks(g, first)


## The three supplies, brought while the fight is on: how much there is, what that does for every attack, and a button for each. When all of it is there this is gone.
## how: 0 a strip across the page, 1 a board beside the others, 2 upright, three columns below the boss.
class Stock extends PanelContainer:
	var raid: Raid; var panels: Panels; var says: Label; var cells := []; var u: Dictionary = RaidBits.u
	func _init(r: Raid, p: Panels, how: int, small: bool) -> void:
		raid = r; panels = p; mouse_filter = MOUSE_FILTER_PASS; tooltip_text = u.stock_tip; add_theme_stylebox_override("panel", Kit.level("card", 12, 7 if how != 1 else 9)); RaidBits.grow(self); var room: BoxContainer = Kit.row(16) if how == 0 else Kit.col(5); add_child(room)
		says = Kit.wrap("", 15, Pal.CREAM, "bold"); says.size_flags_vertical = SIZE_SHRINK_CENTER; room.add_child(says); if how == 0: says.custom_minimum_size.x = 176; says.size_flags_horizontal = SIZE_FILL; custom_minimum_size.y = 62.0 if not small else 54.0
		var to: BoxContainer = Kit.col(5) if how == 1 else Kit.row(14 if how == 0 else 8); RaidBits.grow(to); to.size_flags_vertical = SIZE_EXPAND_FILL if how == 1 else SIZE_FILL; room.add_child(to)
		for b in Raid.BARS:
			var cell: BoxContainer = Kit.col(4) if how == 2 else Kit.row(9); RaidBits.grow(cell); if how == 1: cell.size_flags_vertical = SIZE_EXPAND_FILL
			to.add_child(cell); var v := Kit.col(4); v.size_flags_vertical = SIZE_SHRINK_CENTER; RaidBits.grow(v); cell.add_child(v); var top: BoxContainer = Kit.col(0) if how == 2 else Kit.row(4); v.add_child(top)
			top.add_child(RaidBits.grow(RaidBits.short(Kit.text(GuildState.data.supplies[b].name, 14, Pal.CREAM, "bold")))); var num := Kit.text("", 14, Pal.MUTED, "bold"); top.add_child(num)
			if how == 2: top.get_child(0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var track := RaidBits.Track.new(9.0); v.add_child(track)
			var buy := Bring.new(46.0 if how == 2 else 38.0 if how == 1 else 40.0); buy.act.connect(_bring.bind(b)); cell.add_child(buy); if how != 2: buy.size_flags_horizontal = SIZE_FILL; buy.size_flags_vertical = SIZE_SHRINK_CENTER; buy.custom_minimum_size.x = 112
			if how == 2: buy.custom_minimum_size.x = 0
			var full := Kit.row(5); full.alignment = BoxContainer.ALIGNMENT_CENTER; full.custom_minimum_size = buy.custom_minimum_size; full.add_child(RaidBoard.tick()); var l := Kit.text(u.full, 15, Pal.GOOD, "bold"); l.size_flags_vertical = SIZE_SHRINK_CENTER; full.add_child(l); full.size_flags_horizontal = buy.size_flags_horizontal; full.size_flags_vertical = SIZE_SHRINK_CENTER; cell.add_child(full); cells.append([num, track, buy, full])
	func live(first := false) -> void:
		var g := raid.state(); if g.raid.is_empty(): return
		var need := int(g.raid.need); RaidBits.say(says, u.stock % [int(g.gathered() * 100.0), roundi(g.supply_factor() * 100.0)])
		for b in cells.size():
			var c: Array = cells[b]; var x := g.part(b); var mine := int(g.raid.parts[b].get(raid.guild().link.me, 0)); RaidBits.say(c[0], "%d / %d" % [x, need]); c[1].put(x / float(need), first or not raid.game.settings.motion, minf(1.0, mine / maxf(1.0, x))); c[2].visible = x < need; c[3].visible = x >= need
			var cost := raid.supply_price(b); c[2].put(u.bring % mini(raid.supply_count(b), maxi(1, need - x)), Kit.cost(cost), raid.can_supply(b), raid.game.rules.bank / maxf(cost, 0.01))
	func _bring(b: int) -> void:
		raid.game.touch(); if not raid.can_supply(b): return
		panels.wants.emit("supply", b); if raid.phase() == "fight" and cells[b][1].is_inside_tree() and raid.game.settings.motion: cells[b][1].flash = 1.0
		if raid.supply_full(b): panels.wants.emit("sound", "goal")
		panels.refresh()


## Brings supplies, in little room: how many above, what they cost below.
class Bring extends RaidBits.Buy:
	func _draw() -> void:
		var c := Pal.ON if can else Pal.MUTED; var f := Kit.sans(true); var y := size.y / 2; draw_string(f, Vector2(0, y - 3), a, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, c)
		var w := f.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; Kit.priced(self, Vector2((size.x + w) / 2 + 8, y + 13), b, 14, c, 1.0 if can else 0.6)
		if not can: draw_rect(Rect2(8, size.y - 4, size.x - 16, 2), Color("0d0b0b")); draw_rect(Rect2(8, size.y - 4, (size.x - 16) * near, 2), RaidBits.MINE)


## The fight begins: your side runs in, the boss roars, and its health fills up.
func _begin() -> void:
	if not raid.game.settings.motion: return
	hero.ready.connect(func() -> void:
		await get_tree().process_frame; if not is_inside_tree(): return
		hero.pic.arrive(); health.fill(); panels.wants.emit("sound", "roar"); var dark := ColorRect.new(); dark.color = Color(0.028, 0.012, 0.013, 0.55); dark.mouse_filter = MOUSE_FILTER_IGNORE; dark.set_anchors_preset(PRESET_FULL_RECT); hero.add_child(dark)
		var l := RaidBits.shade(Kit.text(u.begins, 60 if not small else 44, Pal.EMBER, "serif")); hero.add_child(l); l.reset_size(); l.pivot_offset = l.size / 2; l.position = Vector2((hero.size.x - l.size.x) / 2, hero.size.y * 0.30 - l.size.y / 2); l.scale = Vector2.ONE * 1.7; l.modulate.a = 0.0
		var t := l.create_tween(); t.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.parallel().tween_property(l, "modulate:a", 1.0, 0.2); t.tween_callback(func() -> void: panels.wants.emit("sound", "goal")); t.tween_interval(1.1); t.tween_property(l, "modulate:a", 0.0, 0.35); t.parallel().tween_property(dark, "modulate:a", 0.0, 0.5); t.tween_callback(func() -> void: l.queue_free(); dark.queue_free())
		hit.scale = Vector2.ONE * 0.8; hit.create_tween().tween_property(hit, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT), CONNECT_ONE_SHOT)
