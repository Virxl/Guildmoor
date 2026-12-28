class_name SiegeSpot extends Button
## In the town: the red sign that a monster is here, and the golden goblin that runs through now and then. Fights begin here.
var main: Control; var s: Siege; var line := ""; var stage: SiegeStage; var runner: Runner; var stop := 1


func setup(m: Control) -> void:
	main = m; s = m.game.feature("siege"); Hud._bare(self); Kit.give(self); focus_mode = FOCUS_NONE; name = "SiegeSpot"; visible = false; m.act.add_child(self); pressed.connect(begin)


func on() -> bool: return is_instance_valid(stage) and not stage.is_queued_for_deletion()
## Four times a second.
func tick() -> void:
	var calm: bool = main.front == null and main.inside and main.watching.is_empty() and main.opener == "yard" and not on()
	if s.open() and not s.told and calm: s.told = true; main.note("e:sword", Siege.ui.opened, Siege.ui.opened_line, "", 7.0, "siege")
	visible = s.ready() and main.watching.is_empty() and main.arrived
	if visible:
		var x: String = Siege.ui.sign % Siege.title(s.wave()); if x != line: line = x; size = Vector2(minf(main.free_rect().size.x - 16.0, 74.0 + Kit.sans(true).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x), 50); queue_redraw()
	if calm and s.due() and not main.pop.visible and not main.visits.offer.visible and main.sheet_h < main.stop_tall(1) + 40.0: s.ran(); runner = Runner.new(); main.act.add_child(runner); runner.setup(main, s)
func _draw() -> void:
	draw_style_box(Kit.plate("go", "hover" if is_hovered() else "normal"), Rect2(Vector2.ZERO, size)); Kit.emblem(self, "sword", Vector2(26, size.y / 2), 0.9, Pal.ON); draw_string(Kit.sans(true), Vector2(48, 31), Kit.cut(line, size.x - 74, 16, true), HORIZONTAL_ALIGNMENT_LEFT, size.x - 74, 16, Pal.ON)
	var tip := Vector2(size.x - 14, size.y / 2); draw_polyline(PackedVector2Array([tip + Vector2(-5, -6), tip, tip + Vector2(-5, 6)]), Pal.ON, 2.0, true)


func begin() -> void:
	if on() or not main.watching.is_empty(): return
	var b := s.begin(); if b == null: return
	main.game.touch(); if is_instance_valid(runner): runner.queue_free()
	if main.opener != "yard": main._go("yard")
	stop = main.stop; if Phone.tall_: main.sheet_to(0)
	stage = SiegeStage.new(); main.hud.add_child(stage); main.hud.move_child(stage, main.act.get_index() + 1); place(); stage.setup(main, b); stage.closed.connect(_done); main.act.visible = false; main.vista.square.visible = false; stage._fit()
func _done() -> void:
	main.act.visible = true; main.vista.square.visible = true; if Phone.tall_: main.sheet_to(stop)
	tick(); main.view.render_target_update_mode = SubViewport.UPDATE_ONCE
## Its place is the free part of the town, which grows while the upgrades go down.
func place() -> void:
	if not on(): return
	var f: Rect2 = main.free_rect(); if Phone.tall_: f = Rect2(0, main.TOP, main.W, main.side.position.y - main.TOP) if main.side.visible else f
	if stage.position != f.position or stage.size != f.size: stage.position = f.position; stage.size = f.size


## The golden goblin. It runs along the first street with its sack, and every tap shakes coins out of it.
class Runner extends Button:
	var main: Control; var s: Siege; var beast: Monster; var t := 0.0; var hits := 0; var hop := 0.0; var done := 0.0
	func setup(m: Control, of: Siege) -> void:
		main = m; s = of; Hud._bare(self); focus_mode = FOCUS_NONE; name = "GoldenGoblin"; size = Vector2(84, 84); beast = Monster.new().make("goblin", false); beast.rig.material = Pet.gilt(); beast.moves = main.game.settings.motion; beast.scale = Vector2.ONE * 0.62; beast.position = Vector2(42, 80); add_child(beast)
		var bag := Pal.glow(Vector2(0, -34), 60, Color("ffd45c"), 0.55); beast.add_child(bag); beast.move_child(bag, 0); pressed.connect(_hit); main.sound.say("find"); _move()
	func _process(d: float) -> void:
		if main.opener != "yard" or main.pop.visible: return
		if done > 0.0:
			done -= d; modulate.a = clampf(done / 0.5, 0.0, 1.0); beast.step(d); if done <= 0.0: queue_free()
			return
		t += d / float(Siege.num.runner_seconds); hop = maxf(0.0, hop - d * 4.0); beast.step(d); _move(); if t >= 1.0: queue_free()
	func _move() -> void:
		var y: float = main._to_ui(Vector2(300, 512)).y; position = Vector2(lerpf(main.W + 10.0, -size.x - 10.0, t), y - 80.0 - absf(sin(t * 60.0)) * 12.0 - 26.0 * hop); beast.rotation = 0.10 * sin(t * 60.0)
	func _hit() -> void:
		if done > 0.0: return
		main.game.touch(); hits += 1; hop = 1.0; var at := global_position + size / 2; var to: Vector2 = main.purse.get_global_rect().position + Vector2(22, 30); var x := s.poke(); main.sound.say("coin"); Phone.buzz("tap"); beast.power = 0.7; beast.do("hurt")
		if hits >= int(Siege.num.runner_hits): x = s.catch_(); done = 1.5; beast.do("fall"); main.sound.say("bag"); Phone.buzz("good"); main.note("bags", Siege.ui.runner, "+" + Kit.cash(x), "", 5.0); main._save()
		main._amount(x, hits >= int(Siege.num.runner_hits), at); if main.game.settings.motion: main.coins.fly(at, to, 14 if hits >= int(Siege.num.runner_hits) else 3)
