extends Node
## The game with fingers only, on the glass of a phone: w8.sh NAME click phoneclick --phone [size=0..7] [part=pages|gear|start|touch|back|upright] [only=company,raid: these pages] [ui=0..2, the size of the text] (TIME=400 for all of it, in the background)
## Every page at every size: what can be tapped is on the glass, not under the camera, not under something else and large enough. Then dragging, holding, several fingers and the keyboard.
const SIZES := [[1600, 720, 320.0, 90], [2400, 1080, 420.0, 0], [2400, 1080, 420.0, 110], [2340, 1080, 391.0, 90], [2560, 1600, 320.0, 0], [1080, 2400, 420.0, 90], [720, 1520, 320.0, 50], [1600, 2560, 320.0, 0]]        # dots, dpi, and the camera hole at the left, or on top of a phone held upright
const LEAST := 46.0                  # 53 units are 44 dp. A little less is still fine where two buttons stand beside each other
const FILE := "user://phoneclick.json"
var reading := false        # a sheet with nothing but words
var main: Node; var bad := 0; var n := 0; var tag := ""; var pressed := []; var heard := {}; var glass := Vector2i.ZERO; var only: PackedStringArray = []
func ok(c: bool, what: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL %s: %s" % [tag, what])
## By the clock on the wall as well: on a busy machine a long frame ends the timer at once, and the finger would not have rested at all.
func wait(s: float) -> void:
	var t := Time.get_ticks_msec(); await get_tree().create_timer(s).timeout; while Time.get_ticks_msec() - t < s * 1000.0: await get_tree().process_frame
func frames(k := 2) -> void: for i in k: await get_tree().process_frame


# ---- fingers

func touch(at: Vector2, down: bool, i := 0) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.pressed = down; e.position = at * main.K; Input.parse_input_event(e); await get_tree().process_frame
func slide(from: Vector2, to: Vector2, i := 0) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = to * main.K; e.relative = (to - from) * main.K; e.screen_relative = e.relative; Input.parse_input_event(e); await get_tree().process_frame
func tap(at: Vector2) -> void: await touch(at, true); await touch(at, false); await frames()
func drag(from: Vector2, by: Vector2, rest := 0.12) -> void:
	await touch(from, true); for i in 10: await slide(from + by * i / 10.0, from + by * (i + 1) / 10.0)
	await wait(rest); await touch(from + by, false); await frames()
func mid(c: Control) -> Vector2: return Fingers.seen(c).get_center()
## Pulls the lists it lies in first, as anybody would who cannot see it.
func press(c: Control) -> void: await reach(c); await tap(mid(c))
func reach(c: Control) -> void:
	var n := c.get_parent(); while n:
		if n is ScrollContainer: (n as ScrollContainer).ensure_control_visible(c); await frames(1)
		n = n.get_parent()
	await frames(3)
func in_strip(c: Node) -> bool:
	while c: if c is PageBits.Strip: return true
	else: c = c.get_parent()
	return false
## Whether a dialog is on the glass. Upright it stands on the foot, and only its head has to stay under the camera.
func fits(r: Rect2) -> bool: return safe().grow(1.0).encloses(r) if not Phone.tall_ else Rect2(0, Phone.edge.y, main.W, main._tall() - Phone.edge.y).grow(1.0).encloses(r)
## Lists in it that have to be pulled up and down.
func long_lists(c: Node) -> Array: return c.find_children("*", "ScrollContainer", true, false).filter(func(x: ScrollContainer) -> bool: return not Phone.tall_ or (not x is PageBits.Strip and x.get_v_scroll_bar().max_value > x.get_v_scroll_bar().page + 1.0))
func _heard(b: BaseButton) -> void: pressed.append(b)
func listen() -> void:
	pressed.clear(); for b: BaseButton in main.find_children("*", "BaseButton", true, false): if not heard.has(b.get_instance_id()): heard[b.get_instance_id()] = true; b.pressed.connect(_heard.bind(b))


# ---- a page

func safe() -> Rect2: var e := Phone.edge; return Rect2(e.x, e.y, main.W - e.x - e.z, main._tall() - e.y - e.w)
func words(c: Control) -> String: return "%s '%s'" % [c.get_script().get_global_name() if c.get_script() and c.get_script().get_global_name() != "" else c.get_class(), str(c.get("text")) if c.get("text") else str(c.name) + " in " + (c.get_parent().get_script().get_global_name() if c.get_parent().get_script() else str(c.get_parent().name))]
## Notes come and go, and are not what this is about.
func clear() -> void:
	for t: Control in main.toasts.all: t.queue_free()
	main.toasts.all.clear()
## The page of this kind that is open now.
## The finder with everything it can have: guilds, invitations, requests, rewards that wait and blocked players.
func full_finder() -> void:
	var gl: Guild = main.game.feature("guild"); var had := gl.link; gl.link = load("res://dev/shot_guild_link.gd").new(); gl.link.me = had.me; gl.muted.x9 = "Loud Larry"; gl.waiting.append({kind = "chest", minutes = 30.0, at = 1.0, coins = 0, mats = 0})
	guild().turn("create"); guild().turn("find"); await wait(0.4); await look("find a guild, full")
	if Phone.tall_:
		var results: ScrollContainer = (guild().body as GuildFind).hold.get_child(0)
		var first: Control = results.get_child(0).get_child(0).get_child(0)
		ok(first is GuildFind.Clan and Fingers.seen(first).size.y >= 44.0, "the first guild is visible with invitations and rewards waiting")
	gl.link = had; gl.muted.clear(); gl.waiting.clear(); guild().turn("create"); guild().turn("find"); await wait(0.2)
func page(kind: Script) -> Node: return main.panels.find_children("*", "", true, false).filter(func(c: Node) -> bool: return is_instance_of(c, kind) and not c.is_queued_for_deletion())[0]
func guild() -> GuildPage: return page(GuildPage)
## What is wrong with what is on the glass now. top: only what lies on this, because the rest is covered.
func look(what: String, top: Node = null) -> void:
	clear(); await frames(3); var from: Node = top if top else main; var glass_ := safe().grow(1.0); var whole := Rect2(0, 0, main.W, main._tall()).grow(1.0); var all: Array = from.find_children("*", "Control", true, false).filter(Fingers.taps); var seen := {}; var open: Panels = main.panels
	if open.visible and top == null: all = all.filter(func(c: Control) -> bool: return open.is_ancestor_of(c) or not open.get_global_rect().grow(2.0).encloses(Fingers.seen(c)))        # the page lies over them
	for c: Control in all: var r := Fingers.seen(c); if r.size.x > 6.0 and r.size.y > 6.0: seen[c] = r
	ok(seen.size() > 0 or what == "window, credits" or reading, what + ": there is something to tap")
	if top == null and open.visible: var need := open.body.get_combined_minimum_size().x; ok(need <= open.page.x + 1.0, "%s: the page is not wider than its place, %.0f of %.0f" % [what, need, open.page.x])
	for c: Control in seen:
		var r: Rect2 = seen[c]; var full := c.get_global_rect(); ok(glass_.encloses(r), "%s: %s is on the glass %s" % [what, words(c), r]); var list := Fingers.list(c)
		ok((r.size.x > full.size.x - 1.5 or in_strip(c)) and (list != null or r.size.y > full.size.y - 1.5), "%s: %s is not cut off, %s of %s" % [what, words(c), r.size, full.size])
		var hit := Fingers.pick(main, r.get_center()); ok(hit != null and (hit == c or c.is_ancestor_of(hit)), "%s: %s is under %s" % [what, words(c), words(hit) if hit else "nothing"])
		if r.size.y < full.size.y - 1.0 or r.size.x < full.size.x - 1.0: continue        # half scrolled out
		for x in 2:
			var grow := maxf(0.0, Fingers.SIZE - r.size[x]) / 2.0; if grow <= 0.0: continue
			var room := [grow, grow]
			for q: Control in seen:
				if q == c: continue
				var o: Rect2 = seen[q]; var y := 1 - x; if o.end[y] <= r.position[y] + 2.0 or o.position[y] >= r.end[y] - 2.0: continue
				if o.position[x] >= r.end[x] - 1.0: room[1] = minf(room[1], maxf(0.0, (o.position[x] - r.end[x]) / 2.0))
				elif o.end[x] <= r.position[x] + 1.0: room[0] = minf(room[0], maxf(0.0, (r.position[x] - o.end[x]) / 2.0))
			room[0] = minf(room[0], r.position[x]); room[1] = minf(room[1], whole.end[x] - r.end[x]); var z: float = r.size[x] + room[0] + room[1]; ok(z >= LEAST, "%s: %s has room for a finger, %.0f of %.0f units %s" % [what, words(c), z, LEAST, "across" if x == 0 else "high"])
	var keys := seen.keys()
	for i in keys.size(): for j in range(i + 1, keys.size()): if not keys[i].is_ancestor_of(keys[j]) and not keys[j].is_ancestor_of(keys[i]): ok(not seen[keys[i]].grow(-1.0).intersects(seen[keys[j]]), "%s: %s and %s are apart, %s and %s" % [what, words(keys[i]), words(keys[j]), seen[keys[i]], seen[keys[j]]])
	for l: Label in from.find_children("*", "Label", true, false):
		if not l.is_visible_in_tree() or (open.visible and top == null and not open.is_ancestor_of(l)) or l.text.strip_edges() == "" or l.modulate.a < 0.1: continue
		var r := l.get_global_rect(); var s := Fingers.seen(l); if s.size.x < 1.0 or s.size.y < 1.0: continue
		ok(s.size.x > r.size.x - 2.0 or in_strip(l), "%s: the words '%s' are not cut off, %.0f of %.0f" % [what, l.text.left(40), s.size.x, r.size.x]); ok(whole.encloses(s), "%s: the words '%s' are on the glass %s in %s" % [what, l.text.left(40), s, whole])
		if Fingers.list(l) == null and l.get_line_count() * 8 < r.size.y: ok(s.size.y > r.size.y - 3.0, "%s: the words '%s' are not cut off below, %.0f of %.0f" % [what, l.text.left(40), s.size.y, r.size.y])


## A finger on a button in a list pulls the list and presses nothing.
func pulls(what: String, top: Node = null) -> void:
	for s: ScrollContainer in (top if top else main).find_children("*", "ScrollContainer", true, false):
		var bar := s.get_v_scroll_bar(); if not s.is_visible_in_tree() or bar.max_value <= bar.page + 40.0: continue
		var r := Fingers.seen(s); if r.size.y < 60.0 or r.size.x < 40.0: continue
		bar.value = 0; await frames(3); listen(); var at := r.get_center(); for b: Control in s.find_children("*", "BaseButton", true, false): if Fingers.taps(b) and Fingers.seen(b).size.y > 20.0 and Fingers.seen(b).size.x > 20.0: at = mid(b); break
		var was := bar.value; await drag(at, Vector2(0, -minf(110.0, at.y - 4.0))); ok(bar.value > was + 20.0, "%s: a finger pulls the list, %.0f then %.0f" % [what, was, bar.value]); ok(pressed.is_empty(), "%s: and presses nothing: %s" % [what, pressed.map(words)])
		var there := bar.value; await drag(r.get_center(), Vector2(0, 90)); ok(bar.value < there, "%s: and back again, %.0f then %.0f of %.0f, %s" % [what, there, bar.value, bar.max_value - bar.page, r])
		return


## The same page once improving has begun, and the question before old items are melted.
func old_gear() -> void:
	var p: GearPage = page(GearPage); var a := p.arm; var road: Array = p.game.road.duplicate(); for n in 2: p.game.road.append({n = n, star = 1, cash = 1.0, bags = 5, at = p.game.now(), first = true, part = 1.0, drops = []})
	for x: Dictionary in Armory.all: if x.tier < 8: a.own[x.id] = true; (p.game.feature("collection") as Collection).have["item:" + x.id] = 1
	a.plus.clear(); a.wear_best(); p.look_at_place("weapon"); p.refresh(); await wait(0.3); ok(p.says.visible and (p.melt.visible or Phone.tall_) and not a.old_items().is_empty(), "improving and melting are there"); ok(p.says.get_line_count() * p.says.get_line_height() <= p.says.size.y + 2.0 if Phone.tall_ else Kit.sans(true).get_string_size(p.says.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p.says.get_theme_font_size("font_size")).x <= p.says.size.x, "the sentence fits"); await look("equipment, improving")
	a.plus[a.worn.weapon] = 10; p.refresh(); await wait(0.2); await look("equipment, improved"); 
	if Phone.tall_:        # upright melting is in the sheet with the materials
		await press(p.find_child("Materials", true, false)); await wait(0.5); await look("equipment, materials", main.pop); await press(main.pop.find_child("melt", true, false))
	else: await press(p.melt)
	await wait(0.3); ok(p.ask != null, "a tap asks about the old items"); if p.ask: await look("equipment, melting", p.ask); await press(p.ask.no); await wait(0.2); ok(p.ask == null and a.gone.is_empty(), "no is no")
	p.game.road = road; p.refresh()


## What a calm page keeps behind a tap: each of these opens a sheet that fits, and closes again.
func behind(on: Node, names: Array, what: String) -> void:
	if not Phone.tall_: return
	for n: String in names:
		var b := on.find_child(n, true, false) as BaseButton; ok(b != null and b.is_visible_in_tree(), "%s: %s is there" % [what, n]); if b == null or not b.is_visible_in_tree(): continue
		reading = true; await press(b); await over("%s, %s" % [what, n]); reading = false
## Everything in it, one page after the other, only by tapping.
func pages() -> void:
	if only.is_empty() or "yard" in only: await yard()
	else: main._go("yard"); await wait(0.5)
	for k: String in ["company", "raid", "gear", "goals"]: if only.is_empty() or k in only: await one_page(k)
	if only.is_empty() or "settings" in only: await settings()
	if only.is_empty() or "windows" in only: await windows()
func yard() -> void:
	main._go("yard"); await wait(0.9); await look("town"); await big_chest(); await pulls("upgrades"); var shop: Shop = main.side.shop
	for b: Button in shop.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text in [Shop.words.heads.gear, Shop.words.heads.clicks]): await press(b); await wait(0.5); await look("upgrades, " + b.text)
## The chest is what you look at and what a thumb finds. The town behind it can still be reached, and it calms down again.
func big_chest() -> void:
	var v: Vista = main.vista; var f: Rect2 = main.free_rect(); var one: float = main.pic_w / main.seen.size.x; var foot: Vector2 = main._to_ui(v.middle_of_chest()); var wide := 62.0 * Vista.CHEST_BIG * one; var g: Game = main.game; var st := v.stations[0]; g.settings.motion = true; v.set_motion(true)
	ok(wide >= f.size.x * 0.33, "the chest takes a third of the town, %.0f of %.0f" % [wide, f.size.x]); ok(absf(foot.x - f.get_center().x) < 4.0, "in the middle, %.0f of %.0f" % [foot.x, f.get_center().x]); ok(foot.y < f.end.y and main._to_ui(v.over_chest()).y > main.TOP + f.size.y * 0.35, "all of it is on the glass")
	for q: Vector2 in [Vector2(0, -12), Vector2(-0.45, -80), Vector2(0.45, -80), Vector2(-0.3, -150), Vector2(0.3, -150), Vector2(0, -215)]: var at: Vector2 = foot + Vector2(q.x * wide, q.y * one); ok(Fingers.one.meant(at)[0] == null and main._under(main._to_world(at), false).get("what", "") == "stone", "a finger finds it at %s" % q)
	var far := []        # houses that no finger can reach
	for s in v.stations.slice(1):
		var yes := false
		for y: float in [6.0, 18.0, 30.0, 44.0, 58.0]: for x: float in [0.0, -20.0, 20.0, -32.0, 32.0]:
			if yes: continue
			var m: Vector2 = s.position + Vector2(x, -y) * v._size(s.k); var at: Vector2 = main._to_ui(m); yes = f.has_point(at) and main._under(m, false).get("k", -1) == s.k and Fingers.one.meant(at)[0] == null
		if not yes: far.append(s.k)
	print("RESULT houses under a box: ", far); ok(far.all(func(k: int) -> bool: return k >= 10), "the houses of the two nearest rows can be tapped, not %s" % [far])
	g.rules.bank = maxf(g.rules.bank, 1e30); await wait(0.6); var c: Clicks = g.feature("clicks"); var lv := c.level("crowbar"); ok(lv >= 0 and [main.more, main.head, main.fest, main.clan].all(func(x: Control) -> bool: return not x.visible), "nothing else lies over the town")
	for i in 14: v.tapped(); await wait(0.03)
	ok(st.heat > 0.6 and st.hoard.visible, "many taps warm it, %.2f" % st.heat); v.tapped(true); await wait(4.2); ok(st.heat == 0.0 and not st.hoard.visible and st.scale == st.full and st.squash == 0.0 and v.spill.get_child_count() == 0, "and it calms down: %.2f, %s, %d left" % [st.heat, st.scale, v.spill.get_child_count()])
	g.settings.motion = false; v.set_motion(false); var was: Vector2 = st.lid.position; main._tapped(5.0, true); await wait(0.1); ok(st.scale == st.full and st.lid.position == was and v.spill.get_child_count() == 0 and main.coins.all.is_empty(), "nothing moves without animations"); g.settings.motion = true; v.set_motion(true); await wait(1.2)
## What has just been opened: a sheet over the page on a phone held upright, a part of the page everywhere else.
func over(what: String) -> void:
	if not Phone.tall_: await look(what); return
	await wait(0.5); ok(main.pop.visible, what + ": the sheet is there"); if not main.pop.visible: return
	await look(what, main.pop); ok(fits(main.pop.get_global_rect()), "%s: all of it is on the glass %s" % [what, main.pop.get_global_rect()]); main.pop.shut(false); await wait(0.2)
func one_page(k: String) -> void:
		await press(main.icons[k]); await wait(0.7); ok(main.opener == k and main.panels.visible, k + " opens with a tap"); if not main.panels.visible: return
		match k:
			"company":
				var p := guild()
				for t: String in p._tabs(): await press(p.words[t]); await wait(0.3); ok(p.tab == t, "the tab %s opens" % t); await look("guild, " + t); await pulls("guild, " + t)
				p.turn("members"); await frames(); main._go("yard"); await wait(0.8); main._go("company"); await wait(0.3); p = guild()
				ok(p.tab == "members", "the guild keeps its tab"); p.turn("clan"); await wait(0.3); await behind(p, ["PatrolMore", "ChestMore"], "guild")
				await press(p.find_child("Tasks", true, false)); await wait(0.4); ok(main.opener == "goals" and GoalsPanel.tab == 0, "tasks lead to rewards")
				await press(main.icons.company); await wait(0.4); p = guild()
				if Phone.tall_:
					var fold := p.find_child("Fold_guild", true, false) as BaseButton; await press(fold); await wait(0.2); await look("guild, unfolded"); await press(fold); p.turn("hall"); await wait(0.3); await behind(p, ["HallMore"], "guild hall")
				p.turn("members"); await frames(); (p.body as GuildMembers)._invite(true); await over("guild, invite"); (p.body as GuildMembers).open_("p1"); await over("guild, somebody else"); p.editing = true; p._build(); await look("guild, edit"); await pulls("guild, edit"); p.editing = false; p._build()
			"raid":
				await look("raid"); if page(RaidFight): await behind(page(RaidFight), ["FightMore"], "raid")
				for o: Node in main.panels.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is RaidPanel.Off):
					o._ask(true); await wait(0.7 if Phone.tall_ else 0.0); await look("raid, call off", main.pop if Phone.tall_ else null)
					if Phone.tall_: main.pop.shut(false)
			"gear":
				for s: String in ["weapon", "ring"]: (page(GearPage) as GearPage).look_at_place(s); await wait(0.2); await look("equipment, " + s); await pulls("equipment, " + s)
				if Phone.tall_:
					(page(GearPage) as GearPage).show_sets(); await wait(0.3); await look("equipment, sets"); await behind(page(GearPage), ["Worn", "Best", "Materials"], "equipment")
					var s: GearSets.Set = (page(GearPage) as GearPage).sets[1]; var small := s.small; (page(GearPage) as GearPage).roll.go(0.0, false); await wait(0.2); await press(s.head); await wait(0.2); ok(s.small != small, "a tap opens or closes a set"); await look("equipment, another set"); GearSets.Set.picked = false
				await old_gear()
			"goals":
				var p: GoalsPanel = (page(GoalsPanel) as GoalsPanel)
				if Phone.tall_:
					ok(not main.tracker.is_visible_in_tree(), "no box with goals over the town"); p.show_tab(0); await wait(0.3); await behind(p, ["More"], "goals")
				for i in 3: p.show_tab(i); await wait(0.3); await look("goals, tab %d" % i); await pulls("goals, tab %d" % i)
				if Phone.tall_: p.show_tab(1); await wait(0.3); await press(p.log_.rows[1]); await over("goals, a set of the log")
				await press(main.icons.yard); await wait(0.6); await press(main.pet_spot); await wait(0.4)
				ok(main.opener == "pets", "Pets opens from town")
				var pets := page(PetsPage) as PetsPage
				await behind(pets, ["PetsMore"], "pets"); await behind(pets, ["More"], "a pet")
				await trips(pets)
func settings() -> void:
	if main.opener == "pets": await press(main.closer); await wait(0.5)        # its x stands where the settings are
	await press(main.icons.settings); await wait(0.5)
	await look("settings"); await pulls("settings")
	var p: Panels = main.panels
	ok(p.find_children("*", "HSlider", true, false).map(func(x: Node) -> String: return x.get_meta("key")) == ["music_vol", "sound_vol"], "music and sound effects only")
	var labels := p.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	var buttons := p.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	for k in ["Vibration", "Pop-up messages", "Settings"]: ok(k in labels, k)
	for k in ["Change character", "Send feedback", "Privacy policy", "Guild rules", "Credits and licenses"]: ok(k in buttons, k)
	for k in ["Sound", "Game", "Display", "Keys", "Playtest tools", "Frame rate", "Master volume", "Reset settings", "Quit"]: ok(k not in buttons and k not in labels, "no " + k)
	main.game.settings.buzz = false; Phone.buzz_on = false; main._do("defaults", null); await wait(0.3); ok(Phone.buzz_on and main.game.settings.buzz, "resetting the settings counts at once")
	await press(main.closer); await wait(0.3); ok(not main.panels.visible, "the x closes a page")
func windows() -> void:
	main._go("yard"); await wait(0.4)
	var fest: Festival = main.game.feature("festival"); (main.game.feature("guild") as Guild).collect(); await wait(0.6); GoalsPanel.tab = 0; await press(main.icons.goals); await wait(0.6); await press(main.panels.find_child("Event", true, false)); await wait(0.5); ok(main.pop.visible and main.pop.kind == "festival", "a tap opens its card"); main.pop.shut(false); await frames()
	for e: Dictionary in Festival.data.events: fest.on = e; fest.done = [fest.need(0), 1, fest.need(2)] as Array[int]; fest.took = [true, false, false] as Array[bool]; main.panels.open("festival"); await wait(0.3); await look("event, " + e.name, main.pop); var r: Rect2 = main.pop.get_global_rect(); ok(fits(r), "event, %s: all of it is on the glass %s" % [e.name, r]); ok(long_lists(main.pop).is_empty(), "event, %s: without scrolling" % e.name); main.pop.shut(false); await frames()
	for q: Array in [["rebuild", null], ["class", null], ["perks", null], ["away", {hours = 9.0, supplies = 4.2e18}], ["lit", {n = 2, cash = 3.1e17, bags = 3, first = true, part = 0.42, drops = [{id = "mithril", n = 5}, {id = "iron", n = 8}, {id = "steel", n = 3}]}], ["credits", null]]:
		main.panels.open(q[0], q[1]); await wait(0.6); await look("window, " + q[0], main.pop); var r: Rect2 = main.pop.get_global_rect(); ok(fits(r), "window, %s: all of it is on the glass %s" % [q[0], r]); await pulls("window, " + q[0], main.pop); main.pop.shut(false); await frames(3)


## The expeditions: with one on its way, one that is back and one ready to go, then a place, also with all twelve pets.
func trips(p: PetsPage) -> void:
	var f: Trips = main.game.feature("trips"); ok(f.open(), "there are expeditions"); for k in range(3, 9): main.game.road.append({n = k, star = 1, cash = 1.0, bags = 0, at = 0.0, first = true, part = 1.0, drops = [], roll = 1})
	for q: Dictionary in Pets.all: f.pets().have[q.id] = 0.0
	p.show_part(0); f.send(0, "village", 3, ["dog", "fox", "wolf"]); f.send(1, "cavern", 0, ["owl", "spider", "dragon"]); f.out[1].left = 0.0; f.send(2, "camp", 0, ["hen"]); f.out[2].left = 0.0; f.collect(2)
	for i in 2: p.show_part(i); await wait(0.3); await look("pets, part %d" % i); await pulls("pets, part %d" % i)
	var t := p.trips_; await wait(1.5 if Phone.tall_ else 0.0); await press(t.tiles[5]); await wait(0.4); ok(t.large != null, "a tap opens a place"); if t.large: await look("expedition, a place", main.pop if Phone.tall_ else null); if t.large and t.large.back: await press(t.large.back)
	else: main._back(); await wait(0.4)
	await wait(0.2); ok(t.large == null, "and Back closes it"); await press(t.slots[1].button); ok(f.out[1].is_empty(), "a tap collects"); f.maps.cavern = true; await look("expeditions, collected"); p.show_part(0)


## The clan page of a clan that has been going for a while: every kind of task, finished ones, long names, a won raid, more income for an hour, and the button to edit.
func clan() -> void:
	await press(main.icons.company); await wait(0.6); var gl: Guild = main.game.feature("guild"); var s := gl.state(); var now: float = main.game.now(); var kinds: Array = GuildState.data.goals.keys()
	s.renown = GuildState.renown_for(7) + 88; s.income_until = now + 3300.0; s.chest.n = 15; s.version += 1
	for way in 3:
		for i in kinds.size():
			for k in s.goals.size(): var kind: String = kinds[(i + k) % kinds.size()]; s.goals[k] = {kind = kind, need = 4000 if way == 2 else 10, by = {}, done = now - 60.0 if way == 1 and k < 2 else 0.0, at = now - 600.0 - k, bonus = GuildState.data.bonus.keys()[(i + k) % GuildState.data.bonus.size()]}
			if way == 2: s.name = "Wwwwwwwwwwwwwwwwwwww".left(int(GuildState.num.get("name", 20))); s.renown = GuildState.renown_for(19) + 1234
			s.version += 1; guild().refresh(); guild()._open("clan"); await wait(0.15); await look("guild, busy %d, %s" % [way, kinds[i]]); if i == 0: var go: BaseButton = main.icons.raid if Phone.tall_ else (guild().body as GuildHome).raid.go; ok(Fingers.seen(go).size.y > go.size.y - 1.0 and go.position.y >= 0.0, "all of the raid button is to be seen: %.0f of %.0f" % [Fingers.seen(go).size.y, go.size.y])
	var had := gl.link; var l: GuildLink = load("res://dev/shot_guild_link.gd").new(); l.me = had.me; l.guild = s; gl.link = l; guild().refresh(); ok(guild().words.has("ranking"), "online there is a ranking")
	for at in [1, 4, 23, 0]: l.own_place = at; await press(guild().words.members); await press(guild().words.ranking); await wait(0.2); ok(guild().body is GuildRanking, "the ranking opens"); await look("guild, ranking %d" % at); await pulls("guild, ranking")
	gl.link = had; guild().refresh(); await wait(0.1); ok(guild().tab == "clan" and not guild().words.has("ranking"), "and offline there is none")
	await press(guild().words.members); await look("guild, records"); var list_ := (guild().body as GuildMembers).list; list_.scroll_vertical = 99999; await wait(0.2); await look("guild, records at the end")
	var where: Node = guild()
	if Phone.tall_: await press((guild().body as GuildMembers).rows[guild().me()]); await wait(0.5); ok(main.pop.visible, "a tap on yourself opens the sheet"); where = main.pop        # there the profile is a sheet of its own
	var out: Array = where.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == guild().u.leave); ok(out.size() == 1, "a button to leave"); var by_: Node = out[0]; while by_ and not by_ is ScrollContainer: by_ = by_.get_parent()
	if by_: (by_ as ScrollContainer).ensure_control_visible(out[0]); await wait(0.2)
	await press(out[0]); await wait(0.3); await look("guild, really leave", main.pop if Phone.tall_ else null); ok(guild().guild.has() and where.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == guild().u.leave_sure and l.is_visible_in_tree()), "leaving asks first"); if Phone.tall_: main.pop.shut(false); await wait(0.2)
	guild()._open("clan"); await wait(0.1)
	if s.raid.is_empty(): return
	s.last_raid = {n = int(s.raid.n), at = now, gave = {}}; s.raid = {}; s.version += 1; guild()._open("clan"); await wait(0.2); await look("guild, raid won")


## Only what you see after being away, the statistics, and the question before a prestige with rewards waiting. "pages" has the first two as well.
func came_back() -> void:
	main.panels.open("away", {hours = 30.0, supplies = 4.2e18}); await wait(0.36)
	var sum: Label = main.pop.find_child("Sum", true, false)
	await tap(sum.get_global_rect().get_center()); await frames()
	ok(main.pop.visible and sum.text == "+" + Kit.cash(4.2e18), "a tap finishes the gold without closing the sheet")
	await wait(0.4); ok(sum.text == "+" + Kit.cash(4.2e18), "the gold stays counted")
	await look("away", main.pop); ok(fits(main.pop.get_global_rect()), "all of it is on the glass %s" % main.pop.get_global_rect()); ok(long_lists(main.pop).is_empty(), "without scrolling")
	var b: Button = main.pop.find_child("Way_company", true, false); ok(b != null, "the chest is offered"); if b: await press(b); await wait(0.6); ok(main.opener == "company" and not main.pop.visible, "a tap leads to it")
	(main.game.feature("guild") as Guild).waiting.append({kind = "quest", minutes = 30.0, at = 0.0, coins = 0, mats = 0}); main.panels.open("rebuild"); await wait(0.5); var p: PrestigePage = main.pop.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is PrestigePage)[0]; if main.game.can_prestige(): p.asks = true; p.refresh(); await wait(0.3); await look("prestige, are you sure", main.pop); ok(fits(main.pop.get_global_rect()), "the question is on the glass %s" % main.pop.get_global_rect())
	main.pop.shut(false); await press(main.top.who); await wait(0.6); await press(main.pop.find_child("Stats", true, false)); await wait(0.4); await look("statistics"); await pulls("statistics")


func touches() -> void:
	main._go("yard"); await wait(1.0); var g: Game = main.game; var chest: Vector2 = main._to_ui(main.world.slot(0) + Vector2(-16, -14)); var c := g.clicks; await touch(chest, true)
	ok(g.clicks == c + 1 and is_instance_valid(main.amount), "the number appears on contact")
	await touch(chest, false); await frames(); ok(g.clicks == c + 1, "a tap on the chest counts once, %d" % (g.clicks - c)); await wait(1.1)
	c = g.clicks; for r in 2: for i in 3: await touch(chest + Vector2(i * 6 - 6, 0), true, i)
	for i in 3: await touch(chest, false, i)
	ok(g.clicks - c >= 3 and g.clicks - c <= 6, "three fingers count, each for itself: %d" % (g.clicks - c)); await wait(1.2); c = g.clicks; var t := Time.get_ticks_msec(); for i in 40: await touch(chest, true, i % 4); await touch(chest, false, i % 4)
	var took := (Time.get_ticks_msec() - t) / 1000.0; ok(g.clicks - c <= int(12.0 * (took + 1.0)) + 1 and g.clicks - c >= 8, "and never more than the game allows: %d in %.1f s" % [g.clicks - c, took]); await wait(0.5)
	# Interrupt transitions with taps on successive tabs.
	for k: String in ["raid", "gear", "goals", "company"]:
		await tap(mid(main.icons[k])); ok(main.opener == k and main.panels.body.modulate.a > 0.0, "the next tab responds immediately, " + k)
	main._go("yard")
	# nothing stays lit
	await press(main.icons.goals); await wait(0.4); var over := get_viewport().gui_get_hovered_control(); ok(over == null or over == main, "nothing stays lit after a tap: %s" % over); if Phone.tall_: main._back()
	else: await press(main.closer)
	pass; await wait(0.5)
	# a small button takes a finger that comes down beside it
	if not Phone.tall_: var x: Control = main.side.shop.get_node("Close"); var r := Fingers.seen(x); await tap(Vector2(r.get_center().x, r.position.y + r.size.y / 2.0 - minf(24.0, r.size.y / 2.0 + 6.0))); await wait(0.7); ok(not main.side.visible, "a finger just beside a small button still means it"); await press(main.icons.yard); await wait(0.9); ok(main.side.visible, "and the dock brings the upgrades back")
	# holding shows the tip and presses nothing
	var card: Control = main.side.shop.cards.s1; main.side.shop.point("s1"); await wait(1.0); listen(); var at := mid(card); await touch(at, true); await wait(0.65); var tip := Fingers.one.tip; ok(is_instance_valid(tip) and tip.visible, "holding a card shows its tip"); if is_instance_valid(tip): var z := tip.get_global_rect(); ok(Rect2(0, 0, main.W, main._tall()).encloses(z) and not z.has_point(at), "the tip is on the glass and not under the finger %s, finger %s" % [z, at])
	var lv: int = g.rules.lv[1]; await touch(at, false); await frames(); ok(pressed.is_empty() and g.rules.lv[1] == lv and not is_instance_valid(Fingers.one.tip), "letting go presses nothing, and the tip is gone")
	g.rules.bank = 1e60; await wait(0.6); var before: int = g.rules.lv[1]; await tap(at); await wait(0.2); ok(g.rules.lv[1] > before, "a tap on the card buys, %d then %d" % [before, g.rules.lv[1]])
	at = mid(main.icons.raid); await touch(at, true); await wait(0.6); ok(is_instance_valid(Fingers.one.tip), "an icon of the dock has a tip as well"); await touch(at, false); ok(main.opener == "yard", "and does not open")
	# a finger that leaves the button presses nothing
	listen(); at = mid(main.icons.raid); await drag(at, Vector2(160, 0)); ok(main.opener == "yard", "a finger that slides away from a button presses nothing")
	# a fling runs on, and a tap stops it
	main.game.settings.motion = true; await press(main.icons.gear); await wait(0.5); (page(GearPage) as GearPage).look_at_place("ring"); await wait(0.3); var bar: ScrollBar = (page(GearPage) as GearPage).roll.get_v_scroll_bar(); bar.value = 0; at = Fingers.seen(bar.get_parent()).get_center(); await drag(at, Vector2(0, -90), 0.0); var v := bar.value; await wait(0.25); ok(bar.value > v + 3.0 or bar.value >= bar.max_value - bar.page - 1.0, "a quick pull runs on, %.0f then %.0f" % [v, bar.value])
	# the keyboard
	await wait(1.2); var scroll := bar.value; await press(main.icons.company); await wait(0.5); await press(main.icons.gear); await wait(0.35)
	var back := (page(GearPage) as GearPage).roll
	ok(GearPage.slot == "ring" and absf(back.scroll_vertical - scroll) < 3.0, "returns to the same ring and position: %s %s %s" % [GearPage.slot, back.scroll_vertical, scroll])
	await press(main.icons.company); await wait(0.5); var p := guild(); await press(p.words.chat); await wait(0.4); var f: LineEdit = (p.body as GuildChat).field; await press(f); ok(f.has_focus(), "a tap on the line to write in"); Phone.keys = int(get_window().size.y * 0.52); await wait(0.7)
	var line := get_viewport().global_canvas_transform * f.get_global_rect(); ok(line.end.y <= main._tall() * 0.48 + 1.0 and line.position.y >= 0.0, "the line stays above the keyboard %s" % line); var send: Rect2 = get_viewport().global_canvas_transform * (p.body as GuildChat).send_.get_global_rect(); f.text = "Hello"; f.text_changed.emit("Hello"); await tap(send.get_center()); await wait(0.3); ok(f.text == "", "Send can be tapped while the keyboard is up, left: '%s'" % f.text)
	Phone.keys = 0; await wait(0.7); ok(get_viewport().global_canvas_transform.origin.length() < 0.5, "and everything comes back when it goes"); f.release_focus()
	# a second finger on another button
	main._go("yard"); await wait(0.8); g.rules.bank = 1e60; main.side.shop.point("s1"); await wait(0.6); before = g.rules.lv[1]; await touch(chest, true, 0); await touch(mid(main.side.shop.cards.s1), true, 1); await touch(mid(main.side.shop.cards.s1), false, 1); await touch(chest, false, 0); await wait(0.2); ok(g.rules.lv[1] > before, "a second finger buys while the first is on the chest")


## The opening steps can be hidden and brought back. The guild page opens where it was left, or on the guild when something asks for it.
func hints() -> void:
	var g: Game = main.game; var f: Goals = g.feature("goals"); var kept: Array = g.met.duplicate(); var road: Array = g.road.duplicate(true); var id := "fight"
	g.road.clear(); g.met.erase(id); ok(g.goal_now().get("id") == id, "an opening step to show: %s" % g.goal_now().get("id")); main._go("yard"); main.done_step = {}; await wait(2.0)
	for t: Toasts.Toast in main.toasts.all: t.left = 0.0
	await wait(0.4); ok(main.plaque.visible and main.plaque.later.is_visible_in_tree() and main.plaque.later.size.y >= 44.0, "Hide hints is there %s, step %s" % [main.plaque.later.size, main.goal_shown]); await look("town, hint")
	await press(main.plaque.later); await wait(0.6); ok(not f.hints and (not main.plaque.visible or main.next_action != ""), "a tap hides them")
	await press(main.icons.goals); await wait(0.7); var back: Array = main.panels.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Show hints" and b.is_visible_in_tree()); ok(back.size() == 1, "Goals can bring them back")
	if back: await press(back[0]); await wait(0.4); ok(f.hints and not back[0].visible, "and does")
	main._go("yard"); await wait(0.8); ok(main.plaque.visible and main.goal_shown == id, "the step is back"); g.met.assign(kept); g.road.assign(road)
	main._go("company"); await wait(0.5); guild().turn("chat"); await wait(0.4); main._go("yard"); await wait(0.4); main._go("company"); await wait(0.5); ok(guild().tab == "chat", "the guild page opens where you left it"); main.panels.clan_home(); await wait(0.4); ok(guild().tab != "chat", "unless something asks for the guild itself"); main._go("yard"); await wait(0.4)


func start() -> void:
	await hints()
	main.queue_free(); await wait(0.3); (load("res://main.gd") as GDScript).set("inside", false); main = load("res://main.tscn").instantiate(); add_child(main); get_window().size = glass; await wait(1.4); if main.front == null: ok(false, "the title"); return
	ok(main.front.stage.get_children().any(func(node: Node) -> bool: return node is Label and node.visible and node.text == Game.display_name), "the title shows the game name")
	ok(str(Hud.words.settings.version) % Updater.now_() == Game.display_name + " " + Updater.now_(), "the same name in About")
	await look("title", main.front); main.front._sure(range(3).filter(func(i: int) -> bool: return main.front.cast[i] != null)[0]); await frames(3); var no: Rect2 = main.front.no_.get_global_rect(); ok(safe().encloses(no) and no.size.y >= 44.0, "the question can be answered %s" % no); await tap(no.get_center()); await wait(0.2); ok(main.front.no_ == null, "and Cancel takes it back")
	main.front._new(); await wait(0.9); ok(main.front.page == "maker", "a new character"); await look("maker", main.front); ok(main.front.go.disabled, "no way on without a class"); for l: Control in main.front.littles: await press(l); ok(l.on, "a tap chooses " + l.label.text)
	ok(main.front.box_.get_children().any(func(c: Node) -> bool: return c is Label and c.text == main.front.words.maker.later and c.is_visible_in_tree() and safe().encloses(c.get_global_rect()) and c.position.y >= main.front.littles[-1].get_rect().end.y), "the permanent choice is visible below the classes")
	await press(main.front.go); await wait(0.2)
	for k in Start.PARTS:
		main.front.part = k; main.front._fill(); await wait(0.2); await look("maker, " + k, main.front); if not main.front.picks.is_empty(): await press(main.front.picks[1]); ok(main.front.who[k] == 1, "a tap chooses " + k)
		if not main.front.shades.is_empty(): await press(main.front.shades[3]); ok(main.front.shades[3].on, "a tap chooses a colour")
	await press(main.front.go); await wait(0.2); await look("maker, name", main.front); ok(main.front.go.disabled, "no way on without a name")
	await press(main.front.name_edit); ok(main.front.name_edit.has_focus(), "the name can be changed"); Phone.keys = int(get_window().size.y * 0.52); await wait(0.7); var line: Rect2 = get_viewport().global_canvas_transform * main.front.name_edit.get_global_rect(); ok(line.end.y <= main._tall() * 0.48 + 1.0 and line.position.y >= 0.0, "the name stays above the keyboard %s" % line); Phone.keys = 0; main.front.name_edit.release_focus(); await wait(0.7)
	main.front.name_edit.text = "Wren"; main.front.name_edit.text_changed.emit("Wren"); await press(main.front.go); await wait(1.4); ok(main.front.page == "opening", "Start goes on"); await look("opening", main.front); var s: String = main.front.told.text; await wait(0.6); await tap(Vector2(main.W * 0.5, main._tall() * 0.6)); await wait(1.0); ok(main.front.told.text != s, "a tap goes on")


func depths() -> void:
	# The late screenshot character still has the guided promotion prompt.
	main.game.rules.rank = Game.GUIDED
	var deep: Variant = main.game.feature("depths"); var before: int = deep.runs; var was: int = deep.record; await wait(0.6); deep.runs = 0; deep.record = 0
	await wait(0.6)
	ok(main.next_action != "depths", "with no descent left the town does not send you there: %s, %d left" % [main.next_action, deep.runs])
	deep.runs = 1; deep.record = 5
	await wait(0.6)
	if main.goal_shown == "" and main.game.can_prestige(): ok(main.next_action == "rebuild", "a rank that is ready comes before another descent: " + main.next_action)
	deep.record = 0
	await wait(0.6)
	ok(main.next_action == "depths" and main.plaque.visible, "town suggests the unlocked descent after guidance: %s / %s" % [main.goal_shown, main.next_action])
	if main.next_action == "depths":
		var hit: Control = Fingers.pick(main, mid(main.plaque))
		ok(hit == main.plaque, "the town shortcut is clear of " + (words(hit) if hit else "nothing"))
		await press(main.plaque); await wait(0.5)
		ok(main.panels.kind == "depths", "the town shortcut opens the same page, got %s (%s)" % [main.panels.kind, main.next_action])
	deep.runs = before; deep.record = was
	var road: Array = main.game.road.duplicate(true); main.game.road.clear(); await wait(0.4); ok(main.icons.depths.visible, "there without a raid won"); main.game.road.assign(road); main._go("yard"); await wait(0.4)
	await press(main.icons.depths); await wait(0.6); ok(main.panels.kind == "depths", "The Depths have their own tab")
	var pop: Panels = main.panels; var d: Variant = main.game.feature("depths"); var page: GDScript = load("res://ui/depths_page.gd")
	await look("Depths new", pop); await depth_shot("new")
	d.gift(2); d.record = 34; main._go("yard"); await wait(0.2); await press(main.icons.depths); await wait(0.5); depth_fits(pop); await look("Depths fresh", pop); await depth_shot("fresh"); ok(pop.find_child("Times1", true, false) == null and (pop.find_child("Loot", true, false) as Label).text == "All floors give loot", "a fresh climb doesn't ask for a loot run"); d.runs -= 2
	d.gift(3); d.best = 34; d.record = 34; d.paid = range(1, 35); d.pending = {"30": 1}; main._go("yard"); await wait(0.2); await press(main.icons.depths); await wait(0.5); depth_fits(pop)
	await look("Depths climb", pop); await depth_shot("climb"); ok(int(d.waiting()) >= 1, "a reward waits")
	var pay: Button = pop.find_child("Collect", true, false); ok(pay != null, "and has a button")
	if pay: await press(pay); await wait(0.3); ok(d.pending.get("30", 0) == 0, "which gives it"); depth_fits(pop)
	for k in ["Challenges", "Upgrades", "Journal"]: await press(pop.find_child("Tab" + k, true, false)); await wait(0.4); await look("Depths " + k, pop); await depth_shot(k); depth_fits(pop)
	d.xp = 700; await wait(0.5); await press(pop.find_child("TabUpgrades", true, false)); await wait(0.4); var one: Button = pop.find_child("Buy", true, false); var had: int = d.delver().points; await press(one); await wait(0.3); ok(d.delver().points == had - 1, "a point is spent")
	d.progress[d._tasks[0].id] = int(d._tasks[0].of); await wait(0.5); await press(pop.find_child("TabChallenges", true, false)); await wait(0.4); var xp: int = d.xp; await press(pop.find_child("Collect", true, false)); await wait(0.3); ok(d.xp > xp, "a challenge pays")
	await press(pop.find_child("TabClimb", true, false)); await wait(0.4); var left: int = d.runs; await press(pop.find_child("Times1", true, false)); await wait(0.3); await press(pop.find_child("Begin", true, false)); await wait(0.5); ok(d.run.at == 1 and d.runs == left - 1, "a loot run begins on floor 1")
	await look("Depths fight", pop); await depth_shot("fight"); depth_fits(pop); await behind(pop, ["Bag"], "Depths")
	var from := int(d.run.at); var turns := 0
	while d.run.get("at", 0) == from and turns < 12: await press(pop.find_child("Attack", true, false)); await wait(1.0); turns += 1
	ok(d.run.get("at", 0) == from + 1, "beaten in %d turns, and the next floor is there" % turns); ok((pop.find_child("Note", true, false) as Label).text.contains("Floor 1 cleared"), "it says what that paid")
	main._go("yard"); await wait(0.4); ok(main.next_action in ["depths", "rebuild", "raid"] or main.goal_shown != "", "the town reminds you: " + main.next_action); await press(main.icons.depths); await wait(0.5); ok(d.run.at == from + 1 and pop.find_child("Attack", true, false) != null, "leaving the page only pauses")
	for q: Array in [[5, false], [11, true], [30, false], [100, false]]:
		d.run.at = q[0]; d.best = maxi(d.best, q[0] - 1); d.record = maxi(d.record, d.best); d.run.due = int(q[1]); d.run.vault = false; d._fight = null; d._stage(); main._go("yard"); await wait(0.2); await press(main.icons.depths); await wait(0.5); var n := "Depths floor %d" % q[0]; await look(n, pop); depth_fits(pop); await depth_shot(str(q[0]))
		if q[0] == 5: ok(pop.find_child("Room1", true, false) != null, "two rooms or three"); await press(pop.find_child("Room0", true, false)); await wait(0.4); ok(d.run.at == 6, "a rest leads on")
		elif q[1]: var many: int = d.run.relics.size(); await press(pop.find_child("Relic_" + str(d.offer()[0].id), true, false)); await wait(0.4); ok(d.run.relics.size() == many + 1 and pop.find_child("Attack", true, false) != null, "a relic, and on")
	for x: Dictionary in page.get("Depths").data.relics: if not d.has(x.id): d.run.relics.append(x.id)
	d.run.at = 41; d._fight = null; d._stage(); main._go("yard"); await wait(0.2); await press(main.icons.depths); await wait(0.5); await look("Depths all relics", pop); depth_fits(pop); await depth_shot("relics"); await behind(pop, ["Bag"], "Depths with all relics")
	var auto: Button = pop.find_child("Fight", true, false).toggle; await press(auto); await wait(1.5); ok(d.run.is_empty() or d.run.at > 41 or d._fight.turn > 1, "Auto fights by itself"); if not d.run.is_empty() and pop.find_child("Fight", true, false): pop.find_child("Fight", true, false).auto = false; await wait(0.8)
	if d.run.is_empty(): d.begin(0); main._go("yard"); await wait(0.2); await press(main.icons.depths); await wait(0.4)
	await press(pop.find_child("End", true, false)); await wait(0.2); ok(not d.run.is_empty(), "asks before it ends a run"); await press(pop.find_child("End", true, false)); await wait(0.4); ok(d.run.is_empty() and pop.find_child("Begin", true, false) != null, "then it is over")
	await look("Depths result", pop); await depth_shot("result"); depth_fits(pop)
func arg(k: String, usual: String) -> String:
	for x in OS.get_cmdline_user_args(): if x.begins_with(k + "="): return x.get_slice("=", 1)
	return usual
## The page is as tall as its place, and what is not in a list is on the glass.
func depth_fits(pop: Panels) -> void:
	var page: Control = pop.body.find_children("*", "VBoxContainer", true, false).filter(func(c: Node) -> bool: return c.get_script() == load("res://ui/depths_page.gd"))[0]; ok(page.get_parent() == pop.body and absf(page.size.y - pop.body.size.y) < 2.0 and pop.body.size.y <= pop.page.y + 2.0, "the page fills its place: %s in %s" % [page.size.y, pop.page.y])
	for l: Label in page.find_children("*", "Label", true, false): if l.is_visible_in_tree() and l.autowrap_mode == TextServer.AUTOWRAP_OFF: ok(l.get_theme_font("font").get_string_size(l.text.get_slice("\n", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x <= l.size.x + 1.0, "all of it can be read: " + l.text)
func depth_shot(n_: String) -> void:
	if "--depth-shot" in OS.get_cmdline_user_args(): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://d_%s.png" % n_)

func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	await run_phone(a, FILE)

func run_phone(a: Dictionary, file: String) -> void:
	if a.has("only"): only = str(a.only).split(",")
	if not Phone.on: print("FAIL run it with --phone"); print("RESULT 1 checks, 1 failed"); get_tree().quit(1); return
	for i in SIZES.size():
		if a.has("size") and int(a.size) != i: continue
		var z: Array = SIZES[i]; Phone.dpi = z[2]; Phone.hole = Vector4(z[3], 0, 0, 0); glass = Vector2i(z[0], z[1]); for stage: String in str(a.get("stage", "fight,prepare,pick,solo" if i == 0 else "fight")).split(","):
			for q in 3: for e in ["", ".bak", ".deleted"]: var f: String = Game.slot_path(file, q) + e; if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
			var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = Game.slot_path(file, 0); g.reset(); var by: Node = load("res://dev/shot_menus.gd").new(); by._stand(g, "late", {stage = stage} if stage != "solo" else {solo = "1"}); by.free(); g.save(); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); get_window().size = glass; await wait(1.6); if a.has("ui"): main._do("set", ["ui", int(a.ui)]); await wait(0.6)
			tag = "%dx%d %s" % [main.W, main._tall(), stage]; print("RESULT at ", tag, ", scale %.2f" % main.K)
			var part: String = a.get("part", "")
			if stage in ["prepare", "pick", "solo"]:
				await press(main.icons.raid); await wait(0.6); await look("raid"); if stage == "solo": await press(main.icons.company); await wait(0.6); await look("find a guild"); await full_finder(); guild().turn("create"); await wait(0.3); await look("create a guild")
				if stage == "prepare": var gl: Guild = main.game.feature("guild"); var raid: Raid = main.game.feature("raid"); main.game.rules.bank = 1e60; await wait(0.4); var had := gl.state().part(0); for c: Node in main.panels.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is RaidBits.Buy): await press(c); break
				if stage == "prepare": await wait(0.3); ok((main.game.feature("guild") as Guild).state().part(0) + (main.game.feature("guild") as Guild).state().part(1) > 0, "supplies can be brought")
			else:
				if part in ["", "pages"]: await pages()
				if part == "gear": main._go("yard"); await wait(0.9); await press(main.icons.gear); await wait(0.7); ok(main.opener == "gear" and main.panels.visible, "gear opens with a tap"); await old_gear()
				if part == "depths": await depths()
				if part == "back": await came_back()
				if part in ["", "upright"] and Phone.tall_: await upright()
				if part in ["", "touch"]: await touches()
				if part in ["", "start"]: await start()
				if part in ["", "clan"]: await clan()
			main.queue_free(); await wait(0.4)
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)


## Only for a phone held upright: the tabs at the foot, the sheet with the upgrades, dialogs that are pulled down, and turning the phone while something is open.
func upright() -> void:
	main._go("yard"); await wait(0.8); var t: float = main._tall(); var side: Panels = main.side; var x: float = main.W / 2.0
	var tabs: Rect2 = main.dock.get_global_rect(); ok(absf(tabs.end.y - t) < 1.5 and absf(tabs.size.x - main.W) < 1.5, "the tabs lie along the foot %s" % tabs); ok(main.stop == 1 and side.visible and absf(side.get_global_rect().end.y - tabs.position.y) < 2.0, "the upgrades stand on them, half up: %d, %s" % [main.stop, side.get_global_rect()])
	var chest: Vector2 = main._to_ui(main.world.slot(0) - Vector2(0, 20)); ok(chest.y < side.position.y and chest.y > main.TOP, "the chest is in sight"); var had: int = main.game.clicks; Phone.feels.clear(); await tap(chest); ok(main.game.clicks == had + 1 and "tap" in Phone.feels, "a tap on it counts, and is felt")
	var beast: Vector2 = main._to_ui(Vector2(main.world.tower_x, main.world.base - 40)); ok(beast.x < main.W - 10.0 and beast.y < side.position.y, "so is the boss")
	await drag(Vector2(x, side.position.y + 12), Vector2(0, -260), 0.0); await wait(0.5); ok(main.stop == 2 and side.position.y < main.TOP + 30.0, "pulled up it takes all of the page: %d, %.0f; finger %s, sheet %s, on %s, offer %s, pop %s, open %s" % [main.stop, side.position.y, Fingers.one.state, Fingers.one.sheet, Fingers.one.on, main.visits.offer.visible, main.pop.visible, main.opener]); await look("upgrades, all the way up", side)
	if is_instance_valid(main.milestone): ok(not main.milestone.visible, "the banner leaves the upgrades clear")
	var s: Shop = side.shop; var at := s.roll.get_global_rect().get_center(); await drag(at, Vector2(0, -200)); await wait(0.3); ok(main.stop == 2 and s.roll.scroll_vertical > 60, "a finger on the list pulls the list"); s.roll.go(0.0, false); await frames(3)
	await drag(at, Vector2(0, 240), 0.0); await wait(0.5); ok(main.stop < 2, "at the top of the list the sheet comes down: %d, list at %.0f, sheet %.0f of %.0f %.0f %.0f" % [main.stop, s.roll.get_v_scroll_bar().value, main.sheet_h, main.stop_tall(0), main.stop_tall(1), main.stop_tall(2)]); main.sheet_to(1); await wait(0.5)
	await drag(Vector2(x, side.position.y + 12), Vector2(0, 260), 0.0); await wait(0.5); ok(main.stop == 0 and side.get_global_rect().end.y > tabs.position.y - 2.0, "pulled down only the next purchase is left"); await look("upgrades, let down")
	await press(main.icons.yard); await wait(0.5); ok(main.stop == 1, "the tab Town brings it back")
	main.panels.open("class"); await wait(0.5); var r: Rect2 = main.pop.get_global_rect(); ok(main.pop.visible and absf(r.end.y - t) < 1.5 and absf(r.size.x - main.W) < 1.5, "a dialog stands on the foot %s" % r); await drag(Vector2(x, r.position.y + 12), Vector2(0, 40)); await wait(0.4); ok(main.pop.visible and main.fell < 1.0, "pulled a little it goes back")
	await drag(Vector2(x, r.position.y + 12), Vector2(0, r.size.y * 0.6), 0.0); await wait(0.4); ok(not main.pop.visible, "pulled down it closes"); main.panels.open("class"); await wait(0.4); await tap(Vector2(x, main.TOP + 20)); await wait(0.3); ok(not main.pop.visible, "a tap on the dark closes it, too")
	await press(main.icons.raid); await wait(0.4); ok(main.opener == "raid" and not main.closer.visible, "a page has no x"); main._back(); await wait(0.4); ok(main.opener == "yard", "the back button goes to the town")
	for k: String in ["yard", "gear"]:
		main._go(k); await wait(0.4); get_window().size = Vector2i(glass.y, glass.x); await wait(0.6); ok(not Phone.tall_ and main.W > main._tall() and main.dock.size.y > main.dock.size.x, "turned sideways: the menu is at the left again"); await look("turned, " + k); get_window().size = glass; await wait(0.6); ok(Phone.tall_ and absf(main.dock.size.x - main.W) < 1.5, "and back"); await look("turned back, " + k)
	main._go("yard"); await wait(0.4)


## slow=MS: every frame takes up to this much longer, as on a slow phone that stutters.
var slow := -1
func _process(_d: float) -> void:
	if slow < 0: slow = 0; for a in OS.get_cmdline_user_args(): if a.begins_with("slow="): slow = int(a.get_slice("=", 1))
	if slow > 0: OS.delay_msec(randi_range(0, slow))
