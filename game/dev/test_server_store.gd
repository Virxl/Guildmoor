extends SceneTree
## godot --headless --path . --script res://dev/test_server_store.gd     The shop on the server against a stand-in for Google on this PC, with a key made here. Nothing goes to the real Google.
const STORE := preload("res://server/store.gd")
const GOOGLE := preload("res://dev/fake_google.gd")
class Server extends ClanServer:
	var said := []
	func _say(c: Conn, d: Dictionary) -> void:
		if d.t == "store": said.append([c.who, d])
		super(c, d)
	func last() -> Dictionary: return said[-1][1] if not said.is_empty() else {}
var bad := 0; var n := 0; var dir := ""; var s: Server; var g: GOOGLE; var x: STORE; var key_at := ""; var t0 := 0; var made := 0
func ok(c: bool, what: String) -> void: n += 1; if not c: bad += 1; print("FAIL ", what)
func _init() -> void: go()


func boot() -> void:
	s = Server.new(); s.folder = dir + "/clans"; DirAccess.make_dir_recursive_absolute(s.folder + "/clans"); s.accounts.start(s); again()
## The store starts again, as after a restart of the server.
func again() -> void:
	x = STORE.new(); s.store = x; ok(x.start(s), "on with a key"); x.google = "http://127.0.0.1:%d" % g.port; x.login = x.google + "/token"; x.looks = {"trim 1": "supporter", "trim 2": "cloaks", "trim 6": "pass_1", "paint 1": "supporter", "paint 2": "", "tag 1": "supporter"}
func go() -> void:
	await process_frame; dir = ProjectSettings.globalize_path("user://sstore_%d" % Time.get_ticks_usec()); DirAccess.make_dir_recursive_absolute(dir); var k := Crypto.new().generate_rsa(2048); key_at = dir + "/key.json"
	var f := FileAccess.open(key_at, FileAccess.WRITE); f.store_string(JSON.stringify({type = "service_account", client_email = "test@example.invalid", private_key_id = "k1", private_key = k.save_to_string()})); f.close(); g = GOOGLE.new(); g.start(k)
	without(); OS.set_environment("STORE_KEY", key_at); boot()
	for f_: Callable in [first, waiting, false_ones, whose, account, refunds, outage, thankless, limits, clan, banners, disk, gifts, catalogue, whole_way]: t0 = Time.get_ticks_msec(); await f_.call(); print("DONE ", f_.get_method(), " ", Time.get_ticks_msec() - t0, " ms")
	ok(g.bad.is_empty(), "no strange requests: %s" % [g.bad]); g.tcp.stop(); s.tcp.stop(); wipe(dir); print("RESULT %d checks, %d failed" % [n, bad]); quit()
func wipe(d: String) -> void:
	for f in DirAccess.get_files_at(d): DirAccess.remove_absolute(d + "/" + f)
	for f in DirAccess.get_directories_at(d): wipe(d + "/" + f)
	DirAccess.remove_absolute(d)
## A frame of the server, and of Google, until something is true.
func until(f: Callable, what := "", sec := 6.0) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while not f.call() and Time.get_ticks_msec() < end: g.poll(); x.poll(s.now()); await process_frame
	if what != "": ok(f.call(), what + ": %s" % s.last())
func idle() -> void: await until(func() -> bool: return x.line.is_empty() and x.call_ == null and x.waits.is_empty() and not x.checking and s.now() - x.voided_at < STORE.DAY, "all done")
func player(id := "") -> ClanServer.Conn:
	made += 1; var c := ClanServer.Conn.new(); c.who = id if id != "" else "player%04d" % made; if not s.players.has(c.who): s.players[c.who] = s.somebody(s.now()); s.players[c.who].name = c.who
	return c
func bought(product: String, state := "PURCHASED") -> String: made += 1; var token := "token.%s_%s-%d" % ["a".repeat(30), product, made]; g.bought[token] = {product = product, state = state}; return token
func hand(c: ClanServer.Conn, product: String, token: Variant) -> Dictionary:
	var before := s.said.size(); x.hear(c, {t = "store", product = product, token = token}, s.now()); await until(func() -> bool: return s.said.size() > before); return s.last() if s.said.size() > before else {}


func without() -> void:
	OS.set_environment("STORE_KEY", ""); OS.set_environment("CREDENTIALS_DIRECTORY", ""); s = Server.new(); s.folder = dir; x = STORE.new(); ok(not x.start(s) and not x.on(), "off without a key"); ok(not x.allowed("player01", "trim", 1) and not x.allowed("player01", "paint", 2), "nothing is allowed")
	x.poll(0.0); var c := player("player01"); x.hear(c, {product = "supporter", token = "a".repeat(40)}, 0.0); ok(s.last().why == "off", "and it says so"); ok(not FileAccess.file_exists(dir + "/purchases.json"), "no file")
	OS.set_environment("STORE_KEY", key_at); ok(not STORE.new().start(s), "not with a key inside the data folder (an error above is right)"); OS.set_environment("STORE_KEY", dir + "/nothing.json"); ok(not STORE.new().start(s), "not with a missing key")
	OS.set_environment("STORE_KEY", ""); OS.set_environment("CREDENTIALS_DIRECTORY", dir); DirAccess.copy_absolute(key_at, dir + "/store-key"); ok(STORE.key_file() == dir + "/store-key", "from systemd"); OS.set_environment("CREDENTIALS_DIRECTORY", ""); ok(STORE.key_file() == "", "else none"); DirAccess.remove_absolute(dir + "/store-key")
func first() -> void:
	var c := player(); var token := bought("supporter"); ok(not x.allowed(c.who, "trim", 1) and x.allowed(c.who, "trim", 0), "nothing before"); var r := await hand(c, "supporter", token); ok(r.ok and r.thanked and r.product == "supporter", "paid: %s" % r); ok(g.bought[token].get("thanked") == true, "and confirmed at Google")
	ok(x.allowed(c.who, "trim", 1) and x.allowed(c.who, "paint", 1) and x.allowed(c.who, "tag", 1) and not x.allowed(c.who, "trim", 2) and not x.allowed(c.who, "trim", 6) and not x.allowed(c.who, "trim", 77) and x.allowed(c.who, "paint", 2), "shows just that"); ok(not x.allowed("somebody", "trim", 1), "nobody else")
	await idle(); var asked := g.asked.size(); r = await hand(c, "supporter", token); ok(r.ok and g.asked.size() == asked, "again: from memory"); ok(g.count("POST /token") == 1, "one login: %d" % g.count("POST /token")); var text := FileAccess.get_file_as_string(s.folder + "/purchases.json"); ok(text.contains(token.sha256_text()) and not text.contains(token) and not text.contains("GPA."), "no token on the disk")
	g.pass_ = "pass-2"; r = await hand(player(), "cloaks", bought("cloaks")); ok(r.ok and g.count("POST /token") == 2, "logs in again when it is no longer let in")
func waiting() -> void:
	var c := player(); var token := bought("cloaks", "PENDING"); var r := await hand(c, "cloaks", token); ok(not r.ok and r.why == "pending" and not x.allowed(c.who, "trim", 2) and not x.all.has(token.sha256_text()), "pending gives nothing"); ok(not g.bought[token].get("thanked", false), "and is not confirmed")
	g.bought[token].state = "PURCHASED"; r = await hand(c, "cloaks", token); ok(r.why == "pending", "asked again only after a while"); s.skew += 31.0; r = await hand(c, "cloaks", token); ok(r.ok and x.allowed(c.who, "trim", 2), "then it is paid")
	token = bought("cloaks", "CANCELLED"); r = await hand(player(), "cloaks", token); ok(r.why == "refunded", "cancelled")
func false_ones() -> void:
	var c := player(); var was := g.asked.size()
	for token: Variant in ["short", "x".repeat(1001), "a/../../".repeat(5), "a?b=c&".repeat(6), "a b".repeat(10), "ä".repeat(30), 5, null, {}]: var c2 := player(); var r := await hand(c2, "supporter", token); ok(r.get("why") == "unknown", "refused: %s" % str(token).left(20))
	var r2 := await hand(c, "gold", bought("supporter")); ok(r2.why == "unknown" and g.asked.size() == was, "no such product, and Google is not asked"); var made_up := "made-up-token-0000000000"; r2 = await hand(c, "supporter", made_up); ok(r2.why == "unknown" and g.asked.size() > was, "Google does not know it"); was = g.asked.size(); r2 = await hand(player(), "supporter", made_up); ok(r2.why == "unknown" and g.asked.size() == was, "and is not asked twice")
	r2 = await hand(c, "pass_1", bought("cloaks")); ok(r2.why == "unknown" and not x.allowed(c.who, "trim", 6), "a cheap one is not the pass"); var token := bought("cloaks"); g.bought[token].spent = true; r2 = await hand(player(), "cloaks", token); ok(r2.why == "refunded", "used up")
func whose() -> void:
	var token := bought("cloaks"); var p := [player(), player(), player(), player()]; for i in 3: var r := await hand(p[i], "cloaks", token); ok(r.ok and x.allowed(p[i].who, "trim", 2), "character %d" % i)
	var r := await hand(p[3], "cloaks", token); ok(r.why == "taken" and not x.allowed(p[3].who, "trim", 2), "not a fourth"); s.skew += STORE.MOVE + 1.0; r = await hand(p[3], "cloaks", token); ok(r.ok and x.allowed(p[3].who, "trim", 2) and not x.allowed(p[0].who, "trim", 2) and x.allowed(p[1].who, "trim", 2), "after a week it can move"); r = await hand(p[0], "cloaks", token); ok(r.why == "taken", "but not back at once")
	var c := player(); var d := player(); var both := bought("supporter"); var before := g.asked.size(); x.hear(c, {product = "supporter", token = both}, s.now()); x.hear(d, {product = "supporter", token = both}, s.now()); await idle(); ok(x.allowed(c.who, "trim", 1) and x.allowed(d.who, "trim", 1) and g.asked.slice(before).filter(func(q: String) -> bool: return q.begins_with("GET") and q.contains(both)).size() == 1, "two at the same moment, one question")
func in_account(u: String, ids: Array) -> void: s.accounts.all[u] = {name = u, chars = ids, devices = {}, made = 0, seen = 0}; for id: String in ids: if id != "": s.players[id].account = u
func account() -> void:
	var a := player(); var b := player(); var token := bought("supporter"); await hand(a, "supporter", token); in_account("wren", [a.who, b.who, ""]); ok(x.allowed(a.who, "trim", 1), "still there when the character joins an account"); var r := await hand(a, "supporter", token); ok(r.ok and x.allowed(b.who, "trim", 1), "now the whole account has it"); ok(x.all[token.sha256_text()].ids.is_empty(), "and the character no longer by itself")
	var c := player(); in_account("rowan", [c.who, "", ""]); r = await hand(c, "supporter", token); ok(r.why == "taken" and not x.allowed(c.who, "trim", 1), "not a second account"); s.skew += STORE.MOVE + 1.0; r = await hand(c, "supporter", token); ok(r.ok and x.allowed(c.who, "trim", 1) and not x.allowed(a.who, "trim", 1), "moved after a week"); r = await hand(a, "supporter", token); ok(r.why == "taken", "no ping-pong")
	x.forget("rowan", [c.who]); ok(not x.all.has(token.sha256_text()) and not x.allowed(c.who, "trim", 1), "account deleted: the purchase is forgotten"); ok(not FileAccess.get_file_as_string(s.folder + "/purchases.json").contains("rowan"), "also on the disk"); r = await hand(a, "supporter", token); ok(r.ok, "and can be used again")
func refunds() -> void:
	await idle(); var c := player(); var tokens := []; for i in 5: tokens.append(bought(["supporter", "cloaks", "pass_1", "lights", "coats"][i])); await hand(c, ["supporter", "cloaks", "pass_1", "lights", "coats"][i], tokens[i])
	ok(x.allowed(c.who, "trim", 6), "the pass"); g.page = 2; g.voided = ["another-one", "one-more", tokens[1], "and-one", tokens[2]]; var was := g.count("voidedpurchases"); s.skew += STORE.DAY + 1.0; await until(func() -> bool: return g.count("voidedpurchases") >= was + 3); await idle()
	ok(not x.allowed(c.who, "trim", 2) and not x.allowed(c.who, "trim", 6) and x.allowed(c.who, "trim", 1), "given back: gone, the rest stays"); ok(g.count("voidedpurchases") == was + 3, "three pages: %d" % (g.count("voidedpurchases") - was)); g.bought[tokens[1]].state = "CANCELLED"; var r := await hand(c, "cloaks", tokens[1]); ok(r.why == "refunded" and not r.ok, "and stays so")
	g.voided = []; g.bought[tokens[0]].state = "CANCELLED"; s.skew += STORE.DAY + 1.0; r = await hand(c, "supporter", tokens[0]); ok(r.why == "refunded" and not x.allowed(c.who, "trim", 1), "also found when it is handed in again the next day"); await idle(); s.skew += STORE.OLD + 10.0; var h: String = tokens[1].sha256_text(); await until(func() -> bool: return not x.all.has(h), "forgotten after 40 days"); await idle()
func outage() -> void:
	var c := player(); var token := bought("supporter"); g.down = true; x.hear(c, {product = "supporter", token = token}, s.now()); var had := s.said.size(); for i in 30: g.poll(); x.poll(s.now()); await process_frame
	ok(s.said.size() == had and x.on(), "Google is away: it waits"); g.down = false; s.skew += 400.0; await until(func() -> bool: return s.said.size() > had, "and answers when it is back"); ok(s.last().ok, "with the purchase"); await idle()
	g.code = 503; x.hear(c, {product = "cloaks", token = bought("cloaks")}, s.now()); had = s.said.size(); for i in 3: var k := g.asked.size(); await until(func() -> bool: return g.asked.size() > k and x.call_ == null); s.skew += 400.0
	await until(func() -> bool: return s.said.size() > had, "after three tries it says"); ok(s.last().why == "busy", "busy"); g.code = 0; ok(x.allowed(c.who, "trim", 1), "what was known stays")
	g.hang = true; x.hear(c, {product = "coats", token = bought("coats")}, s.now()); had = s.said.size(); await until(func() -> bool: return x.call_ != null); for i in 6: await until(func() -> bool: return false, "", 0.1); s.skew += 400.0
	await until(func() -> bool: return s.said.size() > had, "no answer at all"); ok(s.last().why == "busy", "busy too"); g.hang = false; g.peers.clear(); g.trickle = true; s.skew += 400.0; var r := await hand(player(), "lights", bought("lights")); ok(r.ok, "an answer in small pieces"); g.trickle = false; await idle()
func thankless() -> void:
	g.no_thanks = true; var c := player(); var r := await hand(c, "supporter", bought("supporter")); ok(r.ok and not r.thanked and x.allowed(c.who, "trim", 1), "if it cannot be confirmed the game is told: %s" % r); g.no_thanks = false; var token := bought("cloaks"); g.bought[token].thanked = true; var was := g.count(":acknowledge"); r = await hand(c, "cloaks", token); ok(r.thanked and g.count(":acknowledge") == was, "not twice"); g.code = 403; r = await hand(player(), "cloaks", bought("cloaks")); ok(r.why == "busy", "without the rights"); g.code = 0
func limits() -> void:
	await idle(); var c := player(); var why := []; for i in 9: x.hear(c, {product = "supporter", token = "made-up-and-new-%010d" % i}, s.now()); await idle()
	why = s.said.filter(func(q: Array) -> bool: return q[0] == c.who).map(func(q: Array) -> String: return q[1].why); ok(why.count("too_fast") == 3 and why.count("unknown") == 6, "six at once: %s" % [why]); s.skew += 31.0; var r := await hand(c, "supporter", bought("supporter")); ok(r.ok, "one more after half a minute")
	s.said.clear(); s.skew += 61.0; for i in 130: x.hear(player(), {product = "supporter", token = "many-many-many-%010d" % i}, s.now())
	ok(s.said.size() == 10 and s.said.all(func(q: Array) -> bool: return q[1].why == "busy"), "120 a minute: %d" % s.said.size()); await until(func() -> bool: return x.line.is_empty() and x.call_ == null, "", 15.0); ok(x.waits.is_empty() and s.said.size() == 130, "each has an answer: %d" % s.said.size())
## A member of a guild who shows a trim, and gives it back.
func clan() -> void:
	s.skew += 61.0; var c := player(); s.here[c.who] = c; c.level = 3; var look := {skin = 1, cloak = 2, trim = 1, paint = 1, tag = 1}; var why := s._create(c, {name = "Test hall", profile = {name = "Wren", role = 0, look = look}}, s.now()); ok(why == "", "a guild: " + why); var id: String = s.players[c.who].clan; if not s.clans.has(id): return
	var seen := func() -> int: return int(s.clans[id].g.members[c.who].look.get("trim", 0))
	ok(seen.call() == 0, "not shown without a purchase"); var token := bought("supporter"); await hand(c, "supporter", token); ok(seen.call() == 1, "shown as soon as it is checked"); s.here.erase(c.who); g.voided = [token]; await idle(); s.skew += STORE.DAY + 1.0; await until(func() -> bool: return seen.call() == 0, "gone after a refund, also while they are away"); await idle()
## The banner set goes to a guild, and the 30 days belong to the purchase.
func in_guild(c: ClanServer.Conn, name_: String) -> String:
	s.here[c.who] = c; c.level = 4; if c.clan != "": s._act(c, {op = "leave", q = 1}, s.now()); s.skew += 61.0
	var why := s._create(c, {name = name_, profile = {name = "Wren", role = 0}, crest = 8, colour = 1}, s.now()); ok(why == "", "a guild: " + why); return c.clan
func give(c: ClanServer.Conn) -> bool: s._act(c, {op = "banner_set", q = 2, a = {}}, s.now()); return s.clans[c.clan].g.banner_set
func banners() -> void:
	await idle(); s.skew += 61.0; var c := player(); var a := in_guild(c, "First hall"); ok(s.clans[a].g.crest == 5, "no crest of the set at the start"); ok(not give(c), "not without a purchase"); await hand(c, "supporter", bought("supporter")); ok(not give(c), "nor with another one")
	var token := bought("banners"); var h: String = token.sha256_text(); var r := await hand(c, "banners", token); ok(r.ok and r.again == 0.0, "bought: %s" % r); s._act(c, {op = "edit", q = 3, a = {crest = 6}}, s.now()); ok(s.clans[a].g.crest == 5, "bought is not given"); ok(give(c), "given"); ok(s.last().again > s.now() + 29.0 * STORE.DAY, "and the game knows from when again: %s" % s.last())
	s._act(c, {op = "edit", q = 4, a = {crest = 6, pattern = "rays", lights = true}}, s.now()); ok(s.clans[a].g.crest == 6 and s.clans[a].g.pattern == "rays", "chosen"); ok(ClanServer._read(s.folder + "/clans/%s.json" % a).banner_set == true and ClanServer._read(s.folder + "/purchases.json").all[h].guild == a, "both are on the disk at once"); ok(not JSON.stringify(s.clans[a].g.to_dict().log).contains("Wren\",\"what\":\"banner"), "no name in the log")
	var other := player(); s.here[other.who] = other; other.level = 4; s._outside(other, {id = a, profile = {name = "Clara"}}, "join", s.now()); var b := in_guild(c, "Second hall"); ok(a != b and s.clans[a].g.banner_set and s.clans[a].g.crest == 6, "the guild keeps it when the buyer leaves"); ok(not give(c), "not to a second guild")
	var d := player(); await hand(d, "banners", token); in_guild(d, "Third hall"); ok(not give(d), "nor with another character"); again(); s.skew += 20.0 * STORE.DAY; ok(not give(c), "nor after a restart and 20 days")
	x.forget("", [c.who, d.who]); ok(x.all.has(h) and x.all[h].ids.is_empty(), "characters deleted: the day stays"); var e := player(); in_guild(e, "Fourth hall"); r = await hand(e, "banners", token); ok(r.ok and r.again > s.now() and not give(e), "and somebody new has to wait as well: %s" % r); s.skew += 10.0 * STORE.DAY + 100.0; ok(give(e), "after 30 days")
	x._gone(h); ok(s.clans[e.clan].g.banner_set and s.clans[a].g.banner_set, "the money goes back: the guilds keep it"); var token2 := bought("banners"); await idle(); r = await hand(e, "banners", token2); in_guild(e, "Fifth hall"); ok(r.ok and not give(e), "bought again after that it still has to wait")
	# a guild that comes from a PC says that it has the set
	var f := player(); s.here[f.who] = f; f.level = 4; var g_ := GuildState.found(f.who, {name = "Wren"}, "From a PC", 1, 1, s.now()); g_.act(f.who, "banner_set", {}, s.now()); g_.act(f.who, "edit", {crest = 8, pattern = "scales", lights = true}, s.now()); ok(s._create(f, {clan = JSON.parse_string(JSON.stringify(g_.to_dict())), profile = {name = "Wren"}}, s.now()) == "" and not s.clans[f.clan].g.banner_set and s.clans[f.clan].g.crest == 5 and s.clans[f.clan].g.pattern == "", "it is not believed")
	f = player(); s.here[f.who] = f; f.level = 4; await hand(f, "banners", bought("banners")); g_.members = {f.who: g_.members.values()[0]}; ok(s._create(f, {clan = JSON.parse_string(JSON.stringify(g_.to_dict())), profile = {name = "Wren"}}, s.now()) == "" and s.clans[f.clan].g.banner_set and s.clans[f.clan].g.crest == 8, "unless the store knows the purchase"); var none := s.store; s.store = null; ok(not s.clans[other.clan].g == null and s._may_give(e, s.now()) == "unknown", "no shop, no set"); s.store = none; await idle()
func disk() -> void:
	var c := player(); await hand(c, "supporter", bought("supporter")); var had := x.all.size(); var was: float = x.voided_at; again(); ok(x.all.size() == had and x.allowed(c.who, "trim", 1) and is_equal_approx(x.voided_at, was), "all there after a restart"); var p := s.folder + "/purchases.json"
	for q: String in [p, p + ".bak"]: var f := FileAccess.open(q, FileAccess.WRITE); f.store_string("{\"all\":"); f.close()
	again(); ok(x.all.is_empty() and FileAccess.file_exists(p + ".broken"), "damaged: put aside (an error above is right)"); var f2 := FileAccess.open(p, FileAccess.WRITE); f2.store_string("{\"all\":{\"x\":1,\"%s\":{\"ids\":[1,\"a\"],\"ok\":1}}}" % "0".repeat(64)); f2.close(); again(); ok(x.all.size() == 1 and not x.all.values()[0].ok, "strange entries give nothing"); var r := await hand(c, "supporter", bought("supporter")); ok(r.ok, "and it goes on"); await idle()
func catalogue() -> void:
	var some := STORE._find({"looks": [{"id": "a", "slot": "cloak", "n": 1, "from": "free"}], "more": {"b": {"slot": "name", "n": 2, "from": "pass_1:5"}}, "about": "x", "n": 3}); ok(some.size() == 2 and STORE._find(null).is_empty() and STORE._find([some[0]]).size() == 1, "looks are found however the file is arranged")
	x._catalogue(); ok(x.ids == ["supporter", "cloaks", "coats", "lights", "banners", "pass_1"] and x.prefix == "guildmoor_", "products: %s" % [x.ids]); if not FileAccess.file_exists("res://play/looks.json"): print("DONE without looks.json"); return
	for q: Array in [["trim", 9], ["paint", 3], ["tag", 3]]: for i in range(1, q[1] + 1): ok(x.looks.has("%s %d" % [q[0], i]) and (x.looks["%s %d" % [q[0], i]] == "" or x.looks["%s %d" % [q[0], i]] in x.ids), "look %s %d: %s" % [q[0], i, x.looks.get("%s %d" % [q[0], i], "missing")])
	print("DONE looks ", x.looks)

## All of it over a real connection: bought on a phone, handed in by the game, checked, and seen by the guild. Then the account is deleted.
func whole_way() -> void:
	if not FileAccess.get_file_as_string("res://server/clan_server.gd").contains("store.hear("): print("DONE without the message in clan_server.gd"); return
	var port := 18950 + randi() % 40; s = Server.new(); ok(s.start(port, dir + "/live"), "the server starts"); again(); Store.file = dir + "/device.json"; Store.one = Store.new(); var f := preload("res://dev/fake_seller.gd").new({}, {"supporter": "$4.99"}); Store.one.sell_with(f)
	var token := bought("supporter"); OnlineGuild.address = "ws://127.0.0.1:%d" % port; var l := OnlineGuild.new(); l.me = "wrenwrenwren1234"; var look := {skin = 1, cloak = 2, trim = 1, paint = 1, tag = 1}; var me := func() -> Dictionary: return {name = "Wren", role = 0, look = look}
	var turn := func(done: Callable, what: String) -> void:
		var end := Time.get_ticks_msec() + 6000
		while not done.call() and Time.get_ticks_msec() < end: g.poll(); s.poll(); Store.shop().poll(); l.poll(me); await process_frame
		ok(done.call(), what)
	await turn.call(func() -> bool: return l.there, "connected"); ok("store" in l.knows, "the game knows that this server has a shop"); l.create(me.call(), "Test hall", 1, 1, s.now()); await turn.call(func() -> bool: return l.remote and l.guild != null, "a guild")
	var trim := func() -> int: return int(l.guild.members[l.me].look.get("trim", 0))
	ok(trim.call() == 0, "nothing is shown yet")
	f.account["supporter"] = {token = token, paid = true, thanked = false}; Store.shop().restore(); ok(Store.shop().owns("supporter"), "bought"); await turn.call(func() -> bool: return trim.call() == 1, "the guild sees it")
	ok(g.bought[token].get("thanked") == true and Store.shop()._bought[0].thanked and f.thanks.is_empty(), "confirmed by the server, not by the game"); ok(Store.shop().to_hand(l.me).is_empty(), "and settled")
	in_account("wren", [l.me, "", ""]); s.accounts._finish({u = "", ids = [l.me], whole = false}, s.now()); ok(x.all.is_empty(), "the character is deleted, and so is the purchase"); l.close(); Store.one = null


## What the owner gives away counts like a purchase, and only the server itself makes somebody an admin.
func gifts() -> void:
	var t := s.now(); var a := s.accounts; for u: String in ["boss", "wren"]: a.all[u] = {name = u.capitalize(), salt = "", hash = "", spare = "", made = t, seen = t, chars = ["", "", ""], devices = {}}
	var c := player("wrenchar1"); a.all.wren.chars[0] = c.who; s.players[c.who].account = "wren"; var boss := ClanServer.Conn.new(); boss.user = "boss"
	ok(a.do_admin(boss, {do = "find"}, t) is String and a.do_admin(boss, {do = "give", name = "wren", product = "cloaks", on = true}, t) is String and x.theirs("wren", true).is_empty(), "nobody is an admin by saying so"); ok(s.admin.order(s, ["admin", "nobody"]).begins_with("No account"), "an admin needs an account")
	ok("an admin now" in s.admin.order(s, ["admin", "boss"]) and s.admin.order(s, ["admins"]) == "boss" and a._has("boss").has("admin") and not a._has("wren").has("admin"), "the server makes one")
	var r: Variant = a.do_admin(boss, {do = "find", text = "WREN"}, t); ok(r is Dictionary and r.list.size() == 1 and r.list[0].chars == ["wrenchar1"] and r.list[0].gifts.is_empty(), "found: %s" % [r]); r = a.do_admin(boss, {do = "find", text = "nchar"}, t); ok(r.list.size() == 1 and r.list[0].name == "Wren", "by a character too"); ok(a.do_admin(boss, {do = "find", text = ""}, t).list.size() >= 2, "nothing written: everybody")
	ok(not x.allowed(c.who, "trim", 2), "not yet"); r = a.do_admin(boss, {do = "give", name = "Wren", product = "cloaks", on = true}, t); ok(r is Dictionary and r.list[0].gifts == ["cloaks"] and x.allowed(c.who, "trim", 2) and x.theirs("wren", false).is_empty(), "given: %s" % [r])
	var many := x.all.size(); a.do_admin(boss, {do = "give", name = "wren", product = "cloaks", on = true}, t); ok(x.all.size() == many, "twice is once"); ok(a.do_admin(boss, {do = "give", name = "wren", product = "gold", on = true}, t) == "unknown" and a.do_admin(boss, {do = "give", name = "who", product = "cloaks", on = true}, t) == "no_account", "only shop items, only accounts")
	var y := STORE.new(); y.s = s; y._catalogue(); y._take(JSON.parse_string(FileAccess.get_file_as_string(s.folder + "/purchases.json"))); ok(y.theirs("wren", true) == ["cloaks"], "it is on the disk"); ok("gave cloaks Wren" in FileAccess.get_file_as_string(s.folder + "/admin.log").replace("Boss ", ""), "and in the log")
	r = a.do_admin(boss, {do = "give", name = "wren", product = "cloaks", on = false}, t); ok(r.list[0].gifts.is_empty() and not x.allowed(c.who, "trim", 2), "taken back"); a.do_admin(boss, {do = "give", name = "wren", product = "cloaks", on = true}, t); ok(x.allowed(c.who, "trim", 2) and x.all.size() == many, "and given again")
	ok(s.admin.order(s, ["give", "wren", "banners"]) == "wren now has banners." and x.place(c.who, "guildone1", t) == "" and x.place(c.who, "guildtwo2", t) == "set_wait", "a banner set goes to one guild"); s.admin.order(s, ["take", "wren", "banners"]); s.admin.order(s, ["give", "wren", "banners"]); ok(x.place(c.who, "guildtwo2", t) == "set_wait", "taking it back and giving it again does not start the wait anew")
	ok("no longer an admin" in s.admin.order(s, ["unadmin", "boss"]) and a.do_admin(boss, {do = "find"}, t) is String, "and no longer"); x.forget("wren", [c.who]); ok(x.theirs("wren", true).is_empty(), "a deleted account keeps nothing"); a.all.erase("wren"); a.all.erase("boss")
