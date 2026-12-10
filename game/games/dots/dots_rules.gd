class_name DotsRules
extends RefCounted
## Rules for Dots and Boxes (DISCUSSION.md section 39, D109–D112). Pure data, no screen
## code.
##
## The board is a grid of boxes, `size` on a side (3 or 5 in the app, D110), with a dot at
## every corner. A move draws one line between two dots next to each other, across or
## down, where no line is yet. A line that closes the fourth side of a box claims it for
## the player who drew it, and one line can close two boxes. Claiming a box means drawing
## again; a line that claims nothing passes the turn. When every line is drawn, the player
## with more boxes wins (D112). With an odd number of boxes there are no draws.
##
## Players are 0 and 1; player 0 moves first. A move is the number of the line drawn.
## Lines across come first, row by row from the top, then lines down, row by row. For
## 2 × 2 boxes (dots are "o", across lines "-", down lines "|", numbered):
##
##   o 0 o 1 o
##   6   7   8
##   o 2 o 3 o
##   9  10  11
##   o 4 o 5 o
##
## Boxes are numbered in reading order. Dots are (column, row) with row 0 at the top.

const SIZES := [3, 5]  ## The two boards in the app (D110).
const DEFAULT_SIZE := 3

const ONGOING := 0
const WIN_0 := 1
const WIN_1 := 2
const DRAW := 3  ## Only possible on a board with an even number of boxes.

## Per board size, worked out once: each box's four lines and each line's one or two boxes.
static var _box_lines := {}  ## size -> Array of PackedInt32Array([top, bottom, left, right])
static var _line_boxes := {}  ## size -> Array of PackedInt32Array (one or two boxes)


class State:
	var size := DEFAULT_SIZE
	var lines := PackedInt32Array()  ## One entry per line: -1 not drawn, or who drew it.
	var boxes := PackedInt32Array()  ## One entry per box: -1 open, or who closed it.
	var score := PackedInt32Array([0, 0])
	var turn := 0
	var moves_played := 0
	var outcome := ONGOING
	var last_move := -1

	func copy() -> State:
		var s := State.new()
		s.size = size
		s.lines = lines.duplicate()
		s.boxes = boxes.duplicate()
		s.score = score.duplicate()
		s.turn = turn
		s.moves_played = moves_played
		s.outcome = outcome
		s.last_move = last_move
		return s


# ---------- The board's shape ----------

static func line_count(size: int) -> int:
	return 2 * size * (size + 1)


static func box_count(size: int) -> int:
	return size * size


## Lines across come first: (size + 1) rows of `size`.
static func across_count(size: int) -> int:
	return (size + 1) * size


static func is_across(size: int, line: int) -> bool:
	return line < across_count(size)


## The line across from dot (col, row) to (col + 1, row).
static func across(size: int, col: int, row: int) -> int:
	return row * size + col


## The line down from dot (col, row) to (col, row + 1).
static func down(size: int, col: int, row: int) -> int:
	return across_count(size) + row * (size + 1) + col


## The two dots a line joins, as (column, row).
static func line_dots(size: int, line: int) -> Array[Vector2i]:
	if is_across(size, line):
		var a := Vector2i(line % size, line / size)
		return [a, a + Vector2i(1, 0)]
	var i := line - across_count(size)
	var b := Vector2i(i % (size + 1), i / (size + 1))
	return [b, b + Vector2i(0, 1)]


## The line joining two dots next to each other, or -1.
static func line_between(size: int, a: Vector2i, b: Vector2i) -> int:
	var lo := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var d := (a - b).abs()
	if lo.x < 0 or lo.y < 0 or lo.x > size or lo.y > size:
		return -1
	if d == Vector2i(1, 0) and lo.x < size:
		return across(size, lo.x, lo.y)
	if d == Vector2i(0, 1) and lo.y < size:
		return down(size, lo.x, lo.y)
	return -1


## The four lines round a box: top, bottom, left, right.
static func box_lines(size: int, box: int) -> PackedInt32Array:
	_setup(size)
	return _box_lines[size][box]


## The boxes beside a line: one on the edge of the board, otherwise two.
static func line_boxes(size: int, line: int) -> PackedInt32Array:
	_setup(size)
	return _line_boxes[size][line]


static func _setup(size: int) -> void:
	if _box_lines.has(size):
		return
	var sides: Array = []
	var beside: Array = []
	for l in line_count(size):
		beside.append(PackedInt32Array())
	for r in size:
		for c in size:
			var b := r * size + c
			var four := PackedInt32Array([across(size, c, r), across(size, c, r + 1), down(size, c, r), down(size, c + 1, r)])
			sides.append(four)
			for l in four:
				beside[l].append(b)
	_box_lines[size] = sides
	_line_boxes[size] = beside


# ---------- The position ----------

static func new_game(size := DEFAULT_SIZE) -> State:
	assert(size >= 1 and size <= 9, "board size out of range")
	_setup(size)
	var s := State.new()
	s.size = size
	s.lines.resize(line_count(size))
	s.lines.fill(-1)
	s.boxes.resize(box_count(size))
	s.boxes.fill(-1)
	return s


## How many of a box's four lines are drawn.
static func sides_drawn(s: State, box: int) -> int:
	var n := 0
	for l in box_lines(s.size, box):
		if s.lines[l] >= 0:
			n += 1
	return n


## How many boxes drawing `line` would close (0, 1 or 2).
static func closes(s: State, line: int) -> int:
	var n := 0
	for b in line_boxes(s.size, line):
		if sides_drawn(s, b) == 3:
			n += 1
	return n


## How many boxes drawing `line` would leave with three sides, for the opponent to take
## (0, 1 or 2). A line that closes a box doesn't count it.
static func gives(s: State, line: int) -> int:
	var n := 0
	for b in line_boxes(s.size, line):
		if sides_drawn(s, b) == 2:
			n += 1
	return n


## Every line not yet drawn. Nothing once the game is over.
static func legal_moves(s: State) -> PackedInt32Array:
	var out := PackedInt32Array()
	if s.outcome != ONGOING:
		return out
	for l in s.lines.size():
		if s.lines[l] < 0:
			out.append(l)
	return out


static func is_legal(s: State, line: int) -> bool:
	return s.outcome == ONGOING and line >= 0 and line < s.lines.size() and s.lines[line] < 0


## Draws `line` in place for the player to move. Boxes it closes go to them and they go
## again; otherwise the turn passes. Returns the boxes closed. The caller checks the move
## is legal (is_legal).
static func play(s: State, line: int) -> PackedInt32Array:
	var me := s.turn
	s.lines[line] = me
	var closed := PackedInt32Array()
	for b in line_boxes(s.size, line):
		if s.boxes[b] < 0 and sides_drawn(s, b) == 4:
			s.boxes[b] = me
			closed.append(b)
	s.score[me] += closed.size()
	if closed.is_empty():
		s.turn = 1 - me
	s.moves_played += 1
	s.last_move = line
	if s.moves_played >= s.lines.size():
		_settle(s)
	return closed


static func _settle(s: State) -> void:
	if s.score[0] > s.score[1]:
		s.outcome = WIN_0
	elif s.score[1] > s.score[0]:
		s.outcome = WIN_1
	else:
		s.outcome = DRAW


## The position after `line` (the original is left as it was).
static func after(s: State, line: int) -> State:
	var a := s.copy()
	play(a, line)
	return a


static func result(s: State) -> int:
	return s.outcome


static func is_over(s: State) -> bool:
	return s.outcome != ONGOING


## Boxes not yet closed.
static func boxes_left(s: State) -> int:
	return s.boxes.count(-1)


## The position as text: which lines are drawn, whose turn, and the score.
static func key(s: State) -> String:
	var out := ""
	for v in s.lines:
		out += "." if v < 0 else "x"
	return "%s|%d|%d|%d" % [out, s.turn, s.score[0], s.score[1]]


# ---------- Saving ----------

static func _text(values: PackedInt32Array) -> String:
	var out := ""
	for v in values:
		out += "." if v < 0 else str(v)
	return out


static func _values(text: String, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(n)
	out.fill(-1)
	for i in mini(text.length(), n):
		out[i] = -1 if text[i] == "." else clampi(int(text[i]), 0, 1)
	return out


static func to_dict(s: State) -> Dictionary:
	return {"game": "dots", "size": s.size, "lines": _text(s.lines), "boxes": _text(s.boxes),
		"score": Array(s.score), "turn": s.turn, "moves_played": s.moves_played,
		"outcome": s.outcome, "last_move": s.last_move}


static func from_dict(d: Dictionary) -> State:
	var size := int(d.get("size", DEFAULT_SIZE))
	if size < 1 or size > 9:
		size = DEFAULT_SIZE
	var s := new_game(size)
	s.lines = _values(str(d.get("lines", "")), line_count(size))
	s.boxes = _values(str(d.get("boxes", "")), box_count(size))
	var sc: Array = d.get("score", [0, 0])
	s.score = PackedInt32Array([int(sc[0]), int(sc[1])])
	s.turn = clampi(int(d.get("turn", 0)), 0, 1)
	s.moves_played = int(d.get("moves_played", s.lines.size() - s.lines.count(-1)))
	s.outcome = int(d.get("outcome", ONGOING))
	s.last_move = int(d.get("last_move", -1))
	return s
