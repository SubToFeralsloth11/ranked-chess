class_name GameReview
extends RefCounted
## Post-game analysis: evaluates every position, then classifies each move
## (best / great / excellent / good / inaccuracy / mistake / blunder) and
## computes accuracy the way popular chess sites do (from win-chance loss).

signal progress(done: int, total: int)
signal finished

const CLASS_COLORS := {
	"great": Color("#38bdf8"), "best": Color("#4ade80"), "excellent": Color("#86efac"), "good": Color("#a3b18a"),
	"book": Color("#c4a484"), "inaccuracy": Color("#facc15"), "mistake": Color("#fb923c"), "blunder": Color("#f87171"),
}
const CLASS_MARK := {"great": "!!", "best": "★", "excellent": "!", "good": "✔", "book": "≡", "inaccuracy": "?!", "mistake": "?", "blunder": "??"}

var fens: Array = []
var ucis: Array = []
var sans: Array = []
var evals: Array = []   # per position: {"v": white-view value, "best": uci, "gap": cp to 2nd best}
var classes: Array = [] # per ply
var drops: Array = []   # per ply (win% lost by the mover)
var done := false
var cancelled := false


func _init(f: Array, u: Array, s: Array) -> void:
	fens = f.duplicate()
	ucis = u.duplicate()
	sans = s.duplicate()


static func win_pct(cp: float) -> float:
	cp = clampf(cp, -1500.0, 1500.0)
	return 50.0 + 50.0 * (2.0 / (1.0 + exp(-0.00368208 * cp)) - 1.0)


func run() -> void:
	var web := OS.has_feature("web")
	var strong := Brain.is_strong()
	for i in fens.size():
		if cancelled:
			return
		var fen: String = fens[i]
		var b := ChessBoard.new(fen)
		var white_to_move := b.side == ChessBoard.WHITE
		var e := {"v": 0.0, "best": "", "gap": 0.0}
		if b.legal_moves().is_empty():
			e["v"] = (-3000.0 if white_to_move else 3000.0) if b.in_check() else 0.0
		else:
			var depth := 12 if strong else (3 if web else 5)
			var res: Dictionary = await Brain.analyze(fen, 2, depth, 700 if strong else 260)
			if cancelled:
				return
			var lines: Array = res["lines"]
			if not lines.is_empty():
				var v := clampf(Bot.line_value(lines[0]), -3000.0, 3000.0)
				e["v"] = v if white_to_move else -v
				e["best"] = lines[0]["move"]
				if lines.size() > 1:
					e["gap"] = Bot.line_value(lines[0]) - Bot.line_value(lines[1])
		evals.append(e)
		progress.emit(i + 1, fens.size())
	_classify()
	done = true
	finished.emit()


func _classify() -> void:
	classes.clear()
	drops.clear()
	for ply in ucis.size():
		var mover_white := ply % 2 == 0
		if ChessBoard.new(fens[0]).side == ChessBoard.BLACK:
			mover_white = not mover_white
		var before: float = evals[ply]["v"]
		var after: float = evals[ply + 1]["v"]
		if not mover_white:
			before = -before
			after = -after
		var drop := maxf(0.0, win_pct(before) - win_pct(after))
		drops.append(drop)
		var c := ""
		if ucis[ply] == evals[ply]["best"]:
			c = "great" if float(evals[ply]["gap"]) >= 180.0 and win_pct(after) > 40.0 and ply > 8 else "best"
		elif ply < 10 and Openings.name_for(sans.slice(0, ply + 1)) != "" and drop < 5.0:
			c = "book"
		elif drop < 2.0:
			c = "excellent"
		elif drop < 5.0:
			c = "good"
		elif drop < 10.0:
			c = "inaccuracy"
		elif drop < 20.0:
			c = "mistake"
		else:
			c = "blunder"
		classes.append(c)


func mover_is(ply: int, color: int) -> bool:
	var first := ChessBoard.new(fens[0]).side
	return (ply % 2 == 0) == (first == color)


func summary(color: int) -> Dictionary:
	var counts := {}
	for k in CLASS_COLORS:
		counts[k] = 0
	var acc_sum := 0.0
	var n := 0
	var worst := -1
	var worst_drop := 0.0
	for ply in classes.size():
		if not mover_is(ply, color):
			continue
		counts[classes[ply]] += 1
		var d: float = drops[ply]
		acc_sum += clampf(103.1668 * exp(-0.04354 * d) - 3.1669, 0.0, 100.0)
		n += 1
		if d > worst_drop:
			worst_drop = d
			worst = ply
	return {"accuracy": acc_sum / n if n > 0 else 100.0, "counts": counts, "key_ply": worst if worst_drop >= 10.0 else -1}
