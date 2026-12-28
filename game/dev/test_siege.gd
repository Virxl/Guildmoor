extends SceneTree
## godot --headless --path . --script res://dev/test_siege.gd     Attacks on the town: when they begin, what each monster does, what the chests hold, how strong they grow, the golden goblin, old and damaged saves.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
const PATH := "user://test_siege.json"
func make() -> Game: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = PATH; g.start(); return g
func fresh(opened := true) -> Game:
	for f in [PATH, PATH + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := make(); g.made = true
	if opened: for k in 10: g.rules.lv[k] = 10
	g.rules.life = 1e9; g.rules.rate(); return g
func of(g: Game) -> Siege: var s: Siege = g.feature("siege"); s.rng.seed = 11; return s
func read() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(PATH))
func write(d: Dictionary) -> void: for p: String in [PATH, PATH + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d, "", true, true)); f.close()
func fight(s: Siege, wave: int) -> Siege.Battle: s.won = wave - 1; s.charge = 2.0; return s.begin()
## Somebody plays it: so many taps a second, and so good at the rings. The mates help. Says whether it was won.
func play(b: Siege.Battle, rate: float, skill: float, rng: RandomNumberGenerator, mates := true) -> bool:
	var t := 0.0; var next := 0.0; var help := 0.0; var seen := {}; var d := 1.0 / 30.0
	while not b.over():
		b.step(d); t += d; next -= d; help += d
		if mates and help >= Siege.num.mate_every: help = 0.0; b.helped()
		if next > 0.0: continue
		next = 1.0 / rate; var mark: Variant = null
		for m in b.marks:
			var key: String = str(m.at) + str(m.what); if not seen.has(key): seen[key] = rng.randf() < skill
			if seen[key] and (m.what != "blow" or m.left < m.long - 0.35): mark = m; break
		b.tap(Vector2(b.side, 0.5), mark)
	return b.won()


func _init() -> void:
	_words(); _opens(); _tricks(); _pays(); _measure(); _runner(); _saves(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func _words() -> void:
	for k: String in Siege.data.order: var m: Dictionary = Siege.data.monsters[k]; ok(Monster.SPAN.has(k) and Monster.TOPS.has(k) and m.name != "" and m.tip.length() < 70 and m.trophy != "" and m.blow[0] > m.warn, k + " is complete")
	var g := fresh(); var c: Collection = g.feature("collection"); ok(c.page("siege").entries.size() == 7, "a page in the collection")
	ok(Siege.title(1) == "Goblin bandit" and Siege.title(5) == "Furious grave walker" and Siege.big(10) and not Siege.big(9), "names")


func _opens() -> void:
	var g := fresh(false); var s := of(g); ok(not s.open() and not s.ready() and s.begin() == null and not s.due(), "closed at first"); s.passed(9999.0, true); ok(s.charge == 1.0, "nothing gathers while closed")
	g = fresh(); s = of(g); ok(s.open() and s.ready() and s.begin() != null, "opens with the tenth business, and one is there"); s.charge = 0.0; ok(not s.ready() and s.begin() == null, "none left")
	s.passed(float(Siege.num.refill) - 1.0, true); ok(not s.ready(), "not yet"); s.passed(1.5, true); ok(s.ready(), "the next one is here"); s.passed(1e7, false); ok(s.charge == float(Siege.num.most), "no more than two wait")
	var was := s.runner; s.passed(9000.0, false); ok(s.runner == was, "the goblin does not run while you are away"); s.passed(10.0, true); ok(absf(was - 10.0 - s.runner) < 0.001, "only while you are here")


func _tricks() -> void:
	var g := fresh(); var s := of(g); var b := fight(s, 1); var was := b.hp; ok(b.tap(Vector2(0, 0.5)).what == "hit" and b.hp < was, "a tap hits"); ok(b.tap(Vector2(0, 0.5)).is_empty(), "two at the same instant count once"); b.step(0.1)
	var one := was - b.hp; b._put("weak", Vector2(0, 0.6), 1.0); was = b.hp; ok(b.tap(Vector2.ZERO, b.marks[-1]).what == "weak" and absf((was - b.hp) / one - float(Siege.num.weak)) < 0.01, "the weak spot does five times as much"); b.step(0.1); b.marks.clear()
	b._put("blow", Vector2(0, 0.6), 1.0); var m := b.marks[-1]; ok(b.tap(Vector2.ZERO, m).what == "block" and b.marks.is_empty() and b.hurt == 0, "blocked"); b.step(0.1); ok(b.tap(Vector2.ZERO, m).what == "hit", "a ring that is gone counts for nothing"); b.marks.clear()
	b._put("blow", Vector2(0, 0.6), 0.05); ok("hit" in b.step(0.1) and b.hurt == 1 and b.stun > 0.0 and b.tap(Vector2.ZERO).is_empty(), "a blow you miss stuns you"); b.stun = 0.0
	b = fight(s, 2); b._put("web", Vector2(0, 0.5), 6.0, 3); was = b.hp; b.tap(Vector2(0.3, 0.5)); var weak := was - b.hp; ok(weak > 0.0 and weak < one * 0.6, "webs make you weak"); for i in 3: b.step(0.06); ok(b.marks.size() == 1 and b.tap(Vector2.ZERO, b.marks[0]).what == "web", "a web takes three")
	ok(not b.has("web"), "and is gone")
	b = fight(s, 3); b.side = 0.42; b.to = 0.42; ok(b.tap(Vector2(0.0, 0.5)).what == "miss", "beside the serpent"); b._t += 1.0; ok(b.tap(Vector2(0.4, 0.5)).what == "hit", "on the serpent")
	b = fight(s, 4); b.hp = b.most * 0.5; b.idle = 2.0; b._weak = 9.0; b._blow = 9.0; b.step(0.5); ok(b.hp > b.most * 0.5, "the troll heals"); b.hp = b.most; b.idle = 2.0; b.step(0.5); ok(b.hp <= b.most, "but not beyond its health")
	b = fight(s, 5); b.hp = b.most * 0.6; b.step(0.01); ok(b.shield > 0.0 and b.tap(Vector2.ZERO).what == "dull" and b.helped() == 0.0, "the shield"); b._put("weak", Vector2(0, 0.6), 1.0); b._t += 1.0; ok(b.tap(Vector2.ZERO, b.marks[-1]).what == "weak", "the weak spot goes through")
	b = fight(s, 6); b._blow = 0.0; var blows := 0; for i in 40: if "blow" in b.step(0.05): blows += 1
	ok(blows == 3, "the dragon breathes three times: %d" % blows)
	for w in 12: b = fight(s, w + 1); var r := RandomNumberGenerator.new(); r.seed = w; while not b.over(): b.step(0.05); ok(b.marks.size() < 9 and b.marks.all(func(q: Dictionary) -> bool: return absf(q.at.x) <= 0.5 and q.at.y > 0.1 and q.at.y < 1.0), "rings on the monster")
	ok(not b.won() and b.left == 0.0, "nobody taps: it gets away")


func _pays() -> void:
	var g := fresh(); var s := of(g); var r := g.rules; var arm: Armory = g.feature("armory"); var b := fight(s, 1); ok(s.finish(b).is_empty() and s.charge == 2.0, "nothing before it is over"); b.hp = 0.0; var bank: float = r.bank; var taps := g.feature("siege").click_factor()
	var got := s.finish(b); ok(got.won and r.bank > bank and absf(r.bank - bank - got.gold) <= got.gold * 1e-6 and s.won == 1 and s.charge == 1.0 and got.trophy == "Bandit's club", "paid: %s" % got); ok(s.click_factor() > taps, "taps pay more"); bank = r.bank; ok(s.finish(b).is_empty() and r.bank == bank and s.won == 1, "only once")
	b = fight(s, 1); b.hp = 0.0; ok(s.finish(b).trophy == "", "the trophy only the first time"); b = fight(s, 3); b.left = 0.0; bank = r.bank; got = s.finish(b); ok(not got.won and r.bank == bank and s.won == 2 and s.charge == 1.0, "a loss pays nothing and keeps the monster")
	var many := [0, 0, 0, 0]; for i in 4000: b = fight(s, 1); b.hurt = 1; many[s._chest(b)] += 1
	for i in 4: ok(absf(many[i] / 4000.0 - float(Siege.data.chests[i].weight) / 100.0) < 0.03, "chest %d comes as often as it should: %s" % [i, many])
	b = fight(s, 5); b.hurt = 2; for i in 200: ok(s._chest(b) >= 2, "a large one brings gold")
	b = fight(s, 1); b.hurt = 0; for i in 200: ok(s._chest(b) >= 1, "not hit once: at least silver")
	arm.have.gem = Armory.MOST; b = fight(s, 5); b.hp = 0.0; ok(s.finish(b).won and arm.count("gem") <= Armory.MOST, "a full bag stays full")


func _measure() -> void:
	var g := fresh(); var s := of(g); var rng := RandomNumberGenerator.new(); rng.seed = 3; ok(s.power() < 1.2, "somebody new hits for one")
	# casual: 4 taps a second, half of the rings. keen: 7 and 85 %.
	var far := {}; for q: Array in [["casual", 4.0, 0.5], ["keen", 7.0, 0.85]]:
		var line := []; var last := 0
		for w in range(1, 71): 
			var wins := 0
			for i in 6: wins += int(play(fight(s, w), q[1], q[2], rng))
			line.append(wins)
			if wins >= 3: last = w
		far[q[0]] = last; print(q[0], " wins of 6 by attack: ", line)
		ok(line.slice(0, 4).min() >= 5, "%s: the first four are easy" % q[0])
	ok(far.casual >= 12 and far.casual <= 45 and far.keen > far.casual + 8 and far.keen < 70, "somebody new gets this far: %s" % far)
	var b := fight(s, 1); var t := b.long; play(b, 4.0, 0.5, rng); t -= b.left; ok(t > 4.0 and t < 16.0, "the first takes %.1f s" % t); ok(is_finite(Siege.hp_of(999999)) and Siege.hp_of(999999) < 1e6, "health stays in its measure"); s.won = 999999; ok(s.click_factor() == 2.0, "and so do the taps")
	var chests := 0.0; for q: Dictionary in Siege.data.chests: chests += float(q.weight) / 100.0 * float(q.minutes)
	ok(chests * 60.0 / float(Siege.num.refill) < 0.25, "a day of attacks is less than a quarter of the income: %.2f" % (chests * 60.0 / float(Siege.num.refill)))


func _runner() -> void:
	var g := fresh(); var s := of(g); s.runner = 0.0; ok(not s.due(), "no goblin before the first win"); s.won = 1; ok(s.due(), "now it comes"); s.ran(); ok(not s.due() and s.runner >= 400.0, "not again for a while"); var bank: float = g.rules.bank; var x := s.poke(); ok(x > 0.0 and g.rules.bank > bank, "a tap shakes coins out"); ok(s.catch_() > x * 10.0 and s.caught == 1, "and the sack is worth more")


func _saves() -> void:
	var g := fresh(); var s := of(g); s.charge = 1.4; s.won = 7; s.beaten = {goblin = 2, spider = 1}; s.caught = 3; s.told = true; s.runner = 99.0; g.save(); g = make(); s = of(g); ok(absf(s.charge - 1.4) < 0.01 and s.won == 7 and s.beaten == {goblin = 2, spider = 1} and s.caught == 3 and s.told and absf(s.runner - 99.0) < 2.0, "kept: %s" % s.to_dict())
	var d := read(); for x: Variant in [{charge = -5, won = "x", beaten = [1], caught = -3, told = 1, runner = 1e99}, {charge = 1e300, won = 1e300, beaten = {goblin = -1, nobody = 5, dragon = 2.5}, caught = null, told = "yes", runner = -1}, [], "x", 5, null]:
		var e := d.duplicate(true); var at: Dictionary = e.play; ok(at.has("siege"), "saved under its name"); at.siege = x; write(e); s = of(make()); ok(s.charge >= 0.0 and s.charge <= 2.0 and s.won >= 0 and s.won <= Siege.MOST and s.caught >= 0 and not s.told and s.runner >= 0.0 and s.runner <= 1000.0 and s.beaten.keys().all(func(k: String) -> bool: return k in Siege.data.order and s.beaten[k] > 0), "damaged: %s" % [x])
	d = read(); d.play.erase("siege"); write(d); s = of(make()); ok(s.charge == 1.0 and s.won == 0, "an older save starts with one attack")
