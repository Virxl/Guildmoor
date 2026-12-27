extends SceneTree
## godot --headless --path . --script res://dev/test_traits.gd     What makes each boss its own (just above and below its turning point), the talents for raids, raids from before 1.0, damaged saves, and the story. What it all is worth in attacks: dev/sim_traits.gd.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func json(v: Variant) -> Variant: return JSON.parse_string(JSON.stringify(v, "", true, true))
func near(a: float, b: float) -> bool: return absf(a - b) <= maxf(absf(a), absf(b)) * 1e-6
const GEAR := [40, 60, 50]; const T := 2900.0 * 7 * 86400
var s: GuildState; var t := T
func who(i: int, role := 0, picks: Variant = [-1, -1]) -> Dictionary: return {name = "Player %d" % i, role = role, look = {}, room = 0, power = GEAR, picks = picks}
func fight(b: int, members: Array, rules := GuildState.RULES) -> void:
	t = T; s = GuildState.found("p0", who(0), "Iron Wolves", 3, 2, t); s.rules = rules; s.id = "traits"; for i in range(1, members.size()): s.act("p%d" % i, "join", who(i, members[i][0], members[i][1]), t)
	for i in members.size(): s.act("p%d" % i, "profile", who(i, members[i][0], members[i][1]), t); s.members["p%d" % i].role = members[i][0]
	s.renown = 100000; s.won = {} if b == 0 else {"0": 1}; s.act("p0", "start", {n = b}, t); for i in 3: s._bring("p0", i, 9999, t)
	big()
func big(share := 1.0) -> void: s.raid.most = 1e15; s.raid.hp = 1e15 * share
func hit(p := "p0", how := "", luck := false) -> Dictionary:
	s.members[p].extra = 20; var a := {gear = GEAR}; if how != "": a.how = how
	var out: Dictionary = json(s.act(p, "hit", a, t)); if out.get("critical", false) and not luck: out.damage *= 0.5
	return out
func plain() -> float: return GuildState.damage_of(GEAR, int(s.raid.n))

func _init() -> void: every(); eyes(); colour(); stone(); cracked(); together(); skills(); luck(); fixed(); before(); damaged(); copies(); server(); story(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)

func every() -> void:
	var raid: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/raid.json")).numbers; var plans := {}
	for b in GuildState.bosses(): var q := GuildState.boss(b); ok(q.trait.size() == q.at.size() + 1 and float(q.health) >= 1.0 and float(q.health) < 1.1, "boss %d has a trait for each part of the fight" % b); plans[str(raid.plans[b])] = 1; for p: Array in raid.plans[b]: ok(p[0] in ["hit", "heavy", "venom", "rage"], "a move that works in a raid: %s" % p[0])
	ok(raid.plans.size() == 12 and plans.size() == 12, "twelve patterns, no two alike"); fight(0, [[0, null]]); ok(s.trait_() == "" and near(hit().damage, plain()), "the first boss has none")

func eyes() -> void:
	for b in [1, 7]: fight(b, [[0, null]]); ok(s.spot_chance("p0") == 24 and s.spot_more() == 75, "twice as often, 75%"); s.raid.spot = {p0 = 1}; ok(near(hit("p0", "spot").damage, plain() * 1.75), "and it counts")
	fight(3, [[0, null]]); ok(s.spot_chance("p0") == 12 and s.spot_more() == 50, "other bosses do not")

func colour() -> void:
	for q: Array in [[2, [[0.5001, 0], [0.4999, 1], [0.01, 1]]], [5, [[0.5001, 0], [0.4999, 1]]], [8, [[0.6601, 0], [0.6599, 1], [0.3301, 1], [0.3299, 2]]]]:
		for e: Array in q[1]:
			fight(q[0], [[0, null]]); big(e[0]); var w := (int(GuildState.boss(q[0]).weak) + int(e[1])) % 3; ok(s.weakness() == w and near(hit().damage, GuildState.damage_of(GEAR, q[0], w)), "boss %d at %.4f is weak to %d" % [q[0], e[0], w])
	fight(2, [[0, null]]); s.raid.most = GuildState.hp_each(2, 1); s.raid.hp = float(s.raid.most) * 0.4; var most: float = s.raid.most; hit(); ok(near(s.raid.most, most) and s.raid.who.p0 == 1.0, "a new weakness does not change its size")

func stone() -> void:
	for b in [3, 9, 11]:
		fight(b, [[0, null], [2, null]]); ok(near(hit().damage, plain() * 0.85), "plain attacks do less"); s.members.p0.charge = 5; ok(near(hit("p0", "skill").damage, plain() * 2.0 * 1.4), "a skill does more")
		s.members.p1.charge = 5; ok(near(hit("p1", "skill").damage, plain()), "the skill of a Knight lands in full"); ok(near(hit().damage, plain() * 1.2), "and breaks the skin for the next ones"); s.raid.open = 0; ok(near(hit().damage, plain() * 0.85), "until they are used up")
	big(0.4999); ok(near(hit().damage, plain()), "the Black Dragon loses it at half health")

func cracked() -> void:
	for q: Array in [[4, 0.5], [10, 0.6], [11, 0.5]]:
		fight(q[0], [[0, null]]); big(q[1] + 0.0001); ok(near(s.critical_of("p0"), 0.12), "boss %d as always above" % q[0]); big(q[1] - 0.0001); ok(near(s.critical_of("p0"), 0.24), "and twice as many critical hits below")
	var many := 0; for i in 1500: big(0.4); many += int(hit("p0", "", true).critical)
	ok(absf(many / 1500.0 - 0.24) < 0.035, "that is how many there are: %.3f" % (many / 1500.0)); ok(near(s._lucky(["patrol"]) as int, s._lucky(["patrol"], 0.12) as int), "patrols are as they were")

func together() -> void:
	fight(6, range(8).map(func(_i: int) -> Array: return [0, null])); for i in 8: ok(near(hit("p%d" % i).damage, plain() * (1.0 + minf(0.2, 0.10 + 0.02 * i))), "%d together" % (i + 1))
	ok(near(hit("p0").damage, plain() * 1.2), "the same member again adds nothing"); t += 86400.0; ok(s.act("p1", "hit", {gear = GEAR}, t).ok and s.fighters() == 1 and near(hit("p1").damage, plain() * 1.1), "a new day begins with one")
	fight(6, [[0, null]]); ok(near(hit().damage, plain() * 1.1) and near(s.tough(), 1.1), "alone it is ten percent, and the boss has as much more health")

func skills() -> void:
	for role in 3:
		fight(0, [[role, [0, -1]]]); for i in 3: ok(not s.charged("p0"), "not yet"); hit()
		ok(s.charged("p0") and s.skill_every("p0") == 3 and hit("p0", "skill").how == "skill", "ready after three"); if role == 2: ok(s.opened() == 4 and s.open_more() == 25, "a Knight opens four at 25%")
	fight(0, [[0, [1, -1]], [1, [1, -1]], [2, [1, -1]], [2, null], [2, [0, -1]]]); for p: String in s.members: s.members[p].charge = 5
	ok(near(hit("p0", "skill").damage, plain() * 2.5), "Ranger: 2.5 times"); var all: float = GEAR.reduce(func(a: float, g: int) -> float: return a + GuildState.gear_worth(g), 0.0); ok(near(hit("p1", "skill").damage, all * 2.75), "Mage: 2.75 times")
	hit("p2", "skill"); ok(s.opened() == 5 and s.open_more() == 30, "Knight: five at 30%"); hit("p3", "skill"); hit("p4", "skill"); ok(s.opened() == 12 and s.opened_alike() == 3 and near(hit("p0").damage, plain() * 1.3), "the strongest go first")        # each of the two used one itself
	var seen := []; for i in 11: seen.append(roundi(hit("p%d" % (i % 2)).damage / plain() * 100.0))
	ok(seen == [130, 130, 125, 125, 125, 125, 120, 120, 120, 120, 120] and s.opened() == 0 and s.raid.more.is_empty() and s.open_bonus() == 1.0, "then the others: %s" % [seen]); for i in 9: s.members.p3.charge = 5; hit("p3", "skill"); s.members.p2.charge = 5; hit("p2", "skill")
	ok(s.opened() == 20 and s.total(s.raid.more) <= 20, "never more than twenty waiting")

func luck() -> void:
	fight(0, [[0, [-1, 0]], [0, [-1, 1]]]); ok(s.spot_chance("p0") == 24 and s.spot_chance("p1") == 12 and near(s.critical_of("p1"), GuildState.num.talent.critical) and near(s.critical_of("p0"), 0.12), "each has their own"); fight(1, [[0, [-1, 0]]]); ok(s.spot_chance("p0") == 48, "and it goes with many eyes")

func fixed() -> void:
	fight(0, [[0, [1, 0]]]); hit(); s.act("p0", "profile", who(0, 0, [0, 1]), t); ok(s.picks_of("p0") == [1, 0] and s.members.p0.picks == [0, 1], "a change does not count in this raid"); s.act("p0", "stop", {}, t); s.act("p0", "start", {n = 0}, t); ok(s.picks_of("p0") == [0, 1], "but in the next")
	for x: Variant in [null, 5, "x", [], [1], [2, 0], [-7, 1.5], ["1", 1], [1, 0, 1], {}, [NAN, INF]]: var p: Array = GuildState._picks(x); ok(p.size() == 2 and p.all(func(v: Variant) -> bool: return v is int and v in [-1, 0, 1]), "only what exists: %s" % [p])
	ok(GuildState._picks([1.0, 0.0]) == [1, 0], "numbers from json")

func before() -> void:
	fight(3, [[0, [0, 0]]], 2); ok(not s.raid.has("traits") and s.trait_() == "" and s.picks_of("p0") == [-1, -1] and near(s.raid.most, 1e15) and near(hit().damage, plain()), "an old server knows neither"); s = GuildState.from_dict(json(s.to_dict())); s.keep(); s.tick(t + 5)
	ok(s.knows_traits() and s.trait_() == "" and s.skill_every("p0") == 5 and near(hit().damage, plain()) and s.critical_of("p0") == 0.12, "a raid that was on ends under the old rules"); s.act("p0", "stop", {}, t + 6); s.act("p0", "start", {n = 3}, t + 6); ok(s.trait_() == "stone" and s.skill_every("p0") == 3, "the next has all of it")

func damaged() -> void:
	fight(11, [[2, [1, 1]], [0, [0, 0]]]); s.members.p0.charge = 5; hit("p0", "skill"); hit("p1"); var base: Dictionary = json(s.to_dict()); var same := GuildState.from_dict(base); ok(same.raid.picks == s.raid.picks and same.raid.more == s.raid.more and same.raid.today == s.raid.today and same.opened() == s.opened() and json(same.to_dict()) == base, "saved and loaded: %s %s" % [same.raid.picks, same.raid.more])
	for k: String in ["traits", "picks", "today", "today_on", "more", "open"]:
		for v: Variant in [null, -5, 1e300, NAN, "x", [], {}, [1, 2], {p0 = "x", zz = -1}, {p0 = [9, 9]}, {"30": 1e99, "25": -1, "9999": 5}]:
			var d := base.duplicate(true); d.raid[k] = v; var h := GuildState.from_dict(d); h.tick(t + 60); s = h; var out := hit("p0"); ok(out.ok and is_finite(out.damage) and out.damage > 0.0 and out.damage <= plain() * 1.3 * 1.01 and h.open_more() <= 30 and h.opened() <= 20, "%s = %s" % [k, v])

## The copy in the game and the one on the server say the same through a whole raid, with every trait.
func copies() -> void:
	for b in range(1, 12):
		fight(b, [[0, [0, 0]], [1, [1, 1]], [2, [0, 1]], [2, [1, 0]]]); s.raid.most = plain() * 200.0; s.raid.hp = s.raid.most; var c := GuildState.from_dict(json(s.to_dict())); var wrong := 0
		for i in 230:
			if s.raid.is_empty(): break
			t += 700.0; var p := "p%d" % (i % 4); var a := {gear = GEAR, rid = "r%d" % i, how = "skill" if s.charged(p) else "spot"}; for g: GuildState in [s, c]: g.members[p].extra = 20
			var one: Variant = json(s.act(p, "hit", a.duplicate(), t)); var two: Variant = json(c.act(p, "hit", a.duplicate(), t)); if one != two: wrong += 1; print("DONE ", i, " ", one, " ", two); if i % 25 == 0: c = GuildState.from_dict(json(s.to_dict()))
		ok(wrong == 0 and s.won == c.won, "boss %d: %d differ" % [b + 1, wrong])

func server() -> void:
	var x := (load("res://server/clan_server.gd") as GDScript).get_script_constant_map(); ok("traits" in x.CAN and x.PROTOCOL == 2, "the server says that it knows them")

func story() -> void:
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://test_traits.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.met.append("grown"); g.rules.lv[0] = 20; g.boosts(); var raid: Raid = g.feature("raid"); var f := Kit.sans(); ok(raid.story.bosses.size() == 12 and raid.story.ending.size() == 4, "a line for every boss and four for the end")
	for b: Dictionary in raid.story.bosses: ok(b.after.size() == 2, "two after"); for line: String in [b.before] + b.after: ok(f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x <= 330.0 and not "!" in line and not "–" in line and not "—" in line, "fits one row on a small phone: %s (%.0f)" % [line, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x])
	(g.feature("guild") as Guild).create("Iron Wolves", 1, 1); for b in 12: ok(f.get_string_size(RaidBits.trait_says(raid, b), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x <= 330.0 and (RaidBits.trait_says(raid, b) != "") == (b > 0), "and so does what it can do: " + RaidBits.trait_says(raid, b))
	g.road.append({n = 11, star = 1, cash = 1.0, bags = 0, at = 1.0, first = true, part = 1.0, drops = [], roll = 1}); ok(raid.beaten(11) and not raid.ending_due(), "the dragon first: no ending yet"); for b in 11: ok(not raid.ending_due(), "not before all twelve"); g.road.append(g.road[0].merged({n = b}, true))
	ok(raid.ending_due(), "now it is told"); g.save(); var h := Game.new(g.content); h.path = g.path; h.start(); raid = h.feature("raid"); ok(raid.ending_due(), "after a restart too, as long as it was not finished"); raid.ended = true; h.save(); g = Game.new(h.content); g.path = h.path; g.start(); raid = g.feature("raid"); ok(raid.ended and not raid.ending_due(), "and then never again"); raid.reset(); ok(not raid.ended, "a new character begins anew")
	# talents come from another feature, which may not be there
	ok((g.feature("guild") as Guild)._picks() == [-1, -1] or g.feature("talents") != null, "without talents nothing is chosen"); g.features = g.features.filter(func(x: Feature) -> bool: return x.id() != "talents"); g.features.append(Double.new()); ok((g.feature("guild") as Guild)._picks() == [1, 0] and (g.feature("guild") as Guild).profile().picks == [1, 0], "with them they are sent")
class Double extends Feature:
	func id() -> String: return "talents"
	func raid_picks() -> Array: return [1, 0]
