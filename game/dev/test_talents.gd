extends SceneTree
## Class talents: experience, the picks, what each talent does, and saves that are broken. Also the stars after the last rank and what points buy then.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes: bad += 1; print("FAIL ", what)
func make(role: int) -> Game:
	var g := Game.new(Phone.read("res://content.json")); g.path = "user://talents_%d.json" % role; g.reset()
	var who := g.me.duplicate(); who.name = "Rowan"; who.role = role; g.begin(who); return g

func _init() -> void:
	for role in 3: _role(role); for k in [-1, 0, 1]: for luck in [-1, 1]: _raid(role, k, luck)
	_stars()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(int(bad > 0))

func _role(role: int) -> void:
	var g := make(role); var t: Talents = g.feature("talents"); var raid: Raid = g.feature("raid"); var d: Variant = g.feature("depths"); var pets: Pets = g.feature("pets")
	ok(t.level() == 1 and t.rows() == 0 and not t.pick(0, 0) and t.raid_picks() == [-1, -1], "nothing at the start")
	g.shifts_worked = 100; t.shifts(30); ok(t.xp == 60 and t.waiting() == 1 and t.mark("class") and pets.news.size() == 1, "30 quests open the first row")
	t.shifts(500); ok(t.xp == 80, "40 quests a day"); t.day -= 1; t.shifts(1); ok(t.xp == 82, "and more the day after")
	t.raided({}); ok(t.xp == 142, "a raid won"); t.earn("task"); t.earn("floor"); t.earn("hit"); ok(t.xp == 165, "task, floor and attack")
	for i in Talents.ROWS:
		t.xp = int(Talents.data.marks[i]) - 1; ok(t.rows() == i and t.level() == i + 1 and not t.pick(i, 0), "row %d is shut" % i)
		t.xp += 1; ok(t.rows() == i + 1, "row %d opens" % i); ok(t.way()[0] == 0, "the bar starts again")
	# what each does, against nothing picked
	t.xp = 13000; t.picks.fill(-1); g.boosts(); g.rules.lv[0] = 60; g.boosts()
	var base := _look(g)
	for i in Talents.ROWS: for k in 2:
		t.picks.fill(-1); ok(t.pick(i, k) and not t.pick(i, k), "pick"); var id_: String = t.pair(i)[k].id; var now := _look(g); var other := base.keys().filter(func(x: String) -> bool: return x != id_ and not is_equal_approx(float(now[x]), float(base[x])))
		ok(other.is_empty(), "%s touches only itself: %s" % [id_, other])
		if i in Talents.RAID_ROWS: ok(t.raid_picks()[i - 1] == k and t.raid_picks()[2 - i] == -1, "the guild hears of it"); continue
		if not base.has(id_): ok(t.worth(id_) > 0.0, id_); continue
		var want := {clicks = 1.5, trips = 0.75, raid_gold = 1.25, quest_gold = 1.25, learn = 1.0 + t.worth("learn"), train = 1.0 - t.worth("train"), mats = 1.25}
		if want.has(id_): ok(is_equal_approx(now[id_] / base[id_], want[id_]), "%s: %s" % [id_, now[id_] / base[id_]])
		else: ok(is_equal_approx(now[id_] - base[id_], t.worth(id_)), "%s: %s" % [id_, now[id_] - base[id_]])
		var says: String = t.pair(i)[k].text; var number := {clicks = "50%", trips = "25%", raid_gold = "25%", quest_gold = "25%", room = " 3 ", mats = "25%", lucky = "%d%%" % roundi(t.worth("lucky") * 100), learn = "%d%%" % roundi(t.worth("learn") * 100), train = "%d%%" % roundi(t.worth("train") * 100)}
		ok(says.contains(number[id_]), "%s says what it does" % id_)
	# in the Depths
	for i: int in Talents.DEPTHS_ROWS: for k in 2: t.picks.fill(-1); t.picks[i] = k; _fight(t.pair(i)[k].id, role, t)
	ok(Fight.new().guard_part() == Fight.GUARD and Fight.new().potion_part() == Fight.POTION, "raids know nothing of them")
	t.picks.fill(-1); t.picks[3] = 0; d.run = {at = 1}; ok(t.locked(3) and not t.pick(3, 1) and t.pick(5, 1) and not t.pick(5, 0) and t.pick(0, 1), "a run keeps its picks, and only those"); d.run = {}; ok(t.pick(3, 1), "free again")
	# later levels
	raid.lv.assign([100, 100, 100]); var had := raid.strengths(); t.xp = 13000 + 2000 * 4 + 7; ok(t.extra() == 4 and t.level() == 11 and t.way() == [7, 2000], "four more levels")
	ok(raid.strengths()[role] == had[role] + 5 and range(3).all(func(b: int) -> bool: return b == role or raid.strengths()[b] == had[b]), "strength of the class, and its bonus on top")
	# saving
	t.picks.assign([1, 1, 0, 1, 0, 1]); t._room(); ok(g.save(), "saved"); var h := Game.new(g.content); h.path = g.path; h.start(); var u: Talents = h.feature("talents"); ok(u.xp == t.xp and u.picks == t.picks and h.rules.shift_room == g.rules.shift_room, "loaded")
	for junk: Variant in [{}, {xp = "x", picks = 3}, {xp = INF, picks = ["a", 5, -7, null]}, {xp = -5, picks = [0, 0, 0, 0, 0, 0]}, {xp = 60, picks = [1, 1, 1, 1, 1, 1, 1, 1]}, {xp = 1e30, picks = [true, NAN, 0.5, 1.0, 0], day = "q", quests = 1e9}]:
		u.from_dict(junk); ok(u.xp >= 0 and u.xp <= Talents.MOST and u.picks.size() == 6 and range(6).all(func(i: int) -> bool: return u.picks[i] in [-1, 0, 1] and (i < u.rows() or u.picks[i] == -1)) and u.quests <= 40, "broken save %s" % [junk])
	g.let_go(); h.let_go()

func _look(g: Game) -> Dictionary:
	var c: Clicks = g.feature("clicks"); var raid: Raid = g.feature("raid"); var trips: Trips = g.feature("trips")
	return {clicks = g.click_worth(), trips = trips.takes(1), raid_gold = raid.gold(1.0), quest_gold = g.rules.shift_factor, room = g.rules.shift_room, lucky = c.chance(), learn = (g.feature("pets") as Pets)._fast(), train = g.training,
		mats = g.features.reduce(func(x: float, f: Feature) -> float: return x * f.material_factor(), 1.0)}

func _fight(id_: String, role: int, t: Talents) -> void:
	var w := t.worth(id_); ok(w > 0.0, id_); if id_ in ["mend", "stand"]: return        # those are of the run, see test_depths
	var a := Fight.new(); var b := Fight.new()
	for f: Fight in [a, b]: f.begin(Fight.hero([100, 100, 100], role, 0.1, 3), Fight.foe("goblin", Fight.hero([100, 100, 100], role).power[0], 1, 50.0), "x")
	b.relics = {id_: w}; var first := "magic" if role == 1 else "attack"
	match id_:
		"brace": for f: Fight in [a, b]: f.turn = 2
	if id_ == "brace": ok(a.plan().what == "heavy" and is_equal_approx(b.plan().n, roundf(a.it.blow * 1.9 * (1.0 - w))), "heavy blows"); b.turn = 1; a.turn = 1; ok(a.plan().n == b.plan().n, "and only those")
	if id_ == "brew": var x: float = a.act("potion")[0].n; ok(absf(b.act("potion")[0].n / x - 1.0 - w) < 0.01, "potions")
	if id_ == "wall": var x: float = a.act("guard")[1].n; ok(absf(b.act("guard")[1].n / x - (Fight.GUARD - w) / Fight.GUARD) < 0.05, "guard")
	if id_ == "opener": ok(is_equal_approx(b.damage(first), a.damage(first) * (1.0 + w)), "first turn"); ok(["attack", "magic"].all(func(m: String) -> bool: return m == first or a.damage(m) == b.damage(m)), "only that move"); a.act(first); b.act(first); ok(a.damage(first) == b.damage(first), "and never again")
	if id_ == "payback":
		ok(a.damage("attack") == b.damage("attack"), "not before"); a.act("guard"); b.act("guard"); ok(is_equal_approx(b.damage("attack"), a.damage("attack") * (1.0 + w)), "after a guard")
		var c := Fight.new(); ok(c.from_dict(b.to_dict()), "saved"); c.relics = b.relics; ok(c.damage("attack") == b.damage("attack"), "also after loading"); b.act("attack"); a.act("attack"); ok(a.damage("attack") == b.damage("attack"), "once")
	if id_ == "force": ok(is_equal_approx(b.damage("skill"), a.damage("skill") * (1.0 + w)) and b.damage("magic") == a.damage("magic"), "skill")
	var says: String = data_(role, id_); ok(says.contains({brace = "15%", brew = "12%", wall = "80%", opener = "40%", payback = "40%", force = "30%"}[id_]) and is_equal_approx(w, {brace = 0.15, brew = 0.12, wall = 0.05, opener = 0.4, payback = 0.4, force = 0.3}[id_]), "%s says what it does" % id_)
func data_(role: int, id_: String) -> String:
	for row: Array in Talents.data.rows: for x: Dictionary in row[role]: if x.id == id_: return x.text
	return ""

func _stars() -> void:
	var g := make(0); var r := g.rules; var p: Perks = g.feature("perks"); var last := Rules.RANK_GOLD.size()
	r.life = Rules.RANK_GOLD[-1] * 0.99; ok(g.prestige() and r.rank == last - 1 and r.stars == 0, "one before the last")
	r.life = Rules.star_gold(2) * 1.01; var give := g.prestige_gain(); ok(give.rank == last and give.stars == 2 and is_equal_approx(give.times, 40.0), "the last rank and two stars together"); ok(g.prestige() and r.rank == last and r.stars == 2, "had")
	ok(not g.can_prestige() and is_equal_approx(g.prestige_need(), Rules.star_gold(3)), "the next one"); ok(g.prestige_share() > 0.0 and g.prestige_share() < 0.1, "share")
	r.life = Rules.star_gold(3); ok(g.can_prestige() and g.prestige_gain().points == 0 and g.prestige_gain().times == 2.0, "a star gives no points")
	r.lv[0] = 40; g.boosts(); var x := r.rate(); var y := Rules.new().from_dict(r.to_dict()); y.stars = 3; y.set_boosts(r._boost, r._cheaper); ok(is_equal_approx(y.rate(), x * 2.0), "twice the income"); ok(g.prestige() and r.stars == 3 and r.lv[0] <= 10, "and begins again")
	ok(not r.prestige(last, 3) and not r.prestige(last, 0) and not r.prestige(3) and not r.prestige(last, 1000), "never the same or fewer")
	ok(g.save(), "saved"); var h := Game.new(g.content); h.path = g.path; h.start(); ok(h.rules.stars == 3 and h.rules.rank == last, "loaded")
	for junk: Variant in [-3, 1e9, "x", NAN, null]: ok(Rules.new().from_dict({rank = 8, stars = junk}).stars in range(0, Rules.MOST_STARS + 1), "broken stars")
	ok(Rules.new().from_dict({rank = 5, stars = 9}).stars == 0, "no stars before the last rank"); ok(Rules.new().from_dict({rank = 8}).stars == 0, "a save from before")
	r.life = 1e299; ok(g.prestige() and r.stars == Rules.MOST_STARS and not g.can_prestige() and g.prestige_need() < 0.0 and is_finite(r.rate()), "an end far away")
	# Legend without a raid won, then thirty: the first star keeps their points
	var l := make(1); var q_: Perks = l.feature("perks"); l.rules.rank = last - 1; l.rules.life = Rules.RANK_GOLD[last - 1]; ok(l.prestige() and l.rules.rank == last and q_.legend == 0, "a Legend who never raided")
	for i in 30: l.road.append({n = i % 12, star = 1, cash = 1.0, bags = 0, at = 1.0, first = false, part = 1.0, drops = [], roll = 1})
	l.rules.life = Rules.star_gold(1); ok(l.prestige() and l.rules.stars == 1 and q_.legend == 0, "the first star does not count the raids anew: %d" % q_.legend); l.let_go()
	# points
	ok(not p.can_wealth(), "first every perk"); for q: Dictionary in p.data.perks: p.levels[q.id] = q.price.size()
	r.renewals = 200; ok(p.can_wealth() and p.can_spend(), "then income"); var left := p.left(); x = p.rate_factor(0); ok(p.more_wealth() and p.more_wealth() and p.left() == left - 10, "ten points"); ok(is_equal_approx(p.rate_factor(0) / x, 1.1), "ten percent")
	var q := p.to_dict().duplicate(true); p.from_dict(q); ok(p.wealth == 2, "kept"); p.levels.wide = 0; q = p.to_dict().duplicate(true); p.from_dict(q); ok(p.wealth == 0, "not without the perks")
	g.let_go(); h.let_go()

## A whole raid with the talents about the skill, played as the Raid page does it.
func _raid(role: int, k: int, luck: int) -> void:
	var g := make(role); var t: Talents = g.feature("talents"); var raid: Raid = g.feature("raid"); var gl: Guild = g.feature("guild"); var what := "class %d, picks %d %d" % [role, k, luck]
	g.met.append("grown"); g.rules.lv[0] = 20; g.boosts(); t.xp = 60000; t.picks.assign([-1, k, luck, -1, -1, -1]); ok(gl.create("Iron Wolves", 1, 1) and raid.start(3 if gl.state().level() >= 4 else 0), what + ": a raid"); ok(raid.picks() == [k, luck], what + ": the talents count")
	gl.state().raid.hp = 1e9; gl.state().raid.most = 1e9; var every := 3 if k == 0 else 5; ok(raid.skill_every() == every, what + ": ready after %d" % every); var used := 0
	for i in 24:
		g.skip += 700.0; g.visit(); if raid.knocked_out(): raid.health = 1.0; raid.resting = false
		var how := "skill" if raid.skill_ready() else ""; var out := raid.attack(how); ok(out.get("ok", false) and str(out.how) == how and not raid.events.is_empty() and raid.events[0].what == ("skill" if how else "attack"), what + ": attack %d" % i); used += int(how != "")
	ok(used == 24 / (every + 1), what + ": %d skills" % used); g.let_go()
