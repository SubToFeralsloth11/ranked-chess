#!/usr/bin/env python3
"""Pick 80 puzzles from lines.json and write data/puzzles.json with titles, hints and lessons.

Usage: python3 assemble.py
Band quotas: 500-900: 15, 900-1300: 25, 1300-1700: 25, 1700-2200: 15.
Within a band, puzzles are taken round-robin over themes so every theme is represented.
"""
import json
import os

import chess

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "data", "puzzles.json")
SOURCES = os.path.join(HERE, "sources.csv")

BANDS = [((500, 900), 15), ((900, 1300), 25), ((1300, 1700), 25), ((1700, 2201), 15)]
MATE_THEMES = ("Mate in 1", "Mate in 2", "Mate in 3", "Back Rank", "Smothered Mate")

PIECE = {chess.PAWN: "pawn", chess.KNIGHT: "knight", chess.BISHOP: "bishop",
         chess.ROOK: "rook", chess.QUEEN: "queen", chess.KING: "king"}
VALUE = {chess.PAWN: 1, chess.KNIGHT: 3, chess.BISHOP: 3, chess.ROOK: 5, chess.QUEEN: 9, chess.KING: 0}

TITLES = {
    "Mate in 1": ["Finishing Blow", "Checkmate Now", "The Last Word", "Curtain Call", "One and Done", "Game Over", "Sudden Death", "Final Strike"],
    "Mate in 2": ["Two-Step Mate", "Net Closing", "No Way Out", "Hunting Party", "Mating Pair", "Cornered King", "Double Tap"],
    "Mate in 3": ["Three-Move Hunt", "King Hunt", "Long Road Home", "Forced March", "Triple Threat", "Checkmate Chain"],
    "Back Rank": ["Back Rank Blues", "Weak Back Rank", "No Luft", "Locked In", "The Open File", "Bottom Line"],
    "Fork": ["Double Attack", "Two Birds", "Forked Road", "Split Decision", "Fork in the Road", "Twin Targets"],
    "Pin": ["Pinned Down", "Frozen Piece", "Stuck to the King", "Nailed Down", "Pin and Win", "Paralysed"],
    "Skewer": ["Shish Kebab", "Run Through", "X-Ray Vision", "Behind the King", "Line Up", "Skewered"],
    "Discovered Attack": ["Hidden Battery", "Unmasked", "Surprise Reveal", "Out of the Shadows", "Open the Curtain", "Lurking Threat"],
    "Double Check": ["Double Trouble", "Two Checks at Once", "Can't Block Both", "Twin Checks", "Crossfire", "Double Whammy"],
    "Removing the Defender": ["Remove the Guard", "Last Line Down", "Bodyguard Gone", "Undermined", "Take Out the Guard", "Overloaded"],
    "Deflection": ["Lured Away", "Look Over There", "Pulled Off Duty", "Deflected", "Wrong Place", "Distraction"],
    "Decoy": ["Into the Trap", "Poisoned Gift", "Come Closer", "Bait and Switch", "Drawn In", "Trojan Horse"],
    "Promotion": ["Crowning Moment", "Queen Me", "Pawn Power", "Road to Glory", "The Last Rank", "Royal Promotion"],
    "Hanging Piece": ["Free Lunch", "Loose Piece", "Unguarded", "Gift Wrapped", "Spot the Freebie", "Left Hanging"],
    "Trapped Piece": ["Nowhere to Run", "Caged", "Dead End", "Boxed In", "Trapped!", "No Escape"],
    "Smothered Mate": ["Smothered!", "Buried Alive", "Knight's Grave", "Own Worst Enemy", "Smother Love", "Tight Quarters"],
    "Zwischenzug": ["In Between", "Not So Fast", "First, a Check", "Intermezzo", "Wait for It", "Change of Plans"],
    "Sacrifice": ["Bold Sacrifice", "Material Is Overrated", "Give to Get", "All In", "Fearless", "The Price of Victory"],
}

LESSONS = {
    "Mate in 1": "Always look at every check first: if the king can't move, block or capture the checker, it's mate.",
    "Mate in 2": "Forcing moves (checks, captures, threats) limit the defender's choices, so you can calculate a mate all the way to the end.",
    "Mate in 3": "In a long mating attack, each check should take away another escape square until the king has none left.",
    "Back Rank": "A king trapped behind its own unmoved pawns is helpless against a rook or queen on the back rank - always give your king an escape square.",
    "Fork": "One piece attacking two targets at once wins material, because the opponent can only save one of them.",
    "Pin": "A pinned piece can't move without exposing something more valuable behind it, so pile up on it or exploit the square it can no longer guard.",
    "Skewer": "A skewer attacks a valuable piece first; when it steps aside, the piece behind it on the same line falls.",
    "Discovered Attack": "Moving one piece out of the way unleashes the attack of the piece behind it, giving you two threats in a single move.",
    "Double Check": "Against a double check the king must move - nothing can block or capture both checking pieces at once.",
    "Removing the Defender": "If a piece is the only guard of a key square or piece, capture or chase it away and what it protected collapses.",
    "Deflection": "A defender that is pulled away from its post can no longer guard the square or piece it was protecting.",
    "Decoy": "Lure an enemy piece onto a bad square - often with a sacrifice - so it becomes a target for a fork, pin or mate.",
    "Promotion": "A passed pawn near the last rank is worth a lot: clear its path or win time, and it becomes a new queen.",
    "Hanging Piece": "Before every move, ask what your opponent's last move left undefended - free material wins games.",
    "Trapped Piece": "A piece with no safe squares is lost; attack it and cut off its retreats before it can escape.",
    "Smothered Mate": "When the king is surrounded by its own pieces, a single knight check can be checkmate because nothing can block a knight.",
    "Zwischenzug": "Before making the 'obvious' recapture, look for an in-between move such as a check or a bigger threat.",
    "Sacrifice": "Giving up material is fine when the forcing follow-up wins back more or leaves the enemy king defenceless.",
}


def describe(board, mv):
    piece = board.piece_at(mv.from_square)
    name = PIECE[piece.piece_type]
    check = board.gives_check(mv)
    cap = board.piece_at(mv.to_square)
    if board.is_en_passant(mv):
        cap = chess.Piece(chess.PAWN, not board.turn)
    sac = board.is_attacked_by(not board.turn, mv.to_square) and \
        VALUE[piece.piece_type] > (VALUE[cap.piece_type] if cap else 0) + 1
    return piece, name, check, cap, sac


def hint_for(theme, board, moves):
    mv = chess.Move.from_uci(moves[0])
    piece, name, check, cap, sac = describe(board, mv)
    kind = "check" if check else ("capture" if cap else "quiet move")
    n = (len(moves) + 1) // 2
    if theme == "Mate in 1":
        return f"Your {name} can deliver checkmate in one move."
    if theme in ("Mate in 2", "Mate in 3"):
        if kind == "quiet move":
            return f"A quiet {name} move sets up a mate in {n} the defender cannot stop."
        return f"Start with a forcing {name} {kind} - the king has fewer escape squares than it seems."
    if theme == "Back Rank":
        return "The enemy king is boxed in on its back rank - look for a heavy-piece breakthrough."
    if theme == "Smothered Mate":
        return "The enemy king is surrounded by its own pieces - your knight loves that."
    if theme == "Fork":
        return f"Find a {name} move that attacks two things at once." if n == 1 else \
            f"Set up or play a {name} fork that hits two targets at once."
    if theme == "Pin":
        return "One enemy piece is stuck in front of something more valuable - use that."
    if theme == "Skewer":
        return "Two enemy pieces stand on the same line - attack the front one."
    if theme == "Discovered Attack":
        return f"Move your {name} out of the way to reveal an attack from the piece behind it."
    if theme == "Double Check":
        return "Give check with two pieces at once - the king will have to move."
    if theme == "Removing the Defender":
        return "Find the piece that holds the defence together and eliminate it."
    if theme == "Deflection":
        return "One enemy piece has a vital job - drag it away from it."
    if theme == "Decoy":
        return f"Lure an enemy piece onto a fatal square, starting with a {name} {kind}."
    if theme == "Promotion":
        return "Your pawn is close to the finish line - clear the way."
    if theme == "Hanging Piece":
        return "Something in the enemy camp is undefended - take a careful look."
    if theme == "Trapped Piece":
        return "One enemy piece is short of safe squares - hunt it down."
    if theme == "Zwischenzug":
        return "Don't rush the obvious move - is there something stronger first?"
    if theme == "Sacrifice":
        return f"Be brave: a {name} {kind} that gives up material wins big." if sac else \
            f"Be brave: a forcing {name} {kind} leads to a winning sacrifice."
    raise KeyError(theme)


def band_index(r):
    for i, ((lo, hi), _) in enumerate(BANDS):
        if lo <= r < hi:
            return i
    return None


def main():
    rows = json.load(open(os.path.join(HERE, "lines.json")))
    pool = {}
    for r in rows:
        line, theme = r["line"], r["theme"]
        if not line:
            continue
        n = (len(line) + 1) // 2
        if theme in MATE_THEMES and not r["mated"]:
            continue
        if theme.startswith("Mate in"):
            theme = f"Mate in {n}"
        b = band_index(int(r["rating"]))
        if b is None:
            continue
        full = len(line) == len(r["moves"].split())
        pool.setdefault(b, {}).setdefault(theme, []).append((not full, -n, r, theme, line))
    chosen = []
    for b, (_, quota) in enumerate(BANDS):
        by_theme = {t: sorted(v, key=lambda x: (x[0], x[1])) for t, v in pool.get(b, {}).items()}
        picked = []
        while len(picked) < quota and any(by_theme.values()):
            # round-robin: themes with fewest picks overall first, so themes spread across bands
            used = {}
            for c in chosen + picked:
                used[c[3]] = used.get(c[3], 0) + 1
            for t in sorted((t for t in by_theme if by_theme[t]), key=lambda t: (used.get(t, 0), t)):
                if len(picked) >= quota:
                    break
                picked.append(by_theme[t].pop(0))
        if len(picked) < quota:
            raise SystemExit(f"band {b}: only {len(picked)} puzzles")
        chosen += picked
    chosen.sort(key=lambda c: (int(c[2]["rating"]), c[2]["lichess_id"]))
    title_use = {}
    out = []
    sources = ["id,lichess_id,game_url"]
    for i, (_, _, r, theme, line) in enumerate(chosen):
        board = chess.Board(r["fen"])
        k = title_use.get(theme, 0)
        title_use[theme] = k + 1
        out.append({
            "id": f"p{i + 1:03d}",
            "fen": r["fen"],
            "moves": line,
            "rating": int(r["rating"]),
            "theme": theme,
            "title": TITLES[theme][k % len(TITLES[theme])],
            "hint": hint_for(theme, board, line),
            "lesson": LESSONS[theme],
        })
        sources.append(f"p{i + 1:03d},{r['lichess_id']},{r['game_url']}")
    with open(SOURCES, "w") as f:
        f.write("\n".join(sources) + "\n")
    with open(OUT, "w") as f:
        json.dump(out, f, indent=1)
        f.write("\n")
    print(f"wrote {len(out)} puzzles to {os.path.normpath(OUT)}")


if __name__ == "__main__":
    main()
