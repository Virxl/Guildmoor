extends SceneTree
## Fights in turns: what each move and each plan does, that a saved fight goes on the same way, and how even an even match is. Add "table" to see it.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func fight(kind: String, ratio: float, role := 0, potions := 0, seed := "a", level := 100) -> Fight:
	var h := Fight.hero([level, level, level], role, 1.0, potions); var f := Fight.new(); f.begin(h, Fight.foe(kind, h.power[0] * ratio, 0), seed); return f
func _init() -> void:
	_moves(); _plans(); _saved(); _even(); print("RESULT %d checks, %d failed" % [n, bad]); quit()
func _moves() -> void:
	var f := fight("goblin", 1.0); var hp: float = f.it.hp; ok(f.on() and not f.won() and not f.lost() and f.plan().what == "hit", "it begins"); ok(not f.can("skill") and not f.can("potion") and f.act("potion").is_empty() and f.act("dance").is_empty() and f.turn == 0, "not what is not there")
	ok(fight("goblin", 1.0, 1).damage("magic") > f.damage("magic"), "Mage spells hit harder with the same gear")
	ok(fight("goblin", 1.0, 2).damage("guard") > f.damage("guard"), "Knight counters hit harder with the same gear")
	var knight := fight("spider", 1.0, 2); knight.turn = 1; knight.it.weak = 2
	ok(knight.think() == "guard", "Knight counters venom when guarding hits hard")
	var said := f.act("attack"); ok(said.size() == 2 and said[0].who == "you" and said[0].n > 0 and said[0].weak and f.it.hp == hp - said[0].n and said[1].who == "it" and f.you.hp == f.you.most - said[1].n and f.turn == 1, "you, then it")
	var plain := fight("goblin", 1.0); plain.it.hp = 1e6; plain.it.most = 1e6; plain.act("attack"); plain.act("attack"); var kept: float = plain.you.hp; var twin := Fight.new(); twin.from_dict(plain.to_dict()); ok(plain.plan().what == "heavy", "it says when something heavy comes"); plain.act("attack"); twin.act("guard"); ok(kept - twin.you.hp < (kept - plain.you.hp) * 0.3 and twin.it.hp < plain.it.most, "a guard takes most of it away and strikes back")
	f = fight("goblin", 0.2, 2); f.it.hp = 1e6; f.it.most = 1e6; for i in Fight.CHARGE: f.act("attack")
	ok(f.can("skill") and f.damage("skill") > f.damage("guard"), "the skill is ready"); f.act("skill"); ok(not f.can("skill") and f.you.charge == 0, "and used"); f = fight("goblin", 1.0, 0, 1); f.you.hp = 10.0; f.you.venom = 2; f.act("potion"); ok(f.you.potions == 0 and f.you.venom == 0 and not f.can("potion"), "a potion heals and ends venom")
	f = fight("goblin", 1.0); f.act("attack", 7.0); ok(f.it.hp == f.it.most - 7.0, "damage from outside is taken as it is"); f.act("attack", 1e12); ok(f.won() and not f.on() and f.act("attack").is_empty(), "won, and over"); f = fight("goblin", 50.0); f.act("attack"); ok(f.lost() and not f.on(), "or lost")
func _plans() -> void:
	for kind: String in Fight.PLANS:
		var f := fight(kind, 0.1); f.it.hp = 1e9; f.it.most = 1e9; var seen := {}
		for i in 24:
			var p := f.plan(); seen[p.what] = true; var was: float = f.you.hp; var said := f.act("magic"); ok(said.size() >= 2 and said[1].what == p.what, "%s does what it said: %s" % [kind, p.what]); ok(f.you.hp <= was, "nothing heals you by itself"); f.you.hp = f.you.most
			if p.what == "shield": ok(f.it.shield and f.damage("attack") < f.damage("magic"), "a shield is for magic")
			if p.what == "venom": ok(f.you.venom == Fight.VENOM, "venom stays")
		for q: Array in Fight.PLANS[kind]: ok(seen.has(q[0]), "%s: %s" % [kind, q[0]])
func _saved() -> void:
	for kind: String in Fight.PLANS:
		var f := fight(kind, 1.0, 1, 2, kind); for i in 3: f.act(f.think())
		var g := Fight.new(); ok(g.from_dict(JSON.parse_string(JSON.stringify(f.to_dict(), "", true, true))), "read"); while f.on(): var a := f.act(f.think()); var b := g.act(g.think()); ok(str(a) == str(b), "it goes on the same way")
		ok(f.won() == g.won(), "to the same end")
	var h := fight("goblin", 1.0); var was := str(h.to_dict())
	for v: Variant in [null, 3, {}, {you = 1, it = 2}, {you = {power = [1]}, it = {kind = "goblin"}}, {you = {power = [1, 2, 3]}, it = {kind = "x"}}]: ok(not h.from_dict(v) and str(h.to_dict()) == was, "not a fight")
	ok(h.from_dict({you = {power = ["x", NAN, -4], hp = INF, most = "y", potions = 1e9}, it = {kind = "troll", hp = -5, most = -5, rage = 77}}) and h.you.potions == 9 and h.it.rage == 3 and h.you.hp <= h.you.most, "damaged numbers")
func _even() -> void:
	for kind: String in Fight.PLANS:
		var line := ""
		for r: float in [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 2.5]:
			var wins := 0; var turns := 0; var left := 0.0
			for i in 60:
				var f := fight(kind, r, i % 3, 0, str(i)); while f.on() and f.turn < 200: f.act(f.think())
				wins += int(f.won()); turns += f.turn; left += f.you.hp / f.you.most
			line += "  %.2f: %3d%% %.1ft %2d%%" % [r, wins * 100 / 60, turns / 60.0, left / 60.0 * 100]
			if r <= 0.5: ok(wins == 60 and turns / 60.0 <= 4.0, "somebody weak falls quickly: " + kind)
			ok(turns / 60.0 < 40.0, "no fight goes on for ever")
		if "table" in OS.get_cmdline_user_args(): print("DONE %-9s%s" % [kind, line])
