class_name HnefataflTutorial
extends RefCounted
## "Learn by playing" lessons for Hnefatafl (BUILD_PLAN.md G14.6, DISCUSSION.md section
## 41), on the board being played: sliding, capturing, the corners and throne, the king's
## escape and capturing the king on both boards; then the shieldwall and the exit fort on
## 11 x 11 only. Each lesson sets up a small position on the real board, says what to do
## in one line, accepts only the moves that teach the point, and says what happened once
## the pieces have settled. Some lessons are for the attackers and some for the king's
## side: the position says whose move it is. Data only:
## shell/screens/hnefatafl_tutorial_screen.gd runs it.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const ANY := ["", ""]  ## Accept any legal move.


## Each lesson:
##   title: its name; done: what to say after the last move
##   side: who you play, H.ATTACKERS or H.KINGS_SIDE (and so whose move it is)
##   start: true to begin from the starting position, else
##   pieces: the board, as "x a4" (attacker), "o d2" (defender), "k d4" (king)
##   stages: the moves to make, one after another, each with
##     text: what to say
##     moves: the moves accepted, as [from, to] in square names (ANY: any legal move)
##     focus: squares to ring
##     reply: optional [from, to]: the other side's answer, played for them before the
##       next stage
##   check: what the moves must do, checked by the tests: "slide" (nothing taken),
##     "capture" (one taken), "corner" (one taken against a corner), "escape", "king"
##     (the king taken), "shieldwall" (a row taken at once), "fort"
static func steps(size: int) -> Array:
	var out: Array = [
		{
			"title": "Slide like a rook",
			"side": H.ATTACKERS, "start": true,
			"stages": [{
				"text": "You're the dark attackers, and you move first. Tap a piece, then a square in a straight line.",
				"moves": [ANY], "focus": [],
			}],
			"check": "slide",
			"done": "Every piece, the king too, slides any number of empty squares along a row or column. Nothing jumps over another piece.",
		},
		{
			"title": "Capture",
			"side": H.ATTACKERS,
			"pieces": ["x b5", "o c5", "x g5", "o b2", "o f2", "k e3"] if size == 7 else ["x c8", "o d8", "x h8", "o b3", "o h3", "k e4"],
			"stages": [{
				"text": "Trap the pale defender between two of your pieces. Slide in on its other side.",
				"moves": [["g5", "d5"]] if size == 7 else [["h8", "e8"]],
				"focus": ["d5"] if size == 7 else ["e8"],
			}],
			"check": "capture",
			"done": "Taken! An enemy between two of yours, in a row or a column, is captured. The king helps his side capture. Moving in between two enemies yourself is safe.",
		},
		{
			"title": "Corners and the throne",
			"side": H.ATTACKERS,
			"pieces": ["o a2", "x a5", "x f6", "o e3", "k d4"] if size == 7 else ["o a2", "x a6", "x h9", "o e4", "k f6"],
			"stages": [{
				"text": "Only the king may stop on a corner, but it helps you capture. Trap the defender against it.",
				"moves": [["a5", "a3"]] if size == 7 else [["a6", "a3"]],
				"focus": ["a1", "a3"],
			}],
			"check": "corner",
			"done": "The corners count as an enemy to both sides, and so does the empty throne in the middle. Only the king may stop on them.",
		},
		{
			"title": "The king's escape",
			"side": H.KINGS_SIDE,
			"pieces": ["k c3", "o e5", "x e4", "x b6", "x f6", "x a5"] if size == 7 else ["k c4", "o g5", "x e7", "x b8", "x j8", "x h3"],
			"stages": [{
				"text": "You're the king's side now. Slide the king down to the edge, where both corners are open.",
				"moves": [["c3", "c1"]] if size == 7 else [["c4", "c1"]],
				"focus": ["a1", "c1", "g1" if size == 7 else "k1"],
				"reply": ["e4", "e1"] if size == 7 else ["e7", "e1"],
			}, {
				"text": "The attackers can only block one way. Slide the king into the other corner.",
				"moves": [["c1", "a1"]], "focus": ["a1"],
			}],
			"check": "escape",
			"done": "The king escaped, and his side wins! A square with two open ways to the corners is a fork: the attackers can't block both.",
		},
		{
			"title": "Capture the king",
			"side": H.ATTACKERS,
			"pieces": ["x b5", "k c5", "x g5", "o b2", "o f2", "x f7"] if size == 7 else ["k d4", "x c4", "x e4", "x d3", "x d8", "o h8", "o h7"],
			"stages": [{
				"text": "The attackers win by capturing the king. Close the trap on him." if size == 7 else "The attackers win by capturing the king. Close the last side around him.",
				"moves": [["g5", "d5"]] if size == 7 else [["d8", "d5"]],
				"focus": ["d5"],
			}],
			"check": "king",
			"done": "The king is taken! On this small board two attackers are enough, or one and a corner. On his throne it takes all four sides." if size == 7
				else "The king is taken! On this board he needs attackers on all four sides, or three and the empty throne. On the edge he can't be taken at all.",
		},
	]
	if size == 11:
		out.append({
			"title": "The shieldwall",
			"side": H.ATTACKERS,
			"pieces": ["o d1", "o e1", "x d2", "x e2", "x c1", "x f4", "k h6", "o i8"],
			"stages": [{
				"text": "Two defenders stand on the edge with your pieces in front. Close the other end of their row.",
				"moves": [["f4", "f1"]], "focus": ["f1"],
			}],
			"check": "shieldwall",
			"done": "A shieldwall: a row of two or more on the edge, each with an enemy in front, is taken all at once when both ends are closed. The king can't be taken this way.",
		})
		out.append({
			"title": "The exit fort",
			"side": H.KINGS_SIDE,
			"pieces": ["k f1", "o e1", "o g1", "o e2", "o g2", "o e3", "o g3", "o f5", "x c5", "x h7", "x d9", "x b2", "x i6"],
			"stages": [{
				"text": "The king is on the edge with room to move. Close the last gap in the wall round him.",
				"moves": [["f5", "f3"]], "focus": ["f3"],
			}],
			"check": "fort",
			"done": "An exit fort: the king on the edge, free to move, walled in so that no attacker can ever break in. That wins for the king's side too.",
		})
	return out


## The number of a square from its name ("a1" to "k11") on a board of `size`.
static func cell(size: int, name: String) -> int:
	return Grid.cell(size, "abcdefghijk".find(name[0]), int(name.substr(1)) - 1)


## The position a lesson starts from, with the lesson's side to move.
static func position(step: Dictionary, size: int) -> H.State:
	var s := H.new_game(size)
	if not bool(step.get("start", false)):
		s.board.fill(H.EMPTY)
		for p: String in step["pieces"]:
			s.board[cell(size, p.substr(2))] = {"x": H.ATTACKER, "o": H.DEFENDER, "k": H.KING}[p[0]]
	s.turn = int(step["side"])
	s.history = PackedStringArray([H.key(s)])
	return s


## The moves a stage accepts in the position `s`.
static func accepted(stage: Dictionary, s: H.State) -> PackedInt32Array:
	var legal := H.legal_moves(s)
	if stage["moves"].has(ANY):
		return legal
	var out := PackedInt32Array()
	for pair: Array in stage["moves"]:
		var m := H.encode(s.size, cell(s.size, pair[0]), cell(s.size, pair[1]))
		if legal.has(m):
			out.append(m)
	return out


## The other side's answer after a stage, or -1.
static func reply(stage: Dictionary, size: int) -> int:
	if not stage.has("reply"):
		return -1
	var pair: Array = stage["reply"]
	return H.encode(size, cell(size, pair[0]), cell(size, pair[1]))


## The squares a stage rings.
static func focus_points(stage: Dictionary, size: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for name: String in stage["focus"]:
		out.append(cell(size, name))
	return out
