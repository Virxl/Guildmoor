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
	Store.one = shop; _table(); _fairness(); _points(); _depths(); _gifts(); _lasting(); _points_for_perks(); _older(); _saving_up(); _clock(); _others(); _free(); _buying(); _fair(); _saves(); _memory()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(mini(bad, 1))


## pass.json: every step has something worth reading, every look is one that exists, and the caps hold.
const OLD := {trim_leaves = 1, town_flowers = 3, coat_scarf = 4, title_lantern = 6, chest_silver = 7, town_lamps = 9, name_blue = 10, trim_moon = 11, coat_hat = 12, coins_leaves = 14, chest_carved = 15, town_banners = 17, frame_lantern = 18, coins_stars = 19, trim_lantern = 21, coat_collar = 23, name_green = 24, town_fireflies = 25, title_host = 27, trim_flames = 29, chest_golden = 30}        # the steps until 0.25
const NEW := {trim_crystal = 31, trim_waves = 34, trim_snow = 41, trim_crown = 60, coat_bells = 35, coat_cape = 46, coat_crown = 54, town_fountain = 45, town_skylanterns = 50, town_market = 51, town_statue = 59, chest_crystal = 38, chest_royal = 58, coins_gems = 33, coins_snow = 43, name_violet = 48, name_rose = 53, title_delver = 36, title_crown = 56, frame_crystal = 40, frame_royal = 57}
const BONUS := [["income", 2], ["away", 5], ["income", 8], ["away", 13], ["income", 16], ["away", 20], ["income", 22], ["away", 26], ["income", 28]]
func _table() -> void:
	ok(TownPass.size() == 60 and TownPass.top() == 6000 and TownPass.chapters() == 6 and int(TownPass.num.step) == 100 and int(TownPass.num.a_day) == 100, "60 steps of 100 points, six chapters, 100 a day"); var many := {}; var ends := {}; var paid := 0; var bonus := {}
	for i in range(1, 61):
		var a := TownPass.gift(i); var b := TownPass.paid(i); paid += int(not b.is_empty()); ok(not a.is_empty() and a.keys().all(func(k: String) -> bool: return a[k] is String and a[k] != "" if k in ["look", "lasting"] else a[k] is float and a[k] >= 1.0 and TownPass.data.gifts.has(k)), "step %d: something for everybody: %s" % [i, a])
		var w := TownPass.gift_words(a); ok(w.size() >= 2 and w[0] != "" and w[1] != "" and not str(w[0]).contains("%d"), "step %d in words: %s" % [i, w]); for k: String in a: many[k] = int(many.get(k, 0)) + 1
		if b.has("bonus"): bonus[b.bonus] = int(bonus.get(b.bonus, 0)) + 1; ok(TownPass.bonus_words(b.bonus).all(func(s: String) -> bool: return s != "" and not s.contains("%s")), "step %d in words: %s" % [i, TownPass.bonus_words(b.bonus)])
		ok(a.has("lasting") == (i % 10 == 0), "step %d: a lasting perk only at the end of a chapter" % i); if a.has("lasting"): ends[a.lasting] = i; ok(float(TownPass.num.lasting.get(a.lasting, 0)) > 0.0, "%s has a number" % a.lasting)
		if a.has("gold"): ok(float(a.gold) >= 120.0 and float(a.gold) <= 360.0, "hours of gold, not minutes and not days")
		if a.has("mats"): ok(int(a.mats) >= 30, "enough to finish something")
	print("free: ", many, "  paid: ", paid); ok(int(many.gold) <= 8, "at most 8 steps of gold: %d" % many.gold); ok(int(many.mats) + int(many.gems) <= 10, "at most 10 of materials: %d" % (int(many.mats) + int(many.gems))); ok(many.size() >= 8, "at least 8 kinds: %d" % many.size()); ok(ends.size() == 6 and ends.has("depth_runs"), "six perks, each different: %s" % ends)
	for i in range(2, 61): ok(TownPass.gift(i).keys() != TownPass.gift(i - 1).keys(), "steps %d and %d are not the same" % [i - 1, i])
	ok(TownPass.data.chapters.all(func(c: Dictionary) -> bool: return c.name != "" and Color.html_is_valid(c.color)), "names and colours"); ok(TownPass.chapter(1) == 0 and TownPass.chapter(10) == 0 and TownPass.chapter(11) == 1 and TownPass.chapter(60) == 5 and TownPass.steps(5) == range(51, 61), "ten steps to a chapter")
	var on := {}; for k: String in TownPass.data.looks:
		var s := int(TownPass.data.looks[k]); ok(s >= 1 and s <= 60 and not on.has(s), "%s has a step of its own" % k); on[s] = k; ok(TownPass.look_words(k).all(func(w: String) -> bool: return w != "" and w != k), "words for " + k)
	for q: Dictionary in [OLD, NEW]: for k: String in q: ok(int(TownPass.data.looks.get(k, 0)) == int(q[k]), "%s is at step %d" % [k, q[k]])
	ok(TownPass.data.looks.size() == OLD.size() + NEW.size(), "and there is no other look"); var free := range(1, 61).filter(func(i: int) -> bool: return TownPass.gift(i).has("look")); ok(free == [10, 36, 43, 51] and free.all(func(i: int) -> bool: return on[i] == TownPass.gift(i).look), "four looks for everybody: %s" % [free])
	ok(TownPass.data.bonuses.size() == 9, "nine bonuses"); for i in 9: var b: Array = TownPass.data.bonuses[i]; ok(b[0] == BONUS[i][0] and int(b[1]) == BONUS[i][1] and not on.has(int(b[1])), "bonus %d stays where it is" % i)
	ok(paid >= 44, "%d of 60 steps have something on the paid side" % paid); ok(int(bonus.income) * float(TownPass.num.income) == 10.0 and TownPass.MOST_INCOME <= 0.20, "no more income than before")
	if FileAccess.file_exists("res://play/looks.json"):        # LOOKS writes the same steps there
		var l: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://play/looks.json")); l = l.looks if l is Dictionary and l.has("looks") else l.list if l is Dictionary and l.has("list") else l
		if l is Array: for x: Variant in l: if x is Dictionary and str(x.get("from", "")).begins_with("pass_1:"): ok(int(TownPass.data.looks.get(x.id, 0)) == int(str(x.from).get_slice(":", 1)), "looks.json and pass.json agree about %s: %s, %s" % [x.id, x.from, TownPass.data.looks.get(x.id)])


## The paid side has looks, income and time away, and nothing else. With all of it and nothing of the free side every other number of the game is the same.
func _fairness() -> void:
	for i in range(1, 61): var b := TownPass.paid(i); ok(b.keys().all(func(k: String) -> bool: return k == "look" or (k == "bonus" and b.bonus in ["income", "away"])), "step %d: %s" % [i, b])
	shop.turn(false); var a := town(); var b := town(); full(f(b)); shop.turn(true); f(a)._changed(); f(b)._changed(); var t := f(b)
	ok(t.took.is_empty() and t.income() > 0.0, "everything reached, nothing collected"); for k: String in TownPass.num.lasting: ok(t.lasting(k) == 0, "no lasting perk is bought: " + k)
	ok(t.perk_points() == 0 and (a.feature("perks") as Perks).earned() == (b.feature("perks") as Perks).earned() and a.rules.shift_room == b.rules.shift_room and a.rules.charges == b.rules.charges, "nor points for perks, nor quests"); ok((a.feature("clicks") as Clicks).levels.hash() == (b.feature("clicks") as Clicks).levels.hash() and (a.feature("armory") as Armory).have.hash() == (b.feature("armory") as Armory).have.hash() and (a.feature("trips") as Trips).to_dict().hash() == (b.feature("trips") as Trips).to_dict().hash(), "nor clicks, materials or expeditions")
	var da: Feature = a.feature("depths"); var db: Feature = b.feature("depths"); ok(JSON.stringify(da.to_dict()) == JSON.stringify(db.to_dict()) and (not da.has_method("cap") or da.call("cap") == db.call("cap")), "nor the Depths"); ok((a.feature("raid") as Raid).strengths() == (b.feature("raid") as Raid).strengths() and t.material_factor() == 1.0 and t.shift_factor() == 1.0 and t.click_factor() == 1.0, "nor strength"); a.let_go(); b.let_go(); shop.turn(false)


func _points() -> void:
	var g := town(false); var t := f(g); at(g, 0.1); ok(not t.open() and t.points == 0 and not t.mark("goals"), "nothing before the first raid"); g.let_go()
	g = town(); t = f(g); ok(t.open() and t.left() == 100, "a new one begins with the room of one day: %d" % t.left()); at(g, 0.01); ok(t.points == 20 and t.left() == 80, "the first visit"); at(g, 0.05); ok(t.points == 20, "counts once a day")
	t.shifts(3); ok(t.points == 26, "a quest is 2"); t.shifts(100); ok(t.points == 60 and t.left(TownPass.COLS.quest) == 0 and t.left() == 40, "up to 40 a day: %d" % t.points)
	t.add("goal"); ok(t.points == 65, "a goal is 5"); t.add("goal", 50); ok(t.points == 75, "up to 15 a day"); t.add("event"); t.add("event"); ok(t.points == 100 and t.left() == 0 and t.reached() == 1, "the day is full: %d" % t.points); t.add("event"); ok(t.points == 100, "and gives no more")
	t.raided({part = 0.4}); ok(t.points == 140, "a raid comes on top"); t.raided({part = 0.0}); ok(t.points == 140, "without a part in it nothing"); t.raided({part = 1.0}); t.raided({part = 1.0}); t.raided({part = 1.0}); ok(t.points == 180, "two in a week: %d" % t.points); t.rebuilt(); ok(t.points == 220, "a prestige too"); ok(t.left() == 0, "neither uses up the room of the day")
	at(g, 3.0); t.raided({part = 1.0}); ok(t.left(TownPass.COLS.raid) == 0, "still the same week"); var p := t.points; at(g, 7.1); p = t.points; t.raided({part = 1.0}); ok(t.points == p + 40, "a week later raids count again")
	t.points = 5990; t.rebuilt(); ok(t.points == 6000 and t.reached() == 60 and t.full(), "it ends with the last step"); t.shifts(5); ok(t.points == 6000 and t.reached() == 60, "and stays there"); g.let_go()


## The game of The Depths says add("depths") after a run with a new floor.
func _depths() -> void:
	var g := town(); var t := f(g); at(g, 0.0); ok(t.add("depths") == 15 and t.points == 35, "a run counts 15"); ok(t.add("depths") == 0 and t.left(TownPass.COLS.depths) == 0 and t.left() == 65, "once a day, and in the room of the day"); at(g, 1.0); ok(t.add("depths") == 15 and t.add("depths") == 0, "and again tomorrow")
	at(g, 4.0); t.add("depths", 9); ok(t.points == 20 * 3 + 15 * 5, "what was not used waits: %d" % t.points); var h := again_(g); ok(f(h).left(TownPass.COLS.depths) == 0 and f(h).add("depths") == 0 and f(h).points == t.points, "not again after loading"); h.let_go(); t.add("event", 99); ok(t.left() == 0 and t.points == 500, "never more than 100 a day together: %d" % t.points); g.let_go()


func at_step(g: Game, n: int) -> TownPass: var t := f(g); t.points = n * 100; t._changed(); return t
## Every kind of free reward does what it says, once.
func _gifts() -> void:
	shop.there = false; shop.turn(false); var g := town(); var t := at_step(g, 60); var r := g.rules; r.charges = 6.0; var x := t.collect(1); ok(x.quests == 5 and is_equal_approx(r.charges, 11.0), "quests go over the room there is: %s" % r.charges); g.save(); var h := again(g); ok(is_equal_approx(h.rules.charges, 11.0), "and are there after loading: %s" % h.rules.charges); h.let_go(); g.take_shifts(); r.charges = 99.0; ok(r.charges == 6.0, "the room is the same as before")
	var pets: Pets = g.feature("pets"); pets.have = {dog = 0.0, cat = 0.0}        # only these two: a quest can bring a rare one by chance
	pets.with = "dog"; t.collect(3); ok(pets.have.dog == 360.0 and pets.have.cat == 0.0 and pets.with == "dog", "six hours for the pet with you: %s" % pets.have); pets.have.dog = Pets.most() - 100.0; t.collect(9); ok(pets.have.dog == Pets.most() and pets.have.cat == 380.0 and pets.with == "dog", "what one has no room for goes to another: %s" % pets.have)
	for k in ["dog", "cat"]: pets.have[k] = Pets.most()
	ok(t.fits(18) == {gold = 180.0}, "with all of them grown it is gold: %s" % t.fits(18)); var life := r.life; x = t.collect(18); ok(x.gold > 0.0 and is_equal_approx(r.life, life + x.gold) and not x.has("pet"), "and is paid")
	var trips: Trips = g.feature("trips"); ok(trips.open() and trips.send(0, "camp", 3, ["dog"]) and trips.out[0].left == 28800.0, "an expedition of eight hours"); t.collect(5); ok(trips.ready(0) and trips.quick == 0, "is back at once"); ok(trips.collect(0).n > 0, "with all it brings"); t.collect(16); ok(trips.quick == 1, "with nobody out it waits"); h = again_(g); ok((h.feature("trips") as Trips).quick == 1, "also in the save"); h.let_go(); trips.send(0, "camp", 3, ["cat"]); ok(trips.ready(0) and trips.quick == 0, "for the next one"); trips.collect(0); trips.send(0, "camp", 3, ["cat"]); ok(not trips.ready(0), "and only for that")
	trips.maps.clear(); t.collect(8); ok(trips.maps.size() == 1, "a map: %s" % trips.maps); for p: Dictionary in Trips.places: trips.maps[p.id] = true
	ok(t.fits(23).has("gold"), "with every map it is gold")
	var c: Clicks = g.feature("clicks"); c.levels.luck = 4; t.collect(19); ok(c.level("luck") == 5, "a level of Lucky clicks"); c.levels.luck = 10; ok(t.fits(34).has("gold") and t.collect(34).gold > 0.0 and c.level("luck") == 10, "with all of them it is gold")
	var arm: Armory = g.feature("armory"); var m := t.material(); ok(m in arm.common(), "a material that quests bring: " + m); var had := arm.count(m); x = t.collect(2); ok(x.mat == m and arm.count(m) == had + 30, "materials"); arm.give(m, 5000); ok(t.material() != m, "then another one is needed more: " + t.material()); had = arm.count("gem"); t.collect(14); ok(arm.count("gem") == had + 6, "gems")
	var d: Feature = g.feature("depths"); if d.has_method("gift"): var runs: int = d.get("runs"); t.collect(13); ok(int(d.get("runs")) >= runs + 1, "a run in the Depths")
	if d.has_method("extra_pick"): var picks: int = d.get("picks"); t.collect(24); ok(int(d.get("picks")) == picks + 1, "a relic more")
	life = r.life; x = t.collect(4); ok(is_equal_approx(r.life, life + x.gold) and is_equal_approx(x.gold, (g.feature("guild") as Guild).goal_gold(120.0)), "two hours of gold"); for i in range(1, 61): if t.took.has(i): ok(t.collect(i).is_empty(), "step %d gives nothing twice" % i)
	x = {quests = 5}; ok(t.said([x]) == "You got 5 quests." and t.said([x, x, {quests = 1}]) == "You got 11 quests.", t.said([x])); var got := t.collect_all(); ok(t.waiting().is_empty() and t.took.size() == 60, "all of it"); ok(t.said(got).length() < 200 and t.said(got).ends_with(" and more."), "in a few words: " + t.said(got)); g.let_go()


## The six perks at the end of the chapters: each does what it says, for good.
func _lasting() -> void:
	shop.turn(false); var g := town(); var t := at_step(g, 60); var pets: Pets = g.feature("pets"); var trips: Trips = g.feature("trips"); pets.have = {dog = 0.0}; pets.with = "dog"; var room := g.rules.shift_room; var hours := g.rules.full_hours; var quest := g.rules.shift_factor
	for k: String in TownPass.num.lasting: ok(t.lasting(k) == 0 and t.worth(k) == 0.0, "reached is not collected: " + k)
	t.collect(10); ok(t.lasting("room") == 1 and g.rules.shift_room == room + 1.0 and t.gives("name_blue"), "one more quest, and the blue name with it"); t.collect(20); pets.shifts(2); pets.have = {dog = pets.have.dog}; pets._add_up(); ok(is_equal_approx(pets.have.dog, 11.0), "pets learn 10%% faster: %s" % pets.have.dog); t.collect(30); ok(g.rules.full_hours == hours + 3.0, "three hours more away"); var rate := g.rules.rate(); ok(is_equal_approx(g.rules.counted_away_hours(hours + 3.0), hours + 3.0), "in full")
	var d: Feature = g.feature("depths"); var cap: int = d.call("cap") if d.has_method("cap") else 0; t.collect(40); ok(t.lasting("depth_runs") == 1, "one more run"); if d.has_method("cap"): ok(d.call("cap") == cap + 1, "and the Depths know")
	t.collect(50); trips.send(0, "camp", 3, ["dog"]); ok(is_equal_approx(trips.out[0].left, 28800.0 * 0.9), "expeditions take 10% less"); t.collect(60); ok(is_equal_approx(g.rules.shift_factor, quest * 1.1), "quests pay 10% more"); ok(is_equal_approx(g.rules.rate(), rate) and t.training_factor() == 1.0 and (g.feature("raid") as Raid).cost(0) > 0.0, "income and raid training are what they were")
	g.rules.charges = 99.0; ok(g.rules.charges == 7.0, "seven quests wait"); var h := again_(g); var u := f(h); for k: String in TownPass.num.lasting: ok(u.lasting(k) == 1, "after loading: " + k)
	ok(h.rules.shift_room == room + 1.0 and h.rules.full_hours == hours + 3.0 and is_equal_approx(h.rules.shift_factor, quest * 1.1) and absf(h.rules.charges - 7.0) < 0.01, "and all of them work: %s" % h.rules.charges); h.let_go(); g.rules.life = 1e30; if g.can_prestige(): g.prestige(); ok(t.lasting("room") == 1 and g.rules.shift_room == room + 1.0 and g.rules.full_hours >= hours + 3.0, "a prestige leaves them")
	g.reset(); ok(t.lasting("room") == 0 and g.rules.shift_room == room and t.lasting("nothing") == 0, "a new character has none"); g.let_go(); g = town(false); g.met.clear(); t = f(g); t.took[10] = true; ok(not t.open() and t.lasting("room") == 0, "nor has one for whom the pass is closed"); g.let_go()


## Points for perks: they can be spent, stay spent after loading, and come once.
func _points_for_perks() -> void:
	var g := town(); g.rules.rank = 1; var t := at_step(g, 60); var p: Perks = g.feature("perks"); var left := p.left(); t.collect(15); ok(p.left() == left + 1 and t.perk_points() == 1, "one point"); t.collect(38); t.collect(57); ok(p.left() == left + 3 and TownPass.most_points() == 3, "three in all");
	for i in 40:
		var can: Array = p.data.perks.filter(p.can_buy); if can.is_empty(): break
		p.learn(can[0].id)
	var spent := p.spent(); ok(spent > p.earned() - 3, "more is spent than there was before: %d left" % p.left()); var h := again_(g); var q: Perks = h.feature("perks"); ok(q.spent() == spent and q.left() == p.left(), "and kept after loading: %d of %d" % [q.spent(), spent]); h.let_go()
	var d := g.state(); d.play.pass.took = []; _write(g, d); h = again(g); q = h.feature("perks"); ok(q.left() >= 0 and q.spent() == 0, "without them nobody has spent more than there is"); h.let_go(); g.let_go()
func _write(g: Game, d: Dictionary) -> void: for p: String in [g.path, g.path + ".bak"]: var w := FileAccess.open(p, FileAccess.WRITE); w.store_string(JSON.stringify(d, "", true, true)); w.close()


## A save of 0.25 with 30 steps: points, steps and days stay. What was taken is not paid again, but a perk that stands there now is yours.
func _older() -> void:
	shop.turn(false); var g := town(); at(g, 0.0); var arm: Armory = g.feature("armory"); arm.give("iron", 50); g.save(); var d := g.state(); var day := g.today(); var before := d.duplicate(true)
	d.play.pass = {points = 2350, took = range(1, 21), days = [[day - 1, 100, 40, 15, 40, 1], [day, 60, 40, 0, 0, 1]], first = day - 30, closed = 0, events = [], met = 3}; _write(g, d); var h := again(g); var t := f(h)
	ok(t.points == 2350 and t.took.size() == 20 and t.reached() == 23 and t.waiting() == [21, 22, 23], "points and steps are kept: %s" % [t.waiting()]); ok(t.left() == 100 * 7 - 160 and t.left(TownPass.COLS.quest) == 40 * 7 - 80 and t.left(TownPass.COLS.raid) == 40 and t.left(TownPass.COLS.depths) == 15 * 7 and t.visited(), "and the days: %s" % [[t.left(), t.left(2), t.left(3)]])
	ok(t.lasting("room") == 1 and t.lasting("pets") == 1 and t.lasting("away") == 0 and h.rules.shift_room == 7.0 and t.gives("name_blue") and t.perk_points() == 1, "a perk that stands at a taken step is there"); ok(is_equal_approx(h.rules.life, g.rules.life) and (h.feature("armory") as Armory).have.hash() == arm.have.hash() and (h.feature("clicks") as Clicks).level("luck") == 0 and (h.feature("trips") as Trips).maps.is_empty() and is_equal_approx(h.rules.charges, g.rules.charges), "nothing is paid a second time")
	for i in range(1, 21): ok(t.collect(i).is_empty(), "step %d is taken" % i)
	ok(f_saved(h, func(u: TownPass) -> bool: return u.points == 2350 and u.took.size() == 20 and u.left() == t.left() and u.lasting("room") == 1), "and saved again"); h.let_go()
	d = before.duplicate(true); d.play.pass = {points = 3000, took = range(1, 31), days = [], first = day - 60, closed = 0, events = [], met = 3}; _write(g, d); shop.turn(true); h = again(g); t = f(h); ok(not t.full() and t.reached() == 30 and t.waiting().is_empty() and t.lasting("away") == 1 and is_equal_approx(t.income(), 0.10), "who had all of it goes on from there"); for k: String in OLD: ok(t.gives(k), "and keeps " + k)
	for k: String in NEW: ok(not t.gives(k), "with %s still to come" % k)
	t.add("prestige", 3); ok(t.reached() == 31, "step 31 is next"); shop.turn(false); h.let_go(); g.let_go()
func f_saved(g: Game, what: Callable) -> bool: var h := again_(g); var out: bool = what.call(f(h)); h.let_go(); return out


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
	var life := g.rules.life; var pay := t.gold(4); var x := t.collect(4); ok(pay > 0.0 and is_equal_approx(x.gold, pay) and is_equal_approx(g.rules.life, life + pay) and is_equal_approx(pay, (g.feature("guild") as Guild).goal_gold(120.0)), "gold is minutes of income"); ok(t.collect(4).is_empty() and t.collect(11).is_empty() and t.collect(0).is_empty() and t.collect(-3).is_empty(), "once, and only what is reached")
	ok(not t.gives("name_blue"), "a free look is yours when you take it"); var got := t.collect_all(); ok(got.size() == 9 and t.waiting().is_empty() and t.gives("name_blue"), "then it is"); ok(t.said(got).contains("one more quest") and t.said(got).contains("blue name"), "in words: " + t.said(got)); ok(t.said([]) == "" and t.said([{}]) == "", "nothing says nothing")
	ok(not t.gives("trim_leaves") and t.rate_factor(0) == 1.0 and t.training_factor() == 1.0, "nothing of the paid side"); ok(not t.gives("no_such_look") and not t.gives(""), "and no look that is not in it"); t.points = 6000; t._changed(); t.collect_all(); ok(t.gives("title_delver") and t.gives("coins_snow") and t.gives("town_market") and not t.gives("trim_crown"), "three more looks for everybody"); g.let_go()


func _buying() -> void:
	shop.there = true; shop.turn(false); var g := town(); var t := f(g); at(g, 0.0); ok(t.offered() and not t.own() and not t.mark("goals"), "it can be bought, and nothing points to it"); t.points = 900; t._changed(); t.collect_all(); var rate := g.rules.rate(); var bank := g.rules.bank; var hours := g.rules.full_hours; ok(is_equal_approx(t.rate_factor(0), 1.0), "reached is not owned")
	shop.turn(true); ok(t.own() and t.gives("trim_leaves") and t.gives("town_lamps") and not t.gives("trim_moon"), "bought late: everything up to the step, at once"); ok(is_equal_approx(t.income(), 0.04) and is_equal_approx(g.rules.rate(), rate * 1.04), "+2%% twice: %f" % (g.rules.rate() / rate)); ok(g.rules.bank == bank, "no gold comes with it"); ok(not t.mark("goals"), "nothing to click on for it")
	shop.turn(false); ok(not t.own() and not t.gives("trim_leaves") and is_equal_approx(g.rules.rate(), rate) and t.training_factor() == 1.0 and t.away() == 0.0 and is_equal_approx(g.rules.full_hours, hours), "a refund takes all of it: %s" % [[t.own(), g.rules.rate() / rate, t.training_factor(), t.away()]]); ok(t.points == 900 and t.took.size() == 9 and not t.gives("name_blue"), "the steps and what was free stay")
	shop.turn(true); full(t); ok(is_equal_approx(t.income(), 0.10) and t.gives("chest_golden") and t.gives("trim_crown") and is_equal_approx(g.rules.rate(), rate * 1.10), "bought again, and at the end: +10%"); ok(is_equal_approx(g.rules.full_hours, hours + 8.0), "and full income for 8 hours more away"); t._sum.income = 99; ok(t.income() == TownPass.MOST_INCOME, "never more than 20%, whatever is written there"); t._changed()
	# two characters on this device
	var h := town(); var u := f(h); ok(u.own() and u.reached() == 0 and not u.gives("trim_leaves") and u.income() == 0.0, "another character has the paid side too, but its own steps"); u.points = 250; u._changed(); ok(u.gives("trim_leaves") and u.points == 250 and t.points == 6000, "and both go their own way"); shop.turn(false); ok(not t.own() and not u.own(), "a refund reaches both"); g.let_go(); h.let_go()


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
		u = f(town()); u.from_dict(q); ok(u.points >= 0 and u.points <= 6000 and u.took.keys().all(func(x: Variant) -> bool: return x is int and x >= 1 and x <= u.reached()), "damaged: %s" % [q]); ok(u.left() >= 0 and u.left() <= 700 and u.left(TownPass.COLS.raid) >= 0, "damaged room"); at(u.game, 0.1); u.shifts(2); u.collect_all(); u.game.boosts(); ok(is_finite(u.game.rules.rate()) and u.game.rules.rate() > 0.0 and JSON.parse_string(JSON.stringify(u.to_dict())) is Dictionary, "and it goes on"); u.game.let_go()
	ok(JSON.stringify(_long().to_dict()).length() < 4500, "after a year it takes little room in the save"); g.let_go(); shop.turn(false)
func _long() -> TownPass:
	var g := town(); var t := f(g); for i in 365: at(g, i); t.shifts(30); t.add("goal", 4); t.add("event"); if i % 7 == 0: t.raided({part = 1.0}); t.points = mini(t.points, 2000)
	return t


## Nobody who is put away is kept by the shop, which outlives everybody.
func _memory() -> void:
	shop.turn(true); var g := town(); var had := shop.changed.get_connections().size(); var w: WeakRef = weakref(f(g)); ok(had > 0, "it listens to the shop"); g.let_go(); ok(shop.changed.get_connections().size() == had - 1, "and stops"); g = null; ok(w.get_ref() == null, "a character that is put away leaves the memory"); shop.turn(false); shop.turn(true); ok(true, "a purchase after that harms nobody")
	g = town(); g.use("user://test_pass_2.json"); ok(shop.changed.get_connections().filter(func(c: Dictionary) -> bool: return (c.callable as Callable).get_object() == f(g)).size() == 1, "after a change of character it listens once"); g.let_go()
