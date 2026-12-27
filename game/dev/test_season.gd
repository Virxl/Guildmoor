extends SceneTree
## Characters from before 1.0 start over: they are set aside, their settings stay, and nothing else is touched.
var n := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func _init() -> void:
	var base := "user://season.json"; var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
	for i in 3: for e in ["", ".bak", ".season1"]: if FileAccess.file_exists(Game.slot_path(base, i) + e): DirAccess.remove_absolute(Game.slot_path(base, i) + e)
	for i in 2:
		var g := Game.new(content); g.path = Game.slot_path(base, i); g.reset(); g.made = true; g.me.name = "Old%d" % i; g.settings.music_vol = 35; g.save(); g.save(); g.let_go()
		for e in ["", ".bak"]: var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Game.slot_path(base, i) + e)); d.erase("season"); d.last_seen = 1000.0 + i; var f := FileAccess.open(Game.slot_path(base, i) + e, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
	var f := FileAccess.open(Game.slot_path(base, 2), FileAccess.WRITE); f.store_string("not a save"); f.close()
	var had := Game.retire(base); ok(Game.retired == 2, "both start over: %d" % Game.retired); ok(int(had.get("music_vol", 0)) == 35, "the settings stay")
	for i in 2: ok(not FileAccess.file_exists(Game.slot_path(base, i)) and not FileAccess.file_exists(Game.slot_path(base, i) + ".bak") and FileAccess.file_exists(Game.slot_path(base, i) + ".season1"), "%d is set aside" % i)
	DirAccess.rename_absolute(Game.slot_path(base, 2), base + ".x"); Game.retired = 0; ok(int(Game.retire(base).get("music_vol", 0)) == 35 and Game.retired == 1, "closed before there is a new character: the settings are still found"); DirAccess.rename_absolute(base + ".x", Game.slot_path(base, 2)); Game.retired = 0
	ok(FileAccess.get_file_as_string(Game.slot_path(base, 2)) == "not a save", "a file that cannot be read is left alone"); ok(Game.characters(base, content) == [null, null, null], "the list is empty")
	var g := Game.new(content); g.path = base; g.reset(); g.made = true; g.me.name = "New"; g.set_up(had); ok(g.settings.music_vol == 35, "and are used"); g.save(); g.let_go(); Game.retired = 0
	ok(Game.retire(base).is_empty() and Game.retired == 0 and FileAccess.file_exists(base), "a new character is never touched"); var back := Game.new(content); back.path = base; ok(back.load_save() and back.me.name == "New", "and can be read"); back.let_go()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
