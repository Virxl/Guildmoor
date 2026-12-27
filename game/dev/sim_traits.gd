extends SceneTree
## godot --headless --path . --script res://dev/sim_traits.gd -- bosses|talents [n=0,1,2] [many=40]     How many attacks a boss takes with its trait against without it, and what the talents for raids are worth, for each class. Rewrite numbers in guild.json until both are fair.
const LONG := 100         # a fight takes about so many attacks for each member
const T0 := 2900.0 * 7 * 86400
var many := 40
func _init() -> void:
	var args := OS.get_cmdline_user_args(); for a in args: if a.begins_with("many="): many = int(a.get_slice("=", 1))
	var only := range(12); for a in args: if a.begins_with("n="): only = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return int(x))
	if "bosses" in args: bosses(only)
	if "talents" in args: talents(only)
	quit()

const GEARS := [[60, 60, 60], [72, 57, 57], [57, 72, 57], [57, 57, 72]]
static func gears(i: int) -> Array: return GEARS[i % 4]
## Attacks for one win, on average over so many fights. Everybody uses what is ready, comes three times a day with ten attacks, and stays away one day in five in a guild.
static func fight(n: int, roles: Array, picks: Array, rules: int, times: int, seed_ := 0) -> float:
	var r := RandomNumberGenerator.new(); r.seed = 77 + seed_; var sum := 0.0
	for k in times:
		var gear := gears(k); var t := T0 + k * 86400.0 * 40; var g := GuildState.found("p0", {name = "P0", power = gear, role = roles[0], picks = picks}, "Iron Wolves", 1, 1, t); g.rng.seed = k; g.id = "sim%d" % (k + seed_ * 1000); g.renown = GuildState.renown_for(30); g.won = {} if n == 0 else {"0": 1}; g.rules = rules
		for i in range(1, roles.size()): g.act("p%d" % i, "join", {name = "P%d" % i, power = gear, role = roles[i], picks = picks}, t)
		g.act("p0", "profile", {name = "P0", power = gear, role = roles[0], picks = picks}, t); GuildState.num.raid.hp[n] = GuildState.damage_of(gear, n) * LONG; GuildState.num.raid.least[n] = 0; GuildState.num.raid.least_later = 0
		g.act("p0", "start", {n = n}, t); for b in 3: g.raid.brought[b] = g.raid.need
		var hits := 0; var day := 0
		while not g.raid.is_empty():
			var turns := []; for i in roles.size(): if roles.size() == 1 or r.randf() < 0.8: turns.append_array([i, i, i])
			for i in range(turns.size() - 1, 0, -1): var j := r.randi_range(0, i); var x: int = turns[i]; turns[i] = turns[j]; turns[j] = x
			for who: int in turns:
				var p := "p%d" % who; g.clock = t + day * 86400.0 + 100.0
				for h in 10:
					if g.raid.is_empty(): break
					var m: Dictionary = g.members[p]; m.hits = 10.0; m.hits_at = g.clock; m.extra = 0; var a := {gear = gear}; if g.charged(p): a.how = "skill"
					elif g.spot(p): a.how = "spot"
					g._hit(p, a, g.clock); hits += 1
			day += 1
		sum += hits
	return sum / times

func bosses(only: Array) -> void:
	print("attacks for a win, new against old, in percent: Ranger, Mage, Knight alone; three of a kind; guild of 2, 6 and 15")
	for n: int in only:
		var out := []
		for roles: Array in [[0], [1], [2], [0, 0, 0], [1, 1, 1], [2, 2, 2], [0, 2], [0, 1, 2, 0, 1, 2], range(15).map(func(i: int) -> int: return i % 3)]:
			var times := maxi(4, many * 2 / roles.size()); out.append("%+.1f" % (100.0 * (fight(n, roles, [-1, -1], 3, times) / fight(n, roles, [-1, -1], 2, times) - 1.0)))
		print("DONE boss %d %s: %s" % [n + 1, GuildState.boss(n).trait, "  ".join(out)])

func talents(only: Array) -> void:
	print("so many percent fewer attacks than without the talent, alone and in a guild of 6 of the class mixed")
	for row in 2:
		for role in 3:
			var out := []
			for n: int in only:
				for roles: Array in [[role], [role, role, role]]:
					var times := many * 3 / roles.size(); var none := fight(n, roles, [-1, -1], 3, times); var x := []
					for v in 2: var p := [-1, -1]; p[row] = v; x.append("%.1f" % (100.0 * (none / fight(n, roles, p, 3, times) - 1.0)))
					out.append("/".join(x))
			print("DONE row %d %s: %s" % [row + 2, ["Ranger", "Mage", "Knight"][role], "  ".join(out)])
