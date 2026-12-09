class_name MorrisTutorial
extends RefCounted
## "Learn by playing" lessons for Nine Men's Morris (BUILD_PLAN.md G11.6, DISCUSSION.md
## section 38): placing, making a mill, which stones may be taken, moving, and flying.
## Each lesson sets up a small position on the real board, says what to do in one line,
## accepts only the moves that teach the point, and says what happened once the stones
## have settled. Data only: shell/screens/morris_tutorial_screen.gd runs it. You always
## play light (player 0), and it is always your move.

const M := preload("res://games/morris/morris_rules.gd")
const ANY := [-1, -1]  ## Accept any legal move.
const NEW := -1  ## "from" for a stone placed from the row.


## Each lesson:
##   title, text: what to show; done: what to say after the move
##   zeros, ones: the points held by light and dark; hand: [light, dark] stones to place
##   moves: the moves accepted, as [from, to] (from NEW: placing; ANY: any legal move);
##     a move that makes a mill may take any stone the rules allow
##   focus: points to ring
##   check: what every accepted move must do, checked by the tests:
##     "place" (places a stone, nothing taken), "mill" (makes a mill and takes),
##     "safe" (takes the one stone not in a mill), "move" (slides along a line into a
##     mill), "fly" (jumps to a point it isn't joined to, into a mill)
static func steps() -> Array:
	return [
		{
			"title": "Place your stones",
			"text": "You're light. Tap any empty point to place a stone from your row.",
			"zeros": [], "ones": [], "hand": [9, 9],
			"moves": [ANY], "focus": [], "check": "place",
			"done": "Players take turns placing their nine stones on any empty point. Once all are placed, the stones move.",
		},
		{
			"title": "Make a mill",
			"text": "Two of your stones sit on the top line. Place the third at its end to make a mill.",
			"zeros": [0, 1], "ones": [9, 13], "hand": [7, 7],
			"moves": [[NEW, 2]], "focus": [2], "check": "mill",
			"done": "Three in a row along a line is a mill. Each mill you make takes one of your opponent's stones off the board for good.",
		},
		{
			"title": "Mills keep stones safe",
			"text": "Dark has a mill on the top line. Make your own mill on the bottom line, then take a stone.",
			"zeros": [21, 22, 10, 4], "ones": [0, 1, 2, 13], "hand": [5, 5],
			"moves": [[NEW, 23]], "focus": [23], "check": "safe",
			"done": "Stones in a mill can't be taken, so only the loose one could go. If every stone is in a mill, any may be taken.",
		},
		{
			"title": "Move along the lines",
			"text": "All the stones are placed, so now they move. Tap your stone on the right, then the corner above it.",
			"zeros": [0, 1, 14, 10], "ones": [9, 16, 19, 20, 5], "hand": [0, 0],
			"moves": [[14, 2]], "focus": [14, 2], "check": "move",
			"done": "A stone moves one point along a line to an empty point. Moving out of a mill and back in makes it again.",
		},
		{
			"title": "Fly with three",
			"text": "You're down to three stones, so you may fly: move a stone to any empty point. Fly your bottom corner stone up to close the top line.",
			"zeros": [0, 1, 23], "ones": [9, 13, 16, 19], "hand": [0, 0],
			"moves": [[23, 2]], "focus": [23, 2], "check": "fly",
			"done": "With three stones a player can strike anywhere, so watch for their mills. Leave your opponent two stones, or no move, to win.",
		},
	]


## The position for a lesson: light to move.
static func position(step: Dictionary) -> M.State:
	var text := ""
	for p in M.POINTS_COUNT:
		text += "0" if (step["zeros"] as Array).has(p) else ("1" if (step["ones"] as Array).has(p) else ".")
	return M.from_dict({"board": text, "in_hand": step["hand"], "turn": 0, "moves_played": 0})


## The moves a lesson accepts in its position.
static func accepted(step: Dictionary) -> PackedInt32Array:
	var legal := M.legal_moves(position(step))
	if step["moves"].has(ANY):
		return legal
	var out := PackedInt32Array()
	for m in legal:
		for pair: Array in step["moves"]:
			var from: int = M.NONE if pair[0] == NEW else pair[0]
			if M.from_of(m) == from and M.to_of(m) == pair[1]:
				out.append(m)
	return out


## The points to ring.
static func focus_points(step: Dictionary) -> PackedInt32Array:
	return PackedInt32Array(step["focus"])
