extends SceneTree
## Rebirth, the family, its traits and growing old: godot --headless --path . --script res://dev/test_family.gd
var n := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", what)
func near(a: float, b: float, what: String) -> void: ok(absf(a - b) <= maxf(1e-6, absf(b) * 1e-6), "%s: %s, not %s" % [what, a, b])
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func f(g: Game) -> Family: return g.feature("family")
## Somebody with the last rank and a bit of everything.
func legend() -> Game:
	var g := Game.new(data); g.path = "user://test_family.json"; g.reset(); g.made = true; g.me.merge({name = "Bram", role = 2, tint = 2, hair = 1, beard = 1}, true); g.started = g.now() - 5.5 * 86400.0; g.last_seen = g.now(); g.last_touch = g.last_seen; g.met.append("grown"); for q: Dictionary in g.first.goals: g.met.append(q.id)
	for k in 19: g.rules.lv[k] = 60
	g.rules.best = 18; g.yard_high = 18; g.clicks = 900; (g.feature("raid") as Raid).lv.assign([30, 40, 20]); (g.feature("guild") as Guild).create("Wolves", 1, 1)
	for i in 6: g.road.append({n = i, star = 1, cash = 1.0, bags = 0, at = 1.0, first = true, part = 1.0, drops = [], roll = 1})
	g.rules.rank = 7; g.rules.life = Rules.RANK_GOLD[-1]; g.boosts(); g.rules.rate(); g.prestige(); (f(g).rng as RandomNumberGenerator).seed = 4; return g
func again(g: Game) -> Game: ok(g.save(), "saved"); var h := Game.new(data); h.path = g.path; h.start(); return h

func _init() -> void:
	# before
	var g := Game.new(data); g.path = "user://test_family.json"; g.reset(); var x := f(g); ok(x.all().size() == 1 and x.parent().name == Family.data.founder.name and x.traits.is_empty(), "the founder is there from the start"); ok(not g.can_rebirth() and not g.rebirth(x.child(), x.offers()[0]), "nobody is born before the last rank"); for q in [x.rate_factor(0), x.price_factor(0), x.shift_factor(), x.click_factor(), x.material_factor(), x.training_factor()]: ok(q == 1.0, "nothing without a trait"); g.let_go()
	# how old you look
	g = legend(); x = f(g); ok(g.rules.rank == 8 and g.can_rebirth() and not g.can_prestige(), "Legend"); ok(x.age() == 3 and x.shown().tint == 7 and x.shown().beard == 2 and g.me.tint == 2, "old: white hair, a long beard, and your own colour is kept"); ok(g.members()[0].look.tint == 7 and g.members()[0].look.age == 3, "and everybody sees it")
	var ages := range(9).map(func(r: int) -> int: g.rules.rank = r; return x.age()); var up := true; for i in 8: up = up and ages[i + 1] >= ages[i]
	ok(up and ages[0] == 0 and ages[8] == 3, "older with every rank: %s" % [ages]); g.rules.rank = 5; ok(x.shown().tint == 6, "going grey"); g.rules.rank = 8
	(g.feature("wardrobe") as Wardrobe).change("tint", 4); ok(x.dye and x.shown().tint == 4, "whoever dyes it keeps the colour"); x.dye = false; g.me.tint = 2
	# what is remembered
	var me := x.self_now(); ok(me.name == "Bram" and me.boss == 5 and me.raids == 6 and me.clicks == 900 and me.days == 6 and me.look.beard == 2, "what you did: %s" % me); ok(Family.deed(me, data.weeks) == Family.ui.boss % data.weeks[5].tower, "the best of it on the statue"); ok(Family.deed(me.merged({boss = 1, fish = 212}, true), data.weeks).contains("212 fish"), "or the fish"); ok(not Family.golden(me) and Family.golden(me.merged({boss = 11}, true)), "gold for the Black Dragon")
	# the offers
	var o := x.offers().duplicate(); ok(o.size() == 3 and o == x.offers(), "three, and the same three every time"); var h := again(g); ok(f(h).offers() == o, "also after starting the game again"); h.let_go(); ok(not g.rebirth(x.child(), "nonsense") and not g.rebirth(x.child(), "") and g.rules.lives == 0, "only one of them")
	# waiting pays
	ok(g.rules.leaves() == Rules.LIFE_TIMES, "what you leave"); g.rules.life = Rules.star_gold(2); ok(g.rules.longer() == 2 and g.rules.leaves() == Rules.LIFE_TIMES * 4.0, "twice for every tenfold"); near(g.rules.longer_gold(3), Rules.star_gold(3), "the next one"); g.rules.life = Rules.RANK_GOLD[-1]
	# the rebirth
	var guild := (g.feature("guild") as Guild).has(); var train: Array = Array((g.feature("raid") as Raid).lv); var life := g.rules.life; var child := x.child(); ok(child.name != "Bram" and child.name.length() >= 2 and child.skin == g.me.skin and child.beard == 0, "a child: %s" % child); child.role = 0; x.pool.assign(["money", "away", "taught"]); var perks: Perks = g.feature("perks"); perks.learn("keep")
	ok(g.rebirth(child, "money"), "born"); var r := g.rules; ok(r.lives == 1 and r.rank == 0 and r.life <= 1.0e4 and r.past == life and r.ever() >= life and r.legacy == Rules.LIFE_TIMES and r.stars == 0, "the numbers begin again"); ok(g.me.name == child.name and g.me.role == 0 and x.age() == 0, "young, with another class")
	ok(g.levels() <= 2 and r.best <= 1 and not g.can_prestige() and not g.can_rebirth(), "the town too: %d" % g.levels()); ok(perks.earned() == 0 and perks.left() == 0 and perks.levels.values().all(func(v: Variant) -> bool: return int(v) == 0), "no perks: %d" % perks.earned())
	ok(guild and (g.feature("guild") as Guild).has() and Array((g.feature("raid") as Raid).lv) == train and g.road.size() == 6, "guild, training and raids stay"); ok(x.line.size() == 1 and x.line[0].name == "Bram" and x.line[0].gave == "money" and x.parent().name == "Bram" and x.level("money") == 1 and x.rate_factor(0) == 1.5, "a statue, and the trait"); ok(x.self_now().boss == -1 and x.self_now().clicks == 0 and Family.deeds(x.self_now(), data.weeks) == [Family.ui.none], "the child has done nothing yet")
	near(g.prestige_need(), Rules.RANK_GOLD[0] * Rules.LIFE_RISE, "the ranks ask for more"); ok(g.prestige_share() >= 0.0 and g.prestige_share() < 0.2, "share"); ok(g.ranks_ever() == 8 and g.best_rank() == 8, "the Depths and the trophies go by all of them")
	h = again(g); ok(h.rules.lives == 1 and h.rules.legacy == r.legacy and h.rules.past == r.past and f(h).line.size() == 1 and f(h).line[0] == x.line[0] and f(h).traits == x.traits and h.me.name == child.name, "all of it is saved"); h.let_go()
	# the second one: all traits count, and the income is multiplied again
	r.rank = 8; r.life = r.need(8); x.pool.assign(["away", "money", "taught"]); ok(g.can_rebirth() and g.rebirth(x.child(), "taught") and r.lives == 2 and is_equal_approx(r.legacy, pow(Rules.LIFE_TIMES, 2)) and x.level("money") == 1 and x.taught() == 2, "and the next"); ok(perks.has(perks.data.ranks[0].unlock) and perks.has(perks.data.ranks[1].unlock) and not perks.has(perks.data.ranks[2].unlock), "it starts with two unlocks"); near(r.need(1), Rules.RANK_GOLD[0] * pow(Rules.LIFE_RISE, 2), "and dearer again")
	# a trait has an end, money goes on
	x.traits = {}; for t: Dictionary in Family.data.traits: if t.id != "money": x.traits[t.id] = int(t.most)
	x.pool.clear(); ok(x.offers() == (["money"] as Array[String]), "when all the others are full"); for t: Dictionary in Family.data.traits: ok(Family.says(t.id, 2) != "" and not Family.says(t.id, 1).contains("%d") and t.name != "", "words of %s" % t.id)
	ok(x.price_factor(0) > 0.5 and x.training_factor() > 0.5, "never for nothing"); g.boosts(); ok(is_finite(r.rate()) and r.rate() > 0.0, "with all of them")
	# many lives, and no end to the numbers
	for i in 300: r.rank = 8; r.life = r.need(8); x.pool.assign(["money"]); g.rebirth(x.child(), "money")
	ok(r.lives == 302 and is_finite(r.legacy) and is_finite(r.rate()) and is_finite(r.need(8)) and is_finite(r.ever()) and x.line.size() == int(Family.data.most_kept) and x.level("money") <= 100, "three hundred lives: %d, %s" % [r.lives, r.legacy]); h = again(g); ok(h.rules.lives == 302 and f(h).line.size() == int(Family.data.most_kept), "saved too"); h.let_go()
	# broken saves
	for junk: Variant in [null, 5, "x", [], {line = 3, traits = [], pool = {}, born = 7}, {line = [null, 4, {}, {name = 9, role = "z", look = [], gear = "a", days = -4, boss = 1e300}], traits = {money = 1e9, taps = -3, nonsense = 4}, pool = ["nonsense", 5, "money", "money"], born = {at = "x", clicks = -5}}]:
		var d: Dictionary = junk if junk is Dictionary else {}; r.lives = 2; x.from_dict(d); ok(x.level("money") + x.level("taps") <= 2 and x.level("taps") >= 0 and x.offers().size() == 3 and not x.self_now().is_empty(), "junk: %s" % [junk]); for q: Dictionary in x.all(): ok(q.boss >= -1 and q.boss <= 11 and q.days >= 0, "a clean ancestor")
	r.lives = 0; x.from_dict({line = [{name = "Nobody"}], traits = {money = 5}}); ok(x.line.is_empty() and x.traits.is_empty(), "no ancestors without a rebirth"); g.let_go()
	print("RESULT %d checks, %d failed" % [n, bad]); quit()
