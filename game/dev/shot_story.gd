extends "res://dev/shot_menus.gd"
## What 1.0 added to raids, on a phone: m.sh LANE pics shot_story --phone --window=1080x2400|720x1520 part=card,fight,won,ending,town [boss=5] [tag=_tall]. Writes user://story_<part><tag>.png
var tag := ""
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://story_%s%s.png" % [n, tag]); print("DONE ", n)
func _ready() -> void:
	var file := "user://shot_story.json"; var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	tag = a.get("tag", ""); Phone.dpi = float(a.get("dpi", "420")); Phone.hole = Vector4(0, float(a.get("hole", "90")), 0, 0); for e in ["", ".bak"]: if FileAccess.file_exists(file + e): DirAccess.remove_absolute(file + e)
	var g := Game.new(Phone.read("res://content.json")); g.path = file; g.reset(); _stand(g, "late", {}); g.settings.notes = false; g.feature("events").next = 1e9; var parts: PackedStringArray = str(a.get("part", "card,fight,won,ending,town")).split(","); var boss := int(a.get("boss", "5"))
	var raid: Raid = g.feature("raid"); var st: GuildState = g.feature("guild").state(); var me: String = g.feature("guild").link.me; var ends := "ending" in parts or "town" in parts
	st.renown = 100000; for i in range(3, 12 if ends else boss): g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now() - 9000.0 + i, first = true, part = 1.0, drops = [], roll = 5}); st.won[str(i)] = 1; g.week_n = i + 1
	st.raid = {}; raid.lv.assign([200, 190, 190]); raid.ended = "town" in parts and "ending" not in parts; g.save(); g.let_go()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(2.0); g = main.game; raid = g.feature("raid"); st = g.feature("guild").state(); me = g.feature("guild").link.me
	for p in parts:
		match p:
			"card": st.raid = {}; RaidBoard.picked = boss; RaidBoard.picked_for = raid.target(); main._go("raid"); await wait(1.2); await snap("card")
			"fight":
				st._start_now(boss, g.now()); for b in 3: st.raid.brought[b] = st.raid.need
				st.members[me].hits = 10.0; st.members[me].hits_at = g.now(); g.me.role = int(a.get("role", "0")); st.members[me].role = g.me.role; st.raid.hp = float(st.raid.most) * (float(GuildState.boss(boss).at[0]) if not GuildState.boss(boss).at.is_empty() else 1.0) + 1.0; if main.opener != "raid": main._go("raid")
				main.panels.open("raid"); await wait(1.0); await snap("fight"); var f: RaidFight = main.panels.find_children("*", "RaidFight", true, false)[0]; f._turn("attack"); await wait(1.0); await snap("turn"); await wait(3.0); f._sheet(boss); await wait(0.6); await snap("sheet"); main.pop.shut(false)
			"won": main._go("yard"); await wait(0.4); main.panels.open("lit", {n = boss, cash = 3.1e17, bags = 3, first = true, part = 0.42, drops = [{id = "boss2", n = 2}, {id = "mithril", n = 5}, {id = "iron", n = 8}, {id = "steel", n = 3}, {id = "weapon4", n = 1}, {id = "boss1", n = 1}, {id = "silver", n = 2}]}); await wait(4.0); await snap("won"); main.pop.shut(false)
			"ending":
				await wait(1.5); if main.tale == null: print("FAIL no ending"); break
				for i in 4: await wait(1.3); await snap("ending%d" % (i + 1)); main.tale._say_next(); main.tale._say_next() if main.tale and main.tale.line_n < i + 1 else null
				await wait(1.5); print("DONE ended ", raid.ended, " ", main.tale)
			"class":
				var t: Talents = g.feature("talents"); t.xp = 3000; t.picks.assign([0, 0, 1, -1, -1, -1]); for r in 3: g.me.role = r; main.panels.open("class"); await wait(0.6); await snap("class%d" % r); main.pop.shut(false); await wait(0.3)
			"town": main.sheet_to(0); await wait(6.0); await snap("town"); Deck.Yard.keep(main.world, Deck.ALONE | Deck.TROPHY); main.world.wear(4095, 0, 0); main.world.day.on = true; await wait(1.0); await snap("town_all")
	get_tree().quit()
