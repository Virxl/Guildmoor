class_name Talents extends Feature
## Class talents: your class gains experience from everything you do, and six rows open one after the other. Each offers two talents, and the one you pick counts.
## All numbers and words are in talents.json. What the raid rows do is worked out by the guild, so that it is the same for all of its members.

const ROWS := 6
const MOST := 100000000
const DEPTHS_ROWS := [3, 5]          # these stay as they are during a Depths run
const RAID_ROWS := [1, 2]
static var data: Dictionary = Phone.read("res://play/talents.json")
static var ui: Dictionary = data.ui
var xp := 0
var picks: Array[int] = [-1, -1, -1, -1, -1, -1]
var day := -1
var quests := 0                      # how many have given experience today


func id() -> String: return "talents"
func reset() -> void: xp = 0; picks.fill(-1); day = -1; quests = 0
func to_dict() -> Dictionary: return {xp = xp, picks = picks, day = day, quests = quests}
func from_dict(d: Dictionary) -> void:
	reset(); xp = GuildState._whole(d.get("xp"), MOST); quests = GuildState._whole(d.get("quests"), int(data.quests)); day = int(clampf(GuildState._n(d.get("day"), -1), -1, 1000000))
	if d.get("picks") is Array: for i in mini(rows(), d.picks.size()): var x: Variant = d.picks[i]; picks[i] = int(x) if (x is float or x is int) and (x == 0 or x == 1) else -1
	_room()


# ---- levels. Level 1 has nothing yet, level 2 opens the first row

func rows() -> int: return data.marks.filter(func(m: float) -> bool: return xp >= m).size()
func extra() -> int: return maxi(0, xp - int(data.marks[-1])) / int(data.step)
func level() -> int: return 1 + rows() + extra()
## The experience since the last level, and what the next one takes.
func way() -> Array:
	var n := rows(); var from := 0 if n == 0 else int(data.marks[n - 1]) + extra() * int(data.step); var to := int(data.marks[n]) if n < ROWS else from + int(data.step)
	return [xp - from, to - from]
func gain(n: int) -> void:
	var had := rows(); xp = mini(MOST, xp + maxi(0, n))
	if rows() > had: (game.feature("pets") as Pets).news.append([ui.news, ui.news_line, "class"])
func earn(what: String, times := 1) -> void: if game.made: gain(int(data.xp[what]) * times)

func shifts(n: int) -> void:
	var now := game.today(); if now != day: day = now; quests = 0
	var m := mini(n, int(data.quests) - quests); if m > 0: quests += m; earn("quest", m)
func raided(_e: Dictionary) -> void: earn("win")
func rebuilt() -> void: earn("prestige")
## Your child may have another class, so its talents are picked again. The level stays.
func reborn() -> void: picks.fill(-1); _room()


# ---- the picks

func pair(row: int) -> Array: return data.rows[row][clampi(game.me.role, 0, 2)]
func waiting() -> int: return range(rows()).filter(func(i: int) -> bool: return picks[i] < 0).size() if game.made else 0
func locked(row: int) -> bool: var d := game.feature("depths"); return row in DEPTHS_ROWS and picks[row] >= 0 and d != null and not d.run.is_empty()
func pick(row: int, i: int) -> bool:
	if row < 0 or row >= rows() or i not in [0, 1] or picks[row] == i or locked(row): return false
	picks[row] = i; _room(); game.boosts(); game.act(); return true
## What a talent is worth, or 0 while it is not picked.
func worth(what: String) -> float:
	if not game.made: return 0.0
	for i in ROWS: if picks[i] >= 0 and pair(i)[picks[i]].id == what: return float(data.worth.get(what, 0.0))
	return 0.0
## For the guild: [skill, luck], each -1, 0 or 1.
func raid_picks() -> Array: return [picks[1], picks[2]] if game.made else [-1, -1]
func _room() -> void: var p := game.feature("perks") as Perks; if p: p.apply(game.rules)

func click_factor() -> float: return 1.0 + worth("clicks")
func shift_factor() -> float: return 1.0 + worth("quest_gold")
func material_factor() -> float: return 1.0 + worth("mats")
func training_factor() -> float: return 1.0 - worth("train")
func raid_points(bar: int) -> int: return extra() if game.made and bar == game.me.role else 0

func mark(where: String) -> bool: return where == "class" and waiting() > 0
