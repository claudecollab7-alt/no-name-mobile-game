class_name CheckersTutorial
extends RefCounted
## "Learn by playing" lessons for Checkers (BUILD_PLAN.md G6.6), five for each rule set.
## Each lesson sets up a small position on the real board, says what to do in one line,
## accepts only the moves of the kind it teaches, and says what happened once the move
## has played out. Data only: shell/screens/checkers_tutorial_screen.gd runs it. You
## always play Black (player 0), and it is always your move.

const C := preload("res://games/checkers/checkers_rules.gd")

## What a lesson's moves must be, so the lesson accepts exactly those:
##   "step" a plain move, "capture" any capture, "chain" two or more pieces taken,
##   "crown" a man ending on the far row, "back" a man capturing backwards,
##   "fly" a king capturing a piece that was not next to it.
const KINDS := ["step", "capture", "chain", "crown", "back", "fly"]


## Each lesson: title, text, done; pieces as [col, row, "b" | "B" | "r" | "R"]
## (empty for the starting position); kind (see KINDS); focus: [col, row] squares to ring.
static func steps(variant: String) -> Array:
	var move_on := {
		"title": "Move forward",
		"text": "You're Black. Tap one of your glowing pieces, then a glowing square: men move one square diagonally forward.",
		"pieces": [], "kind": "step", "focus": [],
		"done": "Pieces only ever stand on the dark squares, and men only move forward.",
	}
	var chain := {
		"title": "Keep jumping",
		"text": "After a jump, if you can jump again, you must keep going. Take both red pieces: tap each landing square in turn.",
		"pieces": [[1, 1, "b"], [2, 2, "r"], [4, 4, "r"], [6, 0, "b"], [7, 7, "r"]], "kind": "chain", "focus": [[1, 1]],
		"done": "Two in one move! Starting a capture is your choice, but once you jump you finish the chain.",
	}
	var crown := {
		"title": "Crown a king",
		"text": "Move a man onto the far row and it's crowned a king.",
		"pieces": [[2, 6, "b"], [0, 0, "b"], [5, 5, "r"], [7, 7, "r"]], "kind": "crown", "focus": [[2, 6]],
		"done": "Crowned! A king wears a gold crown and can move backwards as well as forwards.",
	}
	if variant == C.INTERNATIONAL:
		return [
			move_on,
			{
				"title": "Men jump backwards too",
				"text": "In International rules a man may capture backwards. Jump the red piece behind yours.",
				"pieces": [[3, 3, "b"], [2, 2, "r"], [6, 0, "b"], [6, 6, "r"]], "kind": "back", "focus": [[3, 3]],
				"done": "Men still move forward one square, but they can capture in any diagonal direction.",
			},
			chain,
			crown,
			{
				"title": "Flying kings",
				"text": "International kings fly: they move any distance along a diagonal. Take the red piece from across the board.",
				"pieces": [[0, 0, "B"], [3, 3, "r"], [6, 2, "b"], [7, 7, "r"]], "kind": "fly", "focus": [[0, 0]],
				"done": "A flying king can take a piece from afar and land on any empty square beyond it. Guard against them!",
			},
		]
	return [
		move_on,
		{
			"title": "Jump to capture",
			"text": "Jump diagonally over a red piece onto the empty square beyond, and it's taken.",
			"pieces": [[2, 2, "b"], [3, 3, "r"], [6, 0, "b"], [7, 7, "r"]], "kind": "capture", "focus": [[2, 2]],
			"done": "Taken! Men capture forwards only. Capturing is your choice; you don't have to.",
		},
		chain,
		crown,
		{
			"title": "Kings go both ways",
			"text": "A king moves and captures one square in any diagonal direction. Jump the red piece behind your king.",
			"pieces": [[3, 3, "B"], [2, 2, "r"], [6, 0, "b"], [7, 7, "r"]], "kind": "back", "focus": [[3, 3]],
			"done": "Kings are worth about one and a half men. Take every red piece, or leave Red no move, to win.",
		},
	]


## The position for a lesson: Black to move.
static func position(variant: String, step: Dictionary) -> C.State:
	if (step["pieces"] as Array).is_empty():
		return C.new_game(variant)
	var cells: Array = []
	cells.resize(C.SQUARES)
	cells.fill(".")
	for p: Array in step["pieces"]:
		cells[C.square(p[0], p[1])] = p[2]
	return C.from_dict({"variant": variant, "board": "".join(cells), "turn": 0})


## True if a move is of the kind the lesson teaches.
static func fits(s: C.State, m: C.Move, kind: String) -> bool:
	var piece := s.board[m.from_sq()]
	match kind:
		"step":
			return not m.is_capture()
		"capture":
			return m.is_capture()
		"chain":
			return m.captured.size() >= 2
		"crown":
			return not C.is_king(piece) and C.row_of(m.to_sq()) == 7
		"back":
			return m.is_capture() and C.row_of(m.path[1]) < C.row_of(m.from_sq())
		"fly":
			if not (C.is_king(piece) and m.is_capture()):
				return false
			var a := m.from_sq()
			var v := m.captured[0]
			return maxi(absi(C.col_of(a) - C.col_of(v)), absi(C.row_of(a) - C.row_of(v))) > 1
	return false


## The paths a lesson accepts in its position.
static func accepted(variant: String, step: Dictionary) -> Array:
	var s := position(variant, step)
	var out: Array = []
	for m: C.Move in C.legal_moves(s):
		if fits(s, m, str(step["kind"])):
			out.append(m.path)
	return out


static func focus_cells(step: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for p: Array in step["focus"]:
		out.append(C.square(p[0], p[1]))
	return out
