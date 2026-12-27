extends Store.Seller
## The way to Google Play: the official plugin godot-google-play-billing 3.3.0 (addons/GodotGooglePlayBilling), spoken to directly. Only loaded on a phone that has it, see Store.find().
## Nothing here decides what somebody owns: it only passes on what Google Play says.

const PAID := 1                            # purchase_state of the plugin. 2 is pending
const KIND := "inapp"
const CONNECTING := 1
const WHY := {1: "", 2: "offline", 12: "offline", -1: "offline", -3: "offline", 3: "no_play", -2: "no_play", 4: "not_sold", 7: "owned"}        # what the numbers of Google Play mean for the player

var play: Object; var ids := {}; var want := []; var option := {}        # option: which of the ways to buy a product has the price that is shown


func _init(plugin: Object = null) -> void: play = plugin if plugin else Engine.get_singleton("GodotGooglePlayBilling")
func start(who: String) -> void:
	play.initPlugin(); play.connect("connected", _query); play.connect("connect_error", func(_n: int, _text: String) -> void: away.emit())
	play.connect("query_product_details_response", _on_details); play.connect("query_purchases_response", _on_all); play.connect("on_purchase_updated", _on_news); play.connect("acknowledge_purchase_response", _on_thanked)
	play.setObfuscatedAccountId(who)
func ask(products: Array) -> void:
	want = products; if play.isReady(): _query()
	elif play.getConnectionState() != CONNECTING: play.startConnection()
func _query() -> void:
	for p: String in want: ids[_id(p)] = p
	play.queryProductDetails(PackedStringArray(want.map(_id)), KIND); play.queryPurchases(KIND, false)
func buy(product: String) -> void:
	var r: Dictionary = play.purchase(_id(product), option.get(product, ""), "", false); if int(r.get("response_code", 6)) != 0: _no(int(r.get("response_code", 6)))
func thank(token: String) -> void: play.acknowledgePurchase(token)
static func _id(product: String) -> String: return str(Store.info().prefix) + product
func _no(n: int) -> void: failed.emit(WHY.get(n, "failed"))


## The price of buying it for good, as Google writes it for this player's country. Not an offer with an end or a rent: the game has none.
func _on_details(d: Dictionary) -> void:
	if int(d.get("response_code", 6)) != 0 or not d.get("product_details") is Array: return        # the purchases may still be known. Store asks again
	var out := {}
	for p: Dictionary in d.product_details:
		var ways: Variant = p.get("one_time_purchase_offer_details_list"); if not ids.has(p.get("product_id")) or not ways is Array: continue
		for w: Dictionary in ways:
			if _text(w, "offer_id") != "" or w.get("rental_details") != null or _text(w, "formatted_price") == "": continue
			var name_: String = ids[p.product_id]; out[name_] = _text(w, "formatted_price"); option[name_] = _text(w, "purchase_option_id"); break
	prices.emit(out)
func _on_all(d: Dictionary) -> void:
	if int(d.get("response_code", 6)) != 0 or not d.get("purchases") is Array: away.emit(); return        # no answer is not the same as nothing bought
	purchases.emit(_list(d.purchases), true)
func _on_news(d: Dictionary) -> void:
	if int(d.get("response_code", 6)) != 0: _no(int(d.get("response_code", 6)))
	elif d.get("purchases") is Array: purchases.emit(_list(d.purchases), false)
func _on_thanked(d: Dictionary) -> void: if int(d.get("response_code", 6)) == 0: thanked.emit(_text(d, "token"))
func _list(all: Array) -> Array:
	var out := []; var before: String = Store.info().prefix
	for p: Dictionary in all: for id: String in p.get("product_ids", []): if id.begins_with(before): out.append({product = id.trim_prefix(before), token = _text(p, "purchase_token"), paid = int(p.get("purchase_state", 0)) == PAID, thanked = is_same(p.get("is_acknowledged"), true)})
	return out
## Java's null comes as null.
static func _text(d: Dictionary, key: String) -> String: return str(d[key]) if d.get(key) != null else ""
