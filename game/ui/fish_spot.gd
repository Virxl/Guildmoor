class_name FishSpot extends Button
## In the town, at the water beside the chest: how much bait you have, and the way to the fishing.
const TALL := 56.0
var main: Control; var f: Fishing; var n := -1; var lit := false; var pic: FishArt; var label := Kit.text("", 14, Pal.MUTED); var wide := 118.0


func setup(m: Control) -> void:
	main = m; f = m.game.feature("fishing"); Hud._bare(self); focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND; visible = false; name = "FishSpot"; size = Vector2(wide, TALL); Kit.give(self); m.act.add_child(self)
	pic = FishArt.new(Fishing.by_id("salmon"), Vector2(40, 30)); pic.position = Vector2(8, 13); add_child(pic); var v := Kit.col(-3); v.mouse_filter = MOUSE_FILTER_IGNORE; v.position = Vector2(56, 8); v.add_child(Kit.text(Fishing.ui.town, 15, Pal.CREAM, "bold")); v.add_child(label); add_child(v); for c: Control in v.get_children(): c.mouse_filter = MOUSE_FILTER_IGNORE
	pressed.connect(func() -> void: if main.watching.is_empty(): main.game.touch(); main.toasts.visited("fish"); Phone.buzz("tap"); main.sound.say("page"); main.panels.open("fish"))


## Four times a second.
func tick() -> void:
	visible = f.open() and main.watching.is_empty(); if not visible: return
	if not f.told and main.front == null and main.inside: f.told = true; main.note("fish", Fishing.ui.opened, Fishing.ui.opened_line, "fish", 6.0, "fish")
	var b := int(f.bait); if b != n or lit != f.full(): n = b; lit = f.full(); label.text = "%d/%d" % [n, f.room()]; label.add_theme_color_override("font_color", Pal.EMBER if lit else Pal.MUTED); queue_redraw()
func _draw() -> void: draw_style_box(Kit.over_town(is_hovered(), lit), Rect2(Vector2.ZERO, size))
