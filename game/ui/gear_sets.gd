class_name GearSets
## Upright, the first view of the page Equipment: one card for each set, and on top the next boss that opens something.
## A set you have outgrown, or one that is still far away, is a single line. A tap on a piece shows it in the list of its place.

const LOW := 46.0
const HIGH := 172.0


## Which piece of this tier to show for a place: what you wear, what you own, what you can craft, or the first kind there is.
static func piece(a: Armory, slot: String, tier: int) -> Dictionary:
	var l := Armory.in_place(slot).filter(func(x: Dictionary) -> bool: return x.tier == tier)
	for test: Callable in [func(x: Dictionary) -> bool: return a.worn_id(slot) == x.id, func(x: Dictionary) -> bool: return a.owned(x.id), func(x: Dictionary) -> bool: return a.can_craft(x.id)]:
		for x: Dictionary in l: if test.call(x): return x
	return l[0]
static func income(tier: int) -> String: return Armory.ui.income % ("+%d%%" % int(Armory.data.tiers[tier - 1].four))
static func all_three(tier: int) -> String: return Armory.ui.all % ("+%d" % int(Armory.data.tiers[tier - 1].six))


## "Next: beat the River Serpent". It leads to the raid.
class Next extends Button:
	var page: GearPage; var x := {}
	func _init(p: GearPage) -> void:
		page = p; name = "NextUnlock"; for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		for q: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: q.connect(queue_redraw)
		pressed.connect(func() -> void: page.game.touch(); page.panels.wants.emit("page", "raid"))
	func refresh() -> void: var y := page.arm.next_unlock(); if y != x: x = y; queue_redraw()
	func _draw() -> void:
		if x.is_empty(): return
		var c := Armory.tier_color(x.tier); var s := Kit.level("raised"); s.frame = Pal.GOLD if is_hovered() or has_focus(true) else c; draw_style_box(s, Rect2(Vector2.ZERO, size))
		var l := Armory.set_places(x.side); var z := 36.0; var from := size.x - 12.0 - z * 3.0 - 10.0
		for i in 3: GearIcon.tile(self, Rect2(from + i * (z + 5.0), (size.y - z) / 2.0, z, z), GearSets.piece(page.arm, l[i], x.tier).id, false, 1)
		var w := from - 22.0; var one := Armory.ui.next % Armory.boss_name(x.boss, true) as String; var fs := 16; while fs > 14 and Kit.sans(true).get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: fs -= 1
		draw_string(Kit.sans(true), Vector2(14, size.y / 2.0 - 5.0), Kit.cut(one, w, fs, true), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.CREAM)
		draw_string(Kit.sans(), Vector2(14, size.y / 2.0 + 16.0), Kit.cut(Armory.half_name(x.tier, x.side), w, 14), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c.lerp(Pal.CREAM, 0.4))


## One set: on a phone one row each, and one of them open. A tap on the row opens it. Elsewhere and inside: its six pieces, which boss opens which half, and what wearing it gives.
class Set extends Control:
	var page: GearPage; var tier := 1; var key := []; var tiles: Array[Piece] = []; var small := false; var count := 0; var head: Button; var can := false; static var open_ := 0; static var picked := false
	func _init(p: GearPage, t: int) -> void:
		page = p; tier = t; name = "set%d" % t; mouse_filter = MOUSE_FILTER_PASS
		if Phone.tall_: head = Button.new(); head.name = "Head"; for n in ["normal", "hover", "pressed", "focus"]: head.add_theme_stylebox_override(n, StyleBoxEmpty.new())
		if head: add_child(head); head.pressed.connect(func() -> void: open_ = 0 if open_ == tier else tier; picked = true; page.panels.wants.emit("sound", "tick"); page.refresh())
		for side in 2: for s: String in Armory.set_places(side): var b := Piece.new(self, s); add_child(b); tiles.append(b)
	## Leather, and iron once there is some, have nothing to say about bosses.
	func quiet() -> bool: return tier == 1 or (tier == 2 and page.arm.opened("iron"))
	func high() -> float:
		if head: return LOW if small else 142.0 if quiet() or (tier > 2 and page.arm.beaten(Armory.half_boss(tier, 0)) and page.arm.beaten(Armory.half_boss(tier, 1))) else 164.0
		return LOW if small else HIGH - (24.0 if quiet() else 0.0)
	func refresh() -> void:
		var a := page.arm; var next := a.next_unlock(); var top: int = next.tier if not next.is_empty() else Armory.data.tiers.size()
		count = Armory.places.filter(func(s: String) -> bool: return Armory.in_place(s).any(func(x: Dictionary) -> bool: return x.tier == tier and a.owned(x.id))).size()
		can = Armory.all.any(func(x: Dictionary) -> bool: return x.tier == tier and a.can_craft(x.id) and a.better(x.id))
		small = not can and (tier > top or (a.set_of(6) > tier) or (count == 6 and a.set_of(6) >= tier and tier < top and a.set_of(4) > tier))
		if head: small = open_ != tier if picked else page.first_set() != tier
		for b in tiles: b.visible = not small; b.refresh()
		var k := [small, count + (100 if can else 0), a.pieces(tier), a.beaten(Armory.half_boss(tier, 0)), a.beaten(Armory.half_boss(tier, 1)), a.opened(Armory.data.tiers[tier - 1].main)]; if k != key: key = k; queue_redraw()
	func lay() -> void:
		if head: head.size = Vector2(size.x, LOW)
		var w := (size.x - 20.0) / 6.0; for i in 6: tiles[i].position = Vector2(roundf(10.0 + i * w + (w - 54.0) / 2.0), 40.0 if not head else LOW); tiles[i].size = Vector2(54, 54)
	func _tick(m: Vector2, c: Color) -> void: draw_polyline(PackedVector2Array([m + Vector2(-5, -1), m + Vector2(-1, 3.5), m + Vector2(6, -5)]), c, 2.0, true)
	func _draw() -> void:
		var a := page.arm; var u: Dictionary = Armory.ui; var t: Dictionary = Armory.data.tiers[tier - 1]; var c := Armory.tier_color(tier); var bold := Kit.sans(true); var left := HORIZONTAL_ALIGNMENT_LEFT; var open := [key[3], key[4]]; var far: bool = tier > 2 and not open[0] and not open[1]
		var s := Kit.level("off" if small else "card"); draw_style_box(s, Rect2(Vector2.ZERO, size)); draw_style_box(Kit.flat(Color(c, 0.35 if far else 0.95), 2), Rect2(0, 10, 4, size.y - 20))
		var says := u.pieces % count as String; var ready := count == 6; if small and far: says = u.beat % Armory.boss_name(mini(Armory.half_boss(tier, 0), Armory.half_boss(tier, 1)))
		var sw := bold.get_string_size(says, left, -1, 14).x; var y := 29.0 if small else 27.0; draw_string(bold, Vector2(size.x - 14.0 - sw, y), says, left, -1, 14, Pal.MUTED if not ready else Pal.GOLD_L); if ready: _tick(Vector2(size.x - 28.0 - sw, y - 5.0), Pal.GOLD_L)
		if not Phone.on and small and can and head: draw_circle(Vector2(22.0 + bold.get_string_size(t.set, left, -1, 16).x, y - 11.0), 3.5, Color("e8383f"), true, -1, true)
		draw_string(bold, Vector2(14, y), Kit.cut(t.set, size.x - sw - 60.0, 16, true), left, -1, 16, Pal.MUTED if far else c.lerp(Pal.CREAM, 0.45)); if small: return
		var half := size.x / 2.0
		for i in 2:
			var b := Armory.half_boss(tier, i); var ok: bool = open[i] and (tier != 2 or key[5]); var line := "" if tier == 1 else (a.source("iron", true) if not ok else "") if tier == 2 else str(Armory.boss_name(b)) if ok else u.beat % Armory.boss_name(b) as String
			if tier == 2 and i == 1: line = ""
			if line == "": continue
			var fw := half - (38.0 if ok else 20.0); line = Kit.cut(line, fw, 14); var w := Kit.sans().get_string_size(line, left, -1, 14).x; var x := half * i + (half - w) / 2.0 + (9.0 if ok else 0.0); if tier == 2: x = (size.x - w) / 2.0
			if ok and head and tier > 2: continue        # only the boss that is still to beat
			if ok: _tick(Vector2(x - 11.0, 109.0), ShopCard.GAIN)
			draw_string(Kit.sans(), Vector2(x, 114 if not head else 120), line, left, -1, 14, Pal.MUTED if ok else Pal.CREAM)
		var foot := size.y - (23.0 if not head else 16.0); if not head: draw_line(Vector2(14, foot - 24.0), Vector2(size.x - 14, foot - 24.0), Pal.LINE, 1.0)
		if tier > 1 and not head: draw_line(Vector2(half, 48), Vector2(half, 86), Pal.LINE, 1.0)
		for i in 2:
			var on: bool = int(key[2]) >= [4, 6][i]; var line: String = u[["four", "six"][i]] % (GearSets.income(tier) if i == 0 else GearSets.all_three(tier)); var w := bold.get_string_size(line, left, -1, 14).x; var x := half * i + (half - w) / 2.0 + (8.0 if on else 0.0)
			if on: _tick(Vector2(x - 11.0, foot - 5.0), Pal.GOLD_L)
			draw_string(bold, Vector2(x, foot), line, left, -1, 14, Pal.GOLD_L if on else Pal.MUTED)


## One piece in it: bright once you own it, dim until then, with a dot when you can craft it now.
class Piece extends Button:
	var of: Set; var slot := ""; var item := {}; var key := []
	func _init(o: Set, s: String) -> void:
		of = o; slot = s; name = s; for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		for q: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: q.connect(queue_redraw)
		pressed.connect(func() -> void: of.page.show_piece(item))
	func refresh() -> void:
		var a := of.page.arm; item = GearSets.piece(a, slot, of.tier); var k := [item.id, a.owned(item.id), a.worn_id(slot) == item.id, a.can_craft(item.id) and a.better(item.id), a.unlocked(item.id), a.level(item.id)]; if k != key: key = k; queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var has: bool = key[1]; GearIcon.tile(self, r, item.id, not has, 2 if key[2] else 1, key[5]); if key[2] or is_hovered() or has_focus(true): var s := Kit.flat(Color(0, 0, 0, 0), 8, Pal.GOLD_L if key[2] else Pal.CREAM); s.draw_center = false; s.set_border_width_all(2); draw_style_box(s, r)
		if key[5] > 0: GearPage.badge(self, "+%d" % key[5], Vector2(size.x - 2.0, size.y - 2.0), 14)
		if not key[4]:        # a small lock
			var m := Vector2(size.x - 12.0, size.y - 11.0); draw_circle(m, 10.0, Color("100e0e"), true, -1, true); draw_arc(m + Vector2(0, -2.0), 3.4, PI, TAU, 12, Pal.MUTED, 1.8, true); draw_rect(Rect2(m.x - 5.0, m.y - 2.0, 10.0, 7.0), Pal.MUTED)
		if not Phone.on and key[3]: draw_circle(Vector2(size.x - 4, 4), 6.5, Pal.INK, true, -1, true); draw_circle(Vector2(size.x - 4, 4), 5, Color("e8383f"), true, -1, true)
