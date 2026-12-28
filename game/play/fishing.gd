class_name Fishing extends Feature
## Fishing: throw the line out, pull when the float goes under, then hold to reel in and let go before the line breaks. It opens with the Fishing dock and stays open.
## Every different fish gives a little lasting income, and the heaviest of each is remembered. All numbers and words are in fishing.json, the page is ui/fish_page.gd.

static var data: Dictionary = Phone.read("res://play/fishing.json")
static var num: Dictionary = data.numbers
static var ui: Dictionary = data.ui
static var waters: Array = data.waters
static var all: Array = data.fish
const MOST := 1000000

var bait := 10.0
var have := {}                       # fish: [how many, the heaviest in kg]
var xp := 0.0
var caught := 0                      # fish that were landed, without the boots
var water := 0                       # where you fish
var dry := {}                        # water: catches since its rare fish
var told := false                    # the town has said that you can fish
var serial := 0                      # goes up with every catch
var rng := RandomNumberGenerator.new()


func id() -> String: return "fishing"
func _init() -> void: rng.randomize()
func reset() -> void: have.clear(); xp = 0.0; caught = 0; water = 0; dry.clear(); told = false; serial += 1; bait = room()
func to_dict() -> Dictionary: return {bait = bait, have = have, xp = xp, caught = caught, water = water, dry = dry, told = told}
func from_dict(d: Dictionary) -> void:
	reset(); told = is_same(d.get("told"), true); xp = clampf(Game._n(d, "xp", 0.0), 0.0, 1.0e6); caught = int(clampf(Game._n(d, "caught", 0.0), 0.0, MOST)); bait = clampf(Game._n(d, "bait", room()), 0.0, room())
	if d.get("have") is Dictionary: for f: Dictionary in all: var q: Variant = d.have.get(f.id); if q is Array and q.size() == 2: have[f.id] = [int(clampf(Raid._num(q[0]), 1.0, MOST)), clampf(Raid._num(q[1]), f.kg[0], f.kg[1])]
	if d.get("dry") is Dictionary: for w: Dictionary in waters: if d.dry.has(w.id): dry[w.id] = int(clampf(Game._n(d.dry, w.id, 0.0), 0.0, num.sure))
	water = int(clampf(Game._n(d, "water", 0.0), 0.0, waters.size() - 1)); if not reached(water): water = 0


static func by_id(k: String) -> Dictionary:
	for f: Dictionary in all: if f.id == k: return f
	return {}
static func of(w: int) -> Array: return all.filter(func(f: Dictionary) -> bool: return f.water == waters[w].id)
func open() -> bool: return caught > 0 or maxi(game.rules.best, game.yard_high) >= int(num.business)


# ---- bait and level

func level() -> int:
	var n := 1; while n < int(num.levels) and xp >= start_of(n + 1): n += 1
	return n
static func start_of(n: int) -> float: return float(num.step) * n * (n - 1)
## How far it is to the next level, from 0 to 1.
func share() -> float: var n := level(); return 1.0 if n >= int(num.levels) else (xp - start_of(n)) / (start_of(n + 1) - start_of(n))
func room(n := level()) -> int: return int(num.least) + n / int(num.more) + _patient()
func _patient() -> int: var f := game.feature("family") as Family if game else null; return int(f.worth("patient")) if f else 0
func full() -> bool: return bait >= room()
## Seconds until there is one more.
func next() -> float: return 0.0 if full() else (1.0 - fmod(bait, 1.0)) * float(num.bait_seconds)
func reached(w: int) -> bool: return level() >= int(waters[w].level)
func go(w: int) -> bool:
	if w < 0 or w >= waters.size() or not reached(w): return false
	water = w; return true
func passed(seconds: float, _here: bool) -> void: if open(): bait = minf(room(), bait + seconds / float(num.bait_seconds))


# ---- what bites

## {fish, kg, u}: u says how large it is for its kind, from 0 to 1. An old boot is {fish = {}}.
func pick() -> Dictionary:
	if caught > 0 and rng.randf() < float(num.boot): return {fish = {}, kg = 0.0, u = 0.0}
	var here := of(water); var f: Dictionary = here[0]; var due := int(dry.get(waters[water].id, 0)) + 1 >= int(num.sure); var sum := 0.0; for x: Dictionary in here: sum += float(num.chance[int(x.rare)])
	var at := rng.randf() * sum
	for x: Dictionary in here: at -= float(num.chance[int(x.rare)]); f = x; if at < 0.0: break
	if due: f = here.filter(func(x: Dictionary) -> bool: return int(x.rare) == 2)[0]; dry[waters[water].id] = int(num.sure) - 8     # whoever loses it gets other fish first, and then another try
	var u := pow(rng.randf(), 2.0); return {fish = f, kg = snappedf(lerpf(f.kg[0], f.kg[1], u), 0.01), u = u}
## One pull on the line, for as long as it takes. Nil without bait.
func cast() -> Pull: return Pull.new(self) if open() and bait >= 1.0 else null
## How hard it pulls. A better angler feels it less.
func strength(c: Dictionary) -> float:
	if c.fish.is_empty(): return 0.3
	return (0.30 + 0.18 * int(c.fish.rare) + float(waters[water].pull) + 0.10 * float(c.u)) * (1.0 - 0.012 * (level() - 1))


## It is out of the water. Says what came of it.
func land(c: Dictionary) -> Dictionary:
	serial += 1
	if c.fish.is_empty(): bait = minf(room(), bait + int(num.boot_bait)); return {boot = true, fish = {}, kg = 0.0, gold = 0.0, new = false, best = false, up = 0}
	caught = mini(MOST, caught + 1); var f: Dictionary = c.fish; var was := level(); var had: Array = have.get(f.id, [0, 0.0]); var new_: bool = had[0] == 0; var best: bool = not new_ and c.kg > had[1]
	have[f.id] = [mini(MOST, had[0] + 1), maxf(had[1], c.kg)]; dry[waters[water].id] = 0 if int(f.rare) == 2 else mini(int(num.sure), int(dry.get(waters[water].id, 0)) + 1)
	var x := Rules._mul(game.rules.rate(), pays(f, c.u) * 60.0); game.rules._credit(x); xp += float(num.xp[int(f.rare)]); if new_: game.boosts()
	return {boot = false, fish = f, kg = c.kg, gold = x, new = new_, best = best, up = level() if level() > was else 0}
## Minutes of income.
static func pays(f: Dictionary, u: float) -> float:
	var w: Dictionary = waters.filter(func(x: Dictionary) -> bool: return x.id == f.water)[0]; return float(num.minutes[int(f.rare)]) * float(w.times) * (0.7 + 0.8 * u)
func gain() -> int: return have.size() * int(num.gain)
func rate_factor(_k: int) -> float: return 1.0 + gain() / 100.0
static func weight(kg: float) -> String: return "%d g" % roundi(kg * 1000.0) if kg < 1.0 else "%.1f kg" % kg if kg < 100.0 else "%d kg" % roundi(kg)


## The line in the water, from the throw to the end. The page calls step many times a second and pull when a finger comes down.
class Pull extends RefCounted:
	const BITE := 1.15                   # so long the float stays under
	const LONG := 60.0                   # and nobody fights for longer than this
	var f: Fishing; var catch_ := {}; var state := "wait"        # wait, bite, fight, and at the end: caught, snap, away, early
	var left := 0.0; var gap := 1.0      # how far the fish still is, 0 is at the dock
	var strain := 0.0                    # on the line, it breaks at 1
	var runs := false; var turn := 0.0; var hard := 0.4; var fought := 0.0; var missed := 0
	func _init(of_: Fishing) -> void: f = of_; left = f.rng.randf_range(1.2, 3.6)
	func over() -> bool: return state in ["caught", "snap", "away", "early"]
	func pull() -> void:
		if state == "wait": state = "early"
		elif state == "bite": f.bait -= 1.0; catch_ = f.pick(); hard = f.strength(catch_); state = "fight"; turn = 0.9
	func step(d: float, held: bool) -> void:
		left -= d
		match state:
			"wait": if left <= 0.0: state = "bite"; left = BITE
			"bite": if left <= 0.0: state = "wait"; missed += 1; left = f.rng.randf_range(1.4, 3.4)
			"fight":
				fought += d; turn -= d; if turn <= 0.0: runs = not runs; turn = f.rng.randf_range(0.6, 1.1) if runs else f.rng.randf_range(1.0, 1.9); if runs: turn *= 0.7 + 0.5 * hard
				if held: strain += d * hard * (1.05 if runs else 0.16); gap -= d * (0.06 if runs else 0.30 - 0.10 * hard)
				else: strain = maxf(0.0, strain - d * 0.75); gap = minf(1.0, gap + d * hard * (0.10 if runs else 0.03))
				if gap <= 0.0: state = "caught"
				elif strain >= 1.0: state = "snap"
				elif fought > LONG: state = "away"


# ---- the screen

func panel(where: String, box: Control, panels: Panels) -> void:
	if where == "fish" and open(): var p := FishPage.new(); box.add_child(p); p.setup(self, panels)
