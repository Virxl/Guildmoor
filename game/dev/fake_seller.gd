extends Store.Seller
## A stand-in for Google Play in the tests: what the account owns is in `account`, which several devices can share. Never in a release: exports leave dev/ out.

var account := {}                          # product: {token, paid, thanked}
var cost := {}                             # product: price, as the store would write it
var online := true; var silent := false; var late := false        # silent: never answers. late: only when deliver() is called
var way := "paid"                          # what buying does: "paid", "pending", "cancel" or a word from "why"
var asked := 0; var bought := []; var thanks := []; var who := ""; var waiting: Array[Callable] = []; var n := 0


func _init(account_ := {}, cost_ := {}) -> void: account = account_; cost = cost_
func start(who_: String) -> void: who = who_
func ask(products: Array) -> void:
	asked += 1; _soon(func() -> void:
		if not online: away.emit(); return
		var out := {}; for p: String in products: if cost.has(p): out[p] = cost[p]
		prices.emit(out); purchases.emit(all(), true))
func buy(product: String) -> void:
	bought.append(product); _soon(func() -> void:
		if not online: failed.emit("offline"); return
		if account.has(product): failed.emit("owned"); return
		if way == "cancel": failed.emit(""); return
		if way not in ["paid", "pending"]: failed.emit(way); return
		n += 1; account[product] = {token = "tok-%s-%d-%d" % [product, n, get_instance_id()], paid = way == "paid", thanked = false}; purchases.emit([one(product)], false))
func thank(token: String) -> void:
	thanks.append(token); _soon(func() -> void: for p: String in account: if account[p].token == token and online: assert(account[p].paid); account[p].thanked = true; thanked.emit(token))
func one(p: String) -> Dictionary: return {product = p, token = account[p].token, paid = account[p].paid, thanked = account[p].thanked}
func all() -> Array: return account.keys().map(one)
func deliver() -> void: var w := waiting.duplicate(); waiting.clear(); for f: Callable in w: f.call()
func _soon(f: Callable) -> void:
	if silent: return
	if late: waiting.append(f)
	else: f.call()
