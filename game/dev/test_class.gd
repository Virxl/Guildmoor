extends SceneTree
## The maker, the character on disk, and the class the guild sees must agree.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes: bad += 1; print("FAIL ", what)

func _init() -> void:
	var data: Dictionary = Phone.read("res://content.json")
	for i in 3:
		var g := Game.new(data); g.path = "user://class_%d.json" % i; g.reset()
		var who := g.me.duplicate(); who.name = "Rowan"; who.role = i
		ok(g.begin(who), "new character"); who.role = (i + 1) % 3
		ok(g.me.role == i and not g.has_method("set_role"), "only the maker chooses")
		var c: Dictionary = g.first.maker.classes[i]; var raid: Raid = g.feature("raid")
		ok(c.raid == "+%d%% %s" % [roundi(100 * Raid.CLASS_BONUS), ["Attack", "Magic", "Defense"][i]], c.raid)
		var daily := ["Clicks pay %s× gold" % str(Game.RANGER_CLICKS), "Raids pay %d%% more gold" % roundi(Raid.RAID_PAY * 100), "Quests come %d%% faster" % roundi(100 * (Game.KNIGHT_SPEED - 1.0))]
		ok(c.daily == daily[i], c.daily)
		raid.lv.assign([100, 100, 100])
		for b in 3: ok(raid.have(b) == 100 + (roundi(100 * Raid.CLASS_BONUS) if i == b else 0), "only one strength")
		ok(is_equal_approx(g.click_worth() / g.feature("clicks").base(), Game.RANGER_CLICKS if i == 0 else 1.0), "clicks")
		ok(is_equal_approx(raid.gold(1) / raid.gold(1, 0), 1.0 + Raid.RAID_PAY if i == 1 else 1.0), "raid gold")
		g.shifts_worked = Game.FIRST_JOBS; ok(is_equal_approx(g.job_speed(), Game.KNIGHT_SPEED if i == 2 else 1.0), "quest speed")
		g.rules.life = Rules.RANK_GOLD[0]; ok(g.prestige() and g.me.role == i and g.save(), "prestige keeps the class")
		var h := Game.new(data); h.path = g.path; h.start(); ok(h.loaded and h.made and h.me.role == i, "saved class")
		var state := GuildState.found("me", g.me, "Wrens", 0, 0, g.now())
		state.act("me", "profile", who, g.now()); ok(state.role_of("me") == i, "guild profiles cannot change class")
		var server := ClanServer.new(); server.players.me = server.somebody(g.now())
		ok(server._who("me", g.me).role == i and server._who("me", who).role == i, "the server keeps the class between guilds")
		g.let_go(); h.let_go()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
