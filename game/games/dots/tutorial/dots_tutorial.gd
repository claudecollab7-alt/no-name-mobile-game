class_name DotsTutorial
extends RefCounted
## "Learn by playing" lessons for Dots and Boxes (BUILD_PLAN.md G12.6, DISCUSSION.md
## section 39): draw a line, close a box and go again, never the third side, take the
## whole chain, and give two away to keep control. Each lesson sets up a 3 x 3 position
## on the real board, says what to do in one line, accepts only the lines that teach the
## point, and says what happened when your turn is over. A turn can be several lines, so
## a lesson lists what it accepts for each of your lines. Data only:
## shell/screens/dots_tutorial_screen.gd runs it. You always play red (player 0).

const D := preload("res://games/dots/dots_rules.gd")
const SIZE := 3
const SAFE := "safe"  ## Accept any line that closes nothing and gives nothing away.
const ANY := "any"  ## Accept any line.


## Each lesson:
##   title, text: what to show; then: the text for your second line on (one per line);
##     done: what to say when your turn is over
##   board: a picture of the position, 7 rows of 7 characters. "+" is a dot; between two
##     dots "-" or "|" is a line blue drew, "=" or ":" one red drew; inside a box "R" or
##     "B" says who closed it
##   last: the line blue drew last (glows gold), or -1
##   moves: what each of your lines may be: a line's number, SAFE or ANY. The lesson is
##     over when your turn passes or the game ends
##   focus: boxes to ring
##   check: what the lesson must show, checked by the tests: "line" (a line passes the
##     turn), "again" (a box closed, then a safe line), "safe" (only safe lines are
##     accepted, and some lines would give a box away), "chain" (every line closes a box
##     and the last wins the game), "control" (taking one and handing back two wins, taking
##     all loses)
static func steps() -> Array:
	return [
		{
			"title": "Draw a line",
			"text": "You're red. Tap between two dots next to each other to draw a line, across or down.",
			"board": "+ + + +\n       \n+ + + +\n       \n+ + + +\n       \n+ + + +",
			"last": -1, "moves": [ANY], "focus": [], "check": "line",
			"done": "Players take turns drawing one line. A line that closes nothing ends your turn.",
		},
		{
			"title": "Close a box",
			"text": "The middle box has three sides. Draw its fourth side, the glowing line, to close it.",
			"board": "+=+ + +\n       \n+ +-+ +\n  : |  \n+ + + +\n       \n+ + +-+",
			"last": D.down(SIZE, 2, 1), "moves": [D.across(SIZE, 1, 2), SAFE], "focus": [], "check": "again",
			"then": ["A box! It's yours, and you go again. Draw another line."],
			"done": "Closing a box wins it and earns you another line. Close two in a row and you draw again each time.",
		},
		{
			"title": "Never the third side",
			"text": "Boxes ringed in orange have two sides. A third side lets blue close the box. Find a line that gives nothing away.",
			"board": "+ +-+=+\n|      \n+ +=+=+\n| :   |\n+ + + +\n|   :  \n+ +-+=+",
			"last": -1, "moves": [SAFE], "focus": [1, 2, 3, 4, 5, 7, 8], "check": "safe",
			"done": "Only a line that gives no box its third side is safe. Sooner or later the safe lines run out, and someone has to give boxes away.",
		},
		{
			"title": "Take the whole chain",
			"text": "Blue had to open the chain along the bottom. Close the box on the right, then keep going.",
			"board": "+=+-+=+\n:R:B|B|\n+-+-+=+\n|B:R|B:\n+-+-+=+\n:     |\n+ +-+-+",
			"last": D.down(SIZE, 3, 2), "moves": [D.down(SIZE, 2, 2), D.down(SIZE, 1, 2), D.across(SIZE, 0, 3)],
			"focus": [], "check": "chain",
			"then": ["Each box you close opens the next one. Take it.", "One more, and the game is yours."],
			"done": "A row of boxes joined like this is a chain. Once one end is open, you can take the lot, one line each.",
		},
		{
			"title": "Give two away",
			"text": "Blue opened the chain of three on top. A chain of four is still closed. Take the first box only.",
			"board": "+-+=+-+\n|      \n+=+-+=+\n:R|B:  \n+-+=+ +\n      |\n+=+-+=+",
			"last": D.down(SIZE, 0, 0), "moves": [D.down(SIZE, 1, 0), D.down(SIZE, 3, 0)], "focus": [], "check": "control",
			"then": ["Now don't take the next box. Draw the far side of the last box, leaving two boxes for blue to close with one line."],
			"done": "Blue takes the two, then has to open the chain of four, and it's all yours: 6 to 3. Taking all three would leave you to open it: 4 to 5. Giving the last two away keeps you in control.",
		},
	]


## The position for a lesson: red to move.
static func position(step: Dictionary) -> D.State:
	var s := D.new_game(SIZE)
	var rows := str(step["board"]).split("\n")
	for y in rows.size():
		var row := rows[y]
		for x in row.length():
			var ch := row[x]
			if y % 2 == 0 and x % 2 == 1 and ch in ["-", "="]:
				s.lines[D.across(SIZE, x / 2, y / 2)] = 0 if ch == "=" else 1
			elif y % 2 == 1 and x % 2 == 0 and ch in ["|", ":"]:
				s.lines[D.down(SIZE, x / 2, y / 2)] = 0 if ch == ":" else 1
			elif y % 2 == 1 and x % 2 == 1 and ch in ["R", "B"]:
				var owner := 0 if ch == "R" else 1
				s.boxes[(y / 2) * SIZE + x / 2] = owner
				s.score[owner] += 1
	s.turn = 0
	s.moves_played = D.line_count(SIZE) - s.lines.count(-1)
	s.last_move = int(step["last"])
	return s


## The lines a lesson accepts for your `n`th line (from 0) in position `s`.
static func accepted(step: Dictionary, s: D.State, n: int) -> PackedInt32Array:
	var moves: Array = step["moves"]
	var legal := D.legal_moves(s)
	if n >= moves.size():
		return PackedInt32Array()
	var want: Variant = moves[n]
	if want is int:
		return PackedInt32Array([want]) if legal.has(want) else PackedInt32Array()
	if str(want) == ANY:
		return legal
	var out := PackedInt32Array()
	for l in legal:
		if D.closes(s, l) == 0 and D.gives(s, l) == 0:
			out.append(l)
	return out


## The lines to glow for your `n`th line: the one line asked for, if there is one.
static func focus_lines(step: Dictionary, n: int) -> PackedInt32Array:
	var moves: Array = step["moves"]
	if n < moves.size() and moves[n] is int:
		return PackedInt32Array([moves[n]])
	return PackedInt32Array()


## The boxes to ring.
static func focus_boxes(step: Dictionary) -> PackedInt32Array:
	return PackedInt32Array(step["focus"])


## What to say for your `n`th line.
static func text_for(step: Dictionary, n: int) -> String:
	if n == 0:
		return str(step["text"])
	var then: Array = step.get("then", [])
	return str(then[mini(n - 1, then.size() - 1)]) if not then.is_empty() else str(step["text"])
