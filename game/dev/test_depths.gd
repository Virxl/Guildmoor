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
	var first := d.doors()
	ok(d.enter(0) and d.record == 1 and d.run.hearts >= 7, "first door")
	var before := d.doors()
	var bag := JSON.stringify(d.run.bag)
	var money := float(d.run.gold)
	ok(game.save(), "save in a room")
	var copy := Game.new(data); copy.path = game.path
	ok(copy.load_save(), "real save loads")
	var other: Depths = copy.feature("depths")
	ok(other.doors() == before and JSON.stringify(other.run.bag) == bag and is_equal_approx(other.run.gold, money), "same doors and kept loot")
	other.raid().lv.assign([0, 0, 0]); copy.skip += GuildState.DAY; other.refresh()
	ok(other.doors() == before and other.runs == 6, "a new day and changing gear do not reroll an open descent")
	other.finish(); ok(other.begin() and other.doors() != first, "next entry uses the new map and strength")
	var steps := 0
	while not other.run.is_empty() and steps < 100:
		var i := other.doors().map(func(q: Dictionary) -> bool: return q.cost <= other.run.hearts).find(true)
		if not other.enter(i): break
		steps += 1
	ok(other.run.is_empty() and other.last.reason == "Out of hearts" and other.last.lamp > 0, "ends automatically with a lantern")
	ok(other.last.gold > 0 or not other.last.bag.is_empty(), "loot is kept")
	d.finish(); ok(d.last.at == 1 and not d.enter(0), "can go home and cannot collect twice")
	ok(d.begin() and d.doors() == first, "same day and floor")
	var spring := false
	while not d.run.is_empty() and d.run.at < 10:
		var choices := d.doors()
		var i := 0
		if choices[1].ahead == "Spring": i = 1
		if choices[0].spring:
			var h := int(d.run.hearts)
			d.enter(0); spring = d.run.hearts == mini(10, h + 2)
		else:
			if choices[i].cost > 0 and choices[1-i].cost == 0 and choices[i].ahead != "Spring": i = 1-i
			d.enter(i)
	ok(spring, "the preview leads to a spring")
	ok(d.doors().size() == 1 and d.doors()[0].guardian, "tenth floor")
	var bonus := d.bonus(); var n := d.arm().count(bonus)
	ok(bonus in ["boss0", "boss1"] and d.enter(0) and d.arm().count(bonus) == n + 1, "one needed material from a beaten boss")
	d.finish(); ok(d.begin() and d.run.at == 11, "restart after the cleared guardian")
	var saved := d.to_dict().duplicate(true); d.from_dict({run = {gear = "broken"}, runs = 999, record = -5})
	ok(d.run.is_empty() and d.record == 0 and d.runs <= 6, "damaged data")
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
	d.run.hearts = 5
	for i in 3: d.enter(0)
	ok(d.run.found.size() == 2, "at most two lanterns in one descent")
