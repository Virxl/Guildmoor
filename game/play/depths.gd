extends Feature
## A climb lasts until prestige, or until floor 100 at the highest rank. Each run starts at 1.
## Guild mates share rooms and foes for the day. Combat rolls vary by attempt.
signal beaten(floor: int)
signal changed
const CAP := 6
const LIMIT := 100
const ZONE := 10
const MOST_RUNS := 14
const TIMES := 3
const OLD_LIMIT := 4096
static var data: Dictionary = Phone.read("res://play/depths.json")
static var words: Dictionary = data.words
static var num: Dictionary = data.numbers
var day := -1
var runs := 0
var record := 0
var own := 0
var picks := 0
var sum := {trips = 0, floors = 0, guards = 0, lamps = 0}
var run := {}
var last := {}
var thanks := ""
var best := 0
var extra := 0
var paid := []                      # first clears, including floors skipped earlier by a shaft
var pending := {}                   # unclaimed milestones carry across endless climbs
var progress := {}
var xp := 0
var bonus := 0
var learned := {}
var daily := 0                      # highest floor that gave XP today
var speed := 1                      # picture only, shared with raids
var _fight: Fight
var _tasks := []

func id() -> String: return "depths"
func guild() -> Guild: return game.feature("guild")
func arm() -> Armory: return game.feature("armory")
func raid() -> Raid: return game.feature("raid")
func talents() -> Talents: return game.feature("talents")
## Guild membership is optional. Both pages open on the same upgrade.
func open() -> bool: return guild().open()
func level() -> int: return game.best_rank() + extra
func reset() -> void:
	speed = 1
	day = -1; runs = 0; record = 0; own = 0; picks = 0; run = {}; last = {}; thanks = ""
	sum = {trips = 0, floors = 0, guards = 0, lamps = 0}
	best = 0; extra = 0; paid = []; pending = {}; progress = {}; xp = 0; bonus = 0; learned = {}; daily = 0; _fight = null; _tasks = []
func to_dict() -> Dictionary:
	return {day = day, runs = runs, record = record, own = own, picks = picks, sum = sum, run = run, last = last, thanks = thanks,
		best = best, extra = extra, paid = paid, pending = pending, progress = progress, xp = xp, bonus = bonus, learned = learned, daily = daily,
		speed = speed, battle = _fight.to_dict() if _fight else {}}
func set_speed(value: int) -> void:
	speed = clampi(value, 1, 3); _save()
func _save() -> void:
	game.act(); game.save(); changed.emit()

func today() -> int: return floori(guild().now() / GuildState.DAY)
## How many daily runs wait for you. The Town pass has room for more.
func cap() -> int:
	var p := game.feature("pass")
	return CAP + (int(p.call("lasting", "depth_runs")) if p and p.has_method("lasting") else 0)
func refresh() -> void:
	if not open(): return
	var now := today()
	if now <= day: return
	if day < 0: runs = mini(MOST_RUNS, runs + 1)
	else:
		if runs < cap(): runs = mini(cap(), runs + now - day)
	_rotate(now); day = now; daily = 0
## Runs and relics from elsewhere, the Town pass for one. They may go over the room for the daily ones.
func gift(n: int) -> void: refresh(); runs = mini(MOST_RUNS, runs + maxi(0, n))
func extra_pick(n: int) -> void: picks = mini(9, picks + maxi(0, n))
func team() -> String: return guild().state().id if guild().has() else "solo"
## Nothing cleared yet in this climb. Every floor pays by itself then, so a loot run is kept for later.
func fresh() -> bool: return paid.is_empty()
## From floor 40 on a run may start two zones below the deepest guardian you have beaten. Its relics are chosen first.
func deep() -> int: return best / ZONE * ZONE - 2 * ZONE + 1 if best >= 4 * ZONE else 1
func begin(times := 0, from := 1) -> bool:
	refresh()
	if not open() or times < 0 or times > TIMES or not run.is_empty() or from not in [1, deep()]: return false
	if fresh(): times = 0
	if runs < times: return false
	runs -= times; last = {}; thanks = ""; sum.trips += 1
	run = {at = from, from = from, seed = "%s/%d" % [team(), day], bag = {}, gold = 0.0, found = [], note = "", start = from - 1, was = best,
		relics = [], due = _perk("relic") + (from - 1) / ZONE, torch = false, times = times, vault = false, stage = "", potions = int(num.potions) + _perk("potions"),
		hp = 1.0, most = 1.0, rested = guild().now(), mats = 0, dry = true, clean = true}
	if picks > 0: picks -= 1; run.due += 1
	_arrive(); _save(); return true
func rebuilt() -> void:
	if not run.is_empty(): _end(words.prestige, false)
	for k: String in pending: while int(pending[k]) > 0: _milestone(int(k), true)        # what was won and not collected yet
	best = 0; paid = []; pending = {}; changed.emit()

# ---- relics and rooms

static func relic(id_: String) -> Dictionary:
	for x: Dictionary in data.relics: if x.id == id_: return x
	return {}
func has(id_: String) -> bool: return id_ in run.get("relics", [])
func known(x: Dictionary) -> bool: return record >= int(x.floor)
## Up to three to choose from while one is due.
func offer() -> Array:
	if run.is_empty() or run.due < 1: return []
	var pool: Array = data.relics.filter(func(x: Dictionary) -> bool: return known(x) and not has(x.id))
	var order := {}
	for x: Dictionary in pool: order[x.id] = ("%s/%d/%d/%s" % [run.seed, run.at, run.relics.size(), x.id]).sha256_text().left(8).hex_to_int()
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return order[a.id] < order[b.id])
	return pool.slice(0, 3)
func pick(id_: String) -> bool:
	if not offer().any(func(x: Dictionary) -> bool: return x.id == id_): return false
	run.relics.append(id_); run.due -= 1; _count("relic")
	_stage(); _save(); return true

static func zone(f: int) -> Dictionary: return data.zones[(clampi(f, 1, LIMIT) - 1) / ZONE]
static func zone_name(f: int) -> String: return zone(f).name
static func guardian(f: int) -> bool: return f > 0 and f % ZONE == 0
func _roll(f: int, slot: int) -> int:
	var key: String = run.seed if not run.is_empty() else "%s/%d" % [team(), today()]
	return ("%s/%d/%d" % [key, f, slot]).sha256_text().left(8).hex_to_int()
func _kind(f: int) -> String:
	var z := zone(f)
	return z.kind if guardian(f) else z.kinds[_roll(f, 0) % z.kinds.size()]
func foe_name(f: int) -> String:
	if guardian(f): return zone(f).guard
	var title: String = words.foes[_kind(f)]
	return words.vault % title.to_lower() if f % ZONE == 5 else title
func _rest() -> float: return float(num.rest) + (num.relic.flask if has("flask") else 0.0)
func rooms() -> Array:
	if run.get("stage") != "room": return []
	var rest: Dictionary = data.rooms[0].duplicate(); rest.text = rest.text % roundi(_rest() * 100)
	var options := [rest]; var pool: Array = data.rooms.slice(1)
	if run.relics.size() >= data.relics.size(): pool.erase(data.rooms[1])
	if run.potions >= 9: pool.erase(data.rooms[4])
	var roll := _roll(run.at, 2)
	for i in 1 + roll % 2:
		roll /= 2; options.append(pool.pop_at(roll % pool.size())); roll /= 4
	return options
func choose(i: int) -> bool:
	var options := rooms()
	if i < 0 or i >= options.size(): return false
	var kind: String = options[i].kind
	if kind == "vault": run.vault = true; _stage()
	else: _clear(kind)
	_save(); return true

# ---- health and combat

## Your strengths. A beginner has a little to fight with, which runs out at 50, where training has long done more.
static func lift(x: int) -> int: return x + maxi(0, 10 - x / 5)
func _gear() -> Array: return raid().strengths().map(lift)
## Somebody is through the first four ranks on the first day, so a floor pays less of it there.
func _young() -> float: var all: Array = num.young; return all[mini(level(), all.size() - 1)]
## Adjacent ranks meet at the same strength.
## All three bars help. Below the starting mark the penalty tapers off, and training above the target still helps.
func _scale(total: int) -> float:
	var i := level(); var end := int(num.targets[mini(i, num.targets.size() - 1)]) + maxi(0, i - num.targets.size() + 1) * int(num.step)
	var start := int(num.opening) if i == 0 else int(num.targets[i - 1]) if i < num.targets.size() else end - int(num.step)
	if total < start: return lerpf(num.weak, num.early, float(total) / start)
	if total > end: return 1.0 + float(total - end) / end
	return lerpf(num.early, 1.0, float(total - start) / (end - start))
func _more() -> float: return (game.feature("family") as Family).worth("tough") + num.perk.health * _perk("health") + (num.relic.heart if has("heart") else 0.0)
## Every prestige makes the climb a little harder than your equipment makes up for, about as much as the upgrades somebody has by then.
## Without it all 100 floors would be easy after a week. num.hard is for trying things out in dev/depth_pace.gd.
func _harder() -> float:
	if num.has("hard"): return num.hard
	var all: Array = num.harder; var i := level()
	var stars := float(num.harder_star) * mini(game.rules.stars + game.rules.lives * 2, int(num.harder_stars))        # by then a class has its last talent for the Depths
	return stars + minf(num.harder_most, float(all[mini(i, all.size() - 1)]) + maxi(0, i - all.size() + 1) * float(num.harder_step))
func _hero(gear: Array, share: float) -> Dictionary:
	var h := Fight.hero(gear, game.me.role, share, run.potions, _more())
	if h.most > 1e15: h.most = 1e15; h.hp = maxf(1.0, roundf(h.most * share))
	var average := maxf(1.0, (gear[0] + gear[1] + gear[2]) / 3.0)
	for i in 3: h.power[i] = lerpf(average, gear[i], num.focus)
	h.power[0] *= 1.0 + num.perk.attack * _perk("attack") + (num.relic.whetstone if has("whetstone") else 0.0)
	h.power[1] *= 1.0 + num.perk.attack * _perk("attack") + (num.relic.prism if has("prism") else 0.0)
	h.power[2] *= 1.0 + num.perk.guard * _perk("guard") + (num.relic.ward if has("ward") else 0.0)
	if guardian(run.at): h.charge = _perk("charge")
	return h
func _share() -> float:
	var elapsed := maxf(0.0, guild().now() - float(run.rested)) if not _fight or _fight.turn == 0 else 0.0
	return minf(1.0, run.hp / run.most + elapsed / (3600.0 * num.hours))
func health() -> Dictionary:
	if run.is_empty(): return {hp = 0.0, most = 0.0}
	var h: Dictionary = fight().you if _fight else _hero(_gear(), _share())
	return {hp = h.hp, most = h.most}
func _heal(part: float) -> int:
	var h := health(); var gain := mini(int(h.most - h.hp), roundi(h.most * part))
	run.hp = h.hp + gain; run.most = h.most; run.rested = guild().now()
	return gain
## Only the last three zones get steeper. Later ranks already have a higher
## base difficulty, including on the first floor.
func _pressure(f: int) -> float:
	var rise := float(num.finish[mini(level(), num.finish.size() - 1)])
	return 1.0 + rise * maxf(0.0, f - (LIMIT - 3 * ZONE)) / (3 * ZONE)

func _start(gear: Array) -> void:
	var f := int(run.at); var h := _hero(gear, _share()); var total := int(gear[0] + gear[1] + gear[2])
	var scale := _scale(total) / _harder() / _pressure(f)
	var power := maxf(1.0, total / 3.0) / scale
	var tough: float = float(num.hp) + num.rise * f / LIMIT
	if guardian(f): tough *= num.guardian
	if run.vault: tough *= num.vault * (num.relic.crowbar if has("crowbar") else 1.0)
	var foe := Fight.foe(_kind(f), power, _roll(f, 1) % 3, tough)
	var blow := float(num.first_blow if level() <= 4 else num.blow)        # fewer relics are unlocked in the first climb
	foe.blow = h.most / (1.0 + _more()) * blow * (num.base_hit + f * num.hit_rise) / scale
	if guardian(f) and has("crown"): foe.blow *= num.relic.crown
	foe.blow = maxf(1.0, foe.blow)
	run.gear = gear; run.perks = learned.duplicate()
	if not _fight: _fight = Fight.new()
	_fight.begin(h, foe, "%s/%d/%d" % [run.seed, sum.trips, f])
	_fight.relics = {}
	for key: String in run.relics: _fight.relics[key] = num.relic[key]
	for key: String in ["brace", "brew", "wall", "opener", "payback", "force"]: if talents().worth(key) > 0.0: _fight.relics[key] = talents().worth(key)
## The first move commits the gear and stops resting. Reopening a preview keeps its Fight object.
func fight() -> Fight:
	if _fight and _fight.turn == 0:
		var gear := _gear()
		if run.gear != gear: _start(gear)
		else: _fight.you.hp = maxf(1.0, roundf(_fight.you.most * _share()))
	return _fight
func _stage() -> void:
	if not offer().is_empty(): run.stage = "relic"; return
	run.due = 0
	if run.at % ZONE == 5 and not run.vault: run.stage = "room"; return
	run.stage = "fight"; _start(_gear())
## A shaft can leave a new floor below the best. Check actual clears, even on free runs.
func auto_stop(arriving: bool) -> String:
	if run.is_empty(): return ""
	if run.stage != "fight": return run.stage
	if _fight.you.hp < _fight.you.most * 0.35: return "low"
	if arriving:
		if guardian(run.at): return "guardian"
		if run.at not in paid: return "new"
	return ""
func act(move: String) -> Dictionary:
	var out := {events = [], won = false, over = false, gold = 0.0, mat = "", n = 0}
	var b := fight()
	if not b or not b.can(move): return out
	var before := float(b.you.hp); var plan := b.plan()
	var poison := float(b.you.bite) if b.you.venom > 0 and plan.what != "venom" else 0.0
	run.note = ""; out.events = b.act(move); run.potions = b.you.potions
	if move == "potion": run.dry = false
	for e: Dictionary in out.events:
		if e.who == "you":
			if e.crit: _count("crit")
			if e.weak: _count("weak"); run.hit_weak = true
		elif e.what in ["hit", "heavy", "venom", "bite"]:
			if e.n > 0: run.clean = false
			if move == "guard" and e.what != "bite": _count("guard")
	if b.lost() and has("torch") and not run.torch:
		run.torch = true; run.note = words.torch; b.you.hp = maxf(1.0, roundf(b.you.most * num.relic.torch)); out.events.pop_back()
	if b.lost() and talents().worth("stand") > 0.0 and int(run.get("stood", -1)) != (run.at - 1) / ZONE:
		run.stood = (run.at - 1) / ZONE; run.note = words.stand; b.you.hp = maxf(1.0, roundf(b.you.most * talents().worth("stand"))); out.events.pop_back()
	run.hp = b.you.hp; run.most = b.you.most; run.rested = guild().now()
	if b.lost():
		var advice := _lesson(b, move, before, plan, poison, out.events)
		_end(words.fell % run.at, true)
		last.advice = advice
	elif b.won():
		_count("wins"); _count("hunt")
		if run.clean: _count("clean")
		if b.turn == 1: _count("quick")
		if move in ["attack", "magic", "skill"]: _count(move)
		if move == "skill": _count("master")
		out.won = true; out.merge(_clear("vault" if run.vault else "fight"), true)
	out.over = run.is_empty(); _save(); return out

## Check the alternative against this exact blow, including any poison already ticking.
func _lesson(b: Fight, move: String, hp: float, plan: Dictionary, poison: float, events: Array) -> String:
	var cause: String = events[-2].what
	var hit := float(plan.n) if plan.what in ["hit", "venom", "heavy"] else 0.0
	var guarded: bool = move == "guard" or (move == "skill" and b.you.role == 2)
	var why: String = words.causes[cause]
	var safe_guard := not guarded and hit > 0 and hp > roundf(hit * b.guard_part()) + poison
	if safe_guard and cause == "heavy": return why + words.block
	if move != "potion" and b.you.potions > 0 and hp < b.you.most and minf(b.you.most, hp + roundf(b.you.most * b.potion_part())) > hit:
		return why + words.drink
	if safe_guard: return why + words.block
	if not run.hit_weak: return why + words.try_weak[b.it.weak]
	if delver().points > 0 and upgrades().any(func(u: Dictionary) -> bool: return u.id == "health" and u.level < u.most):
		return why + words.endurance
	return ""

# ---- saved climbs

func _bag(v: Variant) -> Dictionary:
	var bag := {}
	if v is Dictionary:
		for m: String in Armory.mats:
			var count := GuildState._whole(v.get(m), OLD_LIMIT * 5)
			if count > 0: bag[m] = count
	return bag
func _ids(v: Variant) -> Array:
	var out := []
	if v is Array:
		for x: Variant in v.slice(0, 20):
			if x is String and not relic(x).is_empty() and x not in out: out.append(x)
	return out

func _receipt(l: Dictionary) -> Dictionary:
	return {at = GuildState._whole(l.get("at"), OLD_LIMIT), start = GuildState._whole(l.get("start"), OLD_LIMIT), was = GuildState._whole(l.get("was"), OLD_LIMIT),
		reason = str(l.get("reason", "")).left(64), gold = minf(Rules.MAX_VALUE, maxf(0, GuildState._n(l.get("gold")))), bag = _bag(l.get("bag")),
		lamp = GuildState._whole(l.get("lamp"), OLD_LIMIT), relics = _ids(l.get("relics")), fell = is_same(l.get("fell"), true),
		advice = str(l.get("advice", "")).left(80)}

func from_dict(d: Dictionary) -> void:
	reset()
	speed = maxi(1, GuildState._whole(d.get("speed"), 3))
	day = int(clampf(GuildState._n(d.get("day"), -1), -1, 1000000))
	runs = GuildState._whole(d.get("runs"), MOST_RUNS); picks = GuildState._whole(d.get("picks"), 9)
	record = GuildState._whole(d.get("record"), OLD_LIMIT); own = GuildState._whole(d.get("own"), OLD_LIMIT)
	thanks = str(d.get("thanks", "")).left(100)
	if d.get("sum") is Dictionary:
		for k: String in sum: sum[k] = GuildState._whole(d.sum.get(k))
	sum.floors = maxi(sum.floors, record); sum.guards = maxi(sum.guards, record / ZONE)
	if d.get("last") is Dictionary and not d.last.is_empty(): last = _receipt(d.last)
	if game.best_rank() == Rules.RANK_GOLD.size(): extra = GuildState._whole(d.get("extra"), sum.guards / ZONE)
	best = GuildState._whole(d.get("best"), mini(record, LIMIT))
	# Only a shaft can leave a gap below the high-water mark.
	var floors: Array = d.paid.slice(0, LIMIT).map(func(x: Variant) -> int: return GuildState._whole(x, LIMIT)) if d.get("paid") is Array else []        # json makes them 6.0
	for f in range(1, best + 1):
		if f % ZONE != 6 or f in floors: paid.append(f)
	if d.get("pending") is Dictionary:
		for i in data.milestones.size():
			var f: int = (i + 1) * ZONE; var k := str(f)
			var n := GuildState._whole(d.pending.get(k), extra + int(best >= f))
			if n > 0: pending[k] = n
	daily = GuildState._whole(d.get("daily"), mini(record, LIMIT))
	if day >= 0:
		_rotate(day)
		if d.get("progress") is Dictionary:
			for c: Dictionary in _tasks: progress[c.id] = GuildState._whole(d.progress.get(c.id), int(c.of) + 1)
	xp = GuildState._whole(d.get("xp"), 10000000)
	bonus = GuildState._whole(d.get("bonus"), game.ranks_ever() + game.rules.lives * Rules.MOST_STARS + game.rules.stars + extra + int(best == LIMIT))
	if d.get("learned") is Dictionary:
		var left := int(delver().points)
		for u: Dictionary in data.upgrades:
			var n := GuildState._whole(d.learned.get(u.id), mini(left, u.most))
			if n: learned[u.id] = n; left -= n
	var r: Variant = d.get("run")
	if not r is Dictionary or not r.get("seed") is String or not open(): return
	var at := GuildState._whole(r.get("at"), OLD_LIMIT + 1)
	if at < 1: return
	# Old doors credited the loot on entry. Refund the tickets without paying that loot twice.
	if not d.has("best") and r.has("hearts") and r.get("gear") is Array and r.gear.size() == 3 and at <= record + 1:
		runs = mini(MOST_RUNS, runs + maxi(1, GuildState._whole(r.get("times", 1), TIMES)))
		last = _receipt(r); last.at = at - 1; last.reason = words.home; return
	if at > LIMIT or at > best + (2 if best % ZONE == 5 else 1) or r.get("stage") not in ["fight", "room", "relic"]: return
	var from := maxi(1, GuildState._whole(r.get("from"), LIMIT)); if from > at or from % ZONE != 1 or (from > 1 and (from <= 2 * ZONE or from > deep())): return
	var receipt := _receipt(r); var top := clampf(GuildState._n(r.get("most")), 1.0, 1e15)
	var hp := clampf(GuildState._n(r.get("hp")), 0.0, top)
	if hp <= 0: return
	var found := []
	if r.get("found") is Array:
		for x: Variant in r.found.slice(0, 2):
			if x is String: found.append(x.left(64))
	var choices := 1 + _perk("relic") + (at - 1) / ZONE + (at + 4) / ZONE
	var relics: Array = receipt.relics.filter(func(key: String) -> bool: return known(relic(key))).slice(0, choices)
	run = {at = at, stage = r.stage, seed = r.seed.left(100), bag = receipt.bag, gold = receipt.gold, found = found,
		note = str(r.get("note", "")).left(100), start = from - 1, from = from, stood = int(clampf(GuildState._n(r.get("stood"), -1), -1, ZONE)), was = mini(best, receipt.was), relics = relics,
		due = GuildState._whole(r.get("due"), choices - relics.size() if at == from else 1) if r.stage == "relic" else 0,
		torch = is_same(r.get("torch"), true), times = GuildState._whole(r.get("times"), TIMES), vault = at % ZONE == 5 and is_same(r.get("vault"), true),
		potions = GuildState._whole(r.get("potions"), mini(9, int(num.potions) + _perk("potions") + (at + 4) / ZONE)), hp = hp, most = top, rested = clampf(GuildState._n(r.get("rested"), guild().now()), 0.0, guild().now()),
		mats = GuildState._whole(r.get("mats"), LIMIT), dry = is_same(r.get("dry"), true), clean = is_same(r.get("clean"), true)}
	run.hit_weak = is_same(r.get("hit_weak", true), true) # no history for a 0.27 battle
	if r.stage == "fight": _resume(d.get("battle"), r.get("gear"), r.get("perks"))
	else:
		_stage()
		if run.stage != r.stage: run = {}; _fight = null

## Rebuild the combatants from the floor and gear. A save can only supply the state of the turn.
func _resume(battle: Variant, gear: Variant, perks: Variant) -> void:
	var b := Fight.new()
	if (run.at % ZONE == 5 and not run.vault) or not gear is Array or gear.size() != 3 or not b.from_dict(battle) or not b.on():
		run = {}; return
	if b.turn == 0: _start(_gear()); return
	# An upgrade bought during combat applies on the next floor.
	var current := learned
	if perks is Dictionary:
		learned = {}
		for k: String in current:
			var n := GuildState._whole(perks.get(k), current[k])
			if n: learned[k] = n
	var held := GuildState._three(gear)
	var current_gear := _gear()
	for i in 3:
		if held[i] <= current_gear[i]: continue
		# Equipment may have changed since turn one. Bound old strengths by items this player owns.
		var top := 0
		for id_: String in arm().own: top += int(arm().as_worn(id_).points[i])
		if arm().own.size() >= Armory.places.size(): top += int(Armory.data.tiers.back().six)
		held[i] = mini(held[i], raid().have(i, top - arm().raid_points(i)))
	_start(held)
	learned = current
	_fight.turn = b.turn
	var h := _fight.you; var foe := _fight.it
	h.hp = minf(h.most, run.hp); h.charge = b.you.charge; h.venom = b.you.venom; h.bite = minf(b.you.bite, foe.blow)
	if has("echo"): h.chain = b.you.get("chain", 0); h.repeated = b.you.get("repeated", "")
	if b.you.has("ready"): h.ready = b.you.ready
	foe.hp = minf(foe.most, b.it.hp); foe.shield = b.it.shield; foe.rage = b.it.rage

# ---- floors and lanterns

func _loot(f: int, vault: bool) -> Dictionary:
	var out := {gold = 0.0, mat = "", n = 0}
	var times := int(run.times)
	if f not in paid: paid.append(f); times = maxi(times, 1)
	if times == 0: return out
	if vault: times *= int(num.vault_loot)
	var band := 0 if f <= 30 else 1 if f <= 60 else 2
	var pool := arm().common()
	if _roll(f, 3) % int(num.mats[band]) == 0 and not pool.is_empty():
		run.mats += 1; out.mat = pool[_roll(f, 4) % pool.size()]; out.n = times * (2 if has("satchel") and run.mats % int(num.relic.satchel) == 0 else 1)
		arm().give(out.mat, out.n); run.bag[out.mat] = int(run.bag.get(out.mat, 0)) + out.n
	else:
		out.gold = guild().goal_gold(_young() * num.gold[band] * times * (1.0 + _perk("loot") * num.perk.loot + (num.relic.purse if has("purse") else 0.0)))
		game.rules._credit(out.gold); run.gold = Rules._add(run.gold, out.gold)
	return out
func _clear(kind: String) -> Dictionary:
	refresh()
	var f := int(run.at); var loot := _loot(f, kind == "vault")
	_fight = null; run.vault = false; run.note = ""; sum.floors += 1
	if f > daily: daily = f; xp += int(num.guardian_xp) if guardian(f) else 1; talents().earn("floor")
	if f >= 25: _count("high")
	if guardian(f):
		sum.guards += 1; _count("boss"); _count("kings")
		if run.dry: _count("dry"); _count("steady")
		if f > best: pending[str(f)] = int(pending.get(str(f), 0)) + 1
		run.due += 1; _heal(num.heal + num.perk.heal * _perk("heal") + talents().worth("mend"))
	best = maxi(best, f); record = maxi(record, f)
	if has("map") and f % 3 == 0: _heal(num.relic.map)
	match kind:
		"trader": run.due += 1
		"rest": run.note = words.heal % _heal(_rest())
		"shaft": run.note = words.shaft % (f + 1)
		"supply": run.potions += 1
	run.at += 2 if kind == "shaft" else 1
	if f == LIMIT:
		_end(words.won, false)
		if game.best_rank() == Rules.RANK_GOLD.size(): extra += 1; best = 0; paid = []
	else: _arrive()
	beaten.emit(f)
	return loot

func _shared() -> bool:
	var gl := guild()
	return gl.has() and gl.state().members.size() > 1
## Lanterns of guild mates: [[name, floor]], the deepest first.
func lamps() -> Array:
	var out := []
	if _shared():
		var g := guild().state()
		for x: String in g.members: if x != guild().link.me and int(g.members[x].get("lamp", 0)) > 0: out.append([str(g.members[x].name), int(g.members[x].lamp)])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out
func _arrive() -> void:
	run.dry = true; run.clean = true; run.hit_weak = false
	if _share() < 1.0 and run.found.size() < 2:
		var gl := guild(); var name_ := ""
		if not _shared() and own == run.at and "solo" not in run.found:
			run.found.append("solo"); name_ = words.your
		elif _shared() and gl.link.can("lantern") and str(run.seed).begins_with(team() + "/"):
			var g := gl.state()
			for x: String in g.members:
				if x == gl.link.me or x in run.found or g.members[x].lamp != run.at: continue
				var who := str(g.members[x].name)
				if gl.act("light", {who = x, floor = run.at}).ok:
					run.found.append(x); name_ = who + "'s"; break
		if name_ != "": sum.lamps += 1; run.note = words.lamp % [name_, _heal(num.lantern)]
	_stage()
func finish(reason := "Run ended") -> void:
	if not run.is_empty(): _end(reason, false); _save()
func _end(reason: String, fell: bool) -> void:
	var at := int(run.at) - 1; var lamp := 0; var cleared := at - int(run.start)
	if cleared > 0 or fell:
		var floor_ := mini(LIMIT, at + int(fell))
		if not _shared(): own = floor_; lamp = own
		elif guild().link.can("lantern") and str(run.seed).begins_with(team() + "/"):
			if guild().act("lantern", {floor = floor_}).ok: lamp = floor_
	if cleared > 0:
		var p := game.feature("pass")
		if p: p.call("add", "depths")
	last = {at = at, start = run.start, was = run.was, gold = run.gold, bag = run.bag, reason = reason, lamp = lamp, relics = run.relics, fell = fell}
	run = {}; _fight = null

# ---- Delver

func _perk(key: String) -> int: return learned.get(key, 0)
func delver() -> Dictionary:
	var n := 0; var left := xp; var need := int(num.xp)
	while left >= need: n += 1; left -= need; need += int(num.step_xp)
	var points := n + bonus
	for k: String in learned: points -= _perk(k)
	return {level = n + 1, xp = left, need = need, points = points}
func upgrades() -> Array:
	var out := []
	for u: Dictionary in data.upgrades:
		out.append({id = u.id, name = u.name, text = u.text, level = _perk(u.id), most = int(u.most), cost = 1})
	return out
func upgrade(key: String) -> bool:
	if not open() or delver().points <= 0: return false
	for u: Dictionary in upgrades():
		if u.id == key and u.level < u.most:
			learned[key] = u.level + 1
			if _fight and _fight.turn == 0: _start(_gear())
			_save(); return true
	return false

# ---- challenges and milestones

func _week(n: int) -> int: return (n + 3) / 7
func _rotate(now: int) -> void:
	var pool: Array = data.challenges.duplicate(); _tasks = []
	for i in 3: _tasks.append(pool.pop_at(("day/%d/%d" % [now, i]).sha256_text().left(8).hex_to_int() % pool.size()))
	var w: Dictionary = data.weekly[_week(now) % data.weekly.size()]
	_tasks.append(w)
	var carry := int(progress.get(w.id, 0)) if _week(day) == _week(now) else 0
	progress = {}; progress[w.id] = carry
func _count(key: String) -> void:
	if today() > day: refresh()
	for c: Dictionary in _tasks:
		if c.id == key and int(progress.get(key, 0)) < c.of: progress[key] = int(progress.get(key, 0)) + 1
func _rare() -> String:
	var mat := ""; var most := 0
	for i in GuildState.bosses():
		if not raid().beaten(i): continue
		var need := arm().lacks(i)
		if need > most: most = need; mat = "boss%d" % i
	return mat
func _reward(items: Dictionary, give := false) -> Array:
	var out := []
	for k: String in items:
		var n := int(items[k])
		match k:
			"gold":
				n = maxi(1, roundi(n * _young()))
				out.append(words.gold % n)
				if give: game.rules._credit(guild().goal_gold(n))
			"xp":
				out.append(words.xp % n)
				if give: xp += n
			"runs":
				out.append(words.runs)
				if give: gift(n)
			"point":
				out.append(words.point)
				if give: bonus += n
			_:
				var m := _rare() if k == "rare" else (game.feature("pass") as TownPass).material() if k == "mats" else "gem"
				if m == "": m = "gem"
				out.append(words.gem if m == "gem" and n == 1 else "%d %s" % [n, Armory.name_of(m).to_lower() if m == "gem" else Armory.name_of(m)])
				if give: arm().give(m, n)
	return out
## At the highest rank a climb can be repeated without a prestige. The loot run comes with the first one, the next ones pay gold in its place.
func _milestone(f: int, give := false) -> Array:
	var items: Dictionary = data.milestones[f / ZONE - 1]; var k := str(f); var left := int(pending.get(k, 0))
	var had := extra + int(best >= f) - left        # how many were collected since the last prestige
	if left == 0 and best >= f: had -= 1            # this one is, and it still says what it was
	if items.has("runs") and had > 0: items = num.again
	if give: pending[k] = left - 1
	return _reward(items, give)
func milestones() -> Array:
	var out := []
	for i in data.milestones.size():
		var f: int = (i + 1) * ZONE; var ready := int(pending.get(str(f), 0)) > 0
		out.append({floor = f, done = best >= f or ready, got = best >= f and not ready, words = _milestone(f)})
	return out
func collect_milestone(f: int) -> Dictionary:
	if not open() or not guardian(f) or f > LIMIT or int(pending.get(str(f), 0)) <= 0: return {ok = false, words = []}
	var out := _milestone(f, true)
	_save(); return {ok = true, words = out}
func challenges() -> Array:
	refresh()
	var out := []
	for c: Dictionary in _tasks:
		var n := int(progress.get(c.id, 0)); var weekly: bool = c in data.weekly
		out.append({id = c.id, text = c.text, now = mini(n, c.of), of = int(c.of), done = n >= c.of, got = n > c.of,
			words = _reward(num.weekly if weekly else num.daily), weekly = weekly})
	return out
func collect_challenge(key: String) -> Dictionary:
	for c: Dictionary in challenges():
		if c.id == key and c.done and not c.got and open():
			progress[key] += 1
			var out := _reward(num.weekly if c.weekly else num.daily, true)
			_save(); return {ok = true, words = out}
	return {ok = false, words = []}
func waiting() -> int:
	if not open(): return 0
	refresh()
	var n := 0
	for k: String in pending: n += int(pending[k])
	for c: Dictionary in _tasks: n += int(int(progress.get(c.id, 0)) == c.of)
	return n
func mark(where: String) -> bool: return where == id() and open() and (waiting() > 0 or runs >= cap())

func panel(where: String, box: Control, panels: Panels) -> void:
	if where != id() or not open(): return
	refresh()
	box.add_child(load("res://ui/depths_page.gd").new(self, panels))
