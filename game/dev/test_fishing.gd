extends SceneTree
## Fishing, golden pets and New Year: godot --headless --path . --script res://dev/test_fishing.gd
var n := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", what)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func town(open := true) -> Game:
	var g := Game.new(data); g.path = "user://test_fishing.json"; g.reset(); g.made = true; g.started = g.now(); g.last_seen = g.now(); g.last_touch = g.last_seen
	for k in (12 if open else 11): g.rules.lv[k] = 10
	g.rules.best = 11 if open else 10; g.yard_high = g.rules.best; g.boosts(); g.rules.rate(); (g.feature("fishing") as Fishing).rng.seed = 11; return g
func f(g: Game) -> Fishing: return g.feature("fishing")
## Somebody at the line. how: "hold" never lets go, "watch" lets go when it turns red, "good" also when the fish runs. Says [end, seconds].
func reel(x: Fishing, how: String) -> Array:
	var l := x.cast(); if l == null: return ["none", 0.0]
	var t := 0.0; while l.state != "bite" and t < 20.0: l.step(0.02, false); t += 0.02
	l.pull(); t = 0.0; var eases := false
	while not l.over() and t < 90.0:
		if l.strain > 0.68: eases = true
		elif l.strain < 0.25: eases = false
		l.step(0.02, how == "hold" or (not eases and (how == "watch" or not l.runs))); t += 0.02
	if l.state == "caught": x.land(l.catch_)
	return [l.state, t, l.catch_]

func _init() -> void:
	# when it opens
	var g := town(false); var x := f(g); ok(not x.open() and x.cast() == null, "closed before the Fishing dock"); ok(data.stations[int(Fishing.num.business)].name == "Fishing dock", "it is that business"); g = town(); x = f(g); ok(x.open() and x.bait == 10.0, "open with it, and the box is full")
	g.rules.best = 0; ok(x.open(), "and it stays open after a prestige")
	# the list
	ok(Fishing.all.size() == 24, "24 fish"); var ids := {}
	for w in Fishing.waters.size():
		var here := Fishing.of(w); ok(here.size() == 6 and here.filter(func(q: Dictionary) -> bool: return int(q.rare) == 2).size() == 1, "%s has six, one of them rare" % Fishing.waters[w].name); ok(w == 0 or Fishing.waters[w].level > Fishing.waters[w - 1].level, "one water after the other")
	for q: Dictionary in Fishing.all: ids[q.name] = 1; ok(q.kg[0] < q.kg[1] and q.look.size() == 6, q.name + " is complete")
	ok(ids.size() == 24, "no name twice")
	# bait
	x.bait = 0.0; ok(x.cast() == null, "no bait, no throw"); x.passed(360.0, true); ok(is_equal_approx(x.bait, 1.0), "one more after six minutes"); x.passed(1.0e6, false); ok(x.bait == x.room() and x.next() == 0.0, "never more than fit"); var l := x.cast(); l.pull(); ok(l.state == "early" and x.bait == x.room(), "too early costs nothing")
	l = x.cast(); while l.state == "wait": l.step(0.05, false)
	while l.state == "bite": l.step(0.05, false)
	ok(l.state == "wait" and l.missed == 1 and x.bait == x.room(), "nor does a missed bite, and it bites again")
	# what a fish gives
	var was := g.rules.life; var perch := Fishing.by_id("perch"); var rate := g.rules.rate(); var r := x.land({fish = perch, kg = 0.5, u = 0.5}); ok(r.new and not r.best and is_equal_approx(r.gold, rate * 60.0 * 1.1) and g.rules.life > was, "a perch pays about a minute"); ok(is_equal_approx(x.rate_factor(0), 1.01) and g.rules.rate() > rate, "and every new kind a little for good")
	r = x.land({fish = perch, kg = 0.4, u = 0.4}); ok(not r.new and not r.best and x.have.perch == [2, 0.5], "a lighter one changes nothing"); r = x.land({fish = perch, kg = 0.9, u = 0.8}); ok(r.best and x.have.perch == [3, 0.9], "a heavier one does"); x.bait = 1.0; r = x.land({fish = {}, kg = 0.0, u = 0.0}); ok(r.boot and x.bait == 4.0 and x.gain() == 1, "a boot gives bait back")
	# waters
	ok(not x.go(1) and x.water == 0, "the lake is closed at first"); x.xp = Fishing.start_of(5); ok(x.level() == 5 and x.go(1) and x.water == 1, "open from level 5"); x.xp = Fishing.start_of(5) - 0.5; r = x.land({fish = perch, kg = 0.2, u = 0.1}); ok(r.up == 5, "a new level is said"); x.xp = 1.0e6; ok(x.level() == 20 and x.share() == 1.0 and x.room() == 15, "the top")
	# how the fight goes: anybody lands the small ones of the river, and the hard ones ask for a light hand
	for how: Array in [["river, new, good", 0, 1, "good"], ["river, new, watch", 0, 1, "watch"], ["river, new, hold", 0, 1, "hold"], ["cave, 15, good", 3, 15, "good"], ["cave, 15, watch", 3, 15, "watch"], ["cave, 15, hold", 3, 15, "hold"]]:
		var won := 0; var time := 0.0; var long := 0.0; var many := 250
		for i in many: x.xp = Fishing.start_of(how[2]); x.water = how[1]; x.bait = 5.0; var e := reel(x, how[3]); if e[0] == "caught": won += 1; time += e[1]; long = maxf(long, e[1])
		var part := won / float(many); print("  %s: %d%% landed, %.1f s on average, longest %.1f" % [how[0], roundi(part * 100.0), time / maxf(1.0, won), long])
		if how[3] == "good": ok(part > 0.98, "with a light hand nothing gets away")
		if how[3] == "watch": ok(part > 0.80, "watching the colour is enough")
		if how[3] == "hold" and how[1] == 0: ok(part > 0.25 and part < 0.85, "holding on works for some")
		if how[3] == "hold" and how[1] == 3: ok(part < 0.25, "but not for the strong ones")
		if won > 0: ok(time / won > 3.0 and time / won < 14.0 and long < 45.0, "a fight has the right length")
	# how long until the book is full, with 25 throws a day
	var days := []
	for run in 20:
		var h := town(); var y := f(h); y.rng.seed = run; var day := 0
		while y.have.size() < 24 and day < 200:
			day += 1
			for i in 25:
				var w := 0; for j in 4: if y.reached(j) and (w == 0 or Fishing.of(w).all(func(q: Dictionary) -> bool: return y.have.has(q.id)) or Fishing.of(j).any(func(q: Dictionary) -> bool: return not y.have.has(q.id))): w = j
				for j in 4: if y.reached(j) and Fishing.of(j).any(func(q: Dictionary) -> bool: return not y.have.has(q.id)): w = j; break
				y.water = w; y.land(y.pick())
		days.append(day); h.let_go()
	days.sort(); print("  the whole book after %d to %d days, half of all by day %d" % [days[0], days[-1], days[10]]); ok(days[10] > 8 and days[-1] < 60, "the book takes a few weeks")
	var pay := 0.0; x.dry.clear(); for i in 4000: var c := x.pick(); if not c.fish.is_empty(): pay += Fishing.pays(c.fish, c.u) / 4000.0; x.dry.cave = 0 if int(c.fish.rare) == 2 else int(x.dry.get("cave", 0)) + 1
	print("  a throw in the %s pays %.1f minutes" % [Fishing.waters[x.water].name, pay]); ok(pay < 5.0, "it helps, and the town still earns most")
	x.water = 0; x.dry = {river = 34}; var big := x.pick(); ok(int(big.fish.rare) == 2 and x.dry.river == 27, "the rare one comes for certain, and a lost one does not block the water")
	# the otter
	var p: Pets = g.feature("pets"); x.caught = 59; p.look(); ok(not p.has("otter"), "not yet"); x.caught = 60; p.look(); ok(p.has("otter") and p.how(Pets.pet("otter")) == "Catch 60 fish", "an otter comes after 60 fish")
	# gold
	p.gild("otter"); ok(not p.gold.has("otter"), "a young pet can't wear gold"); p.have.otter = Pets.most(); p.gild("otter"); ok(p.gold.has("otter"), "a grown one can")
	# saves
	x.dry = {river = 12}; x.water = 0; x.bait = 3.5; p._add_up(); g.boosts(); ok(g.save(), "saved"); var again := Game.new(data); again.path = g.path; ok(again.load_save(), "and loaded"); ok(x.have.keys().all(func(k: String) -> bool: return f(again).have[k][0] == x.have[k][0] and is_equal_approx(f(again).have[k][1], x.have[k][1])) and f(again).have.size() == x.have.size() and f(again).caught == 60, "the fish are there"); ok(absf(f(again).bait - 3.5) < 0.01 and f(again).dry.river == 12, "and the bait: %.3f" % f(again).bait); ok(is_equal_approx(again.rules.rate(), g.rules.rate()), "and what they give: %s, %s, %s" % [again.rules.rate(), g.rules.rate(), g.features.filter(func(q: Feature) -> bool: return q.rate_factor(0) != again.feature(q.id()).rate_factor(0)).map(func(q: Feature) -> String: return "%s %s %s" % [q.id(), q.rate_factor(0), again.feature(q.id()).rate_factor(0)])]); ok((again.feature("pets") as Pets).gold.has("otter"), "the gold too")
	for d: Variant in [{}, {bait = "x", have = 5, xp = {}, water = "a", dry = []}, {bait = -9e99, have = {perch = [1], roach = "no", cow = [1, 1.0], trout = [-5, 1e300]}, xp = NAN, water = 99, dry = {river = 1e300}, caught = -4}, {bait = 1e300, water = 3, xp = -1.0}]:
		var y := f(town()); y.from_dict(d); y.passed(1.0, true); ok(y.bait >= 0.0 and y.bait <= y.room() and y.water == 0 and not y.have.has("cow") and y.have.values().all(func(q: Array) -> bool: return q[0] >= 1 and q[1] < 10.0) and is_finite(y.xp), "damaged data: %s" % [d])
	# The walkthrough loads a save, so its simulated time must always be ahead.
	var late := Time.get_unix_time_from_datetime_string("2028-12-31T23:59:59")
	for date in ["01-01T20:00:00", "02-01T12:00:00", "12-31T20:00:00"]:
		ok(preload("res://dev/shot_menus.gd").next_year(late, date) == Time.get_unix_time_from_datetime_string("2029-" + date), "walkthrough date " + date)
	# New Year
	var at := func(s: String) -> float: return Time.get_unix_time_from_datetime_string(s)
	for q: Array in [["2026-12-19T23:59:00", false, false, false], ["2026-12-20T00:00:00", true, false, false], ["2026-12-30T00:00:00", true, true, false], ["2026-12-31T00:00:00", true, true, true], ["2027-01-06T23:59:00", true, true, true], ["2027-01-07T00:00:00", false, false, false], ["2027-07-01T00:00:00", false, false, false]]:
		ok(NewYear.within("winter", at.call(q[0])) == q[1] and NewYear.within("show", at.call(q[0])) == q[2] and NewYear.within("gift", at.call(q[0])) == q[3], "the dates at " + q[0])
	var y: NewYear = g.feature("newyear"); g.skip = at.call("2026-12-31T10:00:00") - Time.get_unix_time_from_system(); ok(not y.ready(), "nothing before the first raid"); g.road.append({n = 0, star = 1, cash = 1.0, bags = 0, at = g.now(), first = true, part = 1.0, drops = []}); was = g.rules.life; x.bait = 0.0; ok(y.ready() and y.take() > 0.0 and is_equal_approx(g.rules.life - was, g.rules.rate() * 3.0 * 3600.0) and x.full(), "three hours of gold and all the bait"); ok(not y.ready() and y.take() == 0.0, "once")
	g.skip += 3 * 86400.0; ok(not y.ready(), "also in January"); g.skip += 362 * 86400.0; ok(y.ready(), "and again a year later")
	print("RESULT %d checks, %d failed" % [n, bad]); quit(mini(bad, 1))
