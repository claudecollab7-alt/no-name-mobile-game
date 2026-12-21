class_name FanoronaTutorial
extends RefCounted
## "Learn by playing" lessons for Fanorona (BUILD_PLAN.md G13.6, DISCUSSION.md section
## 40): a step, capturing by approach and by withdrawal, choosing the row, a chain, and
## compulsory capture. Each lesson sets up a small position on the real board, says what
## to do in one line, accepts only the moves that teach the point, and says what happened
## once the stones have settled. Data only: shell/screens/fanorona_tutorial_screen.gd runs
## it. You always play light (player 0), and it is always your move.

const F := preload("res://games/fanorona/fanorona_rules.gd")
const ANY := ["", ""]  ## Accept any legal move.


## Each lesson:
##   title: its name; done: what to say after the last move
##   rows: the board, row 5 first and a to i along each row, "o" light and "x" dark
##   stages: the moves to make, one after another (several only for a chain), each with
##     text: what to say
##     moves: the steps accepted, as [from, to] in point names (ANY: any legal move); a
##       step that can capture either way may take either row
##     focus: points to ring
##   check: what the moves must do, checked by the tests: "step" (nothing to capture),
##     "approach", "withdrawal", "choice" (either row), "chain", "must" (capturing is the
##     only thing allowed, though other stones have room to step)
static func steps() -> Array:
	return [
		{
			"title": "Take a step",
			"rows": [
				"......x.x",
				".......x.",
				".........",
				".o.o.....",
				"o.o......",
			],
			"stages": [{
				"text": "You're light. Tap one of your stones, then a point it can step to.",
				"moves": [ANY], "focus": [],
			}],
			"check": "step",
			"done": "A stone moves one point along a line to an empty point. Where slanting lines meet, it can go that way too.",
		},
		{
			"title": "Capture by moving closer",
			"rows": [
				"........x",
				".........",
				"..o.xx.x.",
				".o.......",
				"o........",
			],
			"stages": [{
				"text": "Step towards the dark stones, so that yours lands right next to them.",
				"moves": [["c3", "d3"]], "focus": ["c3", "d3"],
			}],
			"check": "approach",
			"done": "You took the stone you moved up to and the one behind it. The gap ended the row, so the next dark stone stayed.",
		},
		{
			"title": "Capture by moving away",
			"rows": [
				"....x...x",
				"...x.....",
				"..o....x.",
				".........",
				"o..o.....",
			],
			"stages": [{
				"text": "Your stone is touching a dark row. Step straight away from it, along the same line.",
				"moves": [["c3", "b2"]], "focus": ["c3", "b2"],
			}],
			"check": "withdrawal",
			"done": "Moving away takes a row too. The dark stones have to be right behind you, on the line you move along.",
		},
		{
			"title": "Choose the row",
			"rows": [
				"........x",
				".........",
				".xxo.x...",
				".........",
				"o.o......",
			],
			"stages": [{
				"text": "This step moves away from one dark row and closer to another. Try it.",
				"moves": [["d3", "e3"]], "focus": ["d3", "e3"],
			}],
			"check": "choice",
			"done": "One step takes one row, never both. When there are two, you choose.",
		},
		{
			"title": "Keep capturing",
			"rows": [
				"..x.....x",
				"..x......",
				"xx.......",
				".o.x.....",
				"o....o...",
			],
			"stages": [{
				"text": "One stone can capture several times in a turn. Start by moving closer to this one.",
				"moves": [["b2", "c2"]], "focus": ["b2", "c2"],
			}, {
				"text": "Your stone can capture again, so it's still your turn. Move closer to the next row.",
				"moves": [["c2", "c3"]], "focus": ["c3"],
			}, {
				"text": "Once more! This time, move away from the row behind you.",
				"moves": [["c3", "d3"]], "focus": ["d3"],
			}],
			"check": "chain",
			"done": "Five stones in one turn! You can't return to a point or go the same way twice in a row. In a game, tap Done to stop early.",
		},
		{
			"title": "You must capture",
			"rows": [
				"......x..",
				"......x.x",
				".........",
				".o....o..",
				"o.o......",
			],
			"stages": [{
				"text": "When you can capture, you have to. Only the stone glowing gold can, so use it.",
				"moves": [ANY], "focus": [],
			}],
			"check": "must",
			"done": "Your opponent has to capture too, so you can lure their stones away. Take every stone, or leave them no move, to win.",
		},
	]


## The number of a point from its name ("a1" to "i5").
static func point(name: String) -> int:
	return F.point("abcdefghi".find(name[0]), int(name[1]) - 1)


## The position a lesson starts from: light to move.
static func position(step: Dictionary) -> F.State:
	var text := ""
	for r in F.ROWS:
		for ch: String in str(step["rows"][F.ROWS - 1 - r]):
			text += {"o": "0", "x": "1"}.get(ch, ".")
	return F.from_dict({"board": text, "turn": 0})


## The moves a stage accepts in the position `s`.
static func accepted(stage: Dictionary, s: F.State) -> PackedInt32Array:
	var legal := F.legal_moves(s)
	if stage["moves"].has(ANY):
		return legal
	var out := PackedInt32Array()
	for m in legal:
		if m == F.STOP:
			continue
		for pair: Array in stage["moves"]:
			if F.from_of(m) == point(pair[0]) and F.to_of(m) == point(pair[1]):
				out.append(m)
	return out


## The points a stage rings.
static func focus_points(stage: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for name: String in stage["focus"]:
		out.append(point(name))
	return out
