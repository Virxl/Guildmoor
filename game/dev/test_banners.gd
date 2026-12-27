extends SceneTree
## godot --headless --path . --script res://dev/test_banners.gd     The guild banner set: the rules, a guild on this PC, the 30 days, and what an older game makes of it. The server's part is in test_server_store.gd.
const FAKE := preload("res://dev/fake_seller.gd")
var bad := 0; var n := 0; var t := 1.8e9
func ok(c: bool, what: String) -> void: n += 1; if not c: bad += 1; print("FAIL ", what)
func _init() -> void: rules(); older(); here(); page(); art(); print("RESULT %d checks, %d failed" % [n, bad]); quit()
func guild() -> GuildState:
	var g := GuildState.found("lead", {name = "Rowan"}, "Test hall", 1, 2, t); for x in ["off", "mem"]: g.act(x, "join", {name = x}, t)
	g.act("lead", "promote", {who = "off"}, t); return g
func why(o: Dictionary) -> String: return str(o.get("why", ""))


func rules() -> void:
	var g := guild(); ok(g.crests() == 6 and g.cuts().is_empty() and not g.lit(), "six crests without the set"); ok(GuildState.data.crests.slice(0, 6) == ["shield", "sword", "bow", "staff", "star", "crown"], "the old numbers")
	for a: Dictionary in [{crest = 6}, {crest = 8.0}, {pattern = "rays"}, {crest = 1, pattern = "chevrons"}]: ok(why(g.act("lead", "edit", a, t)) == "need_set", "refused: %s" % a)
	ok(g.crest == 2 and g.pattern == "", "and nothing has changed"); ok(GuildState.found("a", {}, "x", 0, 8, t).crest == 5, "nor in a new guild"); ok(why(g.act("lead", "buy", {id = "rays"}, t)) == "unknown", "not for guild coins")
	var before := g.log_.size(); var said := g.chat.size(); var was := JSON.stringify([g.members, g.renown, g.chest, g.goals]); var o := g.act("mem", "banner_set", {rid = "r1"}, t); ok(o.ok and g.banner_set and g.lit() and g.crests() == 9 and g.cuts() == ["rays", "scales", "chevrons"], "any member can give it")
	ok(JSON.stringify([g.members, g.renown, g.chest, g.goals]) == was, "no number changes"); ok(g.log_.size() == before + 1 and g.log_[0].what == "banner" and g.log_[0].who == "" and g.log_[0].name == "" and g.chat.size() == said, "one line without a name, none in the chat")
	ok(g.act("mem", "banner_set", {rid = "r1"}, t).ok and why(g.act("off", "banner_set", {}, t)) == "has_set", "once"); ok(why(g.act("nobody", "banner_set", {}, t)) == "not_member", "only members")
	ok(g.act("lead", "edit", {crest = 7, pattern = "scales", lights = true}, t).ok and g.crest == 7 and g.pattern == "scales", "the leader chooses"); ok(why(g.act("mem", "edit", {crest = 6}, t)) == "rank" and why(g.act("off", "edit", {pattern = "rays"}, t)) == "rank", "with the same rights as for other patterns")
	g.act("lead", "edit", {lights = false}, t); ok(not g.lit() and g.crest == 7, "lights off"); g.act("mem", "leave", {}, t); ok(g.banner_set and g.crest == 7, "it stays when the buyer leaves"); var h := GuildState.from_dict(JSON.parse_string(JSON.stringify(g.to_dict()))); ok(h.banner_set and h.crest == 7 and h.pattern == "scales" and not h.lights and h.log_.any(func(e: Dictionary) -> bool: return e.what == "banner"), "saved and read")
	var d := g.to_dict(); d.erase("banner_set"); h = GuildState.from_dict(d); ok(h.crest == 5 and h.pattern == "" and not h.lit(), "a file that has the looks but not the set"); h = GuildState.from_dict(g.to_dict().merged({banner_set = 1, lights = "x"}, true)); ok(not h.banner_set, "nonsense gives nothing"); g.no_set(); ok(g.crest == 5 and g.pattern == "" and not g.banner_set, "taken off for the server")
## What 0.23 sends: the last crest it knows, and plain cloth.
func older() -> void:
	var g := guild(); g.act("mem", "banner_set", {}, t); g.act("lead", "edit", {crest = 8, pattern = "rays", lights = true}, t); g.act("lead", "edit", {name = "New name", colour = 3, crest = 5, entry = "ask", pattern = "", about = "Hello"}, t)
	ok(g.crest == 8 and g.pattern == "rays" and g.lit() and g.name == "New name" and g.colour == 3 and g.entry == "ask", "an old game keeps the banner and changes the rest"); g.act("lead", "edit", {name = "New name", colour = 3, crest = 1, pattern = ""}, t); ok(g.crest == 1 and g.pattern == "rays", "it can still choose another old crest"); g.act("lead", "edit", {crest = 5, pattern = "", lights = false}, t); ok(g.crest == 5 and g.pattern == "", "and a new game all of them")


func here() -> void:
	Store.file = "user://banners_%d.json" % Time.get_ticks_usec(); var f := FAKE.new({}, {"banners": "$4.99"}); Store.one = Store.new(); var s := Store.one; s.sell_with(f); s.poll()
	var l := LocalGuild.new(); l.me = "me"; ok(s.gift(l, t)[0] == "none", "not bought: nothing about it"); l.create({name = "Wren"}, "Test hall", 1, 2, t); ok(why(l.send("banner_set", {}, t)) == "no_set" and not l.guild.banner_set, "nor can it be asked for")
	s.buy("banners"); ok(s.owns("banners") and s.gift(l, t)[0] == "give", "bought: %s" % [s.gift(l, t)]); ok(l.send("banner_set", {}, t).ok and l.guild.banner_set and s.gift(l, t)[0] == "theirs", "given"); ok(why(l.send("banner_set", {}, t)) == "has_set", "once")
	var m := LocalGuild.new(); m.me = "other"; ok(s.gift(m, t)[0] == "no_guild", "another character without a guild"); m.create({name = "Clara"}, "Second", 1, 2, t + 5.0); var g := s.gift(m, t + 5.0); ok(g[0] == "wait" and is_equal_approx(g[1], t + Store.PLACE), "has to wait: %s" % [g]); ok(why(m.send("banner_set", {}, t + Store.PLACE - 5.0)) == "set_wait" and not m.guild.banner_set, "also by the rules")
	Store.one = Store.new(); s = Store.one; s.sell_with(FAKE.new(f.account, {"banners": "$4.99"})); ok(s.gift(m, t + 100.0)[0] == "wait", "also after a new start"); ok(s.gift(m, t + Store.PLACE + 1.0)[0] == "give" and m.send("banner_set", {}, t + Store.PLACE + 1.0).ok, "after 30 days")
	f.account.erase("banners"); s.restore(); ok(not s.owns("banners") and m.guild.banner_set and l.guild.banner_set, "the money goes back: the guilds keep it")
	# a guild on a server, by what the server says
	f.account["banners"] = {token = "tok-x", paid = true, thanked = true}; s.restore(); var o := OnlineGuild.new(); o.me = "on"; o.remote = true; o.guild = GuildState.found("on", {name = "Wren"}, "Third", 1, 2, t); o.knows = ["store"]; o.there = true; ok(s.gift(o, t)[0] == "none", "an older server: nothing about it"); o.knows = ["store", "banner_set"]; ok(s.gift(o, t)[0] == "checking", "not confirmed yet")
	s.heard({product = "banners", ok = true, again = 0.0}, "on"); ok(s.gift(o, t)[0] == "give", "confirmed"); s.heard({product = "banners", ok = true, again = t + 60.0}, "on"); ok(s.gift(o, t)[0] == "wait" and s.gift(o, t + 61.0)[0] == "give", "until then"); o.there = false; ok(s.gift(o, t + 61.0)[0] == "offline", "without a connection")
	Store.one = null; DirAccess.remove_absolute(Store.file)
## The button asks twice, and says for how long.
func page() -> void:
	Store.file = "user://banners_%d.json" % Time.get_ticks_usec(); Store.one = Store.new(); Store.one.sell_with(FAKE.new({"banners": {token = "tok-y", paid = true, thanked = true}}, {"banners": "$4.99"})); Store.one.poll()
	var game := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); game.reset(); var g: Guild = game.feature("guild"); g.link = LocalGuild.new(); g.link.me = "me"; g.link.create({name = "Wren"}, "Test hall", 1, 2, game.now())
	var x := GuildCrest.Gift.new(g, func() -> void: g.act("banner_set")); root.add_child(x); var b := func() -> Array: return x.row.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c.has_meta("gift"))
	ok(x.visible and b.call().size() == 1 and not b.call()[0].get_meta("gift"), "a button"); b.call()[0].pressed.emit(); ok(not g.state().banner_set and x.says.text.contains("even if you leave") and x.says.text.contains(GuildCrest.Gift.day(g.now() + Store.PLACE)), "says it first: " + x.says.text); b.call()[0].pressed.emit(); ok(g.state().banner_set and not x.row.visible and x.says.text == Store.word("gift_theirs"), "then gives it"); x.free()
	ok(Store.product("banners").on == true, "on sale"); for k in ["go", "yes", "sure", "give", "theirs", "wait", "no_guild", "offline", "checking"]: ok(Store.word("gift_" + k) != "", "words for " + k)
	for k in ["need_set", "has_set", "no_set", "set_wait"]: ok(GuildState.data.why.has(k), "words for " + k)
	g.let_go(); Store.one = null; DirAccess.remove_absolute(Store.file)
func art() -> void:
	for kind: String in GuildCrest.FIGURES: ok(kind in GuildState.data.crests, "crest " + kind); var s := GuildCrest._shape(kind); ok(s.body.size() <= 4, "%s is hardly more than one outline: %d" % [kind, s.body.size()]); for part: String in s: for o: PackedVector2Array in s[part]: ok(not Geometry2D.triangulate_polygon(o).is_empty(), "%s %s can be filled" % [kind, part])
	for p: Dictionary in GuildState.data.banner_set.patterns: ok(p.id in GuildCrest.SEWN, "pattern " + p.id)
