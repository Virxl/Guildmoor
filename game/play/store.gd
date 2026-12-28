class_name Store extends RefCounted
## What was bought in the shop. One for this device, not for one character: every character on it has what the account in Google Play owns.
## The seller (Google Play, or a stand-in in the tests) says what is owned and what things cost. Without a seller, or before its first answer, there is no shop: open() is false.
## What is owned is kept in a small file beside the saves, so it also works offline. If that file is damaged nothing is owned until the seller has been asked again.

signal changed
signal failed(why: String)                 # words, ready to be shown

const AGAIN := 5.0                         # seconds until the seller is asked again if there was no answer. Twice as long each time
const LONGEST := 600.0
const ANSWER := 20.0                       # so long an answer may take
const THANK := 20.0                        # so long our server has time to confirm a purchase to the store. Then the game does it: without that the money goes back after three days
const HAND := 60.0                         # so long our server has to answer before it gets a purchase once more
const PLACE := 30.0 * 86400.0             # the banner set goes to one guild, and to another one after so long
const KEPT := 1                            # version of the file

static var one: Store
static var file := "user://store.json"
static var data: Dictionary = {}

## Whoever sells: this class sells nothing. All of it answers later, with the signals.
class Seller extends RefCounted:
	@warning_ignore_start("unused_signal")
	signal prices(list: Dictionary)        # product: its price, exactly as the store writes it. What is not in the list cannot be bought here
	signal purchases(list: Array, all: bool)        # {product, token, paid, thanked}. paid is false while the payment is still on its way. all: this is everything the account owns, so what is not in it is gone
	signal thanked(token: String)
	signal away                            # it could not be asked
	signal failed(why: String)             # buying did not work: a word from "why" in store.json, "" if the player has changed their mind
	@warning_ignore_restore("unused_signal")
	## who: a random number of this device that says nothing about the player.
	func start(_who: String) -> void: pass
	## Prices for these products, and all purchases.
	func ask(_products: Array) -> void: pass
	func buy(_product: String) -> void: pass
	## Tells the store that the purchase has arrived. Never for one that is not paid.
	func thank(_token: String) -> void: pass
	func poll() -> void: pass

var seller: Seller; var serial := 0        # serial goes up when anything changes, also when our server has confirmed something
var _own := {}; var _wait := {}; var _price := {}        # product: when it was first seen here / true / the text of its price
var _who := ""; var _bought: Array = []    # the purchases of this start of the game: {product, token, thanked, since, told = {player: ""}, asked = {player: when}}. Tokens are never written to the disk
var _read_ := false; var _next := 0.0; var _tries := 0; var _asked := -1.0; var _buying := -99.0; var _said := false; var _loud := false
var _given := {}; var _again := {}         # the last guild on this PC that got the banner set: {at, guild}. And player: from when our server lets them give it to one more guild
var skew := 0.0                            # for the tests


static func shop() -> Store:
	if one == null: one = Store.new(); one.sell_with(find())
	return one
## Google Play is only there in the version from Google Play: the others have neither the feature nor the plugin.
static func find() -> Seller:
	return load("res://play/store_google.gd").new() if OS.get_name() == "Android" and OS.has_feature("play") and Engine.has_singleton("GodotGooglePlayBilling") else null
static func info() -> Dictionary:
	if data.is_empty(): data = JSON.parse_string(FileAccess.get_file_as_string("res://play/store.json"))
	return data
static func products() -> Array: return info().products
static func word(key: String) -> String: return str(info().words.get(key, ""))
## {id, on, name, text}, or {} if there is no such product.
static func product(id: String) -> Dictionary:
	for p: Dictionary in products(): if p.id == id: return p
	return {}

func sell_with(s: Seller) -> void:
	seller = s; _load(); if s == null: return
	if _who == "": _who = Crypto.new().generate_random_bytes(16).hex_encode(); _save()
	s.prices.connect(_on_prices); s.purchases.connect(_on_purchases); s.thanked.connect(_on_thanked); s.failed.connect(_on_failed); s.away.connect(func() -> void: if _asked >= 0.0: _late()); s.start(_who); _next = 0.0


# ---- for the pages

## What the account that is logged in has as a gift, see server/accounts.gd.
static func gifts() -> Array: return Account.one.gifts if Account.one else []
func open() -> bool: _load(); return not _own.is_empty() or not gifts().is_empty() or (seller != null and not _price.is_empty())
func owns(product_: String) -> bool: _load(); return _own.has(product_) or product_ in gifts()
## "" if it is not for sale here, or nobody knows the price yet.
func price(product_: String) -> String: return str(_price.get(product_, "")) if seller and product(product_).get("on") == true else ""
func state(product_: String) -> String: return "owned" if owns(product_) else "pending" if _wait.has(product_) else "buy" if price(product_) != "" else "none"
func buy(product_: String) -> void:
	if state(product_) != "buy": return
	if _t() - _buying < 3.0: failed.emit(_why("wait")); return        # two clicks on one button
	_buying = _t(); seller.buy(product_)
func restore() -> void:
	if seller == null: changed.emit(); return
	_loud = true; _said = true; _tries = 0; _ask()


# ---- the banner set belongs to a guild. Whoever bought it gives it to the one they are in, and the guild keeps it for good

## What the page says about it: "give" (now), "wait" (until when), "theirs" (the guild has it), "no_guild", "offline", "checking" (our server has not seen the purchase yet), or "none": not bought, or a server from before it.
## The server decides for its guilds, this device for one that is only here.
func gift(link: GuildLink, now: float) -> Array:
	if not owns("banners"): return ["none", 0.0]
	if not link.has(): return ["no_guild", 0.0]
	if link.guild.get("banner_set") == true: return ["theirs", 0.0]
	if not link.can("banner_set"): return ["none", 0.0]
	var until := gift_from(link.guild.id, now)
	if link.get("remote") == true:
		if not link.online(): return ["offline", 0.0]
		if not _again.has(link.me): return ["checking", 0.0]
		until = float(_again[link.me])
	return ["wait", until] if until > now else ["give", 0.0]
## From when a guild on this PC can have it, 0 for now. Kept for the device: another character or another guild changes nothing about it.
func gift_from(guild: String, now: float) -> float:
	_load(); if _given.is_empty() or _given.guild == guild: return 0.0
	var until := minf(float(_given.at), now) + PLACE; return until if until > now else 0.0
func gave(guild: String, now: float) -> void: _given = {at = now, guild = guild}; _save(); _change()


# ---- the seller. main.gd calls poll() every frame, and again() when the game comes back to the front

func poll() -> void:
	if seller == null: return
	seller.poll(); var t := _t()
	if _asked >= 0.0 and t - _asked > ANSWER: _late()
	elif _asked < 0.0 and t >= _next: _ask()
	for b: Dictionary in _bought: if not b.thanked and t - float(b.since) >= THANK: b.since = t; seller.thank(b.token)
## Something may have been bought, paid or given back in the meantime.
func again() -> void: if seller and _asked < 0.0: _tries = 0; _next = minf(_next, _t() + 0.5)
func _t() -> float: return Time.get_ticks_msec() / 1000.0 + skew
func _ask() -> void: _asked = _t(); _next = INF; seller.ask(products().filter(func(p: Dictionary) -> bool: return p.on).map(func(p: Dictionary) -> String: return p.id))
func _later() -> void: _next = _t() + minf(LONGEST, AGAIN * pow(2.0, _tries)); _tries = mini(_tries + 1, 10)
## No answer: try again later. What is owned stays owned.
func _late() -> void:
	_asked = -1.0; _later()
	if _loud: _loud = false; _said = false; failed.emit(_why("offline"))
static func _why(w: String) -> String: return str(info().why.get(w, info().why.failed))
func _change() -> void: serial += 1; changed.emit()

func _on_prices(list: Dictionary) -> void:
	var was := _price; _price = {}; for p: String in list: if str(list[p]) != "": _price[p] = str(list[p])
	if not _price.is_empty() and _asked < 0.0: _tries = 0; _next = INF
	if _price != was: _change()
func _on_purchases(list: Array, all: bool) -> void:
	var own := {} if all else _own.duplicate(); var wait := {} if all else _wait.duplicate(); var had := {}; for b: Dictionary in _bought: had[b.token] = b
	if all: _bought = []; _asked = -1.0; _loud = false
	if all and _price.is_empty(): _later()
	elif all: _tries = 0; _next = INF
	for e: Dictionary in list:
		var p := str(e.product); if p == "" or str(e.token) == "": continue
		if not e.paid:
			if not own.has(p): wait[p] = true
			continue
		own[p] = _own.get(p, Time.get_unix_time_from_system()); wait.erase(p)
		var b: Dictionary = had.get(e.token, {product = p, token = str(e.token), thanked = false, since = _t(), told = {}, asked = {}}); b.thanked = b.thanked or e.thanked; if not _bought.has(b): _bought.append(b)
	var new_: bool = own != _own; if not new_ and wait == _wait and not _said: return
	_said = false; _own = own; _wait = wait; if new_: _save()
	_change()
func _on_thanked(token: String) -> void: for b: Dictionary in _bought: if b.token == token: b.thanked = true
func _on_failed(why: String) -> void:
	_buying = -99.0; if why == "owned": again(); return        # bought on another device, or a moment ago
	if why != "": failed.emit(_why(why))


# ---- our server. guild/online_guild.gd sends what to_hand() gives, and passes on the answers. Others only see what the server has checked

## The messages for this player's connection that are due now. Each purchase goes there once for each character, and again if there was no answer.
func to_hand(player: String) -> Array:
	var t := _t(); var out := []
	for b: Dictionary in _bought: if not b.told.has(player) and t >= float(b.asked.get(player, 0.0)): b.asked[player] = t + HAND; out.append({t = "store", product = b.product, token = b.token})
	return out
func heard(d: Dictionary, player: String) -> void:
	if d.get("again") is float or d.get("again") is int: if _again.get(player) != float(d.again): _again[player] = float(d.again); _change()
	if is_same(d.get("gift"), true): return        # nothing this device has bought
	for b: Dictionary in _bought:
		if b.product != str(d.get("product", "")): continue
		if is_same(d.get("thanked"), true): b.thanked = true
		if not b.thanked and str(d.get("why", "")) in ["busy", "too_fast", "off", "taken"]: b.since = -INF        # it will not be the server
		if str(d.get("why", "")) in ["busy", "too_fast"]: b.asked[player] = _t() + 5.0 * HAND
		elif not b.told.has(player): b.told[player] = str(d.get("why", "")); if is_same(d.get("ok"), true): _change()


# ---- the file

func _load() -> void:
	if _read_: return
	_read_ = true; if not FileAccess.file_exists(file): return
	var j := JSON.new(); if j.parse(FileAccess.get_file_as_string(file)) != OK or not j.data is Dictionary or not j.data.get("own") is Dictionary: return
	for p: Variant in j.data.own: if p is String and (j.data.own[p] is float or j.data.own[p] is int): _own[p] = j.data.own[p]
	if j.data.get("given") is Dictionary and j.data.given.get("guild") is String and (j.data.given.get("at") is float or j.data.given.get("at") is int): _given = {at = float(j.data.given.at), guild = j.data.given.guild}
	if j.data.get("who") is String and j.data.who.length() == 32 and j.data.who.is_valid_hex_number(): _who = j.data.who
## Beside the old one first: half a file never takes its place.
func _save() -> bool:
	var text := JSON.stringify({v = KEPT, own = _own, who = _who, given = _given}, "", true, true); var f := FileAccess.open(file + ".tmp", FileAccess.WRITE); if f == null: push_warning("Could not keep what was bought"); return false
	f.store_string(text); f.close(); return FileAccess.get_file_as_string(file + ".tmp") == text and DirAccess.rename_absolute(file + ".tmp", file) == OK
