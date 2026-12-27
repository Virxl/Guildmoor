extends Control
## A single pinned recipe. The suggestion never changes what is saved.
var page: GearPage
var item := ""
var key := []
var links := []
var view := Kit.button("View", "soft", 14)
var clear := Kit.button("Clear", "quiet", 14)
var rows := []
var progress := ""
var gold := ""

func _init(p: GearPage) -> void:
	page = p; name = "GearGoal"; mouse_filter = MOUSE_FILTER_IGNORE
	add_child(view); add_child(clear)
	view.pressed.connect(func() -> void: page.show_piece(Armory.by_id[item]))
	clear.pressed.connect(page.track.bind(""))

func _go(where: String) -> void:
	page.game.touch()
	if where == "trips":
		(page.game.feature("pets") as Pets).ask = true
		(page.game.feature("trips") as Trips).ask = true
		where = "goals"
	page.panels.wants.emit("page", where)

func _link(word: String, where: String, right: float, y: float) -> float:
	var b := Kit.button(word, "soft", 14); add_child(b); links.append(b)
	b.size = Vector2(maxf(76.0, b.get_minimum_size().x + 4), 46)
	b.position = Vector2(right - b.size.x, y); b.pressed.connect(_go.bind(where))
	return b.position.x - 6

func refresh() -> void:
	var a := page.arm; var trips: Trips = page.game.feature("trips")
	var state := [a.goal, a.own.size(), a.have.values(), a.worn.values(), a.far, a.wins.duplicate(), a.dry.duplicate(), trips.open(), page.game.yard_high, page.game.road.size()]
	var rebuild := state != key
	if rebuild:
		key = state; item = a.goal if a.goal != "" else a.closest()
		visible = item != ""
	if not visible: return
	var x: Dictionary = Armory.by_id[item]; var chosen := a.goal != ""
	var price := ""
	if a.crafted(item):
		var left := a.price(item) - page.game.rules.bank
		price = "%s more gold needed" % Kit.cost(left) if left > 0 else "%s gold" % Kit.cost(a.price(item))
	if gold != price: gold = price; queue_redraw()
	if not rebuild: return
	for b: Button in links: remove_child(b); b.queue_free()
	links.clear(); rows.clear(); queue_redraw()
	clear.visible = chosen; clear.size = Vector2(70, 46); clear.position = Vector2(size.x - 78, 7)
	view.size = Vector2(72, 46); view.position = Vector2(size.x - (156 if chosen else 80), 7)
	var n := a.pieces(x.tier); var threshold := 4 if n < 4 else 6
	progress = "%d/%d worn  %s" % [n, threshold, GearSets.income(x.tier) if threshold == 4 else GearSets.all_three(x.tier)]
	size.y = 60
	if Phone.tall_:        # the row itself leads there
		view.position = Vector2.ZERO; view.size = Vector2(size.x - (84 if chosen else 0), 60); view.text = ""; view.accessibility_name = "View"
		for s in ["normal", "hover", "pressed", "focus"]: view.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	if not chosen: return
	var y := 62.0
	if not a.crafted(item):
		var sure := a.sure(x.boss)
		rows.append(["", "Boss drop", Armory.ui.sure % [sure.now, sure.of], false])
		_link(Armory.boss_name(x.boss), "raid", size.x - 8, y)
		y += 50
	for m: String in x.needs:
		var need := int(x.needs[m]); var have := mini(need, a.count(m)); var mat: Dictionary = Armory.mats[m]
		rows.append([m, Armory.name_of(m), "%d / %d" % [have, need], have == need])
		var right := size.x - 8
		if mat.has("boss"):
			_link(Armory.boss_name(mat.boss), "raid", right, y)
		else:
			if trips.open():
				for place: Dictionary in Trips.places:
					if place.mat == m and trips.place_open(place):
						right = _link("Expedition", "trips", right, y)
						break
			if a.opened(m): _link("Quest", "yard", right, y)
			elif Armory.metal_boss(m) >= 0: _link(a.source(m, true), "raid", right, y)
			else: _link(a.source(m, true), "yard", right, y)
		y += 50
	size.y = y + 28

func _draw() -> void:
	if item == "": return
	var chosen := page.arm.goal != ""; var left := HORIZONTAL_ALIGNMENT_LEFT
	draw_style_box(Kit.level("raised" if chosen else "card"), Rect2(Vector2.ZERO, size))
	GearIcon.tile(self, Rect2(8, 7, 46, 46), item, false, 1)
	var w := view.position.x - 68 if not Phone.tall_ else view.size.x - 90
	if Phone.tall_ and not chosen: draw_polyline(PackedVector2Array([Vector2(size.x - 19, 25), Vector2(size.x - 14, 30), Vector2(size.x - 19, 35)]), Pal.MUTED, 2.0, true)
	var title := Armory.name_of(item)
	var caption := "Goal" if chosen else "Next craft" if page.arm.crafted(item) else "Next item"
	var fs := 16 if Kit.sans(true).get_string_size(title, left, -1, 16).x <= w else 14
	draw_string(Kit.sans(true), Vector2(62, 24), title, left, w, fs, Pal.CREAM)
	draw_string(Kit.sans(), Vector2(62, 45), caption + ("   " + gold if gold != "" else "   Boss drop"), left, w, 14, Pal.GOLD_L if chosen else Pal.MUTED)
	if not chosen: return
	draw_string(Kit.sans(true), Vector2(14, size.y - 10), str(Armory.data.tiers[int(Armory.by_id[item].tier) - 1].set) + "    " + progress, left, size.x - 28, 14, Pal.GOLD_L)
	for i in rows.size():
		var row: Array = rows[i]; var y := 62.0 + 50.0 * i
		draw_line(Vector2(10, y - 2), Vector2(size.x - 10, y - 2), Pal.LINE)
		if row[0] != "": GearIcon.paint(self, row[0], Vector2(28, y + 23), 32)
		var x := 49.0 if row[0] != "" else 14.0
		draw_string(Kit.sans(true), Vector2(x, y + 19), row[1], left, -1, 14, Pal.CREAM)
		draw_string(Kit.sans(), Vector2(x, y + 38), row[2], left, -1, 14, ShopCard.GAIN if row[3] else Pal.MUTED)
