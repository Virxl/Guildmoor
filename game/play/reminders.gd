class_name Reminders
## Messages the phone shows while the game is closed: one when something is ready, and one when the town has earned for a full day. Then no more until you come back.
## Off until the player says yes. Never at night, and far enough apart that there are two a day at most. Only the version from Google Play can do it (addons/EternaReminders). All numbers and words are in reminders.json.

static var data: Dictionary = Phone.read("res://play/reminders.json")
static var num: Dictionary = data.numbers
static var words: Dictionary = data.words
static var sys: Object                      # the phone's side, or null
static var _looked := false


static func here() -> bool:
	if not _looked: _looked = true; if sys == null and OS.get_name() == "Android" and Engine.has_singleton("EternaReminders"): sys = Engine.get_singleton("EternaReminders")
	return sys != null
static func on(game: Game) -> bool: return here() and bool(game.settings.remind) and bool(sys.allowed())
## The welcome back page asks, a few times at most, and never again after an answer.
static func asks(game: Game) -> bool: return here() and not game.settings.remind and int(game.settings.remind_asked) < int(num.asks)


## The player leaves: what comes later is handed to the phone. And they are back: all of it is forgotten.
static func leave(game: Game) -> void:
	if not here(): return
	sys.clear(); if not on(game): return
	var id := 1; for q: Array in plan(game, Time.get_unix_time_from_system(), int(Time.get_time_zone_from_system().bias) * 60, float(sys.last())): sys.plan(id, int(q[0]), q[1], q[2]); id += 1
static func back() -> void: if here(): sys.clear()


## [[in so many seconds, title, text], ...]. zone: seconds the clock of the phone is ahead of UTC, last: when one was shown last.
static func plan(game: Game, now: float, zone: int, last := 0.0) -> Array:
	var out := []; var at := 0.0; var soon := ready(game); var free := last + float(num.gap) if last <= now else 0.0        # a clock that was put back holds nothing up
	if not soon.is_empty():
		var first := INF; var best := []
		for q: Array in soon: var t := _day(maxf(maxf(now + q[0], now + float(num.first)), free), zone); if t < first: first = t; best = q        # of those that come together, the one that stands first
		at = first; out.append([at - now, best[1], best[2]])
	at = _day(maxf(maxf(now + game.rules.full_hours * 3600.0, free), at + float(num.gap) if at > 0.0 else 0.0), zone); out.append([at - now, words.day[0], words.day[1]])
	return out
## In the night it waits for the morning.
static func _day(t: float, zone: int) -> float:
	var h := fposmod(t + zone, 86400.0) / 3600.0; if h >= float(num.from) and h < float(num.to): return t
	return t + fposmod(float(num.from) - h, 24.0) * 3600.0


## What can be told, the best first: [seconds until then, title, text].
static func ready(game: Game) -> Array:
	var out := []; var raid: Raid = game.feature("raid"); var trips: Trips = game.feature("trips"); var siege: Siege = game.feature("siege"); var fish: Fishing = game.feature("fishing"); var r := game.rules
	if raid.phase() == "fight": var gone := raid.hits_most() - raid.hits(); out.append(_say("raid", raid.next_hit() + (gone - 1) * float(GuildState.num.hit_every) if gone > 0 else 0.0, raid.hits_most()))
	var last := {}; for t: Dictionary in trips.out: if not t.is_empty() and (last.is_empty() or t.left > last.left): last = t
	if not last.is_empty(): out.append(_say("trips", last.left, str(Trips.place(last.place).name).to_lower()))
	if siege.open(): out.append(_say("siege", (float(Siege.num.most) - siege.charge) * float(Siege.num.refill), int(Siege.num.most)))
	if fish.open(): out.append(_say("fishing", (fish.room() - fish.bait) * float(Fishing.num.bait_seconds), fish.room()))
	if game.quests_open(): out.append(_say("quests", (r.shift_room - r.charges) * Rules.JOB_AWAY, int(r.shift_room)))
	return out
static func _say(key: String, wait: float, arg: Variant) -> Array: return [maxf(0.0, wait), words[key][0], words[key][1] % arg]
