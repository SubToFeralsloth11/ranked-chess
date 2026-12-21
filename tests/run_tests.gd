extends Node
## Headless tests: rules (perft), notation, draws, engine tactics, bots,
## openings, ranks, puzzles and review classification.

var failures := 0
var passes := 0


func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
	else:
		failures += 1
		printerr("FAIL: " + what)


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	test_perft()
	test_fen_roundtrip()
	test_san()
	test_make_unmake_hash()
	test_status()
	test_engine()
	test_openings()
	test_bots()
	test_ranks()
	test_puzzles()
	test_lessons()
	test_review()
	print("tests: %d passed, %d failed (%d ms)" % [passes, failures, Time.get_ticks_msec() - t0])
	get_tree().quit(1 if failures > 0 else 0)


func test_perft() -> void:
	var cases := [
		[ChessBoard.START_FEN, [20, 400, 8902]],
		["r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", [48, 2039]],
		["8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", [14, 191, 2812]],
		["r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", [6, 264, 9467]],
		["rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", [44, 1486]],
	]
	for c in cases:
		var b := ChessBoard.new(c[0])
		for d in c[1].size():
			var n := b.perft(d + 1)
			check(n == c[1][d], "perft %s depth %d = %d (want %d)" % [c[0], d + 1, n, c[1][d]])


func test_fen_roundtrip() -> void:
	for f in [ChessBoard.START_FEN, "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1",
			"rnbqkbnr/ppp1pppp/8/3pP3/8/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 2"]:
		check(ChessBoard.new(f).get_fen() == f, "fen roundtrip " + f)


func _play(b: ChessBoard, sans: Array) -> bool:
	for s in sans:
		var m := b.move_from_san(s)
		if m == 0:
			return false
		b.make(m)
	return true


func test_san() -> void:
	var b := ChessBoard.new()
	check(b.san(b.move_from_uci("e2e4")) == "e4", "san e4")
	check(b.san(b.move_from_uci("g1f3")) == "Nf3", "san Nf3")
	# Knights on b1 and f3 can both reach d2.
	var d := ChessBoard.new("4k3/8/8/8/8/5N2/8/1N2K3 w - - 0 1")
	check(d.san(d.move_from_uci("b1d2")) == "Nbd2", "disambiguation by file")
	var r := ChessBoard.new("4k3/8/8/R7/8/8/8/R3K3 w - - 0 1")
	check(r.san(r.move_from_uci("a1a3")) == "R1a3", "disambiguation by rank")
	var c := ChessBoard.new("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
	check(c.san(c.move_from_uci("e1g1")) == "O-O", "san O-O")
	check(c.san(c.move_from_uci("e1c1")) == "O-O-O", "san O-O-O")
	var p := ChessBoard.new("3k4/4P3/8/8/8/8/8/4K3 w - - 0 1")
	check(p.san(p.move_from_uci("e7e8q")) == "e8=Q+", "san promotion check")
	var m := ChessBoard.new("6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
	check(m.san(m.move_from_uci("a1a8")) == "Ra8#", "san mate")
	var ep := ChessBoard.new("rnbqkbnr/ppp1pppp/8/3pP3/8/8/PPPP1PPP/RNBQKBNR w KQkq d6 0 3")
	check(ep.san(ep.move_from_uci("e5d6")) == "exd6", "san en passant")


func test_make_unmake_hash() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for game in 20:
		var b := ChessBoard.new()
		var fens: Array = []
		for ply in 80:
			var moves := b.legal_moves()
			if moves.is_empty():
				break
			fens.append(b.get_fen())
			b.make(moves[rng.randi() % moves.size()])
			var fresh := ChessBoard.new(b.get_fen())
			if fresh.hash != b.hash or fresh.mg != b.mg or fresh.eg != b.eg or fresh.phase != b.phase:
				check(false, "incremental state matches fresh board after " + b.get_fen())
				return
		for i in range(fens.size() - 1, -1, -1):
			b.unmake()
			if b.get_fen() != fens[i]:
				check(false, "unmake restores " + fens[i])
				return
	check(true, "random playouts make/unmake")


func test_status() -> void:
	var b := ChessBoard.new()
	check(_play(b, ["f3", "e5", "g4", "Qh4#"]), "fool's mate legal")
	check(b.status() == ChessBoard.Status.CHECKMATE, "fool's mate is checkmate")
	var s := ChessBoard.new("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
	check(s.status() == ChessBoard.Status.STALEMATE, "stalemate")
	check(ChessBoard.new("8/8/4k3/8/8/3NK3/8/8 w - - 0 1").status() == ChessBoard.Status.DRAW_MATERIAL, "K+N vs K is a draw")
	check(ChessBoard.new("8/8/4k3/8/8/3RK3/8/8 w - - 0 1").status() == ChessBoard.Status.ONGOING, "K+R vs K is not a draw")
	var r := ChessBoard.new()
	_play(r, ["Nf3", "Nf6", "Ng1", "Ng8", "Nf3", "Nf6", "Ng1"])
	check(r.status() == ChessBoard.Status.ONGOING, "two repetitions is not a draw")
	_play(r, ["Ng8"])
	check(r.status() == ChessBoard.Status.DRAW_REPETITION, "threefold repetition")


func test_engine() -> void:
	var e := ChessEngine.new()
	var res := e.analyze("6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1", 1, 4, 3000)
	check(res["lines"][0]["move"] == "a1a8" and res["lines"][0]["mate"] == 1, "engine finds back-rank mate in 1: %s" % str(res["lines"]))
	res = e.analyze("rnb1kbnr/pppp1ppp/8/4p3/4P2q/2N5/PPPP1PPP/R1BQKBNR w KQkq - 0 3", 1, 4, 3000)
	check(res["lines"][0]["move"] != "", "engine returns a move")
	# Free queen on d5: the knight on c3 should take it.
	res = e.analyze("rnb1kbnr/pppp1ppp/8/3q4/8/2N5/PPPP1PPP/R1BQKBNR w KQkq - 0 3", 1, 4, 3000)
	check(res["lines"][0]["move"] == "c3d5", "engine wins a hanging queen: %s" % str(res["lines"]))
	# Mate in 2: Qh6+?? no - classic: Rook lift ladder mate.
	res = e.analyze("6k1/8/6K1/8/8/8/8/R6R w - - 0 1", 1, 6, 4000)
	check(res["lines"][0]["mate"] > 0 and res["lines"][0]["mate"] <= 2, "engine sees short rook mate: %s" % str(res["lines"]))
	res = e.analyze(ChessBoard.START_FEN, 4, 3, 3000)
	check(res["lines"].size() == 4, "multipv returns 4 lines")
	var ok := true
	for i in range(1, res["lines"].size()):
		if Bot.line_value(res["lines"][i]) > Bot.line_value(res["lines"][i - 1]):
			ok = false
	check(ok, "multipv lines sorted best first")


func test_openings() -> void:
	for e in Openings.entries():
		var b := ChessBoard.new()
		for s in e["full"]:
			var m := b.move_from_san(s)
			if m == 0 or b.san(m) != s:
				check(false, "opening %s: move %s (%s)" % [e["name"], s, b.get_fen()])
				break
			b.make(m)
	check(Openings.name_for(["e4", "c5", "Nf3", "d6", "d4", "cxd4", "Nxd4", "Nf6", "Nc3", "a6"]) == "Sicilian: Najdorf", "names Najdorf")
	check(Openings.name_for(["e4", "e5", "Nf3", "Nc6", "Bb5"]) == "Ruy Lopez", "names Ruy Lopez")
	check(Openings.book_moves([]).has("e4") and Openings.book_moves([]).has("d4"), "book has first moves")


func test_bots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var b := ChessBoard.new("rnb1kbnr/pppp1ppp/8/3q4/8/2N5/PPPP1PPP/R1BQKBNR w KQkq - 0 3")
	var lines := [{"move": "c3d5", "cp": 900, "mate": 0}, {"move": "e2e4", "cp": 30, "mate": 0}, {"move": "a2a3", "cp": 0, "mate": 0}]
	var strong_best := 0
	var weak_best := 0
	for i in 200:
		if Bot.choose(lines, b, 2400, "solid", rng) == "c3d5": strong_best += 1
		if Bot.choose(lines, b, 400, "solid", rng) == "c3d5": weak_best += 1
	check(strong_best == 200, "2400 bot always takes a free queen (%d/200)" % strong_best)
	check(weak_best < 200 and weak_best > 60, "400 bot usually but not always takes it (%d/200)" % weak_best)
	var close := [{"move": "e2e4", "cp": 30, "mate": 0}, {"move": "d2d4", "cp": 25, "mate": 0}]
	var legal_ok := true
	for i in 100:
		var u := Bot.choose(close, ChessBoard.new(), 800, "greedy", rng)
		if ChessBoard.new().move_from_uci(u) == 0:
			legal_ok = false
	check(legal_ok, "bot moves are always legal")
	var mate := [{"move": "a1a8", "cp": 10000, "mate": 1}, {"move": "h2h3", "cp": 0, "mate": 0}]
	var mb := ChessBoard.new("6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1")
	var always := true
	for i in 50:
		if Bot.choose(mate, mb, 1200, "solid", rng) != "a1a8":
			always = false
	check(always, "club bots never miss mate in 1")
	check(Bot.search_params(400)["depth"] < Bot.search_params(2400)["depth"], "stronger bots search deeper")
	check(Bot.temperature(400) > Bot.temperature(1600) and Bot.temperature(1600) > Bot.temperature(2400), "stronger bots are more precise")
	var t := Bot.think_time([], 1500, 5.0, 0.0, 30, rng)
	check(t <= 0.8 * 1.45 + 0.01, "bots move fast when low on time (%f)" % t)
	var opp := Bot.ranked_opponent(1000, rng)
	check(absi(int(opp["rating"]) - 1000) <= 80, "ranked opponent near rating")


func test_ranks() -> void:
	check(Ranks.tier_name(550) == "Wood I", "Wood I at 550: " + Ranks.tier_name(550))
	check(Ranks.tier_name(600) == "Bronze III", "Bronze III at 600: " + Ranks.tier_name(600))
	check(Ranks.tier_name(1199) == "Silver I", "Silver I at 1199")
	check(Ranks.tier_name(2500) == "Grandmaster", "Grandmaster")
	check(Ranks.next_threshold(600) == 700, "next threshold from 600 is 700: %d" % Ranks.next_threshold(600))
	check(Ranks.delta(1000, 1000, 1.0, 30) > 0 and Ranks.delta(1000, 1000, 0.0, 30) < 0, "win gains, loss costs")
	check(Ranks.delta(1000, 1400, 1.0, 30) > Ranks.delta(1000, 600, 1.0, 30), "beating stronger players pays more")
	check(Ranks.delta(1000, 1000, 1.0, 0) > Ranks.delta(1000, 1000, 1.0, 30), "placement games move rating faster")


func test_puzzles() -> void:
	var f := FileAccess.open("res://data/puzzles.json", FileAccess.READ)
	var list: Array = JSON.parse_string(f.get_as_text())
	check(list.size() >= 60, "puzzle count %d" % list.size())
	var e := ChessEngine.new()
	for p in list:
		var b := ChessBoard.new(p["fen"])
		var ok := true
		for u in p["moves"]:
			var m := b.move_from_uci(u)
			if m == 0:
				ok = false
				break
			b.make(m)
		check(ok, "puzzle %s moves legal" % p["id"])
		if p["theme"] == "Mate in 1" or p["moves"].size() == 1 and b.status() == ChessBoard.Status.CHECKMATE:
			check(b.status() == ChessBoard.Status.CHECKMATE, "puzzle %s ends in mate" % p["id"])
			var res := e.analyze(p["fen"], 1, 3, 2000)
			check(res["lines"][0]["mate"] == 1, "engine solves mate-in-1 puzzle %s" % p["id"])


func test_lessons() -> void:
	var mates := {"mate": true, "draws": true}
	for l in Lessons.LIST:
		for i in l["steps"].size():
			var st: Dictionary = l["steps"][i]
			var what := "lesson %s step %d" % [l["id"], i + 1]
			var b := ChessBoard.new()
			check(b.set_fen(st["fen"]), what + " fen parses")
			match st["kind"]:
				"moves":
					var ok := true
					for u in st["moves"]:
						var m := b.move_from_uci(u)
						if m == 0:
							ok = false
							break
						b.make(m)
					check(ok, what + " moves are legal")
					if mates.has(l["id"]) and i == l["steps"].size() - 1 or l["id"] == "mate":
						check(b.status() == ChessBoard.Status.CHECKMATE, what + " ends in checkmate")
				"any":
					check(b.in_check() and not b.legal_moves().is_empty(), what + " starts in an escapable check")
				"stars":
					for s in st["stars"]:
						check(b.sq[ChessBoard.sq_from_name(s)] == 0, what + " star %s on an empty square" % s)
					check(_stars_reachable(st["fen"], st["stars"]), what + " every star can be collected")
				"info":
					pass
				_:
					check(false, what + " unknown kind")
	# Stalemate lesson really shows stalemate; its "careful" move really is a trap.
	check(ChessBoard.new("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1").status() == ChessBoard.Status.STALEMATE, "draws lesson shows stalemate")
	var trap := ChessBoard.new("k7/8/1K6/8/8/8/8/2Q5 w - - 0 1")
	trap.make(trap.move_from_uci("c1c7"))
	check(trap.status() == ChessBoard.Status.STALEMATE, "draws lesson has a stalemate trap")


## Breadth-first search over "move, then the other side passes" until every star is taken.
func _stars_reachable(fen: String, stars: Array) -> bool:
	var start := ChessBoard.new(fen)
	var queue := [[start.get_fen(), stars.duplicate()]]
	var seen := {}
	var n := 0
	while not queue.is_empty() and n < 20000:
		var cur: Array = queue.pop_front()
		n += 1
		var b := ChessBoard.new(cur[0])
		for m in b.legal_moves():
			var left: Array = cur[1].duplicate()
			left.erase(ChessBoard.sq_name(ChessBoard.m_to(m)))
			if left.is_empty():
				return true
			b.make(m)
			b.make_null()
			var f := b.get_fen()
			b.unmake_null()
			b.unmake()
			var key := f.split(" ")[0] + str(left)
			if not seen.has(key):
				seen[key] = true
				queue.append([f, left])
	return false


func test_review() -> void:
	var b := ChessBoard.new()
	var fens := [b.get_fen()]
	var ucis := ["e2e4", "f7f6", "d2d4", "g7g5", "d1h5"]
	var sans: Array = []
	for u in ucis:
		var m := b.move_from_uci(u)
		sans.append(b.san(m))
		b.make(m)
		fens.append(b.get_fen())
	var r := GameReview.new(fens, ucis, sans)
	# White-view evals: black's g5 throws the game away (mate follows).
	r.evals = [{"v": 20.0, "best": "e2e4", "gap": 10.0}, {"v": 30.0, "best": "e7e5", "gap": 5.0},
		{"v": 90.0, "best": "d2d4", "gap": 20.0}, {"v": 80.0, "best": "e7e6", "gap": 5.0},
		{"v": 3000.0, "best": "d1h5", "gap": 2000.0}, {"v": 3000.0, "best": "", "gap": 0.0}]
	r._classify()
	check(r.classes[3] == "blunder", "g5 is a blunder: " + str(r.classes))
	check(r.classes[0] == "best", "e4 is best")
	var w := r.summary(ChessBoard.WHITE)
	var bl := r.summary(ChessBoard.BLACK)
	check(w["accuracy"] > bl["accuracy"], "white more accurate than black")
	check(bl["key_ply"] == 3, "key moment for black is g5")
