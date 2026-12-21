class_name ChessGame
extends Node
## One game (or puzzle): rules state, players, clocks, bot turns, online
## moves, results. Drives the BoardView and tells the HUD what happened.

signal moved(info: Dictionary)
signal ended(result: Dictionary)
signal turn_started(color: int)
signal thinking(color: int, on: bool)
signal chat(color: int, text: String)
signal promotion_needed(color: int)
signal puzzle_feedback(ok: bool, done: bool)
signal synced

var mode := "bot"            # ranked | bot | local | online | puzzle
var players: Array = [{}, {}]  # per colour: {kind: human|bot|remote, name, rating, style, color, id, persona}
var board: ChessBoard
var view: BoardView
var tc_base := 300.0         # seconds, <= 0 for untimed
var tc_inc := 0.0
var clocks := [0.0, 0.0]
var sans: Array = []
var ucis: Array = []
var fens: Array = []
var start_fen := ChessBoard.START_FEN
var running := false
var result: Dictionary = {}
var hints_left := 3
var local_color := ChessBoard.WHITE   # the human's colour (ranked/bot/online/puzzle)
var puzzle: Dictionary = {}
var puzzle_idx := 0
var puzzle_failed := false
var autorotate := true
var bot_evals: Array = [[], []]   # per colour: eval history from that bot's view

var _rng := RandomNumberGenerator.new()
var _token := 0
var _pending_promo := Vector2i(-1, -1)
var _low_time_warned := [false, false]
var _remote_grace := 0.0
var _anim_wait := 0.0


func _ready() -> void:
	_rng.randomize()


func setup(cfg: Dictionary, board_view: BoardView) -> void:
	view = board_view
	mode = cfg.get("mode", "bot")
	players = cfg.get("players", [{"kind": "human"}, {"kind": "human"}])
	tc_base = cfg.get("base", 300.0)
	tc_inc = cfg.get("inc", 0.0)
	start_fen = cfg.get("fen", ChessBoard.START_FEN)
	puzzle = cfg.get("puzzle", {})
	autorotate = mode == "local" and bool(Profile.setting("autorotate"))
	board = ChessBoard.new(start_fen)
	clocks = [tc_base, tc_base]
	sans.clear()
	ucis.clear()
	fens = [start_fen]
	result = {}
	hints_left = 3
	puzzle_idx = 0
	puzzle_failed = false
	bot_evals = [[], []]
	_low_time_warned = [false, false]
	local_color = ChessBoard.WHITE
	for c in 2:
		if players[c].get("kind") == "human" and players[1 - c].get("kind") != "human":
			local_color = c
	if mode == "puzzle":
		local_color = board.side
	view.board = board
	view.show_trays = mode != "puzzle"
	view.set_stars(puzzle.get("stars", []))
	view.show_legal = bool(Profile.setting("legal"))
	view.anim_speed = float(Profile.setting("anim_speed"))
	view.set_orientation(local_color if mode != "local" else board.side, false)
	view.reset_camera()
	view.sync(board, cfg.get("intro", true))
	view.set_last_move(-1, -1)
	view.set_check(-1)
	view.clear_arrows()
	if not view.move_input.is_connected(_on_move_input):
		view.move_input.connect(_on_move_input)
	running = true
	_update_interactive()
	if mode == "puzzle":
		_update_interactive()
		turn_started.emit.call_deferred(board.side)
		return
	Sfx.play("start", -2.0)
	for c in 2:
		var p: Dictionary = players[c]
		if p.get("kind") == "bot" and str(p.get("hello", "")) != "":
			chat.emit.call_deferred(c, p["hello"])
	_begin_turn.call_deferred(0.9 if cfg.get("intro", true) else 0.1)


func is_timed() -> bool:
	return tc_base > 0.0 and mode != "puzzle"


func player(c: int) -> Dictionary:
	return players[c]


func _update_interactive() -> void:
	if view == null:
		return
	var mask := 0
	if running:
		for c in 2:
			if players[c].get("kind") == "human":
				mask |= 1 << c
	view.interactive = mask


func _begin_turn(delay: float = 0.0) -> void:
	if not running:
		return
	turn_started.emit(board.side)
	var p: Dictionary = players[board.side]
	if p.get("kind") == "bot":
		_bot_turn(delay)


func _process(dt: float) -> void:
	# Clocks start once White has made the first move.
	if not running or not is_timed() or sans.is_empty():
		return
	var c := board.side
	clocks[c] -= dt
	if clocks[c] <= 10.0 and not _low_time_warned[c] and players[c].get("kind") == "human" and tc_base >= 60.0:
		_low_time_warned[c] = true
		Sfx.play("clock", -2.0)
	if clocks[c] <= 0.0:
		clocks[c] = 0.0
		if players[c].get("kind") == "remote":
			# Their own client reports the flag; give the network a moment.
			_remote_grace += dt
			if _remote_grace < 3.0:
				return
		_flag(c)


func _flag(c: int) -> void:
	var other := c ^ 1
	if mode == "online" and players[c].get("kind") == "human":
		Net.send({"k": "flag"})
	if _cannot_mate(other):
		_finish(-1, "timeout vs insufficient material")
	else:
		_finish(other, "timeout")


func _cannot_mate(c: int) -> bool:
	var minors := 0
	for s in 64:
		var p := board.sq[s]
		if p and (p >> 3) == c:
			var t := p & 7
			if t == ChessBoard.PAWN or t == ChessBoard.ROOK or t == ChessBoard.QUEEN:
				return false
			if t == ChessBoard.KNIGHT or t == ChessBoard.BISHOP:
				minors += 1
	return minors <= 1


# --- human input -------------------------------------------------------------------

func _on_move_input(from: int, to: int) -> void:
	if not running:
		return
	var p := board.sq[from]
	if p == 0 or (p >> 3) != board.side or players[board.side].get("kind") != "human":
		return
	var candidates: Array = []
	for m in board.legal_moves():
		if ChessBoard.m_from(m) == from and ChessBoard.m_to(m) == to:
			candidates.append(m)
	if candidates.is_empty():
		return
	if candidates.size() > 1:
		_pending_promo = Vector2i(from, to)
		promotion_needed.emit(board.side)
		return
	_human_move(candidates[0], view.last_input_was_drop)


func choose_promotion(piece_type: int) -> void:
	if _pending_promo.x < 0:
		return
	var from := _pending_promo.x
	var to := _pending_promo.y
	_pending_promo = Vector2i(-1, -1)
	if piece_type <= 0:
		view.sync(board)
		_refresh_marks()
		return
	for m in board.legal_moves():
		if ChessBoard.m_from(m) == from and ChessBoard.m_to(m) == to and ChessBoard.m_promo(m) == piece_type:
			_human_move(m, false)
			return


func _human_move(m: int, dropped: bool) -> void:
	if mode == "puzzle":
		_puzzle_move(m, dropped)
		return
	play_move(m, dropped)
	if mode == "online":
		Net.send({"k": "move", "uci": ChessBoard.uci(m), "clock": clocks[board.side ^ 1]})


# --- core -----------------------------------------------------------------------

## Plays a legal move with animation, sound and bookkeeping.
func play_move(m: int, dropped: bool = false) -> void:
	var mover := board.side
	var san := board.san(m)
	var flags := ChessBoard.m_flags(m)
	var gives_check := false
	if board.make(m):
		gives_check = board.in_check()
		board.unmake()
	var sound := "move"
	if gives_check:
		sound = "check"
	elif ChessBoard.m_promo(m):
		sound = "promote"
	elif flags & ChessBoard.F_CASTLE:
		sound = "castle"
	elif flags & ChessBoard.F_CAPTURE:
		sound = "capture"
	var captured := board.sq[ChessBoard.m_to(m)] & 7
	if flags & ChessBoard.F_EP:
		captured = ChessBoard.PAWN
	var piece := board.sq[ChessBoard.m_from(m)] & 7
	_anim_wait = view.animate_move(m, sound, dropped)
	board.make(m)
	sans.append(san)
	ucis.append(ChessBoard.uci(m))
	fens.append(board.get_fen())
	if is_timed() and sans.size() > 1:
		clocks[mover] += tc_inc
	_remote_grace = 0.0
	_refresh_marks()
	if autorotate:
		get_tree().create_timer(_anim_wait * 0.6).timeout.connect(func():
			if running:
				view.set_orientation(board.side))
	var info := {"san": san, "uci": ChessBoard.uci(m), "color": mover, "ply": sans.size(), "capture": captured,
		"piece": piece, "check": gives_check, "opening": Openings.name_for(sans)}
	moved.emit(info)
	_update_interactive()
	var st := board.status()
	if st != ChessBoard.Status.ONGOING:
		match st:
			ChessBoard.Status.CHECKMATE:
				if piece == ChessBoard.KNIGHT and players[mover].get("kind") == "human":
					Profile.unlock("mate_knight")
				_finish(mover, "checkmate")
			ChessBoard.Status.STALEMATE:
				_finish(-1, "stalemate")
			ChessBoard.Status.DRAW_FIFTY:
				_finish(-1, "50-move rule")
			ChessBoard.Status.DRAW_REPETITION:
				_finish(-1, "threefold repetition")
			ChessBoard.Status.DRAW_MATERIAL:
				_finish(-1, "insufficient material")
		return
	_begin_turn(_anim_wait)


func _refresh_marks() -> void:
	if ucis.is_empty():
		view.set_last_move(-1, -1)
	else:
		var u: String = ucis[-1]
		view.set_last_move(ChessBoard.sq_from_name(u.substr(0, 2)), ChessBoard.sq_from_name(u.substr(2, 2)))
	view.set_check(board.king_sq[board.side] if board.in_check() else -1)
	view.clear_arrows()


func _finish(winner: int, reason: String) -> void:
	if not running:
		return
	running = false
	_token += 1
	_update_interactive()
	view.deselect()
	result = {"winner": winner, "reason": reason, "mode": mode, "plies": sans.size()}
	if reason == "checkmate":
		view.topple_king(board.king_sq[winner ^ 1])
	for c in 2:
		var p: Dictionary = players[c]
		if p.get("kind") == "bot":
			var line: String = p.get("win", "") if winner == c else (p.get("lose", "") if winner == (c ^ 1) else "Good game.")
			if line != "":
				chat.emit(c, line)
	ended.emit(result)


func resign(color: int) -> void:
	if not running:
		return
	if mode == "online" and players[color].get("kind") == "human":
		Net.send({"k": "resign"})
	_finish(color ^ 1, "resignation")


func agree_draw() -> void:
	_finish(-1, "agreement")


func abort() -> void:
	running = false
	_token += 1
	Brain.cancel_all()
	_update_interactive()


## Takes back the last full turn (casual games vs bots).
func takeback() -> bool:
	if not running or mode != "bot" and mode != "local":
		return false
	var undo := 1
	if mode == "bot":
		undo = 2 if board.side == local_color else 1
	if sans.size() < undo:
		return false
	_token += 1
	thinking.emit(local_color ^ 1, false)
	for i in undo:
		board.unmake()
		sans.pop_back()
		ucis.pop_back()
		fens.pop_back()
	view.sync(board)
	_refresh_marks()
	_update_interactive()
	synced.emit()
	_begin_turn()
	return true


## Shows the engine's suggestion as an arrow. Returns false if none left.
func hint() -> bool:
	if hints_left <= 0 or not running or players[board.side].get("kind") != "human":
		return false
	hints_left -= 1
	var fen := board.get_fen()
	var res: Dictionary = await Brain.analyze(fen, 1, 14, 900)
	if not running or board.get_fen() != fen or res["lines"].is_empty():
		return true
	var u: String = res["lines"][0]["move"]
	var a := ChessBoard.sq_from_name(u.substr(0, 2))
	var b := ChessBoard.sq_from_name(u.substr(2, 2))
	view.clear_arrows()
	view.set_hint(a, b)
	view.show_arrow(a, b, Color(0.3, 0.75, 1.0, 0.8))
	return true


# --- bots -----------------------------------------------------------------------

func _bot_turn(delay: float) -> void:
	_token += 1
	var my := _token
	var c := board.side
	var p: Dictionary = players[c]
	var rating: int = p.get("rating", 1200)
	thinking.emit(c, true)
	var t0 := Time.get_ticks_msec()
	var fen := board.get_fen()
	var move_uci := ""
	var lines: Array = []
	if rating >= 900 and sans.size() < 18 and start_fen == ChessBoard.START_FEN:
		var book := Openings.book_moves(sans)
		var book_p := clampf((rating - 700) / 1000.0, 0.3, 0.95)
		if not book.is_empty() and _rng.randf() < book_p:
			var m := board.move_from_san(book[_rng.randi() % book.size()])
			if m:
				move_uci = ChessBoard.uci(m)
	if move_uci == "":
		var sp := Bot.search_params(rating)
		var think_cap := 2500 if rating < 2900 else 3500
		var res: Dictionary = await Brain.analyze(fen, sp["multipv"], sp["depth"], mini(think_cap, maxi(sp["time_ms"], 400)))
		if my != _token or not running or board.get_fen() != fen:
			return
		lines = res["lines"]
		move_uci = Bot.choose(lines, board, rating, p.get("style", "solid"), _rng)
		_bot_react(c, lines)
	var think := Bot.think_time(lines, rating, clocks[c] if is_timed() else -1.0, tc_inc, sans.size(), _rng)
	if p.get("style") == "engine":
		think = minf(think, 1.6)
	think += delay
	var elapsed := (Time.get_ticks_msec() - t0) / 1000.0
	if think > elapsed:
		await get_tree().create_timer(think - elapsed).timeout
	if my != _token or not running or board.get_fen() != fen:
		return
	thinking.emit(c, false)
	var mv := board.move_from_uci(move_uci)
	if mv == 0:
		var legal := board.legal_moves()
		mv = legal[0]
	play_move(mv)


## Bot banter when the evaluation swings.
func _bot_react(c: int, lines: Array) -> void:
	if lines.is_empty():
		return
	var v := Bot.line_value(lines[0])
	var hist: Array = bot_evals[c]
	var p: Dictionary = players[c]
	if not hist.is_empty() and p.get("id", "") != "ranked":
		var prev: float = hist[-1]
		if v - prev > 280.0 and _rng.randf() < 0.6:
			chat.emit(c, ["Oh? Thank you!", "I'll take that.", "Was that a gift?", "Interesting choice..."][_rng.randi() % 4])
		elif prev - v > 280.0 and _rng.randf() < 0.6:
			chat.emit(c, ["Hmm. Nice move.", "Didn't see that.", "Ouch.", "Okay, okay..."][_rng.randi() % 4])
		elif v >= 9000.0 and prev < 9000.0:
			chat.emit(c, "I see a mate...")
	hist.append(v)


# --- online -----------------------------------------------------------------------

func remote_message(msg: Dictionary) -> void:
	match msg.get("k", ""):
		"move":
			if not running or players[board.side].get("kind") != "remote":
				return
			var m := board.move_from_uci(str(msg.get("uci", "")))
			if m == 0:
				return
			var mover := board.side
			play_move(m)
			if is_timed() and msg.has("clock"):
				clocks[mover] = float(msg["clock"])
		"resign":
			if running:
				_finish(local_color, "resignation")
		"flag":
			if running:
				_flag(local_color ^ 1)
		"draw_accept":
			agree_draw()


# --- puzzles ----------------------------------------------------------------------

func _puzzle_move(m: int, dropped: bool) -> void:
	if puzzle.has("stars"):
		_star_move(m, dropped)
		return
	if puzzle.get("any", false):
		# Lesson step where every legal move is right (e.g. escape a check).
		play_move(m, dropped)
		running = false
		_update_interactive()
		puzzle_feedback.emit(true, true)
		return
	var expected: String = puzzle["moves"][puzzle_idx]
	var u := ChessBoard.uci(m)
	var ok := u == expected
	if not ok and puzzle_idx == puzzle["moves"].size() - 1:
		# Any other mate also solves a mating puzzle.
		if board.make(m):
			ok = board.in_check() and board.legal_moves().is_empty()
			board.unmake()
	if not ok:
		puzzle_failed = true
		play_move(m, dropped)
		running = false
		_update_interactive()
		puzzle_feedback.emit(false, false)
		Sfx.play("wrong")
		await get_tree().create_timer(0.85).timeout
		board.unmake()
		sans.pop_back()
		ucis.pop_back()
		fens.pop_back()
		view.sync(board)
		_refresh_marks()
		running = true
		_update_interactive()
		return
	play_move(m, dropped)
	puzzle_idx += 1
	if puzzle_idx >= puzzle["moves"].size():
		running = false
		_update_interactive()
		puzzle_feedback.emit(true, true)
		return
	puzzle_feedback.emit(true, false)
	running = false
	_update_interactive()
	await get_tree().create_timer(0.55 + _anim_wait).timeout
	running = true
	var reply := board.move_from_uci(puzzle["moves"][puzzle_idx])
	puzzle_idx += 1
	play_move(reply)
	_update_interactive()


## Lesson "collect the stars": the player's side moves again after every
## move (the other side passes), and a move onto a star collects it.
func _star_move(m: int, dropped: bool) -> void:
	var to := ChessBoard.m_to(m)
	_anim_wait = view.animate_move(m, "move", dropped)
	board.make(m)
	board.make_null()
	view.set_last_move(ChessBoard.m_from(m), to)
	running = false
	_update_interactive()
	var token := _token
	var b := board
	await get_tree().create_timer(_anim_wait * 0.8).timeout
	if token != _token or b != board:
		return
	var got := view.collect_star(to)
	var done := view.stars_left() == 0
	running = not done
	_update_interactive()
	if got and not done:
		Sfx.play("correct", -8.0, 0.0)
	puzzle_feedback.emit(got, done)


## Plays the remaining solution automatically.
func puzzle_show_solution() -> void:
	if puzzle.has("stars") or puzzle.get("any", false):
		return
	running = false
	_update_interactive()
	puzzle_failed = true
	while puzzle_idx < puzzle["moves"].size():
		var m := board.move_from_uci(puzzle["moves"][puzzle_idx])
		if m == 0:
			break
		running = true
		play_move(m)
		running = false
		puzzle_idx += 1
		await get_tree().create_timer(0.8).timeout
	_update_interactive()
