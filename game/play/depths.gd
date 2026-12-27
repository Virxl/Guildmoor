extends Feature
## One saved descent per character. Floor layouts depend only on the guild, UTC day,
## floor and previous door. Strength and the pool of common loot freeze on entry.
const CAP := 6
const HEARTS := 10
const LIMIT := 4096
const WEAK := ["Attack", "Magic", "Defense"]
var day := -1
var runs := 0
var record := 0
var own := 0
var run := {}
var last := {}
var thanks := ""

func id() -> String: return "depths"
func guild() -> Guild: return game.feature("guild")
func arm() -> Armory: return game.feature("armory")
func raid() -> Raid: return game.feature("raid")
func open() -> bool: return raid().beaten(1)
func reset() -> void:
	day = -1; runs = 0; record = 0; own = 0; run = {}; last = {}; thanks = ""
func to_dict() -> Dictionary:
	return {day = day, runs = runs, record = record, own = own, run = run, last = last, thanks = thanks}

func _bag(v: Variant) -> Dictionary:
	var bag := {}
	if v is Dictionary:
		for m: String in Armory.mats:
			var count := GuildState._whole(v.get(m), LIMIT * 5)
			if count > 0: bag[m] = count
	return bag

func from_dict(d: Dictionary) -> void:
	reset()
	day = clampi(int(GuildState._n(d.get("day"), -1)), -1, 1000000)
	runs = GuildState._whole(d.get("runs"), CAP)
	record = GuildState._whole(d.get("record"), LIMIT)
	own = GuildState._whole(d.get("own"), LIMIT)
	thanks = str(d.get("thanks", "")).left(100)
	var l: Variant = d.get("last")
	if l is Dictionary and not l.is_empty():
		last = {at = GuildState._whole(l.get("at"), LIMIT), reason = str(l.get("reason", "")).left(64), gold = maxf(0, GuildState._n(l.get("gold"))), bag = _bag(l.get("bag")), lamp = GuildState._whole(l.get("lamp"), LIMIT)}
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
	run = {at = at, hearts = GuildState._whole(r.get("hearts"), HEARTS), seed = r.seed.left(100),
		gear = GuildState._three(r.gear), common = common, branch = GuildState._whole(r.get("branch"), 1),
		bag = _bag(r.get("bag")), gold = maxf(0, GuildState._n(r.get("gold"))), found = found,
		note = str(r.get("note", "")).left(100), start = GuildState._whole(r.get("start"), at - 1)}

func today() -> int: return floori(guild().now() / GuildState.DAY)
func refresh() -> void:
	if not open(): return
	var now := today()
	if day < 0: runs = 1; day = now
	elif now > day: runs = mini(CAP, runs + now - day); day = now
func raided(e: Dictionary) -> void:
	if int(e.n) == 1: refresh()
func checkpoint() -> int: return record - record % 10
func team() -> String: return guild().state().id if guild().has() else "solo"
func begin() -> bool:
	refresh()
	if not open() or runs < 1 or not run.is_empty(): return false
	runs -= 1; last = {}; thanks = ""
	run = {at = checkpoint() + 1, hearts = HEARTS, seed = "%s/%d" % [team(), day],
		gear = raid().strengths(), common = arm().common(), branch = 0, bag = {}, gold = 0.0,
		found = [], note = "", start = checkpoint()}
	_arrive()
	return true

static func strength(f: int) -> float:
	return 400.0 * pow(1.10, mini(f, 30)) * pow(1.07, clampi(f - 30, 0, 10)) * pow(1.035, maxi(f - 40, 0))
func _roll(f: int, branch: int, slot: int) -> int:
	# Mix the full key before taking small remainders so neighbouring doors vary.
	return ("%s/%d/%d/%d" % [run.seed, f, branch, slot]).sha256_text().left(8).hex_to_int()
func _door(f: int, branch: int, i: int) -> Dictionary:
	var guardian := f % 10 == 0
	var roll := _roll(f, branch, 0)
	var weak := (roll + i * (1 + (roll >> 7) % 2)) % 3
	var spring := f % 10 == 3 + _roll(f / 10, 0, 3) % 5 and branch == _roll(f, 0, 4) % 2 and i == 0
	var power := 0.0
	for b in 3: power += GuildState.gear_worth(int(run.gear[b])) * float(GuildState.num.weak[weak][b])
	var ratio := power / strength(f)
	var cost := 0 if ratio >= 1.1 else 1 if ratio >= 1.0 else 2 if ratio >= 0.9 else 3
	var gold: bool = (roll >> 9) % 2 == i or run.common.is_empty()
	if guardian: cost = maxi(2, cost)
	elif i == (roll >> 5) % 2: cost = mini(3, cost + 1)
	var mat := "" if gold else str(run.common[(roll >> 10) % run.common.size()])
	return {spring = spring, guardian = guardian, weak = weak, cost = 0 if spring else cost,
		mat = mat, count = 0 if spring else (cost + 1) * (2 if gold else 1), monster = (roll + i) % 6}
func doors() -> Array:
	if run.is_empty(): return []
	var f := int(run.at); var result := []
	for i in (1 if f % 10 == 0 else 2):
		var d := _door(f, run.branch, i)
		var peek := _door(f + 1, i, 0)
		d.ahead = "Guardian" if peek.guardian else "Spring" if peek.spring else WEAK[peek.weak]
		result.append(d)
	return result

func _rare() -> String:
	var best := ""; var most := 0
	for i in GuildState.bosses():
		if not raid().beaten(i): continue
		var need := arm().lacks(i)
		if need > most: most = need; best = "boss%d" % i
	return best
func bonus() -> String: return _rare() if not run.is_empty() and run.at % 10 == 0 and run.at > record else ""
func _give(m: String, n: int) -> void:
	arm().give(m, n); run.bag[m] = int(run.bag.get(m, 0)) + n
func enter(i: int) -> bool:
	var options := doors()
	if i < 0 or i >= options.size(): return false
	var d: Dictionary = options[i]
	if d.cost > run.hearts: return false
	run.hearts -= d.cost
	if d.spring:
		var gain := mini(2, HEARTS - int(run.hearts)); run.hearts += gain
		run.note = "Spring  +%d hearts" % gain
	elif d.mat == "":
		var gold := guild().goal_gold(d.count); game.rules._credit(gold); run.gold = Rules._add(run.gold, gold)
		run.note = "+" + Kit.cash(gold)
	else:
		_give(d.mat, d.count); run.note = "+%d %s" % [d.count, Armory.name_of(d.mat)]
	var extra := bonus()
	if extra != "": _give(extra, 1); run.note += "  +1 " + Armory.name_of(extra)
	if d.guardian: run.note = "Checkpoint %d   " % run.at + run.note
	record = maxi(record, run.at); run.branch = i; run.at += 1
	_arrive()
	return true

func _shared() -> bool:
	var gl := guild()
	return gl.has() and gl.state().members.size() > 1
func _arrive() -> void:
	if run.at > LIMIT: finish("Last floor"); return
	if run.hearts < HEARTS and run.found.size() < 2:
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
		if name_ != "": run.hearts += 1; run.note = name_ + " lantern gave you 1 heart"
	if not doors().any(func(d: Dictionary) -> bool: return d.cost <= run.hearts): finish("Out of hearts")

func finish(reason := "Returned home") -> void:
	if run.is_empty(): return
	var at := int(run.at) - 1; var lamp := 0
	if at > run.start:
		var floor_ := mini(LIMIT, at + 1 if reason == "Out of hearts" else at)
		if not _shared(): own = floor_; lamp = own
		elif guild().link.can("lantern") and str(run.seed).begins_with(team() + "/"):
			if guild().act("lantern", {floor = floor_}).ok: lamp = floor_
	last = {at = at, gold = run.gold, bag = run.bag, reason = reason, lamp = lamp}
	run = {}

func panel(where: String, box: Control, panels: Panels) -> void:
	if where != id() or not open(): return
	refresh()
	box.add_child(load("res://ui/depths_page.gd").new(self, panels))
