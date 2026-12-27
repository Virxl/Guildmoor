extends SceneTree
## godot --headless --path . --script res://dev/test_raid_free.gd     Raids without a clock, as they are from 0.24 on: when one can start, who it is made for, what supplies do, what a boss that has come back pays, and raids that were going on before the update.
const DAY := 86400.0
const HOUR := 3600.0
const P := preload("res://dev/test_patrol.gd")
var bad := 0; var n := 0; var num: Dictionary = GuildState.num; var t0 := GuildState.week_start(2900) + 1.5 * DAY
func ok(c: bool, what: String) -> void: n += 1; if not c: bad += 1; print("FAIL ", what)
func near(a: float, b: float) -> bool: return absf(a - b) <= 1e-6 * maxf(1.0, absf(b))
func _init() -> void:
	start(); any(); supplies(); cap(); who(); shed(); pays(); called_off(); refill(); numbers(); old(); damaged(); clocks(); same(); fair(); moved(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)

## A guild of level 30 with so many members, all of strength 100. None of them has won anything.
func guild(many := 1, power := 100, won := {}) -> GuildState:
	var g := GuildState.found("p0", {name = "P0", power = [power, power, power]}, "Iron Wolves", 1, 1, t0); g.rng.seed = 5; g.id = "test"; g.renown = GuildState.renown_for(30)
	for i in many - 1: var x := "p%d" % (i + 1); g.act(x, "join", {name = x.to_upper()}, t0); g.act(x, "profile", {name = x.to_upper(), power = [power, power, power]}, t0)
	g.act("p0", "profile", {name = "P0", power = [power, power, power]}, t0); g.won = won; g.tick(t0); return g
func full(g: GuildState) -> void: for b in 3: g.raid.brought[b] = g.raid.need
func hit(g: GuildState, x := "p0", now := -1.0, a := {}) -> Dictionary:
	if g.raid.is_empty(): return {}
	g.members[x].hits = 10.0; g.members[x].hits_at = g.clock; if not a.has("gear"): a.gear = g.members[x].power
	return g.act(x, "hit", a, now if now > 0.0 else g.clock)
func win(g: GuildState, x := "p0") -> void: if not g.raid.is_empty(): g.raid.hp = 1.0; hit(g, x)
func share(g: GuildState) -> float: return float(g.raid.hp) / float(g.raid.most)
func mail(g: GuildState, what: String, x := "p0") -> Array: return g.mail[x].filter(func(m: Dictionary) -> bool: return m.what == what)


func start() -> void:
	var g := guild(3); ok(g.next_raid(t0) == 0.0 and g.act("p0", "start", {n = 0}, t0).ok and g.raid.stage == GuildState.FIGHT, "it begins with the fight"); var hits: float = g.members.p0.hits; ok(g.act("p1", "hit", {gear = [100, 100, 100]}, t0).ok, "an attack at once, without a supply"); ok(g.members.p0.hits == hits, "a raid that starts gives no attacks")
	ok(g.act("p0", "start", {n = 1}, t0).why == "raid_on", "one at a time"); for i in 3: win(g); var o := g.act("p0", "start", {n = i}, t0 + i); ok(o.ok, "won, and the next begins at once: %s" % o)
	win(g)
	ok(g.raid_week == -1 and g.next_raid(t0) == 0.0, "no week is used up")


## Whoever may choose the next one.
func any() -> void:
	var g := guild(3); ok(not g.may_start("p1", t0) and g.act("p1", "start", {n = 0}, t0).why == "rank", "not every member at first"); ok(not g.may_start("p1", t0 + 12 * HOUR - 1) and g.may_start("p1", t0 + 12 * HOUR), "after twelve hours without a raid anybody can"); ok(near(g.free_in(t0 + HOUR), 11 * HOUR), "it says when")
	g.act("p0", "start", {n = 0}, t0); win(g); g.tick(t0 + 5); ok(not g.may_start("p1", t0 + 60) and g.may_start("p1", t0 + 13 * HOUR), "it counts from the last win"); g.act("p0", "start", {n = 1}, t0 + 14 * HOUR); g.act("p0", "stop", {}, t0 + 15 * HOUR); ok(not g.may_start("p1", t0 + 26 * HOUR) and g.may_start("p1", t0 + 27 * HOUR), "and from calling one off"); ok(not g.may_start("nobody", t0 + 99 * HOUR), "only members")
	ok(g.act("p1", "start", {n = 1}, t0 + 28 * HOUR).ok and g.act("p1", "stop", {}, t0 + 28 * HOUR).why == "rank", "calling it off stays with the leader"); g = guild(2); g.over_at = t0 + 4 * DAY; g.members.p0.played = t0 - 4 * DAY; ok(g.may_start("p1", t0), "or if no officer has played for three days")


func supplies() -> void:
	var g := guild(1); g.act("p0", "start", {n = 1}, t0); g.raid.hp = 1e9; g.raid.most = 1e9; var gear := [20, 20, 20]; var none := g.damage(gear); full(g); ok(near(none / g.damage(gear), 0.4), "without supplies an attack does 40%%: %.3f" % (none / g.damage(gear))); ok(not g.gathering() and g.supply_factor() == 1.0, "with all of them everything")
	for b in 3: g.raid.brought[b] = int(g.raid.need) / 2
	ok(absf(g.supply_factor() - 0.7) < 0.02 and g.gathering(), "half of them 70%%: %.3f" % g.supply_factor()); g = guild(2); g.act("p0", "start", {n = 1}, t0); ok(g.act("p1", "supply", {b = 0}, t0).ok and g.act("p1", "hit", {gear = gear}, t0).ok and g.act("p1", "supply", {b = 1}, t0).ok, "supplies and attacks go together"); full(g); ok(g.act("p1", "supply", {b = 0}, t0).why == "full", "until there is no room")
	var kept := g.raid.need as int; ok(kept == 2 * int(num.raid.supplies[1]), "so many for each member: %d" % kept)


## Nobody runs through an easy boss, and what makes one attack special still does.
func cap() -> void:
	var g := guild(1, 100000); for k in [1, 5, 11]:
		g.act("p0", "start", {n = k}, t0); full(g); var plain := hit(g, "p0", -1.0, {rid = "n0"}); var least := GuildState.least_hits(k, 1); ok(near(g.damage([100000, 100000, 100000]), float(g.raid.most) / g.tough() / least), "boss %d needs %d attacks" % [k, least]); ok(plain.damage <= float(g.raid.most) / least * float(num.critical_times) + 1.0, "a critical one does more"); ok(g.tries([100000, 100000, 100000], k) * (1.0 + float(num.critical) * (float(num.critical_times) - 1.0)) >= least - 0.01, "and the page says so"); g.act("p0", "stop", {}, t0)
	for role in [0, 1, 2]: g.members.p0.role = role; g.act("p0", "start", {n = 5}, t0); full(g); var x := g.skill_damage([100000, 100000, 100000], role); ok(x <= g.damage([100000, 100000, 100000]) * maxf(float(num.skill_mage), float(num.skill_ranger)) + 1.0, "a skill of class %d is a skill, not a way around: %.2f attacks" % [role, x / g.damage([100000, 100000, 100000])]); g.act("p0", "stop", {}, t0)
	for l in [2, 5, 20]: ok(GuildState.least_hits(1, l) >= GuildState.least_hits(1, l - 1) and GuildState.least_hits(1, l) <= int(num.raid.least_later) + int(num.raid.least_more), "level %d: %d" % [l, GuildState.least_hits(1, l)])
	ok(GuildState.least_hits(0, 1) == 0 and GuildState.most_damage(0, 1) == INF, "the first raid of all is quick")


## The raid is made for who plays, and changes when somebody comes or goes. How much is done stays.
func who() -> void:
	var one: float = GuildState.hp_each(3, 1); var g := guild(4); g.members.p3.played = t0 - 4 * DAY; g.act("p0", "start", {n = 3}, t0); ok(g.raid.who.size() == 3 and near(g.raid.most, 3 * one) and int(g.raid.need) == 3 * int(num.raid.supplies[3]), "three play, so it is made for three"); g.raid.hp = g.raid.most * 0.6; for b in 3: g.raid.brought[b] = int(g.raid.need) / 2
	var was := share(g); g.act("p3", "progress", {kind = "quest", n = 1}, t0 + 60); g.act("p3", "supply", {b = 0}, t0 + 61); ok(g.raid.who.size() == 4 and near(g.raid.most, 4 * one) and near(share(g), was) and int(g.raid.need) == 4 * int(num.raid.supplies[3]), "somebody comes back: larger, and as much is done as before"); ok(absf(g.gathered() - 0.5) < 0.02, "of the supplies too: %.3f" % g.gathered())
	g.act("p9", "join", {name = "New"}, t0 + 90); ok(g.raid.who.size() == 4, "a new member is not counted before they take part"); g.act("p9", "profile", {name = "New", power = [1, 1, 1]}, t0 + 91); var hp: float = g.raid.most; hit(g, "p9", t0 + 95); ok(g.raid.who.has("p9") and float(g.raid.most) < hp * 1.06, "and counts for what they can do: %.3f" % g.raid.who.p9)
	var no := g.act("p9", "hit", {gear = [100, 100, 100]}, t0 + 99); ok(no.ok and near(g.raid.who.p9, 1.0), "whoever attacks with much more than they were counted for, counts for that")
	g.act("p1", "leave", {}, t0 + 200); g.members.p2.played = t0 - 9 * DAY; g.raid.parts = [{}, {}, {}]; g.raid.hits.erase("p2"); g.members.p0.played = t0 + DAY; g.members.p3.played = t0 + DAY; g.members.p9.played = t0 + DAY; was = share(g); var part := g.gathered(); var had: int = g.raid.who.size(); g.tick(t0 + DAY); ok(had == 5 and not g.raid.who.has("p1") and not g.raid.who.has("p2") and g.raid.who.size() == 3, "once a day whoever is gone is no longer counted: %s" % [g.raid.who.keys()]); ok(near(share(g), was) and absf(g.gathered() - part) < 0.02, "with as much done as before")
	g = guild(12, 100); for i in 11: g.members["p%d" % (i + 1)].power = [50, 50, 50]
	g.act("p0", "start", {n = 3}, t0); ok(g.raid.who.p0 == 1.0 and g.raid.who.p1 < 0.6 and float(g.raid.most) < 8 * one, "weaker members make it larger by less: %.2f of twelve" % (float(g.raid.most) / one)); ok(near(g.asks_for(3, t0)[0], g.hp_each(3, 1) * (float(g.raid.most) / one)) or absf(g.asks_for(3, t0)[0] / float(g.raid.most) - 1.0) < 0.01, "and the page says so before")
	g = guild(1); g.act("p0", "start", {n = 3}, t0); full(g); g.raid.hp = g.raid.most * 0.01; g.act("p7", "join", {name = "X"}, t0); g.act("p7", "supply", {b = 0}, t0); ok(g.gathered() == 1.0 and g.raid.hp > 0.0, "full stays full")


## Taking off your equipment before the raid makes it no easier.
func shed() -> void:
	var g := guild(2); g.act("p1", "profile", {name = "P1", power = [1, 1, 1]}, t0); g.act("p0", "start", {n = 3}, t0); var low: float = g.raid.most; g.act("p1", "profile", {name = "P1", power = [100, 100, 100]}, t0 + 5); hit(g, "p1", t0 + 9); ok(low < float(g.raid.most) * 0.6 and near(g.raid.most, 2 * GuildState.hp_each(3, 1)), "it is made for what you attack with")


func pays() -> void:
	var first := []; var g := guild(1, 100, {"0": 1}); g.rng.seed = 3
	for l in [1, 2, 3, 12]:
		g.won["5"] = l - 1; g.act("p0", "start", {n = 5}, t0); ok(g.raid_level() == l and near(g.raid.most, GuildState.hp_each(5, 1) * pow(1.3, l - 1)), "level %d has 1.3 times the health of the one before" % l); g.mail.p0 = []; var was := g.renown; var coins := int(g.members.p0.coins); var points := int(g.chest.n); full(g)
		for i in 4: g.raid.hp = float(g.raid.most) * (0.75 - 0.25 * i) + 0.5 if i < 3 else 1.0; hit(g)
		var m: Dictionary = mail(g, "raid")[0]; var got := [m.minutes, m.mats, int(g.members.p0.coins) - coins, g.renown - was, mail(g, "quarter").size(), int(g.chest.n) - points]; if l == 1: first = got
		print("  level %d: %s" % [l, got]); if l == 1: ok(near(got[0], GuildState.boss(5).minutes) and got[3] == int(GuildState.boss(5).renown) and got[4] == 3 and got[5] >= 3, "the first win pays all: %s" % [got])
		else: ok(near(got[0], first[0] * GuildState.pay_share(l)) and got[1] < first[1] and got[3] == roundi(first[3] * GuildState.pay_share(l)), "a later one %d%%: %s" % [roundi(GuildState.pay_share(l) * 100), got])
	ok(near(GuildState.pay_share(2), 0.55) and GuildState.pay_share(11) == 1.0 and GuildState.pay_share(500) == 1.0, "55 percent at level 2, all from level 11 on"); var easy := GuildState.pay_things(1, 5, 100); ok(easy < GuildState.pay_things(11, 5, 100) and easy > 0, "easy bosses that come back bring fewer things")


## Calling a raid off and starting it again pays no quarter twice.
func called_off() -> void:
	var g := guild(1, 100, {"0": 1}); g.act("p0", "start", {n = 2}, t0); g.raid.hp = g.raid.most * 0.51; hit(g); hit(g); ok(mail(g, "quarter").size() == int(g.raid.quarters) and g.raid.quarters >= 1, "quarters are paid"); var had := mail(g, "quarter").size(); g.act("p0", "stop", {}, t0 + 5); ok(int(g.got["2"]) == had, "and remembered")
	g = GuildState.from_dict(JSON.parse_string(JSON.stringify(g.to_dict(), "", true, true))); g.tick(t0 + 6); g.act("p0", "start", {n = 2}, t0 + 6); ok(share(g) == 1.0, "it begins anew"); g.raid.hp = g.raid.most * 0.51; hit(g); hit(g); ok(mail(g, "quarter").size() == had, "nothing twice: %d" % mail(g, "quarter").size()); g.raid.hp = g.raid.most * 0.251; hit(g); ok(mail(g, "quarter").size() == 3, "the ones after that are"); win(g); ok(not g.got.has("2"), "a win forgets it")
	g.act("p0", "start", {n = 2}, t0 + 7); g.raid.hp = g.raid.most * 0.751; hit(g); ok(mail(g, "quarter").size() == 4, "and the boss pays again when it comes back")


func refill() -> void:
	var g := guild(2); g.act("p0", "start", {n = 0}, t0); g.members.p1.hits = 2.0; g.members.p1.hits_at = t0; win(g); ok(g.hits("p1", t0) == 10.0, "the very first win gives everybody all attacks"); g.act("p0", "start", {n = 1}, t0); g.members.p1.hits = 2.0; g.members.p1.hits_at = t0; win(g); ok(g.won["1"] == 1 and g.hits("p1", t0) == 2.0, "no other does")


func numbers() -> void:
	var r: Dictionary = num.raid; ok(r.hp.size() == 12 and r.supplies.size() == 12 and r.least.size() == 12, "a number for every boss"); for k in range(1, 12): ok(r.hp[k] > r.hp[k - 1] and r.least[k] >= r.least[k - 1] and r.supplies[k] >= r.supplies[k - 1], "boss %d is more than the one before" % k)
	ok(is_finite(GuildState.hp_each(11, 100000)) and GuildState.hp_each(11, 300) < 1e300, "and no level is too high for a number")


## A raid that was on when the guild came to the new rules.
func old() -> void:
	var g := guild(3); g.rules = 0; g.raid = {}; g.raid_week = -1; g.members.p0.power = [9, 9, 9]; ok(g.act("p0", "start", {n = 4}, t0).ok and g.raid.stage == GuildState.PREPARE and not g.raid.has("who"), "an old server prepares a raid first"); for i in 10: g.act("p1", "supply", {b = i % 3}, t0 + i)
	var some := g.gathered(); ok(some > 0.0 and g.supply_factor() == 1.0 and g.raid_level() == 0 and not g.act("p1", "hit", {gear = [9, 9, 9]}, t0 + 20).ok, "nothing new in it"); var was := g.to_dict().duplicate(true); g = GuildState.from_dict(JSON.parse_string(JSON.stringify(was, "", true, true))); g.keep(); g.tick(t0 + 60)
	ok(g.raid.stage == GuildState.FIGHT and int(g.raid.n) == 4 and g.raid_level() == 1 and share(g) == 1.0, "now it can be attacked"); ok(absf(g.gathered() - some) < 0.03 and g.raid.parts[0].has("p1"), "with the supplies it had: %.3f, %.3f" % [some, g.gathered()]); ok(g.act("p1", "hit", {gear = [9, 9, 9]}, t0 + 61).ok and g.act("p1", "supply", {b = 1}, t0 + 62).ok, "and goes on"); ok(g.raid_week == -1, "the week is forgotten")
	var h := GuildState.from_dict(was); for b in 3: h.raid.parts[b].p1 = int(h.raid.need)
	h.raid.stage = GuildState.FIGHT; h.raid.hp = h.raid.most * 0.4; h.raid.quarters = 2; h.raid.hits = {p1 = 12}; h.raid.damage = {p1 = 500.0}; h.raid_week = GuildState.week_of(t0); h.last_raid = {}; h = GuildState.from_dict(JSON.parse_string(JSON.stringify(h.to_dict(), "", true, true))); h.keep(); h.tick(t0 + 60); ok(near(share(h), 0.4) and h.gathered() == 1.0 and int(h.raid.quarters) == 2 and int(h.raid.hits.p1) == 12, "a fight that was on goes on where it was: %.3f" % share(h)); h.act("p0", "stop", {}, t0 + 70); h.act("p0", "start", {n = 4}, t0 + 71); h.raid.hp = h.raid.most * 0.51; hit(h); ok(mail(h, "quarter").is_empty(), "what it has paid is not paid twice")
	h = guild(2); h.rules = 0; h.raid = {}; h.raid_week = GuildState.week_of(t0); h.won = {"3": 2}; h.over_at = 0.0; ok(h.next_raid(t0) > 0.0, "an old server lets you wait for Monday"); h.keep(); h.tick(t0); ok(h.next_raid(t0) == 0.0 and h.act("p0", "start", {n = 3}, t0).ok and h.raid_level() == 3, "a new one does not, and a boss beaten twice has level 3")


func damaged() -> void:
	var g := guild(2, 100, {"0": 1}); g.act("p0", "start", {n = 2}, t0); hit(g); var base := g.to_dict().duplicate(true)
	for k: String in ["who", "brought", "level", "day", "parts", "hits", "damage", "quarters", "need", "size", "hp", "most"]:
		for v: Variant in [null, -5, 1e300, NAN, INF, "x", [], {}, [1, 2], ["a", -1, 1e99], {p0 = "x", zz = -1}, {p0 = 1e99}]:
			var d := base.duplicate(true); d.raid[k] = v; var h := GuildState.from_dict(d); if h == null: ok(false, "loads"); continue
			h.tick(t0 + 60); h.act("p0", "supply", {b = 0}, t0 + 61); hit(h, "p0", t0 + 62); h.tick(t0 + DAY); hit(h, "p1", t0 + DAY); var r := h.raid; var good: bool = r.is_empty() or (is_finite(r.hp) and is_finite(r.most) and r.hp > 0.0 and r.hp <= r.most and r.need > 0 and range(3).all(func(b: int) -> bool: return h.part(b) >= 0 and h.part(b) <= int(r.need)) and h.gathered() <= 1.0 and h.raid_level() >= 1); if not good: ok(false, "%s = %s: %s" % [k, v, str(r).left(300)])
	ok(true, "damaged raids"); for v: Variant in [null, -5, 1e300, NAN, "x", [], {"2": 99, "zz": 1, "40": 2}]: var d := base.duplicate(true); d.over_at = v; d.got = v; d.raid_week = v; var h := GuildState.from_dict(d); h.keep(); h.tick(t0 + 5); ok(h.over_at <= t0 + 5 and h.over_at > 0.0 and h.got.keys().all(func(x: String) -> bool: return x == "2" and h.got[x] <= 3), "when the last one ended, and what was paid: %s %s" % [h.over_at, h.got])


func clocks() -> void:
	var g := guild(2); g.act("p0", "start", {n = 1}, t0 + 50 * DAY); hit(g, "p0", t0 + 50 * DAY); win(g); g.tick(t0); ok(g.over_at <= t0 and not g.may_start("p1", t0 + 60) and g.may_start("p1", t0 + 13 * HOUR), "a clock that was ahead keeps nobody waiting"); g.act("p0", "start", {n = 1}, t0 + 50 * DAY); var most: float = g.raid.most; g.tick(t0 + DAY); g.tick(t0 + 2 * DAY); ok(near(g.raid.most, most) and int(g.raid.day) == floori((t0 + 2 * DAY) / DAY), "nor changes the raid")
	for x: String in ["p0", "p1"]: g.members[x].played = 0.0
	g.tick(t0 + 30 * DAY); ok(not g.raid.is_empty() and g.raid.who.size() >= 1 and g.raid.most > 0.0, "a guild that sleeps keeps its raid")
	g = guild(3); g.act("p0", "start", {n = 3}, t0); hit(g, "p1")
	hit(g, "p0", t0 + 4 * DAY)
	ok(g.raid.who.keys() == ["p0"] and "p1" in g.helpers(), "after everyone was away, only the returning player counts and old helpers still earn rewards")


func same() -> void:
	var g := guild(5, 60); g.won = {"0": 1}; var h := GuildState.from_dict(P.plain(g.to_dict())); h.clock = g.clock; var r := RandomNumberGenerator.new(); r.seed = 4; var t := t0; var good := true; var done := {}
	for i in 900:
		t += r.randf_range(10.0, 1500.0); var x := "p%d" % r.randi_range(0, 4); var op: String = ["hit", "hit", "hit", "hit", "supply", "supply", "progress", "start", "stop", "leave", "join", "profile", "take"][r.randi_range(0, 12)]; if (op == "stop" and r.randf() < 0.9) or (op == "leave" and (x == "p0" or r.randf() < 0.7)): op = "hit"
		var a := {rid = "%d" % i}; match op:
			"hit": a.gear = [160 + i, 160 + i, 160 + i]; if i % 3 == 0: a.how = "skill"
			"supply": a.b = r.randi_range(0, 2)
			"start": a.n = r.randi_range(0, 1)
			"progress": a.merge({kind = "quest", n = 3})
			"join": a.name = x
			"profile": a.merge({name = x, power = [60 + i, 50 + i, 40 + r.randi_range(0, 60)], role = i % 3})
		var o := g.act(x, op, a.duplicate(true), t); var u := h.act(x, op, a.duplicate(true), t); if o.ok: done[op] = int(done.get(op, 0)) + 1
		if o.get("won", false): done.won = int(done.get("won", 0)) + 1
		var no: String = P.differ(P.plain(o), P.plain(u)) + P.differ(P.plain(g.to_dict()), P.plain(h.to_dict())); if no != "": good = false; print("  ", i, " ", op, " ", no); break
		if i % 9 == 0: h = GuildState.from_dict(P.plain(h.to_dict())); h.clock = g.clock; h.owed = g.owed.duplicate(true)
	ok(good and done.get("hit", 0) > 100 and done.get("won", 0) > 0, "server and game stay the same: %s" % done)


## What Astra found on 27 Dec 2026: ways to have a raid done sooner, or to be paid for less.
func fair() -> void:
	var one: float = GuildState.hp_each(3, 1); var g := guild(20, 3000); g.act("p0", "profile", {name = "P0", power = [900000, 900000, 900000]}, t0); g.act("p0", "start", {n = 3}, t0); ok(near(g.raid.most, 20 * one), "somebody very strong does not make it small for others who do as much as one may: %.2f" % (float(g.raid.most) / one)); ok(near(g.asks_for(3, t0)[0], g.raid.most), "and the page says so")
	full(g); ok(g.at_most([3000, 3000, 3000]) and near(g.damage([3000, 3000, 3000]) * int(num.raid.least[3]), one), "each of them needs all %d attacks" % int(num.raid.least[3])); g.raid.boost = 10; ok(near(g.damage([3000, 3000, 3000]) * int(num.raid.least[3]), one * 1.1), "what clan tasks add still helps"); g.raid.brought = [0, 0, 0]; ok(near(g.damage([3000, 3000, 3000]) * int(num.raid.least[3]), one * 1.1 * float(num.raid.supply_least)), "and so do supplies")
	g = guild(2); g.act("p0", "start", {n = 3}, t0); hit(g, "p1"); g.members.p0.played = t0 + 4 * DAY; var was := share(g); g.tick(t0 + 4 * DAY); ok(not g.raid.who.has("p1") and near(share(g), was) and "p1" in g.helpers(), "whoever helped and then stopped playing is not waited for, and is still paid"); g.act("p1", "hit", {gear = [100, 100, 100]}, t0 + 4 * DAY + 5); ok(g.raid.who.has("p1"), "until they are back")
	g = guild(1); g.act("p0", "start", {n = 11}, t0)
	var copy := GuildState.from_dict(P.plain(g.to_dict())); copy.clock = t0
	var many := 0; var identical := true
	for i in 400:
		var o := hit(g, "p0", t0, {rid = "r%d" % i})
		var other := hit(copy, "p0", t0, {rid = "different%d" % i})
		if not o.has("critical") or o.get("critical") != other.get("critical"): identical = false
		if o.get("critical", false): many += 1
	ok(identical, "changing request IDs leaves every critical hit unchanged")
	ok(many > 20 and many < 90, "about one in eight: %d of 400" % many)


## Leaving a guild brings no new attacks, and the first raid of a new one is a present only once.
func moved() -> void:
	var g := guild(1); g.act("p0", "start", {n = 0}, t0); win(g); var first: Dictionary = mail(g, "raid")[0]; g.members.p0.hits = 1.5; g.members.p0.hits_at = t0; g.members.p0.pat = 2.0; g.members.p0.pat_at = t0; g.act("p0", "leave", {}, t0); ok(g.rest.has("p0"), "what goes with them"); var r: Dictionary = JSON.parse_string(JSON.stringify(g.rest.p0))
	var h := guild(1); h.id = "other"; h.rest_for("p0", r); ok(near(h.hits("p0", t0), 1.5) and near(h.pat("p0", t0), 2.0) and near(h.hits("p0", t0 + 1200), 3.5), "the same attacks in the next guild"); h.act("p0", "start", {n = 0}, t0); h.raid.hp = 1.0; ok(h.act("p0", "hit", {gear = [100, 100, 100]}, t0).won and h.hits("p0", t0) < 1.0, "its first win gives them none"); var again: Dictionary = mail(h, "raid")[0]; ok(near(again.minutes, first.minutes * GuildState.pay_share(2)) and again.mats < first.mats, "and pays what it pays later: %s, %s" % [again.minutes, again.mats])
	h = guild(2); h.rest_for("p0", r); h.act("p0", "start", {n = 0}, t0); h.act("p1", "supply", {b = 0}, t0); win(h); ok(near(mail(h, "raid", "p1")[0].minutes, first.minutes) and h.hits("p1", t0) == 10.0, "somebody new beside them gets all of it")
	var coins := GuildState.pay_things(0, 2, int(num.coins.raid))
	ok(int(mail(h, "raid")[0].coins) == coins and h.members.p0.coins == coins + int(num.coins.hit) and mail(h, "raid", "p1")[0].coins == num.coins.raid, "each member gets the coins in their letter")
	ok(mail(h, "quarter").size() == 3 and mail(h, "quarter").all(func(m: Dictionary) -> bool: return m.mats == 0 and near(m.minutes, again.minutes * num.quarter)), "milestones only pay their share of gold")
	var saved := GuildState.from_dict(P.plain(h.to_dict()))
	ok(saved.members.p0.back == 1 and saved.members.p1.back == 1 and saved.members.p1.refilled, "wins and refills survive a save")
	h.rest_for("p0", {hits = "x", day = 3, at = 1e300}); h.rest_for("p0", null); h.rest_for("nobody", r)
	ok(h.hits("p0", t0) >= 0.0 and h.members.p0.back == 1, "damaged ones do no harm")

	g = guild(2); g.act("p0", "start", {n = 0}, t0); win(g)
	g.act("p2", "join", {name = "New"}, t0); g.act("p2", "patrol", {}, t0)
	ok(g.members.p2.points > 0 and g.rest_of("p2", t0).back == 0, "patrol points in a guild with past victories do not count as a win")
	var old_save := P.plain(g.to_dict()) as Dictionary
	for x: String in old_save.members: old_save.members[x].erase("back")
	saved = GuildState.from_dict(old_save)
	ok(saved.members.p0.back == 1 and saved.members.p2.back == 0, "an older save remembers the last winning team")
	var idle := g.rest_of("p1", t0); idle.hits = 2.0
	h = guild(2); h.rest_for("p1", idle); h.act("p0", "start", {n = 0}, t0); win(h)
	ok(h.hits("p1", t0) == 2.0, "sitting out both raids cannot earn a second refill")
