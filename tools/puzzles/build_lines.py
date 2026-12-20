#!/usr/bin/env python3
"""Derive Stockfish-verified solution lines for every candidate.

Usage: python3 build_lines.py [workers]   (reads candidates.csv, writes lines.json)

The solver's first move must match the Lichess solution. Every later move is
Stockfish's own choice (best defence for the opponent, best move for the
solver). The line is cut at the longest prefix where every solver move was
unique and the position is mate or clearly winning. Results are cached in
lines.json so the script can be resumed.
"""
import csv
import json
import os
import sys
from multiprocessing import Pool

import chess

import puzzle_check as pc

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "lines.json")
_eng = None


def build(cand):
    global _eng
    if _eng is None:
        _eng = pc.open_engine()
    board = chess.Board(cand["fen"])
    lich = cand["moves"].split()
    n_solver = (len(lich) + 1) // 2
    line, good, mated, reason = [], None, False, ""
    for k in range(n_solver):
        ok, why, best, score = pc.judge_solver(pc.analyse(_eng, board, 2))
        if k == 0 and best.uci() != lich[0]:
            reason = f"engine first move {best} != {lich[0]}"
            break
        if not ok:
            reason = f"solver move {k + 1}: {why}"
            break
        board.push(best)
        line.append(best.uci())
        if board.is_checkmate():
            good, mated = list(line), True
            break
        if score.score(mate_score=pc.MATE_CP) >= pc.WIN_CP:
            good = list(line)
        if k == n_solver - 1 or board.is_game_over():
            break
        reply = pc.analyse(_eng, board, 1)[0][0]
        board.push(reply)
        line.append(reply.uci())
    res = dict(cand, line=good, mated=mated, reason=reason)
    print(cand["lichess_id"], cand["theme"], good, mated, reason, flush=True)
    return res


def main():
    workers = int(sys.argv[1]) if len(sys.argv) > 1 else 3
    done = {}
    if os.path.exists(OUT):
        done = {r["lichess_id"]: r for r in json.load(open(OUT))}
    with open(os.path.join(HERE, "candidates.csv"), newline="") as f:
        todo = [r for r in csv.DictReader(f) if r["lichess_id"] not in done]
    with Pool(workers) as pool:
        for i, res in enumerate(pool.imap_unordered(build, todo)):
            done[res["lichess_id"]] = res
            if i % 10 == 9:
                json.dump(list(done.values()), open(OUT, "w"), indent=1)
    json.dump(list(done.values()), open(OUT, "w"), indent=1)


if __name__ == "__main__":
    main()
