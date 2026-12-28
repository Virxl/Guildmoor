class_name PetSpot extends Button
## Opposite the fishing dock, once a pet joins you.
var main: Control
var pic: Pet.Portrait
var back := false

func setup(m: Control) -> void:
	main = m; Hud._bare(self); Kit.give(self); focus_mode = FOCUS_NONE
	name = "PetSpot"; size = Vector2(108, 56); hide(); m.act.add_child(self)
	var label := Kit.text(Pets.ui.tab, 15, Pal.CREAM, "bold")
	label.position = Vector2(59, 17); label.mouse_filter = MOUSE_FILTER_IGNORE; add_child(label)
	pressed.connect(func() -> void: Phone.buzz("tap"); main._toggle("pets"))

func tick() -> void:
	var pets: Pets = main.game.feature("pets")
	visible = main.watching.is_empty() and not pets.have.is_empty()
	if not visible: return
	var k: String = pets.with if pets.with != "" else pets.have.keys()[0]
	if not pic or k != pic.kind:
		if pic: pic.queue_free()
		pic = Pet.Portrait.new(k, Vector2(42, 42)); pic.position = Vector2(9, 7); add_child(pic)
	pic.gild(pets.gold.has(k))
	var trips: Trips = main.game.feature("trips")
	var due := trips.open() and range(trips.out.size()).any(trips.ready)
	if due != back: back = due; queue_redraw()

func _draw() -> void:
	draw_style_box(Kit.over_town(is_hovered(), false), Rect2(Vector2.ZERO, size))
	if back: draw_circle(Vector2(size.x - 7, 7), 5, Pal.EMBER, true, -1, true)
