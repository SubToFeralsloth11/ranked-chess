class_name Bot
## Human-like move choice on top of engine MultiPV lines.
## Lower ratings: wider spread, missed tactics, greedy captures, occasional
## blunders. Higher ratings: near-best moves, always convert forced mates.

const PERSONAS := [
	{"id": "pip", "name": "Pip", "rating": 400, "style": "greedy", "color": "#8fd16a", "title": "Pawn Pusher",
		"bio": "Just learned how the knight moves. Loves grabbing anything that is not nailed down.",
		"hello": "Hi! Is the horse the one that jumps?", "win": "I won?! Wow!", "lose": "That was fun. Again!"},
	{"id": "rosa", "name": "Rosa", "rating": 650, "style": "greedy", "color": "#f2a65a", "title": "Weekend Player",
		"bio": "Plays at the park on Sundays. Attacks fast, defends later (maybe).",
		"hello": "Let's have a fun one!", "win": "Ha! Got you!", "lose": "Nice game, you earned that."},
	{"id": "carl", "name": "Carl", "rating": 850, "style": "aggressive", "color": "#e76f51", "title": "Coffee-Shop Hustler",
		"bio": "Goes for early queen attacks and cheap traps. Punish him and he folds.",
		"hello": "Hope you know your openings...", "win": "Should have seen that coming!", "lose": "Lucky. Rematch?"},
	{"id": "chloe", "name": "Chloe", "rating": 1050, "style": "solid", "color": "#4ea8de", "title": "School Club Captain",
		"bio": "Develops pieces, castles early, and waits for your mistake.",
		"hello": "Good luck, have fun.", "win": "Solid game from me.", "lose": "Well played. I need to study that."},
	{"id": "theo", "name": "Theo", "rating": 1250, "style": "tactical", "color": "#c77dff", "title": "Tactics Addict",
		"bio": "Solves 50 puzzles a day. Leaves a piece loose and he will find the fork.",
		"hello": "Watch your loose pieces.", "win": "Tactics win games.", "lose": "You out-calculated me. Respect."},
	{"id": "nina", "name": "Nina", "rating": 1450, "style": "aggressive", "color": "#ff5d8f", "title": "Knightmare",
		"bio": "Throws pawns at your king and sacrifices when it works.",
		"hello": "Hope your king is comfortable.", "win": "The attack always wins.", "lose": "You defended that perfectly."},
	{"id": "gus", "name": "Gus", "rating": 1650, "style": "gambit", "color": "#ffbe0b", "title": "Gambit Gus",
		"bio": "Will give you a pawn for the initiative every single game.",
		"hello": "Take my pawn. I dare you.", "win": "Initiative > material.", "lose": "Fine, the pawn was worth it."},
	{"id": "priya", "name": "Priya", "rating": 1850, "style": "solid", "color": "#2ec4b6", "title": "Club Champion",
		"bio": "Squeezes tiny advantages into won endgames.",
		"hello": "Let's see your endgame technique.", "win": "Small edges add up.", "lose": "Very clean. Well deserved."},
	{"id": "ivan", "name": "Ivan", "rating": 2100, "style": "tactical", "color": "#8338ec", "title": "International Master",
		"bio": "Calculates deep and rarely blunders. Beat him and you are seriously good.",
		"hello": "Show me what you have.", "win": "Good effort.", "lose": "Impressive. You played like a master."},
	{"id": "grace", "name": "Grace", "rating": 2400, "style": "solid", "color": "#ffd166", "title": "Grandmaster",
		"bio": "World-class understanding. Every move has a purpose.",
		"hello": "Good luck.", "win": "Thank you for the game.", "lose": "Bravo. Truly excellent chess."},
	{"id": "titan", "name": "Titan", "rating": 3000, "style": "engine", "color": "#ef233c", "title": "The Engine",
		"bio": "Stockfish at full strength. Nobody beats Titan. Can you draw?",
		"hello": "Calculating...", "win": "Result was forced from move 12.", "lose": "ERROR: this was not supposed to happen."},
]


static func persona(id: String) -> Dictionary:
	for p in PERSONAS:
		if p["id"] == id:
			return p
	return PERSONAS[0]


## Engine settings for a rating: search depth, MultiPV count, GDScript time.
static func search_params(rating: int) -> Dictionary:
	var depth := clampi(roundi(2.0 + (rating - 400) / 190.0), 1, 18)
	if rating >= 2900:
		depth = 20
	var multipv := 8 if rating < 1600 else (5 if rating < 2200 else 3)
	if rating >= 2900:
		multipv = 1
	var time_ms := clampi(250 + (rating - 400) / 2, 250, 1500)
	return {"depth": depth, "multipv": multipv, "time_ms": time_ms}


## Softmax temperature in centipawns: how far from best a bot drifts.
static func temperature(rating: int) -> float:
	if rating >= 2900:
		return 0.0
	return clampf(260.0 * exp(-(rating - 400) / 650.0), 4.0, 260.0)


static func blunder_chance(rating: int) -> float:
	return clampf((1550.0 - rating) / 1150.0, 0.0, 1.0) * 0.16


static func line_value(l: Dictionary) -> float:
	var mate: int = l.get("mate", 0)
	if mate > 0:
		return 20000.0 - mate * 50.0
	if mate < 0:
		return -20000.0 - mate * 50.0
	return float(l.get("cp", 0))


## Picks a move (UCI) from engine lines like a human of this rating would.
static func choose(lines: Array, board: ChessBoard, rating: int, style: String, rng: RandomNumberGenerator) -> String:
	var legal := board.legal_moves()
	if legal.is_empty():
		return ""
	if lines.is_empty():
		return ChessBoard.uci(legal[rng.randi() % legal.size()])
	var best := line_value(lines[0])
	var t := temperature(rating)
	if t <= 0.0:
		return lines[0]["move"]
	# Everyone above beginner level takes a forced mate they can see.
	if int(lines[0].get("mate", 0)) > 0 and (rating >= 900 or int(lines[0]["mate"]) == 1 and rng.randf() < 0.7):
		return lines[0]["move"]
	if rng.randf() < blunder_chance(rating):
		return _impulse_move(board, legal, style, rng)
	var weights: Array = []
	var total := 0.0
	for l in lines:
		var loss := maxf(0.0, best - line_value(l))
		var w := exp(-loss / t)
		w *= _style_bias(board, board.move_from_uci(l["move"]), rating, style)
		weights.append(w)
		total += w
	var r := rng.randf() * total
	for i in lines.size():
		r -= weights[i]
		if r <= 0.0:
			return lines[i]["move"]
	return lines[0]["move"]


static func _style_bias(board: ChessBoard, m: int, rating: int, style: String) -> float:
	if m == 0:
		return 1.0
	var w := 1.0
	var flags := ChessBoard.m_flags(m)
	var capture := (flags & ChessBoard.F_CAPTURE) != 0
	var gives_check := false
	if board.make(m):
		gives_check = board.in_check()
		board.unmake()
	var human := clampf((1800.0 - rating) / 1400.0, 0.0, 1.0)
	match style:
		"greedy":
			if capture: w *= 1.0 + 1.6 * human
		"aggressive", "gambit":
			if gives_check: w *= 1.4
			if capture: w *= 1.2
			var to_rank := ChessBoard.m_to(m) / 8
			if (board.side == ChessBoard.WHITE and to_rank >= 4) or (board.side == ChessBoard.BLACK and to_rank <= 3):
				w *= 1.15
		"tactical":
			if gives_check or capture: w *= 1.25
		"solid":
			if flags & ChessBoard.F_CASTLE: w *= 1.6
	if human > 0.0 and (capture or gives_check):
		w *= 1.0 + 0.5 * human
	return w


## A "hope chess" move: what a beginner plays without checking the reply.
static func _impulse_move(board: ChessBoard, legal: PackedInt32Array, style: String, rng: RandomNumberGenerator) -> String:
	var pool: Array = []
	for m in legal:
		var w := 1.0
		var f := ChessBoard.m_flags(m)
		if f & ChessBoard.F_CAPTURE: w += 3.0
		if board.make(m):
			if board.in_check(): w += 2.0
			board.unmake()
		var typ := board.sq[ChessBoard.m_from(m)] & 7
		if typ == ChessBoard.KING: w *= 0.3
		if style == "greedy" and f & ChessBoard.F_CAPTURE: w += 2.0
		pool.append([m, w])
	var total := 0.0
	for p in pool:
		total += p[1]
	var r := rng.randf() * total
	for p in pool:
		r -= p[1]
		if r <= 0.0:
			return ChessBoard.uci(p[0])
	return ChessBoard.uci(legal[0])


## How long a human of this rating would think, in seconds.
static func think_time(lines: Array, rating: int, clock_left: float, increment: float, ply: int, rng: RandomNumberGenerator) -> float:
	var base := 1.4 + rating / 1400.0
	if lines.size() >= 2:
		var gap := line_value(lines[0]) - line_value(lines[1])
		if gap > 250.0:
			base *= 0.45  # obvious move (recapture, only move)
		elif gap < 40.0:
			base *= 1.35  # many good options: think longer
	elif lines.size() == 1:
		base *= 0.4
	if ply < 10:
		base *= 0.45  # openings are played from memory
	if clock_left > 0.0:
		var budget := clock_left / 32.0 + increment * 0.8
		base = minf(base, budget * 1.6)
		if clock_left < 15.0:
			base = minf(base, 0.8)
	return clampf(base * rng.randf_range(0.55, 1.45), 0.35, 14.0)


## A ranked opponent generated near the player's rating.
static func ranked_opponent(player_rating: int, rng: RandomNumberGenerator) -> Dictionary:
	const FIRST := ["Alex", "Mira", "Jonas", "Sofia", "Kenji", "Lena", "Omar", "Ava", "Luca", "Zoe", "Ravi", "Nora",
		"Felix", "Ines", "Mateo", "Yuki", "Elif", "Tomas", "Hana", "Leo", "Maya", "Arjun", "Clara", "Dmitri", "Ola", "Sami"]
	const TAGS := ["Knight", "Rook", "Gambit", "Pawn", "Fork", "Castle", "Check", "Blitz", "Zugzwang", "Endgame", "Bishop", "Tempo"]
	const STYLES := ["solid", "aggressive", "tactical", "gambit"]
	var rating := clampi(player_rating + rng.randi_range(-70, 80), 250, 2900)
	var nm: String = FIRST[rng.randi() % FIRST.size()] + "_" + TAGS[rng.randi() % TAGS.size()] + str(rng.randi_range(1, 99))
	var hue := rng.randf()
	return {
		"id": "ranked", "name": nm, "rating": rating, "style": STYLES[rng.randi() % STYLES.size()],
		"color": "#" + Color.from_hsv(hue, 0.55, 0.95).to_html(false), "title": Ranks.tier_name(rating),
		"bio": "", "hello": "", "win": "gg", "lose": "gg wp",
	}
