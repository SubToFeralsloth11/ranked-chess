class_name Coach
## Short, honest chess advice and nudges based on the player's own stats.

const TIPS := [
	"Before every move, ask: what does my opponent's last move threaten?",
	"Checks, captures, threats: scan them for both sides before you move.",
	"Develop knights and bishops before moving the same piece twice.",
	"Castle early. A king in the centre is a target.",
	"Every piece you leave undefended is a tactic waiting to happen.",
	"A knight on the rim is dim: knights love central squares.",
	"Rooks belong on open files, where no pawns block them.",
	"When you are ahead in material, trade pieces, not pawns.",
	"When you are behind, keep pieces on and look for tactics.",
	"In the endgame, your king is a fighting piece. Bring it to the centre.",
	"Passed pawns must be pushed.",
	"Don't grab a pawn if it costs you development or king safety.",
	"If you see a good move, look for a better one.",
	"Two pieces attacking one target: count attackers and defenders.",
	"A pin against the king is absolute: the pinned piece cannot move.",
	"Knights fork. Look for squares that attack two valuable pieces at once.",
	"Back-rank mates happen when your king has no escape square. Make luft.",
	"Opposite-coloured bishops often draw endgames, even a pawn down.",
	"Use your clock: think hardest when the position is sharp.",
	"After you lose, find the one move where it turned. That is your lesson.",
	"Puzzles train pattern recognition. Ten a day adds up fast.",
	"Don't play hope chess: assume your opponent finds the best reply.",
	"Control the centre with pawns early; it gives your pieces room.",
	"A rook on the 7th rank attacks pawns and traps the king.",
	"Trade your bad bishop, keep your good one.",
]


static func tip_of_the_moment() -> String:
	return TIPS[(Time.get_ticks_msec() / 1000 + int(Time.get_unix_time_from_system() / 3600.0)) % TIPS.size()]


## A personal nudge that gives a concrete reason to keep improving.
static func nudge() -> String:
	var r := Profile.rating()
	var nxt := Ranks.next_threshold(r)
	var acc := Profile.average_accuracy(10)
	var left := Profile.placement_left()
	if left > 0:
		return "%d placement match%s left. Show the arena what you've got." % [left, "" if left == 1 else "es"]
	if nxt > 0 and nxt - r <= 40:
		return "Only %d points from %s. One good win gets you there." % [nxt - r, Ranks.tier_name(nxt)]
	if int(Profile.data["streak"]) >= 2:
		return "You're on a %d-game win streak. Keep it alive!" % int(Profile.data["streak"])
	if int(Profile.data["streak"]) <= -2:
		return "Rough patch? Solve 3 puzzles to warm up, then try again. Losses are lessons."
	if acc >= 0.0 and acc < 70.0:
		return "Your recent accuracy is %d%%. Cutting one blunder per game is the fastest way to climb." % roundi(acc)
	if acc >= 80.0:
		return "%d%% average accuracy lately. That's strong - the next rank is waiting." % roundi(acc)
	if nxt > 0:
		return "%d points to %s. Every game counts." % [nxt - r, Ranks.tier_name(nxt)]
	return "You're at the top. Defend your crown!"


## Post-game lesson from the review numbers.
static func lesson(blunders: int, mistakes: int, accuracy: float, won: bool) -> String:
	if blunders == 0 and mistakes == 0:
		return "Zero mistakes. That's how masters play. Keep that focus every game."
	if blunders >= 2:
		return "%d blunders decided this game. Before each move, check what your pieces leave undefended." % blunders
	if blunders == 1:
		return "One blunder swung the game. Open the review to see the move that turned it." if not won else "You won despite one blunder. Find it in the review so it never happens again."
	if accuracy >= 85.0:
		return "Excellent accuracy. Small improvements in the endgame will make you even stronger."
	return "A few inaccuracies. Look at the key moment in the review and you'll spot the pattern next time."
