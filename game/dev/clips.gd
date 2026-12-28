extends "res://dev/shot_menus.gd"
## Films one scene of the real game for a short upright clip:
## godot --path . --write-movie <folder>/x.png --fixed-fps 30 --resolution 1080x1920 res://dev/clips.tscn -- --offscreen --save=user://clips.json --phone --window=1080x1920 --dpi=420 scene=chest
## Prints MARK <name> <picture>: the captions are laid over it later, by these names. scene: chest, grow, dragon, depths, gear, prestige, siege, goblin, rebirth
var dot: Node2D; var scene := "chest"; var g: Game
class Dot extends Node2D:        # where the finger is
	var a := 0.0
	func _process(d: float) -> void: if a > 0.0: a = maxf(0.0, a - d * 3.2); queue_redraw()
	func _draw() -> void: if a > 0.0: var s := 1.0 - a; draw_circle(Vector2.ZERO, 46.0, Color(1, 1, 1, 0.38 * a)); draw_arc(Vector2.ZERO, 46.0 + 42.0 * s, 0, TAU, 48, Color(1, 1, 1, 0.75 * a), 6.0, true)
func mark(n: String) -> void: print("MARK %s %d" % [n, Engine.get_frames_drawn()])
func touch(at: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = at * main.K; Input.parse_input_event(e); await get_tree().process_frame
func tap(at: Vector2) -> void: dot.position = at * main.K; dot.a = 1.0; await touch(at, true); await touch(at, false); await get_tree().process_frame
func mid(c: Control) -> Vector2: return c.get_global_rect().get_center()
func quiet() -> void:
	main.toasts.visible = false; main.plaque.visible = false; if is_instance_valid(main.milestone): main.milestone.modulate.a = 0.0 if scene in ["siege", "goblin"] else 1.0; main.milestone.visible = false
	if scene in ["grow", "prestige", "rebirth"]: for c: Node in main.get_children(): if c is Label: c.visible = false
func _process(_d: float) -> void: if main and main.get("toasts"): quiet()
func _ready() -> void:
	for x in OS.get_cmdline_user_args(): if x.begins_with("scene="): scene = x.trim_prefix("scene=")
	seed(7); var file := "user://clips.json"; for e in ["", ".bak"]: if FileAccess.file_exists(file + e): DirAccess.remove_absolute(file + e)
	g = Game.new(Phone.read("res://content.json")); g.path = file; g.reset()
	if scene in ["chest", "grow"]: g.made = true; g.me.name = "Wren"; g.me.role = 1; g.me.hat = 1; g.me.cloak = 6; g.me.hair = 4; g.feature("events").next = 1e9
	else: _stand(g, "late", {calm = "1", role = "2" if scene == "gear" else "1"}); g.feature("events").next = 1e9; g.rules.rank = 5
	if scene == "grow": for q: Dictionary in g.first.goals: g.met.append(q.id)
	if scene == "prestige": g.rules.life = float(Rules.RANK_GOLD[5]) * 1.01
	if scene == "dragon": _lair()
	if scene == "rebirth": g.me.name = "Bram"; g.rules.rank = 8; g.rules.life = float(Rules.RANK_GOLD[-1]) * 1.5
	g.settings.motion = true; g.settings.floats = scene not in ["grow", "prestige", "rebirth"]; g.settings.music_vol = 0; g.settings.sound_vol = 70; g.settings.hush = false; g.settings.notes = false; g.save(); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); g = main.game
	var over := CanvasLayer.new(); over.layer = 95; add_child(over); dot = Dot.new(); over.add_child(dot)
	Engine.time_scale = 6.0; await wait(1.5 if scene == "chest" else 13.0); Engine.time_scale = 1.0; AudioServer.set_bus_mute(0, false); g.feature("goals").hints = false; await call("_" + scene); mark("end"); get_tree().quit()
func _lair() -> void:
	var raid: Raid = g.feature("raid"); var s: Variant = g.feature("guild").state(); s.raid = {}; s.renown = 100000; raid.ended = true
	for i in range(3, 11): s.won[str(i)] = 1; g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now() - 9000.0, first = true, part = 1.0, drops = [], roll = 5})
	if not raid.start(11): print("FAIL start ", raid.why)
	s.tick(g.now()); s.members[g.feature("guild").link.me].hits = 10.0
	for i in 4: s.act("p%d" % (i + 1), "hit", {gear = [90 - i * 12, 80, 70]}, g.now())
	s.raid.brought = [s.raid.need, s.raid.need, s.raid.need]


# ---- the scenes

func _chest() -> void:
	main.sheet_to(0); await wait(0.8); quiet(); mark("go"); var c: Vector2 = main._to_ui(main.world.slot(0) + Vector2(-6, -18))
	for i in 10:
		if i == 9: await wait(0.55); mark("lucky")
		await tap(c + Vector2([0, 14, -10, 8, -14, 4, 12, -6, 10, 0][i], [0, 8, 4, -6, 10, -4, 6, 12, 0, 2][i])); await wait(0.34)
	await wait(2.4)
const FULL := [125, 120, 110, 105, 100, 95, 90, 80, 75, 70, 65, 55, 50, 45, 40, 30, 25, 20, 10, 5]
func _open(k: int, rest: float) -> void: g.rules.bank = g.rules.price(k) * 2.4; main._do("buy", [k, 1]); g.rules.lv[k] = FULL[k]; g.rules.rate(); await wait(rest)
func _grow() -> void:
	main.sheet_to(0); await wait(0.6); mark("go"); await wait(0.9)
	for k in range(1, 20): mark("n%d" % (k + 1)); await _open(k, 0.5 if k < 18 else 0.9)
	await wait(2.2)
func _raid_scene(left: float) -> void:
	var s: Variant = g.feature("guild").state(); s.raid.hp = s.raid.most * left; main._go("raid"); await wait(1.4); quiet()
func strike(what := "attack") -> void:
	var f: Array = main.panels.find_children("*", "RaidFight", true, false); if f.is_empty(): print("FAIL no raid"); return
	var v: FightView = f[0].view; await tap(mid(v.buttons[what]))
	for i in 90: if not is_instance_valid(v) or not v.busy: break
	else: await wait(0.03)
func _dragon() -> void:
	var s: Variant = g.feature("guild").state(); await _raid_scene(0.3); var hp: float = s.raid.hp; mark("go"); await wait(0.5); await strike(); var one := maxf(1.0, hp - s.raid.hp); s.raid.hp = one * 3.2; main.panels.refresh(); print("ONE ", one); await wait(0.2)
	await strike("guard"); await wait(0.2); await strike(); await wait(0.2); await strike(); s.raid.hp = 1.0; mark("last"); await wait(0.6); await strike(); mark("fall"); await wait(0.5); var f: RaidShow = main.world.show_; print("SHOW ", f != null); if f == null: return
	for step: Array in [[6.0, 1.0, "first"], [12.4, 8.0, "big"], [14.6, 1.0, "gap"], [17.6, 8.0, "last_blow"], [24.6, 1.0, "over"]]:
		f.rush = step[1]; while is_instance_valid(f) and f.clock < step[0]: await get_tree().process_frame
		mark(step[2])
func _depths() -> void:
	var by: Node = load("res://dev/shot_depths.gd").new(); var d: Variant = g.feature("depths"); by._far(d, 34); d.begin(); d.run.hp = 0.8; d.run.most = 1.0; d.run.rested = d.guild().now()
	var rules: GDScript = load("res://play/depths.gd"); var at := 0; for f in range(1, 40): if not rules.guardian(f) and f % 5 != 0: by._at(d, f, false, 0); if d.fight() and d.fight().it.kind == "goblin": at = f
	print("FLOOR ", at); by._at(d, at, false, 0); by.free(); var b: Fight = d.fight(); b.it.most *= 1.6; b.it.hp = b.it.most; b.turn = 2; main._go("depths"); await wait(1.3); quiet(); print("PLAN ", b.plan(), " ", b.you.hp); mark("go"); await wait(1.9)
	await _move("attack"); mark("hurt"); await wait(1.0); await _move("magic"); await _move("attack"); print("PLAN ", b.plan(), " ", b.you.hp, " ", b.it.hp); mark("again"); await wait(1.5); mark("guard"); await _move("guard"); await wait(0.6); b.it.hp = minf(b.it.hp, 5.0); mark("win"); await _move("attack"); await wait(1.4)
func _move(what: String) -> void:
	var v: FightView = main.panels.find_child("Fight", true, false); if v == null: print("FAIL no fight"); return
	await tap(mid(v.buttons[what])); await wait(0.15)
	for i in 120: if not is_instance_valid(v) or not v.busy: break
	else: await wait(0.03)
	await wait(0.25)
func _gear() -> void:
	var arm: Armory = g.feature("armory"); var best := arm.worn.duplicate(); for s: String in arm.worn: arm.worn[s] = ""
	main._go("gear"); await wait(1.2); quiet(); var p: GearPage = main.panels.find_children("*", "GearPage", true, false)[0]; mark("go"); await wait(1.3); var n := 0
	for s: String in ["helmet", "armor", "boots", "weapon", "ring", "amulet"]:
		if not best.has(s) or best[s] == "": print("FAIL ", s); continue
		n += 1; mark("n%d" % n); arm.wear(best[s]); g.boosts(); main.sound.say("build"); main.panels.refresh(); p.look_at_place(s); p.refresh(); p.doll.flash(s); await wait(0.85)
	await wait(1.6)
func _prestige() -> void:
	main._go("yard"); main.sheet_to(0); await wait(1.2); quiet(); print("RATE ", g.rules.rate(), " ", g.rules.life); mark("go"); await wait(1.6); main.panels.open("rebuild"); await wait(0.9); mark("page")
	for step in 2:
		var p: Array = main.find_children("*", "PrestigePage", true, false); if p.is_empty(): print("FAIL no page"); return
		var b: Button = p[0].foot.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.visible and x.text != "").pop_back() if step == 1 else p[0].foot.find_children("*", "Button", true, false)[0]
		var c: Node = b; while c and not c is ScrollContainer: c = c.get_parent()
		if c: c.ensure_control_visible(b)
		await wait(1.3); print("PRESS ", b.text); if step == 1: mark("tap")
		await tap(mid(b)); await wait(0.5)
	await wait(5.5); if main.pop.visible: main.pop.shut(false)
	main._go("yard"); await wait(0.6); mark("empty"); main.sheet_to(0); await wait(1.0)
	for k in range(0, 20): await _open(k, 0.16)
	await wait(1.4)
## A furious dragon in front of the town: hits, weak spots, three breaths to block, and the chest.
func _siege() -> void:
	var s: Siege = g.feature("siege"); var spot: SiegeSpot = main.siege; s.told = true; s.won = 29; s.charge = 2.0; await wait(0.6); mark("go"); await wait(1.1); await tap(mid(spot)); var st := spot.stage; var b := st.b; mark("roar"); b.force = 3.0; b._blow = 3.4; b._weak = 1.2
	while st.state != "fight": await get_tree().process_frame
	mark("fight"); var i := 0; var blocked := false; while not b.over():
		var ring: Variant = null; for m in b.marks: if m.long - m.left > 0.42: ring = m
		if ring != null and ring.what == "blow" and not blocked: blocked = true; mark("block")
		var at := st.global_position + (st.spot(ring) if ring != null else st.centre + Vector2(sin(i * 2.4) * st.box.x * 0.16, -st.box.y * (0.42 + 0.10 * sin(i * 1.7)))); await tap(at); await wait(0.10); i += 1
		if b.t_() > 9.5: b.hp = minf(b.hp, b.most * 0.03)
	mark("down"); while not st.go.visible: await get_tree().process_frame
	await wait(0.6); mark("chest"); await tap(mid(st.go)); await wait(3.0)
## The golden goblin runs through and loses its sack.
func _goblin() -> void:
	var s: Siege = g.feature("siege"); s.told = true; s.won = 3; s.charge = 0.0; await wait(0.8); mark("go"); s.runner = 0.0; while not is_instance_valid(main.siege.runner): await get_tree().process_frame
	var r: SiegeSpot.Runner = main.siege.runner; await wait(1.6); mark("see"); for i in 5: await tap(mid(r)); await wait(0.42)
	mark("got"); await wait(2.4)
## The old one says goodbye, the child picks a trait and a look, and takes over the town with the statue in it.
func _rebirth() -> void:
	main._go("yard"); main.sheet_to(0); await wait(1.0); quiet(); mark("go"); await wait(1.6); main.panels.open("rebuild"); await wait(0.6)
	var go: Array = main.find_children("Go", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()); if go.is_empty(): print("FAIL no page"); return
	mark("cut"); await tap(mid(go[0])); await wait(0.7); if main.heir == null: print("FAIL no heir"); return
	mark("old"); await wait(2.8); await tap(mid(main.heir.next_)); await wait(0.5); mark("trait"); await wait(1.3); await tap(mid(main.heir.cards[1])); await wait(0.9); await tap(mid(main.heir.next_)); await wait(0.6)
	var m: Start = main.heir.maker; mark("child"); await wait(0.8); await tap(mid(m.littles[2])); await wait(0.9); await tap(mid(m.go)); await wait(1.0); await tap(mid(m.go)); await wait(0.9); await tap(mid(m.go)); await wait(0.7); if main.pop.visible: main.pop.shut(false)
	main._go("yard"); main.sheet_to(0); await wait(0.5); mark("town"); await wait(1.2); for k in range(1, 20): await _open(k, 0.12)
	await wait(2.0)
