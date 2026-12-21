class_name Lessons
## "Learn Chess" course: short interactive lessons from the rules up.
##
## Step kinds (each has "text" and "fen"):
##   info   - read and press Next; the board only illustrates.
##   stars  - move your pieces onto every gold star (the other side passes).
##   moves  - play the expected move(s); Black's replies are scripted, as in
##            puzzles. A final mate other than the listed one also counts.
##   any    - every legal move is right (e.g. getting out of check).

const START := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

const LIST := [
	{
		"id": "goal", "glyph": "♚", "title": "The Goal",
		"blurb": "How a game of chess works.",
		"steps": [
			{"kind": "info", "fen": START,
				"text": "Chess is a battle between two armies of 16 pieces. White always moves first, then the players take turns, one move each."},
			{"kind": "info", "fen": START,
				"text": "Each side has 8 pawns, 2 rooks, 2 knights, 2 bishops, a queen and a king. You win by trapping the enemy king so it cannot escape. That is called checkmate."},
			{"kind": "moves", "fen": START, "moves": ["e2e4"],
				"text": "Make your first move! Drag the pawn in front of your king from e2 up to e4, or tap it and then tap e4."},
		],
	},
	{
		"id": "rook", "glyph": "♜", "title": "The Rook",
		"blurb": "Straight lines, any distance.",
		"steps": [
			{"kind": "stars", "fen": "8/8/8/8/8/8/8/R7 w - - 0 1", "stars": ["a6", "f6", "f2"],
				"text": "The rook moves in straight lines: up, down, left or right, as far as it wants. Collect every star!"},
			{"kind": "stars", "fen": "8/8/8/8/8/8/8/3R4 w - - 0 1", "stars": ["d7", "h7", "h1", "b1"],
				"text": "Rooks are worth 5 pawns. Grab all the stars in as few moves as you can."},
		],
	},
	{
		"id": "bishop", "glyph": "♝", "title": "The Bishop",
		"blurb": "Diagonals, and always one colour.",
		"steps": [
			{"kind": "stars", "fen": "8/8/8/8/8/8/8/2B5 w - - 0 1", "stars": ["e3", "g5", "d8", "a5"],
				"text": "The bishop moves diagonally, as far as it wants. Notice that it never leaves the dark squares."},
			{"kind": "stars", "fen": "8/8/8/8/8/8/8/5B2 w - - 0 1", "stars": ["b5", "e8", "h5", "d1"],
				"text": "This bishop lives on the light squares. Bishops are worth 3 pawns. Collect the stars!"},
		],
	},
	{
		"id": "queen", "glyph": "♛", "title": "The Queen",
		"blurb": "The strongest piece on the board.",
		"steps": [
			{"kind": "stars", "fen": "8/8/8/8/8/8/8/3Q4 w - - 0 1", "stars": ["d5", "h5", "e8", "a4"],
				"text": "The queen moves like a rook and a bishop combined. She is worth 9 pawns, so keep her safe!"},
		],
	},
	{
		"id": "knight", "glyph": "♞", "title": "The Knight",
		"blurb": "Jumps in an L shape.",
		"steps": [
			{"kind": "stars", "fen": "8/8/8/8/8/8/8/1N6 w - - 0 1", "stars": ["c3", "d5", "f6", "h7"],
				"text": "The knight moves in an L: two squares one way, then one square to the side. Follow the stars!"},
			{"kind": "stars", "fen": "8/8/8/8/8/8/PPPPPPPP/1N6 w - - 0 1", "stars": ["c3", "e4", "g5"],
				"text": "Knights are the only pieces that jump over others. Hop over your pawns! Knights are worth 3 pawns."},
		],
	},
	{
		"id": "king", "glyph": "♚", "title": "The King",
		"blurb": "One step at a time.",
		"steps": [
			{"kind": "stars", "fen": "8/8/8/8/8/8/8/4K3 w - - 0 1", "stars": ["d2", "d3", "e4", "f4", "g3"],
				"text": "The king moves one square in any direction. He is slow, but he is the piece you must protect at all costs."},
		],
	},
	{
		"id": "pawn", "glyph": "♟", "title": "The Pawn",
		"blurb": "Small, brave, and full of surprises.",
		"steps": [
			{"kind": "stars", "fen": "8/8/8/8/8/8/4P3/8 w - - 0 1", "stars": ["e4", "e5", "e6"],
				"text": "Pawns move straight forward one square. On its very first move, a pawn may jump two squares."},
			{"kind": "moves", "fen": "4k3/8/6p1/3p1p2/4P3/8/8/4K3 w - - 0 1", "moves": ["e4d5"],
				"text": "Pawns capture diagonally forward, one square. Take the black pawn that nothing protects!"},
			{"kind": "moves", "fen": "4k3/1P6/8/8/8/8/8/4K3 w - - 0 1", "moves": ["b7b8q"],
				"text": "Promotion! A pawn that reaches the far side becomes any piece you like. Push to b8 and pick a queen."},
			{"kind": "moves", "fen": "4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1", "moves": ["e5d6"],
				"text": "En passant: Black's pawn just jumped from d7 to d5, right past yours. For one move only, you may capture it as if it had moved one square. Take on d6!"},
		],
	},
	{
		"id": "check", "glyph": "+", "title": "Check",
		"blurb": "When your king is attacked.",
		"steps": [
			{"kind": "moves", "fen": "4k3/8/8/8/8/8/8/R3K3 w - - 0 1", "moves": ["a1a8"],
				"text": "Attacking the enemy king is called check. Give check: move your rook so it attacks the black king."},
			{"kind": "any", "fen": "4k3/4r3/8/8/8/8/3B4/4K3 w - - 0 1",
				"text": "Now you are in check from the rook! You must escape right away: move the king, block the line with a piece, or capture the attacker."},
			{"kind": "moves", "fen": "4k3/8/8/8/8/8/3q4/4K3 w - - 0 1", "moves": ["e1d2"],
				"text": "The queen checks you from right next door, and nothing protects her. Capture her with your king!"},
		],
	},
	{
		"id": "castle", "glyph": "♜", "title": "Castling",
		"blurb": "Tuck your king away safely.",
		"steps": [
			{"kind": "moves", "fen": "r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1", "moves": ["e1g1"],
				"text": "Once per game, your king can hide behind its pawns. Move the king two squares toward the h1 rook, and the rook hops over it. Castle now!"},
			{"kind": "info", "fen": "r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1",
				"text": "You cannot castle if the king or that rook has already moved, if you are in check, or if the king would cross an attacked square. Castle early: a safe king wins games."},
		],
	},
	{
		"id": "mate", "glyph": "♛", "title": "Checkmate",
		"blurb": "Win the game!",
		"steps": [
			{"kind": "moves", "fen": "6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1", "moves": ["a1a8"],
				"text": "Checkmate is check with no escape. The black king is boxed in by its own pawns. Deliver the back-rank mate!"},
			{"kind": "moves", "fen": "7k/8/5KQ1/8/8/8/8/8 w - - 0 1", "moves": ["g6g7"],
				"text": "Mate with the queen: put her right next to the enemy king, on a square your own king protects."},
			{"kind": "moves", "fen": "r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4", "moves": ["h5f7"],
				"text": "The famous Scholar's Mate: the queen and bishop team up on f7, the weakest square near Black's king. Finish it!"},
		],
	},
	{
		"id": "draws", "glyph": "½", "title": "Draws",
		"blurb": "Don't let a win slip away.",
		"steps": [
			{"kind": "info", "fen": "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1",
				"text": "Stalemate: it is Black's turn and the king is NOT in check, but it has no legal move. The game is a draw, even though White is far ahead!"},
			{"kind": "info", "fen": "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1",
				"text": "A game is also drawn when the same position appears three times, after 50 moves with no capture or pawn move, when nobody has enough pieces to mate, or when both players agree."},
			{"kind": "moves", "fen": "k7/8/1K6/8/8/8/8/2Q5 w - - 0 1", "moves": ["c1c8"],
				"text": "Careful! Several moves here would be stalemate. Find the checkmate instead."},
		],
	},
	{
		"id": "tactics", "glyph": "★", "title": "Your First Tactics",
		"blurb": "Win material like a pro.",
		"steps": [
			{"kind": "moves", "fen": "4k3/8/8/1q3p2/8/3B4/8/4K3 w - - 0 1", "moves": ["d3b5"],
				"text": "Piece values: pawn 1, knight 3, bishop 3, rook 5, queen 9. Your bishop can take a pawn or the queen. Grab the most valuable one!"},
			{"kind": "moves", "fen": "r3k3/8/8/1N6/8/8/8/4K3 w - - 0 1", "moves": ["b5c7", "e8d7", "c7a8"],
				"text": "A fork attacks two things at once. Jump your knight to check the king AND hit the rook, then collect the rook."},
			{"kind": "info", "fen": START,
				"text": "You know the rules! Now the fun begins: play Pip in Play Bots, solve Puzzles to sharpen your tactics, and climb the ranked ladder."},
		],
	},
]


static func done_count() -> int:
	var n := 0
	var d: Dictionary = Profile.data["lessons"]
	for l in LIST:
		if d.get(l["id"], false):
			n += 1
	return n


static func is_done(i: int) -> bool:
	return bool(Profile.data["lessons"].get(LIST[i]["id"], false))


## Marks lesson i finished. Returns stars earned (only the first time).
static func complete(i: int) -> int:
	var id: String = LIST[i]["id"]
	var d: Dictionary = Profile.data["lessons"]
	if d.get(id, false):
		return 0
	d[id] = true
	Profile.add_stars(10)
	if done_count() == LIST.size():
		Profile.unlock("graduate")
	Profile.save()
	return 10
