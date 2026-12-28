class_name AdminPage extends VBoxContainer
## For the owner of the game, from Settings: find an account and give it things from the shop, or take a gift back. Only accounts the server calls admins see the way here, and the server checks each request again.
## Words are in hud.json, "admin".

static var w: Dictionary = Hud.words.admin
var panels: Panels
var field: LineEdit
var says := Kit.wrap("", 14, Pal.MUTED)
var list := Kit.col(8)
var bar: ScrollContainer
var found: Array = []                # what the server has answered: {name, chars, seen, gifts, bought}
var one := {}                        # the account that is open
var busy := false


func setup(p: Panels) -> void:
	panels = p; name = "Admin"; add_theme_constant_override("separation", 10); size_flags_horizontal = SIZE_EXPAND_FILL
	var h := Kit.row(8); add_child(h); field = GuildBits.field(40, w.hint); field.size_flags_horizontal = SIZE_EXPAND_FILL; field.custom_minimum_size.y = 48; field.text_submitted.connect(func(_t: String) -> void: DisplayServer.virtual_keyboard_hide(); field.release_focus(); _find()); h.add_child(field)
	var b := Kit.button(w.find, "soft", 15); b.name = "Find"; b.custom_minimum_size = Vector2(84, 48); b.pressed.connect(func() -> void: field.release_focus(); _find()); h.add_child(b)
	says.visible = false; add_child(says); bar = p._scroll(list, clampf(p.page.y - 170.0, 200.0, 620.0)); add_child(bar); _find()


func _ask(d: Dictionary) -> Dictionary:
	if busy: return {}
	busy = true; _say(Hud.words.account.waits); var r := await Account.one.ask("admin", d); busy = false; if not is_inside_tree(): return {}
	_say("" if r.ok else w.why.get(r.why, Hud.words.account.why.get(r.why, Hud.words.account.why.unknown)), not r.ok); return r if r.ok else {}
func _say(s: String, bad := false) -> void: says.text = s; says.visible = s != ""; says.add_theme_color_override("font_color", GuildBits.BAD if bad else Pal.MUTED)
func _find() -> void:
	var r := await _ask({do = "find", text = field.text}); if r.is_empty(): return
	found = r.list; one = {}; _show(); if found.is_empty(): _say(w.nobody)
func _give(product: String, yes: bool) -> void:
	var r := await _ask({do = "give", name = one.name, product = product, on = yes}); if r.is_empty(): return
	for i in found.size(): if found[i].name == r.list[0].name: found[i] = r.list[0]
	one = r.list[0]; panels.wants.emit("sound", "goal" if yes else "tick"); _show()


func _show() -> void:
	for c in list.get_children(): list.remove_child(c); c.queue_free()
	bar.scroll_vertical = 0
	if one.is_empty():
		for x: Dictionary in found: list.add_child(Row.new(x, func() -> void: one = x; _say(""); _show()))
		return
	var h := Kit.row(8); var v := Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Kit.text(one.name, 20, Pal.CREAM, "serif")); v.add_child(Kit.wrap(_chars(one), 14, Pal.MUTED)); h.add_child(v); list.add_child(h)
	var b := Kit.button(Hud.words.account.back, "quiet", 15); b.name = "Back"; b.custom_minimum_size = Vector2(72, 48); b.pressed.connect(func() -> void: one = {}; _say(""); _show()); h.add_child(b)
	for q: Dictionary in Store.products():
		var gift: bool = q.id in one.gifts; h = Kit.row(8); v = Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; v.add_child(Kit.text(q.name, 16))
		if gift or q.id in one.bought: v.add_child(Kit.text(w.gifted if gift else w.bought, 14, Pal.GOOD))
		h.add_child(v); b = Kit.button(w.take if gift else w.give, "quiet" if gift else "soft", 15); b.name = "Do_" + str(q.id); b.custom_minimum_size = Vector2(104, 48); b.visible = gift or q.id not in one.bought; b.pressed.connect(_give.bind(q.id, not gift)); h.add_child(b); h.custom_minimum_size.y = 48; list.add_child(PageBits.box(h, 14, 6))
static func _chars(x: Dictionary) -> String: return ", ".join(x.chars) if not x.chars.is_empty() else w.no_chars


## An account in the list: its login name, its characters, and how many shop items it has.
class Row extends Button:
	var x := {}
	func _init(of: Dictionary, act: Callable) -> void: x = of; name = "Acc_" + str(x.name); Kit.paint(self, "soft"); custom_minimum_size = Vector2(0, 58); size_flags_horizontal = SIZE_EXPAND_FILL; pressed.connect(act)
	func _draw() -> void:
		var n: int = x.gifts.size() + x.bought.filter(func(p: String) -> bool: return p not in x.gifts).size(); var s: String = "" if n == 0 else AdminPage.w.item if n == 1 else AdminPage.w.items % n; var wide := size.x - 32.0; var r := Kit.sans().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(Kit.sans(true), Vector2(16, 26), Kit.cut(x.name, wide - r - 10.0, 16, true), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.CREAM); draw_string(Kit.sans(), Vector2(16, 46), Kit.cut(AdminPage._chars(x), wide, 14), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED)
		if s != "": draw_string(Kit.sans(), Vector2(size.x - 16.0 - r, 26), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.GOLD_L)
