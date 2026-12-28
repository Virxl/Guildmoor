extends "res://dev/shot_menus.gd"
func snap(n: String) -> void:
	await wait(0.8); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://ui_%s.png" % n); print("DONE ",n)
func _ready() -> void:
	var file := "user://shot_ui10.json"; var args := OS.get_cmdline_user_args()
	var g := Game.new(Phone.read("res://content.json")); g.path = file; g.reset(); _stand(g,"late",{}); g.settings.notes = false; g.rules.rank = 5; g.feature("events").next = 1e9; g.feature("pets").have = {dog=800.0, cat=40.0, owl=30.0}; g.save(); g.let_go()
	if "forms" not in args: (load("res://main.gd") as GDScript).set("inside", true)
	var cost := {supporter="4.99", cloaks="3.99", coats="2.99", lights="3.99", pass_1="5.99"}
	Store.one = Store.new(); Store.one.sell_with(load("res://dev/fake_seller.gd").new({},cost))
	main = load("res://main.tscn").instantiate(); add_child(main); await wait(3.0)
	Account.one = Account.new(); Account.one.plain = file
	if "forms" in args:
		var f: Start = main.front; f._build(); await snap("title_login")
		for k: String in ["login","signup","recover","pass","unmake"]: f._go_form(k); await snap(k)
		Account.one.user = "wren"; Account.one.shown = "Wren"; Account.one.linked = true; f.page = "account"; f._build(); await snap("account"); f.code_ = "EXAMPLE"; f.open("spare"); await snap("spare"); f.open("bring"); await snap("bring"); f._go_form("unmake"); f._really(); await snap("confirm")
		Account.one.user = ""; f.over_.queue_free(); f.over_ = null; f.who.name = "Wren"; f.open("opening"); await wait(1.2); f._say_next(); await wait(0.5); await snap("open2"); f._say_next(); await wait(0.5); await snap("open3")
	elif "new" in args:
		var h: Game = main.game; var t: Talents = h.feature("talents"); h.settings.notes = true; t.gain(60); await snap("n_town"); await wait(1.5); await snap("n_news"); main.toasts.visible = false
		for q: Array in [["one", 200, [-1, -1, -1, -1, -1, -1]], ["mid", 3000, [0, 1, -1, 1, -1, -1]], ["full", 14000, [0, 1, 0, 1, 0, 1]]]:
			t.xp = q[1]; t.picks.assign(q[2]); main.panels.open("class"); await snap("n_class_" + q[0]); var s: ScrollContainer = main.pop.find_child("List", true, false); s.scroll_vertical = 9999; await wait(0.2); await snap("n_class_%s2" % q[0]); main.pop.shut(false)
		var d: Variant = h.feature("depths"); d.record = 66; d.best = 66; d.paid = range(1, 67); d.runs = 3; main._go("depths"); await snap("n_depths"); d.begin(0, 41); main._go("yard"); await wait(0.3); main._go("depths"); await snap("n_relics"); d.finish()
		main._go("yard"); h.rules.rank = 8; h.rules.life = Rules.star_gold(1) * 0.3; main.panels.open("rebuild"); await snap("n_star0"); main.pop.shut(false); h.rules.stars = 12; h.rules.life = Rules.star_gold(13); main.panels.open("rebuild"); await snap("n_star1"); main.pop.shut(false); await snap("n_star_town")
		var p: Perks = h.feature("perks"); for x: Dictionary in p.data.perks: p.levels[x.id] = x.price.size()
		h.rules.renewals = 200; p.wealth = 3; main.panels.open("perks"); await snap("n_perks"); main.pop.shut(false); main._crown(h.prestige_gain()); await wait(1.8); await snap("n_crown")
	elif "detail" in args:
		main._go("goals"); await wait(0.5); var p: GoalsPanel = main.panels.find_children("*","GoalsPanel",true,false)[0]; p.show_tab(1); await wait(0.4)
		for k: String in ["bosses","gear","other"]: p.log_._first(k); await snap("book_"+k)
		p.log_._open_sheet(); await snap("logitem"); main.pop.shut(false); main._go("trips"); await wait(0.9); (main.panels.body.get_child(0) as PetsPage).trips_.tiles[0].pressed.emit(); await snap("trip"); main.pop.shut(false)
		main._go("gear"); await wait(0.5); var gp: GearPage = main.panels.find_children("*","GearPage",true,false)[0]
		for k: String in ["weapon","helmet","boots","armor","amulet"]: gp.look_at_place(k); await snap("gear_"+k)
		gp.track(gp.arm.closest()); await snap("gear_goal"); gp.ask_melt(); await snap("melt"); main._go("raid"); await wait(0.5)
		for o: Node in main.panels.find_children("*","",true,false): if o is RaidPanel.Off: o._ask(true); await snap("calloff"); break
		main._go("settings"); main.panels.open("credits"); await snap("credits"); main.pop.shut(false)
		main.panels.open("store"); await wait(0.5); var shop: StorePage = main.pop.find_children("*","StorePage",true,false)[0]; shop.bar.scroll_vertical = 9999; await snap("restore")
	elif "guilds" in args:
		var gl: Guild = main.game.feature("guild"); var l: GuildLink = load("res://dev/shot_guild_link.gd").new(); l.me = gl.link.me; l.guild = gl.state(); gl.link = l; main._go("company"); await wait(0.6)
		var pg: GuildPage = main.panels.find_children("*","GuildPage",true,false)[0]; pg.turn("members"); await wait(0.3); pg.body._invite(true); await snap("invite"); main.pop.shut(false)
		main._go("yard"); await wait(0.35); l.guild = null; main._go("company"); await snap("finder")
		var find: GuildFind = main.panels.find_children("*","GuildFind",true,false)[0]
		for c: Control in [find.page, find, find.hold, find.hold.get_child(0), find.hold.get_child(0).get_child(0)]: print("DONE SIZE ", c.get_class(), c.get_global_rect(), c.get_combined_minimum_size(), c.size_flags_vertical)
		for k: String in ["requests","invites"]:
			find.page.sheet(find.u[k], find._details.bind(k)); await snap(k); main.pop.shut(false); await wait(0.35)
		main._go("yard"); await wait(0.35); main.panels.open("look",{tab="name"}); await wait(0.45); var look: LookPage = main.pop.find_children("*","LookPage",true,false)[0]; look.bar.scroll_vertical = 9999; await snap("frames"); main.pop.shut(false)
		main._go("goals"); await wait(0.5); var p: GoalsPanel = main.panels.find_children("*","GoalsPanel",true,false)[0]; p.show_tab(2 if Phone.on else 6); await wait(0.5); p.pass_.bar.scroll_vertical = 9999; await snap("pass_offer")
		main._go("yard"); await wait(0.45); var local := OnlineGuild.new(); local.me = l.me; local.wait = 1e12; OnlineGuild.address = "ws://127.0.0.1:20952"; gl.link = local; main.game.settings.rules = false; main._go("company"); await snap("rules"); OnlineGuild.address = ""; gl.link = l
	elif "extra" in args:
		var gl: Guild = main.game.feature("guild"); var l: GuildLink = load("res://dev/shot_guild_link.gd").new(); l.me = gl.link.me; l.guild = gl.state(); gl.link = l; main._go("company"); await wait(0.6)
		var pg: GuildPage = main.panels.find_children("*","GuildPage",true,false)[0]; pg.turn("ranking"); await snap("ranking")
		for k: String in ["clan:PatrolMore","clan:TaskMore","clan:ChestMore","hall:HallMore","clan:Fold_guild"]:
			pg.turn(k.get_slice(":",0)); await wait(0.3); var b := pg.find_child(k.get_slice(":",1),true,false) as BaseButton
			if b: b.pressed.emit(); await snap(k.get_slice(":",1)); main.pop.shut(false)
		pg.turn("members"); await wait(0.3); pg.body.open_("p1"); await snap("member"); main.pop.shut(false)
		main._go("trips"); await snap("trips"); main._go("mastery"); await snap("mastery"); main._go("goals"); await wait(0.5); var p: GoalsPanel = main.panels.find_children("*","GoalsPanel",true,false)[0]; p.show_tab(2 if Phone.on else 6); await snap("premium"); p.pass_.how.pressed.emit(); await snap("ways")
	else:
		main.sheet_to(2); await wait(0.6)
		for k: String in ["business","gear","clicks","perks"]: main.shop_()._jump(k); await snap("town_" + k)
		main.sheet_to(1); main.game.settings.notes = true; main.note("bags",Hud.words.toast.found,"Silver ring","goals"); await snap("toast"); main.toasts.visible = false
		main._go("settings"); await snap("settings")
		main.panels.open("store"); await snap("store"); main.pop.shut(false)
		for k: String in ["you","cloak","pet","town","chest","name"]: main.panels.open("look",{tab=k}); await snap("look_"+k); main.pop.shut(false)
		Account.one.user = "wren"; Account.one.shown = "Wren"; main._go("yard"); main._go("settings"); await snap("settings_in")
		get_window().size = Vector2i(1520,720); await wait(0.8); await snap("wide")
	get_tree().quit()
