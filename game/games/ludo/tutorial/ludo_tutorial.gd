class_name LudoTutorial
extends RefCounted
## "Learn by playing" lessons for Ludo (BUILD_PLAN.md G7.7). Each lesson sets up a small
## position on the real board, says what to do in one line, rolls the number the lesson
## needs when you tap the die (the only place the die isn't random, and the lesson says
## so), accepts only the tokens that teach the point, and says what happened once the
## token has landed. Data only: shell/screens/ludo_tutorial_screen.gd runs it.
## You always play Red (colour 0) against Yellow, and it is always your roll.

const L := preload("res://games/ludo/ludo_rules.gd")
const Board := preload("res://games/ludo/board/ludo_board_view.gd")


## Each lesson:
##   title, text: what to show; done: what to say after the move
##   red, yellow: token positions (YARD -1, track 0..50 from that colour's start, 51..55
##     home column, 56 home); roll: what the die shows
##   tokens: the red tokens accepted ([] for any that can move); focus: red positions to ring
##   check: what the accepted move must do, checked by the tests:
##     "out" (a token comes out), "move" (a token moves by the roll), "capture",
##     "safe" (lands on a safe square), "home" (every token home: the game is won)
static func steps() -> Array:
	return [
		{
			"title": "Roll a 6 to come out",
			"text": "You're Red, and every token waits in your yard. Tap the die: a 6 brings a token out.",
			"red": [-1, -1, -1, -1], "yellow": [-1, -1, -1, -1], "roll": 6,
			"tokens": [], "focus": [], "check": "out",
			"done": "Your token came out onto your start square. A 6 also earns another roll.",
		},
		{
			"title": "Move by the roll",
			"text": "Tap the die, then tap a token. It moves that many squares, clockwise round the board.",
			"red": [0, 30, -1, -1], "yellow": [-1, -1, -1, -1], "roll": 5,
			"tokens": [], "focus": [], "check": "move",
			"done": "Each roll moves one token forward. When you have a choice, pick the token that helps most.",
		},
		{
			"title": "Capture",
			"text": "A Yellow token sits 3 squares ahead. Roll, then land on it to send it home.",
			"red": [14, -1, -1, -1], "yellow": [43, -1, -1, -1], "roll": 3,
			"tokens": [0], "focus": [17], "check": "capture",
			"done": "Yellow's token went back to its yard, and you earned another roll.",
		},
		{
			"title": "Stars are safe",
			"text": "Yellow is right behind your front token. Roll, then move it onto the star, where nobody can capture it.",
			"red": [4, 20, -1, -1], "yellow": [28, -1, -1, -1], "roll": 4,
			"tokens": [0], "focus": [8], "check": "safe",
			"done": "Stars and start squares are safe: nobody can be captured there.",
		},
		{
			"title": "Home with the exact roll",
			"text": "Your last token is in your home column. Roll, then move it in. It needs the exact number.",
			"red": [52, 56, 56, 56], "yellow": [10, -1, -1, -1], "roll": 4,
			"tokens": [0], "focus": [56], "check": "home",
			"done": "Every token is home, so you finish 1st! With more players, the others play on for 2nd and 3rd.",
		},
	]


## The position for a lesson: Red against Yellow, Red to roll.
static func position(step: Dictionary) -> L.State:
	var s := L.new_game([true, false, true, false], 4, 0)
	for t in 4:
		s.tokens[0][t] = int(step["red"][t])
		s.tokens[2][t] = int(step["yellow"][t])
	return s


## The red tokens a lesson accepts once its roll is played.
static func accepted(step: Dictionary) -> PackedInt32Array:
	var s := position(step)
	L.roll(s, int(step["roll"]))
	var legal := L.legal_moves(s)
	if (step["tokens"] as Array).is_empty():
		return legal
	var out := PackedInt32Array()
	for t: int in step["tokens"]:
		if legal.has(t):
			out.append(t)
	return out


## The squares to ring (grid cells, before the board turns).
static func focus_cells(step: Dictionary) -> Array:
	var out: Array = []
	for pos: int in step["focus"]:
		if pos >= 0 and pos < L.HOME_COLUMN:
			out.append(Board.track_cell(L.track_square(0, pos)))
		elif pos == L.HOME:
			out.append(Vector2i(7, 7))
	return out


## True if the move did what the lesson teaches (`before` is the position after the roll).
static func did(step: Dictionary, before: L.State, after: L.State) -> bool:
	match str(step["check"]):
		"out":
			return L.home_count(after, 0) == 0 and after.tokens[0].has(0) and not before.tokens[0].has(0)
		"move":
			for t in 4:
				if before.tokens[0][t] >= 0 and after.tokens[0][t] == before.tokens[0][t] + before.dice:
					return true
			return false
		"capture":
			return after.tokens[2].count(L.YARD) > before.tokens[2].count(L.YARD)
		"safe":
			for t in 4:
				if after.tokens[0][t] != before.tokens[0][t]:
					return L.is_safe(L.track_square(0, after.tokens[0][t]))
			return false
		"home":
			return L.is_over(after) and L.winner(after) == 0
	return false
