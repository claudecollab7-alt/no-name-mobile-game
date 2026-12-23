class_name PachisiTutorial
extends RefCounted
## "Learn by playing" lessons for Pachisi (BUILD_PLAN.md G15.6), on the pattern of Ludo's
## and Dayakattam's. Each lesson sets up a small Partners position on the real cloth, says
## what to do in one line, throws the number the lesson needs when you tap your pad (the
## only place the throw isn't random), accepts only the pieces that teach the point, and
## says what happened once the piece has landed. One lesson is about passing: its throw is
## one to decline, with the Pass button. Data only: shell/screens/pachisi_tutorial_screen.gd
## runs it. You are always Red, with Green as your partner, and it is always your throw.

const P := preload("res://games/pachisi/pachisi_rules.gd")


## Each lesson:
##   title, text: what to show; done: what to say after the move
##   red, yellow, green, black: piece positions (-1 in the Charkoni, 0..82 along the route,
##     83 home; missing pieces wait in the Charkoni); started: whether Red has thrown before
##   throw: what the shells show; pass: the lesson is to pass rather than move
##   tokens: the red pieces accepted ([] for any that can move); focus: red positions to ring
##   check: what the move must do ("out", "grace", "capture", "castle", "pass", "home"),
##     checked by the tests
static func steps() -> Array:
	return [
		{
			"title": "Your first throw",
			"text": "You're Red, playing with Green against Yellow and Black. Tap your pad to throw the six shells: your first throw brings a piece out.",
			"red": [-1, -1, -1, -1], "started": false, "throw": 4,
			"tokens": [], "focus": [3], "check": "out",
			"done": "Your first piece came out of the Charkoni, as many squares down your arm as you threw. Shells mouth up count: none up is 25, one is 10.",
		},
		{
			"title": "Graces",
			"text": "6, 10 and 25 are graces. Only a grace brings out another piece, and it earns another throw. Throw, then bring a piece out.",
			"red": [9], "started": true, "throw": 6,
			"tokens": [1], "focus": [0], "check": "grace",
			"done": "A new piece is out on the first square, and you throw again. Any other throw moves a piece that's already out.",
		},
		{
			"title": "Capture",
			"text": "A Yellow piece sits 5 squares ahead. Throw, then land on it to send it back to the Charkoni.",
			"red": [10, 0], "yellow": [32], "started": true, "throw": 5,
			"tokens": [0], "focus": [15], "check": "capture",
			"done": "Yellow's piece went back to the middle, and a capture earns another throw. Your partner's pieces are never captured by yours.",
		},
		{
			"title": "Castles are safe",
			"text": "A Black piece is close behind you. The squares with a cross are castles: no one can capture you there. Throw and move onto it.",
			"red": [17, 0], "black": [65], "started": true, "throw": 3,
			"tokens": [0], "focus": [20], "check": "castle",
			"done": "Safe on the castle. A rival can't even stop on a castle you hold, so Black must go round you.",
		},
		{
			"title": "Pass to wait",
			"text": "Your last piece out is safe on a castle, with Black right behind. Throw, then tap Pass to stay put rather than step in front of them.",
			"red": [24, 83, 83, 83], "black": [72, 73], "started": true, "throw": 2, "pass": true,
			"tokens": [], "focus": [24], "check": "pass",
			"done": "You passed and your piece stays safe. You may always pass instead of moving. After a grace you still throw again.",
		},
		{
			"title": "Home together",
			"text": "Green, your partner, is all home. Your last piece is 3 squares from home: throw and take it in. Home needs the exact number.",
			"red": [80, 83, 83, 83], "green": [83, 83, 83, 83], "yellow": [40, 12], "black": [30], "started": true, "throw": 3,
			"tokens": [0], "focus": [83], "check": "home",
			"done": "All eight of your team's pieces are home: Red and Green win! One step short, any grace takes a piece home.",
		},
	]


## The position for a lesson: a Partners game, Red to throw.
static func position(step: Dictionary) -> P.State:
	var s := P.new_game(true, [true, true, true, true], 0)
	var keys := ["red", "yellow", "green", "black"]
	for c in P.COLOURS:
		var at: Array = step.get(keys[c], [])
		for t in P.TOKENS:
			s.tokens[c][t] = int(at[t]) if t < at.size() else P.CHARKONI
		s.started[c] = c != 0 or bool(step["started"])
		if P.all_home(s, c):
			s.places.append(c)  # Already finished.
	return s


## The red pieces a lesson accepts once its throw is played (none in the passing lesson).
static func accepted(step: Dictionary) -> PackedInt32Array:
	var s := position(step)
	P.roll(s, int(step["throw"]))
	var legal := P.legal_moves(s)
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
		out.append(P.cell(0, pos))
	return out


## True if the move (or pass) did what the lesson teaches (`before` is the position after
## the throw).
static func did(step: Dictionary, before: P.State, after: P.State) -> bool:
	match str(step["check"]):
		"out":
			return before.tokens[0].count(P.CHARKONI) == P.TOKENS and after.tokens[0].count(P.CHARKONI) == P.TOKENS - 1 \
				and after.tokens[0].has(int(before.dice) - 1)
		"grace":
			return after.tokens[0].has(0) and not before.tokens[0].has(0) and after.turn == 0 and after.phase == P.ROLL
		"capture":
			return after.tokens[1].count(P.CHARKONI) > before.tokens[1].count(P.CHARKONI) and after.turn == 0
		"castle":
			var moved: int = after.last_move[3] if not after.last_move.is_empty() else -1
			return moved >= 0 and P.is_castle(P.cell(0, moved))
		"pass":
			return after.tokens == before.tokens and after.turn != 0
		"home":
			return P.is_over(after) and after.team_won == 0
	return false
