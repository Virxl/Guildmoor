extends SceneTree
## The first hour of somebody new: there is always one next step that can be done, new things come one at a time, and nobody waits long. See dev/newcomer.gd.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func play(kind: String, clan: String, long: int) -> RefCounted: var p: RefCounted = load("res://dev/newcomer.gd").new(); p.setup(kind, clan); p.play(long); return p
func when(p: RefCounted, what: String) -> int:
	for q: Array in p.opens: if q[1] == what: return q[0]
	return 1000000
func most(l: Array, from: int, to: int) -> int: return l.reduce(func(m: int, q: Array) -> int: return maxi(m, q[1] - q[0]) if q[0] >= from and q[0] < to else m, 0)


func _init() -> void:
	var step_game := Game.new(Phone.read("res://content.json"))
	for step: Dictionary in step_game.first.goals: if step.id == "many": ok(step_game.goal_title(step).contains(str(Game.GOALS_FROM)), "the title and counter agree")
	step_game.reset(); step_game.made = true
	var log_: Collection = step_game.feature("collection"); var pets: Pets = step_game.feature("pets")
	step_game.rules.lv[0] = 9; ok(not log_.open(), "the log waits for an entry")
	step_game.rules.lv[0] = 10; log_.bought(0, 1); ok(log_.open() and log_.total_found() > 0, "first level ten opens the log")
	step_game.rules.lv[0] = Game.CLAN_FROM + 1
	ok(step_game.page_open("company") and step_game.page_open("depths") and not step_game.page_open("raid") and not step_game.training_open() and not pets.open(), "guilds and Depths first")
	var guild: Guild = step_game.feature("guild"); guild.create("Foxes", 0, 0)
	ok(step_game.page_open("raid") and not step_game.training_open() and not pets.open(), "join to choose a boss")
	var boss: Raid = step_game.feature("raid"); boss.start(boss.target())
	ok(step_game.training_open() and not pets.open(), "train for the boss")
	step_game.rules.lv[0] = 1; step_game.rules.rank = 1
	ok(log_.open() and pets.open() and step_game.training_open() and step_game.page_open("depths"), "prestige keeps the pages")
	step_game.let_go()
	# somebody who clicks all the time, somebody who looks in now and then, and somebody who never wants a clan
	for q: Array in [["active", "", 2400], ["relaxed", "", 4500], ["active", "no", 4800]]:
		var ms := Time.get_ticks_msec(); var p := play(q[0], q[1], q[2]); print("  %s %s: %d s of play in %d ms" % [q[0], q[1], q[2], Time.get_ticks_msec() - ms]); var who: String = q[0] + (" without a guild" if q[1] != "" else ""); var g: Game = p.g
		ok(p.unsaid == 0, "%s: always a step on the screen, %d s without" % [who, p.unsaid]); ok(p.steps.all(func(s: Array) -> bool: return s[2] != "" and s[3] != "" and not s[3].contains("%") and not s[3].contains("inf")), "%s: every step has words" % who)
		ok(int(p.stuck_most.get("supply", 0)) <= 60 and int(p.stuck_most.get("train", 0)) <= 90 and int(p.stuck.get("fight", 0)) <= 10 and int(p.stuck.get("guild", 0)) == 0 and int(p.stuck.get("collect", 0)) == 0, "%s: steps can be done when they are asked for: %s" % [who, p.stuck_most])
		var o: Array = ["quests", "goals", "clan"]; for i in 2: ok(when(p, o[i + 1]) - when(p, o[i]) >= 15, "%s: %s come well after %s, %d s and %d s" % [who, o[i + 1], o[i], when(p, o[i + 1]), when(p, o[i])])
		ok(when(p, "quests") <= 120 and when(p, "clan") <= 270, "%s: but not late, guilds at %d s" % [who, when(p, "clan")])
		if q[0] == "active": ok(most(p.idle, 0, 900) <= (60 if q[1] == "" else 90) and most(p.idle, 900, 3600) <= (180 if q[1] == "" else Rules.JOB_HERE), "%s: never long with nothing to do: %d s, later %d s: %s" % [who, most(p.idle, 0, 900), most(p.idle, 900, 3600), p.idle])
		ok(p.rank_at >= (600 if q[0] == "active" else 900) and p.rank_at <= q[2], "%s: the first rank comes after a while, but soon: %d s" % [who, p.rank_at]); ok(g.heights >= 3, "%s: the first thousand, million and billion were celebrated: %d" % [who, g.heights])
		if q[1] == "": ok(p.raid_at > 0 and p.raid_at <= (600 if q[0] == "active" else 900), "%s: the first boss is beaten early on, after %d s" % [who, p.raid_at]); ok(when(p, "equipment") >= p.raid_at and when(p, "clan_card") >= p.raid_at, "%s: equipment and guild tasks wait for that" % who)
		else: ok(p.steps.filter(func(s: Array) -> bool: return s[1] == "guild").size() <= 2 and p.steps[-1][1] != "guild", "%s: being asked for a guild passes" % who)
	# the step about a clan can be put off, and comes back
	var g: Game = play("active", "no", 100).g; g.rules.lv[0] = 40; for q: Dictionary in g.first.goals: if q.id not in ["guild", "raid", "supply", "train", "fight", "next", "gear"]: g.met.append(q.id)
	g.later.clear(); ok(g.goal_now().get("id") == "guild" and g.goal_card(g.goal_now()) == "company", "asked for a guild"); g.put_off("guild"); var s := g.goal_now(); ok(s.id in ["aim", "buy"] and g.goal_card(s) != "" and g.goal_title(s) != "", "later there is something else to do: %s" % g.goal_title(s))
	g.path = "user://test_first.json"; g.save(); var h := Game.new(g.content); h.path = g.path; h.start(); ok(h.goal_now().get("id") != "guild" and "grown" not in h.met, "also after loading"); g.skip += Game.LATER + 1.0; ok(g.goal_now().get("id") == "guild", "and it comes back")
	# a save from before 0.15 keeps every page it had, and one from the first minutes goes on as a new game
	for up: int in [Game.OLD_FROM, 5]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); d.erase("later"); d.rules.lv = d.rules.lv.map(func(_x: float) -> int: return 0); d.rules.lv[0] = 1 + up; d.rules.best = 0; d.play.clicks = {}; var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); h = Game.new(g.content); h.path = g.path; h.start()
		var all: bool = ["goals", "company", "raid"].all(func(k: String) -> bool: return h.page_open(k)) and h.quests_open() and h.training_open() and h.feature("pets").open() and h.feature("collection").open(); ok(all == (up >= Game.OLD_FROM), "an old save with %d upgrades: %s" % [up, all])
	# the first thousand, million, billion: each once, with a gift, also after loading. A save from before is not showered with old ones
	g = Game.new(g.content); g.reset(); g.path = "user://test_first.json"; ok(g.reach().is_empty(), "nothing at the start"); g.rules.life = 1000.0; var had := g.rules.bank; var big := g.reach()
	ok(big.get("name") == "thousand" and is_equal_approx(g.rules.bank - had, g.rules.rate() * Game.HEIGHT_PAYS) and g.reach().is_empty(), "the first thousand: %s" % [big]); g.rules.life = 2.0e12; ok(g.reach().get("name") == "trillion" and g.heights == 4 and g.reach().is_empty(), "several at once: only the last")
	g.save(); h = Game.new(g.content); h.path = g.path; h.start(); ok(h.heights == 4 and h.reach().is_empty(), "remembered"); var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); old.erase("heights"); var o_ := FileAccess.open(g.path, FileAccess.WRITE); o_.store_string(JSON.stringify(old)); o_.close()
	h = Game.new(g.content); h.path = g.path; h.start(); ok(h.heights == 4 and h.reach().is_empty(), "an older save has had them"); g.rules.life = 1.0e200; g.reach(); ok(g.heights == Game.HEIGHTS.size() and g.reach().is_empty(), "and there is a last one"); g.reset(); ok(g.heights == 0, "a new character has them all ahead")
	# the first boss does not pay a whole rank, however late it is beaten
	g = play("active", "no", 60).g; var raid: Raid = g.feature("raid"); g.rules.lv[0] = 200; g.rules.lv[1] = 200; g.boosts(); g.rules.rate(); ok(g.rules.rate() > 1e5 and raid.pay(0) * 1.75 < Rules.RANK_GOLD[0] * 0.1, "the first boss pays %s at %s a second" % [Game.fmt(raid.pay(0)), Game.fmt(g.rules.rate())])
	# feedback says the version and the system, and nothing about whoever sends it
	var url := Panels.feedback_url().uri_decode(); ok(url == "mailto:business@pixelperfections.com?subject=Eterna feedback&body=\n\nEterna %s\n%s" % [ProjectSettings.get_setting("application/config/version"), OS.get_name()], "feedback includes only the version and OS")
	for x: String in [OS.get_environment("USERNAME"), OS.get_environment("COMPUTERNAME"), OS.get_user_data_dir(), "Wren"]: ok(x == "" or not url.contains(x), "nothing personal in it")
	print("RESULT %d checks, %d failed" % [n, bad]); quit()
