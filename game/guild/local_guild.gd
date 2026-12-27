class_name LocalGuild extends GuildLink
## A clan kept on this PC, inside the character's save. Its only member is the player: nobody is made up. Finding, joining and inviting wait for an online link.


# Between local guilds, keep the same attack balance as the server would.
var rest := {}
func extra() -> Dictionary: return {rest = rest} if not rest.is_empty() else {}
func from_extra(d: Variant) -> void: rest = d.rest if d is Dictionary and d.get("rest") is Dictionary else {}

## This PC keeps the one true copy, so it says what is known. An online link comes here only while the guild is not on the server.
func tick(t: float) -> void: if guild: guild.keep(); super(t)
func can(what: String) -> bool: return what in ["skill", "banner_set", "lantern"] or super(what)
func send(op: String, a: Dictionary, now: float) -> Dictionary:
	if guild == null: return GuildState._no("not_member")
	if op == "banner_set" and not guild.banner_set:        # here this device is the one that knows
		if not Store.shop().owns("banners"): return GuildState._no("no_set")
		if Store.shop().gift_from(guild.id, now) > 0.0: return GuildState._no("set_wait")
	var out := guild.act(me, op, a, now); if op == "banner_set" and out.ok: Store.shop().gave(guild.id, now)
	if op == "leave" and out.ok: kept.append_array(guild.owed.get(me, [])); rest = guild.rest[me]; guild = null
	if out.ok: changed.emit()
	return out
func create(profile: Dictionary, name_: String, colour: int, crest: int, now: float) -> Dictionary:
	if has(): return GuildState._no("already")
	guild = GuildState.found(me, profile, name_, colour, crest, now)
	if not rest.is_empty(): guild.rest_for(me, rest); rest = {}
	changed.emit(); return {ok = true}
