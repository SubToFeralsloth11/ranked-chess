"""Shared Stockfish checks for Tactics Trainer puzzles.

Rules (applied to every solver move):
  * position legal (python-chess validity, move legal);
  * Stockfish (depth >= 18, MultiPV 2) best move equals the listed move;
  * it is the only good move: if best is mate, the second line is not a mate of the
    same or shorter length; otherwise best beats second by >= GAP_CP;
  * opponent replies equal Stockfish's best defence;
  * the puzzle ends in checkmate, or the final solver eval is >= WIN_CP.
Every analysis starts from a cleared hash (ucinewgame) so results are reproducible.
"""
import os

import chess
import chess.engine

DEPTH = 18
GAP_CP = 250
WIN_CP = 300
MATE_CP = 100000
ENGINE_CMD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sf.sh")


def open_engine():
    eng = chess.engine.SimpleEngine.popen_uci(ENGINE_CMD)
    eng.configure({"Hash": 16})
    return eng


def analyse(eng, board, multipv):
    infos = eng.analyse(board, chess.engine.Limit(depth=DEPTH), multipv=multipv, game=object())
    out = []
    for info in infos:
        if "pv" not in info or not info["pv"]:
            continue
        out.append((info["pv"][0], info["score"].pov(board.turn), info.get("depth", 0)))
    return out


def judge_solver(lines):
    """Return (ok, reason, best_move, best_score) for a solver-to-move MultiPV-2 result."""
    if not lines:
        return False, "no lines", None, None
    best_move, best, depth = lines[0]
    if depth < DEPTH:
        return False, f"depth {depth}", best_move, best
    if len(lines) == 1:  # only one legal move: trivially unique
        return True, "only legal move", best_move, best
    second = lines[1][1]
    if best.is_mate():
        if best.mate() <= 0:
            return False, "solver is getting mated", best_move, best
        if second.is_mate() and 0 < second.mate() <= best.mate():
            return False, f"second line also mates ({second})", best_move, best
        return True, "unique mate", best_move, best
    gap = best.score(mate_score=MATE_CP) - second.score(mate_score=MATE_CP)
    if gap < GAP_CP:
        return False, f"gap {gap}cp", best_move, best
    return True, f"gap {gap}cp", best_move, best


def score_text(s):
    return f"#{s.mate()}" if s.is_mate() else f"{s.score():+d}cp"


def verify_puzzle(eng, fen, moves, theme=None):
    """Verify a stored puzzle. Returns (ok, list_of_messages)."""
    msgs = []
    board = chess.Board(fen)
    if not board.is_valid():
        return False, ["invalid position"]
    if len(moves) not in (1, 3, 5):
        return False, [f"bad length {len(moves)}"]
    last_score = None
    for i, uci in enumerate(moves):
        mv = chess.Move.from_uci(uci)
        if mv not in board.legal_moves:
            return False, msgs + [f"ply {i}: illegal {uci}"]
        if i % 2 == 0:
            ok, why, best, score = judge_solver(analyse(eng, board, 2))
            if best != mv:
                return False, msgs + [f"ply {i}: engine prefers {best} over {uci}"]
            if not ok:
                return False, msgs + [f"ply {i}: {uci} not unique ({why})"]
            last_score = score
            msgs.append(f"{uci} {score_text(score)} {why}")
        else:
            best = analyse(eng, board, 1)[0][0]
            if best != mv:
                return False, msgs + [f"ply {i}: reply {uci} is not best defence {best}"]
            msgs.append(f"{uci} (best defence)")
        board.push(mv)
        if board.is_game_over() and i < len(moves) - 1:
            return False, msgs + [f"ply {i}: game over before line ends"]
    mated = board.is_checkmate()
    if not mated and last_score.score(mate_score=MATE_CP) < WIN_CP:
        return False, msgs + ["final position not clearly winning"]
    if theme and (theme.startswith("Mate in") or theme in ("Back Rank", "Smothered Mate")):
        if not mated:
            return False, msgs + ["mate theme without checkmate"]
        if theme.startswith("Mate in") and int(theme[-1]) != (len(moves) + 1) // 2:
            return False, msgs + ["mate length does not match theme"]
    return True, msgs
