class_name ClassPage
## Opened from your portrait or settings.

static func build(game: Game, panels: Panels) -> void:
	var c: Dictionary = game.first.maker.classes[game.me.role]
	panels._head(Hud.words.class_page.change)
	var col := Kit.col(8); col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; panels.body.add_child(col)
	var top := Kit.row(12); top.add_child(PageBits.Medal.new("e:" + str(c.emblem), 54.0, PageBits.GOLD))
	var name_ := Kit.text(c.name, 24, Pal.CREAM, "serif"); name_.size_flags_vertical = Control.SIZE_SHRINK_CENTER; top.add_child(name_); col.add_child(top)
	for s: String in [c.raid, c.daily]: col.add_child(Kit.wrap(s, 16, Pal.CREAM))
	if Phone.tall_ and game.prestige_shown(): var r := PageBits.way("Your rank", PrestigePage.rank_name(game, game.rules.rank), func() -> void: panels.open("rebuild")); r.name = "Rank"; col.add_child(r)
