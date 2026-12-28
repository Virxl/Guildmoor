class_name Siege extends Feature
## Monsters attack the town. One comes every so often, up to two wait for you, and nothing is lost if you leave them alone. You fight on the town itself, by tapping: see Battle below and ui/siege_stage.gd.
## Each one you beat makes the next a little stronger and your taps on the chest pay a little more. It leaves a treasure chest behind.
## Now and then a golden goblin runs through the town as well. All numbers and words are in siege.json.

static var data: Dictionary = Phone.read("res://play/siege.json")
static var num: Dictionary = data.numbers
static var ui: Dictionary = data.ui
const MOST := 1000000

var charge := 1.0                    # attacks that wait for you
var won := 0                         # attacks beaten: the next one is won + 1
var beaten := {}                     # monster: how often
var caught := 0                      # golden goblins
var told := false                    # the town has said that monsters come now
var runner := 0.0                    # seconds of play until the next golden goblin
var serial := 0
var rng := RandomNumberGenerator.new()


func id() -> String: return "siege"
func _init() -> void: rng.randomize()
func reset() -> void: charge = 1.0; won = 0; beaten = {}; caught = 0; told = false; runner = num.runner_first; serial += 1
func to_dict() -> Dictionary: return {charge = charge, won = won, beaten = beaten, caught = caught, told = told, runner = runner}
func from_dict(d: Dictionary) -> void:
	reset(); told = is_same(d.get("told"), true); charge = clampf(Game._n(d, "charge", 1.0), 0.0, num.most); won = int(clampf(Game._n(d, "won", 0.0), 0.0, MOST)); caught = int(clampf(Game._n(d, "caught", 0.0), 0.0, MOST)); runner = clampf(Game._n(d, "runner", num.runner_first), 0.0, num.runner_gap + num.runner_spread)
	if d.get("beaten") is Dictionary: for k: String in data.order: if d.beaten.has(k): var n := int(clampf(Game._n(d.beaten, k, 0.0), 0.0, MOST)); if n > 0: beaten[k] = n


func open() -> bool: return won > 0 or maxi(game.rules.best, game.yard_high) >= int(num.business)
func ready() -> bool: return open() and charge >= 1.0 and game.rules.rate() > 0.0
func passed(seconds: float, here: bool) -> void:
	if not open(): return
	charge = minf(num.most, charge + seconds / float(num.refill)); if here and seconds < 60.0: runner = maxf(0.0, runner - seconds)


# ---- who comes

func wave() -> int: return won + 1
static func kind_of(n: int) -> String: return data.order[(n - 1) % data.order.size()]
## Every fifth is a large one, and it has better treasure.
static func big(n: int) -> bool: return n % int(num.boss_every) == 0
static func title(n: int) -> String: var s: String = data.monsters[kind_of(n)].name; return data.furious % s.to_lower() if big(n) else s
static func who(k: String) -> String: return "Golden goblin" if k == "runner" else data.monsters[k].name
static func hp_of(n: int) -> float: return float(num.hp) * pow(num.grow, mini(n, int(num.waves)) - 1) * (float(num.boss_hp) if big(n) else 1.0)
## What one tap does: more with everything you have made and every animal you have found.
func power() -> float: return (1.0 + (game.feature("family") as Family).worth("hunter")) * _power()
func _power() -> float: return 1.0 + float(num.per_item) * (game.feature("armory") as Armory).own.size() + float(num.per_pet) * (game.feature("pets") as Pets).have.size() + float(num.per_rank) * mini(20, game.best_rank())
func begin() -> Battle: return Battle.new(self, wave()) if ready() else null


# ---- what it is worth

func gain() -> int: return mini(won, int(num.waves))
func click_factor() -> float: return 1.0 + gain() / 100.0
## It is over. A fight you lose costs nothing: the same monster comes back when the next one is due, or right away if two were waiting.
func finish(b: Battle) -> Dictionary:
	if b.paid or not b.over(): return {}
	b.paid = true; charge = maxf(0.0, charge - 1.0); serial += 1; if not b.won(): return {won = false}
	won = mini(MOST, won + 1); var first: bool = not beaten.has(b.kind); beaten[b.kind] = mini(MOST, int(beaten.get(b.kind, 0)) + 1)
	var c := _chest(b); var q: Dictionary = data.chests[c]; var gold := Rules._mul(game.rules.rate(), float(q.minutes) * 60.0); game.rules._credit(gold)
	var arm: Armory = game.feature("armory"); var from := arm.common(); var mats := {}
	if not from.is_empty(): mats[from[0]] = int(q.mats)
	if int(q.gems) > 0 and arm.count("gem") + int(q.gems) <= Armory.MOST: mats.gem = int(q.gems)
	for m: String in mats: arm.give(m, mats[m])
	(game.feature("collection") as Collection).look(); return {won = true, chest = c, gold = gold, mats = mats, trophy = data.monsters[b.kind].trophy if first else "", clean = b.hurt == 0}
## Large ones bring gold or better, and a fight without a scratch one step more.
func _chest(b: Battle) -> int:
	var sum := 0.0; for q: Dictionary in data.chests: sum += float(q.weight)
	var at := rng.randf() * sum; var c := 0; while c < data.chests.size() - 1 and at >= float(data.chests[c].weight): at -= float(data.chests[c].weight); c += 1
	if big(b.n): c = maxi(c, 2)
	return mini(data.chests.size() - 1, c + int(b.hurt == 0 and c < 2))


# ---- the golden goblin

func due() -> bool: return open() and won > 0 and runner <= 0.0 and game.rules.rate() > 0.0
func ran() -> void: runner = float(num.runner_gap) + rng.randf_range(-1.0, 1.0) * float(num.runner_spread)
func poke() -> float: var x := Rules._mul(game.rules.rate(), num.runner_hit_pay); game.rules._credit(x); return x
func catch_() -> float: caught = mini(MOST, caught + 1); serial += 1; var x := Rules._mul(game.rules.rate(), num.runner_pay); game.rules._credit(x); (game.feature("collection") as Collection).look(); return x


## One fight, without a picture. The screen calls step many times a second and tap for every finger. Places are measured in the monster: x from -0.5 to 0.5, y from 0 at its feet to 1.
class Battle extends RefCounted:
	const REACH := 0.30                  # so far from the middle of the serpent you still hit it
	var n := 1; var kind := ""; var hp := 1.0; var most := 1.0; var left := 30.0; var long := 30.0; var force := 1.0; var spec := {}; var rng: RandomNumberGenerator
	var marks: Array[Dictionary] = []    # {what = weak, blow or web, at, left, long, hits}
	var hurt := 0; var stun := 0.0; var idle := 0.0; var shield := 0.0; var side := 0.0; var to := 0.0
	var paid := false; var hits := 0
	var _tap := -1.0; var _t := 0.0; var _weak := 1.0; var _blow := 0.0; var _row := 0; var _web := 2.4; var _shift := 2.5; var _raised := 0
	func _init(s: Siege, wave_: int) -> void:
		n = wave_; kind = Siege.kind_of(n); spec = Siege.data.monsters[kind]; most = Siege.hp_of(n); hp = most; long = Siege.num.boss_seconds if Siege.big(n) else Siege.num.seconds; left = long; force = s.power(); rng = s.rng; _blow = rng.randf_range(spec.blow[0], spec.blow[1]) * 0.7
	func t_() -> float: return _t          # how long it has gone on
	func won() -> bool: return hp <= 0.0
	func over() -> bool: return won() or left <= 0.0
	func has(what: String) -> bool: return marks.any(func(m: Dictionary) -> bool: return m.what == what)

	## Time goes on. Says what happened: weak and blow (a ring appears), web, hit (it struck you), raise (its shield), dodge.
	func step(d: float) -> Array[String]:
		var out: Array[String] = []; if over(): return out
		_t += d; left = maxf(0.0, left - d); stun = maxf(0.0, stun - d); idle += d; shield = maxf(0.0, shield - d); side = move_toward(side, to, d * 1.6)
		for m in marks.duplicate():
			m.left -= d; if m.left > 0.0: continue
			marks.erase(m); if m.what == "blow": hurt += 1; stun = Siege.num.stun; out.append("hit")
		_weak -= d; if _weak <= 0.0 and not has("weak"): _put("weak", Vector2(rng.randf_range(-0.30, 0.30), rng.randf_range(0.30, 0.80)), 1.7); _weak = rng.randf_range(0.7, 1.2) if shield > 0.0 else rng.randf_range(2.2, 3.2); out.append("weak")
		_blow -= d
		if _blow <= 0.0:
			_put("blow", Vector2(rng.randf_range(-0.42, 0.42), rng.randf_range(0.25, 0.85)), spec.warn); out.append("blow"); _row += 1
			if kind == "dragon" and _row < 3: _blow = 0.55
			else: _row = 0; _blow = rng.randf_range(spec.blow[0], spec.blow[1])
		match kind:
			"spider":
				_web -= d
				if _web <= 0.0:
					_web = 7.0; out.append("web")
					for x: float in [-0.24, 0.24]: _put("web", Vector2(x + rng.randf_range(-0.08, 0.08), rng.randf_range(0.35, 0.75)), 6.0, 3)
			"serpent": _shift -= d; if _shift <= 0.0: _shift = rng.randf_range(2.2, 3.4); to = [-0.42, 0.0, 0.42].filter(func(x: float) -> bool: return x != to)[rng.randi() % 2]; out.append("dodge")
			"troll": if idle > 1.0: hp = minf(most, hp + most * 0.05 * d)
			"skeleton": if _raised < 2 and hp < most * [0.66, 0.33][_raised]: _raised += 1; shield = 4.0; _weak = 0.3; out.append("raise")
		return out
	func _put(what: String, at: Vector2, t: float, hits_ := 1) -> void:
		for i in 8: if marks.any(func(m: Dictionary) -> bool: return (m.at as Vector2).distance_to(at) < 0.26): at = Vector2(rng.randf_range(-0.42, 0.42), rng.randf_range(0.22, 0.88))
		marks.append({what = what, at = at, left = t, long = t, hits = hits_})

	## A finger comes down. mark is the ring under it, or null. Says {what, n}: hit, weak, block, web, miss, dull (the shield), or nothing while you are stunned.
	func tap(at: Vector2, mark: Variant = null) -> Dictionary:
		if over() or stun > 0.0 or _t - _tap < float(Siege.num.gap): return {}
		_tap = _t; hits += 1
		if mark != null and mark in marks:
			mark.hits -= 1; if mark.hits <= 0: marks.erase(mark)        # only a web takes more than one
			match mark.what:
				"web": return {what = "web", n = 0.0}
				"blow": return {what = "block", n = _deal(Siege.num.block)}
				"weak": return {what = "weak", n = _deal(Siege.num.weak)}
		if kind == "serpent" and absf(at.x - side) > REACH: return {what = "miss", n = 0.0}
		if shield > 0.0: return {what = "dull", n = 0.0}
		return {what = "hit", n = _deal(0.55 if has("web") else 1.0)}
	## The others hit it as well.
	func helped() -> float: return 0.0 if over() or shield > 0.0 else _deal(Siege.num.mate_hit, false)
	func _deal(x: float, yours := true) -> float:
		x *= force; hp = maxf(0.0, hp - x); if hp < 0.01: hp = 0.0
		if yours: idle = 0.0
		return x
