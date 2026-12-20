#!/usr/bin/env python3
"""Verify data/puzzles.json with Stockfish (see puzzle_check.py for the rules).

Usage: python3 verify_puzzles.py [path/to/puzzles.json] [workers]
Exits non-zero if any puzzle fails.
"""
import json
import os
import sys
from collections import Counter
from multiprocessing import Pool

import puzzle_check as pc

HERE = os.path.dirname(os.path.abspath(__file__))
THEMES = {"Mate in 1", "Mate in 2", "Mate in 3", "Back Rank", "Fork", "Pin", "Skewer", "Discovered Attack",
          "Double Check", "Removing the Defender", "Deflection", "Decoy", "Promotion", "Hanging Piece",
          "Trapped Piece", "Smothered Mate", "Zwischenzug", "Sacrifice"}
KEYS = ["id", "fen", "moves", "rating", "theme", "title", "hint", "lesson"]
BANDS = [("500-900", 500, 900), ("900-1300", 900, 1300), ("1300-1700", 1300, 1700), ("1700-2200", 1700, 2201)]
_eng = None


def check(p):
    global _eng
    if _eng is None:
        _eng = pc.open_engine()
    ok, msgs = pc.verify_puzzle(_eng, p["fen"], p["moves"], p["theme"])
    return p["id"], ok, msgs


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "data", "puzzles.json")
    workers = int(sys.argv[2]) if len(sys.argv) > 2 else 3
    puzzles = json.load(open(path))
    errors = []
    for i, p in enumerate(puzzles):
        if list(p.keys()) != KEYS:
            errors.append(f"{p.get('id')}: keys {list(p.keys())}")
        if p["id"] != f"p{i + 1:03d}":
            errors.append(f"{p['id']}: id out of sequence")
        if p["theme"] not in THEMES:
            errors.append(f"{p['id']}: unknown theme {p['theme']}")
        if not 500 <= p["rating"] <= 2200:
            errors.append(f"{p['id']}: rating {p['rating']}")
    if [p["rating"] for p in puzzles] != sorted(p["rating"] for p in puzzles):
        errors.append("not sorted by rating")
    if len({p["fen"] for p in puzzles}) != len(puzzles):
        errors.append("duplicate FEN")
    with Pool(workers) as pool:
        for pid, ok, msgs in pool.imap(check, puzzles):
            print(f"{pid} {'PASS' if ok else 'FAIL'}: " + " | ".join(msgs), flush=True)
            if not ok:
                errors.append(f"{pid}: {msgs[-1]}")
    print()
    print(f"Puzzles: {len(puzzles)}   engine depth {pc.DEPTH}, MultiPV 2, gap >= {pc.GAP_CP}cp, final >= {pc.WIN_CP}cp or mate")
    print("By rating band:")
    for name, lo, hi in BANDS:
        print(f"  {name:>10}: {sum(lo <= p['rating'] < hi for p in puzzles)}")
    print("By theme:")
    for t, c in sorted(Counter(p["theme"] for p in puzzles).items(), key=lambda x: (-x[1], x[0])):
        print(f"  {t:>22}: {c}")
    print("By length (solver moves):", dict(sorted(Counter((len(p["moves"]) + 1) // 2 for p in puzzles).items())))
    if errors:
        print(f"\nFAILED ({len(errors)}):")
        for e in errors:
            print("  " + e)
        sys.exit(1)
    print(f"\nALL {len(puzzles)} PUZZLES PASSED")


if __name__ == "__main__":
    main()
