extends SceneTree
const Depths = preload("res://play/depths.gd")
var bad := 0
var checks := 0
var data: Dictionary = Phone.read("res://content.json")
func ok(test: bool, message: String) -> void:
	checks += 1
	if not test: bad += 1; print("FAIL ", message)

func _init() -> void:
	var game := Game.new(data); game.reset(); game.made = true; game.me.name = "Wren"
	game.path = "user://depths_test.json"; game.met.append("grown")
	game.rules.lv[0] = 50; game.boosts()
	var d: Depths = game.feature("depths")
	for i in 2:
		ok(not d.open() and not d.begin(), "locked before the second boss")
		game.road.append({n = i, star = 1, cash = 50, bags = 0, at = game.now(), first = true, part = 1.0, drops = []})
	d.refresh(); ok(d.open() and d.runs == 1, "one descent on unlocking")
	game.skip += 12 * GuildState.DAY; d.refresh()
	ok(d.runs == 6, "six at most")
	d.raid().lv.assign([100, 100, 100])
	ok(d.begin() and not d.begin() and d.runs == 5, "entry spent once")
	ok(d.offer().size() == 3 and not d.enter(0) and not d.pick("crown") and not d.pick("nothing"), "first a relic, only one of those on offer")
	var offer := d.offer(); ok(d.offer() == offer and d.pick(offer[0].id) and d.has(offer[0].id) and d.offer().is_empty(), "one relic")
	var first := d.doors(); var seed_: String = d.run.seed; rooms(d)
	ok(d.enter(first.map(func(q: Dictionary) -> int: return q.cost).find(0) if first.any(func(q: Dictionary) -> bool: return q.cost == 0) else 0) and d.record == 1 and d.run.hearts >= 7, "first door")
	var before := d.doors(); var bag := JSON.stringify(d.run.bag); var money := float(d.run.gold)
	ok(game.save(), "save in a room")
	var copy := Game.new(data); copy.path = game.path
	ok(copy.load_save(), "real save loads")
	var other: Depths = copy.feature("depths")
	ok(JSON.stringify(other.doors()) == JSON.stringify(before) and JSON.stringify(other.run.bag) == bag and is_equal_approx(other.run.gold, money) and other.run.relics == d.run.relics, "same doors, relics and loot")
	other.raid().lv.assign([0, 0, 0]); copy.skip += GuildState.DAY; other.refresh()
	ok(JSON.stringify(other.doors()) == JSON.stringify(before) and other.runs == 6, "a new day and changing gear do not reroll an open descent")
	other.finish(); ok(other.begin() and other.run.seed != seed_, "next entry uses the new map")
	var steps := 0
	while not other.run.is_empty() and steps < 100:
		steps += 1; if other.run.due > 0: ok(other.pick(other.offer()[0].id), "a relic that is due can be picked"); continue
		var i := other.doors().map(func(q: Dictionary) -> bool: return q.cost <= other.run.hearts).find(true)
		if not other.enter(i): break
	ok(other.run.is_empty() and other.last.reason == "Out of hearts" and (other.last.lamp > 0) == (other.last.at > other.last.start), "ends by itself, with a lantern")
	ok(other.last.gold > 0 or not other.last.bag.is_empty(), "loot is kept")
	d.finish(); ok(d.last.at == 1 and not d.enter(0), "can go home and cannot collect twice")
	ok(d.begin() and d.run.seed == seed_ and d.offer() == offer, "same day, same floors")
	guardian(d); relics(d); more_runs(game, d); damaged(d)
	var saved := d.to_dict().duplicate(true)
	d.from_dict(saved)
	lanterns(game, d)
	print("RESULT %d checks, %d failed" % [checks, bad])
	quit(1 if bad else 0)

func lanterns(game: Game, d: Depths) -> void:
	var gl := d.guild(); gl.create("Wolves", 0, 0)
	var g := gl.state(); var t := gl.now(); var me := gl.link.me
	for i in 5: g.act("mate%d" % i, "join", {name = "Friend %d" % i}, t)
	g.act(me, "lantern", {floor = 7}, t)
	ok(not g.act(me, "light", {who = me, floor = 7}, t).ok and not g.act("mate0", "light", {who = me, floor = 8}, t).ok, "only another member at that floor")
	for i in 5:
		for j in 2: g.act("mate%d" % i, "light", {who = me, floor = 7}, t)
	var letters := GuildState.letters_(g.mail[me])
	ok(letters.size() == 3 and letters[1].kind == "Friend 1", "three different helpers paid today")
	var server := ClanServer.new(); var c := ClanServer.Conn.new(); c.level = 5
	ok(server._letters(c, letters).is_empty(), "old clients keep new letters waiting")
	c.level = OnlineGuild.LEVEL
	ok(server._letters(c, letters).size() == 3, "new client receives thanks")
	var bank := game.rules.bank; gl.settle()
	ok(game.rules.bank > bank and d.thanks.contains("Friend"), "received income and a name")
	var now := t + GuildState.DAY
	g.act("mate0", "light", {who = me, floor = 7}, now)
	ok(g.mail[me].size() == 1, "the same lantern can help tomorrow")
	d.finish(); d.runs = 1; d.record = 0; d.begin()
	for i in 3: g.act("mate%d" % i, "lantern", {floor = i + 2}, t)
	d.pick(d.offer()[0].id); d.run.hearts = 5; ok(d.lamps() == [["Friend 2", 4], ["Friend 1", 3], ["Friend 0", 2]], "lanterns of the guild")
	for i in 3: d.run.at = i + 2; d._arrive()
	ok(d.run.found.size() == 2, "at most two lanterns in one descent")


## Every zone has its spring, vault, trader and shaft once, behind one of the two doors before, and what a door says comes true.
func rooms(d: Depths) -> void:
	var kept := d.run.duplicate(true)
	for z in 7:
		var seen := {}
		for o in range(1, 11):
			var f := z * 10 + o; d.run.at = f; d.run.hearts = 10; var per := [0, 0]
			for branch in 2:
				d.run.branch = branch; var a := d.doors(); ok(a.size() == (3 if o == 10 else 2), "doors on floor %d" % f)
				for i in a.size():
					var q: Dictionary = a[i]; if q.kind not in ["fight", "guardian"]: seen[q.kind] = seen.get(q.kind, []) + [[f, branch]]; per[branch] += 1
					if q.kind == "shaft": ok(o <= 8, "a shaft never passes a guardian")
					ok(q.cost >= 0 and q.cost <= 5 and (q.gold > 0.0) != (q.n > 0) or q.kind in ["spring", "trader", "shaft"], "price and loot on %d" % f)
					if Depths.zone(f).id == "dark": ok(q.ahead == "" and q.next_cost == -1, "nothing to see in the dark"); continue
					var at: int = f + (2 if q.kind == "shaft" else 1); d.run.at = at; d.run.branch = i; var low: int = d.doors().map(func(x: Dictionary) -> int: return x.cost).min(); d.run.at = f; d.run.branch = branch
					ok(q.next_cost == low, "the cheapest way on from %d by %d" % [f, i])
			ok(per[0] == 0 or per[1] == 0, "behind one door only on %d" % f)
		for k: String in ["spring", "vault", "trader", "shaft"]: ok(seen.get(k, []).size() == 1, "one %s in zone %d" % [k, z])
	d.run.at = Depths.LIMIT; ok(d.doors()[0].ahead == "End", "no way on beyond the last floor"); d.run = kept

func to(d: Depths, f: int, held: Array) -> void: d.run.at = f; d.run.branch = 0; d.run.hearts = 10; d.run.due = 0; d.run.relics = held
func guardian(d: Depths) -> void:
	d.record = 9; to(d, 10, []); var a := d.doors(); ok(a.size() == 3 and a.all(func(q: Dictionary) -> bool: return q.kind == "guardian" and q.cost >= 2), "three ways to fight a guardian")
	ok(a.filter(func(q: Dictionary) -> bool: return q.spot).size() == 1 and a.filter(func(q: Dictionary) -> bool: return q.spot)[0].cost == a.map(func(q: Dictionary) -> int: return q.cost).min(), "its weak spot is the cheapest with equal strengths")
	var bonus := d.bonus(); var n := d.arm().count(bonus); ok(bonus in ["boss0", "boss1"] and d.enter(2) and d.arm().count(bonus) == n + 1, "one needed material from a beaten boss")
	ok(d.run.due == 1 and d.known(Depths.relic("flask")) and not d.known(Depths.relic("crowbar")), "a relic to pick, and a new one to find"); ok(d.checkpoint() == 10, "the place is kept")
	d.pick(d.offer()[0].id); d.finish(); ok(d.begin() and d.run.at == 11 and d.bonus() == "", "the next descent starts below it")

func find(d: Depths, kind: String, zone: String) -> Array:
	for f in range(1, 61):
		if Depths.zone(f).id != zone: continue
		for b in 2:
			d.run.at = f; d.run.branch = b; var a := d.doors(); for i in a.size(): if a[i].kind == kind: return [f, b, i]
	return []
func relics(d: Depths) -> void:
	d.run.gear = [0, 0, 0]
	for i in 3:
		var id_: String = ["whetstone", "prism", "ward"][i]; var hit := 0
		for f in range(1, 9):
			to(d, f, []); var a := d.doors(); d.run.relics = [id_]; var b := d.doors()
			for k in 2: if a[k].kind == "fight": var less: int = a[k].cost - b[k].cost; ok(less == int(a[k].weak == i) and a[k].n == b[k].n and a[k].gold == b[k].gold, "%s on floor %d" % [id_, f]); hit += less
		ok(hit > 0, id_ + " does something")
	to(d, 1, []); for f in 9: d.run.at = f + 1; d.run.relics = []; var a := d.doors(); d.run.relics = ["purse", "satchel"]; var b := d.doors(); for k in 2: if a[k].kind == "fight": ok(b[k].gold == a[k].gold * 1.5 if a[k].gold > 0.0 else b[k].n == a[k].n + d.run.times, "more loot")
	var at := find(d, "spring", "cellar"); d.record = 90
	for q: Array in [[[], 2], [["flask"], 4]]: to(d, at[0], q[0]); d.run.branch = at[1]; d.run.hearts = 3; ok(d.enter(at[2]) and d.run.hearts == 3 + q[1], "a spring gives %d" % q[1])
	to(d, at[0], []); d.run.branch = at[1]; d.run.hearts = 9; ok(d.enter(at[2]) and d.run.hearts == 10, "never more than there is room for")
	at = find(d, "spring", "flood"); to(d, at[0], []); d.run.branch = at[1]; d.run.hearts = 3; ok(d.enter(at[2]) and d.run.hearts == 6, "flooded halls")
	at = find(d, "vault", "cellar"); for q: Array in [[[], 4], [["crowbar"], 2]]: to(d, at[0], q[0]); d.run.branch = at[1]; ok(d.doors()[at[2]].cost == q[1], "a vault costs %d" % q[1])
	at = find(d, "shaft", "cellar"); to(d, at[0], []); d.run.branch = at[1]; ok(d.enter(at[2]) and d.run.at == at[0] + 2 and d.run.hearts == 9, "a shaft leads two floors down")
	at = find(d, "shaft", "roots"); to(d, at[0], []); d.run.branch = at[1]; ok(d.doors()[at[2]].cost == 0, "free in the roots")
	at = find(d, "trader", "cellar"); to(d, at[0], []); d.run.branch = at[1]; ok(d.enter(at[2]) and d.run.hearts == 8 and d.run.due == 1 and d.offer().size() == 3, "a trader has a relic")
	to(d, 11, []); d.run.due = 1; while not d.offer().any(func(x: Dictionary) -> bool: return x.id == "heart"): d.run.seed += "x"
	ok(d.pick("heart") and d.run.hearts == 12 and d.room() == 12, "second heart")
	to(d, 51, []); ok(not d.sees(), "dark"); d.run.relics = ["map"]; ok(d.sees() and d.doors()[0].next_cost >= 0, "the map shows the way in the dark")
	to(d, 9, ["torch"]); d.run.hearts = 0; d._stuck(); ok(not d.run.is_empty() and d.run.hearts == 3 and d.run.torch, "the torch helps once"); d.run.hearts = 0; d._stuck(); ok(d.run.is_empty(), "and only once")
	d.runs = 1; d.begin(); d.run.relics = Depths.data.relics.map(func(x: Dictionary) -> String: return x.id); d.run.due = 1; ok(d.offer().is_empty(), "all of them carried"); d.run.relics = []; d.finish()

func more_runs(game: Game, d: Depths) -> void:
	d.runs = 5; d.begin(); d.pick(d.offer()[0].id); d.run.relics = []; var a := d.doors(); d.finish(); ok(d.begin(3) and d.runs == 1, "three saved runs in one"); d.pick(d.offer()[0].id); d.run.relics = []; var b := d.doors()
	for i in a.size(): ok(is_equal_approx(b[i].gold, a[i].gold * 3.0) and b[i].n == a[i].n * 3 and a[i].cost == b[i].cost, "three times the loot for the same price")
	d.finish(); ok(not d.begin(2) and not d.begin(0) and not d.begin(4) and d.runs == 1, "not more than there are")
	d.runs = d.cap(); d.gift(1); ok(d.runs == d.cap() + 1, "a gift goes over the room"); game.skip += 2 * GuildState.DAY; d.refresh(); ok(d.runs == d.cap() + 1, "days do not add to it then, and take nothing"); d.gift(99); ok(d.runs == Depths.MOST_RUNS, "there is an end")
	d.extra_pick(1); d.begin(); ok(d.run.due == 2 and d.picks == 0, "one relic more"); d.pick(d.offer()[0].id); ok(d.offer().size() == 3 and d.run.due == 1, "the second one"); d.pick(d.offer()[0].id); ok(d.run.relics.size() == 2, "both"); d.finish()

func damaged(d: Depths) -> void:
	var saved := d.to_dict().duplicate(true); d.from_dict({run = {gear = "broken"}, runs = 999, record = -5, sum = 3, picks = -1}); ok(d.run.is_empty() and d.record == 0 and d.runs <= Depths.MOST_RUNS and d.picks == 0, "damaged data")
	d.from_dict({record = 20, runs = 2, day = 5, run = {at = 13, hearts = 4, seed = "solo/1", gear = [9, 9, 9], common = [], branch = 1, bag = {}, gold = 5.0, found = [], note = "", start = 10}}); ok(d.run.at == 13 and d.run.relics == [] and d.run.due == 0 and d.run.times == 1 and d.sum.floors == 20 and d.sum.guards == 2 and not d.doors().is_empty(), "a descent from 0.25 goes on")
	d.from_dict({record = 20, run = {at = 13, hearts = 99, seed = "a", gear = [1, 1, 1], relics = ["heart", "heart", "no", 4], due = 77, times = 50}}); ok(d.run.hearts == 12 and d.run.relics == ["heart"] and d.run.due == 3 and d.run.times == Depths.TIMES, "nothing out of bounds")
	d.from_dict(saved)
