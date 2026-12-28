extends RefCounted
## What players have bought, as far as others may see it. The game hands in the token of a purchase, Google says whether it is paid, and from then on allowed() lets the player show it.
## purchases.json has one entry for each purchase, under a hash of its token. The token itself, names, prices and order numbers are never kept.
## The key of the service account comes from a file outside the repo and outside the data folder: the backup takes all of that folder. Without a key everything here is off. See README.md.

const PACKAGE := "com.pixelperfections.guildmoor"
const SCOPE := "https://www.googleapis.com/auth/androidpublisher"
const LOGIN := "https://oauth2.googleapis.com/token"
const GOOGLE := "https://androidpublisher.googleapis.com"
const SLOT := {"trim": "cloak", "paint": "name", "tag": "title"}        # the words in a look, and the slots in play/looks.json
const DAY := 86400.0
const OLD := 40 * DAY                      # what was given back is forgotten after so long
const PLACES := 3                          # so many characters without an account may share a purchase: as many as a device has
const MOVE := 7 * DAY                      # a purchase can go to another account, or push out a character, once in this time
const PLACE := 30 * DAY                    # a banner set goes to one guild, and to another one after so long
const AT_ONCE := 6.0                       # purchases a player can hand in at once, and then one every ONE_MORE seconds
const ONE_MORE := 30.0
const MOST_WAIT := 200                     # so many may wait for Google
const PER_MINUTE := 120                    # and so many are asked about in a minute, all players together
const TIMEOUT := 15.0
const MOST_ANSWER := 1048576
const TRIES := 3
const SKIP := 600.0                        # a token Google does not know is not asked about again for so long

var s: ClanServer; var all := {}; var voided_at := 0.0        # hash: {product, ok, account, ids, moved, at, checked, thanked, test}, and for a banner set given (when) and guild (which got it last)
var google := GOOGLE; var login := LOGIN   # the tests put their own server here
var mail_ := ""; var key: CryptoKey; var key_id := ""; var pass_ := ""; var pass_until := 0.0        # who we are for Google, and what it lets us in with for an hour
var looks := {}; var free := {}; var ids := []; var prefix := ""        # "trim 3": the product it needs
var held := {}                             # "a:account" or "p:player": the hashes of what they have
var waits := {}; var no := {}; var had := {}; var minute := 0.0; var in_minute := 0        # hash: {product, token, who = [[connection, player]]} / hash: [until, why] / player: [room, when]
var line: Array[Dictionary] = []; var call_: Call; var hold := 0.0; var fails := 0; var dirty := false; var saved_at := 0.0; var checking := false


## Off, and false, without a key.
func start(server: ClanServer) -> bool:
	s = server; _catalogue(); if not _key(): return false
	var f := s.folder + "/purchases.json"; var d: Variant = ClanServer._read(f)
	if d is Dictionary and d.get("all") is Dictionary: _take(d)
	elif FileAccess.file_exists(f): push_error("purchases.json cannot be read. It is put aside, and the games hand in their purchases again."); DirAccess.rename_absolute(f, f + ".broken")
	return true
func on() -> bool: return key != null


# ---- what a player may show

## key_: "trim", "paint" or "tag", value: its number. 0 is nothing, and always allowed.
func allowed(id: String, key_: String, value: int) -> bool:
	if value == 0: return true
	var x := "%s %d" % [key_, value]; if not on() or not looks.has(x): return false
	return looks[x] == "" or has(id, looks[x])
func has(id: String, product: String) -> bool: return _holders(id).any(func(h: String) -> bool: return held.get(h, []).any(func(x: String) -> bool: return all[x].ok and all[x].product == product))
func _account(id: String) -> String: return str(s.players.get(id, {}).get("account", ""))
func _holders(id: String) -> Array: return ["p:" + id] if _account(id) == "" else ["a:" + _account(id), "p:" + id]
## Which look needs what. The free side of the pass is open to everybody: which step somebody has reached only their own game knows.
func _catalogue() -> void:
	var shop: Dictionary = _json("res://play/store.json"); prefix = str(shop.get("prefix", "")); ids = shop.get("products", []).map(func(p: Dictionary) -> String: return p.id); looks.clear()
	var given := {}; for step: Variant in _json("res://play/pass.json").get("free", []): if step is Dictionary and step.has("look"): given[step.look] = true
	for l: Dictionary in _find(_any("res://play/looks.json")):
		var from := str(l.from); var need := "" if from == "free" or given.has(l.get("id")) else from.trim_prefix("product:").get_slice(":", 0)
		for k: String in SLOT: if SLOT[k] == str(l.slot): looks["%s %d" % [k, int(l.n)]] = need
## All looks in that file, however it is arranged.
static func _find(v: Variant) -> Array:
	if v is Dictionary and v.has("from") and v.has("slot") and v.has("n"): return [v]
	var out := []; for x: Variant in v.values() if v is Dictionary else v if v is Array else []: out.append_array(_find(x))
	return out
static func _any(p: String) -> Variant: return JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
static func _json(p: String) -> Dictionary: var d: Variant = _any(p); return d if d is Dictionary else {}


# ---- the banner set. It goes to a guild, not to a player, and the guild keeps it: when the buyer leaves, and also when the money goes back.
# Which purchase was given where is kept with the purchase, so a new character, a new guild or a deleted account does not start the 30 days again.

func _sets(id: String) -> Array:
	var out := []; for w: String in _holders(id): for h: String in held.get(w, []): if all[h].product == "banners": out.append(h)
	return out
static func _until(e: Dictionary, guild: String, t: float) -> float: var x := float(e.get("given", 0.0)) + PLACE; return 0.0 if x <= t or not e.has("given") or (guild != "" and e.guild == guild) else x
## From when this player can give a set to a guild: 0 is now, -1 is never, for they have none.
func again(id: String, guild: String, t: float) -> float:
	var out := -1.0; var back := 0.0
	for h: String in _sets(id):
		var x := _until(all[h], guild, t); if all[h].ok: out = x if out < 0.0 else minf(out, x)
		else: back = maxf(back, x)        # one that was given back and bought once more has to wait as well
	return out if out < 0.0 else maxf(out, back)
## Gives it, if it can be given now. "" or why not. On the disk before the guild has it.
func place(id: String, guild: String, t: float) -> String:
	if not on(): return "no_set"
	var x := again(id, guild, t); if x != 0.0: return "no_set" if x < 0.0 else "set_wait"
	for h: String in _sets(id): if all[h].ok and _until(all[h], guild, t) == 0.0: all[h].given = t; all[h].guild = guild; _dirty(); save(); return ""
	return "no_set"
## Their game shows from when it can be given to another guild.
func tell(id: String, _t: float) -> void: if s.here.has(id) and not _sets(id).is_empty(): _say(s.here[id], "banners", "")


# ---- gifts: what an account has from the owner of the game instead of from Google. They stand with the purchases and count like them, under a hash of nothing

## Gives it, or takes it back. False if that cannot be.
func gift(account: String, product: String, yes: bool, t: float) -> bool:
	if not on() or product not in ids or not s.accounts.all.has(account): return false
	var h := _gift_of(account, product); if not yes: _gone(h); return not dirty
	if h == "": h = Crypto.new().generate_random_bytes(32).hex_encode(); all[h] = {product = product, account = account, ids = [], moved = t, at = t, thanked = true, test = false, gift = true}; _hold("a:" + account, h)
	all[h].ok = true; all[h].checked = t; _dirty(); save(); _again("a:" + account); return not dirty
func _gift_of(account: String, product: String) -> String:
	for h: String in held.get("a:" + account, []): if all[h].has("gift") and all[h].product == product: return h
	return ""
## The products an account has as a gift, or has bought.
func theirs(account: String, gifts: bool) -> Array:
	var out := []; for h: String in held.get("a:" + account, []): if all[h].ok and all[h].has("gift") == gifts and all[h].product not in out: out.append(all[h].product)
	return out
## Nobody hands in a token for a gift, so their game hears of a banner set without being asked.
func greet(id: String) -> void:
	if s.here.has(id) and _sets(id).any(func(h: String) -> bool: return all[h].has("gift")): s._say(s.here[id], {t = "store", product = "banners", ok = true, why = "", thanked = false, gift = true, again = again(id, "", s.now())})


# ---- the messages

static func token_ok(x: String) -> bool:
	if x.length() < 20 or x.length() > 1000: return false
	for c in x: if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c in "._-"): return false
	return true
## {t = "store", product, token}. The answer is {t = "store", product, ok, why, thanked}, at once or when Google has answered. thanked: Google knows that the purchase has arrived.
func hear(c: ClanServer.Conn, m: Dictionary, t: float) -> void:
	var product := str(m.get("product", "")).left(40); var token := str(m.get("token", "")) if m.get("token") is String else ""
	if not on(): _say(c, product, "off"); return
	if not _room(c.who, t): _say(c, product, "too_fast"); return
	if product not in ids or not token_ok(token): _say(c, product, "unknown"); return
	var h := token.sha256_text(); var e: Dictionary = all.get(h, {})
	if not e.is_empty() and t - float(e.checked) < DAY: _say(c, product, "unknown" if e.product != product else _link(h, c.who, t), e.thanked); return
	if no.has(h) and t < no[h][0]: _say(c, product, no[h][1]); return
	if waits.has(h):
		if waits[h].product != product: _say(c, product, "unknown")
		elif waits[h].who.size() < 8: waits[h].who.append([c, c.who])
		return
	if t - minute > 60.0 or t < minute: minute = t; in_minute = 0
	in_minute += 1; if waits.size() >= MOST_WAIT or in_minute > PER_MINUTE: _say(c, product, "busy"); return
	waits[h] = {product = product, token = token, who = [[c, c.who]]}
	_send("GET", _path("productsv2/tokens/" + token), "", func(code: int, d: Dictionary) -> void: _checked(h, code, d))
func _say(c: ClanServer.Conn, product: String, why: String, thanked := false) -> void:
	var d := {t = "store", product = product, ok = why == "", why = why, thanked = thanked}; if product == "banners" and why == "": d.again = again(c.who, "", s.now())
	s._say(c, d)
func _room(id: String, t: float) -> bool:
	var r: Array = had.get(id, [AT_ONCE, t]); r[0] = minf(AT_ONCE, r[0] + maxf(0.0, t - r[1]) / ONE_MORE); r[1] = t; had[id] = r; if r[0] < 1.0: return false
	r[0] -= 1.0; return true
func _path(rest: String) -> String: return "/androidpublisher/v3/applications/%s/purchases/%s" % [PACKAGE, rest]


# ---- what Google says

func _checked(h: String, code: int, d: Dictionary) -> void:
	var w: Dictionary = waits[h]; var t := s.now()
	if code in [400, 404, 410]: _refuse(h, "unknown", t + SKIP); return        # made up, or for another game
	if code != 200: _refuse(h, "busy", 0.0); return
	var state: String = str(d.purchaseStateContext.get("purchaseState", "")) if d.get("purchaseStateContext") is Dictionary else ""; var product := ""; var spent := false
	for l: Variant in d.get("productLineItem") if d.get("productLineItem") is Array else []:
		if not l is Dictionary or str(l.get("productId", "")) != prefix + str(w.product): continue
		product = w.product; spent = l.get("productOfferDetails") is Dictionary and str(l.productOfferDetails.get("consumptionState")) == "CONSUMPTION_STATE_CONSUMED"
	if state == "PENDING": _refuse(h, "pending", t + 30.0); return        # nothing is given before it is paid
	if state != "PURCHASED" or product == "" or spent: _gone(h); _refuse(h, "unknown" if product == "" else "refunded", t + SKIP); return
	var new_ := not all.has(h); if new_: all[h] = {product = product, account = "", ids = [], moved = 0.0, at = t}
	all[h].merge({ok = true, checked = t, thanked = str(d.get("acknowledgementState")) == "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED", test = d.get("testPurchaseContext") is Dictionary}, true); _dirty()
	if all[h].thanked: _done(h); return
	_send("POST", _path("products/%s/tokens/%s:acknowledge" % [prefix + product, w.token]), "{}", func(code_: int, _d: Dictionary) -> void:
		if all.has(h): all[h].thanked = code_ >= 200 and code_ < 300; _dirty()
		_done(h))        # if it did not work the game does it
func _done(h: String) -> void:
	var w: Dictionary = waits[h]; waits.erase(h)
	for q: Array in w.who: _say(q[0], w.product, _link(h, q[1], s.now()) if all.has(h) else "unknown", all.has(h) and all[h].thanked)
	if all.has(h): _drop(h)
	save()
func _refuse(h: String, why: String, until: float) -> void:
	var w: Dictionary = waits[h]; waits.erase(h); if until > 0.0: no[h] = [until, why]
	for q: Array in w.who: _say(q[0], w.product, why)


# ---- whose it is

## A purchase belongs to one account and to at most three characters without one. "" if the player has it now, or why not.
func _link(h: String, id: String, t: float) -> String:
	var e: Dictionary = all[h]; var u := _account(id); if not e.ok: return "refunded"
	if not s.players.has(id): return "unknown"
	if u != "":
		if e.account == u: return ""
		if e.account != "" and t - float(e.moved) < MOVE: return "taken"
		var was: String = e.account; if was != "": _let("a:" + was, h)
		e.account = u; e.moved = t; _hold("a:" + u, h); if id in e.ids: e.ids.erase(id); _let("p:" + id, h)
		if was != "": _again("a:" + was)
		_dirty(); save(); _again("a:" + u); return ""
	if id in e.ids: return ""
	if e.ids.size() >= PLACES:
		if t - float(e.moved) < MOVE: return "taken"
		var out: String = e.ids.pop_front(); _let("p:" + out, h); e.moved = t; s.look_again(out)
	elif e.moved == 0.0: e.moved = t
	e.ids.append(id); _hold("p:" + id, h); _dirty(); save(); s.look_again(id); return ""
func _hold(who: String, h: String) -> void:
	if not held.has(who): held[who] = []
	if h not in held[who]: held[who].append(h)
func _let(who: String, h: String) -> void: if held.has(who): held[who].erase(h); if held[who].is_empty(): held.erase(who)
## What they wear is looked at again.
func _again(who: String) -> void:
	if who.begins_with("p:"): s.look_again(who.substr(2)); return
	for id: String in s.accounts.all.get(who.substr(2), {}).get("chars", []): if id != "": s.look_again(id)
## Given back, or cancelled: nobody shows it any more.
func _gone(h: String) -> void:
	if not all.has(h) or not all[h].ok: return
	all[h].ok = false; all[h].checked = s.now(); _dirty(); save(); if all[h].account != "": _again("a:" + all[h].account)
	for id: String in all[h].ids: _again("p:" + id)
## An account (or "") and characters have been deleted. A purchase that nobody has any more is forgotten: whoever bought it can hand it in again.
func forget(account: String, players_: Array) -> void:
	var some: Array = held.get("a:" + account, []).duplicate() if account != "" else []; for id: String in players_: some.append_array(held.get("p:" + id, []))
	for h: String in some:
		if not all.has(h): continue
		var e: Dictionary = all[h]; if account != "" and e.account == account: e.account = ""; _let("a:" + account, h)
		for id: String in players_: e.ids.erase(id); _let("p:" + id, h)
		_drop(h); _dirty()
	save()
## Nobody has this purchase any more. If it was given to a guild only the hash, the guild and the day stay, until the 30 days are over: or somebody could delete a character and give it away again.
func _drop(h: String) -> void:
	if all[h].account != "" or not all[h].ids.is_empty() or _until(all[h], "", s.now()) > 0.0: return
	all.erase(h); _dirty()


# ---- time

func poll(t: float) -> void:
	if not on(): return
	if call_: _step(t)
	elif not line.is_empty() and t >= hold: _begin(t)
	elif not checking and t - voided_at >= DAY: checking = true; _voided(maxf(voided_at - DAY, t - 29.0 * DAY), t, "")
	if t - saved_at > 60.0 or t < saved_at:
		saved_at = t; save(); for x: String in no.keys(): if t >= no[x][0]: no.erase(x)
		for x: String in had.keys(): if t - float(had[x][1]) > AT_ONCE * ONE_MORE: had.erase(x)
## Once a day: what was given back since the last time, with a day to spare. Google keeps this list for 30 days.
func _voided(from: float, t: float, page: String) -> void:
	var q := "?type=0&startTime=%d" % int(from * 1000.0) if page == "" else "?type=0&pageSelection.token=" + page.uri_encode()
	_send("GET", _path("voidedpurchases" + q), "", func(code: int, d: Dictionary) -> void:
		if code != 200: checking = false; voided_at = t - DAY + 3600.0; push_warning("The list of refunds could not be read: %d" % code); return        # in an hour again
		for v: Variant in d.get("voidedPurchases") if d.get("voidedPurchases") is Array else []: if v is Dictionary: _gone(str(v.get("purchaseToken", "")).sha256_text())
		var next := str(d.tokenPagination.get("nextPageToken", "")) if d.get("tokenPagination") is Dictionary else ""
		if next != "" and next != page: _voided(from, t, next); return
		checking = false; voided_at = t; _forget_old(t); _dirty(); save())


## What was given back is not needed for ever: if its token comes once more, Google is asked again.
func _forget_old(t: float) -> void:
	for h: String in all.keys():
		_drop(h); if not all.has(h): continue
		var e: Dictionary = all[h]; if e.ok or t - float(e.checked) < OLD: continue
		if e.account != "": _let("a:" + e.account, h)
		for id: String in e.ids: _let("p:" + id, h)
		all.erase(h)


# ---- on disk

func _dirty() -> void: dirty = true
func save() -> void: if dirty: dirty = not ClanServer._write(s.folder + "/purchases.json", {all = all, voided_at = voided_at})
func _take(d: Dictionary) -> void:
	voided_at = GuildState._n(d.get("voided_at"))
	for h: String in d.all:
		var e: Variant = d.all[h]; if not e is Dictionary or h.length() != 64: continue
		all[h] = {product = str(e.get("product", "")), ok = is_same(e.get("ok"), true), account = str(e.get("account", "")), ids = e.ids.filter(func(x: Variant) -> bool: return x is String) if e.get("ids") is Array else [], moved = GuildState._n(e.get("moved")), at = GuildState._n(e.get("at")), checked = GuildState._n(e.get("checked")), thanked = is_same(e.get("thanked"), true), test = is_same(e.get("test"), true)}
		if is_same(e.get("gift"), true): all[h].gift = true
		if GuildState._n(e.get("given")) > 0.0: all[h].given = GuildState._n(e.given); all[h].guild = str(e.get("guild", ""))
		if all[h].account != "": _hold("a:" + all[h].account, h)
		for id: String in all[h].ids: _hold("p:" + id, h)


# ---- the key

## From STORE_KEY, or from systemd: LoadCredential=store-key:/etc/... puts the file into a folder only this service can read.
static func key_file() -> String:
	var p := OS.get_environment("STORE_KEY"); var c := OS.get_environment("CREDENTIALS_DIRECTORY")
	return p if p != "" else c + "/store-key" if c != "" and FileAccess.file_exists(c + "/store-key") else ""
func _key() -> bool:
	var p := key_file(); if p == "": return false
	var full := ProjectSettings.globalize_path(p).simplify_path(); for f: String in [s.folder, "res://"]:
		if (full + "/").begins_with(ProjectSettings.globalize_path(f).simplify_path().trim_suffix("/") + "/"): push_error("The key for the shop must not be in %s. The shop stays off." % f); return false
	var d := _json(p); var k := CryptoKey.new(); var text := str(d.get("private_key", ""))
	if text == "" or str(d.get("client_email", "")) == "" or k.load_from_string(text) != OK: push_error("The key for the shop cannot be used. The shop stays off."); return false
	key = k; mail_ = str(d.client_email); key_id = str(d.get("private_key_id", "")); return true
static func _b64(b: PackedByteArray) -> String: return Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").replace("=", "")
func _jwt(t: float) -> String:
	var body := _b64(JSON.stringify({alg = "RS256", typ = "JWT", kid = key_id}).to_utf8_buffer()) + "." + _b64(JSON.stringify({iss = mail_, scope = SCOPE, aud = LOGIN, iat = int(t), exp = int(t) + 3600}).to_utf8_buffer())
	return body + "." + _b64(Crypto.new().sign(HashingContext.HASH_SHA256, body.sha256_buffer(), key))


# ---- one request after the other, a little in each frame: the guilds do not wait for Google

class Call:
	var http := HTTPClient.new(); var since := 0.0; var sent := false; var got := PackedByteArray(); var q := {}
func _send(method: String, path: String, body: String, done: Callable) -> void: line.append({method = method, path = path, body = body, done = done, tries = 0})
func _begin(t: float) -> void:
	var q: Dictionary; if pass_ == "" or t > pass_until: q = {method = "POST", login = true, body = "grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=" + _jwt(t), path = "/" + login.get_slice("://", 1).get_slice("/", 1), done = Callable()}
	else: q = line[0]
	var at := login if q.has("login") else google; var host := at.get_slice("://", 1).get_slice("/", 0); var safe := at.begins_with("https:")
	if not safe and not host.begins_with("127.0.0.1:"): push_error("Only over https"); hold = INF; return
	call_ = Call.new(); call_.q = q; call_.since = t; call_.http.read_chunk_size = 65536
	if call_.http.connect_to_host(host.get_slice(":", 0), int(host.get_slice(":", 1)) if host.contains(":") else -1, TLSOptions.client() if safe else null) != OK: _end(0, t)
func _step(t: float) -> void:
	var c := call_; if t - c.since > TIMEOUT or t < c.since - 1.0: _end(0, t); return
	c.http.poll(); match c.http.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING: return
		HTTPClient.STATUS_CONNECTED:
			if c.sent: _end(c.http.get_response_code() if c.http.has_response() else 0, t); return        # an answer without a body
			c.sent = true; var h := PackedStringArray(["Accept: application/json", "Content-Type: " + ("application/x-www-form-urlencoded" if c.q.has("login") else "application/json")]); if not c.q.has("login"): h.append("Authorization: Bearer " + pass_)
			if c.http.request(HTTPClient.METHOD_POST if c.q.method == "POST" else HTTPClient.METHOD_GET, c.q.path, h, c.q.body) != OK: _end(0, t)
		HTTPClient.STATUS_BODY:
			c.got.append_array(c.http.read_response_body_chunk()); if c.got.size() > MOST_ANSWER: _end(0, t)
			elif c.http.get_status() != HTTPClient.STATUS_BODY: _end(c.http.get_response_code(), t)
		HTTPClient.STATUS_DISCONNECTED when c.sent and c.http.has_response(): _end(c.http.get_response_code(), t)
		_: _end(0, t)
func _end(code: int, t: float) -> void:
	var c := call_; call_ = null; c.http.close(); var j := JSON.new(); var d: Dictionary = j.data if not c.got.is_empty() and j.parse(c.got.get_string_from_utf8()) == OK and j.data is Dictionary else {}
	if c.q.has("login"):
		if code == 200 and str(d.get("access_token", "")) != "": pass_ = str(d.access_token); pass_until = t + maxf(60.0, GuildState._n(d.get("expires_in"), 3600.0) - 300.0); return
		push_warning("Google does not let the shop in: %d" % code); _again_later(t); _first_failed(0); return
	if code == 401 and c.q.tries < TRIES: pass_ = ""; c.q.tries += 1; return        # the hour is over: log in and ask once more
	if code == 0 or code == 429 or code >= 500: _again_later(t); _first_failed(code); return
	if code == 403: push_warning("Google refuses the shop (403): the service account has not been given the rights for this app")
	fails = 0; line.pop_front(); c.q.done.call(code, d)
func _again_later(t: float) -> void: hold = t + minf(300.0, 2.0 * pow(2.0, fails)); fails = mini(fails + 1, 10)
## After a few tries whoever waits is told that it does not work now, and their game does what is urgent.
func _first_failed(code: int) -> void:
	line[0].tries += 1; if line[0].tries < TRIES: return
	var q: Dictionary = line.pop_front(); q.done.call(code, {})
