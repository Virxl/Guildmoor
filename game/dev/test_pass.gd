extends SceneTree
## The Town pass: godot --headless --path . --script res://dev/test_pass.gd
var n := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", what)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
const START := 1798459200.0          # a Monday, 12:00 UTC
const DAY := 86400.0
## The clock is what the test says it is.
class Still extends Game:
	func now() -> float: return skip
class Fake extends Store:
	var there := false; var mine := false
	func open() -> bool: return there or mine
	func owns(p: String) -> bool: return p == "pass_1" and mine
	func price(p: String) -> String: return "5.99" if there and p == "pass_1" else ""
	func state(p: String) -> String: return "none" if p != "pass_1" else "owned" if mine else "buy" if there else "none"
	func turn(x: bool) -> void: mine = x; changed.emit()
var shop := Fake.new()
func town(road := true) -> Game:
	var g := Still.new(data); g.path = "user://test_pass.json"; g.skip = START; g.reset(); g.made = true; g.last_seen = START; g.last_touch = START; g.started = START; g.met.append("grown"); g.heights = 13
	for k in 12: g.rules.lv[k] = 20
	g.rules.best = 11; g.rules.life = 1e8; g.rules.bank = 1e8; if road: g.road.append({n = 0, star = 1, cash = 1.0, bags = 0, at = START, first = true, part = 1.0, drops = []})
	(g.feature("goals") as Goals).look(); g.boosts(); return g
func f(g: Game) -> TownPass: return g.feature("pass")
func at(g: Game, day: float) -> void: g.skip = START + day * DAY; g.visit(); g.advance(g.now()); g.skip += 1.0; g.advance(g.now())        # and a second later: a clock that was put back starts from there
func away(g: Game, day: float) -> void: g.skip += 400.0; g.advance(g.now()); g.skip = START + day * DAY; g.advance(g.now())        # nobody has clicked for more than five minutes
func again(g: Game) -> Game: var h := Still.new(data); h.path = g.path; h.skip = g.skip; ok(h.load_save(), "it loads"); return h
func full(t: TownPass) -> void: t.points = TownPass.top(); t._changed()


func _init() -> void:
	Store.one = shop; _table(); _points(); _saving_up(); _clock(); _others(); _free(); _buying(); _fair(); _saves(); _memory()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(mini(bad, 1))


## pass.json: every step has something, every look is one that exists, and the caps hold.
func _table() -> void:
	ok(TownPass.size() == 30 and TownPass.top() == 3000, "30 steps of 100 points"); var looks := 0; var bonus := {}
	for i in range(1, 31):
		var a := TownPass.gift(i); var b := TownPass.paid(i); ok(a.size() == 1 and (float(a.get("gold", 0)) > 0.0 or int(a.get("mats", 0)) > 0 or a.has("look")), "step %d: something for everybody" % i)
		if b.has("look"): looks += 1
		if b.has("bonus"): bonus[b.bonus] = int(bonus.get(b.bonus, 0)) + 1; ok(TownPass.bonus_words(b.bonus).all(func(s: String) -> bool: return s != "" and not s.contains("%s")), "step %d in words: %s" % [i, TownPass.bonus_words(b.bonus)])
		if a.has("gold"): ok(float(a.gold) <= 60.0, "small gifts of gold")
	var on := {}; for k: String in TownPass.data.looks:
		var s := int(TownPass.data.looks[k]); ok(s >= 1 and s <= 30 and not on.has(s), "%s has a step of its own" % k); on[s] = k; ok(TownPass.look_words(k).all(func(w: String) -> bool: return w != "" and w != k), "words for " + k)
	for b: Array in TownPass.data.bonuses: ok(not on.has(int(b[1])), "step %d has one paid thing" % int(b[1])); on[int(b[1])] = b[0]
	ok(looks >= 14 and int(bonus.income) == 5, "%d looks and %s" % [looks, bonus]); ok(int(bonus.income) * float(TownPass.num.income) / 100.0 <= TownPass.MOST_INCOME and TownPass.MOST_INCOME <= 0.20, "income stays under the cap")
	if FileAccess.file_exists("res://play/looks.json"):        # LOOKS writes the same steps there
		var l: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://play/looks.json")); l = l.looks if l is Dictionary and l.has("looks") else l.list if l is Dictionary and l.has("list") else l
		if l is Array: for x: Variant in l: if x is Dictionary and str(x.get("from", "")).begins_with("pass_1:"): ok(int(TownPass.data.looks.get(x.id, 0)) == int(str(x.from).get_slice(":", 1)), "looks.json and pass.json agree about %s: %s, %s" % [x.id, x.from, TownPass.data.looks.get(x.id)])


func _points() -> void:
	var g := town(false); var t := f(g); at(g, 0.1); ok(not t.open() and t.points == 0 and not t.mark("goals"), "nothing before the first raid"); g.let_go()
	g = town(); t = f(g); ok(t.open() and t.left() == 100, "a new one begins with the room of one day: %d" % t.left()); at(g, 0.01); ok(t.points == 20 and t.left() == 80, "the first visit"); at(g, 0.05); ok(t.points == 20, "counts once a day")
	t.shifts(3); ok(t.points == 26, "a quest is 2"); t.shifts(100); ok(t.points == 60 and t.left(TownPass.COLS.quest) == 0 and t.left() == 40, "up to 40 a day: %d" % t.points)
	t.add("goal"); ok(t.points == 65, "a goal is 5"); t.add("goal", 50); ok(t.points == 75, "up to 15 a day"); t.add("event"); t.add("event"); ok(t.points == 100 and t.left() == 0 and t.reached() == 1, "the day is full: %d" % t.points); t.add("event"); ok(t.points == 100, "and gives no more")
	t.raided({part = 0.4}); ok(t.points == 140, "a raid comes on top"); t.raided({part = 0.0}); ok(t.points == 140, "without a part in it nothing"); t.raided({part = 1.0}); t.raided({part = 1.0}); t.raided({part = 1.0}); ok(t.points == 180, "two in a week: %d" % t.points); t.rebuilt(); ok(t.points == 220, "a prestige too"); ok(t.left() == 0, "neither uses up the room of the day")
	at(g, 3.0); t.raided({part = 1.0}); ok(t.left(TownPass.COLS.raid) == 0, "still the same week"); var p := t.points; at(g, 7.1); p = t.points; t.raided({part = 1.0}); ok(t.points == p + 40, "a week later raids count again")
	t.points = 2990; t.rebuilt(); ok(t.points == 3000 and t.reached() == 30 and t.full(), "it ends with the last step"); t.shifts(5); ok(t.points == 3000 and t.reached() == 30, "and stays there"); g.let_go()


func _saving_up() -> void:
	var g := town(); var t := f(g); at(g, 0.0); t.add("event", 9); ok(t.left() == 0, "a full day"); at(g, 2.0); ok(t.left() == 180, "two days later there is room for both: %d" % t.left()); t.add("event", 99); ok(t.points == 300, "and nothing was lost by staying away: %d" % t.points)
	at(g, 40.0); ok(t.left() == 680, "never more than seven days: %d" % t.left()); t.shifts(1000); ok(t.points == 300 + 20 + 280, "quests catch up as well: %d" % t.points); t.add("event", 1000); ok(t.points == 1000 and t.left() == 0, "seven days in one"); at(g, 41.0); ok(t.left() == 80, "then a day is a day again"); g.let_go()
	g = town(); t = f(g); at(g, 0.0); away(g, 1.0); away(g, 2.0); ok(t.points == 20, "a game that is only open is no visit: %d" % t.points); g.let_go()


func _clock() -> void:
	var g := town(); var t := f(g); at(g, 0.0); t.add("event", 99); ok(t.points == 100, "a full day"); at(g, 30.0); t.add("event", 99); ok(t.points == 800, "a clock put forward gives what waiting gives: %d" % t.points)
	at(g, 0.2); t.add("event", 99); t.shifts(50); ok(t.points == 800 and t.left() == 0, "put back: today is used up"); at(g, 30.2); t.add("event", 99); ok(t.points == 800, "and forward again: nothing twice"); at(g, 1.0); ok(t.left() == 80, "the days that are really still to come have their room: %d" % t.left()); t.add("event", 99); ok(t.points == 900, "one of them"); at(g, -400.0); t.add("event", 99); ok(t.points <= 1000, "far back there is one day at most: %d" % t.points); var p := t.points; at(g, -400.1); t.add("event", 99); ok(t.points - p <= 100, "and the same day only once")
	for i in 3: at(g, 30.0); t.add("event", 99); at(g, 0.0); t.add("event", 99)
	ok(t.points - p <= 100, "to and fro gives nothing: %d after %d" % [t.points, p]); g.let_go()
	g = town(); t = f(g); for i in 200: at(g, i); t.add("event", 99)
	ok(t.days.size() <= TownPass.KEPT and t.closed > 0, "only so many days are kept"); t.points = 0; at(g, 10.0); t.add("event", 99); for i in 5: t.raided({part = 1.0})
	ok(t.points == 0 and t.left(TownPass.COLS.raid) == 0, "a day long past is closed, for raids as well: %d" % t.points); g.let_go()
	g = town(); t = f(g); at(g, 9.0e4); ok(t.points == 40 or t.points == 20, "centuries: %d" % t.points); at(g, 1.0); t.add("event", 99); ok(t.points >= 100, "and afterwards it goes on"); g.let_go()


## Your own goals and those of the town event are counted when they are done, once.
func _others() -> void:
	var g := town(); var t := f(g); at(g, 0.0); var goals: Goals = g.feature("goals"); var p := t.points; ok(not goals.ready().is_empty(), "goals wait"); goals.collect(goals.ready()[0].id); at(g, 0.01); ok(t.points > p and t.points <= p + 15, "collecting a goal counts: %d" % (t.points - p)); goals.collect_all(); at(g, 0.02); ok(t.points == p + 15, "up to 15 a day, however many there are")
	var h := again_(g); ok(f(h).met == t.met and f(h).points == t.points, "a game that is loaded does not count old goals again"); at(h, 0.03); ok(f(h).points == t.points, "nor a moment later"); h.let_go()
	var fest: Festival = g.feature("festival"); ok(not fest.on.is_empty(), "there is an event"); p = t.points; for i in 3: fest.done[i] = fest.need(i)
	at(g, 0.04); ok(t.points == p + 45, "three goals of it: %d" % (t.points - p)); fest.collect_all(); at(g, 0.05); ok(t.points == p + 45, "once"); h = again_(g); at(h, 0.06); ok(f(h).points == t.points, "not again after loading"); h.let_go()
	var s := fest.slot; at(g, 8.0); ok(fest.slot > s, "another event"); p = t.points; at(g, 0.1); at(g, 0.2); ok(t.points == p, "the clock put back does not bring the old goals again: %d" % (t.points - p)); g.let_go()
func again_(g: Game) -> Game: ok(g.save(), "saved"); return again(g)


func _free() -> void:
	shop.there = false; shop.turn(false); var g := town(); var t := f(g); at(g, 0.0); ok(not t.mark("goals") and t.collect(1).is_empty(), "nothing to collect yet"); t.points = 1050; t._changed(); ok(t.waiting().size() == 10 and t.mark("goals") and t.mark("pass"), "ten steps wait"); ok(not t.offered(), "without a shop nobody hears of a paid side")
	var life := g.rules.life; var pay := t.gold(1); var x := t.collect(1); ok(pay > 0.0 and is_equal_approx(x.gold, pay) and is_equal_approx(g.rules.life, life + pay) and is_equal_approx(pay, (g.feature("guild") as Guild).goal_gold(20.0)), "gold is minutes of income"); ok(t.collect(1).is_empty() and t.collect(11).is_empty() and t.collect(0).is_empty() and t.collect(-3).is_empty(), "once, and only what is reached")
	var arm: Armory = g.feature("armory"); var m := t.material(); var had := arm.count(m); x = t.collect(2); ok(x.mat == m and arm.count(m) == had + int(TownPass.gift(2).mats), "materials: %d %s" % [x.n, m]); ok(not t.gives("name_blue"), "a free look is yours when you take it"); var got := t.collect_all(); ok(got.size() == 8 and t.waiting().is_empty() and t.gives("name_blue"), "then it is"); ok(t.said(got).contains("gold") and t.said(got).contains("blue name"), "in words: " + t.said(got)); ok(t.said([]) == "" and t.said([{}]) == "", "nothing says nothing")
	ok(not t.gives("trim_leaves") and t.rate_factor(0) == 1.0 and t.training_factor() == 1.0, "nothing of the paid side"); ok(not t.gives("no_such_look") and not t.gives(""), "and no look that is not in it"); g.let_go()


func _buying() -> void:
	shop.there = true; shop.turn(false); var g := town(); var t := f(g); at(g, 0.0); ok(t.offered() and not t.own() and not t.mark("goals"), "it can be bought, and nothing points to it"); t.points = 900; t._changed(); t.collect_all(); var rate := g.rules.rate(); var bank := g.rules.bank; var hours := g.rules.full_hours; ok(is_equal_approx(t.rate_factor(0), 1.0), "reached is not owned")
	shop.turn(true); ok(t.own() and t.gives("trim_leaves") and t.gives("town_lamps") and not t.gives("trim_moon"), "bought late: everything up to the step, at once"); ok(is_equal_approx(t.income(), 0.04) and is_equal_approx(g.rules.rate(), rate * 1.04), "+2%% twice: %f" % (g.rules.rate() / rate)); ok(g.rules.bank == bank, "no gold comes with it"); ok(not t.mark("goals"), "nothing to click on for it")
	shop.turn(false); ok(not t.own() and not t.gives("trim_leaves") and is_equal_approx(g.rules.rate(), rate) and t.training_factor() == 1.0 and t.away() == 0.0 and is_equal_approx(g.rules.full_hours, hours), "a refund takes all of it: %s" % [[t.own(), g.rules.rate() / rate, t.training_factor(), t.away()]]); ok(t.points == 900 and t.took.size() == 9 and t.gives("name_blue") == false, "the steps and what was free stay")
	shop.turn(true); full(t); ok(is_equal_approx(t.income(), 0.10) and t.gives("chest_golden") and is_equal_approx(g.rules.rate(), rate * 1.10), "bought again, and at the end: +10%"); ok(is_equal_approx(g.rules.full_hours, hours + 8.0), "and full income for 8 hours more away"); t._sum.income = 99; ok(t.income() == TownPass.MOST_INCOME, "never more than 20%, whatever is written there"); t._changed()
	# two characters on this device
	var h := town(); var u := f(h); ok(u.own() and u.reached() == 0 and not u.gives("trim_leaves") and u.income() == 0.0, "another character has the paid side too, but its own steps"); u.points = 250; u._changed(); ok(u.gives("trim_leaves") and u.points == 250 and t.points == 3000, "and both go their own way"); shop.turn(false); ok(not t.own() and not u.own(), "a refund reaches both"); g.let_go(); h.let_go()


## What raids are made of is the same with the pass and without.
func _fair() -> void:
	shop.turn(false); var a := town(); var b := town(); shop.turn(true); shop.turn(false); full(f(a)); shop.turn(true); b.features.erase(f(b)); b.boosts(); a.boosts(); var x := f(a)
	ok(is_equal_approx(a.rules.rate() / b.rules.rate(), 1.0 + x.income()), "more income"); var ra: Raid = a.feature("raid"); var rb: Raid = b.feature("raid")
	for bar in 3: ok(ra.cost(bar) / rb.cost(bar) >= a.rules.rate() / b.rules.rate() - 1e-9, "training takes at least as many minutes: %f" % (ra.cost(bar) / rb.cost(bar) / (a.rules.rate() / b.rules.rate()))); ok(ra.have(bar) == rb.have(bar) and x.raid_points(bar) == 0, "and strength is the same")
	ok(is_equal_approx(ra.cost(0) / rb.cost(0), x.training_factor()) and is_equal_approx(a.training, x.training_factor()), "the factor arrives: %f" % x.training_factor()); ok(x.material_factor() == 1.0 and x.price_factor(3) == 1.0 and x.shift_factor() == 1.0 and x.click_factor() == 1.0, "nothing else is changed: no materials, no prices")
	for g: Game in [a, b]: (g.feature("goals") as Goals).top.rate = 0.0; (g.feature("guild") as Guild).top = 0.0; (g.feature("guild") as Guild).create("Iron", 0, 0); g.rules.bank = 1e30; var r: Raid = g.feature("raid"); if r.due(): r.start(0)
	ok(absf((ra.supply_price(0) / a.rules.rate()) / (rb.supply_price(0) / b.rules.rate()) - 1.0) < 1e-6, "supplies take the same minutes of income"); var ha: Hall = a.feature("hall"); var hb: Hall = b.feature("hall"); ok(absf((ha.price(0) / a.rules.rate()) / (hb.price(0) / b.rules.rate()) - 1.0) < 1e-6, "and so do donations"); ok(absf(((a.feature("armory") as Armory).price("weapon4") / a.rules.rate()) / ((b.feature("armory") as Armory).price("weapon4") / b.rules.rate()) - 1.0) < 1e-6, "and equipment"); a.let_go(); b.let_go(); shop.turn(false)


func _saves() -> void:
	shop.turn(true); var g := town(); var t := f(g); at(g, 0.0); t.shifts(7); t.raided({part = 1.0}); t.points = 730; t._changed(); t.collect(1); t.collect(3); var h := again_(g); var u := f(h)
	ok(u.points == t.points and u.took.keys() == [1, 3] and u.days.hash() == t.days.hash() and u.first == t.first and u.left() == t.left(), "the same after loading"); ok(is_equal_approx(h.rules.rate(), g.rules.rate()) and u.income() > 0.0, "with its bonuses"); at(h, 0.2); ok(u.points == t.points, "the visit of the day counts once"); h.let_go()
	var d := g.state(); d.play.erase("pass"); for p: String in [g.path, g.path + ".bak"]: var w := FileAccess.open(p, FileAccess.WRITE); w.store_string(JSON.stringify(d, "", true, true)); w.close()
	h = again(g); u = f(h); ok(u.points == 0 and u.took.is_empty() and u.open() and u.income() == 0.0, "an older save begins at the start"); at(h, 0.3); ok(u.points == 20 and u.met >= 0, "and old goals are not counted: %d" % u.points); h.let_go()
	for q: Variant in [{}, {points = "x", took = 5, days = {}, first = [], closed = null, events = 3, met = "a"}, {points = -9e99, took = [NAN, "a", -1, 2, 99], days = [1, [2], [NAN, 1, 1, 1, 1, 1], ["a", "b", {}, [], null, 7]], first = -5, closed = 1e300, events = ["x", 1e300, null], met = 1e300}, {points = 1e300, took = [1, 1, 30, 31, 1e300], days = [[1e300, 1e300, 1e300, 1e300, 1e300, 1e300]], first = 1e300}, {points = NAN}]:
		u = f(town()); u.from_dict(q); ok(u.points >= 0 and u.points <= 3000 and u.took.keys().all(func(x: Variant) -> bool: return x is int and x >= 1 and x <= u.reached()), "damaged: %s" % [q]); ok(u.left() >= 0 and u.left() <= 700 and u.left(TownPass.COLS.raid) >= 0, "damaged room"); at(u.game, 0.1); u.shifts(2); u.collect_all(); u.game.boosts(); ok(is_finite(u.game.rules.rate()) and u.game.rules.rate() > 0.0 and JSON.parse_string(JSON.stringify(u.to_dict())) is Dictionary, "and it goes on"); u.game.let_go()
	ok(JSON.stringify(_long().to_dict()).length() < 4000, "after a year it takes little room in the save"); g.let_go(); shop.turn(false)
func _long() -> TownPass:
	var g := town(); var t := f(g); for i in 365: at(g, i); t.shifts(30); t.add("goal", 4); t.add("event"); if i % 7 == 0: t.raided({part = 1.0}); t.points = mini(t.points, 2000)
	return t


## Nobody who is put away is kept by the shop, which outlives everybody.
func _memory() -> void:
	shop.turn(true); var g := town(); var had := shop.changed.get_connections().size(); var w: WeakRef = weakref(f(g)); ok(had > 0, "it listens to the shop"); g.let_go(); ok(shop.changed.get_connections().size() == had - 1, "and stops"); g = null; ok(w.get_ref() == null, "a character that is put away leaves the memory"); shop.turn(false); shop.turn(true); ok(true, "a purchase after that harms nobody")
	g = town(); g.use("user://test_pass_2.json"); ok(shop.changed.get_connections().filter(func(c: Dictionary) -> bool: return (c.callable as Callable).get_object() == f(g)).size() == 1, "after a change of character it listens once"); g.let_go()
