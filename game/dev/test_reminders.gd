extends SceneTree
## godot --headless --path . --script res://dev/test_reminders.gd     The reminders of the phone: off at first, what they say, never at night, two a day at most.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
const PATH := "user://test_reminders.json"; const DAY := 86400.0; const MORNING := 20000.0 * DAY + 10.0 * 3600.0        # ten o'clock
var sys: Object
func fresh() -> Game:
	for f in [PATH, PATH + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = PATH; g.start(); g.made = true; return g
func hour(t: float, zone := 0) -> float: return fposmod(t + zone, DAY) / 3600.0
func _init() -> void:
	_switch(); _what(); _when(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func _switch() -> void:
	var g := fresh(); ok(not g.settings.remind and not Reminders.here() and not Reminders.asks(g), "off, and nothing without a phone"); Reminders.leave(g); Reminders.back()
	sys = load("res://dev/fake_reminders.gd").new(); Reminders.sys = sys; ok(Reminders.here() and not Reminders.on(g) and Reminders.asks(g), "on a phone it can be asked")
	Reminders.leave(g); ok(sys.planned.is_empty(), "nothing before the player says yes")
	g.settings.remind = true; Reminders.leave(g); ok(sys.planned.is_empty() and not Reminders.on(g), "nor when the phone does not allow it")
	sys.ok = true; Reminders.leave(g); var had: Array = sys.planned.duplicate(); ok(had.size() >= 1 and had.all(func(q: Array) -> bool: return q[1] > 0) and had[0][0] == 1, "then it is planned"); Reminders.leave(g); ok(sys.planned.size() == had.size(), "leaving twice plans it once"); Reminders.back(); ok(sys.planned.is_empty(), "and forgotten when you are back")
	g.save(); var g2 := Game.new(g.content); g2.path = PATH; g2.start(); ok(g2.settings.remind, "the choice is saved"); g.settings.remind = false; g.settings.remind_asked = 2; ok(not Reminders.asks(g), "it asks no more than twice")
	for k: String in Reminders.words: if Reminders.words[k] is Array: ok(Reminders.words[k][0].length() <= 34 and Reminders.words[k][1].length() <= 50, k + " fits in one line")


func _what() -> void:
	var g := fresh(); ok(Reminders.ready(g).is_empty(), "a new town has nothing to tell"); var l := Reminders.plan(g, MORNING, 0); ok(l.size() == 1 and l[0][1] == Reminders.words.day[0] and absf(l[0][0] - DAY) < 1.0, "only the day of gold")
	for k in 12: g.rules.lv[k] = 10
	g.rules.best = 12; g.met.append("grown"); var s: Siege = g.feature("siege"); s.charge = 0.5; var q := Reminders.ready(g).filter(func(x: Array) -> bool: return x[1] == Reminders.words.siege[0]); ok(q.size() == 1 and absf(q[0][0] - 3600.0) < 1.0, "monsters in an hour")
	var f: Fishing = g.feature("fishing"); f.bait = f.room() - 5.0; q = Reminders.ready(g).filter(func(x: Array) -> bool: return x[1] == Reminders.words.fishing[0]); ok(q.size() == 1 and absf(q[0][0] - 1800.0) < 1.0, "bait in half an hour")
	var t: Trips = g.feature("trips"); t.out[0] = {place = Trips.places[0].id, time = 1, pets = ["cat"], left = 600.0, gold = 1.0, seed = 1}; t.out[1] = {place = Trips.places[1].id, time = 3, pets = ["dog"], left = 7200.0, gold = 1.0, seed = 1}
	q = Reminders.ready(g); ok(q[0][1] == Reminders.words.trips[0] and q[0][0] == 7200.0 and q[0][2] == "They returned from the old cave.", "the last pets to come back: " + str(q[0]))
	l = Reminders.plan(g, MORNING, 0); ok(l.size() == 2 and l[0][1] == Reminders.words.trips[0] and absf(l[0][0] - 10800.0) < 1.0, "the best of what is ready by then, three hours after you leave")
	t.out[1].left = 30000.0; l = Reminders.plan(g, MORNING, 0); ok(l[0][1] == Reminders.words.siege[0], "what is ready first, if the best takes long"); ok(l.all(func(x: Array) -> bool: return "%" not in x[2]), "whole sentences")
	var raid: Raid = g.feature("raid"); var guild: Guild = g.feature("guild"); g.rules.life = 1e12; g.rules.bank = 1e12
	if guild.create("The Lanterns", 1, 1) and raid.start(0):
		for k in 400: for b in Raid.BARS: g.rules.bank = 1e30; raid.supply(b)
		ok(raid.phase() == "fight", "a raid is on")
		if raid.phase() == "fight":
			q = Reminders.ready(g); ok(q[0][1] == Reminders.words.raid[0], "the raid comes first"); var had := raid.hits(); raid.attack(); q = Reminders.ready(g); var want := maxf(0.0, (raid.hits_most() - raid.hits()) * float(GuildState.num.hit_every)); ok(raid.hits() < had and q[0][0] <= want and q[0][0] >= want - float(GuildState.num.hit_every), "when all attacks are back: %s of %s" % [q[0][0], want])
	else: ok(false, "a guild and a raid")


## Any hour, any part of the world, leaving as often as you like.
func _when() -> void:
	var g := fresh(); for k in 12: g.rules.lv[k] = 10
	g.rules.best = 12; g.met.append("grown"); var rng := RandomNumberGenerator.new(); rng.seed = 5
	for zone: int in [0, 3600, -28800, 20700, 46800]:
		var now := MORNING; var last := 0.0; var shown := []; var night := 0; var soon := 0; var past := 0
		for k in 400:
			var l := Reminders.plan(g, now, zone, last); var stay := rng.randf_range(0.1, 1.0) ** 3 * 3.0 * DAY
			for q: Array in l:
				if q[0] <= 0.0: past += 1
				if hour(now + q[0], zone) < 9.0 or hour(now + q[0], zone) >= 21.0: night += 1
				if q[0] < 10799.0: soon += 1
				if q[0] <= stay: last = now + q[0]; shown.append(last)
			now += stay + 600.0
		var most := 0; for a: float in shown: most = maxi(most, shown.filter(func(b: float) -> bool: return floori((b + zone) / DAY) == floori((a + zone) / DAY)).size())
		ok(night == 0 and soon == 0 and past == 0 and most <= 2 and shown.size() > 100, "zone %d: %d at night, %d too soon, %d in the past, %d on one day" % [zone, night, soon, past, most])
	ok(absf(Reminders.plan(g, MORNING, 0, MORNING + 1e6)[0][0] - 10800.0) < 1.0, "a clock that was wrong holds nothing up")
