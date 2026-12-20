class_name Ranks
## Rating tiers, divisions and Elo math.

const TIERS := [
	{"name": "Wood", "min": 0, "color": Color("#a8794f"), "glow": Color("#d9a36b")},
	{"name": "Bronze", "min": 600, "color": Color("#cd7f32"), "glow": Color("#f0a35e")},
	{"name": "Silver", "min": 900, "color": Color("#c0c8d4"), "glow": Color("#e8eef7")},
	{"name": "Gold", "min": 1200, "color": Color("#f5c542"), "glow": Color("#ffe58a")},
	{"name": "Platinum", "min": 1500, "color": Color("#4fd1c5"), "glow": Color("#a6fff5")},
	{"name": "Diamond", "min": 1800, "color": Color("#6fa8ff"), "glow": Color("#c3dcff")},
	{"name": "Master", "min": 2100, "color": Color("#b45cff"), "glow": Color("#e0b3ff")},
	{"name": "Grandmaster", "min": 2400, "color": Color("#ff4d6d"), "glow": Color("#ffb3c1")},
]
const PLACEMENT_GAMES := 5
const START_RATING := 800


static func tier_index(rating: int) -> int:
	var idx := 0
	for i in TIERS.size():
		if rating >= TIERS[i]["min"]:
			idx = i
	return idx


static func tier(rating: int) -> Dictionary:
	return TIERS[tier_index(rating)]


## Division 3 (lowest) .. 1 (highest) inside a tier; Grandmaster has none.
static func division(rating: int) -> int:
	var i := tier_index(rating)
	if i == TIERS.size() - 1:
		return 0
	var lo: int = TIERS[i]["min"]
	var hi: int = TIERS[i + 1]["min"]
	var step := (hi - lo) / 3.0
	return 3 - clampi(int((rating - lo) / step), 0, 2)


static func tier_name(rating: int) -> String:
	var d := division(rating)
	var n: String = tier(rating)["name"]
	return n if d == 0 else n + " " + ["", "I", "II", "III"][d]


## Rating needed for the next division or tier (-1 at the top).
static func next_threshold(rating: int) -> int:
	var i := tier_index(rating)
	if i == TIERS.size() - 1:
		return -1
	var lo: int = TIERS[i]["min"]
	var hi: int = TIERS[i + 1]["min"]
	var step := (hi - lo) / 3.0
	var k := clampi(int((rating - lo) / step), 0, 2)
	return int(round(lo + step * (k + 1)))


static func prev_threshold(rating: int) -> int:
	var i := tier_index(rating)
	var lo: int = TIERS[i]["min"]
	if i == TIERS.size() - 1:
		return lo
	var hi: int = TIERS[i + 1]["min"]
	var step := (hi - lo) / 3.0
	var k := clampi(int((rating - lo) / step), 0, 2)
	return int(round(lo + step * k))


static func expected(r: int, opp: int) -> float:
	return 1.0 / (1.0 + pow(10.0, (opp - r) / 400.0))


static func k_factor(rating: int, games: int) -> float:
	if games < PLACEMENT_GAMES:
		return 64.0
	if games < 20:
		return 40.0
	return 16.0 if rating >= 2100 else 28.0


## Rating change for a result (1 win, 0.5 draw, 0 loss).
static func delta(r: int, opp: int, score: float, games: int) -> int:
	var d := roundi(k_factor(r, games) * (score - expected(r, opp)))
	if score == 1.0:
		d = maxi(d, 1)
	elif score == 0.0:
		d = mini(d, -1)
	return d
