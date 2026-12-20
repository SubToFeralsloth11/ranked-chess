class_name ChessEngine
extends RefCounted
## Alpha-beta search used when Stockfish is not available (desktop builds,
## tests, or a browser that cannot load the WebAssembly engine).
## Iterative deepening, transposition table, quiescence, null move,
## late move reductions, killer and history ordering, MultiPV at the root.

const INF := 1000000
const MATE := 100000
const MATE_BOUND := MATE - 1000
const TT_EXACT := 0
const TT_LOWER := 1
const TT_UPPER := 2

var stop := false
var nodes := 0
var _deadline := 0
var _node_limit := 0
var _aborted := false
var _tt := {}
var _killers := PackedInt32Array()
var _history := PackedInt32Array()
var b: ChessBoard


func _init() -> void:
	_killers.resize(256)
	_history.resize(64 * 64)


## Returns {"lines": [{"move", "cp", "mate"}], "depth", "nodes"}; lines are
## sorted best first, scores from the side to move.
func analyze(fen: String, multipv: int = 1, max_depth: int = 64, time_ms: int = 1000, node_limit: int = 0) -> Dictionary:
	b = ChessBoard.new(fen)
	return analyze_board(b, multipv, max_depth, time_ms, node_limit)


func analyze_board(board: ChessBoard, multipv: int = 1, max_depth: int = 64, time_ms: int = 1000, node_limit: int = 0) -> Dictionary:
	b = board
	stop = false
	_aborted = false
	nodes = 0
	_node_limit = node_limit
	_deadline = Time.get_ticks_msec() + time_ms
	_killers.fill(0)
	_history.fill(0)
	if _tt.size() > 300000:
		_tt.clear()
	var root := b.legal_moves()
	if root.is_empty():
		return {"lines": [], "depth": 0, "nodes": 0}
	var order: Array = []
	for m in root:
		order.append([m, 0])
	var best_lines: Array = []
	var depth_done := 0
	for depth in range(1, max_depth + 1):
		var scored: Array = []
		var k := mini(multipv, order.size())
		for i in order.size():
			var m: int = order[i][0]
			var alpha := -INF
			if scored.size() >= k:
				var sorted := scored.duplicate()
				sorted.sort_custom(func(x, y): return x[1] > y[1])
				alpha = sorted[k - 1][1]
			b.make(m)
			var sc: int
			if alpha == -INF:
				sc = -_search(depth - 1, -INF, INF, 1, true)
			else:
				sc = -_search(depth - 1, -alpha - 1, -alpha, 1, true)
				if sc > alpha and not _aborted:
					sc = -_search(depth - 1, -INF, -alpha, 1, true)
				elif sc >= alpha:
					# Fail-low bound equal to alpha: rank it strictly below.
					sc = alpha - 1
			b.unmake()
			if _aborted:
				break
			scored.append([m, sc])
		if _aborted:
			break
		scored.sort_custom(func(x, y): return x[1] > y[1])
		order = scored
		best_lines = scored.slice(0, mini(multipv, scored.size()))
		depth_done = depth
		if absi(scored[0][1]) >= MATE_BOUND and depth >= 2:
			break
		if Time.get_ticks_msec() > _deadline - (time_ms / 3) and depth >= 2:
			break
	if best_lines.is_empty():
		best_lines = [order[0]]
	var lines: Array = []
	for l in best_lines:
		lines.append(_line(l[0], l[1]))
	return {"lines": lines, "depth": depth_done, "nodes": nodes}


func _line(m: int, sc: int) -> Dictionary:
	var mate := 0
	var cp := sc
	if sc >= MATE_BOUND:
		mate = (MATE - sc + 1) / 2
		cp = 10000
	elif sc <= -MATE_BOUND:
		mate = -((MATE + sc + 1) / 2)
		cp = -10000
	return {"move": ChessBoard.uci(m), "cp": cp, "mate": mate}


func evaluate() -> int:
	var ph := mini(b.phase, 24)
	var s := (b.mg * ph + b.eg * (24 - ph)) / 24
	# Bishop pair and a little king safety pressure in the middlegame.
	var bw := 0
	var bb := 0
	for i in 64:
		var p := b.sq[i]
		if p == ChessBoard.BISHOP:
			bw += 1
		elif p == (ChessBoard.BISHOP | ChessBoard.BLACK_BIT):
			bb += 1
	if bw >= 2: s += 30
	if bb >= 2: s -= 30
	if b.side == ChessBoard.BLACK:
		s = -s
	return s + 10


func _time_up() -> bool:
	if stop:
		return true
	if _node_limit > 0 and nodes > _node_limit:
		return true
	return Time.get_ticks_msec() > _deadline


func _search(depth: int, alpha: int, beta: int, ply: int, allow_null: bool) -> int:
	nodes += 1
	if (nodes & 1023) == 0 and _time_up():
		_aborted = true
	if _aborted:
		return 0
	if b.halfmove >= 100 or b.repetitions() >= 2:
		return 0
	var in_chk := b.in_check()
	if in_chk:
		depth += 1
	if depth <= 0:
		return _quiesce(alpha, beta, ply)
	var key := b.hash
	var tt_move := 0
	var e = _tt.get(key)
	if e != null:
		tt_move = e[3]
		if e[0] >= depth:
			var ts: int = e[1]
			if ts >= MATE_BOUND: ts -= ply
			elif ts <= -MATE_BOUND: ts += ply
			if e[2] == TT_EXACT: return ts
			if e[2] == TT_LOWER and ts >= beta: return ts
			if e[2] == TT_UPPER and ts <= alpha: return ts
	var pv_node := beta - alpha > 1
	if allow_null and not in_chk and not pv_node and depth >= 3 and b.has_non_pawn_material(b.side) and evaluate() >= beta:
		b.make_null()
		var ns := -_search(depth - 3, -beta, -beta + 1, ply + 1, false)
		b.unmake_null()
		if _aborted:
			return 0
		if ns >= beta and ns < MATE_BOUND:
			return beta
	var moves := PackedInt32Array()
	b.gen_pseudo(moves)
	var scores := _order(moves, tt_move, ply)
	var best := -INF
	var best_move := 0
	var legal := 0
	var orig_alpha := alpha
	for i in moves.size():
		# selection sort step
		var bi := i
		for j in range(i + 1, moves.size()):
			if scores[j] > scores[bi]:
				bi = j
		if bi != i:
			var tm := moves[i]; moves[i] = moves[bi]; moves[bi] = tm
			var ts2 := scores[i]; scores[i] = scores[bi]; scores[bi] = ts2
		var m := moves[i]
		if not b.make(m):
			continue
		legal += 1
		var quiet := (ChessBoard.m_flags(m) & (ChessBoard.F_CAPTURE | ChessBoard.F_PROMO)) == 0
		var sc: int
		if legal == 1:
			sc = -_search(depth - 1, -beta, -alpha, ply + 1, true)
		else:
			var r := 0
			if depth >= 3 and quiet and not in_chk and legal > 3 and not b.in_check():
				r = 1 if legal < 8 else 2
			sc = -_search(depth - 1 - r, -alpha - 1, -alpha, ply + 1, true)
			if sc > alpha and (r > 0 or sc < beta):
				sc = -_search(depth - 1, -beta, -alpha, ply + 1, true)
		b.unmake()
		if _aborted:
			return 0
		if sc > best:
			best = sc
			best_move = m
		if sc > alpha:
			alpha = sc
			if alpha >= beta:
				if quiet and ply < 256:
					_killers[ply] = m
					_history[(m & 4095)] += depth * depth
				break
	if legal == 0:
		return -MATE + ply if in_chk else 0
	var flag := TT_EXACT
	if best <= orig_alpha:
		flag = TT_UPPER
	elif best >= beta:
		flag = TT_LOWER
	var store := best
	if store >= MATE_BOUND: store += ply
	elif store <= -MATE_BOUND: store -= ply
	_tt[key] = [depth, store, flag, best_move]
	return best


func _order(moves: PackedInt32Array, tt_move: int, ply: int) -> PackedInt32Array:
	var sc := PackedInt32Array()
	sc.resize(moves.size())
	var killer := _killers[ply] if ply < 256 else 0
	for i in moves.size():
		var m := moves[i]
		var f := ChessBoard.m_flags(m)
		var v := 0
		if m == tt_move:
			v = 10000000
		elif f & ChessBoard.F_CAPTURE:
			var victim := b.sq[ChessBoard.m_to(m)] & 7
			if f & ChessBoard.F_EP:
				victim = ChessBoard.PAWN
			var attacker := b.sq[ChessBoard.m_from(m)] & 7
			v = 1000000 + ChessBoard.SEE_VALUE[victim] * 10 - ChessBoard.SEE_VALUE[attacker] / 10
		elif f & ChessBoard.F_PROMO:
			v = 900000 + ChessBoard.m_promo(m)
		elif m == killer:
			v = 800000
		else:
			v = _history[m & 4095]
		sc[i] = v
	return sc


func _quiesce(alpha: int, beta: int, ply: int) -> int:
	nodes += 1
	if (nodes & 1023) == 0 and _time_up():
		_aborted = true
	if _aborted:
		return 0
	var stand := evaluate()
	if stand >= beta:
		return stand
	if stand > alpha:
		alpha = stand
	if ply > 40:
		return stand
	var moves := PackedInt32Array()
	b.gen_pseudo(moves, true)
	var scores := _order(moves, 0, mini(ply, 255))
	for i in moves.size():
		var bi := i
		for j in range(i + 1, moves.size()):
			if scores[j] > scores[bi]:
				bi = j
		if bi != i:
			var tm := moves[i]; moves[i] = moves[bi]; moves[bi] = tm
			var ts := scores[i]; scores[i] = scores[bi]; scores[bi] = ts
		var m := moves[i]
		var victim := b.sq[ChessBoard.m_to(m)] & 7
		if stand + ChessBoard.SEE_VALUE[victim] + 200 < alpha and not (ChessBoard.m_flags(m) & ChessBoard.F_PROMO):
			continue
		if not b.make(m):
			continue
		var sc := -_quiesce(-beta, -alpha, ply + 1)
		b.unmake()
		if _aborted:
			return 0
		if sc >= beta:
			return sc
		if sc > alpha:
			alpha = sc
	return alpha
