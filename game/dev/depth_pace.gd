extends SceneTree
## How far a descent goes and what it brings: godot --headless --path . --script res://dev/depth_pace.gd
## Three ways to play (deep: cheapest way on, rich: dearest door that can be paid, plain: any), many days, for strengths that stand for day 1, 7, 14, 30 and 60.
const Depths = preload("res://play/depths.gd")
const DAYS := 60
func _init() -> void:
	var data: Dictionary = Phone.read("res://content.json"); var game := Game.new(data); game.reset(); game.made = true; game.rules.lv[0] = 50; game.boosts()
	for i in 2: game.road.append({n = i, star = 1, cash = 50, bags = 0, at = game.now(), first = true, part = 1.0, drops = []})
	var d: Depths = game.feature("depths")
	for q: Array in [[1, 8], [7, 24], [14, 30], [30, 40], [60, 55], [90, 75]]:
		for how: String in ["deep", "rich", "plain"]:
			var level := 0; while _power(level) < Depths.strength(q[1]): level += 1
			var floors := 0.0; var gold := 0.0; var mats := 0.0; var most := 0; var best := 0; var hearts := 0
			for n in DAYS:
				d.run = {}; d.record = int(q[1]) - int(q[1]) % 10; d.runs = 1; d.day = d.today(); d.raid().lv.assign([level, level, level])
				d.begin(); d.run.seed = "sim/%d" % n; d.run.gear = [level, level, level]
				if d.run.is_empty(): continue
				while not d.run.is_empty():
					if d.run.due > 0:
						var o: Array = d.offer(); d.pick(o[0].id); continue
					var a: Array = d.doors(); var can := range(a.size()).filter(func(i: int) -> bool: return a[i].cost <= d.run.hearts)
					can.sort_custom(func(x: int, y: int) -> bool: return _worth(a[x], how) > _worth(a[y], how))
					gold += a[can[0]].gold; mats += a[can[0]].n; hearts += a[can[0]].cost; d.enter(can[0])
				var far: int = d.last.at - d.last.start; floors += far; most = maxi(most, far); best = maxi(best, d.last.at)
			print("DONE day %2d, even at floor %2d, %-5s  %4.1f floors a run (most %d, deepest %d)  %5.1f min gold  %4.1f materials  %4.1f hearts" % [q[0], q[1], how, floors / DAYS, most, best, gold / DAYS, mats / DAYS, hearts / float(DAYS)])
	quit()
func _power(level: int) -> float: return GuildState.gear_worth(level) * 3.25
func _worth(d: Dictionary, how: String) -> float:
	if how == "plain": return 0.0
	if how == "rich": return d.gold / 2.0 + d.n
	return (6.0 if d.kind == "shaft" else 3.0 if d.kind == "spring" else 0.0) - d.cost - 0.4 * maxi(0, d.next_cost)
