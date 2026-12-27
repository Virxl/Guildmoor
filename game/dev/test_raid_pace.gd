extends SceneTree
## godot --headless --path . --script res://dev/test_raid_pace.gd     What raids pay to somebody who does nothing but attack, day and night, against somebody who plays a lot in the usual way.
## Only the guild is played here, with strengths that dev/late.gd wrote down for such a player. dev/late.gd plays the whole game: when each boss falls the first time comes from there.
const HOUR := 3600.0
const CURVE := [[0.0, [80, 73, 74]], [1.0, [126, 108, 109]], [3.0, [178, 163, 159]], [7.0, [251, 228, 231]], [14.0, [294, 262, 264]], [30.0, [349, 318, 313]], [60.0, [390, 355, 355]]]
const HEAVY := [7.0, 8.4, 9.8, 11.2, 12.6, 14.0, 15.4, 16.8, 18.2, 19.6, 21.0, 22.9]
var tests := 0; var bad := 0
func ok(yes: bool, what: String) -> void: tests += 1; if not yes: bad += 1; print("FAIL ", what)
func _init() -> void:
	var t0 := GuildState.week_start(2900); var all := {}
	for k: String in ["heavy", "easiest", "best"]: all[k] = play(k, t0); print("DONE %s a day: %s" % [k, "%.0f minutes of income, %.1f materials, %.1f guild coins, %.1f renown, %.2f raids, %.0f attacks" % all[k]])
	for i in 4: var name_: String = ["minutes", "materials", "coins", "renown"][i]; ok(all.easiest[i] <= all.heavy[i] * 1.3, "day and night on the easiest boss gives at most 1.3 times: %s" % name_); ok(all.easiest[i] <= all.best[i], "and never more than on the best one: %s" % name_)
	ok(all.easiest[4] <= all.heavy[4] * 1.3, "nor more points in the ranking")
	print("RESULT %d checks, %d failed" % [tests, bad]); quit(int(bad > 0))
static func gear(day: float) -> Array:
	for i in range(1, CURVE.size()): if day <= CURVE[i][0]: var a: Array = CURVE[i - 1]; var b: Array = CURVE[i]; var x: float = (day - a[0]) / (b[0] - a[0]); return range(3).map(func(k: int) -> int: return roundi(lerpf(a[1][k], b[1][k], x)))
	return CURVE[-1][1]
## 40 days, of which the first ten are not counted. Strengths grow as they do for a heavy player, supplies are always there.
func play(how: String, t0: float) -> Array:
	var g := GuildState.found("me", {name = "Me", power = gear(0.0)}, "T", 0, 0, t0); g.rng.seed = 7; g.id = "pace"; g.renown = 0; var out := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; var t := t0; var from := t0 + 10 * 86400.0; var stop := t0 + 40 * 86400.0; var i := 0
	while t < stop:
		if how == "heavy": t = t0 + (i / 12) * 86400.0 + HEAVY[i % 12] * HOUR
		else: t += 600.0
		i += 1; var day := (t - t0) / 86400.0; var x := gear(day); g.renown = GuildState.renown_for(clampi(5 + int(day * 0.75), 1, 30)); g.act("me", "profile", {name = "Me", power = x}, t)
		while g.hits("me", t) >= 1.0:
			if g.raid.is_empty(): g.act("me", "start", {n = pick(g, how, x)}, t); for b in 3: g._supplies(200, t)
			var a := {gear = x}; if g.charged("me"): a.how = "skill"
			var o := g.act("me", "hit", a, t); if not o.ok: print("FAIL ", o); return out

			for m: Dictionary in g.act("me", "take", {}, t).mail: if m.what in ["quarter", "raid"] and t >= from: out[0] += m.minutes; out[1] += m.mats
			if t >= from: out[5] += 1; out[4] += int(o.won)
			if t >= from and o.won: out[3] += GuildState.raid_renown(int(g.last_raid.n), int(g.won[str(int(g.last_raid.n))])); out[2] += GuildState.pay_things(int(g.last_raid.n), int(g.won[str(int(g.last_raid.n))]), int(GuildState.num.coins.raid))
	return out.map(func(v: float) -> float: return v / 30.0)
## The first not beaten yet if it does not take too long, or whatever pays most for an attack. Or always the first of all.
func pick(g: GuildState, how: String, x: Array) -> int:
	if how == "easiest": return 0
	var best := 0; var worth := -1.0
	for n in GuildState.bosses():
		if not g.unlocked(n): break
		if not g.won.has(str(n)) and g.tries(x, n) <= 170.0: return n
		var w := float(GuildState.boss(n).minutes) * GuildState.pay_share(g.boss_level(n)) / g.tries(x, n); if g.won.has(str(n)) and w > worth: worth = w; best = n
	return best
