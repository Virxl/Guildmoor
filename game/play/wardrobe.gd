class_name Wardrobe extends Feature
## What you and the town wear: cloaks, coats for the pets, lights for the town. Only looks, nothing here changes a number.
## Everything is in looks.json. What you have chosen is kept for each character. A look that is not yours (any more) is simply not worn: it comes back when it is yours again.
## The drawing is in world/sewn.gd (cloaks), world/coat.gd (pets) and world/deck.gd (town and chest), the page in ui/look_page.gd.

static var data: Dictionary = Phone.read("res://play/looks.json")
const MANY := "town"                 # here several are on together, and worn() is a bit for each
## What you were made with: how many there are of each, see ui/start.gd.
const BASE := {skin = 7, hair = 7, tint = 8, hat = 5, beard = 3, cloak = 12, flame = 12}
const PAINTS: Array[Color] = [Color("f7efdc"), Color("ffcf5c"), Color("7ec2ff"), Color("94e3a4"), Color("cdb4ff"), Color("ffabc8")]        # 0 is the usual one. All of them can be read on every card and page

var serial := 0                      # goes up with every change of what is worn or can be worn
var on := {}                         # slot: the ids chosen for it
var _worn := {}                      # slot: what is worn of it, as worn() gives it
var _bought := -1; var _reached := -1


func id() -> String: return "wardrobe"
func reset() -> void: on.clear(); _count()
func to_dict() -> Dictionary: return {on = on}
func from_dict(d: Dictionary) -> void:
	on.clear(); var all: Dictionary = d.on if d.get("on") is Dictionary else {}
	for slot: Variant in all:
		if not all[slot] is Array: continue
		for x: Variant in all[slot]: if x is String and look(x).get("slot", "") == slot and (slot == MANY or not on.has(slot)) and x not in on.get(slot, []): on[slot] = on.get(slot, []) + [x]
	_count()


# ---- what there is

static func looks() -> Array: return data.looks
static func look(id_: String) -> Dictionary:
	for l: Dictionary in data.looks: if l.id == id_: return l
	return {}
static func of_slot(slot: String) -> Array: return data.looks.filter(func(l: Dictionary) -> bool: return l.slot == slot)
static func of_product(product: String) -> Array: return data.looks.filter(func(l: Dictionary) -> bool: return l.from == "product:" + product)
static func by_number(slot: String, n: int) -> Dictionary:
	for l: Dictionary in data.looks: if l.slot == slot and int(l.n) == n: return l
	return {}
static func word(k: String) -> String: return data.words[k]
## Where it comes from: ["free"], ["product", id] or ["pass_1", step].
static func source(l: Dictionary) -> PackedStringArray: return str(l.get("from", "")).split(":")
static func from_line(l: Dictionary) -> String:
	var s := source(l)
	match s[0]:
		"product": return word("product") % Store.product(s[1]).get("name", "")
		"pass_1": return word("pass") % int(s[1])
	return ""


# ---- what is yours, and what you wear

func has(id_: String) -> bool:
	var l := look(id_); if l.is_empty(): return false
	var s := source(l)
	match s[0]:
		"free": return true
		"product": return Store.shop().owns(s[1])
		"pass_1": var p := game.feature("pass") as TownPass if game else null; return p != null and p.gives(id_)
	return false
## Whether the page shows it: it is yours, it can be bought here, or the Town pass has it for you.
func shown(l: Dictionary) -> bool:
	if has(l.id): return true
	var s := source(l); if s[0] == "product": return Store.shop().open() and Store.shop().state(s[1]) != "none"
	var p := game.feature("pass") as TownPass; if s[0] != "pass_1" or p == null or not p.open(): return false
	return p.offered() or TownPass.gift(int(s[1])).get("look", "") == l.id


## The number of what is worn in this slot, 0 for nothing. In the town a bit for each.
func worn(slot: String) -> int: check(); return int(_worn.get(slot, 0))
func wears(id_: String) -> bool: check(); return id_ in on.get(look(id_).get("slot", ""), []) and has(id_)
## Put a look on. In the town it is taken off again the second time. "" is plain.
func wear(slot: String, id_: String) -> void:
	if id_ == "": on.erase(slot)
	elif look(id_).get("slot", "") != slot or not has(id_): return
	elif slot != MANY: on[slot] = [id_]
	elif id_ in on.get(slot, []): on[slot] = on[slot].filter(func(x: String) -> bool: return x != id_)
	else: on[slot] = on.get(slot, []) + [id_]
	_count(); if game: game.act()
## Skin, hair and the rest of what you were made with.
func change(key: String, v: int) -> void:
	if not BASE.has(key) or int(game.me[key]) == posmod(v, BASE[key]): return
	game.me[key] = posmod(v, BASE[key]); serial += 1; if key == "tint": (game.feature("family") as Family).dye = true        # whoever dyes grey hair keeps the colour
	game.act()


## Something may have been bought, given back or reached since the last look.
func check() -> void:
	var p := game.feature("pass") as TownPass if game else null; if Store.shop().serial != _bought or (p.serial if p else 0) != _reached: _count()
func passed(_seconds: float, _here: bool) -> void: check()
func _count() -> void:
	var p := game.feature("pass") as TownPass if game else null; _bought = Store.shop().serial; _reached = p.serial if p else 0; _worn = {}
	for slot: String in on: for id_: String in on[slot]: if has(id_): _worn[slot] = int(_worn.get(slot, 0)) | (1 << (int(look(id_).n) - 1)) if slot == MANY else int(look(id_).n)
	serial += 1


# ---- for others: the keys trim, paint and tag in the look of a member. A look comes from another player's game, so nothing in it is taken for granted

func mine() -> Dictionary: return {trim = worn("cloak"), paint = worn("name"), tag = worn("title"), frame = worn("frame")}
static func _of(l: Variant, key: String, most: int) -> int: var v: Variant = l.get(key, 0) if l is Dictionary else 0; return int(v) if (v is int or v is float) and v >= 1 and v <= most else 0
## The colour of somebody's name, `usual` if they have none.
static func paint(l: Variant, usual := Pal.CREAM) -> Color: var n := _of(l, "paint", PAINTS.size() - 1); return PAINTS[n] if n > 0 else usual
## Their title, or "".
static func tag(l: Variant) -> String: var n := _of(l, "tag", 99); return str(by_number("title", n).get("name", "")) if n > 0 else ""


# ---- the screen: ui/look_page.gd and ui/store_page.gd

func panel(where: String, box: Control, panels: Panels) -> void:
	if where == "look": var p := LookPage.new(); box.add_child(p); p.setup(self, panels)
	elif where == "store" and Store.shop().open(): var p := StorePage.new(); box.add_child(p); p.setup(self, panels)
