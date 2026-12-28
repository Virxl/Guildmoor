class_name StatueSpot extends Button
## The statue of whoever had the town before you, beside the chest. A tap on it opens the page of your family. The statue stands in the world (world/deck.gd), here is only what can be tapped.
var main: Control

func setup(m: Control) -> void:
	main = m; focus_mode = FOCUS_NONE; name = "StatueSpot"; size = Vector2(56, 72); hide(); for s in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	m.act.add_child(self); pressed.connect(func() -> void: Phone.buzz("tap"); main.sound.say("page"); main.panels.open("family"))
func tick() -> void:
	var s := Deck.kin(main.world); if s: s.visible = not main.world.playing
	var was := visible; visible = main.watching.is_empty() and s != null; if visible and not was: place()
func place() -> void:
	var s := Deck.kin(main.world); if s == null: return
	var foot: Vector2 = main._to_ui(s.position); var top: Vector2 = main._to_ui(s.position - Vector2(0, 50.0 * s.scale.y)); var h := maxf(48.0, foot.y - top.y); size = Vector2(maxf(48.0, h * 0.72), h); position = (foot - Vector2(size.x / 2, h)).round()
	if main.pet_spot and main.pet_spot.visible: size.y = minf(size.y, main.pet_spot.position.y - 2.0 - position.y)        # the button below it keeps its place
