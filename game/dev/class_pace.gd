extends SceneTree
## --script res://dev/class_pace.gd -- active|casual role [seed] [trace]
## RESULT: minutes, businesses, rank, upgrades, log10 gold earned, wins, attacks, strengths, gear, pass, quests, collection.
## Two hours in town or ten minutes at the start and five on each return.
## Then six 15-minute sessions or two 10-minute ones a day. Same clock, purchases and dice for each class.
const Pace = preload("res://dev/pass_pace.gd")
const START := Pace.MONDAY
var opened := {}
class Player extends Pace.Player:
	# Allow time to create a guild and choose a boss, as in newcomer.gd.
	var join_at := 0.0
	var start_at := 0.0
	func clan() -> void:
		if not raid.open(): return
		if join_at == 0.0: join_at = t + 12.0
		if t < join_at: return
		if not gl.has():
			gl.create("Test", 0, 0); gl.state().id = "test"; gl.state().rng.seed = dice
			start_at = t + 6.0
		if t >= start_at: super()
	func attack() -> bool:
		if raid.ready() and raid.fighter().plan().what == "heavy": raid.guard()
		return raid.ready() and raid.attack("skill" if raid.skill_ready() else "").ok

var p: Player
var active := false
var gap := 0
var worst := 0

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	active = args[0] == "active"
	p = Player.new(Phone.read("res://content.json"), int(args[2]) if args.size() > 2 else 5)
	p.g.me.role = int(args[1]); p.g.skip = START; p.g.boosts()
	p.g.visit(); see(0)
	for minute in 120:
		var here := active or minute < 10 or minute % 30 < 5
		if here:
			if not active and minute > 0 and minute % 30 == 0: p.g.visit()
			var every := 2 if minute < 15 else 6
			for i in 60 / every:
				play(every, minute)
				see(every)
		else: p.to(START + 60 * (minute + 1)); gap = 0
		if minute == 29 or minute == 119: note(minute + 1)
		if "trace" in args: print(minute + 1, " ", p.g.rules.best + 1, " ", p.g.rules.rank, " ", p.g.upgrades(), " ", p.g.road.size(), " ", Game.fmt(p.g.rules.rate()))
	print("opens ", opened, " longest without an affordable upgrade ", worst)
	for day in 30:
		for hour: int in ([0, 3, 6, 9, 12, 15] if active else [0, 12]):
			if day == 0 and hour == 0: continue
			p.to(START + day * 86400 + hour * 3600); p.g.visit(); p.play(900 if active else 600, 60)
		p.to(START + (day + 1) * 86400)
		if day + 1 in [1, 7, 30]: note((day + 1) * 1440)
	p.g.let_go(); quit()

func play(dt: int, minute: int) -> void:
	var g := p.g
	p.to(p.t + dt); g.touch()
	for i in dt * (2 if minute < 3 or (active and minute % 10 < 5) else 0): g.strike()
	if g.quests_open() and g.rules.charges >= 1: g.take_shifts()
	g.reach(); (g.feature("pets") as Pets).look(); (g.feature("goals") as Goals).collect_all(); p.buy(); p.clan(); p.craft(); p.trips(); p.town.collect_all()
	if g.can_prestige(): g.prestige(); p.perks()

func see(dt: int) -> void:
	var g := p.g; var r := g.rules; var at := int(p.t - START)
	for k in r.best + 1: if not opened.has(k): opened[k] = at
	for k: String in ["company", "goals", "gear", "raid", "depths"]: if not opened.has(k) and g.page_open(k): opened[k] = at
	for k: String in ["pets", "trips", "pass", "collection"]: if not opened.has(k) and g.feature(k).open(): opened[k] = at
	for k: String in ["quests", "training", "won", "prestige", "lucky", "piece"]:
		if opened.has(k): continue
		if {"quests": g.quests_open(), "training": g.training_open(), "won": not g.road.is_empty(), "prestige": r.rank > 0, "lucky": p.ups.open("luck"), "piece": not p.arm.own.is_empty()}[k]: opened[k] = at
	var can := p.ups.list().any(func(id: String) -> bool: return p.ups.can_buy(id)) or (g.training_open() and range(3).any(func(b: int) -> bool: return p.raid.can_train(b)))
	for k in mini(r.best + 2, Rules.STATIONS): if r.can_afford(k): can = true; break
	gap = 0 if can else gap + dt; worst = maxi(worst, gap)

func note(minute: int) -> void:
	p.note(); var g := p.g; var r := g.rules
	print("RESULT ", [minute, r.best + 1, r.rank, g.upgrades(), snappedf(log(r.life) / log(10.0), 0.01), g.road.size(), p.hits, p.raid.strengths(), p.arm.own.size(), p.town.reached(), g.shifts_worked, g.feature("collection").total_found()])
