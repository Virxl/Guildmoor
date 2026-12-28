class_name SiegeStage extends Control
## A monster on the square in front of your town. Every finger that comes down here is a hit. The rules are in play/siege.gd (Battle); this shows them:
## the monster, you with two mates and your pet, the rings to tap, and at the end the treasure chest. It lies over the town and is thrown away afterwards.
signal closed

const RING := 34.0                   # how large a ring is, and how near a finger has to be
const NEAR := 50.0
const GOLD := Color("ffd45c")
const DANGER := Color("ff4a42")

var main: Control; var s: Siege; var b: Siege.Battle; var ui: Dictionary = Siege.ui
var state := "in"                    # in, fight, end, chest, open, loot, lost
var t := 0.0; var moves := true; var beast: Monster; var party: Array[Dictionary] = []; var pet: Pet; var chest: Station; var got := {}
var arena := Control.new(); var over := Over.new(); var head := Head.new(); var veil := ColorRect.new(); var flash := ColorRect.new(); var words := Kit.col(6); var go: Button; var leave: Button
var centre := Vector2.ZERO; var box := Vector2.ONE; var struck := false; var mates := 0.0; var hop := 0.0; var fell := 0.0; var size_ := 1.0; var stop := 1; var up := 0.0


func setup(m: Control, battle: Siege.Battle) -> void:
	main = m; s = m.game.feature("siege"); b = battle; moves = m.game.settings.motion; name = "SiegeStage"; mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true
	for c: Control in [veil, arena, over, head, flash, words]: c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c)
	for c: Control in [veil, arena, over, flash]: c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.color = Color(0.05, 0.02, 0.04, 0.34); flash.color = Color(1.0, 0.2, 0.15, 0.0); over.stage = self; head.stage = self
	beast = Monster.new().make(b.kind, Siege.big(b.n)); beast.moves = moves; beast.glare = 0.35; arena.add_child(beast)
	var raid: Raid = m.game.feature("raid"); var who := RaidBits.people(raid).slice(0, 3)
	for i in who.size():
		var q: Dictionary = who[i]; var p := Person.new().setup("", q.cloak, q.flame, i, q.look).armed(); p.lamp.hide(); arena.add_child(p); arena.move_child(p, 1 if i > 0 else -1); p.every = 0.5; party.append({n = p, hit = 9.0, pose = ["shoot", "cast", "strike", "strike"][Person.role_of(q.look)]})
	var pets: Pets = m.game.feature("pets"); if pets.with != "" and pets.have.has(pets.with): pet = Pet.new().setup(pets.with); arena.add_child(pet); if pets.gold.has(pets.with): pet.gild(true)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	go = Kit.button(ui.open, "go", 19); go.name = "SiegeGo"; go.custom_minimum_size = Vector2(0, 58); go.visible = false; go.pressed.connect(_go); add_child(go)
	leave = Kit.button(ui.leave, "soft", 15); leave.name = "SiegeLeave"; leave.custom_minimum_size = Vector2(74, 44); leave.pressed.connect(close); add_child(leave)
	resized.connect(_fit); _say(Siege.title(b.n), b.spec.tip); main.sound.say("roar"); beast.do("roar"); if not moves: state = "fight"


func _fit() -> void:
	var z := size; var second := Siege.big(b.n); var span: Vector2 = Monster.SPAN[b.kind]; var wide := (span.y - span.x) * (Monster.BIG if second else 1.0); var tall: float = Monster.TOPS[b.kind] * (Monster.BIG if second else 1.0)
	size_ = minf(z.x * (0.62 if b.kind == "serpent" else 0.80 if second else 0.72) / wide, z.y * 0.46 / tall); box = Vector2(wide, tall) * size_; centre = Vector2(z.x * 0.54, z.y * 0.73)
	for i in party.size(): party[i].n.scale = Vector2.ONE * [z.x * 0.0073, z.x * 0.0058, z.x * 0.0058][i]; party[i].at = Vector2(z.x * [0.17, 0.07, 0.30][i], z.y * [0.93, 0.83, 0.86][i]); party[i].n.position = party[i].at
	if pet: pet.scale = Vector2.ONE * z.x * 0.0058; pet.position = Vector2(z.x * 0.40, z.y * 0.95)
	head.position = Vector2(12, 10); head.size = Vector2(z.x - 24, 66); leave.size = leave.custom_minimum_size; leave.position = Vector2(z.x - leave.size.x - 10, z.y - 54)
	go.size = Vector2(z.x - 24, 58); go.position = Vector2(12, z.y - 70); words.size = Vector2(z.x - 32, 0); words.position = Vector2(16, 88); _place()


## Lines under the bars: what this one does, or how it ended.
func _say(a: String, line := "") -> void:
	for c in words.get_children(): words.remove_child(c); c.queue_free()
	for q: Array in [[a, 28, Pal.CREAM, "serif"], [line, 16, Pal.CREAM, "bold"]]:
		if q[0] == "": continue
		var l := Kit.wrap(q[0], q[1], q[2]) if q[1] < 20 else Kit.text(q[0], q[1], q[2], q[3]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.03, 0.85)); l.add_theme_constant_override("outline_size", 8); l.mouse_filter = MOUSE_FILTER_IGNORE; words.add_child(l)
	words.modulate.a = 1.0


# ---- time

func paused() -> bool: return main.opener != "yard" or main.pop.visible or not is_visible_in_tree()
func _process(d: float) -> void:
	if paused(): return
	d = minf(d, 0.05)
	t += d
	match state:
		"in": if t > 1.15: state = "fight"; t = 0.0
		"fight": _fight(d)
		"end": if t > (2.3 if moves else 0.1): _drop()
		"chest": fell = minf(1.0, fell + d * (2.6 if moves else 99.0)); if fell == 1.0 and not go.visible: Phone.buzz("buy"); go.visible = true
		"open": if t > (0.55 if moves else 0.0): _loot()
	if state == "fight" and t > 3.0: words.modulate.a = maxf(0.0, words.modulate.a - d * 2.5)
	hop = maxf(0.0, hop - d * 5.0); flash.color.a = maxf(0.0, flash.color.a - d * 1.6); _act(d); _place(); over.step(d); head.queue_redraw()


func _fight(d: float) -> void:
	var was := b.hp
	for what: String in b.step(d):
		match what:
			"hit": main.sound.say("blast"); Phone.buzz("no"); flash.color = Color(1.0, 0.2, 0.15, 0.2); struck = false; over.pop(ui.stunned, size * Vector2(0.24, 0.72), DANGER, 26)
			"blow": struck = false
			"web": main.sound.say("arrow")
			"raise": main.sound.say("level"); over.pop(ui.shield, centre - Vector2(0, box.y * 1.04), Color("9fd0ff"), 24)
	if b.kind == "troll" and b.idle > 1.0 and b.hp > was and fmod(t, 0.7) < d: over.pop("+", centre + Vector2(randf_range(-0.3, 0.3) * box.x, -box.y * 0.7), Pal.GOOD, 24)
	for m in b.marks: if m.what == "blow" and not struck and m.left < Monster.BLOW + 0.1: struck = true; beast.do("breath" if b.kind == "dragon" else "strike")
	mates += d; var many := party.size() - 1 + int(pet != null)
	if many > 0 and mates > float(Siege.num.mate_every) / many:
		mates = 0.0; var i := randi() % many + 1; if i < party.size(): party[i].hit = 0.0
		if b.helped() > 0.0: over.spark(centre + Vector2(randf_range(-0.25, 0.25) * box.x, -box.y * randf_range(0.25, 0.7)), 4, Color("bfe0ff"))
	beast.weak = 1.0 - b.hp / b.most; if b.over(): _over()


func _act(d: float) -> void:
	for q in party:
		q.hit += d; var p: Person = q.n; var k := "stand"
		if state in ["end", "chest", "open", "loot"]: k = "cheer"
		elif state == "lost": k = "stand"
		elif b.stun > 0.0: k = "kneel"
		elif q.hit < 0.5: k = q.pose
		if moves or p.doing != k: p.pose(k, d)
	if pet and moves: pet.step(d, 12.0 if state == "fight" else 0.0)
	if moves or beast.act != "": beast.step(d)


func _place() -> void:
	var x := b.side * box.x * 1.0; var y := 0.0
	if state == "in" and moves: var u := clampf(t / 0.55, 0.0, 1.0); x += size.x * pow(1.0 - u, 2.0)
	if state == "lost": x += size.x * pow(clampf(t / 0.9, 0.0, 1.0), 2.0)
	beast.position = centre + Vector2(x, y); beast.scale = Vector2(1.0 + 0.03 * hop, 1.0 - 0.045 * hop) * size_ * (Monster.BIG if Siege.big(b.n) else 1.0)
	up = move_toward(up, 1.0 if go.visible else 0.0, 0.08 if moves else 1.0)        # they step back from the button
	for q in party: q.n.position = q.at - Vector2(0, 62.0 * up)
	if pet: pet.position = Vector2(size.x * 0.40, size.y * 0.95 - 62.0 * up)
	if chest: chest.position = Vector2(size.x * 0.5, _floor()); chest.modulate.a = fell


## Where a ring is on the screen.
func spot(m: Dictionary) -> Vector2: return centre + Vector2((b.side + m.at.x) * box.x, -m.at.y * box.y)


# ---- a finger

func hit(at: Vector2) -> void:
	at -= global_position
	if state == "in": return
	if state == "chest" and go.visible: _go()
	if state != "fight" or paused(): return
	var mark: Variant = null; var near := NEAR
	for m in b.marks: var far := spot(m).distance_to(at) - (8.0 if m.what == "blow" else 0.0); if far < near: near = far; mark = m
	var out := b.tap(Vector2((at.x - centre.x) / box.x, (centre.y - at.y) / box.y), mark); if out.is_empty(): return
	party[0].hit = minf(party[0].hit, 0.24) if party[0].hit < 0.4 else 0.0
	match out.what:
		"weak": main.sound.say("spell"); Phone.buzz("good"); over.pop(_n(out.n), at, GOLD, 36); over.spark(at, 14, GOLD); _hurt(0.62)
		"block": main.sound.say("strike"); Phone.buzz("good"); over.pop(ui.blocked, at, Color("9fd0ff"), 26); over.spark(at, 12, Color("cfe6ff")); beast.act = ""; _hurt(0.45)
		"web": main.sound.say("arrow"); Phone.buzz("tap"); over.spark(at, 5, Color.WHITE)
		"dull": main.sound.say("stone"); over.spark(at, 3, Color("9fb4cc"))
		"miss": over.spark(at, 2, Color(1, 1, 1, 0.5))
		_: main.sound.say("strike"); Phone.buzz("tap"); hop = 1.0; over.spark(at, 5, Color("fff0c8")); over.pop(_n(out.n), at + Vector2(randf_range(-38, 38), randf_range(-26, 6)), Pal.CREAM, 20); if beast.act == "" and b.hits % 3 == 0: _hurt(0.2)
	if b.over(): _over()
## The numbers are shown ten times as large: nobody wants to hit for 1.4.
static func _n(x: float) -> String: return Kit.num(roundf(x * 10.0))
func _hurt(much: float) -> void: hop = 1.0; if beast.act in ["", "hurt"]: beast.power = much; beast.do("hurt")


# ---- the end

func _over() -> void:
	if state != "fight": return
	got = s.finish(b); t = 0.0; leave.visible = false; main._save()
	if b.won(): state = "end"; beast.do("fall"); main.sound.say("win"); Phone.buzz("rank"); _say(ui.won % Siege.title(b.n), ui.clean if got.clean else "")
	else: state = "lost"; main.sound.say("roar"); _say(ui.lost % Siege.title(b.n), ui.again); go.text = ui.back; go.visible = true


func _drop() -> void:
	state = "chest"; t = 0.0; beast.visible = false; _say(Siege.data.chests[got.chest].name)
	chest = Station.new().setup(0, [1, 1, 3, 3][got.chest]); chest.motion = moves; chest.wear(0, [0, 1, 3, 5][got.chest]); arena.add_child(chest); chest.full = Vector2.ONE * minf(size.x * 0.0068, (_floor() - 292.0) / 78.0); chest.scale = chest.full; go.text = ui.open; _place()


## Where the chest stands: under the words and what was in it, over the button.
func _floor() -> float: return clampf(size.y * 0.66, minf(490.0, size.y - 92.0), size.y - 92.0)
func _go() -> void:
	match state:
		"chest" when fell == 1.0: state = "open"; t = 0.0; go.visible = false; main.sound.say("bag"); Phone.buzz("buy"); for i in 6: chest.kick(true)
		"loot", "lost": close()


func _loot() -> void:
	state = "loot"; main.sound.say("find"); Phone.buzz("rank"); chest.heat = 1.0; chest.pop = 1.0
	main.coins.fly(global_position + Vector2(size.x * 0.5, size.y * 0.55), main.purse.get_global_rect().position + Vector2(22, 30), 16 if moves else 0)
	var row := Kit.row(8); row.name = "Loot"; row.alignment = BoxContainer.ALIGNMENT_CENTER; row.mouse_filter = MOUSE_FILTER_IGNORE; var arm: Armory = s.game.feature("armory"); var all: Array = [["coin", Kit.num(got.gold), ui.gold]]
	for m: String in got.mats: all.append(["gear:" + m, "+%d" % got.mats[m], arm.mats[m].name])
	if got.trophy != "": all.append(["boss:%d" % Siege.data.order.find(b.kind), got.trophy, ui.trophy])
	var wide := minf(112.0, (size.x - 32.0 - 8.0 * (all.size() - 1)) / all.size()); for i in all.size(): var c := Prize.new(all[i], wide); row.add_child(c); if moves: Kit.arrive(c, 0.12 * i, 40.0)
	words.add_child(row); var l := Kit.text(ui.tap % s.gain(), 16, Pal.GOOD, "bold"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.03, 0.85)); l.add_theme_constant_override("outline_size", 8); words.add_child(l)
	go.text = ui.take; go.visible = true


func close() -> void: if not is_queued_for_deletion(): closed.emit(); queue_free()


## One thing from the chest.
class Prize extends Control:
	var q: Array
	func _init(of: Array, wide: float) -> void:
		q = of; custom_minimum_size = Vector2(wide, 118); mouse_filter = MOUSE_FILTER_IGNORE
		if q[0] != "coin": var i := LogIcon.new(q[0], Vector2(minf(72.0, wide - 16.0), 54)); i.position = Vector2((wide - i.size.x) / 2, 10); add_child(i)
	func _draw() -> void:
		draw_style_box(Kit.over_town(false, true), Rect2(Vector2.ZERO, size)); if q[0] == "coin": Kit.coin(self, Vector2(size.x / 2, 38), 22.0)
		for k: Array in [[q[1], 86.0, 16, Pal.CREAM, true], [q[2], 105.0, 14, Pal.MUTED, false]]: draw_string(Kit.sans(k[4]), Vector2(5, k[1]), Kit.cut(k[0], size.x - 10, k[2], k[4]), HORIZONTAL_ALIGNMENT_CENTER, size.x - 10, k[2], k[3])


## Its name, its health and the time that is left.
class Head extends Control:
	var stage: SiegeStage; var slow := 1.0
	func _draw() -> void:
		var b := stage.b; if stage.state in ["chest", "open", "loot", "lost"]: return
		draw_style_box(Kit.over_town(false), Rect2(Vector2.ZERO, size)); var part := b.hp / b.most; slow = maxf(part, move_toward(slow, part, 0.008))
		draw_string(Kit.sans(true), Vector2(12, 22), Siege.title(b.n), HORIZONTAL_ALIGNMENT_LEFT, size.x - 110, 16, Pal.CREAM); draw_string(Kit.sans(true), Vector2(size.x - 112, 22), Siege.ui.wave % b.n, HORIZONTAL_ALIGNMENT_RIGHT, 100, 15, Pal.MUTED)
		var r := Rect2(12, 30, size.x - 24, 16); draw_style_box(Kit.flat(Color("0f0d0e"), 5), r)
		for q: Array in [[slow, Color("f2bd5c")], [part, Color("8fb8e8") if b.shield > 0.0 else Color("d8323a")]]: if q[0] > 0.0: draw_style_box(Kit.flat(q[1], 5), Rect2(r.position, Vector2(maxf(8.0, r.size.x * q[0]), r.size.y)))
		var u := b.left / b.long; draw_rect(Rect2(12, 53, size.x - 24, 4), Color("0f0d0e")); draw_rect(Rect2(12, 53, (size.x - 24) * u, 4), Pal.EMBER if b.left < 8.0 else Pal.CREAM)


## The rings, the sparks and the numbers, all drawn in one go.
class Over extends Control:
	var stage: SiegeStage; var bits: Array[Dictionary] = []; var texts: Array[Dictionary] = []
	func spark(at: Vector2, many: int, c: Color) -> void:
		if not stage.moves: return
		for i in mini(many, 90 - bits.size()): bits.append({p = at, v = Vector2.from_angle(randf() * TAU) * randf_range(60, 340) + Vector2(0, -90), t = 0.0, r = randf_range(2.0, 5.0), c = c})
	func pop(what: String, at: Vector2, c: Color, z: int) -> void:
		if texts.size() > 14: texts.pop_front()
		texts.append({s = what, p = at, t = 0.0, c = c, z = z})
	func step(d: float) -> void:
		for q in bits: q.t += d * 1.9; q.v += Vector2(0, 620) * d; q.p += q.v * d
		for q in texts: q.t += d * 1.35
		bits.assign(bits.filter(func(q: Dictionary) -> bool: return q.t < 1.0)); texts.assign(texts.filter(func(q: Dictionary) -> bool: return q.t < 1.0)); queue_redraw()
	func _draw() -> void:
		if stage.state == "fight": for m in stage.b.marks: _mark(m)
		for q in bits: draw_circle(q.p, q.r * (1.0 - q.t), Color(q.c, 1.0 - q.t * q.t), true, -1, true)
		for q in texts:
			var f := Kit.sans(true); var w := f.get_string_size(q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, q.z).x; var p: Vector2 = q.p + Vector2(-w / 2, -46.0 * (1.0 - pow(1.0 - q.t, 2.0)) - 12.0); p.x = clampf(p.x, 6.0, maxf(6.0, size.x - w - 6.0)); var a: float = 1.0 - pow(q.t, 3.0)
			draw_string_outline(f, p, q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, q.z, 8, Color(0.08, 0.03, 0.03, 0.8 * a)); draw_string(f, p, q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, q.z, Color(q.c, a))
	func _mark(m: Dictionary) -> void:
		var at := stage.spot(m); var u: float = clampf(m.left / m.long, 0.0, 1.0); var come := clampf((m.long - m.left) / 0.16, 0.0, 1.0); var r := SiegeStage.RING * (0.6 + 0.4 * come)
		if m.what == "web":
			for i in 8: draw_line(at, at + Vector2.from_angle(i * TAU / 8) * r * 1.35, Color(1, 1, 1, 0.85), 2.0, true)
			for k in int(m.hits): var v := PackedVector2Array(); for i in 9: v.append(at + Vector2.from_angle(i * TAU / 8) * r * (0.5 + 0.38 * k)); draw_polyline(v, Color(1, 1, 1, 0.9), 2.0, true)
			return
		var bad: bool = m.what == "blow"; var c := SiegeStage.DANGER if bad else SiegeStage.GOLD
		draw_circle(at, r, Color(c, 0.34), true, -1, true); draw_arc(at, r, 0, TAU, 48, Color(0.1, 0.03, 0.03, 0.6), 7.0, true); draw_arc(at, r, 0, TAU, 48, c, 4.0, true); draw_arc(at, r + 34.0 * u, 0, TAU, 56, Color(c, 0.9), 3.0, true)
		if bad: Kit.emblem(self, "shield", at, 0.9, Pal.CREAM)
		else: draw_circle(at, 6.0 + 2.0 * sin(m.left * 14.0), Pal.CREAM, true, -1, true)
