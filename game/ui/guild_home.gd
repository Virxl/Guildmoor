class_name GuildHome extends HBoxContainer
## The first tab of the Clan page, everything about the clan at a glance: the raid, the patrol, the three clan tasks, the weekly chest, who needs materials, the notice and what has happened lately.

const GAP := 12.0
const RAID_LEAST := 132.0            # so high is the raid at least, or its button lies over the name of the boss. With large words on a phone the page scrolls for it
var page: GuildPage; var u: Dictionary; var raid: RaidBlock; var cards: Array[Task] = []; var more: Button; var notice: Notice; var chest: Chest; var log_: GuildLog; var patrol: Patrol; var help: Help


func setup(p: GuildPage, z: Vector2) -> void:
	page = p; u = p.u; add_theme_constant_override("separation", int(GAP)); var side := clampf(z.x * 0.31, 290.0, 400.0); var w := z.x - side - GAP; var low := clampf((z.y - 26.0 - GAP) * 0.34, 150.0, 160.0); var head := 26.0; if Phone.on: head = 34.0; low = clampf(z.y * 0.38, 114.0, 160.0)
	if Phone.tall_: _upright(p, z); return
	var to: Container = self; var need := RAID_LEAST + low + head + GAP; var more_ := p.guild.state().knows(); var tall := z.y
	if z.y < need or more_: custom_minimum_size.y = z.y; w -= 10.0; to = Kit.row(int(GAP)); add_child(GuildBits.scroll(p.panels, to)); z.y = maxf(z.y, need)        # with a patrol and somebody who needs materials it can be more than fits, and then the whole tab scrolls
	var v := Kit.col(0); v.custom_minimum_size = Vector2(w, z.y); to.add_child(v); if more_: v.size_flags_vertical = SIZE_SHRINK_BEGIN
	raid = RaidBlock.new(p, Vector2(w, z.y - low - head - GAP)); v.add_child(raid); v.add_child(Kit.gap(0, int(GAP) - 4))
	if Phone.on: _tasks(v)
	else:
		var h := Kit.row(8); h.custom_minimum_size.y = head; h.tooltip_text = u.goal_tip; v.add_child(h); h.add_child(GuildBits.middle(Kit.text(u.tasks, Kit.HEAD, Pal.CREAM, "serif"))); h.add_child(Kit.push()); more = Kit.button("", "pay", 14); more.custom_minimum_size.y = head; for s in ["normal", "hover", "pressed"]: more.add_theme_stylebox_override(s, Kit.body("pay", s).pad(12, 1))
		more.pressed.connect(collect); h.add_child(more); v.add_child(Kit.gap(0, 4)); var row := Kit.row(10); v.add_child(row)
		for i in int(GuildState.num.goals_at_once): var c := Task.new(self, i, Vector2(floorf((w - 20.0) / 3.0), low)); cards.append(c); row.add_child(c)
	var left_ := v; v = Kit.col(int(GAP)); v.custom_minimum_size = Vector2(side, z.y); to.add_child(v); notice = Notice.new(p); patrol = Patrol.new(p, false); help = Help.new(p); chest = Chest.new(p)
	if Phone.on and more_:        # sideways the column on the right is short: who needs materials stands below the tasks
		left_.add_child(Kit.gap(0, int(GAP))); left_.add_child(help); left_.add_child(Kit.gap(0, int(GAP))); left_.add_child(notice); v.add_child(patrol); v.add_child(chest)
	else: for c: Control in [notice, patrol, chest, help]: v.add_child(c)
	log_ = GuildLog.new(p, u.lately, u.quiet); var box := GuildBits.pane(log_, 14, 9); box.add_theme_stylebox_override("panel", Kit.level("off", 14, 9)); box.size_flags_vertical = SIZE_EXPAND_FILL; box.clip_contents = true; v.add_child(box); if more_: box.custom_minimum_size.y = minf(150.0, tall * 0.3)


func _upright(p: GuildPage, z: Vector2) -> void:
	var v := Kit.col(10); add_child(GuildBits.scroll(p.panels, v)); p.head.reparent(v, false)
	var now_ := Kit.col(16); v.add_child(GuildBits.pane(now_, 12, 12)); patrol = Patrol.new(p, true); now_.add_child(patrol); chest = Chest.new(p); now_.add_child(chest)
	var h := Kit.row(8); v.add_child(h); _tasks(h); p.coins(h)
	help = Help.new(p); v.add_child(help); notice = Notice.new(p); v.add_child(notice)
	log_ = GuildLog.new(p, "", u.quiet); log_.get_child(0).hide(); v.add_child(GuildBits.pane(PageBits.Fold.new("activity", Kit.text(u.lately, 16, Pal.CREAM, "bold"), log_), 12, 4))


func _tasks(to: Container) -> void:
	more = Kit.button("Guild tasks", "soft", 15); more.name = "Tasks"
	more.custom_minimum_size.y = 48; more.size_flags_horizontal = SIZE_EXPAND_FILL
	more.pressed.connect(func() -> void: page.panels.wants.emit("page", "tasks")); to.add_child(more)

func collect() -> void:
	page.panels.wants.emit("guild_collect", null); page.refresh()
	if Phone.tall_: Phone.buzz("good")
func refresh(first := false) -> void:
	if raid: raid.refresh(first)        # on a phone the raid is only on its own tab
	notice.refresh(); chest.refresh(first); log_.refresh(first); var shown := 0
	patrol.refresh(first); help.refresh(first)
	if Phone.on:
		more.text = "Guild tasks" if page.guild.waiting.is_empty() else "View rewards"
		return
	if patrol.pays.visible: shown += page.guild.waiting.filter(func(m: Dictionary) -> bool: return m.kind == "patrol").size()
	for c in cards: c.refresh(first); shown += int(c.pays.visible)
	var n := page.guild.waiting.size() - shown; more.visible = n > 0
	if n > 0: var sum: float = page.guild.waiting.reduce(func(x: float, m: Dictionary) -> float: return x + page.guild.goal_gold(m.minutes), 0.0); var s := "%s: +%s" % [u.waiting if n == 1 else u.waiting_many % n, Kit.cash(sum)]; if more.text != s: more.text = s
## Where a task is done.
static func lead(p: GuildPage, kind: String) -> void:
	match kind:
		"donate": p.turn("hall")
		"supply", "hit": p.panels.wants.emit("page", "raid")
		"upgrade": p.panels.wants.emit("page", "yard")
		"craft": p.panels.wants.emit("page", "gear")
		"goal": p.panels.wants.emit("page", "goals")


## The raid: the boss, how far it is, what you have given, and the way there.
class RaidBlock extends Control:
	var page: GuildPage; var raid: Raid; var was := ""; var bars: Array = []; var line: Label; var gave: Label; var left: Label; var boost: Label; var go: Button; var blood: Blood; var high := 0.0; var wide := 0.0
	func _init(p: GuildPage, z: Vector2) -> void: page = p; raid = p.game.feature("raid"); wide = z.x; high = floorf(z.y); custom_minimum_size = Vector2(z.x, high); clip_contents = true; mouse_filter = MOUSE_FILTER_PASS
	func _phase(g: GuildState) -> String: return str(g.raid.stage) if not g.raid.is_empty() else "pick" if g.next_raid(page.guild.now()) <= 0.0 else "wait" if g.raid_won() else "off"        # off: it was called off
	func _build(g: GuildState, how: String) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		bars.clear(); blood = null; var u := page.u; var n := int(g.last_raid.get("n", 0)) if how == "wait" else raid.target(); var tight := high < 190.0 or Phone.tall_; var w := page.game.week_info(n); var foot := 38.0 if how == "prepare" else 26.0 if how == "fight" else 0.0; var low := 44.0 if how in ["prepare", "fight"] else 0.0
		var pic := RaidPic.new(w, n, Vector2(wide, high), how == "wait", false, wide * 0.38, foot, RaidBits.people(raid), false); pic.lit = how != "wait"; pic.moves = page.motion(); add_child(pic); pic.set_anchors_preset(PRESET_FULL_RECT); pic.put(1.0)
		var v := Kit.col(1 if tight else 3); v.position = Vector2(16, 9 if tight else 13); v.custom_minimum_size.x = wide * 0.5; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v); if high >= 175.0 or not Phone.on: var l := RaidBits.level(raid, n); v.add_child(RaidBits.shade(Kit.text(u.raid if not g.knows() else u.raid_now if l < 2 else u.raid_level % l, 15, GuildBits.YOU, "bold")))
		v.add_child(RaidBits.shade(Kit.text(u.raid_won % w.tower if how == "wait" else w.tower, 24 if tight else 36, Pal.CREAM, "serif")))
		line = RaidBits.shade(Kit.text("", 15 if tight else 16, Pal.CREAM, "bold")); v.add_child(line); gave = RaidBits.shade(Kit.text("", 14, Pal.CREAM)); v.add_child(gave); boost = RaidBits.shade(Kit.text("", 14, Pal.GOOD, "bold")); v.add_child(boost)
		left = Kit.text("", 14, Pal.CREAM); left.add_theme_stylebox_override("normal", Kit.flat(Color(Pal.DEEP, 0.84), 6, Color.TRANSPARENT, 9, 2)); add_child(left); left.grow_horizontal = GROW_DIRECTION_BEGIN; left.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); left.offset_right = -10; left.offset_top = 10
		var may := g.may_start(page.me(), page.guild.now()); go = Kit.button({pick = u.raid_pick_go if may else u.raid_see, prepare = u.raid_supplies_go, fight = u.raid_fight_go if not g.gathering() or raid.hits() > 0 else u.raid_supplies_go, wait = u.raid_won_go, off = u.raid_see}[how], "go" if how in ["prepare", "fight"] or (how == "pick" and may) else "soft", 17); add_child(go); go.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); go.offset_left = 16; go.offset_right = 206; go.offset_bottom = -(14 if not Phone.on or low == 0.0 else 4) - low; go.offset_top = go.offset_bottom - (46 if not tight else 40 if not Phone.on else 44); go.pressed.connect(func() -> void: page.panels.wants.emit("page", "raid"))
		if Phone.tall_: go.offset_top = go.offset_bottom - 52; v.add_theme_constant_override("separation", 0)
		if low > 0.0:
			var h := Kit.row(12); add_child(h); h.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); h.offset_left = 14; h.offset_right = -14; h.offset_top = -38; h.offset_bottom = -11
			if how == "fight": blood = Blood.new(); GuildBits.wide(blood); h.add_child(blood)
			else: for b in GuildState.BARS: var x := GuildBits.Shares.new(24.0); GuildBits.wide(x); h.add_child(x); bars.append(x)
			if Phone.tall_: h.add_theme_constant_override("separation", 5)
		var rim := Control.new(); rim.set_anchors_preset(PRESET_FULL_RECT); rim.mouse_filter = MOUSE_FILTER_IGNORE; add_child(rim); rim.draw.connect(_rim.bind(rim)); move_child(rim, 1)
	## Dark towards the edges, so that the light falls on the boss.
	func _rim(rim: Control) -> void:
		var z := rim.size; var e := Color(0.022, 0.008, 0.009, 0.62); var n := Color(e, 0.0)
		for q: Array in [[Vector2(0, z.y), z, z - Vector2(0, 74), Vector2(0, z.y - 74)], [Vector2(z.x, 0), z, z - Vector2(110, 0), Vector2(z.x - 110, 0)], [Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, 44), Vector2(0, 44)]]: rim.draw_polygon(PackedVector2Array(q), PackedColorArray([e, e, n, n]))
		var s := Kit.flat(Color(0, 0, 0, 0), 8, Pal.GOLD); s.draw_center = false; rim.draw_style_box(s, Rect2(Vector2.ZERO, z))
	func refresh(first := false) -> void:
		var g := page.guild.state(); var how := _phase(g); var key := str([how, g.raid.get("n", raid.target()), g.may_start(page.me(), page.guild.now()), RaidBits.people(raid).size(), g.knows() and g.gathering() and raid.hits() < 1]); var fresh := key != was; if fresh: was = key; _build(g, how)
		var u := page.u; var now := page.guild.now(); var x := ""; var mine := g.gave(page.me()); var full: bool = high >= 170.0
		match how:
			"pick": x = (u.raid_pick if not g.knows() else u.raid_pick_now) if g.may_start(page.me(), page.guild.now()) else u.raid_pick_wait if not g.knows() else u.raid_free % Game.span(ceilf(g.free_in(now)))
			"wait": x = u.raid_won_sub % Perks.about(g.next_raid(now)); mine = g.last_raid.get("gave", {}).get(page.me(), mine)
			"off": x = GuildState.data.raid.next_in % Perks.about(g.next_raid(now))
			"prepare":
				x = u.raid_supplies; var need := float(g.raid.need); for b in GuildState.BARS: var own := int(g.raid.parts[b].get(page.me(), 0)); var all := g.part(b); (bars[b] as GuildBits.Shares).put(own / need, (all - own) / need, "%s  %d / %d" % [GuildState.data.supplies[b].name, all, int(need)], first or fresh or not page.motion())
			"fight":
				x = u.raid_fight if not g.knows() or not g.gathering() else u.raid_stock % [int(g.gathered() * 100.0), roundi(g.supply_factor() * 100.0)]; blood.put(float(g.raid.hp) / float(g.raid.most), u.raid_health % ceili(100.0 * float(g.raid.hp) / float(g.raid.most)))
		GuildBits.say(line, x); left.visible = how not in ["wait", "off"] and not g.knows(); GuildBits.say(left, u.raid_left % Perks.about(GuildState.week_left(now))); var did: bool = int(mine.supplies) + int(mine.attacks) > 0; gave.visible = did or how == "fight"; var n := raid.hits() if how == "fight" else 0
		GuildBits.say(gave, (u.raid_hit if n == 1 else u.raid_hits % n if n > 0 else u.raid_hits_none % Game.span(ceilf(raid.next_hit()))) if how == "fight" and (n > 0 or not did or not full) else u.raid_you % [mine.supplies, mine.attacks]); boost.visible = g.raid_bonus() > 0.0; GuildBits.say(boost, u.raid_boost % roundi(g.raid_bonus() * 100.0)); if Phone.tall_:
			line.visible = how not in ["prepare", "fight"] or (g.knows() and g.gathering()); gave.visible = gave.visible or how == "prepare"
		elif Phone.on and high < 210.0: gave.visible = false; boost.visible = boost.visible and high >= 175.0; line.visible = high >= 160.0 or how in ["pick", "wait", "off"]


## The health of the boss.
class Blood extends Control:
	var v := 1.0; var says := ""
	func _init() -> void: custom_minimum_size.y = 27; mouse_filter = MOUSE_FILTER_IGNORE
	func put(x: float, s: String) -> void: x = snappedf(x, 0.001); if x != v or s != says: v = x; says = s; queue_redraw()
	func _draw() -> void:
		draw_style_box(Kit.flat(Color(Pal.INK, 0.86), 7, Color("c79a45")), Rect2(Vector2.ZERO, size)); var w := size.x - 6.0; if v > 0.0: draw_style_box(Kit.flat(Color("c23a3f"), 4), Rect2(3, 3, maxf(4.0, w * v), size.y - 6)); draw_rect(Rect2(5, 4, maxf(0.0, w * v - 4), (size.y - 6) * 0.34), Color(1, 1, 1, 0.18))
		var f := Kit.sans(true); draw_string_outline(f, Vector2(0, size.y / 2 + 5), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, 5, Color("1a0a10", 0.85)); draw_string(f, Vector2(0, size.y / 2 + 5), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Pal.CREAM)


## One clan task: what to do, how far everybody is, what it gives each helper and the clan, and the way to it. When it is done, the reward.
class Task extends PanelContainer:
	var flat := false; var tab: GuildHome; var i := 0; var z := Vector2.ZERO; var kind := ""; var says: Label; var bar: GuildBits.Shares; var gold: Label; var token: Label; var bonus: Label; var pays: Button; var go: Button; var over: Label; var medal: PageBits.Medal; var version := -1; var fits := ""; var count: Label; var open_: PageBits.Open
	func _init(of: GuildHome, n: int, size_: Vector2) -> void: tab = of; i = n; z = size_; custom_minimum_size = z; mouse_filter = MOUSE_FILTER_PASS; clip_contents = true; flat = z.y < 148.0        # no room for what else it gives: that is in the tip
	func _build(g: Dictionary) -> void:        # three places, always at the same height: what to do, the bar or the button, the reward
		for c in get_children(): remove_child(c); c.queue_free()
		if Phone.tall_: _upright(g); return
		fits = ""; kind = g.kind; var u := tab.u; add_theme_stylebox_override("panel", Kit.level("card", 12, 9 if not flat else 6)); var v := Kit.col(0); add_child(v); var h := Kit.row(9); h.custom_minimum_size.y = 40; v.add_child(h); medal = PageBits.Medal.new(GuildState.data.goals[kind].icon, 32.0); h.add_child(medal); says = Kit.wrap("", 15, Pal.CREAM, "bold"); says.add_theme_constant_override("line_spacing", -3); h.add_child(GuildBits.middle(says))
		v.add_child(PageBits.down()); var place := Control.new(); place.custom_minimum_size.y = 30 if not Phone.on else 36; v.add_child(place); bar = GuildBits.Shares.new(18.0); place.add_child(bar); bar.set_anchors_and_offsets_preset(PRESET_HCENTER_WIDE); bar.offset_top = -9; bar.offset_bottom = 9
		pays = Kit.button(u.collect, "pay", 15); for s in ["normal", "hover", "pressed"]: pays.add_theme_stylebox_override(s, Kit.body("pay", s).pad(12, 1))
		pays.pressed.connect(tab.collect); over = Kit.text("", 14, Pal.MUTED); over.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; for c: Control in [pays, over]: place.add_child(c); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		v.add_child(PageBits.down()); h = Kit.row(5); h.custom_minimum_size.y = 22; v.add_child(h); h.add_child(Kit.Coin.new(16)); gold = Kit.text("", 15, GuildBits.YOU, "bold"); h.add_child(gold); h.add_child(Kit.gap(4)); h.add_child(GuildBits.Token.new(16)); token = Kit.text("", 15, GuildBits.COIN, "bold"); h.add_child(token); h.add_child(Kit.push())
		go = Kit.link(u.goal_go.get(kind, "")); for s in ["normal", "hover", "pressed"]: go.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		go.size_flags_vertical = SIZE_SHRINK_CENTER; go.pressed.connect(func() -> void: GuildHome.lead(tab.page, kind)); h.add_child(go)
		bonus = Kit.wrap("", 14, Pal.GOOD); bonus.add_theme_constant_override("line_spacing", -3); bonus.custom_minimum_size.y = 38; v.add_child(bonus); bonus.visible = not flat; PageBits.through(v)
	## What to do and how far it is. What it pays, who helped and the way there are in the sheet behind it.
	func _upright(g: Dictionary) -> void:
		kind = g.kind; flat = false; var u := tab.u; add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var h := Kit.row(10); var left := Kit.row(10); medal = PageBits.Medal.new(GuildState.data.goals[kind].icon, 36.0); left.add_child(medal); add_child(h)
		var info := Kit.col(6); info.alignment = BoxContainer.ALIGNMENT_CENTER; left.add_child(GuildBits.wide(info)); var top := Kit.row(8); info.add_child(top)
		says = Kit.wrap("", 15, Pal.CREAM, "bold"); top.add_child(GuildBits.wide(says)); count = Kit.text("", 14, Pal.MUTED); top.add_child(GuildBits.middle(count))
		bar = GuildBits.Shares.new(7); info.add_child(bar); open_ = PageBits.Open.new(left); open_.name = "TaskMore"; open_.pressed.connect(_more); h.add_child(open_)
		pays = Kit.button(u.collect, "pay", 15); pays.pressed.connect(tab.collect); pays.custom_minimum_size = Vector2(90, 48); h.add_child(GuildBits.middle(pays))
		var aside := Kit.gap(); aside.hide(); h.add_child(aside); gold = Kit.text(""); token = Kit.text(""); over = Kit.text(""); bonus = Kit.text(""); go = Button.new(); go.text = u.goal_go.get(kind, ""); for c: Control in [gold, token, over, bonus, go]: aside.add_child(c)
	func _more() -> void:
		var p := tab.page; var about := tooltip_text.split("\n", false); var title := about[0]; about.remove_at(0)
		PageBits.about(p.panels, title, ["%s gold, %s %s" % [gold.text, token.text, str(tab.u.coins).to_lower()], bonus.text, "\n".join(about)], go.text if go.visible else "", func() -> void: GuildHome.lead(p, kind))
	## Next to large numbers there is only room for a short word. A card that asks for more than its place would push the page off the screen.
	func _short() -> void:
		var key := "%s %s %s" % [kind, gold.text, token.text]; if key == fits or not go.visible: return
		fits = key; go.text = tab.u.goal_go.get(kind, ""); if go.text == "": return
		go.tooltip_text = go.text; if get_combined_minimum_size().x > z.x: go.text = tab.u.goal_go_short
	func refresh(first := false) -> void:
		_fill(first); if go and not Phone.tall_: _short()
	func _fill(first: bool) -> void:
		var p := tab.page; var s := p.guild.state(); if i >= s.goals.size(): return
		var g: Dictionary = s.goals[i]; var fresh: bool = g.kind != kind; if fresh: _build(g)
		var u := tab.u; var done: bool = g.done > 0.0; var due := done and p.guild.waiting.any(func(m: Dictionary) -> bool: return m.kind == kind and absf(float(m.at) - float(g.done)) < 2.0); GuildBits.say(gold, Kit.num(p.guild.goal_gold())); pays.visible = due; over.visible = not due and (done or go.text == ""); go.visible = not done and go.text != ""; bar.visible = not done
		if done and not due: GuildBits.say(over, u.goal_next % Game.span(ceilf(maxf(0.0, float(GuildState.num.goal_rest) - (p.guild.now() - float(g.done))))))
		elif not done: GuildBits.say(over, "")
		if Phone.tall_: GuildBits.say(count, "" if due else over.text if done else u.of % [GuildState.total(g.by), int(g.need)])
		if version == s.version and not fresh and not first: return
		version = s.version; var n := float(g.need); var mine := int(g.by.get(p.me(), 0)); var all := GuildState.total(g.by); GuildBits.say(says, GuildState.data.goals[kind].says % int(n) if not done else str(u.goal_done)); bar.put(mine / n, (all - mine) / n, u.of % [all, int(n)], fresh or first or not p.motion()); var num := GuildState.num; var k: String = g.bonus; GuildBits.say(token, "%d" % (int(num.coins.goal) + (int(num.bonus.coins) if k == "coins" else 0)))
		GuildBits.say(bonus, "" if k == "" else GuildState.data.bonus[k] % (int(num.bonus.supplies) * (int(s.raid.size) if not s.raid.is_empty() else s.recent(p.guild.now())) if k == "supplies" else int(num.bonus[k]))); medal.tint(Pal.GOOD if done else PageBits.GOLD); modulate = Color(0.84, 0.86, 0.93) if done and not due else Color.WHITE
		var who: Array = g.by.keys().filter(func(x: String) -> bool: return s.members.has(x)); who.sort_custom(func(a: String, b: String) -> bool: return int(g.by[a]) > int(g.by[b])); tooltip_text = "%s\n%s\n%s" % [GuildState.data.goals[kind].says % int(n), u.goal_tip, (bonus.text + "\n" if flat and bonus.text != "" else "") + (u.nobody if who.is_empty() else u.helped + "\n" + "\n".join(who.slice(0, 8).map(func(x: String) -> String: return "%s: %s" % [u.you if x == p.me() else s.members[x].name, Kit.num(int(g.by[x]))])))]
		if open_: open_.tooltip_text = "%s\n%s gold, %s %s" % [GuildState.data.goals[kind].says % int(n), gold.text, token.text, str(u.coins).to_lower()]


## What the leader or an officer wants everybody to know. They can change it right here.
class Notice extends PanelContainer:
	var page: GuildPage; var was := "-"; var writing := false; var field: LineEdit; var by: Label
	func _init(p: GuildPage) -> void: page = p; add_theme_stylebox_override("panel", Kit.level("off", 14, 9) if not Phone.tall_ else Kit.level("card", 12, 4)); mouse_filter = MOUSE_FILTER_PASS
	func _build(g: GuildState, may: bool) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		var u := page.u; by = null; visible = may or not g.notice.is_empty(); var v := Kit.col(3); add_child(v)
		if writing:
			field = GuildBits.field(int(GuildState.num.notice), u.notice_hint, 15, 36.0); field.text = g.notice.get("text", ""); v.add_child(field); v.add_child(Kit.gap(0, 3)); var h := Kit.row(8); v.add_child(h); h.add_child(Kit.push())
			for q: Array in [[u.cancel, "soft", func() -> void: _write(false)], [u.save, "go", _save]]: var b := Kit.button(q[0], q[1], 14); b.custom_minimum_size = Vector2(80, Phone.tall(32.0)); b.pressed.connect(q[2]); h.add_child(b)
			field.text_submitted.connect(func(_s: String) -> void: _save()); field.grab_focus.call_deferred(); field.set_deferred("caret_column", field.text.length()); return
		if Phone.tall_:
			var none: bool = g.notice.is_empty(); v.add_child(PageBits.way(u.notice, u.notice_write if none else g.notice.text, func() -> void:
				if none: _write(true)
				else: PageBits.about(page.panels, u.notice, [g.notice.text, u.notice_by % [g.notice.name, GuildBits.ago(g.notice.at, page.guild.now()).to_lower()]], u.notice_change if may else "", _write.bind(true)))); return
		var h := Kit.row(8); v.add_child(h); h.add_child(GuildBits.middle(Kit.text(u.notice, 14, Pal.MUTED, "bold"))); if not g.notice.is_empty(): by = RaidBits.short(Kit.text("", 14, Pal.MUTED)); h.add_child(GuildBits.middle(GuildBits.wide(by)))
		else: h.add_child(Kit.push())
		if may: var b := Kit.link(u.notice_change if not g.notice.is_empty() else u.notice_write); b.size_flags_horizontal = SIZE_SHRINK_END; b.pressed.connect(_write.bind(true)); h.add_child(b)
		if not g.notice.is_empty():
			var t := Kit.wrap(g.notice.text, 15, Pal.CREAM)
			if not Phone.tall_: t.max_lines_visible = 4 if not Phone.on else 2; t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			t.tooltip_text = g.notice.text; t.mouse_filter = MOUSE_FILTER_PASS; v.add_child(t)
	func _write(on: bool) -> void:
		if not Phone.tall_: writing = on; was = "-"; refresh(); return
		page.sheet(page.u.notice, func(v: VBoxContainer, pop: Panels) -> void:
			var error := Kit.wrap("", 14, GuildBits.BAD); error.hide(); v.add_child(error)
			var h := Kit.row(10); v.add_child(h); field = GuildBits.field(int(GuildState.num.notice), page.u.notice_hint, 16, 54); field.text = page.guild.state().notice.get("text", ""); h.add_child(field)
			var yes := Kit.button(page.u.save, "go", 16); yes.custom_minimum_size = Vector2(90, 54); h.add_child(yes)
			var no := Kit.button(page.u.cancel, "quiet"); no.custom_minimum_size.y = 46; no.pressed.connect(pop.shut); v.add_child(no)
			var save := func(_s := "") -> void:
				if page.ask("edit", {notice = field.text}): pop.shut()
				else: error.text = page.told.text; error.show()
			yes.pressed.connect(save); field.text_submitted.connect(save); field.grab_focus.call_deferred(); field.set_deferred("caret_column", field.text.length()))
	func _save() -> void: if page.ask("edit", {notice = field.text}): _write(false)
	func refresh() -> void:
		var g := page.guild.state(); var may := g.officer(page.me()); if not may: writing = false
		var key := str([g.notice, may, writing]); if key != was and not (writing and was != "-" and field and is_instance_valid(field)): was = key; _build(g, may)
		if by: GuildBits.say(by, page.u.notice_by % [g.notice.name, GuildBits.ago(g.notice.at, page.guild.now()).to_lower()])


## The small fight everybody finishes together: the place, how many attacks it still takes, and the button. When a reward waits the same button collects it.
class Patrol extends PanelContainer:
	var page: GuildPage; var name_: Label; var day: Label; var line: Label; var bar: GuildBits.Shares; var have: Label; var go: Button; var pays: Button; var pic: Control; var hold: Control; var was := -2; var told := ""; var until := 0
	func _low() -> void:
		var u := page.u; add_theme_stylebox_override("panel", StyleBoxEmpty.new()); mouse_filter = MOUSE_FILTER_PASS; var all := Kit.row(10); add_child(all); var left_ := Kit.row(12)
		hold = Control.new(); hold.custom_minimum_size = Vector2(52, 52); hold.clip_contents = true; left_.add_child(GuildBits.middle(hold)); var v := Kit.col(4); v.alignment = BoxContainer.ALIGNMENT_CENTER; left_.add_child(GuildBits.wide(v))
		name_ = Kit.text(u.patrol, 16, Pal.CREAM, "bold"); v.add_child(name_); have = Kit.wrap("", 14, Pal.MUTED); v.add_child(have); bar = GuildBits.Shares.new(7.0); v.add_child(bar)
		var o := PageBits.Open.new(left_); o.name = "PatrolMore"; o.pressed.connect(func() -> void: PageBits.about(page.panels, u.patrol, [line.text, "%s. %s" % [day.text, bar.says] if bar.visible else day.text, tooltip_text])); all.add_child(o)
		var aside := Kit.gap(); aside.hide(); all.add_child(aside); day = Kit.text(""); line = Kit.text(""); aside.add_child(day); aside.add_child(line)
		go = Kit.button(u.patrol_go, "go", 16); go.name = "PatrolGo"; go.pressed.connect(_attack); pays = Kit.button(u.collect, "pay", 16); pays.name = "PatrolPays"; pays.pressed.connect(_collect); for b: Button in [go, pays]: b.custom_minimum_size = Vector2(96, 48); all.add_child(GuildBits.middle(b))
	func _init(p: GuildPage, up: bool) -> void:
		page = p; if Phone.tall_: _low(); return
		var u := p.u; add_theme_stylebox_override("panel", Kit.level("card", 12 if not up else 11, 9)); mouse_filter = MOUSE_FILTER_PASS; tooltip_text = " "; var all := Kit.row(11); add_child(all); hold = Control.new(); hold.custom_minimum_size = Vector2(96, 84) if up else Vector2(80, 80); hold.clip_contents = true; hold.mouse_filter = MOUSE_FILTER_IGNORE; hold.size_flags_vertical = SIZE_SHRINK_CENTER; all.add_child(hold)
		var v := GuildBits.wide(Kit.col(4)); all.add_child(v); var h := Kit.row(8); v.add_child(h); name_ = Kit.text(u.patrol, 17, Pal.CREAM, "serif"); h.add_child(name_); h.add_child(Kit.push()); day = GuildBits.middle(Kit.text("", 14, Pal.MUTED, "bold")); h.add_child(day)
		line = Kit.wrap("", 14, Pal.MUTED); line.add_theme_constant_override("line_spacing", -3); v.add_child(line); bar = GuildBits.Shares.new(19.0); v.add_child(bar); h = Kit.row(8); v.add_child(h); have = Kit.wrap("", 14, Pal.CREAM); have.add_theme_constant_override("line_spacing", -3); h.add_child(GuildBits.middle(GuildBits.wide(have)))
		go = Kit.button(u.patrol_go, "go", 16); go.name = "PatrolGo"; go.pressed.connect(_attack); pays = Kit.button(u.collect, "pay", 16); pays.name = "PatrolPays"; pays.pressed.connect(_collect); for b: Button in [go, pays]: b.custom_minimum_size = Vector2(110, 50) if up else Vector2(96, 44 if Phone.on else 36); h.add_child(GuildBits.middle(b))
		PageBits.through(v)
	## What everybody can do here at any time: it asks the guild directly, because the game is only saved when a patrol is done.
	func _attack() -> void:
		var g := page.guild; page.game.touch(); var before := g.state(); if not before.patrolling(): return
		var out := g.act("patrol"); if not out.ok: page.tell(str(GuildState.data.why.get(out.why, GuildState.data.why.unknown)), out.why == "wait"); refresh(); return
		page.panels.wants.emit("sound", RaidFight.NOISE[int(page.game.me.role)]); if Phone.tall_: Phone.buzz("hard" if out.critical else "hit")
		bar.flash = 1.0; if out.critical: told = page.u.patrol_critical; until = Time.get_ticks_msec() + 2500
		if out.done: page.panels.wants.emit("save", null); page.refresh()
		else: refresh()
	func _collect() -> void: page.panels.wants.emit("guild_collect", null); page.refresh(); if Phone.tall_: Phone.buzz("good")
	func refresh(first := false) -> void:
		var g := page.guild.state(); visible = g.knows() and not g.patrol.is_empty(); if not visible: return
		var u := page.u; var now := page.guild.now(); var n := int(g.patrol.n); var need := int(g.patrol.need); var on := need > 0; var num: Dictionary = GuildState.num.patrol; if n != was: was = n; if pic: pic.queue_free()
		if pic == null or pic.is_queued_for_deletion(): pic = TripsPage.View.new(n, hold.custom_minimum_size); pic.set_anchors_preset(PRESET_FULL_RECT); hold.add_child(pic)
		GuildBits.say(day, u.patrol_day % [mini(int(g.patrol.won) + int(on), int(num.daily)), int(num.daily)]); GuildBits.say(line, u.patrol_line % GuildState.data.patrol_places[n] if on else u.patrol_done); bar.visible = on; hold.modulate = Color.WHITE if on else Color(0.55, 0.6, 0.75)
		var mine := int(g.patrol.by.get(page.me(), 0)); var did := GuildState.total(g.patrol.by); if on: bar.put(mine / float(need), (did - mine) / float(need), u.of % [did, need], first or not page.motion())
		var x := int(g.pat(page.me(), now) + 1e-6); var due := not Phone.on and page.guild.waiting.any(func(m: Dictionary) -> bool: return m.kind == "patrol"); pays.visible = due; go.visible = on and not due; go.disabled = x < 1; var kind := "go" if x > 0 else "wait"; if go.get_meta("kind", "go") != kind: go.set_meta("kind", kind); Kit.paint(go, kind)
		var s: String = told if Time.get_ticks_msec() < until and on else (u.patrol_hit if x == 1 else u.patrol_hits % x if x > 0 else u.patrol_next % Game.span(ceilf(g.next_pat(page.me(), now)))) if on else u.patrol_new % Game.span(ceilf(GuildState.DAY - fmod(now, GuildState.DAY))); GuildBits.say(have, s)
		var mat := (page.game.feature("armory") as Armory).common(); tooltip_text = u.patrol_tip % [Kit.cash(page.guild.goal_gold(float(num.minutes))), int(num.mats), Armory.name_of(mat[0]).to_lower() if not mat.is_empty() else "?"]


## Who needs materials: you ask once a day, and give to the others with one click each.
class Help extends PanelContainer:
	const MOST := 4
	var page: GuildPage; var was := "-"
	func _init(p: GuildPage) -> void: page = p; add_theme_stylebox_override("panel", Kit.level("card", 12, 9 if not Phone.tall_ else 6)); mouse_filter = MOUSE_FILTER_PASS
	func refresh(_first := false) -> void:
		var g := page.guild.state(); var now := page.guild.now(); visible = g.knows() and g.members.size() > 1; if not visible: was = "-"; return
		var who := page.guild.wanting().slice(0, MOST); var me := page.me(); var asks := g.asks(me, now); var may := g.may_wish(me, now); var got: int = g.wishes[me].by.size() if g.wishes.has(me) else 0; var key := str([who, asks, may, got, who.map(func(x: String) -> String: return g.members[x].name)]); if key == was: return
		was = key; for c in get_children(): remove_child(c); c.queue_free()
		var u := page.u; var num: Dictionary = GuildState.num.help; var v := Kit.col(7); add_child(v); var h := Kit.row(10); v.add_child(h); var t := GuildBits.wide(Kit.col(2))
		if Phone.tall_:
			var tip: String = "%s\n%s" % [u.help_line % [int(num.most), int(num.mats)], u.help_tip % [int(num.paid), int(num.coins)]]; h.add_child(PageBits.way(u.help, "" if may else u.help_wait % [got, int(num.most)] if asks else u.help_full, func() -> void: PageBits.about(page.panels, u.help, [tip])))
			if may: h.add_child(_button("Ask", "soft", func() -> void: page.ask("wish"), "HelpAsk"))
			_wishes(v, who, g); return
		h.add_child(GuildBits.middle(t)); t.add_child(Kit.text(u.help, 17, Pal.CREAM, "serif")); var l := Kit.wrap(u.help_wait % [got, int(num.most)] if asks else u.help_line % [int(num.most), int(num.mats)] if may else u.help_full, 14, Pal.MUTED); l.add_theme_constant_override("line_spacing", -3); t.add_child(l)
		if may: h.add_child(_button(u.help_ask, "soft", func() -> void: page.ask("wish"), "HelpAsk"))
		_wishes(v, who, g)
	func _wishes(v: Control, who: Array, g: GuildState) -> void:
		var u := page.u; var num: Dictionary = GuildState.num.help
		for x: String in who:
			var r := Kit.row(9); v.add_child(r); r.add_child(GuildBits.middle(GuildBits.face_of(page.guild, x, 32.0))); var s := Kit.wrap(u.help_wants % g.members[x].name, 15, Pal.CREAM); s.add_theme_constant_override("line_spacing", -3); r.add_child(GuildBits.middle(GuildBits.wide(s)))
			var b := _button(u.help_go, "go", func() -> void:
				if page.ask("help", {who = x}): page.panels.wants.emit("sound", "coin"), "HelpGo"); b.tooltip_text = u.help_tip % [int(num.paid), int(num.coins)]; r.add_child(b)
	func _button(s: String, kind: String, f: Callable, id: String) -> Button: var b := Kit.button(s, kind, 15); b.name = id; b.custom_minimum_size = Vector2(76, 46.0 if Phone.tall_ else 44.0 if Phone.on else 34.0); b.pressed.connect(func() -> void: f.call(); refresh()); return GuildBits.middle(b)


## The weekly chest: the chest itself, how far it is to the next one, and the button when one waits.
class Chest extends PanelContainer:
	var page: GuildPage; var count: Label; var line: Label; var open_: Button; var road: Road; var pic: Box; var thin: PageBits.Meter
	func _init(p: GuildPage) -> void:
		page = p; if Phone.tall_: _low(); return
		var u := p.u; add_theme_stylebox_override("panel", Kit.level("card", 12, 10)); mouse_filter = MOUSE_FILTER_PASS; var all := Kit.row(12); add_child(all); pic = Box.new(); all.add_child(pic); var v := GuildBits.wide(Kit.col(3)); all.add_child(v); var h := Kit.row(8); v.add_child(h); h.add_child(Kit.text(u.chest, 17, Pal.CREAM, "serif")); h.add_child(Kit.push()); count = GuildBits.middle(Kit.text("", 14, Pal.MUTED, "bold")); h.add_child(count)
		road = Road.new(p); v.add_child(road); var foot := Kit.col(0); foot.custom_minimum_size.y = 34; foot.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(foot); line = Kit.wrap("", 14, Pal.MUTED); line.add_theme_constant_override("line_spacing", -3); foot.add_child(line); open_ = Kit.button(u.chest_open, "go", 15); open_.custom_minimum_size.y = 50.0 if Phone.tall_ else Phone.tall(32.0, 38.0); open_.pressed.connect(func() -> void: if page.ask("chest"): page.panels.wants.emit("sound", "bag"); page.refresh()); foot.add_child(open_)
	func _low() -> void:
		var u := page.u; add_theme_stylebox_override("panel", StyleBoxEmpty.new()); mouse_filter = MOUSE_FILTER_PASS; var all := Kit.row(10); add_child(all); var left := Kit.row(12)
		var hold := Control.new(); hold.custom_minimum_size = Vector2(52, 44); pic = Box.new(); pic.size = Vector2(88, 74); pic.scale = Vector2(0.59, 0.59); hold.add_child(pic); left.add_child(GuildBits.middle(hold))
		var v := Kit.col(6); v.alignment = BoxContainer.ALIGNMENT_CENTER; left.add_child(GuildBits.wide(v)); var h := Kit.row(8); v.add_child(h); h.add_child(GuildBits.wide(Kit.text(u.chest, 16, Pal.CREAM, "bold"))); count = Kit.text("", 14, Pal.MUTED); h.add_child(GuildBits.middle(count)); thin = PageBits.Meter.new(7.0, GuildBits.YOU); thin.motion = page.motion(); v.add_child(thin)
		var o := PageBits.Open.new(left); o.name = "ChestMore"; o.pressed.connect(_more); all.add_child(o)
		var aside := Kit.gap(); aside.hide(); all.add_child(aside); line = Kit.text(""); road = Road.new(page); aside.add_child(line); aside.add_child(road)
		open_ = Kit.button(u.chest_open, "go", 15); open_.custom_minimum_size = Vector2(96, 48); open_.pressed.connect(func() -> void: if page.ask("chest"): page.panels.wants.emit("sound", "bag"); page.refresh()); all.add_child(GuildBits.middle(open_))
	func _more() -> void:
		page.sheet(page.u.chest, func(v: VBoxContainer, pop: Panels) -> void:
			var r := Road.new(page); v.add_child(r); r.put(int(road.to), road.got, road.due, true)
			for k in GuildState.num.chest.size():
				var l := Kit.wrap(page.u.chest_tip.get_slice("\n", 0) % [k + 1, GuildState.chest_need(k), int(GuildState.num.chest_raid)] if k == 0 else "", 14, Pal.MUTED); l.size.x = pop.page.x; if k == 0: v.add_child(l)
				else: l.free()
				var c := GuildState.chest_of(k); var x := Kit.wrap("%d:  %s, %d materials, %d guild coins" % [GuildState.chest_need(k), Kit.cash(page.guild.goal_gold(c.minutes)), int(c.mats), int(c.coins)], 15, Pal.CREAM); x.size.x = pop.page.x; v.add_child(x)
			var last := Kit.wrap(line.text, 14, Pal.MUTED); last.size.x = pop.page.x; v.add_child(last))
	func refresh(first := false) -> void:
		var g := page.guild.state(); var u := page.u; var steps: Array = GuildState.num.chest; var n := int(g.chest.n); var due := g.chests(page.me()); var last := int(steps[-1].need); var next := g.chest_next(); var extra := g.knows() and n >= last; GuildBits.say(count, u.chest_count % ([n, next] if extra and next > 0 else [mini(n, last), last])); open_.visible = due > 0; line.visible = due < 1; if thin: thin.put(minf(n, last) / float(last), first)
		road.put(n, g.chest_steps(), due, first or not page.motion()); pic.put(due > 0, g.chest_steps() >= steps.size() and due < 1 and (not extra or next < 1))
		GuildBits.say(line, u.chest_sub if g.chest_steps() < steps.size() or due > 0 else "%s. %s" % [u.chest_all, u.chest_new] if not extra else u.chest_extra % next if next > 0 else "%s. %s" % [u.chest_extra_all, u.chest_new])


## The chest, large: dull while it fills, in the light when it can be opened, with the lid up when all of it is taken.
class Box extends Control:
	var due := false; var empty := false
	func _init() -> void: custom_minimum_size = Vector2(88, 0); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; resized.connect(queue_redraw)
	func put(d: bool, e: bool) -> void: if d != due or e != empty: due = d; empty = e; queue_redraw()
	func _draw() -> void:
		if not Phone.on: draw_style_box(Kit.level("inset"), Rect2(Vector2.ZERO, size))
		var m := size / 2 + Vector2(0, 4); var c := Color.WHITE if due else Color(1.0, 0.84, 0.84)
		if due: PrestigePage.rays(self, m, minf(size.x, size.y) * 0.62, 0.12, 0.26)
		draw_texture_rect(Pal.glow_tex(), Rect2(m + Vector2(-40, 14), Vector2(80, 20)), false, Color(0, 0, 0.03, 0.9)); var wood := Color("9c5f2e") * c; var dark := Color("5c3318") * c; var gold := Color("f0bf55") * c; var k := m + Vector2(-30, -26)
		draw_style_box(Kit.flat(wood.darkened(0.12), 3, dark), Rect2(k + Vector2(0, 20), Vector2(60, 28)))
		for y: float in [29.0, 38.5]: draw_rect(Rect2(k + Vector2(2, y), Vector2(56, 1.2)), Color(dark, 0.8))
		if empty: draw_style_box(Kit.flat(Color("2b1709"), 3, dark), Rect2(k + Vector2(2, 12), Vector2(56, 10))); var up := Kit.flat(wood, 7, dark); up.corner_radius_bottom_left = 1; up.corner_radius_bottom_right = 1; draw_style_box(up, Rect2(k + Vector2(0, -1), Vector2(60, 14)))
		else: var lid := Kit.flat(wood.lightened(0.10), 11, dark); lid.corner_radius_bottom_left = 1; lid.corner_radius_bottom_right = 1; draw_style_box(lid, Rect2(k, Vector2(60, 21))); draw_rect(Rect2(k + Vector2(9, 3), Vector2(42, 2)), Color(1, 0.9, 0.7, 0.28 * c.r))
		for x: float in [6.0, 48.0]: draw_rect(Rect2(k + Vector2(x, 1), Vector2(6, 46)), gold.darkened(0.10)); draw_rect(Rect2(k + Vector2(x, 1), Vector2(1.6, 46)), gold.lightened(0.35))
		draw_rect(Rect2(k + Vector2(0, 19), Vector2(60, 3.4)), gold.darkened(0.05)); draw_style_box(Kit.flat(gold.lightened(0.12), 3, dark), Rect2(k + Vector2(23, 15), Vector2(14, 15))); draw_circle(k + Vector2(30, 21), 2.2, dark, true, -1, true); draw_rect(Rect2(k + Vector2(29.2, 21), Vector2(1.6, 5)), dark)


class Road extends Control:
	var page: GuildPage; var n := 0.0; var to := 0.0; var got := 0; var due := 0
	func _init(p: GuildPage) -> void: page = p; custom_minimum_size.y = 38; mouse_filter = MOUSE_FILTER_PASS; set_process(false)
	func put(x: int, steps: int, wait: int, now: bool) -> void:
		if x == to and steps == got and wait == due and not now: return
		to = x; got = steps; due = wait; if now: n = x
		set_process(page.motion() and n != to); queue_redraw()
	func _process(d: float) -> void: n = lerpf(n, to, 1.0 - exp(-d * 6.0)); if absf(n - to) < 0.02: n = to; set_process(false)
	func _notification(what: int) -> void: if what == NOTIFICATION_PROCESS: queue_redraw()
	func _at(k: int) -> float: return (size.x - 10.0) * float(GuildState.num.chest[k].need) / float(GuildState.num.chest[-1].need)
	func _get_tooltip(at: Vector2) -> String:
		var k := 0; for i in GuildState.num.chest.size(): if absf(at.x - _at(i)) < absf(at.x - _at(k)): k = i
		if page.guild.state().chest_next() > 0: k = maxi(k, page.guild.state().chest_steps()) if got >= GuildState.num.chest.size() else k
		var c := GuildState.chest_of(k); return page.u.chest_tip % [k + 1, GuildState.chest_need(k), int(GuildState.num.chest_raid), Kit.cash(page.guild.goal_gold(c.minutes)), int(c.mats), int(c.coins)]
	func _draw() -> void:
		var last := float(GuildState.num.chest[-1].need); var y := 11.0; PageBits.bar(self, Rect2(0, y - 4, size.x, 8), (minf(n, last) / last) * (size.x - 10.0) / size.x if n < last else 1.0, GuildBits.YOU)
		for k in GuildState.num.chest.size():
			var m := Vector2(_at(k), y); var full: bool = k < got; var wait: bool = full and k >= got - due; var c := Pal.EMBER if wait else Pal.GOOD if full else Color("b4a7a8"); draw_circle(m, 9.0, Pal.INK, true, -1, true); draw_circle(m, 7.5, c if full else Pal.CARD, true, -1, true); draw_arc(m, 7.5, 0, TAU, 28, c, 1.6, true)
			if full: draw_polyline(PackedVector2Array([m + Vector2(-3.4, 0.2), m + Vector2(-0.8, 2.8), m + Vector2(3.8, -2.8)]), Pal.INK, 1.8, true)
			var t := str(int(GuildState.num.chest[k].need)); draw_string(Kit.sans(true), Vector2(m.x - 20, 34), t, HORIZONTAL_ALIGNMENT_CENTER, 40, 14, c if full else Pal.MUTED)
