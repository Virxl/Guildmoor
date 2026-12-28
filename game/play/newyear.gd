class_name NewYear extends Feature
## Snow in the town over the holidays, fireworks at night around the turn of the year, and one present. Dates and words are in newyear.json. Nothing depends on a server.

static var data: Dictionary = Phone.read("res://play/newyear.json")
static var ui: Dictionary = data.ui
var had := 0                         # the last year whose present you have


func id() -> String: return "newyear"
func reset() -> void: had = 0
func to_dict() -> Dictionary: return {had = had}
func from_dict(d: Dictionary) -> void: reset(); had = int(clampf(Game._n(d, "had", 0.0), 0.0, 1.0e5))


## Whether t lies between two dates, which may be in different years.
static func within(what: String, t: float) -> bool:
	var d := Time.get_datetime_dict_from_unix_time(int(t)); var x: int = d.month * 100 + d.day; var a := int(data[what][0]); var b := int(data[what][1])
	return x >= a or x <= b if a > b else x >= a and x <= b
## The new year this is about: in December it is the one to come.
static func year(t: float) -> int: var d := Time.get_datetime_dict_from_unix_time(int(t)); return d.year + int(d.month > 6)
func ready() -> bool: var t := game.now(); return within("gift", t) and year(t) > had and (not game.road.is_empty() or game.rules.begun_again())
func gold() -> float: return Rules._mul(game.rules.rate(), float(data.hours) * 3600.0)
func take() -> float:
	if not ready(): return 0.0
	had = year(game.now()); var x := gold(); game.rules._credit(x); var f: Fishing = game.feature("fishing"); if f and f.open(): f.bait = f.room()
	return x


func panel(where: String, box: Control, panels: Panels) -> void:
	if where != "newyear": return
	var v := Kit.col(8); box.add_child(v); var sky := Show.new(); sky.custom_minimum_size = Vector2(0, 190 if not Phone.on or Phone.tall_ else 110); v.add_child(sky)
	v.add_child(PageBits.centred(Kit.text(ui.title, 28, Pal.CREAM, "serif"))); v.add_child(PageBits.centred(Kit.text(ui.line, 15, Pal.MUTED))); var h := Kit.amount(ui.gold % Kit.num(gold()), 22, Pal.COIN); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	var f: Fishing = game.feature("fishing"); if f and f.open(): v.add_child(PageBits.centred(Kit.text(ui.bait, 15, Pal.CREAM, "bold")))
	var b := Kit.button(ui.take, "go", 18); b.name = "Present"; b.custom_minimum_size.y = 56; v.add_child(b); b.pressed.connect(func() -> void:
		if take() > 0.0: panels.wants.emit("sound", "cheer"); panels.wants.emit("save", null)
		panels.shut())
class Show extends Control:
	var show_ := Fireworks.new()
	func _init() -> void: clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; add_child(show_); show_.go = true; show_.big = 0.55; show_.next = 0.1; resized.connect(func() -> void: show_.area = Rect2(Vector2(size.x * 0.12, size.y * 0.16), size * Vector2(0.76, 0.46)); show_.floor_ = size.y)
	func _draw() -> void: draw_style_box(Kit.flat(Color("0b1638"), 10), Rect2(Vector2.ZERO, size)); for i in 40: draw_circle(Vector2(size.x * Pal.hash1(i * 2.1), size.y * Pal.hash1(i * 5.3)), 0.8 + 0.7 * Pal.hash1(i * 1.1), Color(1, 1, 1, 0.55))
