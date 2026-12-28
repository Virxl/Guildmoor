class_name Family extends Feature
## Your family. With the last rank a life can end: you become a statue in the town and go on as your child, who inherits the town, a share of everything (Rules.legacy) and one trait.
## Here is who came before you, what they did, what runs in the family, and how old you look. The gold is in rules.gd (rebirth), what starts over in Game.rebirth, the pages in ui/family_page.gd and ui/rebirth.gd.

static var data: Dictionary = Phone.read("res://play/family.json")
static var ui: Dictionary = data.ui
const MOST := 1000000000
const COUNTS: Array[String] = ["raids", "fish", "monsters", "floors", "clicks"]
const DRAGON := 11                   # whoever beat this boss gets a golden statue
var line: Array[Dictionary] = []     # who came before you, the oldest first: {name, role, look, gear, gave, days, boss, raids, fish, monsters, floors, clicks}
var traits := {}                     # trait: how often it was passed on
var pool: Array[String] = []         # what the next child can choose from. Rolled once in a life, so closing the game changes nothing
var born := {}                       # what there was of everything when you began
var dye := false                     # you picked a hair colour in old age, so it stays
var serial := 0
var rng := RandomNumberGenerator.new()


func id() -> String: return "family"
func _init() -> void: rng.randomize()
func reset() -> void: line.clear(); traits = {}; pool.clear(); born = {at = 0.0}; dye = false; serial += 1; for k in COUNTS: born[k] = 0
func to_dict() -> Dictionary: return {line = line, traits = traits, pool = pool, born = born, dye = dye}
func from_dict(d: Dictionary) -> void:
	reset(); dye = is_same(d.get("dye"), true)
	if d.get("line") is Array and game.rules.lives > 0: for q: Variant in d.line.slice(-int(data.most_kept)): if q is Dictionary: line.append(_clean(q))
	if d.get("traits") is Dictionary and game.rules.lives > 0:
		var left := game.rules.lives; for t: Dictionary in data.traits: var n := mini(left, GuildState._whole(d.traits.get(t.id), int(t.most))); if n > 0: traits[t.id] = n; left -= n
	if d.get("pool") is Array: for k: Variant in d.pool: if k is String and open_to(k) and k not in pool and pool.size() < int(data.offers): pool.append(k)
	if d.get("born") is Dictionary: born.at = maxf(0.0, Game._n(d.born, "at", 0.0)); for k in COUNTS: born[k] = GuildState._whole(d.born.get(k), MOST)
static func _clean(q: Dictionary) -> Dictionary:
	var look: Dictionary = q.look if q.get("look") is Dictionary else {}; var gear: Dictionary = q.gear if q.get("gear") is Dictionary else {}
	var out := {name = GuildState.clean(str(q.get("name", ""))).left(16), role = GuildState._whole(q.get("role"), 2), look = {}, gear = {}, gave = str(q.get("gave", "")).left(24), days = GuildState._whole(q.get("days"), 100000), boss = int(clampf(Game._n(q, "boss", -1.0), -1.0, 11.0))}
	for x: Array in [["skin", Pal.SKINS.size() - 1], ["hair", 6], ["tint", Pal.HAIRS.size() - 1], ["hat", 4], ["beard", 2], ["cloak", 11], ["flame", 11]]: out.look[x[0]] = GuildState._whole(look.get(x[0]), x[1])
	for k: String in ["weapon", "armor", "helmet", "boots", "amulet", "ring"]: out.gear[k] = GuildState._whole(gear.get(k), 8)
	for k in COUNTS: out[k] = GuildState._whole(q.get(k), MOST)
	return out


# ---- how old you are

## 0 young, 1 grown, 2 going grey, 3 old. It goes by your rank.
func age() -> int: return int(data.ages[clampi(game.rules.rank, 0, data.ages.size() - 1)])
## Hair and beard as they are now. Whoever dyes their hair in old age keeps the colour.
func shown(old := age()) -> Dictionary:
	var m := game.me; var grey := old >= 2 and not dye and int(m.tint) < 6
	return {tint = [0, 0, 6, 7][old] if grey else 7 if old == 3 and not dye else int(m.tint), beard = 2 if old == 3 and int(m.beard) == 1 else int(m.beard), age = old}


# ---- who came before you

## The one who built the town was there before anybody played.
static func founder() -> Dictionary: var f: Dictionary = data.founder; return _clean({name = f.name, role = f.role, look = f.look, gear = f.gear}).merged({founder = true})
func all() -> Array[Dictionary]: var out: Array[Dictionary] = [founder()]; out.append_array(line); return out
func parent() -> Dictionary: return founder() if line.is_empty() else line[-1]
static func golden(q: Dictionary) -> bool: return int(q.boss) >= DRAGON
func _now(k: String) -> int:
	match k:
		"raids": return game.road.size()
		"fish": return (game.feature("fishing") as Fishing).caught
		"monsters": return (game.feature("siege") as Siege).won
		"floors": return int(game.feature("depths").sum.floors)
	return game.clicks
## You as you would be remembered today.
func self_now() -> Dictionary:
	var m := game.me; var out := {name = str(m.name) if str(m.name) != "" else "You", role = clampi(int(m.role), 0, 2), look = {}, gear = {}, gave = "", days = maxi(1, ceili((game.now() - maxf(game.started, float(born.at))) / 86400.0)), boss = -1}
	for k: String in ["skin", "hair", "hat", "cloak", "flame"]: out.look[k] = int(m[k])
	var s := shown(3); out.look.tint = s.tint; out.look.beard = s.beard; var g := (game.feature("armory") as Armory).gear(); for k: String in ["weapon", "armor", "helmet", "boots", "amulet", "ring"]: out.gear[k] = int(g.get(k, 0))
	for k in COUNTS: out[k] = maxi(0, _now(k) - int(born[k]))
	for e: Dictionary in game.road.slice(mini(int(born.raids), game.road.size())): out.boss = maxi(out.boss, mini(DRAGON, int(e.n)))
	return out
## What somebody did, the best first.
static func deeds(q: Dictionary, weeks: Array) -> Array[String]:
	var out: Array[String] = []; if q.get("founder", false): out.append(ui.founder); return out
	if int(q.boss) >= 0: out.append(ui.boss % weeks[mini(int(q.boss), weeks.size() - 1)].tower)
	for k in COUNTS: if int(q[k]) > 0: out.append(_many(k, int(q[k])))
	if out.is_empty(): out.append(ui.none)
	return out
static func _many(k: String, n: int) -> String: return ui[k][0 if n == 1 else 1] % Goals.count(n)
## One line for the foot of the statue. Whoever fished more than they raided is remembered for the fish.
static func deed(q: Dictionary, weeks: Array) -> String:
	if not q.get("founder", false) and int(q.boss) < 5 and int(q.fish) >= 100: return _many("fish", int(q.fish))
	return deeds(q, weeks)[0]
static func nth(n: int) -> String: return "%d%s" % [n, "th" if n % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]


# ---- traits

static func trait_(k: String) -> Dictionary:
	for t: Dictionary in data.traits: if t.id == k: return t
	return {}
func level(k: String) -> int: return int(traits.get(k, 0))
func open_to(k: String) -> bool: var t := trait_(k); return not t.is_empty() and (level(k) < int(t.most) or k == "money")        # somebody always has something to pass on
func worth(k: String) -> float: return float(trait_(k).step) * level(k)
func taught() -> int: return int(worth("taught"))
static func says(k: String, n: int) -> String: var t := trait_(k); return t.says % roundi(float(t.step) * n * (1.0 if t.get("whole", false) else 100.0))
## Three to choose from. Money is always left, however long the family gets.
func offers() -> Array[String]:
	pool = pool.filter(open_to); var rest: Array = data.traits.map(func(t: Dictionary) -> String: return t.id).filter(func(k: String) -> bool: return open_to(k) and k not in pool)
	while pool.size() < int(data.offers) and not rest.is_empty(): pool.append(rest.pop_at(rng.randi() % rest.size()))
	return pool
## You are remembered, and the trait goes to the child. Only Game.rebirth calls this.
func pass_on(k: String) -> void:
	var q := self_now(); q.gave = k; line.append(q); if line.size() > int(data.most_kept): line.pop_front()
	traits[k] = mini(level(k) + 1, int(trait_(k).most)); pool.clear(); dye = false; born.at = game.now(); for c in COUNTS: born[c] = _now(c)
	serial += 1
## Who the child looks like, before you change anything.
func child() -> Dictionary:
	var m := game.me; var names: Array = game.first.names.given.filter(func(n: String) -> bool: return n != m.name and not line.slice(-6).any(func(q: Dictionary) -> bool: return q.name == n))
	return {name = names[rng.randi() % names.size()], company = m.company, role = m.role, skin = m.skin, hair = rng.randi_range(1, 6), tint = m.tint if int(m.tint) < 6 or rng.randf() < 0.5 else rng.randi_range(0, 5), hat = m.hat, beard = 0, cloak = rng.randi_range(0, 11), flame = m.flame}


func rate_factor(_k: int) -> float: return 1.0 + worth("money")
func price_factor(_k: int) -> float: return 1.0 - worth("haggle")
func shift_factor() -> float: return 1.0 + worth("quests")
func click_factor() -> float: return 1.0 + worth("taps")
func material_factor() -> float: return 1.0 + worth("mats")
func training_factor() -> float: return 1.0 - worth("train")


func panel(where: String, box: Control, panels: Panels) -> void:
	if where == "family": var p := FamilyPage.new(); box.add_child(p); p.setup(self, panels)
