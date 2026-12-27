extends Control
## The page The Depths in all its states: shot_depths.tscn -- --offscreen --save=user://shot_depths.json --phone --window=1080x2400 --dpi=420 [show=new,fresh,climb,fight,shield,stopped,guardian,room,relic,fell,challenges,upgrades,journal]. Writes user://depths_*.png
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://depths_%s.png" % n); print("SHOT ", n)
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var f := str(a.get("--save", "user://shot_depths.json")); for q in 3: for e in ["", ".bak", ".deleted"]: if FileAccess.file_exists(Game.slot_path(f, q) + e): DirAccess.remove_absolute(Game.slot_path(f, q) + e)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = f; g.reset(); var by: Node = load("res://dev/shot_menus.gd").new(); by._stand(g, "late", {stage = "fight"}); by.free(); g.save()
	(load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main); await wait(1.2); var d: Variant = main.game.feature("depths"); var page: GDScript = load("res://ui/depths_page.gd"); d.refresh(); main.game.rules.rank = int(a.get("rank", "5")); main.game.met.append("grown"); await wait(float(a.get("rest", "14")))        # the banners that a sudden rank brings have gone by
	for s: String in str(a.get("show", "new,climb,fight,guardian,room,relic,fell,challenges,upgrades,journal")).split(","):
		if s != "new" and d.record == 0: _far(d, 34)
		if s == "fresh": d.best = 0; d.paid = []; d.pending = {}
		page.tab = s if s in ["challenges", "upgrades", "journal"] else "climb"; d.last = {}
		var floors := {fight = 30, shield = 20, guardian = 30, room = 25, relic = 31, stopped = 29, fell = 50}
		if s in floors:
			if d.run.is_empty(): d.begin()
			d.run.hp = 0.84; d.run.most = 1.0; d.run.rested = d.guild().now(); d.run.note = ""
			if s == "relic": d.record = 90; d.run.seed = "solo/18"
			_at(d, floors[s], s == "relic", int(s == "guardian"))
			if s == "fight": d.act("guard"); d.act("magic")
			if s == "shield": d.act("attack")
			if s == "stopped": d.speed = 3; d.fight().it.hp = 1
			if s == "fell":
				var b: Fight = d.fight(); b.turn = 2; b.it.rage = 1
				b.you.hp = roundf(b.plan().n * 0.8); d.act("attack")
		elif not d.run.is_empty(): d.finish()
		if s in ["climb", "new"]: d.last = {}
		main._go("yard"); await wait(0.2); main._go("depths"); await wait(0.9); for t: Toasts.Toast in main.toasts.all: t.visible = false
		if s == "stopped":
			var view: FightView = main.panels.find_child("Fight", true, false)
			view.toggle.pressed.emit(); await wait(0.8)
		await snap(s)
	get_tree().quit()
func _far(d: Variant, floor_: int) -> void:
	d.record = floor_; d.best = floor_; d.runs = 4; d.xp = 700; d.sum = {trips = 14, floors = 310, guards = 26, lamps = 2}; for i in range(1, floor_ + 1): d.paid.append(i)
	d.pending = {"30": 1}; var k: Array = d._tasks.map(func(c: Dictionary) -> String: return c.id); d.progress[k[0]] = 9999; for c: Dictionary in d._tasks: d.progress[c.id] = {0: int(c.of), 1: int(c.of) + 1}.get(k.find(c.id), int(c.of) / 3)
func _at(d: Variant, floor_: int, due: bool, many: int) -> void:
	d.run.at = floor_; d.best = maxi(d.best, floor_ - 1); d.record = maxi(d.record, d.best); d.run.relics = ["whetstone", "purse", "ward"] + (["prism", "flask", "satchel", "crowbar", "torch"] if many else []); d.run.due = int(due); d.run.gold = 5.2e21; d.run.bag = {iron = 3}; d._fight = null; d._stage()
	if many: d.act("attack"); d.run.note = "The last torch saved you."
