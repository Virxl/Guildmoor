extends Node
## Pictures of all looks: what=plain,trims,colours,pets,deck0..deck4,chest,frames,yard (from=10: the trims from there on)  (user://looks_*.png). bits=127: the decorations for deck
## The real game: what=game show=town,town.night,look.cloak,look.cloak.trim_moon,store,store..400,raid,company,settings own=1 wear=trim_moon,town_lanterns [role=2 tag=_P] with --phone --window --dpi (user://game_*.png). own: 0 nothing bought, 1 all, 2 without a shop
var what := "plain"
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("what="): what = a.substr(5)
	for w in what.split(","):
		if w == "plain": await _plain()
		elif w == "trims": await _trims()
		elif w == "colours": await _colours()
		elif w == "pets": await _pets()
		elif w.begins_with("deck"): await _deck(int(w.substr(4)))
		elif w == "chest": await _chest()
		elif w == "frames": await _frames()
		elif w == "yard": await _yard()
		elif w == "game": await _game()
	print("DONE"); get_tree().quit()
## The whole game with everything reached, and whatever the arguments put on.
func _game() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var own := int(a.get("own", "0")); var account := {}; var cost := {supporter = "4,99 €", cloaks = "3,99 €", coats = "2,99 €", lights = "3,99 €", pass_1 = "5,99 €"}; if own == 1: for p: String in cost: account[p] = {token = "t-" + p, paid = true, thanked = true}
	if a.has("pending"): account[a.pending] = {token = "t", paid = false, thanked = false}
	Store.file = "user://looks_store.json"; if FileAccess.file_exists(Store.file): DirAccess.remove_absolute(Store.file)
	Store.one = Store.new(); if own < 2: Store.one.sell_with(load("res://dev/fake_seller.gd").new(account, cost)); Store.one.poll()
	var f := "user://shot_looks2.json"; for e in ["", ".bak"]: if FileAccess.file_exists(f + e): DirAccess.remove_absolute(f + e)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = f; g.reset(); var stand: Node = load("res://dev/shot_menus.gd").new(); stand._stand(g, a.get("at", "late"), a); stand.free(); g.rules.rank = 1
	var pass_: TownPass = g.feature("pass"); pass_.points = int(a.get("points", "3000")); pass_._changed(); for n in range(1, pass_.reached() + 1): pass_.took[n] = true
	var w: Wardrobe = g.feature("wardrobe"); for id: String in str(a.get("wear", "")).split(",", false): w.wear(Wardrobe.look(id).slot, id)
	var all: Dictionary = (g.feature("guild") as Guild).state().members; for i in range(1, 5): if all.has("p%d" % i): all["p%d" % i].look.merge({trim = [3, 5, 9, 6][i - 1], paint = [2, 0, 3, 1][i - 1], tag = [2, 0, 1, 3][i - 1]}, true)
	if a.has("pet"): var pets: Pets = g.feature("pets"); pets.have[a.pet] = 50.0; pets.with = a.pet
	g.save(); g.let_go(); (load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main); await get_tree().create_timer(float(a.get("start", "3"))).timeout
	for p: String in str(a.get("show", "town")).split(","):
		var q := p.split("."); var part := q[1] if q.size() > 1 else ""
		match q[0]:
			"town": (main.find_children("*", "Vista", true, false)[0] as Vista).day.stand(0.86 if part == "night" else 0.3)
			"look": main.panels.open("look", {"tab": part, "try": q[2] if q.size() > 2 else ""})
			"store", "pass": main.panels.open(q[0])
			"company": main._go("company"); await get_tree().create_timer(0.3).timeout; if part != "": main.panels.find_children("*", "GuildPage", true, false)[0].turn(part)
			"settings": main.panels.part = part if part != "" else "game"; main._go("settings")
			_: main._go(q[0])
		await get_tree().create_timer(0.9).timeout; if q.size() > 2 and q[2].is_valid_int(): for s: ScrollContainer in main.find_children("*", "ScrollContainer", true, false): if s.is_visible_in_tree(): s.scroll_vertical = int(q[2])
		await get_tree().create_timer(0.4).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://game_%s%s.png" % [p.replace(".", "_"), a.get("tag", "")])
		if main.over().visible: main.over().shut(); await get_tree().create_timer(0.3).timeout


func _view(size: Vector2i, back: Color) -> SubViewport:
	var v := SubViewport.new(); v.size = size; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var bg := ColorRect.new(); bg.color = back; bg.size = size; v.add_child(bg); return v
func _save(v: SubViewport, file: String, wait := 0.8) -> void: await get_tree().create_timer(wait).timeout; await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("user://looks_%s.png" % file); v.queue_free()
func _worn(t: int) -> Dictionary: return {weapon = t, armor = t, helmet = t, boots = t, amulet = t, ring = t}


## Every trim on every class, plain clothes and three suits of armor, large; below at the size of the town.
func _trims() -> void:
	var from := 0; for a in OS.get_cmdline_user_args(): if a.begins_with("from="): from = int(a.substr(5))
	for r in 3:
		var v := _view(Vector2i(2000, 1500), Color("8fbf6a"))
		for i in mini(10, Sewn.MOST + 1 - from): for j in 4:
			var n := i + from
			var look := {skin = n % 6, hair = (n + j) % 7, tint = n % 8, hat = [0, 1, 0, 0][j], beard = 0, role = r, trim = n}; if j > 0: look.gear = _worn([0, 2, 5, 8][j])
			var p := Person.new().setup("", Pal.CLOAKS[(n * 5 + j) % 12], Pal.FLAMES[n % 12], n, look); p.scale = Vector2.ONE * 8.2; p.position = Vector2(110 + i * 198, 325 + j * 325); v.add_child(p); if j % 2: p.armed()
			var q := Person.new().setup("", Pal.CLOAKS[(n * 5 + j) % 12], Pal.FLAMES[n % 12], n, look); q.scale = Vector2.ONE * 1.6; q.position = Vector2(70 + i * 198 + j * 46, 1440); v.add_child(q)
		await _save(v, "trims%d" % r)


## The last four trims on every colour a cloak can have.
func _colours() -> void:
	var v := _view(Vector2i(2000, 1300), Color("8fbf6a"))
	for i in Pal.CLOAKS.size(): for j in 4: var p := Person.new().setup("", Pal.CLOAKS[i], Pal.FLAMES[i % Pal.FLAMES.size()], i, {skin = i % 6, hair = i % 7, tint = i % 8, hat = 0, beard = 0, role = 1, trim = Sewn.MOST - 3 + j}); p.scale = Vector2.ONE * 7.4; p.position = Vector2(90 + i * 165, 300 + j * 315); v.add_child(p)
	await _save(v, "colours")


## All pets with every coat, large and at the size of the town, standing and resting.
func _pets() -> void:
	for part in 2:
		var v := _view(Vector2i(2000, 1500), Color("8fbf6a")); var i := 0
		for k: String in Pet.RIGS.keys().slice(part * 6, part * 6 + 6):
			for c in Coat.MOST + 1:
				var p := Pet.new().setup(k, c); p.scale = Vector2.ONE * 5.4; p.position = Vector2(80 + c * 165, 205 + i * 248); v.add_child(p)
				var l := Pet.new().setup(k, c); l.scale = Vector2.ONE * 2.6; l.position = Vector2(1390 + c * 80, 120 + i * 248); v.add_child(l); for q in 200: l.step(0.03, 0.0)
				var g := Pet.new().setup(k, c); g.scale = Vector2.ONE * 1.6; g.position = Vector2(1390 + c * 80, 215 + i * 248); v.add_child(g); for q in 20: g.step(0.03, 20.0)
			i += 1
		await _save(v, "pets%d" % part)


## Four businesses with every decoration: the bits of the argument, all four stages, by day and by night.
var bits := 7
func _deck(part: int) -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("bits="): bits = int(a.substr(5))
	for night in 2:
		var v := _view(Vector2i(2000, 1760), Color("cfe0c0")); if night: var n := CanvasModulate.new(); n.color = Color(0.38, 0.46, 0.78); v.add_child(n)
		for i in 4: for s in 4:
			var st := Station.new().setup(part * 4 + i, s); st.motion = false; st.scale = Vector2.ONE * 3.4; st.position = Vector2(250 + s * 500, 425 + i * 440); v.add_child(st); st.wear(bits, 0); var l := Daylight.Light.new(st, 15.0, 42.0); st.add_child(l); l.put(float(night)); st.shine = Deck.Shine.new(st); st.add_child(st.shine); st.shine.put(float(night))
		await _save(v, "deck%d%s" % [part, "n" if night else ""])
## The chests, and what flies out of them.
func _chest() -> void:
	var v := _view(Vector2i(2000, 1500), Color("8fbf6a"))
	for b in Deck.CHEST.size(): for s in 4: var st := Station.new().setup(0, s); st.scale = Vector2.ONE * 3.0; st.position = Vector2(270 + s * 490, 205 + b * 238); v.add_child(st); st.wear(0, b); st.motion = false
	for n in Deck.FLYING.size(): for i in 6:
		var c := World.Coin.new(); c.scale = Vector2.ONE * 3.0; var o: World.Coin = c; if n > 0: o = Deck.Fly.new().like(c, n); c.free()
		o.process_mode = Node.PROCESS_MODE_DISABLED; o.position = Vector2(60 + n * 390 + i * 60, 1465); v.add_child(o)
	await _save(v, "chest")


## The frames round the picture, large and as small as in the game.
func _frames() -> void:
	var v := _view(Vector2i(1400, 700), Color("1b2550")); for n in Sewn.FRAMES + 1: for i in 3:
		var z: float = [260.0, 118.0, 52.0][i]; var f := Kit.Face.new({name = "", cloak = Pal.CLOAKS[n * 3], flame = Pal.FLAMES[n], look = {skin = n, hair = n, tint = n, hat = [1, 0, 2, 3][n], role = n % 3, frame = n}}, z); f.size = Vector2(z, z); f.position = Vector2(40 + n * 340, [40.0, 330.0, 480.0][i]); v.add_child(f)
	await _save(v, "frames")
## What stands by itself, by day and by night.
func _yard() -> void:
	for night in 2:
		var v := _view(Vector2i(1800, 560), Color("7fb356")); if night: var n := CanvasModulate.new(); n.color = Color(0.38, 0.46, 0.78); v.add_child(n)
		var k := 0; for q: Array in [[Deck.FOUNTAIN, 0], [Deck.MARKET, 0], [Deck.MARKET, 1], [Deck.STATUE, 0], [Deck.SKY, 0], [Deck.SKY, 1], [Deck.SKY, 2], [Deck.SKY, 3]]:
			for z: float in [6.0, 1.2]: var p := Deck.Place.new().make(q[0], q[1]); p.scale = Vector2.ONE * z; p.position = Vector2(180 + k * 290 if k < 4 else 1540 + (k - 4) % 2 * 150, 400 if k < 4 else 100 + (k - 4) / 2 * 180) if z > 2.0 else Vector2(180 + k * 290 if k < 4 else 1500 + (k - 4) * 50, 520); v.add_child(p); if p.light: p.light.put(float(night))
			k += 1
		await _save(v, "yard%s" % ("n" if night else ""))


## Everything with no look worn: compare this picture before and after a change.
func _plain() -> void:
	var v := SubViewport.new(); v.size = Vector2i(2000, 2000); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var bg := ColorRect.new(); bg.color = Color("8fbf6a"); bg.size = v.size; v.add_child(bg)
	for r in 4: for i in 8: var t: int = [0, 0, 1, 3, 4, 5, 6, 8][i]; var look := {skin = i % 6, hair = i % 7, tint = i % 8, hat = i % 5, beard = i % 3, role = r}; if i > 0 and r < 3: look.gear = {weapon = t, armor = t, helmet = t, boots = t, amulet = t, ring = t}
	var n := 0
	for r in 4:
		for i in 8:
			var t: int = [0, 0, 1, 3, 4, 5, 6, 8][i]; var look := {skin = i % 6, hair = i % 7, tint = i % 8, hat = i % 5, beard = i % 3, role = r}; if i > 0 and r < 3: look.gear = {weapon = t, armor = t, helmet = t, boots = t, amulet = t, ring = t}
			var p := Person.new().setup("", Pal.CLOAKS[(n * 5) % 12], Pal.FLAMES[i], i, look); p.scale = Vector2.ONE * 4.0; p.position = Vector2(100 + i * 120, 190 + r * 170); v.add_child(p); if i % 2: p.armed()
			n += 1
	n = 0
	for k: String in Pet.RIGS: var p := Pet.new().setup(k); p.scale = Vector2.ONE * 4.5; p.position = Vector2(1130 + (n % 4) * 200, 150 + n / 4 * 160); v.add_child(p); n += 1
	for k in 20: for s in 4: var st := Station.new().setup(k, s); st.motion = false; st.scale = Vector2.ONE * 0.95; st.position = Vector2(60 + ((k * 4 + s) % 20) * 98, 990 + (k * 4 + s) / 20 * 190); v.add_child(st); for x in st.get_children(): if not x is Art and not x is Build.Flag: x.visible = false
	await get_tree().create_timer(1.5).timeout; await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("user://plain.png"); v.queue_free()
