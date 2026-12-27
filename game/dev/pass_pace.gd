extends SceneTree
## Does the paid side of the Town pass help in raids? The same player with the same luck for some days, once without it and once with it from the first day: godot --headless --path . --script res://dev/pass_pace.gd -- regular [seed=5] [days=30] [only=with] [full] [gap=2] [just=income] [income=0.04]
## light: one visit of 10 minutes a day, regular: three of 10 minutes, heavy: six of 15 minutes. full: with every step reached from the start, the most the pass can ever do. gap=2: comes only every second day. just: only this kind of bonus. income=, pets=: try another surcharge on raid training, see training in pass.json.
## Raids go through what Raid says can be done now, so this fits any rules of the raids. The clock stands still while it works, so two runs are the same to the last coin.
const VISITS := {light = [[19.0, 10.0]], regular = [[8.0, 10.0], [13.0, 10.0], [20.0, 10.0]], heavy = [[8.0, 15.0], [10.0, 15.0], [12.0, 15.0], [15.0, 15.0], [18.0, 15.0], [21.0, 15.0]]}
const MONDAY := 1798416000.0         # 2026-12-28, 0:00 UTC
const EVERY := 5                     # days between two lines
const RAID := ["training", "strengths", "wins", "materials", "best", "coins", "ranking"]        # what the pass may not raise
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
var a_ := {}

class Still extends Game:
	func now() -> float: return skip
class Bought extends Store:
	func open() -> bool: return true
	func owns(product: String) -> bool: return product == "pass_1"
	func state(_product: String) -> String: return "owned"


## Somebody who plays: visits the town, does what is lit, and buys what pays.
class Player extends RefCounted:
	var g: Still; var raid: Raid; var gl: Guild; var h: Hall; var arm: Armory; var ups: Clicks; var town: TownPass
	var t := 0.0; var rows := []; var craft_at := -100.0; var gained := 0; var best := 0; var had := {}; var steps := {}; var dice := 5; var hits := 0
	func _init(data: Dictionary, luck: int) -> void:
		dice = luck; seed(luck); g = Still.new(data); g.path = ""; g.skip = MONDAY; g.reset(); g.made = true; g.started = MONDAY; g.last_seen = MONDAY; g.last_touch = MONDAY; t = MONDAY; raid = g.feature("raid"); gl = g.feature("guild"); h = g.feature("hall"); arm = g.feature("armory"); ups = g.feature("clicks"); town = g.feature("pass")
		gl.link.me = "me"; for f in g.features: if f.get("rng") is RandomNumberGenerator: f.rng.seed = luck
	func days() -> float: return (t - MONDAY) / 86400.0
	func to(x: float) -> void: if x > t: t = x; g.skip = t; g.advance(t)
	func play(long: float, step: float) -> void:
		var from := t; var stop := t + long
		while t < stop - 0.1:
			to(t + step); g.touch(); if g.rules.charges >= 1.0 and g.quests_open(): g.take_shifts()
			var c := roundi(step * (3.0 if t - from < 180.0 else 0.5)); var few := mini(c, 15); for i in few: g.strike()
			if c > few: g.rules._credit(g.click_worth() * ups.average() * (c - few)); g.clicks += c - few
			(g.feature("pets") as Pets).look(); (g.feature("goals") as Goals).collect_all(); buy(); clan(); craft(); trips(); town.collect_all()
			var f: Festival = g.feature("festival"); f.collect_all(); var l: Collection = g.feature("collection"); for id_: String in l.waiting(): l.collect(id_)
			if g.can_prestige(): g.prestige(); perks()
			for n in range(1, town.reached() + 1): if not steps.has(n): steps[n] = days()
	func buy() -> void:
		var r := g.rules
		for i in 80:
			var had_ := r.bank; var q := r.best_buy()
			if g.training_open(): for bar in 3: if raid.can_train(bar) and raid.cost(bar) <= maxf(r.rate() * 120.0, r.bank * 0.1): raid.train(bar)
			for id_ in ups.list(): if ups.can_buy(id_, 1) and ups.price(id_) < maxf(20.0, r.bank * 0.03): ups.buy(id_, 1)
			if int(q.k) >= 0 and r.can_afford(q.k, 1): g.buy(q.k, Panels.buy_count(r, q.k))
			if r.bank >= had_: break
	func clan() -> void:
		if not raid.open(): return
		if not gl.has(): gl.create("Test", 0, 0); gl.state().id = "test"; gl.state().rng.seed = dice
		gl.collect(); if gl.chests() > 0: gl.act("chest")
		for i in 30: var k := h.best(); if k < 0 or not h.can_pay(k) or h.price(k) > maxf(g.rules.rate() * 120.0, g.rules.bank * 0.1) or not h.pay(k): break
		for i in 400:
			if raid.due() and raid.may_start(): if not raid.start(raid.target()): return
			var b := -1; for k in 3: if raid.can_supply(k) and raid.supply_price(k) <= maxf(g.rules.rate() * 120.0, g.rules.bank * 0.1) and (b < 0 or raid.supply_price(k) < raid.supply_price(b)): b = k
			if b >= 0 and raid.supply(b): continue
			if not attack(): return
			hits += 1
	func attack() -> bool: return raid.ready() and raid.attack("skill" if raid.skill_ready() else "").ok
	func _count() -> void:        # what has come in since the last look
		for m: String in Armory.mats: var n := arm.count(m) - int(had.get(m, 0)); gained += maxi(0, n); best += maxi(0, n) * (Armory.mats.keys().find(m) + 1) if not Armory.mats[m].has("boss") else 0
		_kept()
	func _kept() -> void: for m: String in Armory.mats: had[m] = arm.count(m)
	func craft() -> void:
		_count(); if t - craft_at < 60.0: return
		craft_at = t; for x: Dictionary in Armory.all: if arm.crafted(x.id) and not arm.own.has(x.id) and arm.has_materials(x.id) and arm.price(x.id) <= maxf(g.rules.rate() * 600.0, g.rules.bank * 0.4): arm.craft(x.id)
		arm.wear_best()
		for i in 60:
			var pick := ""; for s: String in Armory.places: var x := arm.worn_id(s); if x != "" and arm.can_improve(x) and arm.step_price(x) <= maxf(g.rules.rate() * 600.0, g.rules.bank * 0.4) and (arm.lacks(int(Armory.by_id[x].from)) == 0 or not arm.step_needs(x).has("boss%d" % Armory.by_id[x].from)) and (pick == "" or arm.level(x) < arm.level(pick)): pick = x
			if pick == "": break
			arm.improve(pick)
		arm.melt(); _kept()
	func trips() -> void:
		var f: Trips = g.feature("trips"); if not f.open(): return
		for i in 3: f.collect(i)
		var l: Array = Trips.places.filter(f.place_open); for i in 3: var s := f.free_slot(); if s >= 0 and not l.is_empty(): f.send(s, l[-1 - i % l.size()].id, 2, f.team(l[-1 - i % l.size()]))
	func perks() -> void:
		var p: Perks = g.feature("perks")
		while true:
			var can: Array = p.data.perks.filter(p.can_buy); if can.is_empty(): return
			can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.price(a) < p.price(b)); p.learn(can[0].id)
	func note() -> void:
		_count(); var m := gl.me(); var s := raid.strengths()
		rows.append({day = roundi(days()), rate = g.rules.rate(), life = g.rules.life, rank = g.rules.rank, step = town.reached(), points = town.points, training = raid.paid[0] + raid.paid[1] + raid.paid[2], strengths = s[0] + s[1] + s[2], wins = g.road.size(), materials = gained, best = best, coins = int(m.get("coins", 0)), ranking = int(m.get("points", 0)), hits = hits})


func _init() -> void:
	var who := "regular"; for x in OS.get_cmdline_user_args():
		if VISITS.has(x): who = x
		elif x.contains("="): a_[x.get_slice("=", 0)] = x.get_slice("=", 1)
		else: a_[x] = "1"
	for k: String in TownPass.num.training: if a_.has(k): TownPass.num.training[k] = float(a_[k])
	if a_.has("just"): TownPass.data.bonuses = TownPass.data.bonuses.filter(func(b: Array) -> bool: return b[0] == a_.just)
	var began := Time.get_ticks_msec(); var out := {}; for way: String in ["without", "with"]: if a_.get("only", way) == way: out[way] = run(who, way == "with")
	print("\n%s, seed %s%s%s, %.0f s" % [who, a_.get("seed", "5"), ", every step from the start" if a_.has("full") else "", ", every %s days" % a_.gap if a_.has("gap") else "", (Time.get_ticks_msec() - began) / 1000.0])
	print("| day | pass | step | income a second | gold in all | rank | training bought | strengths | raids | attacks | materials | worth | guild coins | ranking points |\n|" + "---|".repeat(14)); var more := []
	for i in out.values()[0].rows.size(): for way: String in out:
		var r: Dictionary = out[way].rows[i]; print("| %d | %s | %d | %s | %s | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % [r.day, way, r.step, Game.fmt(r.rate), Game.fmt(r.life), r.rank, r.training, r.strengths, r.wins, r.hits, r.materials, r.best, r.coins, r.ranking])
		if way == "with" and out.size() == 2: for k: String in RAID: var a: float = out.without.rows[i][k]; if float(r[k]) > a * 1.01 + 0.001: more.append("day %d %s +%.1f%%" % [r.day, k, 100.0 * (r[k] / maxf(1.0, a) - 1.0)])
	for way: String in out: print("%s: a step of the pass on day %s; %d points on day %d, so the last one on about day %d" % [way, " ".join(out[way].steps.values().map(func(x: float) -> String: return "%.1f" % x)), out[way].rows[-1].points, out[way].rows[-1].day, roundi(TownPass.top() / maxf(1.0, out[way].rows[-1].points) * out[way].rows[-1].day)])
	for way: String in out: var w: Dictionary = out[way]; var e: Array = w.from; print("%s: %d points from quests (%d quests), %d from own goals, %d from raids, %d from first visits and town events" % [way, e[1], w.quests, e[2], e[3], e[0] - e[1] - e[2]])
	print("RESULT higher with the pass: ", ", ".join(more) if not more.is_empty() else "nothing"); quit()


func run(who: String, with_: bool) -> Dictionary:
	Store.one = Bought.new() if with_ else Store.new(); var p := Player.new(data, int(a_.get("seed", "5"))); var days := int(a_.get("days", "30")); var gap := int(a_.get("gap", "1"))
	if a_.has("full"): p.town.points = TownPass.top(); for n in range(1, TownPass.size() + 1): p.town.took[n] = true
	if a_.has("full"): p.town._changed()
	for day in days:
		if day % gap == 0:
			for i in VISITS[who].size(): var v: Array = VISITS[who][i]; p.to(MONDAY + day * 86400.0 + float(v[0]) * 3600.0); p.g.visit(); p.play(float(v[1]) * 60.0 if day > 0 or i > 0 else 1800.0, 5.0 if day == 0 else 20.0 if day < 8 else 60.0)
		p.to(MONDAY + (day + 1) * 86400.0); if (day + 1) % EVERY == 0: p.note()
	var out := {rows = p.rows, steps = p.steps, from = range(5).map(func(c: int) -> int: return p.town.days.values().reduce(func(a: int, e: Array) -> int: return a + int(e[c]), 0)), quests = p.g.shifts_worked}; p.g.let_go(); return out
