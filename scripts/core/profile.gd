extends Node
## Persistent player profile: rating, stats, puzzles, unlocks, settings.

signal changed
signal achievement_unlocked(id: String)

const PATH := "user://profile.json"
const VERSION := 1

const ACHIEVEMENTS := {
	"first_win": ["First Victory", "Win your first game."],
	"first_ranked": ["Into the Arena", "Finish a ranked game."],
	"placed": ["Placed", "Complete your placement matches."],
	"bronze": ["Bronze Badge", "Reach Bronze."],
	"silver": ["Silver Lining", "Reach Silver."],
	"gold": ["Golden", "Reach Gold."],
	"platinum": ["Platinum Mind", "Reach Platinum."],
	"diamond": ["Diamond Hands", "Reach Diamond."],
	"master": ["Master Class", "Reach Master."],
	"streak3": ["Heating Up", "Win 3 ranked games in a row."],
	"streak5": ["On Fire", "Win 5 ranked games in a row."],
	"giant": ["Giant Slayer", "Beat a player rated 150+ above you."],
	"accurate": ["Surgical", "Win a game with 90%+ accuracy."],
	"puzzle10": ["Puzzle Rookie", "Solve 10 puzzles."],
	"puzzle50": ["Puzzle Master", "Solve 50 puzzles."],
	"puzzle_streak5": ["In the Zone", "Solve 5 puzzles in a row."],
	"friend": ["Friendly Rivals", "Finish a game with a friend."],
	"daily3": ["Habit Forming", "Play 3 days in a row."],
	"daily7": ["Dedicated", "Play 7 days in a row."],
	"ladder5": ["Bot Hunter", "Beat 5 different bots."],
	"titan": ["Titan Tamer", "Draw or beat Titan."],
	"mate_knight": ["Horse Power", "Deliver checkmate with a knight."],
	"promote": ["Ascension", "Promote a pawn and win the game."],
	"graduate": ["Graduate", "Finish every Learn Chess lesson."],
}

var data: Dictionary = {}


func _ready() -> void:
	load_profile()
	_touch_daily()


func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"name": "You",
		"rating": Ranks.START_RATING,
		"peak": Ranks.START_RATING,
		"ranked_games": 0,
		"wins": 0, "losses": 0, "draws": 0,
		"streak": 0, "best_streak": 0,
		"history": [Ranks.START_RATING],
		"casual_games": 0,
		"puzzle_rating": 800,
		"puzzles_solved": 0,
		"puzzle_streak": 0,
		"puzzle_best_streak": 0,
		"puzzle_done": {},
		"beaten": {},
		"lessons": {},
		"stars": 0,
		"owned": {"walnut": true, "tournament": true, "classic": true},
		"theme": "walnut",
		"pieces": "classic",
		"accuracy": [],
		"achievements": {},
		"daily": {"last": "", "streak": 0, "quests_day": "", "quests": {}},
		"tc": "blitz",
		"settings": {"volume": 0.8, "legal": true, "coords": true, "autorotate": true, "quality": "auto", "anim_speed": 1.0, "confirm_resign": true},
	}


func load_profile() -> void:
	data = defaults()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			_merge(data, parsed)


func _merge(dst: Dictionary, src: Dictionary) -> void:
	for k in src:
		if dst.has(k) and dst[k] is Dictionary and src[k] is Dictionary and k != "puzzle_done" and k != "beaten" and k != "owned" and k != "achievements" and k != "quests":
			_merge(dst[k], src[k])
		else:
			dst[k] = src[k]


func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()
	changed.emit()


func reset() -> void:
	data = defaults()
	save()


func setting(key: String):
	return data["settings"].get(key)


func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	save()


func rating() -> int:
	return int(data["rating"])


func placement_left() -> int:
	return maxi(0, Ranks.PLACEMENT_GAMES - int(data["ranked_games"]))


# --- daily streak and quests -------------------------------------------------

func today() -> String:
	return Time.get_date_string_from_system()


func _touch_daily() -> void:
	var d: Dictionary = data["daily"]
	if d["quests_day"] != today():
		d["quests_day"] = today()
		d["quests"] = {"ranked_win": 0, "puzzles": 0, "games": 0, "claimed": false}
		save()


## Called whenever a game or puzzle is completed: keeps the day streak.
func mark_played() -> void:
	var d: Dictionary = data["daily"]
	var t := today()
	if d["last"] == t:
		return
	var yesterday := Time.get_date_string_from_unix_time(Time.get_unix_time_from_system() - 86400)
	d["streak"] = int(d["streak"]) + 1 if d["last"] == yesterday else 1
	d["last"] = t
	if int(d["streak"]) >= 3: unlock("daily3")
	if int(d["streak"]) >= 7: unlock("daily7")


const QUESTS := [
	{"id": "games", "text": "Play 2 games", "goal": 2, "stars": 10},
	{"id": "puzzles", "text": "Solve 3 puzzles", "goal": 3, "stars": 15},
	{"id": "ranked_win", "text": "Win a ranked game", "goal": 1, "stars": 20},
]


func quest_progress(id: String) -> int:
	_touch_daily()
	return int(data["daily"]["quests"].get(id, 0))


func bump_quest(id: String, n: int = 1) -> void:
	_touch_daily()
	var q: Dictionary = data["daily"]["quests"]
	var before := int(q.get(id, 0))
	q[id] = before + n
	for quest in QUESTS:
		if quest["id"] == id and before < quest["goal"] and int(q[id]) >= quest["goal"]:
			add_stars(quest["stars"])


func add_stars(n: int) -> void:
	data["stars"] = int(data["stars"]) + n


# --- achievements ------------------------------------------------------------

func unlock(id: String) -> void:
	if data["achievements"].has(id) or not ACHIEVEMENTS.has(id):
		return
	data["achievements"][id] = today()
	add_stars(25)
	achievement_unlocked.emit(id)


# --- results -----------------------------------------------------------------

## Applies a ranked result. Returns {"old", "new", "delta", "tier_up", "tier_down"}.
func apply_ranked(opp_rating: int, score: float) -> Dictionary:
	var old := rating()
	var games := int(data["ranked_games"])
	var d := Ranks.delta(old, opp_rating, score, games)
	var nr := clampi(old + d, 100, 3400)
	data["rating"] = nr
	data["peak"] = maxi(int(data["peak"]), nr)
	data["ranked_games"] = games + 1
	var hist: Array = data["history"]
	hist.append(nr)
	if hist.size() > 200:
		hist.pop_front()
	if score == 1.0:
		data["wins"] = int(data["wins"]) + 1
		data["streak"] = maxi(0, int(data["streak"])) + 1
		data["best_streak"] = maxi(int(data["best_streak"]), int(data["streak"]))
		bump_quest("ranked_win")
		add_stars(10)
		if opp_rating - old >= 150: unlock("giant")
	elif score == 0.0:
		data["losses"] = int(data["losses"]) + 1
		data["streak"] = mini(0, int(data["streak"])) - 1
		add_stars(2)
	else:
		data["draws"] = int(data["draws"]) + 1
		data["streak"] = 0
		add_stars(5)
	unlock("first_ranked")
	if int(data["ranked_games"]) >= Ranks.PLACEMENT_GAMES: unlock("placed")
	if int(data["streak"]) >= 3: unlock("streak3")
	if int(data["streak"]) >= 5: unlock("streak5")
	var tiers := {"bronze": 600, "silver": 900, "gold": 1200, "platinum": 1500, "diamond": 1800, "master": 2100}
	for k in tiers:
		if nr >= tiers[k]: unlock(k)
	bump_quest("games")
	mark_played()
	save()
	return {"old": old, "new": nr, "delta": nr - old,
		"tier_up": Ranks.tier_index(nr) > Ranks.tier_index(old),
		"tier_down": Ranks.tier_index(nr) < Ranks.tier_index(old),
		"div_change": Ranks.tier_name(nr) != Ranks.tier_name(old)}


func apply_casual(score: float, bot_id: String) -> void:
	data["casual_games"] = int(data["casual_games"]) + 1
	if score == 1.0:
		add_stars(5)
		if bot_id != "":
			data["beaten"][bot_id] = true
			if data["beaten"].size() >= 5: unlock("ladder5")
	if bot_id == "titan" and score >= 0.5:
		unlock("titan")
	bump_quest("games")
	mark_played()
	save()


func record_accuracy(acc: float) -> void:
	var a: Array = data["accuracy"]
	a.append(snappedf(acc, 0.1))
	if a.size() > 30:
		a.pop_front()
	save()


func average_accuracy(last_n: int = 10) -> float:
	var a: Array = data["accuracy"]
	if a.is_empty():
		return -1.0
	var s := 0.0
	var n := mini(last_n, a.size())
	for i in range(a.size() - n, a.size()):
		s += float(a[i])
	return s / n


## Puzzle result; returns rating delta.
func apply_puzzle(id: String, puzzle_rating: int, solved: bool) -> int:
	var old := int(data["puzzle_rating"])
	var first: bool = not data["puzzle_done"].has(id)
	var d := 0
	if first:
		d = roundi(32.0 * ((1.0 if solved else 0.0) - Ranks.expected(old, puzzle_rating)))
		data["puzzle_rating"] = clampi(old + d, 100, 3200)
	data["puzzle_done"][id] = solved or bool(data["puzzle_done"].get(id, false))
	if solved:
		data["puzzles_solved"] = int(data["puzzles_solved"]) + 1
		data["puzzle_streak"] = int(data["puzzle_streak"]) + 1
		data["puzzle_best_streak"] = maxi(int(data["puzzle_best_streak"]), int(data["puzzle_streak"]))
		add_stars(3)
		bump_quest("puzzles")
		if int(data["puzzles_solved"]) >= 10: unlock("puzzle10")
		if int(data["puzzles_solved"]) >= 50: unlock("puzzle50")
		if int(data["puzzle_streak"]) >= 5: unlock("puzzle_streak5")
	else:
		data["puzzle_streak"] = 0
	mark_played()
	save()
	return d


# --- cosmetics ---------------------------------------------------------------

func owns(id: String) -> bool:
	return data["owned"].has(id) or Themes.rank_unlocked(id, int(data["peak"]))


func buy(id: String, price: int) -> bool:
	if owns(id) or int(data["stars"]) < price:
		return false
	data["stars"] = int(data["stars"]) - price
	data["owned"][id] = true
	save()
	return true
