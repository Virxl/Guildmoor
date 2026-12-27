class_name Fight extends RefCounted
## One fight in turns, for The Depths and for raids: you do one thing, then the other side does what it has announced. Nothing here is drawn; ui/fight_view.gd shows it.
## Everything is in two dictionaries that can be saved, and all chance comes from `seed` and `turn`, so a fight that was closed goes on exactly as it was.
##   var f := Fight.new(); f.begin(Fight.hero(strengths, role), Fight.foe("goblin", power, weak), "some seed"); while f.on(): f.act(f.think())
## In a raid the guild's server decides what an attack does: hand that number to act(). Your health and what the boss does are the same as anywhere else.
## Who the numbers belong to: a power is what GuildState.gear_worth() makes of a strength. A foe with the power of your three strengths together is an even match.

const MOVES: Array[String] = ["attack", "magic", "guard", "skill", "potion"]
const CHARGE := 4                    # turns until the skill of your class is ready
const GUARD := 0.25                  # so much of a blow comes through a guard
const COUNTER := 0.55                # and your Defense strikes back with this part of it
const SKILL: Array[float] = [2.5, 2.4, 1.8]        # Ranger, Mage, Knight. A Knight's also takes the next blow like a guard
const CRIT := 0.12
const CRIT_TIMES := 1.6
const POTION := 0.35                 # of your health
const SHIELD := 0.4                  # so much of an attack comes through a raised shield. Magic goes past it
const VENOM := 3                     # turns
const HEALTH := 4.0                  # your health for each point of power
## What each kind does, one after the other, again and again. The number is how hard it is, against a plain blow.
const PLANS := {
	goblin = [["hit", 1.0], ["hit", 1.0], ["heavy", 1.9]],
	spider = [["hit", 0.8], ["venom", 0.5], ["hit", 0.8], ["hit", 1.0]],
	serpent = [["shield", 0.0], ["hit", 1.1], ["heavy", 2.0], ["hit", 0.8]],
	troll = [["hit", 1.1], ["rage", 0.0], ["heavy", 2.0]],
	skeleton = [["hit", 1.0], ["shield", 0.0], ["hit", 1.0], ["mend", 0.12]],
	dragon = [["hit", 1.0], ["shield", 0.0], ["rage", 0.0], ["heavy", 2.4]]}

var you := {}                        # hp, most, power: [attack, magic, defense], role, charge, potions, venom, bite
var it := {}                         # kind, hp, most, power, blow, weak, shield, rage
var seed := ""
var turn := 0
var relics := {}                     # effects supplied by The Depths, never by the save


## You, from your three strengths. share is how much of your health you begin with, more is what relics and upgrades add to it: 0.1 is a tenth.
static func hero(strengths: Array, role: int, share := 1.0, potions := 0, more := 0.0) -> Dictionary:
	var p := range(3).map(func(i: int) -> float: return maxf(1.0, GuildState.gear_worth(int(strengths[i])))); var most := roundf((p[0] * 0.2 + p[1] * 0.2 + p[2] * 0.6) * HEALTH * (1.0 + more))
	return {hp = maxf(1.0, roundf(most * clampf(share, 0.0, 1.0))), most = most, power = p, role = clampi(role, 0, 2), charge = 0, potions = potions, venom = 0, bite = 0.0}
## Somebody to fight. tough and fierce change its health and its blows by themselves: a guardian lasts longer, a thief hits harder.
static func foe(kind: String, power: float, weak: int, tough := 1.0, fierce := 1.0) -> Dictionary:
	var hp := roundf(maxf(1.0, power * 2.6 * tough)); return {kind = kind if PLANS.has(kind) else "goblin", hp = hp, most = hp, power = power, blow = power * 0.62 * fierce, weak = clampi(weak, 0, 2), shield = false, rage = 0}
func begin(hero_: Dictionary, foe_: Dictionary, seed_: String) -> void: you = hero_; it = foe_; seed = seed_; turn = 0

func on() -> bool: return not you.is_empty() and not it.is_empty() and you.hp > 0.0 and it.hp > 0.0
func won() -> bool: return not it.is_empty() and it.hp <= 0.0
func lost() -> bool: return not you.is_empty() and you.hp <= 0.0 and not won()
func _dice(n: int) -> float: return ("%s/%d/%d" % [seed, turn, n]).sha256_text().left(7).hex_to_int() / float(0x10000000)
## What it is about to do: {what, n: the damage if you do nothing about it}. what is hit, heavy, venom, shield, rage or mend.
func plan() -> Dictionary: var p: Array = PLANS[it.kind][turn % PLANS[it.kind].size()]; return {what = p[0], n = roundf(it.blow * float(p[1]) * (1.0 + 0.35 * it.rage) * (1.0 - float(relics.get("brace", 0)) if p[0] == "heavy" else 1.0)) if p[0] in ["hit", "heavy", "venom"] else roundf(it.most * float(p[1]))}
func can(move: String) -> bool: return on() and move in MOVES and (move != "skill" or you.charge >= CHARGE) and (move != "potion" or (you.potions > 0 and you.hp < you.most))
## What a move does to it now, without luck. For a guard it is what strikes back.
func damage(move: String) -> float:
	var w: Array = GuildState.num.weak[it.weak]; var p: Array = you.power
	var boost := 1.0
	if you.hp == you.most: boost += float(relics.get("sun", 0))
	if move == "magic" and it.shield: boost += float(relics.get("shard", 0))
	if you.get("chain", 0) == 2 and you.repeated == move: boost += float(relics.get("echo", 0))
	if relics.has("opener") and turn == 0 and move == ("magic" if you.role == 1 else "attack"): boost += float(relics.opener)
	if relics.has("payback") and you.get("ready", false) and move in ["attack", "magic", "skill"]: boost += float(relics.payback)
	match move:
		"attack": return p[0] * float(w[0]) * (SHIELD if it.shield else 1.0) * boost
		"magic": return p[1] * float(w[1]) * (1.08 if you.role == 1 else 0.94) * boost
		"guard":
			var counter := 0.70 if you.role == 2 else COUNTER
			return p[2] * float(w[2]) * (counter if plan().what in ["hit", "heavy", "venom"] else 0.8) * boost
		"skill": return p[you.role] * float(w[you.role]) * SKILL[you.role] * (boost + float(relics.get("force", 0)))
	return 0.0

## How much of a blow comes through a guard, and how much of your health a potion gives back.
func guard_part() -> float: return GUARD - float(relics.get("wall", 0))
func potion_part() -> float: return POTION * (1.0 + float(relics.get("brew", 0)))

## One turn. given is the damage when somebody else has decided it, as the server does in a raid.
## What happened, in order: [{who: "you" or "it", what, n, crit, weak}]. what is a move or a plan, or "bite" (venom), "fall".
func act(move: String, given := -1.0) -> Array:
	var out := []; if not can(move): return out
	var next := plan(); var guard: bool = move == "guard" or (move == "skill" and you.role == 2)
	if move == "potion": var more := minf(you.most - you.hp, roundf(you.most * potion_part())); you.potions -= 1; you.hp += more; you.venom = 0; out.append({who = "you", what = "potion", n = more, crit = false, weak = false})
	else:
		var crit: bool = given < 0.0 and move != "guard" and _dice(0) < CRIT; var n := given if given >= 0.0 else roundf(maxf(1.0, damage(move) * (CRIT_TIMES if crit else 1.0) * (0.92 + 0.16 * _dice(1)))); var bar := MOVES.find(move) if move != "skill" else int(you.role)
		it.hp = maxf(0.0, it.hp - n)
		var extra := int(relics.get("spur", 0)) if move == "guard" else 0
		you.charge = 0 if move == "skill" else mini(CHARGE, you.charge + 1 + extra)
		var hit := {who = "you", what = move, n = n, crit = crit, weak = float(GuildState.num.weak[it.weak][bar]) > 1.2}
		if move == "skill" and relics.has("bloom"):
			hit.heal = minf(you.most - you.hp, roundf(you.most * relics.bloom))
			you.hp += hit.heal
		out.append(hit)
	if relics.has("echo"):
		var count := int(you.get("chain", 0)) if you.get("repeated") == move else 0
		you.chain = (count + 1) % 3 if move in ["attack", "magic"] else 0
		you.repeated = move if you.chain else ""
	if relics.has("payback"): you.ready = move == "guard"
	if it.hp <= 0.0: turn += 1; out.append({who = "it", what = "fall", n = 0.0, crit = false, weak = false}); return out
	out.append_array(_answer(next, guard)); turn += 1; return out
func _answer(next: Dictionary, guard: bool) -> Array:
	var out := []; var told := func(what: String, n: float) -> void: out.append({who = "it", what = what, n = n, crit = false, weak = false})
	if next.what != "shield": it.shield = false
	match next.what:
		"hit", "heavy", "venom":
			var n := roundf(next.n * (guard_part() if guard else 1.0)); you.hp = maxf(0.0, you.hp - n); if next.what == "heavy": it.rage = 0
			told.call(next.what, n); if next.what == "venom" and not guard: you.venom = VENOM; you.bite = roundf(next.n * 0.5)
		"shield": it.shield = true; told.call("shield", 0.0)
		"rage": it.rage = mini(3, it.rage + 1); told.call("rage", 0.0)
		"mend": var n := minf(it.most - it.hp, next.n); it.hp += n; told.call("mend", n)
	if you.venom > 0 and next.what != "venom" and you.hp > 0.0: you.venom -= 1; you.hp = maxf(0.0, you.hp - you.bite); told.call("bite", you.bite)
	if you.hp <= 0.0: out.append({who = "you", what = "fall", n = 0.0, crit = false, weak = false})
	return out

## A sensible move, for the button Auto and for the balance: it guards against the heavy ones, drinks in time, and otherwise takes what does most.
func think() -> String:
	var next := plan(); var hurts: float = next.n if next.what in ["hit", "heavy", "venom"] else 0.0; var best := "attack"
	for m: String in ["magic", "skill"]: if can(m) and damage(m) > damage(best): best = m
	if it.hp <= damage(best) * 0.92: return best
	if can("potion") and you.hp - hurts <= you.most * 0.2: return "potion"
	if you.role == 2 and next.what == "venom" and best != "skill" and damage("guard") >= damage(best) * 0.75: return "guard"
	if next.what == "heavy" or (hurts > 0.0 and hurts >= you.hp): return "skill" if can("skill") and you.role == 2 else "guard"
	return best


# ---- saving

func to_dict() -> Dictionary: return {} if you.is_empty() else {you = you.duplicate(true), it = it.duplicate(true), seed = seed, turn = turn}
## From a file. false, and nothing changes, when it is not a fight.
func from_dict(d: Variant) -> bool:
	if not d is Dictionary or not d.get("you") is Dictionary or not d.get("it") is Dictionary or not d.you.get("power") is Array or d.you.power.size() != 3 or not PLANS.has(str(d.it.get("kind", ""))): return false
	var num := func(x: Dictionary, k: String, least: float, most: float) -> float: return clampf(GuildState._n(x.get(k)), least, most)
	var a: Dictionary = d.you; var b: Dictionary = d.it; var top: float = num.call(a, "most", 1.0, 1e15); var high: float = num.call(b, "most", 1.0, 1e15)
	you = {hp = num.call(a, "hp", 0.0, top), most = top, power = a.power.map(func(x: Variant) -> float: return clampf(GuildState._n(x), 1.0, 1e15)), role = int(num.call(a, "role", 0.0, 2.0)), charge = int(num.call(a, "charge", 0.0, CHARGE)), potions = int(num.call(a, "potions", 0.0, 9.0)), venom = int(num.call(a, "venom", 0.0, VENOM)), bite = num.call(a, "bite", 0.0, 1e15)}
	it = {kind = str(b.kind), hp = num.call(b, "hp", 0.0, high), most = high, power = num.call(b, "power", 0.0, 1e15), blow = num.call(b, "blow", 0.0, 1e15), weak = int(num.call(b, "weak", 0.0, 2.0)), shield = is_same(b.get("shield"), true), rage = int(num.call(b, "rage", 0.0, 3.0))}
	seed = str(d.get("seed", "")).left(120); turn = int(num.call(d, "turn", 0.0, 100000.0))
	if a.has("ready"): you.ready = is_same(a.ready, true)
	if a.has("chain"):
		you.chain = GuildState._whole(a.chain, mini(turn, 2)) if a.get("repeated") in ["attack", "magic"] else 0
		you.repeated = a.repeated if you.chain else ""
	return true
