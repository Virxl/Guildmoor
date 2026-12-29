extends SceneTree
## Headless, local guild only. --script res://dev/test_fuzz.gd -- --save=user://fuzz.json seed=716 steps=1500
## Use a disposable APPDATA. Increase steps for a longer run. The simulation clock is independent of wall time.
class Clock extends Game:
	func now() -> float: return 1798761500.0 + skip

var data: Dictionary = Phone.read("res://content.json")
var dice := RandomNumberGenerator.new()
var g: Game
var shop: ShopGoods
var run_seed := 716
var steps := 1500
var step := 0
var n := 0
var bad := 0
var began := Time.get_ticks_msec()
var counts := {}
var changes := {}
const Seller := preload("res://dev/fake_seller.gd")

func _init() -> void:
	OnlineGuild.address = ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seed="): run_seed = int(arg.get_slice("=", 1))
		if arg.begins_with("steps="): steps = int(arg.get_slice("=", 1))
	seed(run_seed); dice.seed = run_seed
	Store.file = "user://fuzz_shop_%d.json" % Time.get_ticks_usec()
	Store.one = Store.new()
	Store.one.sell_with(Seller.new({}, {"banners": "$4.99"})); Store.one.poll()
	g = Clock.new(data); g.path = "user://dev_fuzz_%d_%d.json" % [run_seed, Time.get_ticks_usec()]
	g.reset(); g.made = true; g.me.name = "Rowan"; g.me.role = dice.randi() % 3
	(g.feature("guild") as Guild).link.me = "rowan%011d" % run_seed
	for f in g.features:
		if f.get("rng") is RandomNumberGenerator: f.rng.seed = dice.randi()
	shop = ShopGoods.new(g)
	print("seed ", run_seed, " role ", g.me.role, " steps ", steps)
	for i in steps:
		step = i
		var before := g.rules.ever()
		g.skip += pick([1, 5, 60, 600, 3600, 21600, 86400]); g.visit()
		act(dice.randi() % 22)
		if dice.randi() % 47 == 0 or step == steps - 1: reload_game()
		check(g.rules.ever() >= before * (1.0 - 1e-12), "family earnings fell")
		invariants()
		if bad > 20: break
	print("seed ", run_seed, " actions ", counts, " lives ", g.rules.lives, " rank ", g.rules.rank, " elapsed ms ", Time.get_ticks_msec() - began)
	print("RESULT %d checks, %d failed" % [n, bad]); g.let_go(); quit(1 if bad else 0)

func pick(items: Array) -> Variant: return items[dice.randi() % items.size()]
func hit(what: String) -> void: counts[what] = counts.get(what, 0) + 1
func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1; print("FAIL seed ", run_seed, " step ", step, " ", what)
func invariants() -> void:
	var r := g.rules; var arm: Armory = g.feature("armory"); var raid: Raid = g.feature("raid")
	for x: float in [r.bank, r.life, r.legacy, r.past, r.rate(), r.charges, r.lives, r.rank, g.clicks, g.feature("guild").coins(), g.feature("fishing").bait, g.feature("siege").charge, g.feature("pass").points, g.feature("depths").runs]:
		check(is_finite(x) and x >= 0.0, "invalid balance")
	for xs: Variant in [r.lv, raid.lv, raid.paid, arm.have.values(), arm.plus.values(), g.feature("clicks").levels.values()]:
		for x: int in xs: check(x >= 0, "negative level or item count")

func act(which: int) -> void:
	var r := g.rules
	match which:
		0, 1, 2, 3, 4, 5:
			var k := int(r.best_buy().k) if which < 5 else int(dice.randi() % mini(r.best + 2, Rules.STATIONS))
			if k >= 0 and r.can_afford(k): purchase(k); return
		6:
			if g.quests_open() and r.charges >= 1.0:
				g.take_shifts(); check(g.take_shifts().count == 0, "quest twice"); hit("quests"); return
		7:
			var goals: Goals = g.feature("goals"); var ready := goals.ready()
			if not ready.is_empty():
				var id: String = pick(ready).id; var had: float = goals.had[id]
				var got := goals.collect(id)
				check(got.steps > 0 and goals.had[id] > had, "goal did not advance"); hit("goal"); return
		8:
			var fam: Family = g.feature("family")
			if g.can_rebirth():
				check(g.rebirth(fam.child(), pick(fam.offers())), "rebirth"); hit("rebirth"); return
			if g.can_prestige(): check(g.prestige(), "prestige"); hit("prestige"); return
		9, 10, 11: clan(); return
		12, 13: deep(); return
		14:
			var pets: Pets = g.feature("pets"); pets.look()
			if not pets.have.is_empty(): pets.take(pick(pets.have.keys())); hit("pet")
			trip(); return
		15: fish(); return
		16: siege(); return
		17:
			var a: Armory = g.feature("armory")
			if g.page_open("gear"):
				var can := Armory.all.filter(func(x: Dictionary) -> bool: return a.can_craft(x.id))
				if not can.is_empty():
					var id: String = pick(can).id; var left := r.bank - a.price(id)
					check(a.craft(id) and not a.craft(id) and r.bank == left, "craft once"); hit("craft")
				a.wear_best(); return
		18:
			var pass_: TownPass = g.feature("pass")
			if pass_.open() and not pass_.waiting().is_empty():
				var tier: int = pick(pass_.waiting()); pass_.collect(tier)
				check(pass_.collect(tier).is_empty(), "pass twice"); hit("pass"); return
		19, 20:
			var raid: Raid = g.feature("raid"); var c: Clicks = g.feature("clicks")
			var b := int(dice.randi() % 3); var id: String = pick(c.list())
			ShopGoods.mode = pick(ShopGoods.MODES.keys())
			if which == 19 and g.training_open():
				var amount := shop.count("gear", RaidBits.ICONS[b])
				if raid.can_train(b, amount):
					var left := r.bank - raid.cost(b, amount)
					check(raid.train(b, amount) and r.bank == left, "training price"); hit("training"); return
			var amount := shop.count("clicks", id)
			if c.can_buy(id, amount):
				var left := r.bank - c.price(id, amount)
				check(c.buy(id, amount) and r.bank == left, "click price"); hit("click upgrade"); return
		21:
			var p: Perks = g.feature("perks"); var options: Array = p.data.perks.filter(p.can_buy)
			if not options.is_empty(): p.learn(pick(options).id); hit("perk"); return
	g.strike(); hit("tap")

func purchase(k: int) -> void:
	var r := g.rules; ShopGoods.mode = pick(ShopGoods.MODES.keys())
	var amount := shop.count("business", "s%d" % k)
	if ShopGoods.mode == "max": check(not r.can_afford(k, amount + 1), "Max left a level")
	else: check(amount == ShopGoods.MODES[ShopGoods.mode], "quantity")
	if not r.can_afford(k, amount): ShopGoods.mode = "one"; amount = 1
	var quote := r.price_n(k, amount); var left := r.bank - quote; var level := r.lv[k]; var rate := r.rate()
	if amount > 1:
		var single := Rules.new()
		single.set_boosts(r._boost, r._cheaper); single.plan2 = r.plan2; single.from_dict(r.to_dict())
		var sum := 0.0
		for i in amount:
			sum += single.price(k)
			check(single.buy(k), "affordable bulk but not singles")
		check(absf(sum - quote) <= 1e-10 * quote, "bulk vs singles")
	check(g.buy(k, amount) and r.lv[k] == level + amount and r.bank == left, "business price")
	check(r.rate() >= rate, "upgrade lowers income"); hit(ShopGoods.mode)

func clan() -> void:
	var gl: Guild = g.feature("guild"); var raid: Raid = g.feature("raid")
	if not gl.open(): g.strike(); hit("tap"); return
	if not gl.has():
		if gl.create("Wrens", 0, 0):
			gl.state().rng.seed = run_seed; gl.state().id = "wrens%d" % run_seed; hit("guild")
		return
	if not gl.state().banner_set:
		var store := Store.shop()
		if not store.owns("banners"): store.buy("banners")
		if store.gift(gl.link, gl.now())[0] == "give":
			check(gl.act("banner_set").ok and not gl.act("banner_set").ok, "give banner once"); hit("gift")
	if not gl.waiting.is_empty(): gl.collect(); check(gl.collect() == 0.0, "guild twice"); hit("collect")
	if gl.chests() > 0: gl.act("chest"); hit("chest")
	if raid.phase() == "pick" and raid.may_start() and raid.start(raid.target()): hit("start"); return
	if raid.gathering():
		var options := range(3).filter(raid.can_supply)
		if not options.is_empty():
			var bar: int = pick(options); var left := g.rules.bank - raid.supply_price(bar)
			if raid.supply(bar): check(g.rules.bank == left, "supply price"); hit("supply"); return
	if raid.ready() and raid.attack("skill" if raid.skill_ready() else "").ok: hit("attack")
	if g.unseen >= 0:
		var e: Dictionary = g.road[g.unseen]
		for i in Raid.BAGS: raid.grab(e)
		check(raid.grab(e) == 0.0, "raid bag twice"); g.unseen = -1; hit("raid")

func deep() -> void:
	var d: Variant = g.feature("depths")
	if not d.open(): return
	d.refresh()
	if d.run.is_empty():
		if d.begin(mini(d.runs, 1)): hit("run")
	else:
		match d.run.stage:
			"relic": d.pick(pick(d.offer()).id); hit("relic")
			"room": d.choose(dice.randi() % d.rooms().size()); hit("room")
			"fight": d.act(d.fight().think()); hit("turn")

func trip() -> void:
	var f: Trips = g.feature("trips")
	if not f.open(): return
	for i in 3:
		if not f.collect(i).is_empty(): check(f.collect(i).is_empty(), "trip twice"); hit("returned")
	var slot := f.free_slot(); var places := Trips.places.filter(f.place_open)
	if slot >= 0 and not places.is_empty():
		var q: Dictionary = pick(places)
		if f.send(slot, q.id, dice.randi() % Trips.times.size(), f.team(q)): hit("sent")

func fish() -> void:
	var x: Fishing = g.feature("fishing"); var l := x.cast()
	if not l: return
	hit("cast")
	for i in 1000:
		if l.state == "bite": l.pull()
		if l.over(): break
		l.step(0.05, not l.runs and l.strain < 0.65)
	if l.state == "caught": x.land(l.catch_); hit("fish")

func siege() -> void:
	var s: Siege = g.feature("siege"); var b := s.begin()
	if not b: return
	for i in 3000:
		if b.over(): break
		b.step(0.05)
		if i % 4 == 0 and not b.over(): b.tap(Vector2(b.side, 0.5), null)
	check(b.over() and not s.finish(b).is_empty() and s.finish(b).is_empty(), "siege finish"); hit("siege")

func reload_game() -> void:
	# Settle live displays before comparing them with the regenerated ones.
	(g.feature("goals") as Goals).look()
	g.feature("depths").fight()
	check(g.save(), "write")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path))
	var h := Clock.new(data); h.path = g.path
	check(h.load_save() and h.primary_ok, "read")
	h.feature("depths").fight()
	# On a room or relic choice only the previous floor's combat snapshot is discarded.
	# Keep comparing gear and perks for every active battle, including the preview.
	var climb: Dictionary = saved.play.depths
	if climb.run.get("stage") in ["room", "relic"] and climb.battle.is_empty():
		climb.run.erase("gear"); climb.run.erase("perks")
	compare(saved, JSON.parse_string(JSON.stringify(h.state(), "", true, true)), "")
	var gl: Guild = g.feature("guild")
	# Save files intentionally omit the random generators. Continue their streams for repeatable tests.
	if gl.has() and h.feature("guild").has(): h.feature("guild").state().rng.state = gl.state().rng.state
	for f in h.features:
		if f.get("rng") is RandomNumberGenerator: f.rng.state = g.feature(f.id()).rng.state
	g.let_go(); g = h; shop = ShopGoods.new(g); hit("reload")

func compare(a: Variant, b: Variant, path: String) -> void:
	# Loading expands sparse counters, old raid stars and optional receipt fields.
	if a == null:
		if b is float and b == 0 and path.get_base_dir() in ["/play/trips/dry", "/play/depths/progress", "/play/fishing/dry"]: return
		if path == "/play/depths/run/stood" and b == -1: return
		if path == "/play/depths/last/advice" and b == "": return
	if path == "/play/raid/stars" and b.size() > a.size() and b.slice(a.size()).all(func(x: float) -> bool: return x == 1.0): b = b.slice(0, a.size())
	if a is Dictionary and b is Dictionary:
		for key: String in a: compare(a[key], b.get(key), path + "/" + key)
		for key: String in b:
			if not a.has(key): compare(null, b[key], path + "/" + key)
	elif a is Array and b is Array and a.size() == b.size():
		for i in a.size(): compare(a[i], b[i], path + "/" + str(i))
	elif a is float and b is float and absf(a - b) <= 1e-12 * maxf(1.0, absf(a)): return
	elif not is_same(a,b) and not changes.has(path):
		changes[path] = true; check(false, "%s %s -> %s" % [path, str(a).left(80), str(b).left(80)])
