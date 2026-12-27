extends Feature
## The Depths: one saved descent per character. Hearts pay for doors, all loot is kept. The rooms depend only on the guild, the UTC day,
## the floor and the door before, so guild mates see the same floors. Your strength and the pool of common loot freeze on entry.
## Words, zones and relics are in depths.json, the page is ui/depths_page.gd. Relics last for one descent; nothing here makes anybody stronger outside.
const CAP := 6
const HEARTS := 10
const LIMIT := 4096
const ZONE := 10
const MOST_RUNS := 14                # with those that were given on top of the daily ones
const PAY: Array[float] = [1.0, 2.0, 4.0, 6.0, 8.0, 9.0, 10.0, 11.0]        # by what a door costs before relics: dear ones pay more for each heart, cheap ones lead deeper
const TIMES := 3                     # saved runs that can go into one descent, for that many times the loot
static var data: Dictionary = Phone.read("res://play/depths.json")
static var words: Dictionary = data.words
static var WEAK: Array = words.weak
var day := -1
var runs := 0
var record := 0
var own := 0
var picks := 0                       # relics that were given on top, one is used up with each descent
var sum := {trips = 0, floors = 0, guards = 0, lamps = 0}
var run := {}
var last := {}
var thanks := ""

func id() -> String: return "depths"
func guild() -> Guild: return game.feature("guild")
func arm() -> Armory: return game.feature("armory")
func raid() -> Raid: return game.feature("raid")
func open() -> bool: return raid().beaten(1)
func reset() -> void:
	day = -1; runs = 0; record = 0; own = 0; picks = 0; run = {}; last = {}; thanks = ""
	for k: String in sum: sum[k] = 0
func to_dict() -> Dictionary:
	return {day = day, runs = runs, record = record, own = own, picks = picks, sum = sum, run = run, last = last, thanks = thanks}

func _bag(v: Variant) -> Dictionary:
	var bag := {}
	if v is Dictionary:
		for m: String in Armory.mats:
			var count := GuildState._whole(v.get(m), LIMIT * 5)
			if count > 0: bag[m] = count
	return bag
func _ids(v: Variant) -> Array:
	var out := []
	if v is Array:
		for x: Variant in v.slice(0, 20):
			if x is String and not relic(x).is_empty() and x not in out: out.append(x)
	return out

func from_dict(d: Dictionary) -> void:
	reset()
	day = clampi(int(GuildState._n(d.get("day"), -1)), -1, 1000000)
	runs = GuildState._whole(d.get("runs"), MOST_RUNS)
	record = GuildState._whole(d.get("record"), LIMIT)
	own = GuildState._whole(d.get("own"), LIMIT)
	picks = GuildState._whole(d.get("picks"), 9)
	thanks = str(d.get("thanks", "")).left(100)
	if d.get("sum") is Dictionary:
		for k: String in sum: sum[k] = GuildState._whole(d.sum.get(k), 1000000)
	sum.floors = maxi(sum.floors, record); sum.guards = maxi(sum.guards, record / ZONE)        # saves from before 0.26 did not count
	var l: Variant = d.get("last")
	if l is Dictionary and not l.is_empty():
		last = {at = GuildState._whole(l.get("at"), LIMIT), start = GuildState._whole(l.get("start"), LIMIT), was = GuildState._whole(l.get("was"), LIMIT), reason = str(l.get("reason", "")).left(64), gold = maxf(0, GuildState._n(l.get("gold"))), bag = _bag(l.get("bag")), lamp = GuildState._whole(l.get("lamp"), LIMIT), relics = _ids(l.get("relics"))}
	var r: Variant = d.get("run")
	if not r is Dictionary or not r.get("gear") is Array or r.gear.size() != 3 or not r.get("seed") is String: return
	var at := GuildState._whole(r.get("at"), LIMIT)
	if at < 1 or at > record + 1: return
	var found := []
	if r.get("found") is Array:
		for x: Variant in r.found.slice(0, 2):
			if x is String: found.append(x.left(64))
	var common := []
	if r.get("common") is Array:
		for m: Variant in r.common.slice(0, 20):
			if m is String and m in arm().common(): common.append(m)
	var relics := _ids(r.get("relics"))
	run = {at = at, hearts = GuildState._whole(r.get("hearts"), HEARTS + (2 if "heart" in relics else 0)), seed = r.seed.left(100),
		gear = GuildState._three(r.gear), common = common, branch = GuildState._whole(r.get("branch"), 2),
		bag = _bag(r.get("bag")), gold = maxf(0, GuildState._n(r.get("gold"))), found = found,
		note = str(r.get("note", "")).left(100), start = GuildState._whole(r.get("start"), at - 1), was = GuildState._whole(r.get("was", record), LIMIT),
		relics = relics, due = GuildState._whole(r.get("due"), 3), torch = is_same(r.get("torch"), true), times = maxi(1, GuildState._whole(r.get("times", 1), TIMES))}

func today() -> int: return floori(guild().now() / GuildState.DAY)
## How many daily runs wait for you. The Town pass has room for more.
func cap() -> int:
	var p := game.feature("pass")
	return CAP + (int(p.call("lasting", "depth_runs")) if p and p.has_method("lasting") else 0)
func refresh() -> void:
	if not open(): return
	var now := today()
	if day < 0: runs += 1; day = now
	elif now > day:
		if runs < cap(): runs = mini(cap(), runs + now - day)
		day = now
## Runs and relics from elsewhere, the Town pass for one. They may go over the room for the daily ones.
func gift(n: int) -> void: refresh(); runs = mini(MOST_RUNS, runs + maxi(0, n))
func extra_pick(n: int) -> void: picks = mini(9, picks + maxi(0, n))
func raided(e: Dictionary) -> void:
	if int(e.n) == 1: refresh()
func checkpoint() -> int: return record - record % ZONE
func team() -> String: return guild().state().id if guild().has() else "solo"
func begin(times := 1) -> bool:
	refresh()
	if not open() or times < 1 or times > TIMES or runs < times or not run.is_empty(): return false
	runs -= times; last = {}; thanks = ""; sum.trips += 1
	run = {at = checkpoint() + 1, hearts = HEARTS, seed = "%s/%d" % [team(), day],
		gear = raid().strengths(), common = arm().common(), branch = 0, bag = {}, gold = 0.0,
		found = [], note = "", start = checkpoint(), was = record, relics = [], due = 1, torch = false, times = times}
	if picks > 0: picks -= 1; run.due += 1
	_arrive()
	return true


# ---- relics

static func relic(id_: String) -> Dictionary:
	for x: Dictionary in data.relics: if x.id == id_: return x
	return {}
func has(id_: String) -> bool: return id_ in run.get("relics", [])
func known(x: Dictionary) -> bool: return record >= int(x.floor)
func room() -> int: return HEARTS + (2 if has("heart") else 0)
## Up to three to choose from while one is due.
func offer() -> Array:
	if run.is_empty() or run.due < 1: return []
	var pool: Array = data.relics.filter(func(x: Dictionary) -> bool: return known(x) and not has(x.id))
	var place := func(x: Dictionary) -> int: return ("%s/%d/%d/%s" % [run.seed, run.at, run.relics.size(), x.id]).sha256_text().left(8).hex_to_int()
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return place.call(a) < place.call(b))
	return pool.slice(0, 3)
func pick(id_: String) -> bool:
	if not offer().any(func(x: Dictionary) -> bool: return x.id == id_): return false
	run.relics.append(id_); run.due -= 1; run.note = ""
	if id_ == "heart": run.hearts = mini(room(), run.hearts + 2)
	_stuck()
	return true


# ---- the rooms

static func zone(f: int) -> Dictionary: return data.zones[(maxi(1, f) - 1) / ZONE % data.zones.size()]
## Its name, with a number once all of them have been passed.
static func zone_name(f: int) -> String:
	var n := (maxi(1, f) - 1) / ZONE / int(data.zones.size())
	return zone(f).name + ("" if n == 0 else " %d" % (n + 1))
static func strength(f: int) -> float:
	return 400.0 * pow(1.10, mini(f, 30)) * pow(1.07, clampi(f - 30, 0, 10)) * pow(1.035, maxi(f - 40, 0))
func _roll(f: int, branch: int, slot: int) -> int:
	# Mix the full key before taking small remainders so neighbouring doors vary.
	return ("%s/%d/%d/%d" % [run.seed, f, branch, slot]).sha256_text().left(8).hex_to_int()
## Each zone has one spring, vault, trader and shaft, on different floors and only behind one of the two doors before: that is what looking ahead is for.
func _special(f: int) -> String:
	var z := (f - 1) / ZONE; var o := (f - 1) % ZONE + 1; var free := range(2, 10); var r := _roll(z, 0, 3)
	var shaft: int = 2 + r % 7; free.erase(shaft)        # it leads two floors down and never past the guardian
	if o == shaft: return "shaft"
	for k: String in ["spring", "vault", "trader"]:
		r = r / 7; var at: int = free[r % free.size()]; free.erase(at)
		if o == at: return k
	return ""
## Hearts for a fight on floor f that is weak to this strength, before relics.
func _worth(f: int, weak: int) -> int:
	var power := 0.0
	for b in 3: power += GuildState.gear_worth(int(run.gear[b])) * float(GuildState.num.weak[weak][b])
	var ratio := power / strength(f)
	return 0 if ratio >= 1.1 else 1 if ratio >= 1.0 else 2 if ratio >= 0.9 else 3
func _less(f: int, weak: int) -> int: return int(has(["whetstone", "prism", "ward"][weak])) + int(has("map") and f % 3 == 0)
func _door(f: int, branch: int, i: int) -> Dictionary:
	var z := zone(f); var roll := _roll(f, branch, 0); var kinds: Array = z.kinds
	var d := {kind = "fight", weak = (roll + i * (1 + (roll >> 7) % 2)) % 3, cost = 0, mat = "", gold = 0.0, n = 0, monster = kinds[((roll >> 12) + i) % kinds.size()]}
	var worth := 0        # what it pays goes by the price before relics
	if f % ZONE == 0:
		d.kind = "guardian"; d.weak = i; d.monster = z.kind; d.spot = i == _roll(f, 0, 5) % 3
		worth = maxi(2, _worth(f, i)) + int(not d.spot); d.cost = maxi(1, worth - _less(f, i) - int(has("crown"))); worth += 2
	else:
		var what := _special(f)
		if what != "" and branch % 2 == _roll(f, 0, 4) % 2 and i == (roll >> 4) % 2: d.kind = what
		match d.kind:
			"spring": return d
			"trader": d.cost = 2; return d
			"shaft": d.cost = 0 if z.id == "roots" else 1; return d
			"vault": worth = 7; d.cost = 2 if has("crowbar") else 4
			_:
				worth = _worth(f, d.weak) + int(i == (roll >> 5) % 2); worth = mini(3, worth); d.cost = maxi(0, worth - _less(f, d.weak))
	var count := PAY[worth]; if z.id == "forge" and worth >= 3: count *= 1.5
	if (roll >> 9) % 2 == i % 2 or run.common.is_empty():
		d.gold = count * 2.0 * (1.0 + 0.1 * mini(10, (f - 1) / ZONE)) * (1.5 if has("purse") else 1.0) * run.times        # minutes of income
	else:
		d.mat = str(run.common[(roll >> 10) % run.common.size()]); d.n = (floori(count) + int(has("satchel")) + int(z.id == "bones")) * run.times
	return d
func _rooms(f: int, branch: int) -> Array: return range(3 if f % ZONE == 0 else 2).map(func(i: int) -> Dictionary: return _door(f, branch, i))
func spring() -> int: return 2 + int(zone(run.at).id == "flood") + 2 * int(has("flask"))
func sees() -> bool: return zone(run.at).id != "dark" or has("map")
## The doors of this floor. left: hearts after it, without a lantern that may stand there. ahead: what lies behind it, next_cost: the cheapest way on from there (-1: nobody can see it).
func doors() -> Array:
	if run.is_empty(): return []
	var f := int(run.at); var result := _rooms(f, run.branch)
	for i in result.size():
		var d: Dictionary = result[i]
		d.had = int(run.hearts); d.left = mini(room(), int(run.hearts) - int(d.cost) + (spring() if d.kind == "spring" else 0)); d.ahead = "End"; d.next_cost = 0
		var to := f + (2 if d.kind == "shaft" else 1)
		if to > LIMIT: continue
		if not sees(): d.ahead = ""; d.next_cost = -1; continue
		var next := _rooms(to, i); var some: Array = next.filter(func(x: Dictionary) -> bool: return x.kind != "fight")
		d.next_cost = next.map(func(x: Dictionary) -> int: return x.cost).min()
		d.ahead = words.kinds[some[0].kind] if not some.is_empty() else WEAK[next[0].weak] if next[0].weak == next[1].weak else "%s, %s" % [WEAK[next[0].weak], WEAK[next[1].weak]]
	return result

func _rare() -> String:
	var best := ""; var most := 0
	for i in GuildState.bosses():
		if not raid().beaten(i): continue
		var need := arm().lacks(i)
		if need > most: most = need; best = "boss%d" % i
	return best
func first_time() -> bool: return not run.is_empty() and run.at % ZONE == 0 and run.at > record
func bonus() -> String: return _rare() if first_time() else ""
func _give(m: String, n: int) -> void:
	arm().give(m, n); run.bag[m] = int(run.bag.get(m, 0)) + n
func enter(i: int) -> bool:
	var options := doors()
	if run.is_empty() or run.due > 0 or i < 0 or i >= options.size(): return false
	var d: Dictionary = options[i]
	if d.cost > run.hearts: return false
	run.hearts -= d.cost; sum.floors += 1; run.note = ""
	match d.kind:
		"spring": var gain := mini(spring(), room() - int(run.hearts)); run.hearts += gain; run.note = "Spring: +%d heart%s" % [gain, "" if gain == 1 else "s"]
		"trader": run.due += 1
		"shaft": run.note = "Down the shaft, past floor %d" % (run.at + 1)
	if d.gold > 0.0:
		var gold := guild().goal_gold(d.gold); game.rules._credit(gold); run.gold = Rules._add(run.gold, gold); run.note = "+" + Kit.cash(gold)
	elif d.n > 0: _give(d.mat, d.n); run.note = "+%d %s" % [d.n, Armory.name_of(d.mat)]
	var extra := bonus()
	if extra != "": _give(extra, 1); run.note += ", +1 " + Armory.name_of(extra)
	if d.kind == "guardian": sum.guards += 1; run.due += 1
	run.at += 2 if d.kind == "shaft" else 1; record = maxi(record, run.at - 1); run.branch = i
	_arrive()
	return true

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
	if run.at > LIMIT: finish("Last floor"); return
	if run.hearts < room() and run.found.size() < 2:
		var gl := guild(); var name_ := ""
		if not _shared() and own == run.at and "solo" not in run.found:
			run.found.append("solo"); name_ = "Your"
		elif _shared() and gl.link.can("lantern") and str(run.seed).begins_with(team() + "/"):
			var g := gl.state()
			for x: String in g.members:
				if x == gl.link.me or x in run.found or g.members[x].lamp != run.at: continue
				var who := str(g.members[x].name)
				if gl.act("light", {who = x, floor = run.at}).ok:
					run.found.append(x); name_ = who + "'s"; break
		if name_ != "": run.hearts += 1; sum.lamps += 1; run.note = name_ + " lantern gave you 1 heart"
	_stuck()
## The end, unless a relic is still to be picked or the torch helps.
func _stuck() -> void:
	if offer().is_empty(): run.due = 0
	if run.due > 0 or doors().any(func(d: Dictionary) -> bool: return d.cost <= run.hearts): return
	if has("torch") and not run.torch: run.torch = true; run.hearts = mini(room(), run.hearts + 3); run.note = "The last torch gave you 3 hearts"
	if not doors().any(func(d: Dictionary) -> bool: return d.cost <= run.hearts): finish("Out of hearts")

func finish(reason := "Returned home") -> void:
	if run.is_empty(): return
	var at := int(run.at) - 1; var lamp := 0
	if at > run.start:
		var floor_ := mini(LIMIT, at + 1 if reason == "Out of hearts" else at)
		if not _shared(): own = floor_; lamp = own
		elif guild().link.can("lantern") and str(run.seed).begins_with(team() + "/"):
			if guild().act("lantern", {floor = floor_}).ok: lamp = floor_
		var p := game.feature("pass")
		if p and TownPass.num.points.has("depths"): p.call("add", "depths")
	last = {at = at, start = run.start, was = run.was, gold = run.gold, bag = run.bag, reason = reason, lamp = lamp, relics = run.relics}
	run = {}

func panel(where: String, box: Control, panels: Panels) -> void:
	if where != id() or not open(): return
	refresh()
	box.add_child(load("res://ui/depths_page.gd").new(self, panels))
