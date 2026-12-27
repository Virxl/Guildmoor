class_name FightView extends Control
## The owner settles the turn before showing it. Closing the page only stops the picture.
signal move(what: String)
signal speed_changed(value: int)
static var words: Dictionary = Phone.read("res://play/raid.json")
var u: Dictionary = words.fight
var fight: Fight
var speed := 1
var pace: Button
var carry := false
var auto := false:
	set(value):
		auto = value
		if toggle:
			toggle.text = u.on if auto else u.auto
			Kit.paint(toggle, "go" if auto else "soft")
			if auto and not busy and is_inside_tree(): clock.start()
			else: clock.stop()

var busy := false
var motion := true
var bars: Array[Meter] = []
var buttons := {}
var toggle: Button
var clock := Timer.new()
var sign_: RaidBits.Sign
var next: Label
var action: Label
var stage: Control
var person: Person
var beast: Monster
var raid: Raid
var pic: RaidPic
var column := Kit.col(8)
var left := Vector2.ZERO
var right := Vector2.ZERO
var down := false
var spark: Node2D

func setup(f: Fight, member: Dictionary, options: Dictionary, motion_ := true) -> void:
	fight = f; motion = motion_; raid = options.get("raid")
	size_flags_horizontal = SIZE_EXPAND_FILL; size_flags_vertical = SIZE_EXPAND_FILL
	add_child(column); column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var top := Kit.row(10); column.add_child(top)
	for title: String in [u.you, options.name]:
		var meter := Meter.new(title, bars.is_empty()); bars.append(meter); top.add_child(meter)
	if raid:
		column.add_theme_constant_override("separation", 6)
		stage = options.hero; pic = stage.pic; column.add_child(stage); column.add_child(options.middle)
		person = pic.folk[pic.rank.find(0)]
	else:
		var zone: Variant = options.get("scene")
		stage = load("res://ui/depths_scene.gd").new(zone, {kind = "room"}, false) if zone is Dictionary and zone.has("wall") else Control.new()
		stage.custom_minimum_size.y = 100; stage.size_flags_vertical = SIZE_EXPAND_FILL; stage.clip_contents = true; column.add_child(stage)
		person = Person.new().setup("", member.cloak, member.flame, 0, member.look).armed(); person.lamp.hide(); stage.add_child(person)
		beast = Monster.new().make(f.it.kind, options.get("big", false)); stage.add_child(beast); stage.resized.connect(_fit)
		spark = Node2D.new(); stage.add_child(spark); spark.hide()
		spark.draw.connect(func() -> void:
			var c := RaidBits.MINE if person.doing == "cast" else Pal.EMBER
			spark.draw_circle(Vector2.ZERO, 11, Color(c, 0.28), true, -1, true)
			spark.draw_line(Vector2(-32, 0), Vector2.ZERO, c, 4, true)
			spark.draw_circle(Vector2.ZERO, 5, Pal.CREAM, true, -1, true))
	var strip := Kit.row(5); column.add_child(strip)
	var tell := Kit.row(8 if Phone.on else 5); strip.add_child(RaidBits.grow(tell if Phone.on else PageBits.box(tell, 6, 3)))
	sign_ = RaidBits.Sign.new("sword", 23, Pal.EMBER); tell.add_child(sign_)
	var lines := Kit.col(0); lines.alignment = BoxContainer.ALIGNMENT_CENTER; tell.add_child(lines)
	next = Kit.text("", 14, Pal.MUTED); lines.add_child(next)
	action = Kit.text("", 16, Pal.CREAM, "bold"); lines.add_child(action)
	toggle = Kit.button(u.auto, "soft", 15); toggle.name = "Auto"; toggle.custom_minimum_size = Vector2(66, 48); toggle.pressed.connect(func() -> void: auto = not auto); strip.add_child(toggle)
	pace = Kit.button("", "soft", 16); pace.name = "Speed"; pace.custom_minimum_size = Vector2(46, 48); strip.add_child(pace)
	clock.one_shot = true; clock.timeout.connect(_choose); add_child(clock)
	_speed(options.get("speed", 1))
	pace.pressed.connect(func() -> void: _speed(speed % 3 + 1); speed_changed.emit(speed))
	var choices: Array = options.get("moves", Fight.MOVES)
	if Phone.on and choices.size() > 3: choices = ["attack", "magic", "skill", "guard", "potion"]        # what does damage above, what keeps you alive below
	var row: HBoxContainer
	for i in choices.size():
		if i % 3 == 0: row = Kit.row(7); column.add_child(row)
		var key: String = choices[i]; var b := Choice.new(60 if raid else 73 if not Phone.on else 62 if i < 3 else 50)
		b.name = key.capitalize(); b.pressed.connect(_press.bind(key)); row.add_child(b); buttons[key] = b
	refresh()
	custom_minimum_size.y = column.get_combined_minimum_size().y

func _speed(value: int) -> void:
	speed = clampi(value, 1, 3); pace.text = "×%d" % speed
	clock.wait_time = (0.1 if motion and Kit.motion else 0.28) / speed

func _ready() -> void:
	if pic: beast = pic.tower.beast
	if auto: self.auto = true
	set_process(not raid and motion and Kit.motion)
	refresh()

func _fit() -> void:
	var z := stage.size; left = z * Vector2(0.235, 0.88); right = z * Vector2(0.69, 0.88)
	person.position = left; person.scale = Vector2.ONE * minf(z.x * 0.0095, z.y * 0.017)
	beast.position = right; beast.scale = Vector2.ONE * minf(z.y * 0.79 / Monster.TOPS[beast.kind], z.x * (0.48 if beast.grim else 0.43) / (Monster.SPAN[beast.kind].y - Monster.SPAN[beast.kind].x))

var idle := 0.0
func _process(d: float) -> void:
	if busy or not Kit.motion or not is_visible_in_tree() or not fight.on(): return
	idle += d; if idle < 0.05: return
	person.pose("stand", idle); person.head.mood = "fight"; beast.step(idle); idle = 0.0

func _press(key: String) -> void:
	if busy or not is_visible_in_tree() or not _can(key): return
	move.emit(key)

func _can(key: String) -> bool:
	if not raid: return fight.can(key)
	if key == "guard": return raid.phase() == "fight" and not raid.knocked_out() and not raid.lost()
	return raid.skill_ready() if key == "skill" else raid.ready()

func _choose() -> void:
	if not auto or busy: return
	if not is_visible_in_tree(): auto = false; return
	if raid:
		if not raid.ready(): auto = false; return
		if fight.plan().what == "heavy" and fight.plan().n > fight.you.most * 0.1: _press("guard")
		elif raid.skill_ready(): _press("skill")
		elif raid.skills() and raid.state().spot(raid.guild().link.me): _press("spot")
		else: _press("attack")
	elif fight.on():
		var key := fight.think()
		if not buttons.has(key):
			for k: String in buttons: if fight.can(k): key = k; break
		_press(key)

func refresh() -> void:
	if busy or (raid and raid.phase() != "fight"): return
	if raid: fight = raid.fighter()
	var a := fight.you; var b := fight.it; var p := fight.plan()
	var limit := raid.skill_every() if raid else Fight.CHARGE
	var info: String = u.charge % [a.charge, limit] if buttons.has("skill") else u.turn % (fight.turn + 1)
	if Phone.on: info = u.venom % a.venom if a.venom > 0 else ""        # the buttons and the sheet say the rest
	elif a.venom > 0: info += " · " + u.venom % a.venom
	bars[0].put(a.hp, a.most, info, a.venom > 0)
	bars[1].put(b.hp, b.most, "" if Phone.on else RaidBits.u.weak % words.bars[b.weak].name)
	var resting := raid != null and raid.knocked_out()
	if pic and resting != down:
		down = resting; pic.set_process(not down)
		person.pose("kneel" if down else "stand", 0)
		person.head.shut = down; person.modulate = Color("d0c8c9") if down else Color.WHITE
		pic.live.render_target_update_mode = SubViewport.UPDATE_ONCE
	var over := not fight.on() or resting
	var line: String = {venom = u.poison, shield = u.raise}.get(p.what, u.get(p.what, ""))
	if "%s" in line: line = line % Kit.num(p.n)
	var icon: String = "shield" if resting else {shield = "shield", mend = "staff", venom = "staff", rage = "staff"}.get(p.what, "sword")
	if sign_.kind != icon: sign_.kind = icon; sign_.queue_redraw()
	sign_.tint(Pal.GOOD if p.what == "mend" else Color("ff907e") if p.what in ["heavy", "venom"] else Pal.EMBER)
	RaidBits.say(next, u.lost if resting else u.turn % fight.turn if over else u.shield if b.shield else u.next)
	next.add_theme_color_override("font_color", RaidBits.MINE if b.shield else Pal.MUTED)
	action.add_theme_color_override("font_color", Color("ff9988") if not over and p.what in ["heavy", "venom"] else Pal.CREAM)
	RaidBits.say(action, u.rest % Game.span(ceilf(raid.rest_left())) if resting else u.won if fight.won() else u.lost if over else line)
	toggle.disabled = over or (raid != null and not raid.ready())
	if auto and toggle.disabled: auto = false
	var strong := "" if raid else "magic" if buttons.has("magic") and fight.damage("magic") > fight.damage("attack") else "attack"        # the plain attack that does more to this one
	for key: String in buttons:
		var title: String = {attack = words.bars[0].name, magic = words.bars[1].name, guard = u.guard, skill = RaidBits.u.skills[a.role].name, potion = u.potion % a.potions}[key]
		var hint := ""
		if resting: hint = u.resting
		elif raid and raid.lost(): hint = u.offline
		elif raid and key != "guard" and raid.hits() < 1: hint = u.empty
		elif key == "guard": hint = (u.free if raid else u.block) % roundi(100 * (1.0 - fight.guard_part()))
		elif key == "potion": hint = u.empty if a.potions < 1 else u.full if a.hp >= a.most else u.heal % Kit.num(minf(a.most - a.hp, roundf(a.most * fight.potion_part())))
		elif key == "skill" and a.charge < limit:
			hint = (u.in_one if raid else u.one) if limit - a.charge == 1 else (u.in_many if raid else u.soon) % (limit - a.charge)
		elif raid and key == "skill" and a.role == 2: var opens := GuildState.skill_opens(raid.picks()[0]); hint = u.bonus % [opens[1], opens[0]]
		else:
			var amount := (raid.skill_damage() if key == "skill" else raid.damage_now()) if raid else fight.damage(key)
			hint = u.about % Kit.num(roundf(amount))
		if Phone.on and _can(key) and key in ["guard", "potion"]: hint = ""
		buttons[key].put(title, hint, _can(key), key == "attack" if raid else Phone.on and key == strong)
	if beast:
		beast.weak = 1.0 - b.hp / b.most
		if fight.won() and not beast.fallen: beast.do("fall"); beast.step(1.3)
	if not raid: person.pose("kneel" if fight.lost() else "cheer" if fight.won() else "stand", 0); person.head.mood = "happy" if fight.won() else "fear" if fight.lost() else "fight"

# ---- bars and moves

class Meter extends Control:
	var title := ""; var own := false; var hp := 0.0; var most := 1.0; var note := ""; var venom := false
	func _init(s: String, ours: bool) -> void:
		title = s; own = ours; custom_minimum_size.y = 72 if not Phone.on else 46; size_flags_horizontal = SIZE_EXPAND_FILL; mouse_filter = MOUSE_FILTER_IGNORE
	func put(value: float, top: float, info: String, ill := false) -> void:
		if hp == value and top == most and note == info and venom == ill: return
		hp = value; most = top; note = info; venom = ill; queue_redraw()
	func _draw() -> void:
		var w := size.x; var font := Kit.sans(true); var align := HORIZONTAL_ALIGNMENT_CENTER
		if Phone.on: _calm(); return
		var z := 18
		while z > 14 and font.get_string_size(title, align, -1, z).x > w: z -= 1
		var heading := title.replace("  ·  ", " ") if font.get_string_size(title, align, -1, z).x > w else title
		draw_string(font, Vector2(0, 17), heading, align, w, z, Pal.CREAM)
		var c := Color("38916e") if own else Color("be4851")
		if own and hp < 0.35 * most: c = Color("bc642f")
		draw_style_box(Kit.flat(Color("0f0d0e"), 6, RaidBits.EDGE), Rect2(0, 24, w, 25))
		var x := (w - 4) * clampf(hp / most, 0, 1)
		if x > 0:
			draw_style_box(Kit.flat(c, 4), Rect2(2, 26, x, 21))
			if x > 6: draw_line(Vector2(5, 28), Vector2(x - 1, 28), Color(c.lightened(0.45), 0.8), 2)
		var counts := Kit.num(hp) + " / " + Kit.num(most)
		draw_string_outline(font, Vector2(0, 42), counts, align, w, 15, 4, Color("111831bb"))
		draw_string(font, Vector2(0, 42), counts, align, w, 15, Pal.CREAM)
		draw_string(font, Vector2(0, 66), note, align, w, 14, Color("c1e581") if venom else Pal.MUTED if own else Pal.BEST)

	## On a phone: the name and a flat bar. What ails you stands at its right.
	func _calm() -> void:
		var bold := Kit.sans(true); var left_ := HORIZONTAL_ALIGNMENT_LEFT; var side := bold.get_string_size(note, left_, -1, 14).x; var z := 16; var name_ := title.replace("  ·  ", " ")
		while z > 14 and bold.get_string_size(name_, left_, -1, z).x > size.x - side - 6: z -= 1
		draw_string(bold, Vector2(0, 15), Kit.cut(name_, size.x - side - 6, z, true), left_, -1, z, Pal.CREAM)
		if note != "": draw_string(bold, Vector2(size.x - side, 15), note, left_, -1, 14, Color("c1e581") if venom else Pal.MUTED)
		draw_style_box(Kit.flat(Color("0f0d0e"), 6), Rect2(0, 22, size.x, 22)); var x := size.x * clampf(hp / most, 0, 1)
		if x > 0: draw_style_box(Kit.flat(Color("be4851") if not own else Color("38916e") if hp >= 0.35 * most else Color("bc642f"), 6), Rect2(0, 22, maxf(x, 6.0), 22))
		draw_string(bold, Vector2(0, 38), Kit.num(hp) + " / " + Kit.num(most), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.CREAM)

class Choice extends Button:
	var title := ""; var hint := ""; var gold := false
	func _init(h: float) -> void:
		custom_minimum_size.y = h; size_flags_horizontal = SIZE_EXPAND_FILL; mouse_default_cursor_shape = CURSOR_POINTING_HAND
		Kit.paint(self, "soft"); Kit.give(self)
	func put(s: String, sub: String, can: bool, main: bool) -> void:
		if title == s and hint == sub and disabled == (not can) and gold == main: return
		if main != gold: gold = main; Kit.paint(self, "go" if gold else "soft")
		title = s; hint = sub; disabled = not can; accessibility_name = s + ", " + sub; queue_redraw()
	func _draw() -> void:
		var c := Pal.MUTED if disabled else Pal.ON if gold else Pal.CREAM
		var f := Kit.sans(true); var z := 18
		while z > 14 and f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > size.x - 6: z -= 1
		draw_string(f, Vector2(0, size.y / 2 - 3 if hint != "" else size.y / 2 + 6), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, z, c)
		draw_string(Kit.sans(false), Vector2(0, size.y / 2 + 17), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.MUTED if disabled else Pal.ON if gold else Pal.MUTED if Phone.on else RaidBits.MINE)

# ---- showing a settled turn

func show_turn(events: Array) -> void:
	if events.is_empty() or busy: return
	busy = true; clock.stop()
	if motion and Kit.motion and is_inside_tree() and beast:
		if pic: pic.set_process(false); left = person.position; right = pic.tower.position
		var t := create_tween().set_speed_scale(speed)
		var first: Dictionary = events[0]; var answer: Dictionary = events[1]
		var block: bool = first.what == "guard" or (first.what == "skill" and fight.you.role == 2)
		var pose: String = "block" if first.what == "guard" else "up" if first.what == "potion" else "cast" if first.what == "magic" else ["shoot", "cast", "strike"][fight.you.role]
		if first.what == "guard": person.hold("shield")
		person.every = 0.31; person.swing()
		var prev := [0.0]
		t.tween_method(func(s: float) -> void:
			var d: float = s - prev[0]
			if spark and pose in ["shoot", "cast"]:
				spark.visible = s >= 0.08 and s < 0.17
				var from := left + Vector2(10, -22) * person.scale
				var to: Vector2 = right + Monster.HEART[beast.kind] * beast.scale
				spark.position = from.lerp(to, clampf((s - 0.08) / 0.09, 0, 1))
				spark.rotation = (to - from).angle(); if s < 0.08: spark.queue_redraw()
			if prev[0] < 0.16 and s >= 0.16:
				if first.what == "potion": _number(first.n, true, true); _change(0, first.n)
				elif first.n > 0:
					_number(first.n, false, false, first.crit); _change(1, -first.n)
					if first.get("heal", 0) > 0: _number(first.heal, true, true); _change(0, first.heal)
					beast.do("fall" if fight.won() else "hurt")
					if pic: pic._lands([0, pic.rank.find(0), first.crit, Callable(), fight.you.role if first.what == "skill" else -1])
			if prev[0] < 0.31 and s >= 0.31 and not fight.won():
				beast.do("strike" if answer.what in ["hit", "heavy", "venom"] else "roar")
			if prev[0] < 0.46 and s >= 0.46:
				var harm := 0.0
				for event: Dictionary in events.slice(1):
					if event.what == "mend": _number(event.n, false, true); _change(1, event.n)
					else: harm += event.n
				if harm > 0: _number(harm, true, false); _change(0, -harm); person.kick = 1.0
			person.pose(pose if s < 0.31 else "block" if block else "stand", d)
			var back := sin(clampf((s - 0.46) / 0.18, 0, 1) * PI)
			person.position.x = left.x + (sin(minf(s / 0.31, 1.0) * PI) * 17.0 if pose == "strike" else 0.0) - back * (3 if block else 11)
			if fight.lost(): person.rotation -= smoothstep(0.46, 0.62, s) * 1.15
			beast.step(d * (2.8 if fight.won() else 3.7))
			if answer.what == "heavy" and (not raid or raid.game.settings.shake): stage.offset_transform_enabled = true; stage.offset_transform_position.x = back * sin(s * 140) * 4
			if pic: pic.fx.step(d); pic.spot.modulate.a = maxf(0, pic.spot.modulate.a - d * 5); pic.live.render_target_update_mode = SubViewport.UPDATE_ONCE
			prev[0] = s, 0.0, 0.64, 0.64)
		await t.finished
		if not is_inside_tree(): return
		stage.offset_transform_position = Vector2.ZERO; person.position = left; person.every = 1.1
		if block: person.armed()
		if pic: pic.hold = 0; pic.shake = 0; pic.set_process(true)
	else:
		var hit := 0.0
		if pic: left = person.position; right = pic.tower.position
		for e: Dictionary in events:
			if e.get("heal", 0) > 0: _number(e.heal, true, true)
			if e.n <= 0: continue
			if e.who == "it" and e.what != "mend": hit += e.n
			else: _number(e.n, e.what == "potion", e.what in ["potion", "mend"], e.crit)
		if hit > 0: _number(hit, true, false)
	# A win disables Auto here. Keep the player's last toggle, even during the winning animation.
	carry = auto and fight.won()
	busy = false; refresh()
	if auto: clock.start()

func _change(i: int, by: float) -> void:
	var bar := bars[i]; bar.put(clampf(bar.hp + by, 0, bar.most), bar.most, bar.note, bar.venom)

func _number(n: float, own: bool, heal: bool, crit := false) -> void:
	if not is_inside_tree() or (raid and not raid.game.settings.floats): return
	var c := Pal.GOOD if heal else Pal.EMBER if crit else Color("ff9c8f") if own else Pal.CREAM
	var l := Kit.text(("+" if heal else "−") + Kit.num(n), 30 if crit else 25, c, "bold")
	l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Pal.INK)
	stage.add_child(l); l.reset_size()
	l.position = Vector2((left if own else right).x - l.size.x * 0.5, stage.size.y * (0.17 if heal else 0.38)).clamp(Vector2.ZERO, (stage.size - l.size).max(Vector2.ZERO))
	var t := l.create_tween().set_speed_scale(speed)
	if motion and Kit.motion:
		t.tween_property(l, "position:y", maxf(1, l.position.y - 38), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(l, "modulate:a", 0.0, 0.18).set_delay(0.30)
	else: t.tween_interval(0.4)
	t.tween_callback(l.queue_free)
