class_name TownPass extends Feature
## The Town pass: 30 steps you reach by playing as always. It never runs out. Everybody has the free side. The paid side comes with one purchase and is there for every character on the device: what you have reached is yours at once, however late you buy it.
## All numbers and words are in pass.json, the page is ui/pass_page.gd. Nothing of it helps in raids: the paid side gives looks and some income, and raid training costs more by what that income is worth, see training_factor.
## A day has room for so many points. Room that is not used waits for a week, so a missed day costs nothing. Every day of the calendar counts once, whatever is done to the clock.

const PRODUCT := "pass_1"
const MOST_INCOME := 0.20            # all passes there will ever be give no more income than this, together
const KEPT := 60                     # so many days are remembered. Those before them are closed
const ALL := 0                       # what is counted for each day: all points, those from quests, goals and raids, and whether you were here
const COLS := {quest = 1, goal = 2, raid = 3}
const HERE := 4

static var data: Dictionary = Phone.read("res://play/pass.json")
static var num: Dictionary = data.numbers
static var ui: Dictionary = data.get("ui", {})
var points := 0
var took := {}                       # step: its free reward is collected
var days := {}                       # day: [points, from quests, goals and raids, 1 if you were here]
var first := 0                       # the day the pass began for this character
var closed := 0                      # no day before this one has room any more
var events: Array[int] = []          # goals of town events that have counted: 3 x the half week + which
var met := -1                        # how many of your own goals were collected when they were last counted
var serial := 0                      # goes up with every step, every reward and when the paid side comes or goes
var _own := false
var _shop: Store
var _goals := -1
var _slot := -1; var _done := [true, true, true]
var _sum := {income = 0, away = 0}


func id() -> String: return "pass"
func let_go() -> void:
	if _shop and _shop.changed.is_connected(_heard): _shop.changed.disconnect(_heard)
	_shop = null; super()
func reset() -> void: points = 0; took.clear(); days.clear(); first = 0; closed = 0; events.clear(); met = -1; _goals = -1; _slot = -1; serial += 1; _listen(); _count()
func to_dict() -> Dictionary: return {points = points, took = took.keys(), days = days.keys().map(func(d: int) -> Array: return [d] + days[d]), first = first, closed = closed, events = events, met = met}
func from_dict(d: Dictionary) -> void:
	reset(); points = int(clampf(Game._n(d, "points", 0.0), 0.0, float(top()))); first = _day(d.get("first")); closed = _day(d.get("closed")); met = int(clampf(Game._n(d, "met", -1.0), -1.0, 1e9))
	if d.get("took") is Array: for x: Variant in d.took: var n := int(clampf(Raid._num(x), 0.0, 1000.0)); if n > 0 and n <= reached(): took[n] = true
	if d.get("events") is Array: for x: Variant in d.events.slice(-KEPT): events.append(_day(x))
	if d.get("days") is Array: for x: Variant in d.days.slice(-KEPT):
		if x is Array and x.size() == 6: days[_day(x[0])] = [_whole(x[1], room(ALL)), _whole(x[2], room(COLS.quest)), _whole(x[3], room(COLS.goal)), _whole(x[4], int(num.week.raid)), _whole(x[5], 1)]
	_count(); (game.feature("perks") as Perks).apply(game.rules)
static func _whole(v: Variant, most: int) -> int: return int(clampf(Raid._num(v), 0.0, float(most)))
static func _day(v: Variant) -> int: return _whole(v, 1000000000)


# ---- the paid side

## The shop is one for the device and outlives this character: let_go stops listening.
func _listen() -> void:
	var s := Store.shop(); if s == _shop: return
	if _shop and _shop.changed.is_connected(_heard): _shop.changed.disconnect(_heard)
	_shop = s; _shop.changed.connect(_heard)
func _heard() -> void: if game and Store.shop().owns(PRODUCT) != _own: _changed()
func own() -> bool: return _own
## Whether there is anything to say about the paid side: it is yours, or it can be bought here.
func offered() -> bool: return _own or (Store.shop().open() and Store.shop().state(PRODUCT) != "none")
## Whether this look has been reached: on the paid side while the pass is yours, on the free side once it is collected.
func gives(look: String) -> bool:
	var n := int(data.looks.get(look, 0)); if n < 1 or n > reached(): return false
	return took.has(n) if gift(n).get("look", "") == look else _own


# ---- the steps

static func size() -> int: return data.free.size()
static func top() -> int: return size() * int(num.step)
func reached() -> int: return mini(size(), points / int(num.step))
func full() -> bool: return points >= top()
## What a step gives, from 1: {gold = minutes}, {mats = how many} or {look = id} for everybody.
static func gift(n: int) -> Dictionary: return data.free[n - 1]
## And on the paid side: {look = id}, {bonus = "income"}, or nothing.
static func paid(n: int) -> Dictionary:
	for b: Array in data.bonuses: if int(b[1]) == n: return {bonus = b[0]}
	for k: String in data.looks: if int(data.looks[k]) == n and gift(n).get("look", "") != k: return {look = k}
	return {}


func ready(n: int) -> bool: return n >= 1 and n <= reached() and not took.has(n)
func waiting() -> Array: return range(1, reached() + 1).filter(ready)
## Take the free reward of a step: {gold, mat, n, look}, empty if there was nothing to take.
func collect(n: int) -> Dictionary:
	if not open() or not ready(n): return {}
	var x := gift(n); var out := {gold = 0.0, mat = "", n = 0, look = ""}; took[n] = true; serial += 1
	if x.has("gold"): out.gold = gold(n); game.rules._credit(out.gold)
	if x.has("mats"): out.mat = material(); out.n = int(x.mats); (game.feature("armory") as Armory).give(out.mat, out.n)
	if x.has("look"): out.look = x.look
	return out
func collect_all() -> Array: return waiting().map(collect)
func gold(n: int) -> float: return (game.feature("guild") as Guild).goal_gold(float(gift(n).get("gold", 0.0)))
## The best material that quests bring you now.
func material() -> String: var l := (game.feature("armory") as Armory).common(); return l[0] if not l.is_empty() else Armory.data.materials[0].id


# ---- points

## It comes after the goals: with the first raid won, or the first prestige.
func open() -> bool: return (game.road.size() > 0 or game.rules.begun_again()) and (game.feature("goals") as Goals).open()


## How many points a day has room for, in all or of one kind.
static func room(col: int) -> int: return int(num.a_day if col == ALL else num.most.quest if col == COLS.quest else num.most.goal)
## The days whose room is still there, the oldest first. A new character begins with one.
func _window() -> Array:
	var t := game.today(); var from := maxi(closed, t - int(num.days) + 1); from = maxi(from, first if t >= first else t)        # with the clock put back before that only today
	return range(from, t + 1)
## Points there is still room for now. Raids have theirs for a whole week, and it does not touch that of the days.
func left(col := ALL) -> int:
	if _window().is_empty(): return 0
	if col == COLS.raid: return maxi(0, int(num.week.raid) - _window().reduce(func(a: int, d: int) -> int: return a + (int(days[d][col]) if days.has(d) else 0), 0))
	return _window().reduce(func(a: int, d: int) -> int: return a + room(col) - (int(days[d][col]) if days.has(d) else 0), 0)
func _entry(d: int) -> Array:
	if days.has(d): return days[d]
	var e := [0, 0, 0, 0, 0]; days[d] = e
	if days.size() > KEPT: var low: int = days.keys().min(); days.erase(low); closed = maxi(closed, low + 1)        # it can be this one, if the clock was put far back
	return e
func _use(col: int, n: int) -> void:
	for d: int in _window():
		if n < 1: return
		var e := _entry(d); var x := mini(n, room(col) - int(e[col])); e[col] += x; n -= x


## Points for something you did. Prestiges always count in full: there are only so many. Says how many it was.
func add(what: String, times := 1) -> int:
	if not open() or times < 1: return 0
	if first == 0: first = game.today()
	var n := mini(int(num.points[what]) * mini(times, 100000), top() - points)
	if what == "raid": n = mini(n, left(COLS.raid)); _entry(game.today())[COLS.raid] += maxi(0, n)
	elif what not in num.always:
		n = mini(n, left()); var col := int(COLS.get(what, ALL)); if col != ALL: n = mini(n, left(col)); _use(col, n)
		_use(ALL, n)
	if n < 1: return 0
	var was := reached(); points += n; if reached() > was: _changed()
	return n


func shifts(n: int) -> void: add("quest", n)
func raided(e: Dictionary) -> void: if float(e.get("part", 0.0)) > 0.0: add("raid")
func rebuilt() -> void: add("prestige")
func passed(_seconds: float, here: bool) -> void:
	if not open(): return
	if here and not visited(): _entry(game.today())[HERE] = 1; add("visit")
	_look()
func visited() -> bool: return days.has(game.today()) and int(days[game.today()][HERE]) == 1
## Your own goals and those of the town event say nothing when they are done, so they are looked at.
func _look() -> void:
	var g: Goals = game.feature("goals")
	if g.serial != _goals:
		_goals = g.serial; var n := 0; for t: Dictionary in g.tracks: n += g.passed_steps(t, float(g.had.get(t.id, 0.0)))
		var more := n - met; var knew := met >= 0; met = n; if knew: add("goal", more)
	var f: Festival = game.feature("festival"); if f == null or f.on.is_empty(): return
	var same := f.slot == _slot; _slot = f.slot
	for i in 3:
		var now_ := f.done[i] >= f.need(i); var key := f.slot * 3 + i
		if same and now_ and not _done[i] and key not in events: events.append(key); if events.size() > KEPT: events.pop_front()
		if same and now_ and not _done[i] and events[-1] == key: add("event")
		_done[i] = now_


# ---- what the paid side changes. Only while it is owned

func _changed() -> void: serial += 1; _count(); (game.feature("perks") as Perks).apply(game.rules); game.boosts()
func _count() -> void:
	_own = Store.shop().owns(PRODUCT); for k: String in _sum: _sum[k] = 0
	if _own: for b: Array in data.bonuses: if int(b[1]) <= reached(): _sum[b[0]] += 1
func income() -> float: return minf(MOST_INCOME, _sum.income * float(num.income) / 100.0)
func rate_factor(_k: int) -> float: return 1.0 + income()
## Raid training costs more by what the bonuses are worth, so nobody trains more because of the pass. More income buys more businesses, which make more income: that is why it is more than the bonus itself. The numbers come from dev/pass_pace.gd.
func training_factor() -> float: return _sum.keys().reduce(func(x: float, k: String) -> float: return x * pow(1.0 + float(num.training[k]), int(_sum[k])), 1.0)
## So many hours more you get the full income while you are away, see play/perks.gd. It does nothing for somebody who comes every day.
func away() -> float: return _sum.away * float(num.away)


# ---- the screen: ui/pass_page.gd

func mark(where: String) -> bool: return where in ["goals", "pass"] and open() and not waiting().is_empty()
func panel(where: String, box: Control, panels: Panels) -> void:
	if where != "pass" or not open(): return
	if not Phone.tall_: panels.custom_minimum_size.x = 960.0
	panels._head(ui.title); var p := PassPage.new(); box.add_child(p); p.setup(self, panels, Vector2(panels.page.x if Phone.tall_ else 912.0 if not Phone.on else 924.0, panels.page.y - 56.0 if Phone.tall_ else clampf(panels.glass().y - 190.0, 300.0, 620.0))); panels.live.append(p.refresh)


## A look in words: [its name, what it is for].
static func look_words(k: String) -> Array: return [data.names.get(k, k), data.slots.get(k.get_slice("_", 0), "")]
static func bonus_words(k: String) -> Array:
	var x := float(num[k]); return data.bonus[k].map(func(s: String) -> String: return s % ("%d" % roundi(x)) if s.contains("%s") else s)
## What was collected, in one sentence.
func said(got: Array) -> String:
	var gold_ := 0.0; var mats := {}; var out: Array[String] = []; for x: Dictionary in got: gold_ += x.get("gold", 0.0); if x.get("mat", "") != "": mats[x.mat] = int(mats.get(x.mat, 0)) + int(x.n)
	if gold_ > 0.0: out.append(Kit.cash(gold_))
	for m: String in mats: out.append("%d %s" % [mats[m], Armory.name_of(m).to_lower()])
	for x: Dictionary in got: if x.get("look", "") != "": out.append(str(look_words(x.look)[0]).to_lower())
	return "" if out.is_empty() else ui.said % (", ".join(out.slice(0, -1)) + ui.and + out[-1] if out.size() > 1 else out[0])
