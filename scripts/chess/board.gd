class_name ChessBoard
extends RefCounted
## Chess rules: 64-square mailbox, legal move generation, make/unmake,
## FEN, SAN, repetition and draw detection. Also keeps an incremental
## piece-square evaluation and a Zobrist hash for the search engine.

const EMPTY := 0
const PAWN := 1
const KNIGHT := 2
const BISHOP := 3
const ROOK := 4
const QUEEN := 5
const KING := 6
const WHITE := 0
const BLACK := 1
const BLACK_BIT := 8

const F_CAPTURE := 1
const F_DOUBLE := 2
const F_EP := 4
const F_CASTLE := 8
const F_PROMO := 16

enum Status { ONGOING, CHECKMATE, STALEMATE, DRAW_FIFTY, DRAW_REPETITION, DRAW_MATERIAL }

const START_FEN := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const PIECE_CHARS := ".pnbrqk"
const MG_VALUE := [0, 82, 337, 365, 477, 1025, 0]
const EG_VALUE := [0, 94, 281, 297, 512, 936, 0]
const PHASE_W := [0, 0, 1, 1, 2, 4, 0]
const SEE_VALUE := [0, 100, 320, 330, 500, 900, 20000]
const STRIDE := 10

static var KNIGHT_T: Array = []
static var KING_T: Array = []
static var RAYS: Array = []   # RAYS[sq][dir] -> PackedInt32Array, dirs 0-3 orthogonal, 4-7 diagonal
static var Z_PIECE: Array = []  # [piece 0..14] -> PackedInt64Array(64)
static var Z_SIDE := 0
static var Z_CASTLE := PackedInt64Array()
static var Z_EP := PackedInt64Array()
static var CASTLE_MASK := PackedInt32Array()
static var PST_MG: Array = []  # [piece 0..14] -> PackedInt32Array(64), white-positive values
static var PST_EG: Array = []

var sq := PackedInt32Array()
var side := WHITE
var castling := 0
var ep := -1
var halfmove := 0
var fullmove := 1
var king_sq := PackedInt32Array([4, 60])
var hash := 0
var mg := 0
var eg := 0
var phase := 0
var stack := PackedInt64Array()
var ply := 0
var hist := PackedInt64Array()


static func _static_init() -> void:
	var kn := [[1, 2], [2, 1], [2, -1], [1, -2], [-1, -2], [-2, -1], [-2, 1], [-1, 2]]
	var kg := [[0, 1], [0, -1], [1, 0], [-1, 0], [1, 1], [-1, 1], [1, -1], [-1, -1]]
	var dirs := [[0, 1], [0, -1], [1, 0], [-1, 0], [1, 1], [-1, 1], [1, -1], [-1, -1]]
	for s in 64:
		var f := s % 8
		var r := s / 8
		var a := PackedInt32Array()
		for d in kn:
			if f + d[0] >= 0 and f + d[0] < 8 and r + d[1] >= 0 and r + d[1] < 8:
				a.append((r + d[1]) * 8 + f + d[0])
		KNIGHT_T.append(a)
		var b := PackedInt32Array()
		for d in kg:
			if f + d[0] >= 0 and f + d[0] < 8 and r + d[1] >= 0 and r + d[1] < 8:
				b.append((r + d[1]) * 8 + f + d[0])
		KING_T.append(b)
		var rays := []
		for d in dirs:
			var ray := PackedInt32Array()
			var x: int = f + d[0]
			var y: int = r + d[1]
			while x >= 0 and x < 8 and y >= 0 and y < 8:
				ray.append(y * 8 + x)
				x += d[0]
				y += d[1]
			rays.append(ray)
		RAYS.append(rays)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261220
	for p in 15:
		var t := PackedInt64Array()
		t.resize(64)
		for s in 64:
			t[s] = _rand64(rng)
		Z_PIECE.append(t)
	Z_SIDE = _rand64(rng)
	Z_CASTLE.resize(16)
	for i in 16:
		Z_CASTLE[i] = _rand64(rng)
	Z_EP.resize(8)
	for i in 8:
		Z_EP[i] = _rand64(rng)
	CASTLE_MASK.resize(64)
	CASTLE_MASK.fill(15)
	CASTLE_MASK[0] = 15 & ~2
	CASTLE_MASK[7] = 15 & ~1
	CASTLE_MASK[4] = 15 & ~3
	CASTLE_MASK[56] = 15 & ~8
	CASTLE_MASK[63] = 15 & ~4
	CASTLE_MASK[60] = 15 & ~12
	_build_pst()


static func _rand64(rng: RandomNumberGenerator) -> int:
	return (int(rng.randi()) << 32) ^ int(rng.randi())


static func _build_pst() -> void:
	# Tables are written as seen from White with rank 8 on the first row.
	var t_mg := [[], Pst.PAWN_MG, Pst.KNIGHT, Pst.BISHOP, Pst.ROOK, Pst.QUEEN, Pst.KING_MG]
	var t_eg := [[], Pst.PAWN_EG, Pst.KNIGHT, Pst.BISHOP, Pst.ROOK, Pst.QUEEN, Pst.KING_EG]
	PST_MG.resize(15)
	PST_EG.resize(15)
	for p in 15:
		var a := PackedInt32Array()
		a.resize(64)
		var b := PackedInt32Array()
		b.resize(64)
		var typ := p & 7
		if typ >= 1 and typ <= 6:
			for s in 64:
				var f := s % 8
				var r := s / 8
				var vi := (7 - r) * 8 + f if p < 8 else r * 8 + f
				var sgn := 1 if p < 8 else -1
				a[s] = sgn * (MG_VALUE[typ] + t_mg[typ][vi])
				b[s] = sgn * (EG_VALUE[typ] + t_eg[typ][vi])
		PST_MG[p] = a
		PST_EG[p] = b


static func mk(from: int, to: int, promo: int = 0, flags: int = 0) -> int:
	return from | (to << 6) | (promo << 12) | (flags << 16)


static func m_from(m: int) -> int:
	return m & 63


static func m_to(m: int) -> int:
	return (m >> 6) & 63


static func m_promo(m: int) -> int:
	return (m >> 12) & 7


static func m_flags(m: int) -> int:
	return m >> 16


static func sq_name(s: int) -> String:
	return "abcdefgh"[s % 8] + str(s / 8 + 1)


static func sq_from_name(n: String) -> int:
	if n.length() != 2:
		return -1
	var f := "abcdefgh".find(n[0])
	var r := "12345678".find(n[1])
	if f < 0 or r < 0:
		return -1
	return r * 8 + f


static func uci(m: int) -> String:
	var s := sq_name(m_from(m)) + sq_name(m_to(m))
	if m_promo(m):
		s += PIECE_CHARS[m_promo(m)]
	return s


static func piece_type(p: int) -> int:
	return p & 7


static func piece_color(p: int) -> int:
	return p >> 3


func _init(fen: String = START_FEN) -> void:
	set_fen(fen)


func duplicate_board() -> ChessBoard:
	var b := ChessBoard.new(get_fen())
	b.hist = hist.duplicate()
	return b


# --- FEN -------------------------------------------------------------------

func set_fen(fen: String) -> bool:
	var parts := fen.strip_edges().split(" ", false)
	if parts.size() < 4:
		return false
	sq.resize(64)
	sq.fill(0)
	hash = 0
	mg = 0
	eg = 0
	phase = 0
	var r := 7
	var f := 0
	for c in parts[0]:
		if c == "/":
			r -= 1
			f = 0
		elif c.is_valid_int():
			f += c.to_int()
		else:
			var typ := PIECE_CHARS.find(c.to_lower())
			if typ <= 0 or r < 0 or f > 7:
				return false
			var p := typ | (BLACK_BIT if c == c.to_lower() else 0)
			_put(r * 8 + f, p)
			if typ == KING:
				king_sq[piece_color(p)] = r * 8 + f
			f += 1
	side = WHITE if parts[1] == "w" else BLACK
	castling = 0
	if parts[2].contains("K"): castling |= 1
	if parts[2].contains("Q"): castling |= 2
	if parts[2].contains("k"): castling |= 4
	if parts[2].contains("q"): castling |= 8
	ep = sq_from_name(parts[3]) if parts[3] != "-" else -1
	halfmove = parts[4].to_int() if parts.size() > 4 else 0
	fullmove = maxi(1, parts[5].to_int()) if parts.size() > 5 else 1
	if side == BLACK:
		hash ^= Z_SIDE
	hash ^= Z_CASTLE[castling]
	if ep >= 0:
		hash ^= Z_EP[ep % 8]
	stack.resize(0)
	ply = 0
	hist.resize(0)
	return true


func get_fen() -> String:
	var s := ""
	for r in range(7, -1, -1):
		var empty := 0
		for f in 8:
			var p := sq[r * 8 + f]
			if p == 0:
				empty += 1
			else:
				if empty:
					s += str(empty)
					empty = 0
				var c: String = PIECE_CHARS[p & 7]
				s += c.to_upper() if p < 8 else c
		if empty:
			s += str(empty)
		if r > 0:
			s += "/"
	s += " w " if side == WHITE else " b "
	var c := ""
	if castling & 1: c += "K"
	if castling & 2: c += "Q"
	if castling & 4: c += "k"
	if castling & 8: c += "q"
	s += (c if c != "" else "-") + " "
	s += (sq_name(ep) if ep >= 0 else "-") + " " + str(halfmove) + " " + str(fullmove)
	return s


# --- incremental state -------------------------------------------------------

func _put(s: int, p: int) -> void:
	sq[s] = p
	hash ^= Z_PIECE[p][s]
	mg += PST_MG[p][s]
	eg += PST_EG[p][s]
	phase += PHASE_W[p & 7]


func _clear(s: int) -> void:
	var p := sq[s]
	sq[s] = 0
	hash ^= Z_PIECE[p][s]
	mg -= PST_MG[p][s]
	eg -= PST_EG[p][s]
	phase -= PHASE_W[p & 7]


# --- attacks -----------------------------------------------------------------

func is_attacked(s: int, by: int) -> bool:
	var f := s % 8
	var bb := by << 3
	if by == WHITE:
		if f > 0 and s >= 9 and sq[s - 9] == PAWN: return true
		if f < 7 and s >= 7 and sq[s - 7] == PAWN: return true
	else:
		if f > 0 and s + 7 < 64 and sq[s + 7] == (PAWN | BLACK_BIT): return true
		if f < 7 and s + 9 < 64 and sq[s + 9] == (PAWN | BLACK_BIT): return true
	var kn := KNIGHT | bb
	for t in KNIGHT_T[s]:
		if sq[t] == kn:
			return true
	var kg := KING | bb
	for t in KING_T[s]:
		if sq[t] == kg:
			return true
	var rays: Array = RAYS[s]
	var rk := ROOK | bb
	var bs := BISHOP | bb
	var qn := QUEEN | bb
	for d in 8:
		for t in rays[d]:
			var p := sq[t]
			if p:
				if p == qn or (p == rk if d < 4 else p == bs):
					return true
				break
	return false


func in_check(color: int = -1) -> bool:
	if color < 0:
		color = side
	return is_attacked(king_sq[color], color ^ 1)


func attackers_count(s: int, by: int) -> int:
	var n := 0
	var f := s % 8
	var bb := by << 3
	if by == WHITE:
		if f > 0 and s >= 9 and sq[s - 9] == PAWN: n += 1
		if f < 7 and s >= 7 and sq[s - 7] == PAWN: n += 1
	else:
		if f > 0 and s + 7 < 64 and sq[s + 7] == (PAWN | BLACK_BIT): n += 1
		if f < 7 and s + 9 < 64 and sq[s + 9] == (PAWN | BLACK_BIT): n += 1
	for t in KNIGHT_T[s]:
		if sq[t] == (KNIGHT | bb): n += 1
	for t in KING_T[s]:
		if sq[t] == (KING | bb): n += 1
	var rays: Array = RAYS[s]
	for d in 8:
		for t in rays[d]:
			var p := sq[t]
			if p:
				var ty := p & 7
				if (p >> 3) == by and (ty == QUEEN or (ty == ROOK if d < 4 else ty == BISHOP)):
					n += 1
				break
	return n


# --- move generation ---------------------------------------------------------

func gen_pseudo(out: PackedInt32Array, captures_only: bool = false) -> void:
	var us := side
	var them := us ^ 1
	var fwd := 8 if us == WHITE else -8
	var start_r := 1 if us == WHITE else 6
	var promo_r := 7 if us == WHITE else 0
	for s in 64:
		var p := sq[s]
		if p == 0 or (p >> 3) != us:
			continue
		var typ := p & 7
		match typ:
			PAWN:
				var f := s % 8
				var t := s + fwd
				if t >= 0 and t < 64:
					if sq[t] == 0:
						if t / 8 == promo_r:
							out.append(mk(s, t, QUEEN, F_PROMO))
							if not captures_only:
								out.append(mk(s, t, KNIGHT, F_PROMO))
								out.append(mk(s, t, ROOK, F_PROMO))
								out.append(mk(s, t, BISHOP, F_PROMO))
						elif not captures_only:
							out.append(mk(s, t))
							if s / 8 == start_r and sq[t + fwd] == 0:
								out.append(mk(s, t + fwd, 0, F_DOUBLE))
					for df in [-1, 1]:
						if f + df < 0 or f + df > 7:
							continue
						var c: int = t + df
						var cp := sq[c]
						if cp and (cp >> 3) == them:
							if c / 8 == promo_r:
								out.append(mk(s, c, QUEEN, F_PROMO | F_CAPTURE))
								if not captures_only:
									out.append(mk(s, c, KNIGHT, F_PROMO | F_CAPTURE))
									out.append(mk(s, c, ROOK, F_PROMO | F_CAPTURE))
									out.append(mk(s, c, BISHOP, F_PROMO | F_CAPTURE))
							else:
								out.append(mk(s, c, 0, F_CAPTURE))
						elif c == ep:
							out.append(mk(s, c, 0, F_EP | F_CAPTURE))
			KNIGHT:
				for t in KNIGHT_T[s]:
					var cp := sq[t]
					if cp == 0:
						if not captures_only:
							out.append(mk(s, t))
					elif (cp >> 3) == them:
						out.append(mk(s, t, 0, F_CAPTURE))
			KING:
				for t in KING_T[s]:
					var cp := sq[t]
					if cp == 0:
						if not captures_only:
							out.append(mk(s, t))
					elif (cp >> 3) == them:
						out.append(mk(s, t, 0, F_CAPTURE))
				if not captures_only:
					_gen_castles(out, s)
			_:
				var d0 := 4 if typ == BISHOP else 0
				var d1 := 4 if typ == ROOK else 8
				var rays: Array = RAYS[s]
				for d in range(d0, d1):
					for t in rays[d]:
						var cp := sq[t]
						if cp == 0:
							if not captures_only:
								out.append(mk(s, t))
						else:
							if (cp >> 3) == them:
								out.append(mk(s, t, 0, F_CAPTURE))
							break


func _gen_castles(out: PackedInt32Array, s: int) -> void:
	if side == WHITE:
		if s != 4:
			return
		if castling & 1 and sq[5] == 0 and sq[6] == 0 and sq[7] == ROOK \
				and not is_attacked(4, BLACK) and not is_attacked(5, BLACK) and not is_attacked(6, BLACK):
			out.append(mk(4, 6, 0, F_CASTLE))
		if castling & 2 and sq[3] == 0 and sq[2] == 0 and sq[1] == 0 and sq[0] == ROOK \
				and not is_attacked(4, BLACK) and not is_attacked(3, BLACK) and not is_attacked(2, BLACK):
			out.append(mk(4, 2, 0, F_CASTLE))
	else:
		if s != 60:
			return
		var br := ROOK | BLACK_BIT
		if castling & 4 and sq[61] == 0 and sq[62] == 0 and sq[63] == br \
				and not is_attacked(60, WHITE) and not is_attacked(61, WHITE) and not is_attacked(62, WHITE):
			out.append(mk(60, 62, 0, F_CASTLE))
		if castling & 8 and sq[59] == 0 and sq[58] == 0 and sq[57] == 0 and sq[56] == br \
				and not is_attacked(60, WHITE) and not is_attacked(59, WHITE) and not is_attacked(58, WHITE):
			out.append(mk(60, 58, 0, F_CASTLE))


func legal_moves() -> PackedInt32Array:
	var pseudo := PackedInt32Array()
	gen_pseudo(pseudo)
	var out := PackedInt32Array()
	for m in pseudo:
		if make(m):
			unmake()
			out.append(m)
	return out


# --- make / unmake -----------------------------------------------------------

## Plays a pseudo-legal move. Returns false (and leaves the board unchanged)
## when the move would leave the mover's king in check.
func make(m: int) -> bool:
	var base := ply * STRIDE
	if stack.size() < base + STRIDE:
		stack.resize(base + STRIDE * 16)
	var from := m & 63
	var to := (m >> 6) & 63
	var flags := m >> 16
	var p := sq[from]
	var captured := sq[to]
	stack[base] = m
	stack[base + 1] = captured
	stack[base + 2] = castling
	stack[base + 3] = ep
	stack[base + 4] = halfmove
	stack[base + 5] = hash
	stack[base + 6] = mg
	stack[base + 7] = eg
	stack[base + 8] = phase
	stack[base + 9] = fullmove
	ply += 1
	hist.append(hash)

	hash ^= Z_CASTLE[castling]
	if ep >= 0:
		hash ^= Z_EP[ep % 8]
	var us := side
	if flags & F_EP:
		var cs := to - 8 if us == WHITE else to + 8
		_clear(cs)
	elif captured:
		_clear(to)
	_clear(from)
	var promo := (m >> 12) & 7
	_put(to, (promo | (us << 3)) if promo else p)
	if flags & F_CASTLE:
		match to:
			6:
				_clear(7); _put(5, ROOK)
			2:
				_clear(0); _put(3, ROOK)
			62:
				_clear(63); _put(61, ROOK | BLACK_BIT)
			58:
				_clear(56); _put(59, ROOK | BLACK_BIT)
	if (p & 7) == KING:
		king_sq[us] = to
	castling &= CASTLE_MASK[from] & CASTLE_MASK[to]
	hash ^= Z_CASTLE[castling]
	ep = -1
	if flags & F_DOUBLE:
		ep = (from + to) >> 1
		hash ^= Z_EP[ep % 8]
	if (p & 7) == PAWN or captured or flags & F_EP:
		halfmove = 0
	else:
		halfmove += 1
	if us == BLACK:
		fullmove += 1
	side = us ^ 1
	hash ^= Z_SIDE
	if is_attacked(king_sq[us], side):
		unmake()
		return false
	return true


func unmake() -> void:
	ply -= 1
	hist.resize(hist.size() - 1)
	var base := ply * STRIDE
	var m: int = stack[base]
	var captured: int = stack[base + 1]
	var from := m & 63
	var to := (m >> 6) & 63
	var flags := m >> 16
	side ^= 1
	var us := side
	var p := sq[to]
	if (m >> 12) & 7:
		p = PAWN | (us << 3)
	sq[from] = p
	sq[to] = captured
	if flags & F_EP:
		sq[to - 8 if us == WHITE else to + 8] = PAWN | ((us ^ 1) << 3)
	if flags & F_CASTLE:
		match to:
			6:
				sq[5] = 0; sq[7] = ROOK
			2:
				sq[3] = 0; sq[0] = ROOK
			62:
				sq[61] = 0; sq[63] = ROOK | BLACK_BIT
			58:
				sq[59] = 0; sq[56] = ROOK | BLACK_BIT
	if (p & 7) == KING:
		king_sq[us] = from
	castling = stack[base + 2]
	ep = stack[base + 3]
	halfmove = stack[base + 4]
	hash = stack[base + 5]
	mg = stack[base + 6]
	eg = stack[base + 7]
	phase = stack[base + 8]
	fullmove = stack[base + 9]


func make_null() -> void:
	var base := ply * STRIDE
	if stack.size() < base + STRIDE:
		stack.resize(base + STRIDE * 16)
	stack[base] = -1
	stack[base + 3] = ep
	stack[base + 5] = hash
	stack[base + 4] = halfmove
	ply += 1
	hist.append(hash)
	if ep >= 0:
		hash ^= Z_EP[ep % 8]
	ep = -1
	side ^= 1
	hash ^= Z_SIDE


func unmake_null() -> void:
	ply -= 1
	hist.resize(hist.size() - 1)
	var base := ply * STRIDE
	side ^= 1
	ep = stack[base + 3]
	hash = stack[base + 5]
	halfmove = stack[base + 4]


# --- game state --------------------------------------------------------------

func repetitions() -> int:
	var n := 1
	var i := hist.size() - 2
	var stop := hist.size() - halfmove
	while i >= 0 and i >= stop:
		if hist[i] == hash:
			n += 1
		i -= 2
	return n


func insufficient_material() -> bool:
	var minors := [0, 0]
	var bishop_colors := {}
	for s in 64:
		var p := sq[s]
		if p == 0:
			continue
		var t := p & 7
		if t == PAWN or t == ROOK or t == QUEEN:
			return false
		if t == KNIGHT or t == BISHOP:
			minors[p >> 3] += 1
			if t == BISHOP:
				bishop_colors[((s % 8) + (s / 8)) % 2] = true
	var total: int = minors[0] + minors[1]
	if total <= 1:
		return true
	# Only bishops, all on the same colour.
	var only_bishops := true
	for s in 64:
		if (sq[s] & 7) == KNIGHT:
			only_bishops = false
	return only_bishops and bishop_colors.size() == 1


func status() -> Status:
	var moves := legal_moves()
	if moves.is_empty():
		return Status.CHECKMATE if in_check() else Status.STALEMATE
	if halfmove >= 100:
		return Status.DRAW_FIFTY
	if repetitions() >= 3:
		return Status.DRAW_REPETITION
	if insufficient_material():
		return Status.DRAW_MATERIAL
	return Status.ONGOING


func has_non_pawn_material(color: int) -> bool:
	for s in 64:
		var p := sq[s]
		if p and (p >> 3) == color:
			var t := p & 7
			if t != PAWN and t != KING:
				return true
	return false


func material(color: int) -> int:
	var n := 0
	for s in 64:
		var p := sq[s]
		if p and (p >> 3) == color:
			n += [0, 1, 3, 3, 5, 9, 0][p & 7]
	return n


# --- notation ----------------------------------------------------------------

func move_from_uci(u: String) -> int:
	if u.length() < 4:
		return 0
	var from := sq_from_name(u.substr(0, 2))
	var to := sq_from_name(u.substr(2, 2))
	var promo := 0
	if u.length() > 4:
		promo = PIECE_CHARS.find(u[4].to_lower())
	for m in legal_moves():
		if m_from(m) == from and m_to(m) == to and m_promo(m) == promo:
			return m
	return 0


func san(m: int) -> String:
	var from := m_from(m)
	var to := m_to(m)
	var flags := m_flags(m)
	var p := sq[from]
	var typ := p & 7
	var s := ""
	if flags & F_CASTLE:
		s = "O-O" if to % 8 == 6 else "O-O-O"
	else:
		if typ == PAWN:
			if flags & F_CAPTURE:
				s = "abcdefgh"[from % 8] + "x"
			s += sq_name(to)
			if m_promo(m):
				s += "=" + PIECE_CHARS[m_promo(m)].to_upper()
		else:
			s = PIECE_CHARS[typ].to_upper()
			var same_file := false
			var same_rank := false
			var ambiguous := false
			for o in legal_moves():
				if o != m and m_to(o) == to and sq[m_from(o)] == p:
					ambiguous = true
					if m_from(o) % 8 == from % 8: same_file = true
					if m_from(o) / 8 == from / 8: same_rank = true
			if ambiguous:
				if not same_file:
					s += "abcdefgh"[from % 8]
				elif not same_rank:
					s += str(from / 8 + 1)
				else:
					s += sq_name(from)
			if flags & F_CAPTURE:
				s += "x"
			s += sq_name(to)
	if make(m):
		if in_check():
			s += "#" if legal_moves().is_empty() else "+"
		unmake()
	return s


func move_from_san(s: String) -> int:
	var clean := s.replace("+", "").replace("#", "").replace("!", "").replace("?", "")
	for m in legal_moves():
		if san(m).replace("+", "").replace("#", "") == clean:
			return m
	return 0


func perft(depth: int) -> int:
	if depth == 0:
		return 1
	var moves := PackedInt32Array()
	gen_pseudo(moves)
	var n := 0
	for m in moves:
		if make(m):
			n += 1 if depth == 1 else perft(depth - 1)
			unmake()
	return n
