class_name DayakattamTutorial
extends RefCounted
## "Learn by playing" lessons for Dayakattam (BUILD_PLAN.md G9.6), on the pattern of Ludo's.
## Each lesson sets up a small position on the real board, says what to do in one line,
## throws the number the lesson needs when you tap the sticks (the only place the throw
## isn't random, and the lesson says so), accepts only the tokens that teach the point, and
## says what happened once the token has landed. Data only:
## shell/screens/dayakattam_tutorial_screen.gd runs it. You are always Red against Yellow,
## and it is always your throw.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")


## Each lesson:
##   title, text: what to show; done: what to say after the move
##   red, yellow: token positions (-1 off the board, 0..47 along the route, 48 home);
##   cut: whether Red has captured already; throw: what the sticks show
##   tokens: the red tokens accepted ([] for any that can move); focus: red positions to ring
##   check: what the move must do ("in", "capture", "circle", "turn", "home"), checked by the tests
static func steps() -> Array:
	return [
		{
			"title": "Throw a 1 to begin",
			"text": "You're Red, and your tokens wait on your pad. Tap the sticks: a 1 brings a token onto the board.",
			"red": [-1, -1, -1, -1], "yellow": [-1, -1, -1, -1], "cut": false, "throw": 1,
			"tokens": [], "focus": [0], "check": "in",
			"done": "A token came onto your start square, and a 1 earns another throw. Each token needs its own 1.",
		},
		{
			"title": "Capture",
			"text": "A Yellow token sits 3 squares ahead. Throw, then land on it to send it off the board.",
			"red": [7, 2, -1, -1], "yellow": [22, -1, -1, -1], "cut": false, "throw": 3,
			"tokens": [0], "focus": [10], "check": "capture",
			"done": "Yellow's token went back to its pad, and you throw again. Crossed squares are safe: no capturing there.",
		},
		{
			"title": "No capture, no way in",
			"text": "This token is nearly round, but you haven't captured yet. Throw and watch where it goes.",
			"red": [22, -1, -1, -1], "yellow": [9, -1, -1, -1], "cut": false, "throw": 4,
			"tokens": [0], "focus": [], "check": "circle",
			"done": "It went round the outside again. Until you capture a rival token, your tokens keep circling.",
		},
		{
			"title": "A capture opens the way in",
			"text": "You've captured, so your tokens may now turn in. Throw and move into the middle ring.",
			"red": [22, -1, -1, -1], "yellow": [9, -1, -1, -1], "cut": true, "throw": 4,
			"tokens": [0], "focus": [26], "check": "turn",
			"done": "In you go: the middle ring clockwise, then the inner ring, then the centre.",
		},
		{
			"title": "Home with the exact throw",
			"text": "Your last token is next to the centre. Throw, then move it in. It needs the exact number.",
			"red": [46, 48, 48, 48], "yellow": [9, -1, -1, -1], "cut": true, "throw": 2,
			"tokens": [0], "focus": [48], "check": "home",
			"done": "Every token is home, so you finish 1st! With more players, the others play on for 2nd and 3rd.",
		},
	]


## The position for a lesson: Red against Yellow, Red to throw.
static func position(step: Dictionary) -> D.State:
	var s := D.new_game([true, false, true, false], 0)
	for t in D.TOKENS:
		s.tokens[0][t] = int(step["red"][t])
		s.tokens[2][t] = int(step["yellow"][t])
	s.cut = [bool(step["cut"]), false, false, false]
	return s


## The red tokens a lesson accepts once its throw is played.
static func accepted(step: Dictionary) -> PackedInt32Array:
	var s := position(step)
	D.roll(s, int(step["throw"]))
	var legal := D.legal_moves(s)
	if (step["tokens"] as Array).is_empty():
		return legal
	var out := PackedInt32Array()
	for t: int in step["tokens"]:
		if legal.has(t):
			out.append(t)
	return out


## The cells to ring (board cells, before the board turns).
static func focus_cells(step: Dictionary) -> Array:
	var out: Array = []
	for pos: int in step["focus"]:
		out.append(D.cell(0, pos))
	return out


## True if the move did what the lesson teaches (`before` is the position after the throw).
static func did(step: Dictionary, before: D.State, after: D.State) -> bool:
	match str(step["check"]):
		"in":
			return after.tokens[0].has(0) and not before.tokens[0].has(0)
		"capture":
			return after.tokens[2].count(D.YARD) > before.tokens[2].count(D.YARD) and after.cut[0]
		"circle":
			return before.tokens[0][0] + before.dice >= D.OUTER and after.tokens[0][0] < D.OUTER
		"turn":
			return after.tokens[0][0] >= D.MIDDLE and before.tokens[0][0] < D.OUTER
		"home":
			return D.is_over(after) and D.winner(after) == 0
	return false
