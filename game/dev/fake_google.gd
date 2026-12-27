extends RefCounted
## A stand-in for Google on 127.0.0.1, for dev/test_server_store.gd: the login of a service account, one purchase, "it has arrived", and the list of refunds. It checks the signature and the paths. Nothing here ever leaves this PC.

var tcp := TCPServer.new(); var port := 0; var peers := []; var key: CryptoKey; var asked := []
var bought := {}                           # token: {product, state, thanked, test, spent}
var voided := []; var page := 100          # tokens, and how many on a page of the list
var down := false; var hang := false; var code := 0; var no_thanks := false; var pass_ := "pass-1"; var trickle := false; var bad := []


func start(public: CryptoKey) -> void:
	key = public; port = 18300 + randi() % 600; while tcp.listen(port, "127.0.0.1") != OK: port += 1
func count(part: String) -> int: return asked.filter(func(x: String) -> bool: return x.contains(part)).size()
func poll() -> void:
	while tcp.is_connection_available():
		var p := tcp.take_connection(); if down: p.disconnect_from_host()
		else: peers.append({p = p, got = "", out = PackedByteArray()})
	for x: Dictionary in peers.duplicate():
		x.p.poll(); if x.p.get_status() != StreamPeerTCP.STATUS_CONNECTED: peers.erase(x); continue
		if not x.out.is_empty():
			var many: int = mini(7, x.out.size()) if trickle else x.out.size(); x.p.put_data(x.out.slice(0, many)); x.out = x.out.slice(many); if x.out.is_empty(): x.p.disconnect_from_host(); peers.erase(x)
			continue
		if x.p.get_available_bytes() > 0: x.got += x.p.get_utf8_string(x.p.get_available_bytes())
		var head: String = x.got.get_slice("\r\n\r\n", 0); if head == x.got: continue
		var body: String = x.got.substr(head.length() + 4); var want := 0; for l in head.split("\r\n"): if l.to_lower().begins_with("content-length:"): want = int(l.get_slice(":", 1))
		if body.length() < want or hang: continue
		var a := answer(head.get_slice(" ", 0), head.get_slice(" ", 1), head, body); var text := JSON.stringify(a[1]) if a[1] != null else ""
		x.out = ("HTTP/1.1 %d X\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [a[0], text.length(), text]).to_utf8_buffer()


func answer(method: String, path: String, head: String, body: String) -> Array:
	asked.append(method + " " + path); if path == "/token": return _login(method, body)
	if code: return [code, {error = {status = "X"}}]
	if not head.contains("Authorization: Bearer " + pass_ + "\r\n") and not head.ends_with("Authorization: Bearer " + pass_): return [401, {}]
	var before := "/androidpublisher/v3/applications/com.pixelperfections.guildmoor/purchases/"; if not path.begins_with(before): bad.append(path); return [404, {}]
	path = path.trim_prefix(before)
	if method == "GET" and path.begins_with("productsv2/tokens/"):
		var b: Dictionary = bought.get(path.trim_prefix("productsv2/tokens/"), {}); if b.is_empty(): return [404, {error = {code = 404}}]
		var d := {kind = "x", orderId = "GPA.1", purchaseStateContext = {purchaseState = b.state}, acknowledgementState = "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED" if b.get("thanked") else "ACKNOWLEDGEMENT_STATE_PENDING", productLineItem = [{productId = "guildmoor_" + b.product, productOfferDetails = {quantity = 1, consumptionState = "CONSUMPTION_STATE_CONSUMED" if b.get("spent") else "CONSUMPTION_STATE_YET_TO_BE_CONSUMED"}}]}
		if b.get("test"): d.testPurchaseContext = {fopType = "TEST"}
		return [200, d]
	if method == "POST" and path.ends_with(":acknowledge"):
		var token := path.get_slice("/tokens/", 1).trim_suffix(":acknowledge"); if no_thanks: return [403, {}]
		if not bought.has(token) or bought[token].state != "PURCHASED" or not path.begins_with("products/guildmoor_%s/" % bought[token].product): bad.append(path); return [400, {}]
		bought[token].thanked = true; return [204, null]
	if method == "GET" and path.begins_with("voidedpurchases?"):
		var from := int(path.get_slice("pageSelection.token=p", 1)) if path.contains("pageSelection.token") else 0; var d := {voidedPurchases = voided.slice(from, from + page).map(func(x: String) -> Dictionary: return {purchaseToken = x, voidedReason = 0})}
		if from + page < voided.size(): d.tokenPagination = {nextPageToken = "p%d" % (from + page)}
		return [200, d]
	bad.append(path); return [404, {}]
func _login(method: String, body: String) -> Array:
	var jwt := body.get_slice("&assertion=", 1); var parts := jwt.split("."); if method != "POST" or not body.begins_with("grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&") or parts.size() != 3: return [400, {}]
	var claims: Dictionary = JSON.parse_string(_plain(parts[1]).get_string_from_utf8()); var h: Dictionary = JSON.parse_string(_plain(parts[0]).get_string_from_utf8())
	if h.alg != "RS256" or claims.aud != "https://oauth2.googleapis.com/token" or claims.scope != "https://www.googleapis.com/auth/androidpublisher" or claims.exp - claims.iat != 3600 or not claims.iss.contains("@"): return [400, {}]
	if not Crypto.new().verify(HashingContext.HASH_SHA256, (parts[0] + "." + parts[1]).sha256_buffer(), _plain(parts[2]), key): return [401, {}]
	return [200, {access_token = pass_, expires_in = 3599, token_type = "Bearer"}]
static func _plain(x: String) -> PackedByteArray:
	x = x.replace("-", "+").replace("_", "/"); while x.length() % 4: x += "="
	return Marshalls.base64_to_raw(x)
