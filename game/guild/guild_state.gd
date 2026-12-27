class_name GuildState extends RefCounted
## One guild (in much of the code and in all files: clan, its name until 0.16) and everything that belongs to all of its members: who they are, the six buildings, the raid, the clan tasks, the weekly chest, the chat, the clan coins and the renown.
## It knows nothing of the rest of the game, holds only real players, and changes through act() alone. Whoever keeps the one true copy runs this file:
## today that is this PC (local_guild.gd), later a server. Every player sends the same requests, and every number that counts is worked out in here.
## Gold never enters: what a player pays depends on their own income, so rewards are given in minutes of it and each game turns them into gold.
## A request may carry a "rid", any text that is new for every request: sent twice, it counts once and gets the same answer. Time is always the server's: weeks begin on Monday 00:00 UTC, days at 00:00 UTC.
## All numbers and words are in guild.json. The design is in CLANS.md.
## Patrols, help with materials, extra weekly chests and raids without a week came with 0.24. They are only there if whoever keeps the true copy knows them: see `rules`.

const LEADER := "leader"
const OFFICER := "officer"
const MEMBER := "member"
const RANKS: Array[String] = [MEMBER, OFFICER, LEADER]
const ENTRY: Array[String] = ["open", "ask", "closed"]      # who may join: anybody, whoever is let in, nobody
const BARS := 3                                              # the three supplies, and the three kinds of gear
const PREPARE := "prepare"
const FIGHT := "fight"
const MOST := 1000000000
const WEEK := 604800.0
const DAY := 86400.0
const MONDAY := 345600.0                                     # the first Monday there was, in seconds since 1970
const SAY := "say"
const CLAN := "clan"                                         # who brought it, when it was a bonus of a clan task
const LOOK: Array[String] = ["skin", "hair", "tint", "hat", "beard", "cloak", "flame", "trim", "paint", "tag", "wear"]
const WEAR := 4782968                                        # what somebody wears is one number: Outfit.packed(), at most 9^6 * 9 - 1
const OWN := {trim = 13, paint = 5, tag = 5}                 # those of them that are bought or earned, and how many there are of each. 0 is none, and so is what this game does not know. A server asks what the player owns: clan_server.gd, _own_looks
const RULES := 3                                             # what this file knows, see `rules`. 3 is 1.0: bosses with a trait, and the talents of the classes
const IN_CHAT: Array[String] = ["joined", "leads", "officer", "level", "start", "won", "chest"]        # what also stands in the chat

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://guild/guild.json"))
static var num: Dictionary = data.numbers

var id := ""
var name := ""
var colour := 0
var crest := 0
var entry := "open"
var made_at := 0.0
var renown := 0
var about := ""                      # one line for those who look for a clan
var pattern := ""                    # of the banner
var patterns: Array = []             # the ones members have bought for the clan
var banner_set := false              # a member has given the guild the set from the shop: three more crests, three patterns and the lights. It stays for good, whoever leaves, and also if the money goes back to the buyer. Nobody is told who it was
var lights := false                  # whether they are on, see lit()
var notice := {}                     # {text, name, at}, or empty
var members := {}                    # id: {name, role, look, rank, joined, seen, points, week_points, coins, owned, title, day, power, worn, can, pace, idle, hits, hits_at, extra, room, talk}
var asked := {}                      # id: {name, role, look, at}: who would like to join
var invited := {}                    # id: {name, by, at}: who may come in whatever `entry` says
var lv: Array[int] = []              # the buildings
var size_ := []                      # how many members the next level of each was counted for
var given := []                      # for each building, who gave how much for the next level
var raid := {}                       # {n, at, stage, size, need, parts, hp, most, damage, hits, quarters, boost}; empty between two raids. Since 0.24 also {level, who = {id: weight}, brought = how much there is of each supply, day}
var raid_week := -1                  # before 0.24: the week in which the last raid was started. Now always -1, so that an older game does not wait for Monday either
var over_at := 0.0                   # since when there is no raid: when the last one was won or called off
var got := {}                        # boss: how many quarters have been paid while it had the level it has now. A raid that is called off and started again does not pay them twice
var last_raid := {}                  # {n, at, gave = {id: {supplies, attacks, damage}}}
var stock := 0                       # supplies of each kind, for every member, that wait for the next raid
var won := {}                        # boss: how often the clan has beaten it
var goals := []                      # the clan tasks: {kind, need, by, done, at, bonus}: done is when it was finished, or 0
var next_goal := 0
var clock := 0.0                    # when it is, as far as the clan knows
var log_ := []                       # newest first: {who, name, what, k, n, at}
var week := -1                       # the week the contributions and the chest belong to
var chest := {n = 0, took = {}}      # the weekly chest: how many tasks are done, and how many of its steps each member has had
var ended := {}                      # the week before, until the server has made the ranking of it: {week, n, who}. Not saved
var medals: Array[int] = [0, 0, 0]   # how often the guild was first, second and third in the weekly ranking
var best := 0                        # its best place in a week, or 0
var ranked_for := -1                 # the last week it has had the reward of
var sums := {tasks = 0, gifts = 0, since = 0.0}        # finished tasks and donations, and since when they are counted
var income_until := 0.0              # the clan has more income until then
var chat := []                       # oldest first: {id, what, who, name, rank, text, k, n, at}. what is "say", or one of IN_CHAT
var chat_next := 1
var answers := {}                    # id: the last requests with a rid and what they were answered: [[rid, answer], ...]
var mail := {}                       # id: what waits for that member: {what, n, kind, minutes, at, damage, hits, supplies, coins, mats, late, roll}
var quiet := {}                      # id: until when they may not write in the chat. It stays when they leave and come back
var barred := {}                     # id: until when somebody who was removed cannot come back, unless they are invited
var rest := {}                       # id: what goes with somebody who has left, to their next guild: see rest_of. Whoever keeps the clan takes it from here at once, like owed
var owed := {}                       # id: what was still waiting for somebody who is no longer a member. Whoever keeps the clan takes it from here at once: it is not saved
var version := 0                     # goes up with every change
var rules := 0                       # what the keeper of the true copy knows. A server from before 0.24 does not say it, so it is 0 there, and then nothing of 0.24 is there either
var patrol := {}                     # {no, n, at, need, by = {id: count}, day, won}: the small fight that is on. n is the place, day the day and won how many of them are done today. need 0: all of them
var wishes := {}                     # id: {day, at, by = {id of a helper: 1}}: who has asked for materials
var rng := RandomNumberGenerator.new()


func _init() -> void: rng.randomize(); _empty()
func _empty() -> void:
	lv.resize(buildings()); lv.fill(0); size_.clear(); given.clear(); for k in buildings(): size_.append(1); given.append({})
static func buildings() -> int: return data.buildings.size()
static func bosses() -> int: return num.bosses.size()
static func total(by: Dictionary) -> int:
	var n := 0
	for k: String in by: n += int(by[k])
	return n
static func week_of(now: float) -> int: return floori((now - MONDAY) / WEEK)
static func week_start(w: int) -> float: return MONDAY + w * WEEK
static func week_left(now: float) -> float: return week_start(week_of(now) + 1) - now


# ---- requests: act() is the only way to change anything. It answers {ok = true, ...}, or {ok = false, why = "a key in guild.json"}

const OPS: Array[String] = ["banner_set", "join", "ask", "cancel", "refuse", "accept", "decline", "invite", "leave", "remove", "promote", "demote", "hand_over", "edit", "profile", "donate", "start", "stop", "supply", "hit", "progress", "take", "say", "unsay", "mute", "unmute", "buy", "title", "chest", "patrol", "wish", "help", "lantern", "light"]
func act(who: String, op: String, a: Dictionary, now: float) -> Dictionary:
	if op not in OPS or who == "": return _no("unknown")
	tick(now)
	if op in ["join", "ask", "cancel", "refuse"]: return call("_" + op, who, a, now)        # from those who are not in it
	if not members.has(who): return _no("not_member")
	var rid := str(a.get("rid", "")).left(40); if rid != "": for q: Array in answers.get(who, []): if q[0] == rid: return q[1].duplicate(true)
	there_(who, now, op not in ["profile", "progress", "take"]); var out: Dictionary = _set_profile(who, a) if op == "profile" else call("_" + op, who, a, now)
	if out.ok:
		version += 1; _sense(now)
		if rid != "" and members.has(who):
			if not answers.has(who): answers[who] = []
			answers[who].append([rid, out.duplicate(true)]); if answers[who].size() > int(num.answers): answers[who].pop_front()
	return out
## Somebody is there. Whether they also play is what their game says: after 15 minutes without a click or a key it calls them idle. Whatever only a person does counts too.
func there_(who: String, now: float, plays := false) -> void:
	var m: Dictionary = members[who]; m.seen = maxf(float(m.seen), now); if plays or not m.idle: m.played = maxf(float(m.played), now)
static func _no(why: String) -> Dictionary: return {ok = false, why = why}


## Found a clan. Whoever does it leads it.
static func found(who: String, profile: Dictionary, name_: String, colour_: int, crest_: int, now: float) -> GuildState:
	var g := GuildState.new(); g.id = "%x%08x" % [int(now), g.rng.randi()]; g.made_at = now; g.name = clean(name_); g.colour = clampi(colour_, 0, 11); g.crest = clampi(crest_, 0, g.crests() - 1)
	if g.name == "": g.name = data.ui.no_name
	g.clock = now; g.over_at = now; g.sums.since = now; g.week = week_of(now); g._add(who, profile, now); g.members[who].rank = LEADER; for i in int(num.goals_at_once): g._new_goal(i, now)
	g.rules = RULES; return g
## Whoever keeps the true copy says what it knows: a server for its guilds, a game for a guild on this PC. Never for a copy that came from a server.
func keep() -> void: if rules < RULES: rules = RULES; version += 1
func knows() -> bool: return rules >= 2
## The bosses fight with their traits, and talents count: see traits().
func knows_traits() -> bool: return rules >= 3
static func clean(s: String) -> String: return plain(s, int(num.name_length))
## One line of plain text: without signs that cannot be seen or that turn the direction of writing, and without towers of accents.
static func plain(s: String, most: int) -> String:
	var out := ""; var marks := 0
	for c in s.left(most * 4):
		var u := c.unicode_at(0); if u in [9, 10, 13]: u = 32; c = " "
		if u < 32 or (u >= 127 and u < 160) or u == 0xad or (u >= 0x200b and u <= 0x200f) or (u >= 0x2028 and u <= 0x202e) or (u >= 0x2060 and u <= 0x206f) or u == 0xfeff or (u >= 0xd800 and u < 0xe000) or u > 0x10ffff: continue
		marks = marks + 1 if u >= 0x300 and u < 0x370 else 0
		if marks < 3 and not (c == " " and (out == "" or out.ends_with(" "))): out += c
	return out.left(most).strip_edges()


# ---- who belongs to it

func leads(who: String) -> bool: return members.has(who) and members[who].rank == LEADER
## Leaders and officers choose the raids and let people in.
func officer(who: String) -> bool: return members.has(who) and members[who].rank != MEMBER
func room() -> int: return int(num.members)
func _profile(a: Dictionary) -> Dictionary: return {name = clean(str(a.get("name", ""))), role = clampi(int(_n(a.get("role"))), 0, 2), look = _look(a.get("look"))}
## Only what is known about a look, as whole numbers: it comes from another player's game.
static func _look(v: Variant) -> Dictionary:
	var out := {}; if v is Dictionary: for k in LOOK: if v.has(k): out[k] = _whole(v[k], WEAR if k == "wear" else 100) if not OWN.has(k) else own_look(k, v[k])
	return out
static func own_look(k: String, v: Variant) -> int: var x := _whole(v); return x if x <= int(OWN[k]) else 0
## Which talents a member has picked for raids: [the row about the skill, the row about luck], each 0 or 1, and -1 for none. Anything else is none.
static func _picks(v: Variant) -> Array:
	return range(2).map(func(i: int) -> int: return int(v[i]) if v is Array and v.size() == 2 and (v[i] is int or v[i] is float) and (v[i] == 0 or v[i] == 1) else -1)
static func _three(v: Variant) -> Array: return range(3).map(func(i: int) -> int: return _whole(v[i], 1000000) if v is Array and i < v.size() else 0)
## What a member has besides who they are. d is an older copy, or empty.
func _own(d: Dictionary) -> Dictionary:
	var x := {week_points = _whole(d.get("week_points")), coins = _whole(d.get("coins")), owned = [], title = "", day = {d = 0, n = {}}, power = _three(d.get("power")), worn = _three(d.get("worn")), picks = _picks(d.get("picks")), can = [], pace = {}, idle = d.get("idle") is bool and d.idle, extra = _whole(d.get("extra"), int(num.extra_most)), charge = _whole(d.get("charge"), int(num.skill_every)), talk = [], back = _whole(d.get("back"), 1), refilled = is_same(d.get("refilled"), true), lamp = _whole(d.get("lamp"), 4096)}        # back: has helped win a raid, in any guild
	if d.get("owned") is Array: for i: Variant in d.owned: if not item(str(i)).is_empty() and str(i) not in x.owned: x.owned.append(str(i))
	if str(d.get("title", "")) in x.owned: x.title = str(d.title)
	if d.get("day") is Dictionary: x.day = {d = _whole(d.day.get("d")), n = _by(d.day.get("n"))}
	if d.get("can") is Array: for k: String in data.goals: if k in d.can: x.can.append(k)
	if d.get("pace") is Dictionary: for k: String in data.goals: if d.pace.has(k): x.pace[k] = clampi(int(_n(d.pace[k])), int(data.goals[k].least), int(data.goals[k].most))
	if d.get("talk") is Array: for t: Variant in d.talk.slice(-int(num.talk)): x.talk.append(_n(t))
	return x
func _add(who: String, a: Dictionary, now: float) -> void:
	var m := _profile(a); m.merge({rank = MEMBER, joined = now, seen = now, played = now, points = 0, hits = float(num.hits), hits_at = now, room = 0, pat = float(num.patrol.hold), pat_at = now}); m.merge(_own({power = a.get("power"), worn = a.get("worn"), picks = a.get("picks"), can = a.get("can"), pace = a.get("pace")})); members[who] = m; if not raid.is_empty() and raid.left.has(who): m.hits = 0.0; m.hits_at = float(raid.left[who])        # somebody who left during this raid does not come back with new attacks
	asked.erase(who); invited.erase(who); barred.erase(who); mail[who] = []; version += 1
	for k in buildings(): if given[k].is_empty(): size_[k] = recent(now)        # nobody has begun on this level yet, so it counts everybody who plays
	for g: Dictionary in goals: if g.by.is_empty() and g.done == 0.0: g.need = _goal_need(g.kind)
	_note(who, "joined", 0, 1, now)
func _join(who: String, a: Dictionary, now: float) -> Dictionary:
	if members.has(who): return _no("already")
	if barred_(who, now): return _no("barred")
	if entry != "open" and not invited.has(who): return _no("ask_first" if entry == "ask" else "closed")
	if members.size() >= room(): return _no("no_room")
	_add(who, a, now); return {ok = true}
func _ask(who: String, a: Dictionary, now: float) -> Dictionary:
	if members.has(who): return _no("already")
	if entry == "closed": return _no("closed")
	if barred_(who, now): return _no("barred")
	if asked.size() >= 50: return _no("no_room")
	asked[who] = _profile(a); asked[who].at = now; version += 1; return {ok = true}
func barred_(who: String, now: float) -> bool: return float(barred.get(who, 0.0)) > now and not invited.has(who)
## They no longer want to join, or do not take the invitation.
func _cancel(who: String, _a: Dictionary, _now: float) -> Dictionary: return _gone_from(asked, who)
func _refuse(who: String, _a: Dictionary, _now: float) -> Dictionary: return _gone_from(invited, who)
func _gone_from(list: Dictionary, who: String) -> Dictionary:
	if not list.erase(who): return _no("not_there")
	version += 1; return {ok = true}
## {who = their player id, name}: the server knows the id to a name.
func _invite(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")).left(64); if not officer(who): return _no("rank")
	if x == "": return _no("not_there")
	if members.has(x): return _no("already_in")
	if asked.has(x): return _accept(who, a, now)
	if members.size() >= room() or invited.size() >= 50: return _no("no_room")
	invited[x] = {name = clean(str(a.get("name", ""))), by = members[who].name, by_id = who, at = now}; return {ok = true}
func _accept(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")); if not officer(who): return _no("rank")
	if not asked.has(x): return _no("not_there")
	if members.size() >= room(): return _no("no_room")
	_add(x, asked[x], now); return {ok = true}
func _decline(who: String, a: Dictionary, _now: float) -> Dictionary:
	if not officer(who): return _no("rank")
	return {ok = true} if asked.erase(str(a.get("who", ""))) else _no("not_there")
func _leave(who: String, _a: Dictionary, now: float) -> Dictionary:
	if leads(who) and members.size() > 1:        # somebody has to lead: the highest rank, and of those whoever has been here longest
		var next := ""
		for x: String in members: if x != who and (next == "" or RANKS.find(members[x].rank) > RANKS.find(members[next].rank) or (members[x].rank == members[next].rank and members[x].joined < members[next].joined)): next = x
		members[next].rank = LEADER; _note(next, "leads", 0, 1, now)
	_gone(who, now); rest[who].left = 1; return {ok = true}
func _remove(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")); if not members.has(x) or x == who: return _no("not_there")
	if RANKS.find(members[who].rank) <= RANKS.find(members[x].rank): return _no("rank")
	_gone(x, now); barred[x] = now + DAY; if barred.size() > 100: barred.erase(barred.keys()[0])
	return {ok = true}
## What they gave stays. Whatever nobody has to do any more is not asked for either. What they have earned and not collected yet, a weekly chest too, is still theirs: owed.
func _gone(who: String, now: float) -> void:
	if chests(who) > 0: _give_chests(who, now, true)
	if not mail.get(who, []).is_empty(): owed[who] = owed.get(who, []) + mail[who].filter(func(m: Dictionary) -> bool: return m.what != "rank")        # that one only tells of coins, and those stay behind
	if not raid.is_empty(): raid.left[who] = now - _back(who, now) * float(num.hit_every)
	rest[who] = rest_of(who, now); _note(who, "left", 0, 1, now); members.erase(who); mail.erase(who); answers.erase(who)        # chest.took stays: whoever comes back in the same week does not get the same chests again
	for g: Dictionary in goals: if g.done == 0.0 and not members.is_empty(): g.need = mini(int(g.need), maxi(_goal_need(g.kind), total(g.by) + 1))        # a task never asks for the part of somebody who has left
	for k in buildings(): size_[k] = clampi(size_[k], 1, maxi(1, members.size())); _built(k, now)
## Attacks belong to the player and not to the guild: leaving one and joining or founding another brings no new ones.
func rest_of(who: String, now: float) -> Dictionary:
	var m: Dictionary = members[who]; return {hits = _back(who, now), pat = pat(who, now), at = now, room = int(m.room), extra = int(m.extra), charge = int(m.charge), day = m.day.duplicate(true), back = int(m.back), refilled = m.refilled}
func rest_for(who: String, v: Variant) -> void:
	if not members.has(who) or not v is Dictionary: return
	var m: Dictionary = members[who]; var at := minf(_n(v.get("at")), clock); m.hits = clampf(_n(v.get("hits")), 0.0, float(num.hits) + float(num.hits_more)); m.hits_at = at; m.pat = clampf(_n(v.get("pat")), 0.0, float(num.patrol.hold)); m.pat_at = at
	m.room = _whole(v.get("room"), int(num.hits_more)); m.extra = _whole(v.get("extra"), int(num.extra_most)); m.charge = _whole(v.get("charge"), int(num.skill_every))
	m.back = maxi(int(m.back), _whole(v.get("back"), 1)); m.refilled = m.refilled or is_same(v.get("refilled"), true)
	if v.get("day") is Dictionary: m.day = {d = _whole(v.day.get("d")), n = _by(v.day.get("n"))}
	version += 1
func _promote(who: String, a: Dictionary, now: float) -> Dictionary: return _set_rank(who, str(a.get("who", "")), OFFICER, now)
func _demote(who: String, a: Dictionary, now: float) -> Dictionary: return _set_rank(who, str(a.get("who", "")), MEMBER, now)
func _set_rank(who: String, x: String, to: String, now: float) -> Dictionary:
	if not leads(who): return _no("rank")
	if not members.has(x) or x == who: return _no("not_there")
	if to == OFFICER and members[x].rank != OFFICER: _note(x, "officer", 0, 1, now)
	members[x].rank = to; return {ok = true}
func _hand_over(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")); if not leads(who): return _no("rank")
	if not members.has(x) or x == who: return _no("not_there")
	members[who].rank = OFFICER; members[x].rank = LEADER; _note(x, "leads", 0, 1, now); return {ok = true}
## Whoever keeps the true copy has made sure that this member bought the set and may give it now: server/store.gd, or play/store.gd for a guild on this PC. The rules cannot know that.
func _banner_set(_who: String, _a: Dictionary, now: float) -> Dictionary:
	if banner_set: return _no("has_set")
	banner_set = true; lights = true; _note("", "banner", 0, 1, now); return {ok = true}
## So many crests there are to choose from: the first ones are for everybody.
func crests() -> int: return data.crests.size() if banner_set else int(data.banner_set.free_crests)
## The patterns to choose from, besides none.
func cuts() -> Array: return patterns + (data.banner_set.patterns.map(func(x: Dictionary) -> String: return x.id) if banner_set else [])
static func of_set(x: String) -> bool: return data.banner_set.patterns.any(func(p: Dictionary) -> bool: return p.id == x)
static func cut_name(x: String) -> String:
	for p: Dictionary in data.banner_set.patterns: if p.id == x: return p.name
	return str(item(x).get("name", ""))
func lit() -> bool: return banner_set and lights
## Without the set, as for a guild that comes from somebody's PC and whose set the server cannot confirm.
func no_set() -> void:
	banner_set = false; lights = false; crest = mini(crest, crests() - 1); if of_set(pattern): pattern = ""
## A game from before 0.24 shows the last old crest and plain cloth instead of those of the set, and sends that back when its leader changes something else. Then the banner stays as it is. A newer one always says "lights".
func _older(a: Dictionary, k: String) -> bool: return banner_set and not a.has("lights") and ((k == "crest" and crest >= int(data.banner_set.free_crests) and int(_n(a.get("crest"))) == int(data.banner_set.free_crests) - 1) or (k == "pattern" and of_set(pattern) and str(a.get("pattern", "")) == ""))
## The leader changes everything, officers only the notice.
func _edit(who: String, a: Dictionary, now: float) -> Dictionary:
	if not officer(who) or (not leads(who) and a.keys().any(func(k: Variant) -> bool: return str(k) not in ["notice", "rid"])): return _no("rank")
	if not banner_set and (int(_n(a.get("crest"))) in range(crests(), data.crests.size()) or of_set(str(a.get("pattern", "")))): return _no("need_set")
	if a.has("name"):
		var s := clean(str(a.name)); if s == "": return _no("no_name")
		name = s
	if a.has("about"): about = plain(str(a.about), int(num.about))
	if a.has("notice"): var s := plain(str(a.notice), int(num.notice)); notice = {} if s == "" else {text = s, name = members[who].name, at = now}
	var keep_crest := _older(a, "crest"); if a.has("pattern") and (str(a.pattern) == "" or str(a.pattern) in cuts()) and not _older(a, "pattern"): pattern = str(a.pattern)
	if banner_set and a.has("lights"): lights = is_same(a.lights, true)
	colour = clampi(int(_n(a.get("colour", colour))), 0, 11); crest = crest if keep_crest else clampi(int(_n(a.get("crest", crest))), 0, crests() - 1); if str(a.get("entry")) in ENTRY: entry = str(a.entry)
	return {ok = true}
## Your name, look or strength have changed, what you could do for a task, or you may save up more attacks.
func _set_profile(who: String, a: Dictionary) -> Dictionary:
	var m: Dictionary = members[who]; var p := _profile(a); p.role = m.role; if p.name == "": p.name = m.name
	m.merge(p, true); m.room = clampi(int(_n(a.get("room"))), 0, int(num.hits_more)); var x := _own({power = a.get("power"), worn = a.get("worn"), picks = a.get("picks"), can = a.get("can"), pace = a.get("pace"), idle = a.get("idle")}); for k in ["power", "worn", "picks", "can", "pace", "idle"]: m[k] = x[k]
	if not m.idle: m.played = maxf(float(m.played), float(m.seen))
	return {ok = true}


# ---- the buildings. A level needs a number of donations for every member there is, and it does not matter who gives them

static func top_level() -> int: return num.need.size()
func full(k: int) -> bool: return lv[k] >= top_level()
func need(k: int) -> int: return int(num.need[mini(lv[k], top_level() - 1)]) * int(size_[k])
func have(k: int) -> int: return total(given[k])
func levels() -> int: return lv.reduce(func(a: int, b: int) -> int: return a + b, 0)
func _donate(who: String, a: Dictionary, now: float) -> Dictionary:
	var k := int(_n(a.get("k"), -1)); if k < 0 or k >= buildings(): return _no("unknown")
	if full(k): return _no("full")
	given[k][who] = int(given[k].get(who, 0)) + 1; _earn(who, "donate"); _note(who, "gave", k, 1, now); sums.gifts = mini(MOST, int(sums.gifts) + 1); _count("donate", who, 1, now); return {ok = true, up = _built(k, now)}
func _built(k: int, now: float) -> bool:
	if full(k) or have(k) < need(k): return false
	lv[k] += 1; given[k] = {}; size_[k] = recent(now); _renown(int(num.renown_building), now); _note("", "built", k, lv[k], now); return true
## What building k multiplies by.
func bonus(k: int, more := 0) -> float: var b: Dictionary = data.buildings[k]; return pow(float(b.times), lv[k] + more) if b.has("times") else 1.0 + (lv[k] + more) * float(b.add) / 100.0


# ---- renown: the clan earns it together, and every level raises everybody's income and lets the clan fight stronger bosses

static func renown_for(level_: int) -> int:
	var x := 0.0
	for i in range(1, level_): x += float(num.level_first) + float(num.level_step) * (i - 1)
	return int(x)
func level() -> int:
	var l := 1
	while l < int(num.level_most) and renown >= renown_for(l + 1): l += 1
	return l
## How far it is from this level to the next, from 0 to 1.
func level_share() -> float: var l := level(); return 1.0 if l >= int(num.level_most) else (renown - renown_for(l)) / float(renown_for(l + 1) - renown_for(l))
func level_factor() -> float: return pow(float(num.level_times), level() - 1)
func _renown(n: int, now: float) -> void:
	var l := level(); renown = mini(MOST, renown + n)
	if level() > l: _note("", "level", 0, level(), now)


# ---- the raid. The clan picks a boss and everybody attacks it until it falls. Meanwhile they bring three supplies, which make all attacks stronger. Then the next one can start.
# Nothing about it goes by the calendar. What it takes is attacks, and those come back one by one for each member, so nobody gets more out of many short raids.
# A boss the guild has beaten comes back stronger. (Before 0.24 there was one raid a week, and the supplies came first: what is marked "old" is for a guild on a server from then.)

static func boss(n: int) -> Dictionary: return num.bosses[n]
func unlocked(n: int) -> bool: return n >= 0 and n < bosses() and level() >= int(boss(n).level)
## Old: seconds until the clan may start its next raid, 0 if that is now.
func next_raid(now: float) -> float: return 0.0 if knows() or raid_week < week_of(now) else week_start(raid_week + 1) - now
## Old: whether the raid of this week was won. If not, and there is none, somebody has called it off.
func raid_won() -> bool: return not last_raid.is_empty() and week_of(float(last_raid.at)) >= raid_week
## How many members have played in the last three days. A raid and a new hall level count these, so that nobody has to do the part of somebody who has stopped.
func recent(now: float) -> int: return maxi(1, members.values().filter(func(m: Dictionary) -> bool: return now - float(m.played) < float(num.recent)).size())
## Leaders and officers start the raids. If there has been none for twelve hours any member can, and always if none of them has played for three days: a clan does not stand still.
func may_start(who: String, now: float) -> bool: return officer(who) or (members.has(who) and knows() and free_in(now) <= 0.0) or (members.has(who) and not members.keys().any(func(x: String) -> bool: return officer(x) and now - float(members[x].played) < float(num.recent)))
func _start(who: String, a: Dictionary, now: float) -> Dictionary:
	var n := int(_n(a.get("n"), -1)); if not may_start(who, now): return _no("rank")
	if not raid.is_empty(): return _no("raid_on")
	if next_raid(now) > 0.0: return _no("this_week")
	if not unlocked(n): return _no("locked")
	if knows(): _start_now(n, now)
	else: _start_old(n, now)
	_note(who, "start", n, 1, now); var had := stock; stock = 0; if had > 0: _supplies(had, now)
	return {ok = true}
func _start_old(n: int, now: float) -> void:
	var size := recent(now); var b := boss(n); var most := float(b.hp) * size; raid_week = week_of(now)
	raid = {n = n, at = now, stage = PREPARE, size = size, need = int(b.supplies) * size, parts = [{}, {}, {}], hp = most, most = most, damage = {}, hits = {}, quarters = 0, boost = 0, roles = {}, left = {}, open = 0, spot = {}}
## Seconds until any member can start a raid, not only the leader and the officers.
func free_in(now: float) -> float: return maxf(0.0, over_at + float(num.raid.pick_free) * 3600.0 - now)
func _start_now(n: int, now: float) -> void:
	raid = {n = n, at = now, stage = FIGHT, size = 1, need = 1, parts = [{}, {}, {}], hp = 1.0, most = 1.0, damage = {}, hits = {}, quarters = 0, boost = 0, roles = {}, left = {}, open = 0, spot = {}, level = boss_level(n), who = {}, brought = [0, 0, 0], day = floori(now / DAY)}
	if knows_traits(): raid.merge({traits = 1, picks = {}, today = {}, today_on = floori(now / DAY), more = {}})
	_gather_round(now); _resize()

## A boss is one level higher for every time the guild has beaten it.
func boss_level(n: int) -> int: return 1 + int(won.get(str(n), 0))
## Its health for one member of full strength.
static func hp_each(n: int, level_: int) -> float: return float(num.raid.hp[n]) * pow(float(num.raid.rise), mini(level_ - 1, 300))
## So many plain attacks one member needs at the least, however strong they are: nobody runs through easy bosses. 0 is no limit, for the first raid of a guild.
static func least_hits(n: int, level_: int) -> int:
	var x := int(num.raid.least[n]); if level_ < 2: return x
	x = maxi(x, int(num.raid.least_later)); return x + mini(int(num.raid.least_more), int(num.raid.least_level) * (level_ - 1))
## What a win pays: all of it the first time, then a part that grows with the level of the boss.
static func pay_share(level_: int) -> float: return 1.0 if level_ < 2 else minf(1.0, (float(num.raid.later) + float(num.raid.later_level) * (level_ - 1)) / 100.0)
## Guild coins and materials are the same for every boss at its first win. After that the easier ones give less, or they would give the most for an attack.
static func pay_things(n: int, level_: int, many: int) -> int: return many if level_ < 2 else maxi(1, roundi(many * pay_share(level_) * num.raid.least[maxi(1, n)] / num.raid.least[-1]))
static func raid_renown(n: int, level_: int) -> int: return roundi(int(boss(n).renown) * (pay_share(level_) if level_ > 0 else 1.0))
## The level of the boss of this raid, and for one on an old server 0: there bosses have none.
func raid_level() -> int: return int(raid.get("level", 0))
func raid_share() -> float: return pay_share(raid_level()) if raid_level() > 0 else 1.0

## Who a raid is made for: everybody who has played in the last three days, each with what an attack of theirs can do to this boss beside the strongest, but never less than raid.weight. Nobody can do more than most_damage, so somebody very strong does not make the others count for less than they do.
func _gather_round(now: float) -> void:
	for x: String in members: if now - float(members[x].played) < float(num.recent): raid.who[x] = 1.0
	if raid.who.is_empty(): for x: String in here(): raid.who[x] = 1.0
	for x: String in raid.who.keys(): raid.who[x] = _weight(x)
## What a raid on boss n would take if it began now: [health, how many of each supply].
func asks_for(n: int, now: float) -> Array:
	var x := members.values().filter(func(m: Dictionary) -> bool: return now - float(m.played) < float(num.recent)).map(func(m: Dictionary) -> float: return could(m.power, n)); if x.is_empty(): x = [1.0]
	var most: float = x.max(); return [hp_each(n, boss_level(n)) * (health_of(n, x.size()) if knows_traits() else 1.0) * x.reduce(func(a: float, d: float) -> float: return a + (clampf(d / most, float(num.raid.weight), 1.0) if most > 0.0 else 1.0), 0.0), int(num.raid.supplies[n]) * x.size()]
func _weight(who: String, gear := []) -> float:
	var plain := func(x: Array) -> float: return minf(most_damage(raid.n, raid_level()), damage_of(x, raid.n) * bonus(int(num.yard)))        # against the weakness it begins with: a boss that changes its own does not grow
	var most := 0.0; for x: String in members: if x == who or raid.who.has(x): most = maxf(most, plain.call(members[x].power))
	return snappedf(clampf(plain.call(members[who].power if gear.is_empty() else gear) / most, float(num.raid.weight), 1.0), 0.001) if most > 0.0 else 1.0
## Health and supplies follow who is counted. How much of both is done, in percent, stays the same.
func _resize() -> void:
	var sum := 0.0; for x: String in raid.who: sum += float(raid.who[x])
	var most := minf(1e300, hp_each(raid.n, raid.level) * tough() * maxf(float(num.raid.weight), sum)); raid.hp = clampf(float(raid.hp) / float(raid.most) * most, most * 1e-6, most); raid.most = most
	var need_ := maxi(1, int(num.raid.supplies[raid.n]) * raid.who.size()); for b in BARS: raid.brought[b] = need_ if int(raid.brought[b]) >= int(raid.need) else mini(need_ - 1, roundi(int(raid.brought[b]) * need_ / float(raid.need)))
	raid.size = maxi(1, raid.who.size()); raid.need = need_
## Somebody who was not counted when it began, and now takes part. And whoever attacks much stronger than they were counted, counts for that: nobody makes a raid small by taking off their equipment before it.
func _count_in(who: String, gear := []) -> void:
	if raid.is_empty() or not raid.has("who"): return
	# If everyone was away at the daily check, this is the first contribution back.
	if int(raid.day) < floori(clock / DAY):
		raid.who.clear(); raid.who[who] = 1.0; raid.day = floori(clock / DAY); _resize(); return
	var x := _weight(who, gear); if raid.who.has(who) and (gear.is_empty() or x <= float(raid.who[who]) * 1.05): return
	raid.who[who] = x; _resize()
## Once a day whoever has left, or has not played for three days, is no longer counted. What they did stays, they are paid for it, and they count again when they come back. And a raid from before 0.24 becomes one of now: nothing is lost, and as much of it is done as before.
func _raids(now: float) -> void:
	if raid_week != -1: raid_week = -1; version += 1
	if over_at <= 0.0 or over_at > now: over_at = minf(now, maxf(made_at, float(last_raid.get("at", 0.0)))) if over_at <= 0.0 else now; version += 1
	if raid.is_empty(): return
	var day := floori(now / DAY)
	if raid.stage != FIGHT or not raid.has("who"):
		if not raid.has("brought"): raid.brought = range(BARS).map(func(b: int) -> int: return part(b))
		raid.stage = FIGHT; raid.level = boss_level(raid.n); raid.who = {}; raid.day = day; _gather_round(now); _resize(); if int(raid.quarters) > 0: got[str(raid.n)] = int(raid.quarters)
		version += 1; return
	if int(raid.day) == day: return
	if int(raid.day) > day: raid.day = day; version += 1; return        # a clock was ahead
	var stay: Array = raid.who.keys().filter(func(x: String) -> bool: return members.has(x) and now - float(members[x].played) < float(num.recent)); if stay.is_empty(): return        # retry once somebody is back
	raid.day = day; version += 1
	if stay.size() == raid.who.size(): return
	for x: String in raid.who.keys(): if x not in stay: raid.who.erase(x)
	_resize()

## How much of the supplies is there, from 0 to 1.
func gathered() -> float: return 0.0 if raid.is_empty() else range(BARS).reduce(func(a: float, b: int) -> float: return a + part(b) / float(raid.need), 0.0) / BARS
## Supplies can be brought now.
func gathering() -> bool: return not raid.is_empty() and (raid.stage == PREPARE or raid.has("who")) and gathered() < 1.0
## What the supplies that are there do for every attack.
func supply_factor() -> float: return 1.0 if raid.is_empty() or not raid.has("who") else float(num.raid.supply_least) + (1.0 - float(num.raid.supply_least)) * gathered()
## The most a plain attack can take from a boss: see least_hits. What makes a single attack special, like a critical hit, comes on top.
static func most_damage(n: int, level_: int) -> float: var x := least_hits(n, level_) if level_ > 0 else 0; return hp_each(n, level_) / x if x > 0 else INF


## What a plain attack on boss n would do in the next raid, once all supplies are there.
func could(gear: Array, n: int, weak_ := -1) -> float: return minf(most_damage(n, boss_level(n)), damage_of(gear, n, weak_) * bonus(int(num.yard)))
## So many of these attacks it takes for one member's part of boss n, critical hits counted in.
func tries(gear: Array, n: int) -> float: return hp_each(n, boss_level(n)) / maxf(1.0, could(gear, n) * (1.0 + float(num.critical) * (float(num.critical_times) - 1.0)))


func _stop(who: String, _a: Dictionary, now: float) -> Dictionary:
	if not officer(who): return _no("rank")
	if raid.is_empty(): return _no("no_raid")
	if raid.quarters == 0: raid_week = -1        # nothing has been paid for it, so another can take its place
	_note(who, "stop", raid.n, 1, now); raid = {}; over_at = now; return {ok = true}
## How many there are of supply b. Who brought them stands in raid.parts.
func part(b: int) -> int: return 0 if raid.is_empty() else mini(raid.need, int(raid.brought[b]) if raid.has("brought") else total(raid.parts[b]))
## So many of each supply for every member, from a clan task. Without a raid they wait for one.
func _supplies(n: int, now: float) -> void:
	if raid.is_empty(): stock = mini(int(num.stock_most), stock + n); return
	if not gathering(): return
	for b in BARS: var x := mini(n * int(raid.size), int(raid.need) - part(b)); if x > 0: _put(CLAN, b, x)
	_gathered(now)
## A supply for the raid. Your own class brings two at a time.
func _supply(who: String, a: Dictionary, now: float) -> Dictionary:
	var b := int(_n(a.get("b"), -1)); if b < 0 or b >= BARS: return _no("unknown")
	if raid.is_empty() or (raid.stage != PREPARE and not raid.has("who")): return _no("no_raid")
	if part(b) >= int(raid.need): return _no("full")
	_count_in(who)
	var n := mini(int(num.supply_own) if role_of(who) == b else 1, int(raid.need) - part(b)); _role(who); _bring(who, b, n, now); _count("supply", who, n, now); return {ok = true, n = n, fight = raid.stage == FIGHT}
## Your class for this raid is the one you had when you first helped. Changing it later does not double another supply.
func role_of(who: String) -> int: return int(raid.roles[who]) - 1 if not raid.is_empty() and raid.roles.has(who) else int(members[who].role)
func _role(who: String) -> void:
	if not raid.roles.has(who): raid.roles[who] = int(members[who].role) + 1        # counted from 1, because a 0 is not kept
	if raid.has("picks") and not raid.picks.has(who): raid.picks[who] = members[who].picks.duplicate()
func _put(who: String, b: int, n: int) -> void:
	raid.parts[b][who] = int(raid.parts[b].get(who, 0)) + n; if raid.has("brought"): raid.brought[b] = int(raid.brought[b]) + n
func _bring(who: String, b: int, n: int, now: float) -> void:
	_count_in(who); n = mini(n, int(raid.need) - part(b)); if n <= 0: return
	_put(who, b, n); _earn(who, "supply"); _note(who, "supply", b, n, now); _gathered(now)
func _gathered(now: float) -> void:
	if raid.has("who"): return
	if range(BARS).all(func(x: int) -> bool: return part(x) >= int(raid.need)): raid.stage = FIGHT; _note("", "fight", raid.n, 1, now); for x: String in members: members[x].hits = float(hits_most(x)); members[x].hits_at = now
func hits_most(who: String) -> int: return int(num.hits) + int(members[who].room)
## Attacks come back one by one, whether you play or not.
func _back(who: String, now: float) -> float: var m: Dictionary = members[who]; return minf(hits_most(who), maxf(0.0, float(m.hits)) + maxf(0.0, now - float(m.hits_at)) / float(num.hit_every))
## With the extra ones from clan tasks, which are more than you can save up otherwise.
func hits(who: String, now: float) -> float: return _back(who, now) + int(members[who].extra)
func next_hit(who: String, now: float) -> float: var h := _back(who, now); return 0.0 if h >= hits_most(who) else (1.0 - fmod(h, 1.0)) * float(num.hit_every)
## What gear is worth against this boss. Every 5 in one kind of gear multiply what that kind does, 25 by 1.25. (Until 0.17 only every 25 did, so most training was hardly felt.)
static func gear_worth(x: int) -> float: return x * pow(float(num.gear_times), mini(x / int(num.gear_every), 2000))
static func damage_of(gear: Array, n: int, weak_ := -1) -> float:
	var sum := 0.0; var w: Array = num.weak[int(boss(n).weak) if weak_ < 0 else weak_]
	for b in BARS: sum += gear_worth(clampi(int(_n(gear[b])), 0, 1000000)) * float(w[b])
	return sum
func _plain(gear: Array) -> float: return minf(most_damage(raid.n, raid_level()), damage_of(gear, raid.n, weakness()) * bonus(int(num.yard)))
## Supplies and the bonuses of clan tasks help everybody, also those whose attacks do as much as one may.
func damage(gear: Array) -> float: return _plain(gear) * (1.0 + raid_bonus()) * supply_factor()
func at_most(gear: Array) -> bool: return _plain(gear) >= most_damage(raid.n, raid_level()) * 0.999
## The share clan tasks have added to everybody's damage, until this raid is won: 0.06 is 6% more. _hit() counts it already.
func raid_bonus() -> float: return 0.0 if raid.is_empty() else int(raid.boost) / 100.0


# ---- what makes a boss its own: numbers.bosses says which trait each has and at what share of its health the next one takes its place, numbers.traits what they do.
# "eyes": weak spots show more often and are worth more. "colour": the boss is weak to the next strength at every step. "stone": plain attacks do less and skills more. "cracked": more critical hits. "together": more damage for every member who attacked today.
# A boss whose trait helps the guild has more health, so that it takes about as many attacks as it did without. A raid that began under older rules has no trait and no talents, and ends as it began.

func traits() -> bool: return not raid.is_empty() and raid.has("traits")
## How many steps of its health the boss of this raid has behind it.
func stage() -> int: return 0 if not traits() else boss(raid.n).at.filter(func(x: float) -> bool: return float(raid.hp) < float(raid.most) * x).size()
func trait_() -> String: return str(boss(raid.n).trait[stage()]) if traits() else ""
## What it is weak to now.
func weakness() -> int: return (int(boss(raid.n).weak) + (stage() if trait_() == "colour" else 0)) % BARS
static func health_of(n: int, many: int) -> float: return float(boss(n).health) * (1.0 + _more_together(ceili(many * float(num.traits.together.share))) if "together" in boss(n).trait else 1.0)
func tough() -> float: return health_of(raid.n, raid.who.size()) if traits() else 1.0
static func _more_together(many: int) -> float: var t: Dictionary = num.traits.together; return minf(float(t.most), float(t.first) + float(t.each) * (many - 1)) / 100.0 if many > 0 else 0.0
## How many members have attacked today, and who if they attack now.
func fighters(who := "") -> int:
	if not traits(): return 0
	var today_: Dictionary = raid.today if int(raid.today_on) == floori(clock / DAY) else {}; return today_.size() + int(who != "" and not today_.has(who))
## What the trait makes of an attack of this member. A Knight's skill breaks stone: it lands in full, and so do the attacks it helps.
func trait_factor(who: String, skill := false) -> float:
	match trait_():
		"stone": return 1.0 if opened() > 0 and not skill or skill and role_of(who) == 2 else float(num.traits.stone["skill" if skill else "plain"])
		"together": return 1.0 + _more_together(fighters(who))
	return 1.0

## The talents this member has in this raid: those they had when they first helped, like the class.
func picks_of(who: String) -> Array:
	if raid.is_empty(): return members[who].picks if knows_traits() else [-1, -1]
	return raid.picks.get(who, members[who].picks) if raid.has("picks") else [-1, -1]
## So many plain attacks charge the skill.
func skill_every(who: String) -> int: return int(num.talent.every) if picks_of(who)[0] == 0 else int(num.skill_every)
## What the skill of a class does in numbers: how many times the damage, or for a Knight [how many attacks, how many percent more].
static func skill_times(role: int, pick: int) -> float: return float(num.talent["mage" if role == 1 else "ranger"]) if pick == 1 else float(num["skill_mage" if role == 1 else "skill_ranger"])
static func skill_opens(pick: int) -> Array: return [int(num.talent.quick_hits), int(num.talent.quick_more)] if pick == 0 else [int(num.open_hits), int(num.talent.open_more if pick == 1 else num.open_more)]
func critical_of(who: String) -> float: return (float(num.talent.critical) if picks_of(who)[1] == 1 else float(num.critical)) + (float(num.traits.cracked.critical) if trait_() == "cracked" else 0.0)
## In percent: how often a weak spot shows after a plain attack, and how much more an attack on it does.
func spot_chance(who: String) -> int: return int(num.spot_chance) * (int(num.talent.spot_times) if picks_of(who)[1] == 0 else 1) * (int(num.traits.eyes.times) if trait_() == "eyes" else 1)
func spot_more() -> int: return int(num.traits.eyes.more) if trait_() == "eyes" else int(num.spot_more)


## The special attack of a class. Every plain attack charges it by one, at skill_every it is ready, and it takes an attack like any other. A game asks for it with how = "skill"; whether it is ready is counted here.
## Ranger: does skill_ranger times the damage. Mage: every strength counts skill_mage times, whatever the boss resists. Knight: the next attacks of the guild, open_hits of them, do open_more percent more. A talent changes these: see skill_times and skill_opens.
func charge(who: String) -> int: return mini(skill_every(who), int(members[who].charge))
func charged(who: String) -> bool: return charge(who) >= skill_every(who)
## So many of the next attacks do more damage, because of a Knight. raid.more says how many of them do more than usual: {percent: how many}. The strongest are used first.
func opened() -> int: return 0 if raid.is_empty() else int(raid.get("open", 0))
func open_more() -> int: return raid.get("more", {}).keys().reduce(func(a: int, k: String) -> int: return maxi(a, int(k)), int(num.open_more))
## So many of the next attacks do just as much more as the next one.
func opened_alike() -> int: return int(raid.get("more", {}).get(str(open_more()), opened())) if opened() > 0 else 0
func open_bonus() -> float: return 1.0 + open_more() / 100.0 if opened() > 0 else 1.0
func _close_one() -> void:
	var k := str(open_more()); raid.open = maxi(0, opened() - 1); if raid.get("more", {}).has(k): _less(k)
func _open(how: Array) -> void:
	raid.open = mini(int(num.open_most), opened() + int(how[0])); if int(how[1]) == int(num.open_more): return
	raid.more[str(how[1])] = int(raid.more.get(str(how[1]), 0)) + int(how[0]); while total(raid.more) > opened(): _less(raid.more.keys().reduce(func(a: String, b: String) -> String: return b if int(b) < int(a) else a))
func _less(k: String) -> void:
	raid.more[k] = int(raid.more[k]) - 1; if raid.more[k] < 1: raid.more.erase(k)
func skill_damage(gear: Array, role: int, pick := -1) -> float:
	if role == 1: return minf(most_damage(raid.n, raid_level()), gear.reduce(func(sum: float, x: Variant) -> float: return sum + gear_worth(clampi(int(_n(x)), 0, 1000000)), 0.0) * bonus(int(num.yard))) * (1.0 + raid_bonus()) * supply_factor() * skill_times(1, pick)
	return damage(gear) * (skill_times(0, pick) if role == 0 else 1.0)
## After some plain attacks the boss shows a weak spot to this member, and one attack with how = "spot" does spot_more percent more. When it shows follows from the raid and the number of the attack, so that no game can choose it.
func spot(who: String) -> bool: return not raid.is_empty() and raid.get("spot", {}).has(who)
func _shows(who: String) -> bool: return _roll_of(["spot", int(raid.at), who, int(raid.hits[who])]) % 100 < spot_chance(who)
## So does whether an attack is critical.
func _lucky(what: Array, chance := float(num.critical)) -> bool: return _roll_of(["lucky"] + what) % 10007 < chance * 10007.0
func hit_lucky(who: String) -> bool: return _lucky(["hit", int(raid.at), who, int(raid.hits.get(who, 0))], critical_of(who))
func pat_lucky(who: String) -> bool: return _lucky(["patrol", int(patrol.no), who, int(patrol.by.get(who, 0))])
func _hit(who: String, a: Dictionary, now: float) -> Dictionary:
	if raid.is_empty() or raid.stage != FIGHT: return _no("no_raid")
	var h := hits(who, now); if h < 1.0: return _no("no_hits")
	if not a.get("gear") is Array or a.gear.size() != BARS: return _no("unknown")
	_count_in(who, a.gear); h = _back(who, now); if h < 1.0: members[who].extra = int(members[who].extra) - 1
	_role(who); members[who].hits = h - 1.0 if h >= 1.0 else h; members[who].hits_at = now; var lucky := hit_lucky(who); var m: Dictionary = members[who]; var how := str(a.get("how", "")); if not (how == "skill" and charged(who) or how == "spot" and spot(who)): how = ""        # what is not there is a plain attack
	var role := role_of(who); var pick: int = picks_of(who)[0]; var x := (skill_damage(a.gear, role, pick) if how == "skill" else damage(a.gear) * (1.0 + spot_more() / 100.0 if how == "spot" else 1.0)) * trait_factor(who, how == "skill") * open_bonus()
	x = minf(maxf(1.0, x * (float(num.critical_times) if lucky else 1.0)), float(raid.hp)); _close_one(); m.charge = 0 if how == "skill" else mini(skill_every(who), charge(who) + 1); if how == "skill" and role == 2: _open(skill_opens(pick))
	if how == "spot": raid.spot.erase(who)
	if traits():
		if int(raid.today_on) != floori(now / DAY): raid.today = {}; raid.today_on = floori(now / DAY)
		raid.today[who] = 1
	raid.hp = maxf(0.0, float(raid.hp) - x); if raid.hp < float(raid.most) * 1e-9: raid.hp = 0.0
	raid.damage[who] = float(raid.damage.get(who, 0.0)) + x; raid.hits[who] = int(raid.hits.get(who, 0)) + 1; _earn(who, "hit"); _note(who, "skill" if how == "skill" else "hit", role if how == "skill" else int(raid.n), 1, now); _count("hit", who, 1, now)
	var out := {ok = true, damage = x, critical = lucky, won = false, how = how, spot = how == "" and raid.hp > 0.0 and hits(who, now) >= 1.0 and _shows(who)}; if out.spot: raid.get_or_add("spot", {})[who] = 1
	while raid.quarters < 3 and raid.hp <= float(raid.most) * (0.75 - 0.25 * raid.quarters):
		raid.quarters += 1
		if raid.has("who"):
			if int(got.get(str(raid.n), 0)) >= int(raid.quarters): continue        # paid before it was called off
			got[str(raid.n)] = int(raid.quarters)
		_welcome(helpers(), {what = "quarter", n = raid.n, minutes = float(boss(raid.n).minutes) * float(num.quarter) * raid_share(), at = now, roll = _roll_of(["quarter", raid.at, raid.quarters])})
	if raid.hp <= 0.0: out.won = true; _win(now)
	return out
## Everybody who has brought a supply or attacked.
func helpers() -> Array:
	var out := []; if raid.is_empty(): return out
	for x: String in members: if raid.hits.has(x) or raid.parts.any(func(p: Dictionary) -> bool: return p.has(x)): out.append(x)
	return out
## What a member has given to the raid that is on.
func gave(who: String) -> Dictionary: return {supplies = 0, attacks = 0, damage = 0.0} if raid.is_empty() else {supplies = raid.parts.reduce(func(n: int, p: Dictionary) -> int: return n + int(p.get(who, 0)), 0), attacks = int(raid.hits.get(who, 0)), damage = float(raid.damage.get(who, 0.0))}
## The first raid of a guild is a present for new players: a few attacks for a lot. Whoever has had it with another guild gets what this boss pays when it comes back, or it would pay to found guild after guild.
func returning(who: String, n: int, level_: int) -> bool:
	return n == 0 and level_ == 1 and members.has(who) and int(members[who].back) > 0
func _welcome(to: Array, m: Dictionary) -> void:
	var old := to.filter(func(x: String) -> bool: return returning(x, int(m.n), raid_level()))
	var current := to.filter(func(x: String) -> bool: return x not in old)
	if m.what == "raid": for x: String in current: _coins(x, int(m.coins))
	_send(current, m)
	if old.is_empty(): return
	var less := m.duplicate(true); less.minutes = float(m.minutes) * pay_share(2)
	if m.what == "raid":
		less.kind = "welcome"        # personal repeat pay, but the guild still earns full renown
		less.mats = pay_things(0, 2, int(num.raid_mats)); less.coins = pay_things(0, 2, int(num.coins.raid))
		for x: String in old: _coins(x, int(less.coins))
	_send(old, less)
func _win(now: float) -> void:
	var first := won.is_empty(); if first: raid_week = -1        # the first one is short, and does not use up the week
	var n: int = raid.n; var level_ := raid_level(); won[str(n)] = int(won.get(str(n), 0)) + 1; got.erase(str(n)); over_at = now
	# Even members who sat out the first win get a refill, but only once per character.
	if first or (level_ < 1 and won[str(n)] == 1):
		for x: String in members:
			var member: Dictionary = members[x]
			if level_ > 0 and (member.refilled or int(member.back) > 0): continue
			member.hits = float(hits_most(x)); member.hits_at = now; member.refilled = true
	var all := {}; var brought := {}; for x: String in helpers(): all[x] = gave(x); if all[x].supplies > 0: brought[x] = all[x].supplies
	var coins := pay_things(n, level_, int(num.coins.raid)); last_raid = {n = n, at = now, gave = all}
	_welcome(all.keys(), {what = "raid", n = n, minutes = float(boss(n).minutes) * raid_share(), at = now, damage = raid.damage.duplicate(), hits = raid.hits.duplicate(), roles = raid.roles.duplicate(), supplies = brought, coins = coins, mats = pay_things(n, level_, int(num.raid_mats)), roll = _roll_of(["raid", raid.at, n])})
	for x: String in all: members[x].back = 1
	raid = {}; _note("", "won", n, 1, now); _renown(raid_renown(n, level_), now); _fill(int(num.chest_raid), now)


# ---- the clan tasks: three at a time, smaller than a raid. What everybody does anyway is counted together, and each has a bonus that helps the clan

## Who plays now, or did in the last half hour. A task is made for them: it does not ask for the part of somebody who is asleep, or who only left the game open. If nobody does, whoever was here last.
func here() -> Array:
	var on := members.keys().filter(func(x: String) -> bool: return clock - float(members[x].seen) < float(num.here) and not members[x].idle); if not on.is_empty() or members.is_empty(): return on
	return [members.keys().reduce(func(a: String, b: String) -> String: return b if float(members[b].seen) > float(members[a].seen) else a)]
## Who of them could do this kind of task: only their own games know what is left to craft, or which goals are open.
func _can_do(kind: String) -> Array: return here().filter(func(x: String) -> bool: return pace(x, kind) > 0 and (kind in members[x].can or not data.goals[kind].get("ask", false)))
func able(kind: String) -> int: return _can_do(kind).size()
## What one member can do in about 45 minutes of play. Their own game works it out: ten upgrades are a minute for a new town and hours for a large one. An older game does not say, and gets the usual.
func pace(who: String, kind: String) -> int:
	if kind == "hit": return clampi(floori(hits(who, clock)) + int(float(num.task_minutes) * 60.0 / float(num.hit_every)), int(data.goals.hit.least), int(data.goals.hit.most))
	return int(members[who].pace.get(kind, data.goals[kind].need))
func _goal_need(kind: String) -> int: return _even(_can_do(kind).reduce(func(sum: int, x: String) -> int: return sum + pace(x, kind), 0))
## A number that is easy to read: 7, 25, 140, 1500.
static func _even(n: int) -> int: return maxi(1, n) if n < 20 else roundi(n / 5.0) * 5 if n < 100 else roundi(n / 10.0) * 10 if n < 1000 else roundi(n / 100.0) * 100
## Whether a task of this kind can be done now. A new one also needs enough left to do.
func _fits(kind: String, fresh := false) -> bool:
	match kind:
		"supply": return gathering() and (not fresh or range(BARS).reduce(func(n: int, b: int) -> int: return n + int(raid.need) - part(b), 0) >= 2 * _goal_need(kind))
		"hit": return not raid.is_empty() and raid.stage == FIGHT and (not fresh or float(raid.hp) > float(raid.most) * 0.1)
		"donate": return range(buildings()).any(func(k: int) -> bool: return not full(k))
	return able(kind) > 0
func bonuses() -> Array: return ["supplies", "income", "coins"] if raid.is_empty() else ["supplies", "damage", "income"] if gathering() else ["damage", "attacks", "income"]
func _new_bonus(i: int) -> String:
	var all := bonuses().filter(func(b: String) -> bool: return (b != "damage" or int(raid.boost) < int(num.boost_most)) and (b != "supplies" or not raid.is_empty() or stock < int(num.stock_most)))
	var free := all.filter(func(b: String) -> bool: return range(goals.size()).all(func(q: int) -> bool: return q == i or goals[q].bonus != b or goals[q].done > 0.0)); return (free if not free.is_empty() else all)[0]
func _new_goal(i: int, now: float) -> void:
	var kinds: Array = data.goals.keys(); var kind := ""
	for q in kinds.size():
		var k: String = kinds[(next_goal + q) % kinds.size()]
		if _fits(k, true) and not goals.any(func(o: Dictionary) -> bool: return o.kind == k): kind = k; next_goal = (next_goal + q + 1) % kinds.size(); break
	if kind == "": kind = "quest"
	var g := {kind = kind, need = _goal_need(kind), by = {}, done = 0.0, at = now, bonus = ""}
	if i < goals.size(): goals[i] = g
	else: goals.append(g)
	g.bonus = _new_bonus(i); version += 1
## A task nobody can do any more makes room for another, and what has been done for it counts there.
func _swap(i: int, now: float) -> void:
	var old: Dictionary = goals[i]; _new_goal(i, now); for q in 4: if int(goals[i].need) < 2 and not old.by.is_empty(): _new_goal(i, now)        # one that is a single thing to do has no room for it
	var g: Dictionary = goals[i]; var left := int(g.need) - 1
	for x: String in old.by: var n := mini(left, maxi(1, floori(float(old.by[x]) / float(old.need) * int(g.need)))); if n > 0: g.by[x] = n; left -= n
func _sense(now: float) -> void:
	for i in goals.size():
		var g: Dictionary = goals[i]; if g.done > 0.0: continue
		if g.at == 0.0: g.at = now
		_ease(g)
		if not _fits(g.kind) or now - float(g.at) >= float(num.goal_old): _swap(i, now)
		elif g.bonus not in bonuses(): g.bonus = _new_bonus(i); version += 1
## What is left of a task is never more than those who are here can do. It gets smaller when somebody stops playing, and never larger.
func _ease(g: Dictionary) -> void:
	if able(g.kind) < 1: return
	var did := total(g.by); var fair := _goal_need(g.kind); if int(g.need) - did > ceili(fair * 1.25): g.need = mini(int(g.need), maxi(did + 1, _even(did + fair))); version += 1
func _count(kind: String, who: String, n: int, now: float) -> void:
	for g: Dictionary in goals:
		if g.kind != kind or g.done > 0.0 or n <= 0: continue
		g.by[who] = int(g.by.get(who, 0)) + mini(n, int(g.need) - total(g.by))
		if total(g.by) >= int(g.need): _finish(g, now)
func _finish(g: Dictionary, now: float) -> void:
	sums.tasks = mini(MOST, int(sums.tasks) + 1); g.done = maxf(now, 1.0); var who: Array = g.by.keys().filter(func(x: String) -> bool: return members.has(x)); if g.bonus not in bonuses(): g.bonus = "income"
	var coins := int(num.coins.goal) + (int(num.bonus.coins) if g.bonus == "coins" else 0); for x: String in who: _point(x); _coins(x, coins)
	_send(who, {what = "goal", kind = g.kind, minutes = float(num.goal_minutes), at = now, coins = coins, roll = _roll_of(["goal", g.at, g.kind])}); _note("", "goal", data.goals.keys().find(g.kind), 1, now)
	match g.bonus:
		"supplies": _supplies(int(num.bonus.supplies), now)
		"damage": raid.boost = mini(int(num.boost_most), int(raid.boost) + int(num.bonus.damage))
		"attacks": for x: String in who: members[x].extra = mini(int(num.extra_most), int(members[x].extra) + int(num.bonus.attacks))
		"income": income_until = minf(maxf(income_until, now) + float(num.bonus.income) * 60.0, now + float(num.income_most) * 60.0)
	_renown(int(num.renown_goal), now); _fill(1, now)
## The share the clan has more income now, thanks to a clan task: 0.1 is 10% more.
func bonus_income(now: float) -> float: return float(num.income_more) / 100.0 if now < income_until else 0.0


# ---- the weekly chest: every finished task and the raid fill it. Each step gives a chest to every member, also to one who came later or has done nothing this week

## After the last one come a few more, each worth less.
func chest_steps() -> int: var n: int = num.chest.filter(func(c: Dictionary) -> bool: return int(chest.n) >= int(c.need)).size(); return n if n < num.chest.size() or not knows() else n + clampi((int(chest.n) - int(num.chest[-1].need)) / int(num.chest_more.every), 0, int(num.chest_more.most))
## What is in chest k, counted from 0, and with how many points it comes.
static func chest_of(k: int) -> Dictionary: return num.chest[k] if k < num.chest.size() else num.chest_more
static func chest_need(k: int) -> int: return int(num.chest[k].need) if k < num.chest.size() else int(num.chest[-1].need) + (k - num.chest.size() + 1) * int(num.chest_more.every)
## With how many points the next one comes, or 0 if there is none left this week.
func chest_next() -> int: var k := chest_steps(); return chest_need(k) if k < num.chest.size() + (int(num.chest_more.most) if knows() else 0) else 0
## How many chests wait for this member.
func chests(who: String) -> int: return maxi(0, chest_steps() - int(chest.took.get(who, 0))) if members.has(who) else 0
func _fill(n: int, now: float) -> void:
	var was := chest_steps(); chest.n = int(chest.n) + n
	for k in range(was, chest_steps()): _note("", "chest", k, k + 1, now)
func _chest(who: String, _a: Dictionary, now: float) -> Dictionary:
	var n := chests(who); if n < 1: return _no("no_chest")
	_give_chests(who, now, false); return {ok = true, n = n}
## The same chest has the same roll whenever it is given, so that nobody can have it twice if the server has to begin again from an older file. So have raids, tasks and what is bought.
func _give_chests(who: String, now: float, late: bool) -> void:
	for k in range(chest_steps() - chests(who), chest_steps()): var c := chest_of(k); _coins(who, int(c.coins)); _send([who], {what = "chest", n = k, minutes = float(c.minutes), mats = int(c.mats), coins = int(c.coins), at = now, late = late, roll = _roll_of(["chest", week, k, who])})
	chest.took[who] = chest_steps()
## A new week has begun. Chests nobody has opened go into the mail.
func _roll(now: float) -> void:
	var w := week_of(now); if w <= week: return
	if week >= 0:
		ended = {week = week, n = int(chest.n), who = members.keys()}; for x: String in members: if chests(x) > 0: _give_chests(x, now, true)
		for x: String in members: members[x].week_points = 0
		chest = {n = 0, took = {}}; version += 1
	week = w
## Guild coins for a place in the ranking of a week, for each member: more for the first three, a little for every guild with enough points, and 0 for one with fewer.
static func rank_coins(place: int, points: int) -> int: return 0 if place < 1 or points < int(num.rank.least) else int(num.rank.first[place - 1]) if place <= num.rank.first.size() else int(num.rank.all)
## The server has made the ranking of week w. Whoever was a member when it ended gets the coins at once, and a letter that says so. The same week never counts twice.
func ranked(w: int, place: int, points: int, who: Array, now: float) -> bool:
	if w == ranked_for: return false
	ranked_for = w; version += 1; var coins := rank_coins(place, points); if coins < 1: return false
	best = place if best < 1 else mini(best, place); if place <= 3: medals[place - 1] = mini(MOST, medals[place - 1] + 1)
	for x: String in who: if members.has(x): _coins(x, coins); _send([x], {what = "rank", n = place, coins = coins, at = now, roll = _roll_of(["rank", w, x])})
	_note("", "rank", 0, place, now); return true


# ---- patrols: small fights that everybody finishes together, three a day, whatever the raid is doing. Each member has attacks of their own for them, and strength counts for nothing

## How many have played in the last day. A patrol is made for them.
func today(now: float) -> int: return maxi(1, members.values().filter(func(m: Dictionary) -> bool: return now - float(m.played) < DAY).size())
func patrolling() -> bool: return knows() and int(patrol.get("need", 0)) > 0
func pat(who: String, now: float) -> float: var m: Dictionary = members[who]; return minf(float(num.patrol.hold), float(m.pat) + maxf(0.0, now - float(m.pat_at)) / float(num.patrol.every))
## Seconds until one more attack is there, 0 if you have all of them.
func next_pat(who: String, now: float) -> float: var x := pat(who, now); return 0.0 if x >= float(num.patrol.hold) else (1.0 - fmod(x, 1.0)) * float(num.patrol.every)
## The next one, at another place than the last. Everything follows from the number of the patrol, so that every copy makes the same.
func _new_patrol(now: float) -> void:
	var k := clampi(range(bosses()).filter(unlocked).size(), 3, bosses()); var no := int(patrol.get("no", 0)) + 1
	patrol = {no = no, n = (int(patrol.get("n", 0)) + 1 + _roll_of(["patrol", no]) % (k - 1)) % k, at = now, need = int(num.patrol.each) * today(now), by = {}, day = int(patrol.get("day", floori(now / DAY))), won = int(patrol.get("won", 0))}; version += 1
## They come with the first raid that was won. A new day has new ones: one that is not finished stays, and gets smaller if fewer play, never larger.
func _patrols(now: float) -> void:
	if won.is_empty(): return
	var day := floori(now / DAY); if patrol.is_empty(): _new_patrol(now); return
	if int(patrol.day) > day: patrol.day = day; version += 1        # a clock was ahead and has been put right. What was done counts for today
	elif int(patrol.day) < day:
		patrol.day = day; patrol.won = 0; version += 1; if int(patrol.need) > 0: patrol.need = mini(int(patrol.need), maxi(total(patrol.by) + 1, int(num.patrol.each) * today(now)))
	if int(patrol.need) < 1 and int(patrol.won) < int(num.patrol.daily): _new_patrol(now)
## One attack. A critical one counts twice.
func _patrol(who: String, _a: Dictionary, now: float) -> Dictionary:
	if not patrolling(): return _no("no_patrol")
	var x := pat(who, now); if x < 1.0: return _no("no_hits")
	var lucky := pat_lucky(who); var out := {ok = true, critical = lucky, done = false, n = int(patrol.n)}; members[who].pat = x - 1.0; members[who].pat_at = now
	patrol.by[who] = int(patrol.by.get(who, 0)) + mini(2 if lucky else 1, int(patrol.need) - total(patrol.by)); _earn(who, "patrol"); if total(patrol.by) < int(patrol.need): return out
	out.done = true; _send(patrol.by.keys().filter(func(q: String) -> bool: return members.has(q)), {what = "patrol", n = int(patrol.n), minutes = float(num.patrol.minutes), mats = int(num.patrol.mats), at = now, roll = _roll_of(["patrol", patrol.no])})
	_note("", "patrol", int(patrol.n), 1, now); _renown(int(num.patrol.renown), now); patrol.won = int(patrol.won) + 1; patrol.need = 0; patrol.by = {}; if int(patrol.won) < int(num.patrol.daily): _new_patrol(now)
	return out


# ---- help: once a day a member asks for materials, and the others give them some. It costs nobody anything

func asks(x: String, now: float) -> bool: return knows() and wishes.has(x) and members.has(x) and members.size() > 1 and now - float(wishes[x].at) < float(num.help.lasts) and wishes[x].by.size() < int(num.help.most)
func may_wish(who: String, now: float) -> bool: return knows() and members.has(who) and members.size() > 1 and not asks(who, now) and (not wishes.has(who) or int(wishes[who].day) != floori(now / DAY))
func _wish(who: String, _a: Dictionary, now: float) -> Dictionary:
	if not knows() or members.size() < 2: return _no("unknown")
	if not may_wish(who, now): return _no("asked_today")
	wishes.erase(who); if wishes.size() >= MOST_WISHES: wishes.erase(wishes.keys()[0])
	wishes[who] = {day = floori(now / DAY), at = now, by = {}}; return {ok = true}
const MOST_WISHES := 100

## The most recent lantern stays lit. Only the first three different visitors each
## UTC day pay the owner, even if the owner changes guilds or moves the lantern.
func _lantern(who: String, a: Dictionary, _now: float) -> Dictionary:
	var f := _whole(a.get("floor"))
	if f < 1 or f > 4096: return _no("unknown")
	members[who].lamp = f
	return {ok = true}

func _light(who: String, a: Dictionary, now: float) -> Dictionary:
	var owner := str(a.get("who", ""))
	var f := _whole(a.get("floor"))
	if owner == who or not members.has(owner) or f < 1 or members[owner].lamp != f: return _no("not_there")
	var today_ := _day(owner, now)
	var key := "lamp_" + who.left(59)
	var paid := int(today_.get("thanks", 0))
	if paid < 3 and not today_.has(key):
		today_[key] = 1; today_.thanks = paid + 1
		_send([owner], {what = "lantern", kind = members[who].name, minutes = 2.0, at = now,
			roll = _roll_of(["lantern", owner, who, floori(now / DAY)])})
	return {ok = true}

## {who = the id of whoever has asked}
func _help(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")); if not knows(): return _no("unknown")
	if x == who or not asks(x, now): return _no("not_there")
	var w: Dictionary = wishes[x]; if w.by.has(who): return _no("helped")
	w.by[who] = 1; _send([x], {what = "help", kind = who, mats = int(num.help.mats), at = now, roll = _roll_of(["help", x, w.day, who])})
	var day := _day(who, now); day.help = int(day.get("help", 0)) + 1; var paid: bool = day.help <= int(num.help.paid); if paid: _coins(who, int(num.help.coins))
	_note(who, "help", 0, 1, now); return {ok = true, coins = int(num.help.coins) if paid else 0}
## They are kept for two days, also when somebody leaves: whoever comes back does not ask twice.
func _wishes(now: float) -> void:
	for x: String in wishes.keys():
		var w: Dictionary = wishes[x]; if float(w.at) > now + 120.0: w.at = now; w.day = mini(int(w.day), floori(now / DAY)); version += 1        # a clock was ahead
		elif now - float(w.at) > 2.0 * DAY: wishes.erase(x); version += 1


## What you did while playing: {kind = "quest", n = 3}. A quest also brings a supply for the raid.
func _progress(who: String, a: Dictionary, now: float) -> Dictionary:
	var kind := str(a.get("kind", "")); var n := clampi(int(_n(a.get("n"))), 0, 100000); if not data.goals.has(kind) or not data.goals[kind].get("own", false) or n < 1: return _no("unknown")
	_count(kind, who, n, now); var brought := 0
	for i in mini(n, 50) if kind == "quest" else 0:
		if not gathering(): break
		var low := 0
		for b in BARS: if part(b) < part(low): low = b
		_bring(who, low, 1, now); brought += 1
	_count("supply", who, brought, now); return {ok = true}


# ---- the chat

func _say(who: String, a: Dictionary, now: float) -> Dictionary:
	var s := plain(a.text, int(num.text)) if a.get("text") is String else ""; if s == "": return _no("no_text")
	var no := not_say(who, now); if no != "": return _no(no)
	var m: Dictionary = members[who]; m.talk.append(now); _line({what = SAY, who = who, name = m.name, rank = m.rank, text = s, k = 0, n = 1, at = now}); return {ok = true, id = chat_next - 1}
## Why somebody cannot write now, or "".
func not_say(who: String, now: float) -> String:
	if quiet_left(who, now) > 0.0: return "muted"
	var m: Dictionary = members[who]; m.talk = m.talk.filter(func(t: float) -> bool: return now - t < float(num.talk_in) and t <= now); return "slow" if m.talk.size() >= int(num.talk) else ""
## What happened never takes more than its part of the chat, so that people coming and going cannot push out what was said.
func _line(e: Dictionary) -> void:
	e.id = chat_next; chat_next += 1; chat.append(e); var other := chat.filter(func(x: Dictionary) -> bool: return x.what != SAY)
	if other.size() > int(num.chat_other): chat.erase(other[0])
	elif chat.size() > int(num.chat): chat.pop_front()
## Your own message, or anybody's if you are the leader or an officer.
func _unsay(who: String, a: Dictionary, _now: float) -> Dictionary:
	for i in chat.size():
		if int(chat[i].id) != int(_n(a.get("id"), -1)) or chat[i].what != SAY: continue
		if chat[i].who != who and not officer(who): return _no("rank")
		chat.remove_at(i); return {ok = true}
	return _no("not_there")

## Leaders and officers can keep a member of a lower rank from writing in the chat for a day.
func _mute(who: String, a: Dictionary, now: float) -> Dictionary: return _hush(who, str(a.get("who", "")), now + float(num.quiet) * 3600.0)
func _unmute(who: String, a: Dictionary, _now: float) -> Dictionary: return _hush(who, str(a.get("who", "")), 0.0)
func _hush(who: String, x: String, until: float) -> Dictionary:
	if not may_mute(who, x): return _no("not_there" if not members.has(x) else "rank")
	quiet.erase(x); if until > 0.0: quiet[x] = until
	return {ok = true}
func may_mute(who: String, x: String) -> bool: return officer(who) and members.has(x) and RANKS.find(members[who].rank) > RANKS.find(members[x].rank)
## Seconds until this member may write again.
func quiet_left(who: String, now: float) -> float: return maxf(0.0, float(quiet.get(who, 0.0)) - now)


# ---- clan coins and what they buy

static func item(x: String) -> Dictionary:
	for i: Dictionary in data.shop: if i.id == x: return i
	return {}
## How many more of it this member can buy today.
func left_today(who: String, x: String, now: float) -> int: var m: Dictionary = members[who]; var i := item(x); return int(i.get("daily", 1)) - (int(m.day.n.get(x, 0)) if int(m.day.d) == floori(now / DAY) else 0)
func owns(who: String, x: String) -> bool: return x in members[who].owned or x in patterns
## Why this member cannot buy it now: a key in guild.json, or "" if they can.
func why_not(who: String, x: String, now: float) -> String:
	var i := item(x); var m: Dictionary = members[who]; if i.is_empty(): return "unknown"
	if owns(who, x): return "owned"
	if level() < int(i.get("level", 1)): return "locked"
	if i.has("daily") and left_today(who, x, now) < 1: return "sold_out"
	if x == "attacks" and (raid.is_empty() or raid.stage != FIGHT): return "no_fight"
	if x == "attacks" and _back(who, now) >= hits_most(who): return "hits_full"
	return "" if int(m.coins) >= int(i.price) else "no_coins"
## What this member has had today of things there are only so many of a day.
func _day(who: String, now: float) -> Dictionary:
	var m: Dictionary = members[who]; var d := floori(now / DAY); if int(m.day.d) != d: m.day = {d = d, n = {}}
	return m.day.n
func _buy(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("id", "")); var no := why_not(who, x, now); if no != "": return _no(no)
	var i := item(x); var m: Dictionary = members[who]; m.coins = int(m.coins) - int(i.price)
	if i.has("daily"):
		var day := _day(who, now); day[x] = int(day.get(x, 0)) + 1
	match str(i.kind):
		"attacks": m.hits = float(hits_most(who)); m.hits_at = now
		"title": m.owned.append(x); m.title = x
		"pattern": patterns.append(x); _note(who, "pattern", data.shop.find(i), 1, now)
		_: _send([who], {what = "shop", kind = x, minutes = float(i.get("minutes", 0)), mats = int(i.get("mats", 0)), at = now, roll = _roll_of(["shop", x, who, m.joined, m.day.d, m.day.n.get(x, 0)])})
	return {ok = true}
## Which of your titles stands by your name; "" for none.
func _title(who: String, a: Dictionary, _now: float) -> Dictionary:
	var x := str(a.get("id", "")); if x != "" and x not in members[who].owned: return _no("not_there")
	members[who].title = x; return {ok = true}


# ---- what waits for a member, until their game has taken it

## A number that is always the same for the same thing.
func _roll_of(what: Array) -> int: return (id + JSON.stringify(what.map(func(x: Variant) -> Variant: return str(roundi(float(x) * 1000.0)) if x is float or x is int else x))).sha256_text().left(8).hex_to_int() & 0x7fffffff
func _send(to: Array, m: Dictionary) -> void:
	m.merge({n = 0, kind = "", minutes = 0.0, damage = {}, hits = {}, roles = {}, supplies = {}, coins = 0, mats = 0, late = false, roll = rng.randi() & 0x7fffffff})        # roll: what each finds is decided here, not by their own game
	for x: String in to: if mail.has(x): mail[x].append(m.duplicate(true)); if mail[x].size() > int(num.mail): mail[x].pop_front()
## All of it, or only what has one of these rolls: an online game says which it has in its save.
func _take(who: String, a: Dictionary, _now: float) -> Dictionary:
	var out: Array = mail[who]; mail[who] = []; if not a.get("rolls") is Array: return {ok = true, mail = out}
	var got := {}; for r: Variant in a.rolls: got[int(_n(r))] = true
	mail[who] = out.filter(func(m: Dictionary) -> bool: return not got.has(int(m.roll))); return {ok = true}


## Time passes: a new week, and new tasks in the place of those that are done.
func tick(now: float) -> void:
	clock = now; if sums.since <= 0.0: sums.since = now
	_roll(now); for i in goals.size(): if goals[i].done > 0.0 and now - float(goals[i].done) >= float(num.goal_rest): _new_goal(i, now)
	for x: String in invited.keys(): if now - float(invited[x].at) > 2.0 * WEEK: invited.erase(x); version += 1
	for x: String in asked.keys():        # nobody has answered for two weeks
		if float(asked[x].at) <= 0.0: asked[x].at = now
		elif now - float(asked[x].at) > 2.0 * WEEK: asked.erase(x); version += 1
	for x: String in barred.keys(): if float(barred[x]) <= now: barred.erase(x); version += 1
	for x: String in quiet.keys(): if float(quiet[x]) <= now: quiet.erase(x); version += 1
	if knows(): _raids(now); _patrols(now); _wishes(now)
	_sense(now)


func _point(who: String) -> void: var m: Dictionary = members[who]; m.points = mini(MOST, int(m.points) + 1); m.week_points = mini(MOST, int(m.week_points) + 1)
func _coins(who: String, n: int) -> void: members[who].coins = clampi(int(members[who].coins) + n, 0, MOST)
## One contribution: a donation, a supply or an attack.
func _earn(who: String, what: String) -> void: _point(who); _coins(who, int(num.coins[what]))
func _note(who: String, what: String, k: int, n: int, now: float) -> void:
	if what in IN_CHAT and not (what in ["joined", "leads", "officer"] and chat.any(func(e: Dictionary) -> bool: return e.what == what and e.who == who and now - float(e.at) < 900.0)): _line({what = what, who = who, name = members[who].name if members.has(who) else "", rank = "", text = "", k = k, n = n, at = now})
	for i in mini(log_.size(), 8):        # the same again within a few minutes keeps to one line
		var e: Dictionary = log_[i]
		if who != "" and e.who == who and e.what == what and int(e.k) == k and now - float(e.at) < 900.0: e.n = int(e.n) + n; e.at = now; log_.remove_at(i); log_.push_front(e); return
	log_.push_front({who = who, name = members[who].name if members.has(who) else "", what = what, k = k, n = n, at = now}); if log_.size() <= int(num.log): return
	var i := log_.size() - 1; if log_[i].what in ["gave", "built"] and log_.filter(func(e: Dictionary) -> bool: return e.what in ["gave", "built"]).size() <= 12: while i > 0 and log_[i].what in ["gave", "built"]: i -= 1        # the last donations stay, the hall lists them
	log_.remove_at(i)


# ---- as plain data, for a save file or to send. from_dict takes anything without failing, and gives null if it is no clan

func to_dict() -> Dictionary: return {id = id, name = name, colour = colour, crest = crest, entry = entry, about = about, pattern = pattern, patterns = patterns, banner_set = banner_set, lights = lights, notice = notice, made_at = made_at, renown = renown, members = members, asked = asked, invited = invited, lv = lv, size = size_, given = given, raid = raid, raid_week = raid_week, over_at = over_at, got = got, last_raid = last_raid, stock = stock, week = week, chest = chest, medals = medals, best = best, ranked_for = ranked_for, sums = sums, income_until = income_until, chat = chat, chat_next = chat_next, answers = answers, won = won, goals = goals, next_goal = next_goal, log = log_, mail = mail, quiet = quiet, barred = barred, version = version, rules = rules, patrol = patrol, wishes = wishes}
static func _n(v: Variant, other := 0.0) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else other
static func _whole(v: Variant, most := MOST) -> int: return int(clampf(_n(v), 0.0, float(most)))
static func _by(v: Variant, whole := true) -> Dictionary:
	var out := {}
	if v is Dictionary: for k: Variant in v: var x := clampf(_n(v[k]), 0.0, 1e300); if x > 0.0 and out.size() < 1000: out[str(k).left(64)] = _whole(x) if whole else x
	return out
static func from_dict(d: Variant) -> GuildState:
	if not d is Dictionary or not d.get("members") is Dictionary or str(d.get("id", "")) == "": return null
	var g := GuildState.new(); g.id = str(d.id); g.name = clean(str(d.get("name", ""))); if g.name == "": g.name = data.ui.no_name
	g.colour = _whole(d.get("colour"), 11); g.banner_set = is_same(d.get("banner_set"), true); g.lights = g.banner_set and is_same(d.get("lights"), true); g.crest = _whole(d.get("crest"), g.crests() - 1); g.entry = str(d.get("entry")) if str(d.get("entry")) in ENTRY else "open"; g.made_at = _n(d.get("made_at")); g.renown = _whole(d.get("renown")); g.version = _whole(d.get("version")); g.next_goal = _whole(d.get("next_goal"), data.goals.size() - 1)
	for x: Variant in d.members:
		var m: Variant = d.members[x]; if not m is Dictionary or g.members.size() >= int(num.members): continue
		var p := g._profile(m); p.merge({rank = str(m.get("rank")) if str(m.get("rank")) in RANKS else MEMBER, joined = _n(m.get("joined")), seen = _n(m.get("seen")), played = _n(m.get("played"), _n(m.get("seen"))), points = _whole(m.get("points")), room = _whole(m.get("room"), int(num.hits_more)), hits = clampf(_n(m.get("hits")), 0.0, float(num.hits) + float(num.hits_more)), hits_at = _n(m.get("hits_at")), pat = clampf(_n(m.get("pat"), float(num.patrol.hold)), 0.0, float(num.patrol.hold)), pat_at = _n(m.get("pat_at"))}); p.merge(g._own(m)); g.members[str(x)] = p; g.mail[str(x)] = []
	if g.members.is_empty(): return null
	var lead := ""
	for x: String in g.members:
		if g.members[x].rank == LEADER:
			if lead == "": lead = x
			else: g.members[x].rank = OFFICER
	if lead == "": g.members[g.members.keys()[0]].rank = LEADER
	if d.get("asked") is Dictionary: for x: Variant in d.asked: if d.asked[x] is Dictionary and not g.members.has(str(x)) and g.asked.size() < 50: g.asked[str(x)] = g._profile(d.asked[x]); g.asked[str(x)].at = _n(d.asked[x].get("at"))
	if d.get("invited") is Dictionary: for x: Variant in d.invited: if d.invited[x] is Dictionary and not g.members.has(str(x)) and g.invited.size() < 50: g.invited[str(x)] = {name = clean(str(d.invited[x].get("name", ""))), by = clean(str(d.invited[x].get("by", ""))), by_id = str(d.invited[x].get("by_id", "")).left(64), at = _n(d.invited[x].get("at"))}
	for v: Dictionary in g.invited.values():        # from before 0.15 it has only a name: if just one member is called that, it was them
		if v.by_id == "": var who := g.members.keys().filter(func(x: String) -> bool: return g.members[x].name == v.by); if who.size() == 1: v.by_id = who[0]
	g.about = plain(str(d.get("about", "")), int(num.about)); if d.get("patterns") is Array: for x: Variant in d.patterns: if item(str(x)).get("kind") == "pattern" and str(x) not in g.patterns: g.patterns.append(str(x))
	if str(d.get("pattern", "")) in g.cuts(): g.pattern = str(d.pattern)
	if d.get("notice") is Dictionary: var s := plain(str(d.notice.get("text", "")), int(num.notice)); if s != "": g.notice = {text = s, name = clean(str(d.notice.get("name", ""))), at = _n(d.notice.get("at"))}
	g.raid_week = maxi(-1, int(_n(d.get("raid_week"), -1.0))); g.week = maxi(-1, int(_n(d.get("week"), -1.0))); g.stock = _whole(d.get("stock"), int(num.stock_most)); g.income_until = _n(d.get("income_until"))
	if d.get("chest") is Dictionary: g.chest = {n = _whole(d.chest.get("n")), took = _by(d.chest.get("took"))}
	if d.get("medals") is Array: for i in mini(3, d.medals.size()): g.medals[i] = _whole(d.medals[i])
	g.best = _whole(d.get("best")); g.ranked_for = maxi(-1, int(_n(d.get("ranked_for"), -1.0))); if d.get("sums") is Dictionary: g.sums = {tasks = _whole(d.sums.get("tasks")), gifts = _whole(d.sums.get("gifts")), since = maxf(0.0, _n(d.sums.get("since")))}
	if d.get("last_raid") is Dictionary and d.last_raid.get("gave") is Dictionary:
		g.last_raid = {n = _whole(d.last_raid.get("n"), bosses() - 1), at = _n(d.last_raid.get("at")), gave = {}}
		for x: Variant in d.last_raid.gave: var q: Variant = d.last_raid.gave[x]; if q is Dictionary and g.last_raid.gave.size() < 1000: g.last_raid.gave[str(x)] = {supplies = _whole(q.get("supplies")), attacks = _whole(q.get("attacks")), damage = clampf(_n(q.get("damage")), 0.0, 1e300)}
	if d.get("chat") is Array: for e: Variant in d.chat.slice(-int(num.chat)): if e is Dictionary and e.get("what") is String and (e.what == SAY or e.what in IN_CHAT): g.chat.append({id = _whole(e.get("id")), what = e.what, who = str(e.get("who", "")).left(64), name = clean(str(e.get("name", ""))), rank = str(e.get("rank")) if str(e.get("rank")) in RANKS else "", text = plain(str(e.get("text", "")), int(num.text)), k = _whole(e.get("k"), 11), n = _whole(e.get("n")), at = _n(e.get("at"))})
	g.quiet = _by(d.get("quiet"), false); g.barred = _by(d.get("barred"), false); g.chat_next = maxi(_whole(d.get("chat_next")), 1); for e: Dictionary in g.chat: g.chat_next = maxi(g.chat_next, int(e.id) + 1)
	if d.get("answers") is Dictionary: for x: Variant in d.answers: if g.members.has(str(x)) and d.answers[x] is Array: g.answers[str(x)] = d.answers[x].slice(-int(num.answers)).filter(func(q: Variant) -> bool: return q is Array and q.size() == 2 and q[0] is String and q[1] is Dictionary)
	for k in buildings():
		if d.get("lv") is Array and k < d.lv.size(): g.lv[k] = _whole(d.lv[k], top_level())
		g.size_[k] = clampi(_whole(d.size[k]) if d.get("size") is Array and k < d.size.size() else g.members.size(), 1, int(num.members)); if d.get("given") is Array and k < d.given.size() and not g.full(k): g.given[k] = _by(d.given[k])
		if g.have(k) >= g.need(k): g.given[k] = {}
	g.over_at = _n(d.get("over_at")); var paid_ := _by(d.get("got")); for x: String in paid_: if x.is_valid_int() and int(x) >= 0 and int(x) < bosses(): g.got[str(int(x))] = mini(3, paid_[x])
	g.won = _by(d.get("won")); g.raid = g._raid_from(d.get("raid"))
	if d.get("goals") is Array: for q: Variant in d.goals: if q is Dictionary and data.goals.has(str(q.get("kind", ""))) and g.goals.size() < int(num.goals_at_once): g.goals.append({kind = str(q.kind), need = maxi(1, _whole(q.get("need"))), by = _by(q.get("by")), done = maxf(0.0, _n(q.get("done"))), at = _n(q.get("at")), bonus = str(q.get("bonus")) if num.bonus.has(str(q.get("bonus"))) else ""})
	while g.goals.size() < int(num.goals_at_once): g._new_goal(g.goals.size(), 0.0)        # their time begins with the first request
	if d.get("log") is Array: for e: Variant in d.log: if e is Dictionary and g.log_.size() < int(num.log) and data.log.has(str(e.get("what", ""))): g.log_.append({who = str(e.get("who", "")).left(64), name = clean(str(e.get("name", ""))), what = str(e.what), k = _whole(e.get("k"), 11), n = _whole(e.get("n")), at = _n(e.get("at"))})
	g.rules = _whole(d.get("rules"), 99); if d.get("patrol") is Dictionary and not d.patrol.is_empty(): g.patrol = _patrol_from(d.patrol)
	if d.get("wishes") is Dictionary: for x: Variant in d.wishes: var w: Variant = d.wishes[x]; if w is Dictionary and g.wishes.size() < MOST_WISHES: g.wishes[str(x).left(64)] = {day = _whole(w.get("day")), at = _n(w.get("at")), by = _by(w.get("by"))}
	if d.get("mail") is Dictionary: for x: Variant in d.mail: if g.mail.has(str(x)): g.mail[str(x)] = letters_(d.mail[x])
	# Older guilds only recorded the last winning team and unclaimed letters. Task points do not prove a raid win.
	for x: String in g.members:
		if d.members.get(x) is Dictionary and not d.members[x].has("back") and (g.last_raid.get("gave", {}).has(x) or g.mail[x].any(func(m: Dictionary) -> bool: return m.what == "raid")): g.members[x].back = 1
	return g
## A list of mail as it may be read by anybody.
static func letters_(v: Variant) -> Array:
	var out := []; if v is Array: for m: Variant in v.slice(-400): if m is Dictionary and m.get("what") in ["quarter", "raid", "goal", "shop", "chest", "rank", "patrol", "help", "lantern"]: out.append({what = m.what, n = _whole(m.get("n"), bosses() - 1 if m.what != "rank" else MOST), minutes = clampf(_n(m.get("minutes")), 0.0, 6000.0), at = _n(m.get("at")), kind = str(m.get("kind", "")).left(40), damage = _by(m.get("damage"), false), hits = _by(m.get("hits")), roles = _by(m.get("roles")), supplies = _by(m.get("supplies")), coins = _whole(m.get("coins")), mats = _whole(m.get("mats"), 10000), late = m.get("late") is bool and m.late, roll = _whole(m.get("roll"), 0x7fffffff)})
	return out
## One that cannot be right is finished for nobody: _patrols() makes another in its place, with a number that was not there yet.
static func _patrol_from(v: Dictionary) -> Dictionary:
	var by := _by(v.get("by")); var need_ := _whole(v.get("need"), 100000); if need_ > 0: need_ = maxi(need_, total(by) + 1)
	else: by = {}
	return {no = maxi(1, _whole(v.get("no"))), n = _whole(v.get("n"), bosses() - 1), at = _n(v.get("at")), need = need_, by = by, day = _whole(v.get("day")), won = _whole(v.get("won"), int(num.patrol.daily))}
func _raid_from(v: Variant) -> Dictionary:
	if not v is Dictionary or v.is_empty() or not v.get("parts") is Array or v.parts.size() != BARS: return {}
	var most := clampf(_n(v.get("most")), 0.0, 1e300); var hp := clampf(_n(v.get("hp")), 0.0, most); if hp <= 0.0 or not v.get("stage") in [PREPARE, FIGHT]: return {}
	var out := {n = _whole(v.get("n"), bosses() - 1), at = _n(v.get("at")), stage = v.stage, size = maxi(1, _whole(v.get("size"))), need = maxi(1, _whole(v.get("need"))), parts = v.parts.map(func(p: Variant) -> Dictionary: return _by(p)), hp = hp, most = most, damage = _by(v.get("damage"), false), hits = _by(v.get("hits")), quarters = _whole(v.get("quarters"), 3), boost = _whole(v.get("boost"), int(num.boost_most)), roles = _by(v.get("roles")), left = _by(v.get("left"), false), open = _whole(v.get("open"), int(num.open_most)), spot = _by(v.get("spot"))}
	if v.get("who") is Dictionary and not v.who.is_empty() and v.get("brought") is Array and v.brought.size() == BARS:        # without these _raids() makes them
		var who_ := _by(v.who, false); for x: String in who_.keys(): who_[x] = clampf(who_[x], float(num.raid.weight), 1.0)
		if not who_.is_empty(): out.merge({level = clampi(_whole(v.get("level")), 1, 1000000), who = who_, brought = v.brought.map(func(x: Variant) -> int: return _whole(x, out.need)), day = _whole(v.get("day"))})
		if out.has("who") and _whole(v.get("traits"), 1) == 1:
			out.merge({traits = 1, picks = {}, today = {}, today_on = _whole(v.get("today_on")), more = {}}); for x: String in _by(v.get("today")): out.today[x] = 1
			if v.get("picks") is Dictionary: for x: Variant in v.picks: if out.picks.size() < 1000: out.picks[str(x).left(64)] = _picks(v.picks[x])
			for k: String in _by(v.get("more")): if int(k) in [int(num.talent.quick_more), int(num.talent.open_more)] and total(out.more) < out.open: out.more[str(int(k))] = mini(_whole(v.more[k]), out.open - total(out.more))
	return out
