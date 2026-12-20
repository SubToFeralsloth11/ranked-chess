#!/usr/bin/env python3
"""Pick puzzle candidates from a slice of the Lichess puzzle database (CC0).

Usage: python3 select_candidates.py lichess_db_puzzle.csv > candidates.csv

The Lichess FEN is the position *before* the opponent's last move; the first
UCI move in "Moves" is that opponent move. We apply it so the stored FEN has
the solver to move, and keep only the solver's line (1-3 solver moves).
Candidates are real-game positions; build_puzzles.py re-derives every line
with Stockfish and keeps only those passing the strict checks.
"""
import csv
import sys

import chess

# Lichess theme tag -> our theme, highest priority first.
THEME_MAP = [
    ("smotheredMate", "Smothered Mate"),
    ("doubleCheck", "Double Check"),
    ("backRankMate", "Back Rank"),
    ("promotion", "Promotion"),
    ("trappedPiece", "Trapped Piece"),
    ("intermezzo", "Zwischenzug"),
    ("skewer", "Skewer"),
    ("discoveredAttack", "Discovered Attack"),
    ("capturingDefender", "Removing the Defender"),
    ("attraction", "Decoy"),
    ("deflection", "Deflection"),
    ("pin", "Pin"),
    ("fork", "Fork"),
    ("mateIn1", "Mate in 1"),
    ("mateIn2", "Mate in 2"),
    ("mateIn3", "Mate in 3"),
    ("sacrifice", "Sacrifice"),
    ("hangingPiece", "Hanging Piece"),
]

BANDS = [(500, 900), (900, 1300), (1300, 1700), (1700, 2200)]
PER_CELL = 6  # candidates per (band, theme)


def band_of(r):
    for i, (lo, hi) in enumerate(BANDS):
        if lo <= r < hi or (i == len(BANDS) - 1 and r == hi):
            return i
    return None


def main(path):
    cells = {}
    with open(path, newline="") as f:
        for row in csv.DictReader(f):
            if not row.get("GameUrl"):  # truncated trailing row of a partial download
                continue
            rating = int(row["Rating"])
            b = band_of(rating)
            if b is None:
                continue
            if int(row["Popularity"]) < 90 or int(row["NbPlays"]) < 1500 or int(row["RatingDeviation"]) > 90:
                continue
            moves = row["Moves"].split()
            solver = moves[1:]
            if len(solver) not in (1, 3, 5):
                continue
            tags = set(row["Themes"].split())
            theme = next((ours for tag, ours in THEME_MAP if tag in tags), None)
            if theme is None:
                continue
            board = chess.Board(row["FEN"])
            board.push_uci(moves[0])
            cells.setdefault((b, theme), []).append(
                (int(row["NbPlays"]) * int(row["Popularity"]), row["PuzzleId"], board.fen(),
                 " ".join(solver), rating, theme, row["GameUrl"]))
    w = csv.writer(sys.stdout)
    w.writerow(["lichess_id", "fen", "moves", "rating", "theme", "game_url"])
    for key in sorted(cells):
        for _, pid, fen, mv, rating, theme, url in sorted(cells[key], reverse=True)[:PER_CELL]:
            w.writerow([pid, fen, mv, rating, theme, url])


if __name__ == "__main__":
    main(sys.argv[1])
