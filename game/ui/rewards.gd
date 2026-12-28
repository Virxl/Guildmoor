extends VBoxContainer
## Phone list. Only personal goals and guild mail pay here. Achievements already belong to you.
var goals: Goals
var guild: Guild
var medals: Achieve
var panels: Panels
var grid := PageBits.Tiles.new(1, 68, 7)
var bar: ScrollContainer
var all := Kit.button("", "go", 17)
var cards := {}
var fresh := {}
var due := false
var last := -1000
var collected := -1000

func setup(g: Goals, p: Panels) -> void:
	goals = g; guild = g.game.feature("guild"); medals = g.game.feature("achieve"); panels = p
	size_flags_vertical = SIZE_EXPAND_FILL; add_theme_constant_override("separation", 8)
	grid.cols = clampi(int(p.page.x / 360.0), 1, 3)
	bar = p._scroll(grid, 0); bar.size_flags_vertical = SIZE_EXPAND_FILL; add_child(bar)
	bar.get_child(0).add_theme_constant_override("margin_right", 6)
	all.name = "CollectAll"; all.custom_minimum_size.y = 54; all.pressed.connect(_take); add_child(all)

func _take() -> void:
	if Time.get_ticks_msec() - collected < 350: return
	collected = Time.get_ticks_msec()
	var main: Node = panels
	while main and not main.has_method("_do"): main = main.get_parent()
	if not main: return
	# Same two claims, in the same order as the away report. No changes to guild coins or achievement IDs.
	goals.game.touch()
	var mail := not guild.waiting.is_empty()
	if mail: guild.collect()
	var pay := GoalsCoins.take(main, "", all.get_global_rect().get_center())
	if mail or pay.steps > 0:
		if pay.steps == 0: main.sound.say("coin")
		Phone.buzz("good"); panels.wants.emit("save", null)
	refresh(true)

func _guild_rows(list: Array) -> void:
	var totals := {}
	for m: Dictionary in guild.waiting:
		if not totals.has(m.kind): totals[m.kind] = {gold = 0.0, mats = 0, coins = 0, count = 0}
		var x: Dictionary = totals[m.kind]; x.gold += guild.goal_gold(m.minutes); x.mats += int(m.get("mats", 0)); x.coins += int(m.get("coins", 0)); x.count += 1
	for k: String in totals:
		var x: Dictionary = totals[k]
		var title: String = {"chest": "Weekly chest", "patrol": "Patrol"}.get(k, "Guild task")
		var sign: String = GuildState.data.goals.get(k, {}).get("icon", "bags")
		if GuildState.data.goals.has(k): title = "Guild task: " + str(GuildState.data.log.goals[k]).replace("clicks", "taps")
		if x.count > 1: title += " (x%d)" % x.count
		var pay := Kit.cash(x.gold) + (" and %d materials" % x.mats if x.mats > 0 else "")
		var details := ["Guild reward", title, pay]
		if x.coins > 0: details.append("%d guild coins already added" % x.coins)
		list.append(_entry("mail:" + k, sign, title, pay, 1.0, 0, details))
	if not guild.has(): return
	var u := GuildState.data.ui as Dictionary; var num := GuildState.num; var state := guild.state()
	for q: Dictionary in state.goals:
		var spec: Dictionary = GuildState.data.goals[q.kind]; var n := GuildState.total(q.by)
		var title: String = spec.says % int(q.need)
		var count := "%d / %d" % [n, int(q.need)]
		var info := ["Guild task", title, count, "Your share: %d" % int(q.by.get(guild.link.me, 0))]
		var bonus: String = q.bonus
		if bonus != "":
			var size_ := int(state.raid.size) if not state.raid.is_empty() else state.recent(guild.now())
			info.append(GuildState.data.bonus[bonus] % (int(num.bonus[bonus]) * (size_ if bonus == "supplies" else 1)))
		var who: Array = q.by.keys().filter(func(x: String) -> bool: return state.members.has(x))
		who.sort_custom(func(a: String, b: String) -> bool: return int(q.by[a]) > int(q.by[b]))
		var names := PackedStringArray()
		for x: String in who.slice(0, 8): names.append("%s: %s" % [u.you if x == guild.link.me else state.members[x].name, Kit.num(int(q.by[x]))])
		info.append(u.nobody if names.is_empty() else u.helped + "\n" + "\n".join(names))
		if q.done > 0.0:
			var next: String = u.goal_next % Game.span(ceilf(maxf(0.0, float(num.goal_rest) - (guild.now() - float(q.done)))))
			if guild.waiting.any(func(m: Dictionary) -> bool: return m.kind == q.kind and absf(float(m.at) - float(q.done)) < 2.0):
				for row: Dictionary in list:
					if row.id == "mail:" + q.kind: row.info.append_array(info.slice(1)); row.info.append(next)
			else: list.append(_entry("task:" + q.kind, spec.icon, title, next, 1.0, 3, info + [next]))
			continue
		info.insert(3, "%s and %d guild coins" % [Kit.cash(guild.goal_gold()), int(num.coins.goal)])
		info.append(u.goal_tip)
		list.append(_entry("task:" + q.kind, spec.icon, title, "Guild task", n / float(q.need), 2, info, count))

func focus_task() -> void:
	for i in 4: await get_tree().process_frame
	if not is_visible_in_tree(): return
	for c: Reward in grid.order:
		if c.entry.id.begins_with("task:") or c.entry.id.begins_with("mail:"):
			bar.ensure_control_visible(c); return

func _entry(id: String, sign: String, title: String, line: String, share: float, group: int, info: Array, count := "") -> Dictionary:
	return {id = id, sign = sign, title = title, line = line, share = share, group = group, info = info, count = count}

func refresh(force := false) -> void:
	var now := Time.get_ticks_msec()
	if not force and now - last < 700: return
	last = now
	var list := []; var n := guild.waiting.size()
	_guild_rows(list)
	for g: Dictionary in goals.list():
		var pay := goals.reward_text(goals.reward(g.t)); var count := goals.progress(g)
		if g.done: n += 1
		list.append(_entry(g.id, g.id, g.says, pay, g.share, 0 if g.done else 2, ["Personal goal", g.says, count, pay], "" if g.done else count))
	fresh.merge(medals.fresh); medals.fresh.clear()
	var total: String = Achieve.ui.count % [medals.count(), Achieve.all.size()]
	for a: Dictionary in Achieve.all:
		var got := medals.has(a); var progress := medals.progress(a)
		var group := (1 if fresh.has(a.id) else 3) if got else 2
		list.append(_entry(a.id, a.sign, a.name if got else str(a.says).trim_suffix("."), progress if got else "Achievement", medals.share(a), group, ["Achievement", a.name, a.says, progress, total, Achieve.ui.help], "" if got else progress))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.group != b.group: return a.group < b.group
		if a.group == 0 and a.id.begins_with("mail:") != b.id.begins_with("mail:"): return a.id.begins_with("mail:")
		if a.share != b.share: return a.share > b.share
		return a.id < b.id)
	var next := {}; var order: Array[Control] = []
	for x: Dictionary in list:
		var c: Reward = cards.get(x.id)
		if not c: c = Reward.new(panels, x.sign)
		c.put(x); next[x.id] = c; order.append(c)
	cards = next
	if order != grid.order: grid.put(order)
	due = n > 0; all.visible = due; all.text = goals.ui.collect_all + "  (%d)" % n

class Reward extends Button:
	var entry := {}
	var medal: PageBits.Medal
	func _init(p: Panels, sign: String) -> void:
		name = "More"; Hud._bare(self); Kit.give(self); focus_mode = FOCUS_NONE
		medal = PageBits.Medal.new(sign, 34, Pal.CREAM); medal.position = Vector2(11, 17); add_child(medal)
		pressed.connect(_more.bind(p))
	func _more(p: Panels) -> void:
		var k: String = entry.id.trim_prefix("task:") if entry.group == 2 else ""
		var page: String = {donate = "company", supply = "raid", hit = "raid", upgrade = "yard", craft = "gear"}.get(k, "")
		var go: String = GuildState.data.ui.goal_go.get(k, "") if page != "" else ""
		PageBits.about(p, entry.info[0], entry.info.slice(1), go, func() -> void:
			p.wants.emit("page", page)
			if page == "company" and p.kind == page: (p.body.get_child(0) as GuildPage).turn("hall"))
	func put(x: Dictionary) -> void:
		if entry == x: return
		entry = x; medal.tint(Pal.GOOD if x.group == 0 else Pal.MUTED); queue_redraw()
	func _draw() -> void:
		draw_style_box(Kit.level("card"), Rect2(Vector2.ZERO, size))
		var w := size.x - 70.0; var left := HORIZONTAL_ALIGNMENT_LEFT
		draw_string(Kit.sans(true), Vector2(56, 25), Kit.cut(entry.title, w, 15, true), left, -1, 15, Pal.CREAM)
		var count: String = entry.count; var pw := Kit.sans().get_string_size(count, left, -1, 14).x
		draw_string(Kit.sans(), Vector2(56, 47), Kit.cut(entry.line, w - pw - 6, 14), left, -1, 14, Pal.GOOD if entry.group == 0 else Pal.MUTED)
		if count != "":
			draw_string(Kit.sans(), Vector2(56 + w - pw, 47), count, left, -1, 14, Pal.MUTED)
			PageBits.bar(self, Rect2(56, 55, w, 5), entry.share, Pal.EMBER)
