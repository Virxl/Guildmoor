extends SceneTree
## godot --headless --path . --script res://dev/test_patrol.gd     Patrols, help with materials, the extra weekly chests, and what a look may show. All of it is new in 0.24 and waits until whoever keeps the true copy knows it.
const DAY := 86400.0
var bad := 0; var n := 0; var num: Dictionary = GuildState.num
func ok(c: bool, what: String) -> void: n += 1; if not c: bad += 1; print("FAIL ", what)
func _init() -> void:
	sizes(); three(); luck(); paid(); wish(); chests(); before(); same(); damaged(); clocks(); looks(); letters(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)

## A guild that has won its first raid. The first day begins at midnight.
var t0 := GuildState.week_start(2900) + DAY
func guild(many := 1, won := true) -> GuildState:
	var g := GuildState.found("p0", {name = "P0"}, "Iron Wolves", 1, 1, t0); g.rng.seed = 5; g.id = "test"
	for i in many - 1: g.act("p%d" % (i + 1), "join", {name = "P%d" % (i + 1)}, t0)
	if won: g.won = {"0": 1}
	g.tick(t0); return g
## Attacks until there is no patrol or nobody has any left. Says how many were made.
func fight(g: GuildState, now: float, most := 999) -> int:
	var out := 0
	for x: String in g.members: while out < most and g.act(x, "patrol", {}, now).ok: out += 1
	return out
func total(g: GuildState) -> int: return GuildState.total(g.patrol.by)
## One attack that is or is not critical, whichever is asked for.
var last := 0
func rid(g: GuildState, lucky: bool, who := "p0") -> String:
	last += 1; while g.pat_lucky(who) != lucky: g.patrol.no = int(g.patrol.no) + 1
	return "r%d" % last


func sizes() -> void:
	var each := int(num.patrol.each); for many: int in [1, 3, 12]: ok(int(guild(many).patrol.need) == each * many, "%d members: %d attacks" % [many, each * many])
	ok(guild(1, false).patrol.is_empty(), "none before the first raid is won"); var g := guild(3); ok(not g.act("p0", "patrol", {}, t0).get("done", true), "one attack does not finish it")
	g.act("p0", "patrol", {}, t0 + 60); var no := int(g.patrol.no); g.members.p1.played = t0 - 3 * DAY; g.members.p2.played = t0 - 3 * DAY; g.members.p0.played = t0 + DAY; g.tick(t0 + 3600)
	ok(int(g.patrol.need) == each * 3, "it keeps its size on the same day"); g.tick(t0 + DAY + 1); ok(int(g.patrol.no) == no and total(g) >= 2 and int(g.patrol.need) == each, "the next day it is still there, made for one: %s" % g.patrol)
	for x: String in ["p1", "p2"]: g.members[x].played = t0 + 2 * DAY
	g.tick(t0 + 2 * DAY + 1); ok(int(g.patrol.need) == each and int(g.patrol.no) == no, "and never gets larger"); var h := guild(3); fight(h, t0, 15); var had := total(h); h.members.p1.played = 0.0; h.members.p2.played = 0.0; h.members.p0.played = t0 + DAY; h.tick(t0 + DAY + 1); ok(int(h.patrol.need) == maxi(had + 1, each) and not h.patrol.by.is_empty(), "one that is nearly done needs one attack more: %s" % h.patrol)


func three() -> void:
	var g := guild(); var hits: float = g.members.p0.hits; ok(is_equal_approx(g.pat("p0", t0), num.patrol.hold), "eight are there"); var made := fight(g, t0); ok(made == int(num.patrol.hold), "and can be made at once: %d" % made); ok(g.act("p0", "patrol", {}, t0).why == "no_hits" and g.members.p0.hits == hits, "then none is left, and the raid's are untouched")
	ok(is_equal_approx(g.next_pat("p0", t0), num.patrol.every), "one is back after 45 minutes"); ok(not g.act("p0", "patrol", {}, t0 + num.patrol.every - 2).ok and g.act("p0", "patrol", {}, t0 + num.patrol.every + 2).ok, "not a moment before"); ok(is_equal_approx(g.pat("p0", t0 + 6 * 3600 + 2 * num.patrol.every), 8.0) and g.next_pat("p0", t0 + DAY) == 0.0, "all are back after six hours, never more")
	for h: float in [7.0, 14.0, 21.0]: fight(g, t0 + h * 3600)
	ok(int(g.patrol.won) == 3 and int(g.patrol.need) == 0 and not g.patrolling() and g.members.p0.points > 0, "somebody alone finishes three a day: %s" % g.patrol); ok(g.act("p0", "patrol", {}, t0 + 23.9 * 3600).why == "no_patrol", "there is no fourth"); g.tick(t0 + DAY + 1); ok(int(g.patrol.won) == 0 and g.patrolling() and int(g.patrol.no) == 4, "the next day has new ones")
	var places := {}; for i in 24: places[int(g.patrol.n)] = 1; var was := int(g.patrol.n); g._new_patrol(t0); ok(int(g.patrol.n) != was and g.patrol.n < 12, "another place than before")
	ok(places.size() >= 3, "at least three places")


func luck() -> void:
	var g := guild(3); var a := {rid = rid(g, false)}; var out := g.act("p0", "patrol", a, t0); var was := total(g); var again := g.act("p0", "patrol", a, t0); ok(out.ok and again == out and total(g) == was and was == 1, "the same request counts once"); g.act("p0", "patrol", {rid = rid(g, true)}, t0); ok(total(g) == was + 2, "a critical attack counts twice")
	fight(g, t0, int(g.patrol.need) - total(g) - 1); while total(g) < int(g.patrol.need) - 1: g.members.p0.pat = 8.0; g.act("p0", "patrol", {rid = rid(g, false)}, t0)
	var h := GuildState.from_dict(g.to_dict().duplicate(true)); h.members.p1.pat = 8.0; h.clock = t0; h.act("p1", "patrol", {rid = rid(h, true, "p1")}, t0); ok(int(h.patrol.won) == int(g.patrol.won) + 1 and total(h) == 0, "the last one is not counted twice, and nothing goes to the next patrol")


func paid() -> void:
	var g := guild(3); var no := int(g.patrol.no); var renown := g.renown; for x: String in ["p0", "p1"]: g.act(x, "patrol", {}, t0)
	while int(g.patrol.no) == no: g.members.p0.pat = 8.0; g.act("p0", "patrol", {}, t0 + 5)
	var of := func(x: String) -> Array: return g.mail[x].filter(func(m: Dictionary) -> bool: return m.what == "patrol")
	ok(of.call("p0").size() == 1 and of.call("p1").size() == 1 and of.call("p2").is_empty(), "whoever helped is paid once, the others not"); var m: Dictionary = of.call("p1")[0]; ok(m.minutes == 8.0 and m.mats == 1 and g.renown == renown + 1, "eight minutes, a material, and renown for the guild"); ok(g.chest.n == 0, "nothing for the weekly chest")
	ok(g.log_[-1].what == "patrol" or g.log_[0].what == "patrol", "and a line in the log"); g.act("p1", "leave", {}, t0 + 9); ok(g.owed.get("p1", []).any(func(q: Dictionary) -> bool: return q.what == "patrol"), "it still comes after leaving")
	var h := guild(3); h.act("p1", "patrol", {}, t0); h.act("p1", "leave", {}, t0 + 1); no = int(h.patrol.no); while int(h.patrol.no) == no: h.members.p0.pat = 8.0; h.act("p0", "patrol", {}, t0 + 5)
	ok(h.log_.any(func(e: Dictionary) -> bool: return e.what == "patrol"), "somebody who left does not stop it")


func wish() -> void:
	var g := guild(1); ok(not g.may_wish("p0", t0) and not g.act("p0", "wish", {}, t0).ok, "nobody asks alone"); g = guild(8); ok(g.act("p0", "wish", {}, t0).ok and g.asks("p0", t0), "a member asks"); ok(g.act("p0", "wish", {}, t0 + 9).why == "asked_today", "once a day"); ok(not g.act("p0", "help", {who = "p0"}, t0).ok and not g.act("p1", "help", {who = "p2"}, t0).ok and not g.act("p1", "help", {who = "nobody"}, t0).ok and not g.act("p1", "help", {}, t0).ok, "not for yourself, nor for somebody who has not asked")
	var coins := int(g.members.p1.coins); ok(g.act("p1", "help", {who = "p0"}, t0).ok and int(g.members.p1.coins) == coins + 2, "help brings two coins"); ok(g.act("p1", "help", {who = "p0"}, t0 + 5).why == "helped", "once"); for i in 3: ok(g.act("p%d" % (i + 2), "help", {who = "p0"}, t0).ok, "up to four")
	ok(not g.act("p5", "help", {who = "p0"}, t0).ok and not g.asks("p0", t0), "no fifth"); var got: Array = g.mail.p0.filter(func(m: Dictionary) -> bool: return m.what == "help"); ok(got.size() == 4 and got.all(func(m: Dictionary) -> bool: return m.mats == 2 and m.minutes == 0.0 if m.has("minutes") else m.mats == 2), "two materials from each: %s" % [got.map(func(m: Dictionary) -> String: return m.kind)])
	ok(g.act("p0", "wish", {}, t0 + 3600).why == "asked_today", "a full one is not asked again on the same day"); g.act("p0", "leave", {}, t0 + 7200); g.act("p0", "join", {name = "P0"}, t0 + 7300); ok(not g.act("p0", "wish", {}, t0 + 7400).ok, "nor after leaving and coming back"); ok(g.act("p0", "wish", {}, t0 + DAY + 5).ok, "the next day it can")
	ok(not g.asks("p0", t0 + 2 * DAY + 6), "it is open for a day"); g = guild(8); for i in 7: g.act("p%d" % (i + 1), "wish", {}, t0)
	coins = int(g.members.p0.coins); var out := []; for i in 7: out.append(g.act("p0", "help", {who = "p%d" % (i + 1)}, t0).coins)
	ok(out == [2, 2, 2, 2, 2, 0, 0] and int(g.members.p0.coins) == coins + 10, "coins for the first five helps of a day: %s" % [out]); ok(g.mail.p7.any(func(m: Dictionary) -> bool: return m.what == "help"), "the materials arrive all the same")


func chests() -> void:
	var g := guild(2); ok(g.chest_steps() == 0 and g.chest_next() == 5, "none yet"); ok(range(7).map(func(k: int) -> int: return g.chest_need(k)) == [5, 10, 15, 25, 35, 45, 55], "at 5, 10, 15, 25, 35, 45 and 55"); var steps := []
	for i in 60: g._fill(1, t0); var open := g.chests("p0"); if steps.is_empty() or steps[-1][1] != open: steps.append([g.chest.n, open])
	ok(steps.map(func(s: Array) -> int: return s[0]).slice(-7) == [5, 10, 15, 25, 35, 45, 55], "each opens at its number: %s" % [steps]); ok(g.act("p0", "chest", {}, t0).ok, "you open yours"); var got: Array = g.mail.p0.filter(func(m: Dictionary) -> bool: return m.what == "chest"); ok(got.size() == 7 and got[-1].minutes == 20.0 and got[-1].mats == 4 and got[-1].coins == 15, "seven rewards, the last ones smaller: %d" % got.size())
	ok(not g.act("p0", "chest", {}, t0).ok and g.mail.p0.size() == got.size(), "once"); g.tick(t0 + 8 * DAY); var late: Array = g.mail.p1.filter(func(m: Dictionary) -> bool: return m.what == "chest"); ok(late.size() == 7 and late.all(func(m: Dictionary) -> bool: return m.late), "on Monday the others get theirs by mail: %d" % late.size()); ok(g.mail.p0.filter(func(m: Dictionary) -> bool: return m.what == "chest").size() == 7 and g.chest.n == 0, "nothing comes twice")


## A guild on a server from before 0.24, seen by this game.
func before() -> void:
	var g := guild(3); g.rules = 0; g.patrol = {}; g.wishes = {}; for i in 40: g._fill(1, t0)
	g.act("p0", "donate", {k = 0}, t0 + 5); g.act("p0", "say", {text = "Hello"}, t0 + 6); g.tick(t0 + 3 * DAY)
	ok(g.patrol.is_empty() and not g.patrolling() and g.wishes.is_empty() and not g.may_wish("p0", t0 + 3 * DAY), "nothing new is made up"); ok(g.chest_steps() == 3, "three chests"); ok(not g.act("p0", "patrol", {}, t0 + 3 * DAY).ok and not g.act("p0", "wish", {}, t0 + 3 * DAY).ok, "and nothing new can be done")
	g.keep(); g.tick(t0 + 3 * DAY + 1); ok(g.patrolling() and g.chest_steps() == 5 and g.may_wish("p0", t0 + 3 * DAY + 1), "after the update of the server it is there"); var v := g.version; g.keep(); ok(g.version == v, "once")


## The game plays every request on its own copy too. Both have to be the same after each.
func same() -> void:
	var g := guild(4); var h := GuildState.from_dict(JSON.parse_string(JSON.stringify(g.to_dict(), "", true, true)))
	h.clock = g.clock; ok(differ(plain(g.to_dict()), plain(h.to_dict())) == "", "a copy is the same"); var r := RandomNumberGenerator.new(); r.seed = 11; var t := t0; var all_ok := true; var done := {}
	for i in 600:
		t += r.randf_range(20.0, 4000.0); var who := "p%d" % r.randi_range(0, 3); var op: String = ["patrol", "patrol", "patrol", "wish", "help", "help", "chest", "progress", "take", "leave", "join"][r.randi_range(0, 10)]; if op == "leave" and (who == "p0" or r.randf() < 0.6): op = "patrol"
		var a := {rid = "%d" % i}; if op == "help": a.who = "p%d" % r.randi_range(0, 3)
		if op == "join": a.name = who
		if op == "progress": a.merge({kind = "quest", n = 1})
		var x := g.act(who, op, a.duplicate(), t); var y := h.act(who, op, a.duplicate(), t); if x.ok: done[op] = int(done.get(op, 0)) + 1
		var no := differ(plain(x), plain(y)) + differ(plain(g.to_dict()), plain(h.to_dict())); if no != "": all_ok = false; print("  ", i, " ", op, " ", no); break
		if i % 7 == 0: h = GuildState.from_dict(JSON.parse_string(JSON.stringify(h.to_dict(), "", true, true))); h.clock = g.clock; h.owed = g.owed.duplicate(true)
	ok(all_ok and done.get("patrol", 0) > 50 and done.get("help", 0) > 10, "the same after 600 requests: %s" % done)


## Where two values differ, or "". The last digits of a number may: the text of a message has fifteen of them.
static func differ(u: Variant, w: Variant) -> String:
	if u is Dictionary and w is Dictionary and u.size() == w.size():
		for q: String in u: if not w.has(q) or differ(u[q], w[q]) != "": return q + "." + (differ(u[q], w[q]) if w.has(q) else "gone")
		return ""
	if u is Array and w is Array and u.size() == w.size():
		for i in u.size(): if differ(u[i], w[i]) != "": return "%d.%s" % [i, differ(u[i], w[i])]
		return ""
	return "" if (u is float and w is float and absf(u - w) <= 1e-9 * maxf(1.0, absf(u))) or (typeof(u) == typeof(w) and u == w) else ("%s | %s" % [u, w]).left(300)
static func plain(x: Variant) -> Variant: return JSON.parse_string(JSON.stringify(x, "", true, true))
func damaged() -> void:
	var base := guild(3).to_dict()
	for v: Variant in [null, 7, "x", [], {}, {no = -4, need = -1}, {no = "a", n = 99, need = "b", by = 7, day = {}, won = 1e99}, {no = 3, n = 2, need = 5, by = {p0 = 9, p1 = "x"}, day = 1e18, won = 2, at = INF}, {no = 1e300, need = 1e300, by = {p0 = -1}}]:
		var d := base.duplicate(true); d.patrol = v; d.wishes = v; var g := GuildState.from_dict(d); ok(g != null, "loads"); if g == null: continue
		g.tick(t0 + 10); ok(int(g.patrol.need) >= 0 and int(g.patrol.need) <= 100000 and (int(g.patrol.need) == 0 or total(g) < int(g.patrol.need)) and int(g.patrol.n) in range(12), "a patrol that can be: %s" % g.patrol); for i in 3: g.act("p0", "patrol", {}, t0 + 11 + i); g.act("p1", "wish", {}, t0 + 12); g.act("p2", "help", {who = "p1"}, t0 + 13); g.tick(t0 + DAY); g.tick(t0 + 2 * DAY); ok(g.patrolling(), "and the days go on")
	for v: Variant in [null, "x", -5, 1e99, NAN]:
		var d := base.duplicate(true); d.members.p0.pat = v; d.members.p0.pat_at = v; d.rules = v; var g := GuildState.from_dict(d); g.keep(); g.tick(t0 + 5); var x := g.pat("p0", t0 + 5); ok(x >= 0.0 and x <= 8.0 and is_finite(x), "attacks between none and eight: %s" % x)
	var d := base.duplicate(true); d.wishes = {p0 = {at = t0, day = floori(t0 / DAY), by = {p1 = 1}}, p9 = 3, gone = {at = "x"}}; var g := GuildState.from_dict(d); g.tick(t0 + 5); ok(g.asks("p0", t0 + 5) and not g.asks("gone", t0) and not g.wishes.has("p9"), "a good wish stays")


func clocks() -> void:
	var g := guild(2); fight(g, t0 + 60); g.act("p0", "wish", {}, t0 + 60); var ahead := t0 + 40 * DAY; g.tick(ahead); fight(g, ahead); g.act("p1", "wish", {}, ahead); var back := t0 + 120; g.clock = back; g.tick(back); var no := int(g.patrol.no); ok(int(g.patrol.day) == floori(back / DAY), "the clock is put right, and so is the day")
	ok(g.pat("p0", back) >= 0.0 and g.pat("p0", back) <= 8.0, "attacks stay what they were: %s" % g.pat("p0", back)); g.tick(back + 7 * 3600); ok(g.pat("p0", back + 7 * 3600) >= 0.0, "they come back"); ok(not g.wishes.has("p1") or float(g.wishes.p1.at) <= back + 130.0, "a wish from the future is not"); g.tick(back + DAY); fight(g, back + DAY + 5); ok(int(g.patrol.day) == floori((back + DAY) / DAY) and int(g.patrol.no) >= no, "and the next day comes"); var wait := 0
	for i in 30: if not g.may_wish("p1", back + i * 3600.0) and not g.asks("p1", back + i * 3600.0): wait += 1
	ok(wait <= 25, "nobody waits for longer than a day to ask: %d hours" % wait)
	var made := 0; for i in 20: g.tick(back + DAY * (2 + i % 2)); made += fight(g, back + DAY * (2 + i % 2))
	ok(made <= 16 + 16 + 2, "setting the clock to and fro gives nothing: %d attacks" % made)


class Till:
	func allowed(who: String, k: String, v: int) -> bool: return who == "a" and k in ["trim", "tag"] and v < 3
func looks() -> void:
	for k: String in ["trim", "paint", "tag"]:
		ok(k in GuildState.LOOK and GuildState.OWN.has(k), "known: " + k); var most := int(GuildState.OWN[k]); ok(GuildState._look({k: most})[k] == most and GuildState._look({k: most + 1})[k] == 0, "up to %d" % most)
		for v: Variant in [null, "x", -3, 1e30, NAN, [], {}]: ok(GuildState._look({k: v})[k] == 0, "damaged is nothing: %s" % [v])
	ok([GuildState.OWN.trim, GuildState.OWN.paint, GuildState.OWN.tag] == [13, 5, 5], "thirteen, five and five"); var s := ClanServer.new(); var look := {skin = 2, trim = 2, paint = 1, tag = 3}
	ok(s._own_looks("a", look) == {skin = 2, trim = 0, paint = 0, tag = 0}, "a server without a shop takes them away"); ok(look.trim == 2, "and leaves what it was given"); s.store = Till.new(); ok(s._own_looks("a", look) == {skin = 2, trim = 2, paint = 0, tag = 0} and s._own_looks("b", look).trim == 0, "with one, what this player has"); for v: Variant in [null, 5, "x", []]: ok(s._own_looks("a", v) == {trim = 0, paint = 0, tag = 0}, "whatever comes")


## A game from before 0.24 does not get the new letters: it would throw them away, and ask again.
func letters() -> void:
	var s := ClanServer.new(); var c := ClanServer.Conn.new(); var all := ["quarter", "raid", "goal", "shop", "chest", "rank", "patrol", "help"].map(func(w: String) -> Dictionary: return {what = w}); var got := func(l: int) -> Array: c.level = l; return s._letters(c, all).map(func(m: Dictionary) -> String: return m.what)
	ok("patrol" not in got.call(3) and "help" not in got.call(3) and "rank" in got.call(3), "0.23 gets what it knows"); ok(got.call(4).size() == 8 and OnlineGuild.LEVEL >= 4, "0.24 gets everything")
