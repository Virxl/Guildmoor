extends SceneTree
## Simulated seconds from entering town, with a local guild. Run with --script res://dev/opening_pace.gd.
## Two chest taps a second when free, a pause to read new pages, one action every two
## seconds. Follow the first steps, then buy the best value business between tasks.
class Player extends "res://dev/newcomer.gd":
	func clicks_now() -> int: return 2
	func _act() -> void:
		if _busy > 0 or t % 2: return
		if g.goal_now().get("id") in ["many", "buy", "aim"] and not g.can_prestige() and not (g.quests_open() and g.rules.charges >= 1.0) and g.feature("goals").ready().is_empty():
			var k := int(g.rules.best_buy().k)
			if k >= 0 and g.rules.can_afford(k) and buy("s%d" % k): return
		super()

func _init() -> void:
	for role in 3:
		var p := Player.new(); p.setup("active", "", role)
		var g := p.g; var a: Armory = g.feature("armory"); a.rng.seed = 7
		var times := {}
		while p.t < 1800:
			for k: String in ["passive", "company", "depths", "boss", "piece", "prestige"]:
				if times.has(k): continue
				var reached := false
				match k:
					"passive": reached = g.rules.rate() > 0
					"company", "depths": reached = g.page_open(k)
					"boss": reached = not g.road.is_empty()
					"piece": reached = not a.own.is_empty()
					"prestige": reached = g.rules.begun_again()
				if reached: times[k] = p.t
			if times.size() == 6: break
			p.second()
		print(g.role_name(role), " (seconds) ", times, " first item ", a.own.keys().slice(0, 1))
		g.let_go()
	quit()
