extends SceneTree
## godot --headless --path . --script res://dev/test_raid_worth.gd -- [bosses|skill|luck]     A boss takes as many attacks with its trait as without, for every class, and both talents of a row are worth the same. dev/sim_traits.gd prints more, also for guilds.
const S := preload("res://dev/sim_traits.gd")
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or "bosses" in args:
		for b in 12: for role in 3: var x := S.fight(b, [role], [-1, -1], 3, 16) / S.fight(b, [role], [-1, -1], 2, 16); ok(absf(x - 1.0) < 0.05, "boss %d, class %d: %.3f times the attacks" % [b + 1, role, x])
	for row in 2:
		if not args.is_empty() and not ["skill", "luck"][row] in args: continue
		for b: int in [0, 3]: for role in 3:
			var x := [0, 1].map(func(v: int) -> float: var p := [-1, -1]; p[row] = v; return S.fight(b, [role], p, 3, 60)); ok(absf(x[0] / x[1] - 1.0) < 0.05, "row %d, boss %d, class %d: %s attacks" % [row + 2, b + 1, role, x])
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
