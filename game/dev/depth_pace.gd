extends SceneTree
## godot --headless --path . --script res://dev/depth_pace.gd -- 24
## Start and Auto use think() with starting and target gear. Smart and +2 use target gear without and with two health levels.
## With points=4,8 it shows instead how Auto and a good player do with that many Delver points spent, health first: -- 24 6 points=0,4,8 [hard=1.05]
## Each column uses the same days and roles. One loot run a day, no lanterns, pass gifts or pauses.
## -- 20 classes [ranks...]   Equal training budgets with Delver points from earlier climbs.
## -- 12 budget   Mean points carried into each rank across staggered starts.
## -- 30 talents [ranks...]   What the Depths talents and the deeper start do: clears without, with each one, with the best two, and from floor 41.
## -- 60 compare   First run (starting gear), Auto and smart (target gear), no upgrades.
const Depths = preload("res://play/depths.gd")
const GEAR := [[39,31,32], [56,48,48], [88,78,79], [115,104,102], [152,137,137], [188,165,168], [222,204,202], [270,243,243], [300,270,270], [324,289,293], [350,310,315]]
class Trial extends Depths:
	var gear := []
	func _gear() -> Array: return gear.map(lift)
	func _save() -> void: pass
	func team() -> String: return "sim"

var game := Game.new(Phone.read("res://content.json"))
var d := Trial.new()
var days := 24
## Rounded from the budget run over 18 starts, including milestone points.
const POINTS := [0, 2, 3, 4, 6, 7, 9, 12, 15]
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size(): days = maxi(1, int(args[0]))
	game.reset(); game.made = true; game.rules.lv[0] = Game.CLAN_FROM + 1; game.boosts()
	for i in 2: game.road.append({n = i, star = 1, cash = 50, bags = 0, at = game.now(), first = true, part = 1.0, drops = []})
	d.game = game
	if "budget" in args: budget(); game.let_go(); quit(); return
	if "classes" in args:
		for rank in 9:
			if args.size() > 2 and str(rank) not in args: continue
			spent = {}
			for k: String in ORDER.slice(0, POINTS[rank]): spent[k] = int(spent.get(k, 0)) + 1
			for role in 3:
				var auto := sample(rank, false, false, false, role); var smart := sample(rank, false, true, false, role)
				print("RESULT rank %d role %d points %d auto %.1f (%.1f%%) smart %.1f (%.1f%%)" % [rank, role, POINTS[rank], auto.at, auto.wins, smart.at, smart.wins])
		game.let_go(); quit(); return
	if "talents" in args:
		_talents(args); game.let_go(); quit(); return
	if "compare" in args:
		print("Rank   First floor / clear%%   Auto floor / clear%%   Smart floor / clear%%  (%d days)" % days)
		for rank in [0, 1, 2, 3, 4, 6, 8]:
			var line := "%4d" % rank
			for mode in 3:
				if (mode == 0 and rank > 4) or (mode == 2 and rank % 2): line += "                     -"; continue
				var result := sample(rank, mode == 0, mode == 2, false)
				line += "%12.1f / %6.1f%%" % [result.at, result.wins]
			print(line)
		game.let_go(); quit(); return
	for x in args: if x.begins_with("points="): _points(args, x.trim_prefix("points=").split(",")); return
	print("Rank   Start   Auto   Smart  Win%  Turns   +2 Win%  Gold min   Mats")
	for rank in range(0, 11):
		if args.size() > 1 and rank != int(args[1]): continue
		var early := sample(rank, true, false, false); var auto := sample(rank, false, false, false)
		var smart := sample(rank, false, true, false); var later := sample(rank, false, true, true)
		print("%4d  %6.1f %6.1f %6.1f %5.1f %6.1f %8.1f %9.1f %6.1f" % [rank, early.at, auto.at, smart.at, smart.wins, smart.turns, later.wins, smart.gold, smart.mats])
	week(); game.let_go(); quit()

var from := 1
func _talents(args: PackedStringArray) -> void:
	var t: Talents = game.feature("talents"); for x in args: if x.begins_with("hard="): Depths.num.hard = float(x.trim_prefix("hard="))
	for rank in 9:
		if str(rank) not in args.slice(2): continue
		spent = {}
		for k: String in ORDER.slice(0, POINTS[rank]): spent[k] = int(spent.get(k, 0)) + 1
		for role in 3:
			game.me.role = role; var line := "RESULT %s rank %d role %d" % [Depths.num.get("hard", ""), rank, role]
			for q: Array in [[-1, -1, 1], [0, -1, 1], [1, -1, 1], [-1, 0, 1], [-1, 1, 1], [0, 0, 1], [1, 1, 1], [0, 0, 41]]:
				t.picks[3] = q[0]; t.picks[5] = q[1]; from = q[2]; var x := sample(rank, false, true, false, role); line += "  %s/%s@%d %.0f%% (%.0f)" % [t.pair(3)[q[0]].id if q[0] >= 0 else "-", t.pair(5)[q[1]].id if q[1] >= 0 else "-", from, x.wins, x.at]
			print(line)

const ORDER: Array[String] = ["health", "health", "relic", "health", "potions", "health", "charge", "attack", "health", "health", "relic", "potions", "charge", "attack", "attack", "guard", "guard", "charge", "charge", "attack", "attack", "attack", "guard", "guard", "guard", "heal", "heal", "heal", "heal", "heal", "loot", "loot", "loot", "loot", "loot", "loot"]
var spent := {}
func _points(args: PackedStringArray, all: PackedStringArray) -> void:
	for x in args: if x.begins_with("hard="): Depths.num.hard = float(x.trim_prefix("hard="))
	for p in all:
		spent = {}; for k: String in ORDER.slice(0, int(p)): spent[k] = int(spent.get(k, 0)) + 1
		var auto := sample(int(args[1]), false, false, false); var smart := sample(int(args[1]), false, true, false)
		var early := sample(int(args[1]), true, false, false)
		print("RESULT rank %s, %2d points: first day floor %.0f, Auto floor %.0f, %.0f%% clear; good player floor %.0f, %.0f%% clear in %.0f turns" % [args[1], int(p), early.at, auto.at, auto.wins, smart.at, smart.wins, smart.turns])
	game.let_go(); quit()

## Seven daily visits at rank 6, including the milestone ticket, challenges and all collected milestones.
func week() -> void:
	game.rules.rank = 6; game.me.role = 0
	d.reset(); d.record = 100
	var bank := game.rules.bank; var before := _materials()
	for i in 7:
		game.skip = (20003.5 + i) * GuildState.DAY - Time.get_unix_time_from_system()
		d.gear = GEAR[5] if i < 2 else GEAR[6]
		d.refresh(); d.begin(mini(d.runs, 3)); play(true)
		for m: Dictionary in d.milestones(): d.collect_milestone(m.floor)
		for c: Dictionary in d.challenges(): d.collect_challenge(c.id)
	print("Including claims/day: %.1f min gold, %.1f materials" % [(game.rules.bank - bank) / d.guild().goal_gold(7), (_materials() - before) / 7.0])
func _materials() -> int:
	var n := 0
	for k: String in d.arm().have: n += d.arm().count(k)
	return n

func equip(rank: int) -> void:
	# GEAR already includes the old Ranger's +10% Attack.
	var raid: Raid = game.feature("raid"); raid.lv.assign([roundi(GEAR[rank][0] / 1.1), GEAR[rank][1], GEAR[rank][2]])
	d.gear = raid.strengths()

## One tactical run each day and before a prestige. Collect what the climb earns,
## with no lanterns, premium rewards or extra runs to finish challenges.
func budget() -> void:
	var totals := [0, 0, 0, 0, 0, 0, 0, 0, 0]
	for i in days:
		d.reset(); game.me.role = i % 3
		var day := 0; var used := 0
		for rank in 9:
			game.rules.rank = rank; equip(rank)
			totals[rank] += used + int(d.delver().points)
			var end: int = [0, 0, 0, 1, 2, 4, 6, 10, 15][rank]
			while day <= end:
				game.skip = (20000.5 + i * 17 + day) * GuildState.DAY - Time.get_unix_time_from_system()
				while d.delver().points > 0 and used < ORDER.size():
					if not d.upgrade(ORDER[used]): break
					used += 1
				d.own = 0; d.begin(); play(true)
				for m: Dictionary in d.milestones(): d.collect_milestone(m.floor)
				for c: Dictionary in d.challenges(): d.collect_challenge(c.id)
				if day == end: break
				day += 1
			d.rebuilt()
			if rank >= 2: day += 1
	print("RESULT points by rank ", totals.map(func(t: int) -> float: return snappedf(float(t) / days, 0.1)))

func sample(rank: int, early: bool, smart: bool, later: bool, role := -1) -> Dictionary:
	var floors := 0; var turns := 0; var wins := 0; var gold := 0.0; var mats := 0
	for i in days:
		game.skip = 20000 * GuildState.DAY - Time.get_unix_time_from_system() + (i + 0.5) * GuildState.DAY
		game.me.role = i % 3 if role < 0 else role; game.rules.rank = mini(rank, 8); d.reset(); d.extra = maxi(0, rank - 8)
		d.record = 100 if (role >= 0 and rank > 0) or rank > 4 or ("deep" in OS.get_cmdline_user_args() and not early) else 0 if early else 40
		(game.feature("talents") as Talents).xp = 13000        # all rows open, no strength from later levels
		d.gear = GEAR[rank - int(early)] if rank or not early else [2, 0, 0]
		if role >= 0: equip(rank)
		if later: d.learned = {health = 2}
		if not spent.is_empty(): d.learned = spent.duplicate();
		if from > 1: d.best = 60; d.paid = range(1, 61)
		d.begin(1, from)
		var count := play(smart)
		floors += d.last.at
		if d.last.at == 100: wins += 1; turns += count
		gold += d.last.gold / d.guild().goal_gold(1)
		for k: String in d.last.bag: mats += d.last.bag[k]
	return {at = float(floors) / days, wins = wins * 100.0 / days, turns = float(turns) / maxi(1, wins), gold = gold / days, mats = float(mats) / days}

func play(smart: bool) -> int:
	var count := 0
	while not d.run.is_empty() and count < 1500:
		match d.run.stage:
			"relic":
				var pool := d.offer(); var id_: String = pool[0].id
				if smart:
					for key: String in ["map", "flask", "heart", "torch", "whetstone", "crown", "bloom", "prism", "ward", "spur", "echo", "shard", "sun"]:
						if pool.any(func(x: Dictionary) -> bool: return x.id == key): id_ = key; break
				d.pick(id_)
			"room":
				var options := d.rooms(); var choice := 0
				for k in options.size():
					if options[k].kind == "supply" or (options[k].kind == "trader" and d._share() > 0.94): choice = k
				d.choose(choice)
			"fight":
				var f := d.fight(); d.act(move(f) if smart else f.think()); count += 1
	return count

## Block venom. Counter when the next normal swing will then finish the fight.
func move(f: Fight) -> String:
	var m := f.think()
	if m not in ["attack", "magic"] or f.it.hp <= f.damage(m) * 0.92: return m
	var plan := f.plan()
	if plan.what == "venom" or (plan.what == "hit" and f.it.hp <= (f.damage(m) + f.damage("guard")) * 0.92): return "guard"
	return m
