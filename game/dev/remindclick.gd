extends "res://dev/guildclick.gd"
## The reminders with real clicks: remindclick.tscn -- --offscreen --save=user://remindclick.json --phone --window=720x1520 --dpi=320. Writes user://remind_*.png
func snap(k: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://remind_%s.png" % k)
func hall() -> GuildHall: return null
func asks_() -> Control: var l: Array = main.pop.find_children("Remind", "PanelContainer", true, false); return l[0] if not l.is_empty() else null
func press_(k: String) -> void: await click(mid(main.pop.find_children(k, "Button", true, false)[0])); await wait(0.4)
func away(h := 9.0) -> void: main.pop.shut(); await wait(0.3); main.panels.open("away", {hours = h, supplies = 1.0e6}); await wait(1.6)
func choose(opt: String) -> void:
	for l: Label in main.panels.find_children("*", "Label", true, false): if l.text == Reminders.words.name: for b: Button in l.get_parent().find_children("*", "Button", true, false): if b.text == opt: await click(mid(b)); await wait(0.4); return
	ok(false, "the switch " + opt)
func _ready() -> void:
	for f in ["user://remindclick.json", "user://remindclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var sys: Object = load("res://dev/fake_reminders.gd").new(); Reminders.sys = sys
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8)
	g = main.game; g.made = true; g.me.name = "Rowan"; g.met.append("grown"); g.feature("events").next = 1e9; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.boosts(); await wait(0.6)
	g.rules.charges = 3.0; await away(); ok(asks_() != null and asks_().is_visible_in_tree() and sys.asked == 0, "coming back it asks, and the phone does not yet"); await snap("ask")
	var last: Control = main.pop.find_children("Return", "Button", true, false)[0]; ok(last.get_global_rect().end.y <= main.get_viewport_rect().size.y and asks_().get_global_rect().end.y <= last.get_global_rect().position.y, "all of it is on the screen")
	sys.says = false; await press_("Remind_yes"); ok(sys.asked == 1 and not g.settings.remind and (asks_() == null or not asks_().visible), "the phone says no: it is off, and does not ask again"); await away(); ok(asks_() == null, "really not")
	g.settings.remind_asked = 0; await away(); await press_("Remind_no"); ok(sys.asked == 1 and not g.settings.remind and not asks_().visible, "no is no"); await away(); ok(asks_() == null, "and stays no"); main.pop.shut(); await wait(0.4)
	main._go("settings"); await wait(0.6); await snap("settings"); await choose("On"); ok(sys.asked == 2 and not g.settings.remind and main.panels.kind == "settings", "the phone still says no: the switch goes back")
	sys.says = true; await choose("On"); ok(sys.asked == 3 and g.settings.remind, "on"); await snap("on")
	main.notification(NOTIFICATION_APPLICATION_PAUSED); ok(sys.planned.size() >= 1, "leaving plans it: " + str(sys.planned)); main.notification(NOTIFICATION_APPLICATION_RESUMED); ok(sys.planned.is_empty() and g.settings.remind, "coming back clears it")
	sys.ok = false; main.notification(NOTIFICATION_APPLICATION_PAUSED); main.notification(NOTIFICATION_APPLICATION_RESUMED); await wait(0.3); ok(not g.settings.remind, "switched off in the phone's settings: off here too")
	sys.ok = true; await choose("On"); await choose("Off"); ok(not g.settings.remind, "off again"); main.notification(NOTIFICATION_APPLICATION_PAUSED); ok(sys.planned.is_empty(), "and nothing is planned"); main.notification(NOTIFICATION_APPLICATION_RESUMED)
	Reminders.sys = null; main._go("yard"); await wait(0.3); main._go("settings"); await wait(0.5); ok(not main.panels.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Reminders.words.name), "without the phone's side there is no switch")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
