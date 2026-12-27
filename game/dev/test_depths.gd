extends SceneTree
const Depths = preload("res://play/depths.gd")
var bad := 0
var checks := 0
var data: Dictionary = Phone.read("res://content.json")
func ok(test: bool, message: String) -> void:
	checks += 1
	if not test: bad += 1; print("FAIL ", message)

class Trial extends Depths:
	func _save() -> void: pass

func _init() -> void:
	var game := Game.new(data); game.reset(); game.made = true; game.me.name = "Wren"
	game.path = "user://depths_test.json"; game.met.append("grown")
	game.rules.lv[0] = 50; game.rules.rank = 4; game.boosts()
	var d: Depths = game.feature("depths")
	game.met.erase("grown"); game.rules.rank = 0; var had := game.rules.lv.duplicate(); game.rules.lv.fill(0); game.rules.lv[0] = 5; game.rules.best = 0
	ok(not game.feature("guild").open() and not d.open() and not d.begin(), "shut before guilds open"); game.rules.lv[0] = Game.CLAN_FROM + 1
	ok(game.feature("guild").open() and d.open(), "Depths and guilds open together")
	ok(d.open() and game.page_open("depths") and game.road.is_empty(), "opens without any raid")
	for rank in Rules.RANK_GOLD.size() + 1:
		game.rules.rank = rank
		ok(d._pressure(1) == 1.0 and d._pressure(70) == 1.0 and d._pressure(90) > 1.0 and d._pressure(100) > d._pressure(90), "only the last three zones rise at rank %d" % rank)
	game.rules.rank = 0
	d.refresh(); ok(not game.training_open() and d.begin() and game.training_open(), "the first run opens training"); ok(d.fight().you.most >= 20 and d.fight().damage("attack") >= 5, "a beginner has something to fight with"); while not d.run.is_empty() and d.run.stage == "fight": d.act(d.fight().think())
	ok(d.record >= 4 or not d.run.is_empty(), "and gets past the first floors: %d" % d.record); d.reset(); game.rules.lv = had; game.rules.rank = 4; game.met.append("grown")
	for i in 2:
		game.road.append({n = i, star = 1, cash = 50, bags = 0, at = game.now(), first = true, part = 1.0, drops = []})
	d.refresh(); ok(d.open() and d.runs == 1, "one loot run on unlocking")
	game.skip += 12 * GuildState.DAY; d.refresh()
	ok(d.runs == 6 and d.mark("depths") and not d.mark("gear"), "six at most")
	migrate(d); saving(game, d)
	var trial := Trial.new(); trial.game = game
	combos(trial); stops(trial); lessons(trial)
	loot(game, trial); rooms(trial); climb(game, trial); tickets(game, trial); challenges(game, trial); lanterns(game, d)
	trial.let_go(); game.let_go()
	print("RESULT %d checks, %d failed" % [checks, bad])
	quit(1 if bad else 0)

func combos(d: Depths) -> void:
	d.from_dict({}); ok(d.speed == 1, "old saves play at normal speed")
	d.from_dict({speed = 99}); ok(d.speed == 3, "speed has a ceiling")
	d.from_dict({speed = -5}); ok(d.speed == 1, "speed has a floor")
	d.raid().lv.assign([90, 80, 80]); d.record = 90; d.best = 49; d.begin()
	d.run.at = 50; d.run.relics = ["spur", "bloom", "echo", "shard", "sun"]; d._stage()
	var b := d.fight(); var full := b.damage("attack")
	b.you.hp -= 1
	ok(is_equal_approx(full, b.damage("attack") * (1 + Depths.num.relic.sun)), "sunstone at full health")
	d.act("guard"); ok(b.you.charge == 2, "guard with a spur")
	d.act("guard"); var hp := float(b.you.hp); var out := d.act("skill")
	ok(out.events[0].heal > 0 and b.you.hp == hp + out.events[0].heal - out.events[1].n and b.you.charge == 0, "a charged skill heals before the blow")
	b.you.hp = b.you.most * 0.8; var spell := b.damage("magic"); b.it.shield = true
	ok(is_equal_approx(b.damage("magic"), spell * (1 + Depths.num.relic.shard)), "magic through a shield")
	b.it.shield = false; d.act("magic"); d.act("magic"); d.set_speed(2)
	ok(is_equal_approx(b.damage("magic"), spell * (1 + Depths.num.relic.echo)), "third spell boosted")
	var save := d.to_dict().duplicate(true); d.from_dict(save)
	ok(d.speed == 2 and d.fight().damage("magic") == b.damage("magic") and d.run.relics.size() == 5, "saved relics, streak and speed")
	d.set_speed(3)
	ok(d.act("magic").events == b.act("magic") and b.you.chain == 0, "same rolls at another speed and chain restarts")
	save.battle.you.chain = 900; save.run.relics.append_array(["sun", "unknown"]); d.from_dict(save)
	ok(d.fight().you.chain == 2 and d.run.relics.size() == 5, "streak and duplicate relics clamped")
	save.record = 49; save.battle.you.repeated = "guard"; d.from_dict(save)
	ok(d.fight().you.chain == 0 and d.run.relics == ["echo"], "only unlocked relics and valid moves")
	d.finish()

func stops(d: Depths) -> void:
	d.reset(); d.record = 40; d.best = 40; d.paid = range(1, 41); var kept: Variant = JSON.parse_string(JSON.stringify(d.to_dict())); d.from_dict(kept); ok(range(1, 41).all(func(x: int) -> bool: return x in d.paid), "no floor pays again after a restart: %s" % [d.paid])
	d.reset(); d.begin(); d.best = 18; d.paid = range(1, 19); d.paid.erase(6)
	for entry: Array in [[2, ""], [5, "room"], [6, "new"], [10, "guardian"], [11, "relic"], [19, "new"]]:
		d.run.at = entry[0]; d.run.due = int(entry[1] == "relic"); d._fight = null; d._stage()
		ok(d.auto_stop(true) == entry[1], "Auto on floor %d" % entry[0])
	var b := d.fight(); b.you.hp = b.you.most * 0.35
	ok(d.auto_stop(false) == "", "35% still fights")
	b.you.hp -= 1; ok(d.auto_stop(false) == "low", "below 35% pauses mid-fight")
	d.finish()

func lessons(d: Depths) -> void:
	for kind in ["heavy", "bite", "fatal"]:
		d.reset(); d.begin()
		var b := d.fight(); b.it.kind = "goblin"; b.it.hp = 1e6; b.it.weak = 0; b.it.blow = 10
		b.turn = 2; b.you.hp = 15
		if kind == "bite": b.turn = 1; b.you.venom = 1; b.you.bite = 6
		if kind == "fatal": b.it.blow = 1e6
		d.act("attack"); d.from_dict(d.to_dict())
		match kind:
			"heavy": ok(d.last.advice == Depths.words.causes.heavy + Depths.words.block, "survivable with Guard")
			"bite": ok(d.last.advice == Depths.words.causes.bite + Depths.words.drink, "potion would have cured fatal poison")
			"fatal": ok(d.last.advice == "", "no false advice for an unavoidable blow")
	d.reset()

func migrate(d: Depths) -> void:
	d.from_dict({day = d.today(), runs = 2, record = 125, own = 17})
	ok(d.record == 125 and d.best == 0 and d.own == 17 and d.sum.guards == 12 and d.runs == 2, "0.25 keeps its all-time record")
	var bank := d.game.rules.bank; var n := d.arm().count("gem")
	d.from_dict({day = d.today(), record = 20, runs = 2, run = {at = 13, hearts = 4, seed = "solo/1", gear = [9, 9, 9], bag = {gem = 2}, gold = 5.0, start = 10, times = 3}})
	ok(d.run.is_empty() and d.last.at == 12 and d.last.gold == 5.0 and d.last.bag.gem == 2 and d.runs == 5, "0.26 retires an old run and refunds all three tickets")
	d.from_dict(d.to_dict())
	ok(d.runs == 5 and d.arm().count("gem") == n and d.game.rules.bank == bank, "the refund happens once and the old loot isn't paid twice")
	d.from_dict({run = {gear = "broken"}, runs = 999, record = -5, sum = 3, picks = -1, extra = 10, learned = {potions = 12}, xp = INF, pending = {"100": 44}})
	ok(d.run.is_empty() and d.record == 0 and d.runs <= Depths.MOST_RUNS and d.picks == 0 and d.extra == 0 and d.learned.is_empty() and d.waiting() == 0, "damaged data")
	for bad_run: Variant in [null, [], {at = 8, seed = "", stage = "room"}, {at = 1, seed = "", stage = "fight", hp = 1, most = 1, gear = [1,2,3]}]:
		d.from_dict({run = bad_run, battle = {you = {}, it = {}}}); ok(d.run.is_empty(), "invalid floors and battles are dropped")

func saving(game: Game, d: Depths) -> void:
	d.reset(); d.raid().lv.assign([30, 28, 28]); d.paid = [1]; ok(d.begin(1) and not d.begin() and d.runs == 0, "one ticket paid"); d.finish(); d.paid = []; d.gift(1); ok(d.begin(1) and d.runs == 1 and d.run.times == 0, "none is used while every floor is new")
	var b := d.fight(); var power: float = b.you.power[0]
	ok(d.act("dance").events.is_empty() and b.turn == 0 and not d.choose(0) and not d.pick("ward"), "invalid choices do nothing")
	d.raid().lv[0] += 5; ok(d.fight() == b and b.you.power[0] > power, "same preview takes new gear")
	d.act("guard"); ok(b.turn == 1 and b.on(), "live fight")
	var prev := b.to_dict(); d.xp = 120; ok(d.upgrade("health"), "buy an upgrade mid-fight")
	d.raid().lv[0] += 10; game.skip += GuildState.DAY
	ok(d.fight() == b and d.fight().to_dict() == prev, "no rest or gear change mid-fight")
	var copy := Game.new(data); copy.path = game.path
	ok(copy.load_save(), "a turn saves itself")
	var other: Depths = copy.feature("depths")
	ok(other.fight() != null and other.fight().to_dict() == prev, "the exact turn came back")
	var move := b.think(); var result := d.act(move); var twin := other.act(move)
	ok(result.events == twin.events and d.run.at == other.run.at, "resume with the same rolls")
	copy.let_go()
	while d.fight() == b: d.act(b.think())
	ok(d.best == 1 and d.fight().you.power[0] > b.you.power[0], "new floor reads training")
	d.run.hp = 0.25 * d.run.most; d.run.rested = d.guild().now(); game.skip += 21600
	var h := d.health(); ok(absf(h.hp / h.most - 0.75) < 0.02, "six hours heals half")
	game.skip += 21600; ok(d.health().hp == d.health().most, "rest caps at full")
	d.finish(); ok(d.last.at == 1 and not d.last.fell and d.begin() and d.run.at == 1, "go home and restart")
	d.finish()

func loot(game: Game, d: Depths) -> void:
	d.reset(); d.raid().lv.assign([250, 225, 225]); d.gift(4)
	ok(not d.begin(-1) and not d.begin(4) and d.begin() and d.runs == 5, "unlimited free attempts")
	var first := d.act(d.fight().think())
	ok(first.won and (first.gold > 0 or first.n > 0), "first floor pays")
	var single := d.run.seed as String
	d.finish(); d.begin(); var second := d.act(d.fight().think())
	ok(second.won and second.gold == 0 and second.n == 0 and d.run.seed == single and d.xp == 1, "no repeated free loot or XP")
	d.finish(); ok(d.begin(3) and d.runs == 2, "spend three tickets")
	var third := d.act(d.fight().think())
	ok(third.n == 3 * first.n and is_equal_approx(third.gold, first.gold * 3.0), "triple loot")
	d.finish(); deeper(game, d); d.reset(); d.refresh(); d.extra_pick(2); d.begin()
	ok(d.picks == 1 and d.offer().size() == 3 and not d.pick("no") and d.pick(d.offer()[0].id) and d.fight() != null, "pass relic")
	d.finish(); d.gift(99); game.skip += 2 * GuildState.DAY; d.refresh()
	ok(d.runs == Depths.MOST_RUNS, "gift tickets beyond cap stay")
	d.reset(); d.raid().lv.assign([50, 44, 44]); d.begin(); d.run.relics = ["torch"]
	var b := d.fight(); b.it.hp = 1000000; b.it.blow = 1e9; b.it.kind = "goblin"
	ok(not d.act("attack").over and d.run.torch and b.you.hp > 0, "the torch saves you")
	ok(d.act("attack").over and d.last.fell and d.run.is_empty() and d.begin() and d.run.at == 1, "only once, then start at one")
	d.finish()
	d.begin(); d.act("guard")
	var save := d.to_dict().duplicate(true); save.run.gear = [1e18, 1e18, 1e18]; save.run.potions = 99
	save.battle.you.power = [1e18, 1e18, 1e18]; save.battle.it.blow = 0
	d.from_dict(save)
	ok(d.run.gear == d.raid().strengths() and d.fight().it.blow > 0 and d.fight().you.potions == 3, "a save can't invent gear, potions or harmless foes")
	d.finish()

## From floor 40 on a run may start two zones below the deepest guardian.
func deeper(game: Game, d: Depths) -> void:
	d.reset(); d.refresh(); d.record = 100; var rank := game.rules.rank; d.raid().lv.assign([90, 80, 80]); game.rules.rank = 3
	for q: Array in [[0, 1], [39, 1], [40, 21], [49, 21], [60, 41], [99, 71], [100, 81]]: d.best = q[0]; ok(d.deep() == q[1], "best %d starts at %d" % q)
	for top: int in [40, 60, 90]:
		d.best = top; d.paid = range(1, top + 1); d.learned = {}; var from := d.deep(); ok(not d.begin(0, from + 10) and not d.begin(0, 11) and not d.begin(0, -9), "only there"); var bank := game.rules.bank; var xp := d.xp
		ok(d.begin(0, from) and d.run.at == from and d.run.due == (from - 1) / 10 and game.rules.bank == bank and d.xp == xp, "nothing for skipped floors")
		for i in (from - 1) / 10:
			ok(d.run.stage == "relic", "relics first"); var copy: Dictionary = JSON.parse_string(JSON.stringify(d.to_dict())); d.from_dict(copy); ok(not d.run.is_empty() and d.run.at == from and d.run.from == from and d.run.relics.size() == i and d.run.due == (from - 1) / 10 - i, "saved between relics"); d.pick(d.offer()[0].id)
		ok(d.run.stage == "fight", "then the fight"); var saved: Dictionary = JSON.parse_string(JSON.stringify(d.to_dict())); d.from_dict(saved); ok(d.run.at == from and d.run.relics.size() == (from - 1) / 10, "saved")
		for junk: Variant in [from + 1, from + 10, 100, 7, 11 if from != 11 else 31]: var broken := saved.duplicate(true); broken.run.from = junk; d.from_dict(broken); ok(d.run.is_empty(), "a broken start: %s" % junk)
		d.from_dict(saved); d.fight().it.hp = 1.0; d.fight().you.power = [1e9, 1e9, 1e9]; d.fight().it.hp = 1.0; d.act("attack"); ok(d.run.at == from + 1 and d.xp == xp + 1, "the first floor counts"); d.finish(); ok(d.last.start == from - 1 and d.last.at == from, "the page after"); d.daily = 0
	d.best = 60; d.paid = range(1, 61); d.begin(0, 41); while d.run.stage == "relic": d.pick(d.offer()[0].id)
	d.sum.lamps = 0; d.own = 0; d.finish(); ok(d.own == 0 and d.last.at == 40 and d.last.start == 40, "leaving at the start is no run")
	# the talents that belong to the run
	var t: Talents = game.feature("talents"); var made := game.made; game.made = true; t.xp = 13000; var role: int = game.me.role; game.me.role = 2
	d.begin(); d.run.hp = 0.1; d.run.most = 1.0; t.picks[5] = 1; ok(t.worth("stand") > 0.0, "last stand"); var deadly := func() -> void:
		var f := d.fight(); f.turn = 1; f.it.blow = 1e9; f.it.hp = 1e14; f.it.most = 1e14; while f.plan().what not in ["hit", "heavy"]: f.turn += 1
		d.act("attack")
	deadly.call()
	ok(not d.run.is_empty() and d.run.stood == 0 and d.run.note == Depths.words.stand and d.fight().you.hp == roundf(d.fight().you.most * 0.1), "one deadly blow"); deadly.call(); ok(d.run.is_empty(), "and only one in a zone")
	t.picks.fill(-1); t.xp = 0; game.made = made; game.me.role = role; game.rules.rank = rank
func rooms(d: Depths) -> void:
	d.raid().lv.assign([200, 180, 180])
	for kind: String in ["trader", "rest", "shaft", "supply", "vault"]:
		d.reset(); d.begin()
		for i in 4: d.act(d.fight().think())
		ok(d.fight() == null and d.run.stage == "room" and d.run.at == 5 and not d.choose(-1) and not d.choose(3), "room on five")
		d.run.hp = 0.25 * d.run.most
		var i := -1
		for j in 60:
			d.run.seed = "solo/%d" % j
			i = d.rooms().map(func(x: Dictionary) -> String: return x.kind).find(kind)
			if i >= 0: break
		var before := d.rooms(); d.from_dict(d.to_dict())
		ok(i >= 0 and before == d.rooms() and d.choose(i), "same choices on load, took " + kind)
		d.from_dict(d.to_dict())
		match kind:
			"trader": ok(d.run.stage == "relic" and d.offer().size() == 3 and d.pick(d.offer()[0].id), "trader relic")
			"rest": ok(d.health().hp > d.health().most * 0.4, "rest heals")
			"shaft": ok(d.run.at == 7 and 6 not in d.paid, "skip a floor without losing its first reward")
			"supply": ok(d.run.potions == 4, "supply potion")
			"vault":
				ok(d.run.vault and d.run.at == 5 and d.fight() != null, "vault battle persists")
				while d.run.at == 5: d.act(d.fight().think())
				ok(d.run.at == 6 and not d.run.vault, "leave after vault victory")

func climb(game: Game, d: Depths) -> void:
	d.reset(); game.rules.rank = 8; d.raid().lv.assign([800, 720, 720])
	var hits := []; d.beaten.connect(func(f: int) -> void: hits.append(f))
	ok(d.begin() and d.level() == 8 and not d.collect_milestone(10).ok, "rank 8")
	var steps := 0
	while not d.run.is_empty() and steps < 500:
		steps += 1
		match d.run.stage:
			"relic": d.pick(d.offer()[0].id)
			"room": d.choose(0)
			"fight": d.act(d.fight().think())
	ok(hits == range(1, 101) and d.last.at == 100 and not d.last.fell and d.sum.guards == 10, "all 100 floors")
	ok(d.level() == 9 and d.record == 100 and d.best == 0 and d.paid.is_empty(), "endless climb")
	d.from_dict(d.to_dict())
	ok(d.waiting() >= 10 and d.milestones().size() == 10 and d.mark("depths"), "unclaimed rewards survive the next climb")
	var points := int(d.delver().points); var rare := d._rare(); var count := d.arm().count(rare)
	for f in range(10, 101, 10):
		ok(d.collect_milestone(f).ok and not d.collect_milestone(f).ok, "claim %d once" % f)
	ok(d.delver().points == points + 1 and d.runs == 2 and d.arm().count(rare) > count, "point, ticket and needed boss material")
	ok(not d.upgrade("unknown") and d.upgrade("relic") and d.begin() and d.offer().size() == 3, "permanent starting relic")
	d.pick(d.offer()[0].id); d.act(d.fight().think()); var kept := d.run.gold as float
	d.pending = {"100": 1}; points = int(d.delver().points); d.rebuilt(); ok(d.delver().points == points + 1, "a prestige pays what was not collected")
	game.rules.rank = 4; d.extra = 0; var first := d._harder(); game.rules.rank = 6; var third := d._harder(); game.rules.rank = 8; ok(first == 1.0 and third > first and d._harder() > third, "harder after every prestige"); d.extra = 50; ok(d._harder() <= d.num.harder_most, "but not without end"); d.extra = 1
	ok(d.best == 0 and d.record == 100 and d.run.is_empty() and d.last.gold == kept and d._perk("relic") == 1 and d.pending.is_empty(), "prestige keeps progress and loot")
	d.xp = 100000; d.from_dict(d.to_dict())
	for u: Dictionary in d.upgrades():
		for i in range(u.level, u.most): ok(d.upgrade(u.id), u.name)
		ok(not d.upgrade(u.id), "upgrades stop at the cap")
	ok(d.begin() and d.run.potions == 5 and d.run.due == 2 and d.upgrades().size() == 8, "upgrade effects")
	d.finish()

## Loot runs are used up: nothing found on a climb gives back as many as it took.
func whole(d: Depths, n: int) -> float:
	if not d.begin(n): return -1.0
	var steps := 0; var had := d.sum.floors as int
	while not d.run.is_empty() and steps < 600:
		steps += 1
		match d.run.stage:
			"relic": d.pick(d.offer()[0].id)
			"room": d.choose(0)
			"fight": d.act(d.fight().think())
	ok(d.last.at == 100 and d.sum.floors == had + 100, "a whole climb with %d" % n)
	for f in range(10, 101, 10): while d.collect_milestone(f).ok: pass
	for c: Dictionary in d.challenges(): d.collect_challenge(c.id)
	d.from_dict(d.to_dict())
	return d.last.gold
func tickets(game: Game, d: Depths) -> void:
	game.rules.rank = 4; d.reset(); d.raid().lv.assign([1600, 1500, 1500]); d.gift(2); ok(d.runs == 3, "three to begin with")
	var left := []; while d.runs > 0 and left.size() < 12: ok(whole(d, 1) > 0.0, "a loot run pays"); left.append(d.runs)
	print("loot runs left after each climb: ", left); ok(left == [4, 3, 2, 1, 0], "the first climb needs none, and floor 50 gives one, only once")
	ok(not d.begin(1) and whole(d, 0) == 0.0 and d.last.bag.is_empty() and d.runs == 0, "then nothing until tomorrow")
	d.gift(3); ok(whole(d, 3) > 0.0 and d.runs == 0, "three together give none back"); d.gift(1); d.begin(1); d.finish(); ok(d.runs == 0 and not d.begin(1), "going home doesn't give it back")
	d.rebuilt(); d.gift(1); left = []; while d.runs > 0 and left.size() < 12: whole(d, 1); left.append(d.runs)
	ok(left == [2, 1, 0], "a prestige brings floor 50 back once: %s" % [left])
	game.rules.rank = 8; d.reset(); d.raid().lv.assign([9000, 9000, 9000]); d.refresh(); left = []
	for i in 6: whole(d, mini(1, d.runs)); left.append(d.runs)
	ok(left == [2, 2, 2, 2, 2, 2], "the highest rank gives it once as well, and new floors use none: %s" % [left])
	d.reset(); d.refresh(); d.extra = 1; d.best = 50; d.pending = {"50": 2}; ok(d.milestones()[4].words == ["1 loot run"] and d.collect_milestone(50).words == ["1 loot run"] and d.milestones()[4].words == ["8 min of gold"], "two waiting: the first is the loot run")
	ok(d.collect_milestone(50).words == ["8 min of gold"] and d.runs == 2 and d.milestones()[4].got and d.milestones()[4].words == ["8 min of gold"], "then gold"); d.extra = 0; ok(d.milestones()[4].words == ["1 loot run"], "a collected one still says what it was")
	d.reset(); d.refresh(); d.best = 60; d.pending = {"50": 1}; d.rebuilt(); ok(d.runs == 2 and d.pending.is_empty(), "a prestige pays the loot run too"); d.reset()

func challenges(game: Game, d: Depths) -> void:
	d.reset(); game.skip += posmod(4 - d.today(), 7) * GuildState.DAY
	var a := d.challenges(); var week: Dictionary = a[3]
	ok(a.size() == 4 and week.weekly and a[0].id != a[1].id and a[0].id != a[2].id and a[1].id != a[2].id, "three different challenges and one weekly")
	for c: Dictionary in a:
		for i in c.of: d._count(c.id)
	d.from_dict(d.to_dict())
	ok(d.waiting() == 4 and d.mark("depths"), "four claims loaded")
	for c: Dictionary in a: ok(d.collect_challenge(c.id).ok and not d.collect_challenge(c.id).ok, "claim once")
	ok(d.waiting() == 0 and d.xp == 160, "experience for challenges")
	game.skip += GuildState.DAY
	ok(d.challenges()[3].got and not d.challenges()[0].done, "the next UTC day keeps weekly progress")
	game.skip += 6 * GuildState.DAY
	ok(not d.challenges()[3].done, "weekly reset")
	for day in 60:
		if d.challenges().any(func(c: Dictionary) -> bool: return c.id == "wins"): break
		game.skip += GuildState.DAY
	d.begin()
	while d.run.at < 12:
		match d.run.stage:
			"room": d.choose(0)
			"relic": d.pick(d.offer()[0].id)
			"fight": d.act(d.fight().think())
	ok(d.collect_challenge("wins").ok, "fights advance the challenge automatically")
	d.finish()

func lanterns(game: Game, d: Depths) -> void:
	d.reset(); var gl := d.guild(); gl.create("Wolves", 0, 0)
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
	d.begin()
	for i in 3: g.act("mate%d" % i, "lantern", {floor = i + 2}, now)
	ok(d.lamps() == [["Friend 2", 4], ["Friend 1", 3], ["Friend 0", 2]], "lanterns of the guild")
	d.run.most = 100.0; d.run.hp = 40.0
	for i in 3: d.act(d.fight().think())
	ok(d.run.found.size() == 2 and d.health().hp >= d.health().most * 0.59, "two lanterns heal you")
	d.finish(); ok(g.members[me].lamp == 3, "going home leaves a lantern")
