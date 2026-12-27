extends SceneTree
## godot --headless --path . --script res://dev/test_store.gd     What was bought: paid, pending, cancelled, given back, offline, a damaged file, a new phone, and the adapter for Google Play against a stand-in for its plugin.
const FAKE := preload("res://dev/fake_seller.gd")
const COST := {"supporter": "$4.99", "cloaks": "$2.99", "coats": "$2.99", "lights": "$3.99", "pass_1": "$5.99", "banners": "$4.99"}
var bad := 0; var n := 0; var dir := "user://store_%d" % Time.get_ticks_usec(); var said := []; var news := 0
func ok(c: bool, what: String) -> void: n += 1; if not c: bad += 1; print("FAIL ", what)
## A device: its own file, and the account that is logged in there.
func device(name_: String, seller: Store.Seller) -> Store:
	Store.file = "%s/%s.json" % [dir, name_]; var s := Store.new(); Store.one = s; said = []; news = 0
	s.failed.connect(func(w: String) -> void: said.append(w)); s.changed.connect(func() -> void: news += 1); s.sell_with(seller); return s
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(dir); nobody(); buying(); pending(); harm(); two(); money(); late(); thanks(); hand(); google(); plain()
	for f in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir); print("RESULT %d checks, %d failed" % [n, bad]); quit()


func nobody() -> void:
	ok(Store.find() == null, "no seller on a PC"); var s := device("none", null); s.poll(); s.again(); s.buy("cloaks"); s.restore()
	ok(not s.open() and s.price("cloaks") == "" and s.state("cloaks") == "none" and not s.owns("cloaks"), "without a seller there is no shop"); ok(not FileAccess.file_exists(Store.file), "and no file")
	Store.one = null; ok(Store.shop() == Store.shop() and not Store.shop().open(), "one for the device")
func buying() -> void:
	var f := FAKE.new({}, COST); var s := device("a", f); ok(not s.open(), "closed before the first answer"); s.poll(); ok(s.open() and s.price("cloaks") == "$2.99" and s.state("cloaks") == "buy", "open with prices"); ok(s.price("banners") == "$4.99" and s.state("banners") == "buy", "the banner set too")
	ok(s.price("nothing") == "" and s.state("nothing") == "none" and f.who.length() == 32, "unknown products"); s.buy("nothing"); ok(f.bought.is_empty(), "cannot be bought")
	f.way = "cancel"; s.buy("cloaks"); ok(s.state("cloaks") == "buy" and said.is_empty(), "changed their mind: not a word"); f.way = "failed"; s.buy("cloaks"); ok(said.size() == 1 and said[0].contains("did not work"), "a failure in words: %s" % [said])
	f.way = "paid"; s.buy("cloaks"); ok(s.owns("cloaks") and s.state("cloaks") == "owned" and not s.owns("coats") and news == 2, "bought: %d" % news); s.buy("cloaks"); ok(f.bought.size() == 3, "not twice")
	var who := f.who; var text := FileAccess.get_file_as_string(Store.file); ok(not text.contains("tok-"), "no token on the disk")
	var g := FAKE.new(f.account, COST); g.online = false; s = device("a", g); s.poll(); ok(s.owns("cloaks") and s.open() and s.state("coats") == "none" and g.who == who, "offline it stays, with the same number"); s.restore(); ok(said.size() == 1 and said[0].contains("cannot be reached"), "restore says why: %s" % [said])
	g.online = true; f.account.erase("cloaks"); s.skew += 30.0; s.poll(); ok(not s.owns("cloaks") and s.state("cloaks") == "buy", "given back: gone"); s = device("a", null); ok(not s.owns("cloaks") and not s.open(), "also after a restart")
	g = FAKE.new({}, COST); s = device("a2", g); s.poll(); g.account["coats"] = {token = "tok-x", paid = true, thanked = true}; s.buy("coats"); ok(not s.owns("coats") and said.is_empty(), "owned already, bought elsewhere"); s.skew += 1.0; s.poll(); ok(s.owns("coats"), "is found by asking again")
func pending() -> void:
	var f := FAKE.new({}, COST); var s := device("p", f); s.poll(); f.way = "pending"; s.buy("lights"); ok(s.state("lights") == "pending" and not s.owns("lights"), "pending gives nothing"); s.skew += 100.0; s.poll(); ok(f.thanks.is_empty(), "and is not confirmed to the store"); ok(s.to_hand("me").is_empty(), "nor handed in")
	s.buy("lights"); ok(f.bought.size() == 1, "not bought twice while it waits"); f.account.lights.paid = true; s.again(); s.skew += 1.0; s.poll(); ok(s.owns("lights"), "paid later")
	f.way = "pending"; s.buy("coats"); ok(s.state("coats") == "pending", "another one"); f.account.erase("coats"); s.again(); s.skew += 1.0; s.poll(); ok(s.state("coats") == "buy" and s.owns("lights"), "cancelled: can be bought again")
	f.way = "pending"; s.skew += 5.0; s.buy("pass_1"); f.account.pass_1.paid = true; f.purchases.emit([f.one("pass_1")], false); ok(s.state("pass_1") == "owned" and s.owns("lights"), "paid while the game runs, and the rest stays")
func harm() -> void:
	var f := FAKE.new({"supporter": {token = "tok-s", paid = true, thanked = true}}, COST); var s := device("h", f); s.poll(); ok(s.owns("supporter"), "owned")
	for text: String in ["", "{", "[]", "null", "{\"own\":[1]}", "{\"own\":{\"supporter\":\"yes\"}}", "{\"own\":{\"supporter\":1", "\u0001\u0002"]:
		var w := FileAccess.open(Store.file, FileAccess.WRITE); w.store_string(text); w.close(); s = device("h", null); ok(not s.owns("supporter") and not s.open(), "damaged gives nothing: %s" % text)
	s = device("h", f); s.poll(); ok(s.owns("supporter"), "and the seller brings it back"); s = device("h", null); ok(s.owns("supporter"), "for good"); ok(not FileAccess.file_exists(Store.file + ".tmp"), "nothing is left behind")
func two() -> void:
	var account := {}; var f := FAKE.new(account, COST); var s := device("one", f); s.poll(); s.buy("cloaks"); ok(s.owns("cloaks"), "on the first phone"); ok(Store.shop() == s and Store.shop().owns("cloaks"), "every character on it has the same shop")
	var g := FAKE.new(account, COST); var t := device("two", g); ok(not t.owns("cloaks"), "a new phone knows nothing"); t.poll(); ok(t.owns("cloaks") and g.bought.is_empty() and f.who != g.who, "and gets everything back from the seller"); news = 0; t.restore(); ok(news == 1 and said.is_empty(), "restore says that it has looked")
func money() -> void:
	var s := device("m", FAKE.new({}, {"cloaks": "3,29 €", "coats": "₹ 249.00", "lights": "￥600"})); s.poll(); ok(s.price("cloaks") == "3,29 €" and s.price("coats") == "₹ 249.00" and s.price("lights") == "￥600", "prices as the store writes them"); ok(s.state("supporter") == "none", "not sold in this country")
	s = device("m2", FAKE.new({}, {})); s.poll(); ok(not s.open(), "no products set up yet: no shop")
func late() -> void:
	var f := FAKE.new({}, COST); f.silent = true; var s := device("l", f); s.poll(); s.poll(); ok(f.asked == 1 and not s.open(), "asked once, no answer, no shop"); s.skew += 21.0; s.poll(); ok(f.asked == 1, "it waits a little"); s.skew += 6.0; s.poll(); ok(f.asked == 2, "then asks again: %d" % f.asked)
	for i in 400: s.skew += 10.0; s.poll()
	ok(f.asked < 15, "and more and more rarely: %d" % f.asked); f.silent = false; f.late = true; s.again(); s.skew += 700.0; s.poll(); s.skew += 700.0; s.poll(); ok(not s.open(), "still nothing"); f.deliver(); ok(s.open(), "a late answer counts")
	s.buy("cloaks"); s.buy("cloaks"); ok(f.bought.size() == 1 and said.size() == 1, "a second click while it works: %s" % [said]); ok(not s.owns("cloaks"), "nothing before the answer"); f.deliver(); ok(s.owns("cloaks"), "then it is there")
func thanks() -> void:
	var f := FAKE.new({}, COST); var s := device("t", f); s.poll(); s.buy("cloaks"); s.poll(); ok(f.thanks.is_empty(), "our server gets a moment first"); s.skew += 21.0; s.poll(); ok(f.thanks.size() == 1 and f.account.cloaks.thanked, "then the game confirms it"); s.skew += 100.0; s.poll(); ok(f.thanks.size() == 1, "once")
	s.skew += 5.0; s.buy("coats"); s.heard({product = "coats", ok = true, thanked = true}, "me"); s.skew += 100.0; s.poll(); ok(f.thanks.size() == 1, "not if the server has done it"); s.buy("lights"); s.heard({product = "lights", ok = false, why = "busy"}, "me"); s.poll(); ok(f.thanks.size() == 2, "at once if the server cannot")
	f.account.coats.thanked = true; f.account.lights.thanked = false; s = device("t", FAKE.new(f.account, COST)); var g: FAKE = s.seller; s.poll(); g.online = false; for i in 5: s.skew += 21.0; s.poll()
	ok(g.thanks.size() == 5, "again and again until it works: %d" % g.thanks.size()); g.online = true; s.skew += 21.0; s.poll(); s.skew += 21.0; s.poll(); ok(g.thanks.size() == 6 and f.account.lights.thanked, "until it works")
func hand() -> void:
	var f := FAKE.new({}, COST); var s := device("s", f); s.poll(); s.buy("cloaks"); var a := s.to_hand("me"); ok(a.size() == 1 and a[0].t == "store" and a[0].product == "cloaks" and a[0].token == f.account.cloaks.token, "handed in: %s" % [a]); ok(s.to_hand("me").is_empty(), "once"); ok(s.to_hand("other").size() == 1, "and once for another character")
	s.skew += 61.0; ok(s.to_hand("me").size() == 1, "again without an answer"); var was := s.serial; s.heard({product = "cloaks", ok = true, thanked = true}, "me"); ok(s.serial > was, "the guild is told anew"); s.skew += 9999.0; ok(s.to_hand("me").is_empty(), "then no more")
	s.heard({product = "cloaks", ok = false, why = "busy"}, "other"); ok(s.to_hand("other").is_empty(), "busy: later"); s.skew += 301.0; ok(s.to_hand("other").size() == 1, "five minutes later"); s.heard({product = "cloaks", ok = false, why = "taken"}, "other"); s.skew += 9999.0; ok(s.to_hand("other").is_empty() and s.owns("cloaks"), "a no is a no, and here it stays owned"); s.heard({}, "me")


## The plugin as its source shows it: names, arguments, dictionaries.
class Plugin extends RefCounted:
	@warning_ignore_start("unused_signal")
	signal connected; signal disconnected; signal connect_error(n: int, text: String); signal query_product_details_response(d: Dictionary); signal query_purchases_response(d: Dictionary); signal on_purchase_updated(d: Dictionary); signal acknowledge_purchase_response(d: Dictionary)
	@warning_ignore_restore("unused_signal")
	var ready := false; var calls := []; var account := ""; var state := 0; var answer := 0
	func initPlugin() -> void: calls.append("init")
	func startConnection() -> void: calls.append("connect"); state = 1
	func isReady() -> bool: return ready
	func getConnectionState() -> int: return state
	func setObfuscatedAccountId(id: String) -> void: account = id
	func queryProductDetails(ids: PackedStringArray, kind: String) -> void: calls.append(["details", ids, kind])
	func queryPurchases(kind: String, suspended: bool) -> void: calls.append(["purchases", kind, suspended])
	func purchase(id: String, option: String, offer: String, personal: bool) -> Dictionary: calls.append(["buy", id, option, offer, personal]); return {response_code = answer, debug_message = ""}
	func acknowledgePurchase(token: String) -> void: calls.append(["thank", token])
func bought(id: String, state: int, thanked := false) -> Dictionary: return {order_id = null, purchase_token = "T." + id, package_name = "x", purchase_state = state, purchase_time = 1, original_json = "{}", is_acknowledged = thanked, is_auto_renewing = false, is_suspended = false, quantity = 1, signature = "", product_ids = PackedStringArray([id])}
func google() -> void:
	var p := Plugin.new(); var s := device("g", load("res://play/store_google.gd").new(p)); ok(p.calls == ["init"] and p.account.length() == 32 and p.account.is_valid_hex_number(), "a random number for Google: %s" % p.account); s.poll(); ok(p.calls[-1] == "connect", "it connects"); s.poll(); ok(p.calls.size() == 2, "once")
	p.ready = true; p.state = 2; p.connected.emit(); ok(p.calls[2][0] == "details" and Array(p.calls[2][1]) == ["guildmoor_supporter", "guildmoor_cloaks", "guildmoor_coats", "guildmoor_lights", "guildmoor_banners", "guildmoor_pass_1"] and p.calls[2][2] == "inapp" and p.calls[3] == ["purchases", "inapp", false], "asks for prices and purchases: %s" % [p.calls])
	var sale := {formatted_price = "€0.99", purchase_option_id = "buy", offer_id = "sale", rental_details = null}; var rent := {formatted_price = "€0.10", purchase_option_id = "rent", offer_id = null, rental_details = {}}; var real := {formatted_price = "€2.99", purchase_option_id = "buy", offer_id = null, rental_details = null}
	p.query_product_details_response.emit({response_code = 0, product_details = [{product_id = "guildmoor_cloaks", one_time_purchase_offer_details_list = [sale, rent, real]}, {product_id = "guildmoor_coats", one_time_purchase_offer_details_list = null}, {product_id = "other", one_time_purchase_offer_details_list = [real]}], unfetched_products = []})
	ok(s.price("cloaks") == "€2.99" and s.price("coats") == "" and s.open(), "the real price"); p.query_purchases_response.emit({response_code = 0, purchases = [bought("guildmoor_lights", 1), bought("guildmoor_pass_1", 2), bought("strange", 1), bought("guildmoor_supporter", 0)]})
	ok(s.owns("lights") and s.state("pass_1") == "pending" and not s.owns("pass_1") and not s.owns("supporter"), "paid, pending, unknown"); s.buy("cloaks"); ok(p.calls[-1] == ["buy", "guildmoor_cloaks", "buy", "", false], "bought with the price shown: %s" % [p.calls[-1]])
	p.on_purchase_updated.emit({response_code = 1}); ok(said.is_empty() and not s.owns("cloaks"), "cancelled"); p.on_purchase_updated.emit({response_code = 0, purchases = [bought("guildmoor_cloaks", 1)]}); ok(s.owns("cloaks") and s.owns("lights"), "bought")
	s.skew += 21.0; s.poll(); ok(p.calls.slice(-2) == [["thank", "T.guildmoor_lights"], ["thank", "T.guildmoor_cloaks"]], "confirmed, but not the pending one: %s" % [p.calls.slice(-2)]); p.acknowledge_purchase_response.emit({response_code = 0, token = "T.guildmoor_cloaks"}); p.acknowledge_purchase_response.emit({response_code = 6, token = "T.guildmoor_lights"}); s.skew += 21.0; s.poll(); ok(p.calls.count(["thank", "T.guildmoor_lights"]) == 2 and p.calls.count(["thank", "T.guildmoor_cloaks"]) == 1, "only what has not worked again")
	s.again(); s.skew += 1.0; s.poll(); p.query_purchases_response.emit({response_code = 12}); ok(s.owns("lights") and s.owns("cloaks"), "an error takes nothing away"); s.skew += 700.0; s.poll(); p.query_purchases_response.emit({response_code = 0, purchases = []}); ok(not s.owns("lights") and not s.owns("cloaks") and s.state("pass_1") == "none", "an empty list does")
	s.skew += 5.0; p.answer = 3; s.buy("cloaks"); ok(said.size() == 1 and said[0].contains("do not work"), "no billing: %s" % [said]); p = Plugin.new(); s = device("g2", load("res://play/store_google.gd").new(p)); s.poll(); p.state = 0; p.connect_error.emit(3, "no"); ok(not s.open(), "no connection, no shop"); s.skew += 6.0; s.poll(); ok(p.calls.count("connect") == 2, "it tries again")


func plain() -> void:
	var ids := {}; for p: Dictionary in Store.products(): ids[p.id] = true; ok(p.name != "" and p.text != "" and p.has("on"), "words for " + p.id)
	ok(ids.keys() == ["supporter", "cloaks", "coats", "lights", "banners", "pass_1"], "the products"); var all := FileAccess.get_file_as_string("res://play/store.json"); var r := RegEx.create_from_string("[$€£]|\\d[.,]\\d\\d"); ok(r.search(all) == null, "no price is written down"); ok(not FileAccess.get_file_as_string("res://export_presets.cfg").contains("exclude_filter=\"\""), "exports leave dev/ out")
