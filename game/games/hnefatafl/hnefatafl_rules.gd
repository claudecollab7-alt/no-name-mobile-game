class_name HnefataflRules
extends RefCounted
## Rules for Hnefatafl on both its boards (DISCUSSION.md section 41, D117–D119): 11 × 11
## with the Copenhagen rules, and 7 × 7, Brandubh. Pure data, no screen code.
##
## Player 0 is the attackers (dark), who move first; player 1 is the king's side (light):
## the king on the centre square, the throne, and his defenders around him. Every piece
## slides any number of empty squares along a row or column. Only the king may stop on
## the throne or a corner; any piece may slide across the empty throne.
##
## A piece is taken when a move closes a sandwich: an enemy on each side of it, in a row
## or a column. The king helps to capture. A corner stands in for an enemy of either side.
## So does the throne, but not against a defender while the king is on it. The edge never
## does. Moving in between two enemies is safe.
##
## The king is taken:
##   on 11 × 11, with attackers on all four sides, or on three when the fourth is the
##     empty throne; never on the edge;
##   on 7 × 7, like any other piece (the throne never counts against him), except on the
##     throne itself, where it takes all four sides.
##
## On 11 × 11 only:
##   the shieldwall: two or more enemies side by side on the edge are taken together when
##     each has one of yours in front of it and the move closes one end of the row, the
##     other end being closed by one of yours or a corner. The king is never taken so, but
##     he counts in the row;
##   the exit fort: the king's side wins when the king is on the edge, can still move, and
##     nothing could ever break in. Judged strictly (see is_fort).
##
## The king's side wins when the king reaches a corner (or by a fort). The attackers win
## by taking the king, or by closing a ring round him and every defender, with none of
## them on the edge. A player with no move loses. The third time a position comes up the
## king's side loses. 50 turns each with nothing taken is a draw.
##
## Cells are numbered as in Grid: cell = row * size + column, row 0 at the bottom. A move
## is from * size * size + to.

const SIZES := [7, 11]  ## The two boards in the app (D118).
const DEFAULT_SIZE := 11

const EMPTY := -1
const ATTACKER := 0
const DEFENDER := 1
const KING := 2

const ATTACKERS := 0  ## The players.
const KINGS_SIDE := 1

const QUIET_LIMIT := 100  ## Turns in a row (50 each) with nothing taken before a draw.
const REPEATS := 3  ## The same position this many times loses for the king's side.

const ONGOING := 0
const WIN_0 := 1  ## The attackers win.
const WIN_1 := 2  ## The king's side wins.
const DRAW := 3

## How a game ended.
const ESCAPED := "escaped"  ## The king reached a corner.
const FORT := "fort"  ## The king is on the edge in a fort no one can break.
const KING_TAKEN := "king"
const RING := "ring"  ## The king and every defender are ringed in.
const BLOCKED := "blocked"  ## The loser had no move.
const REPEAT := "repeat"
const QUIET := "quiet"

## The four directions as [column step, row step]: right, up, left, down. d ^ 2 is d's
## opposite.
const DIRS := [[1, 0], [0, 1], [-1, 0], [0, -1]]

## The starting positions, top row first: x attackers, o defenders, k the king.
const START := {
	11: [
		"...xxxxx...",
		".....x.....",
		"...........",
		"x....o....x",
		"x...ooo...x",
		"xx.ookoo.xx",
		"x...ooo...x",
		"x....o....x",
		"...........",
		".....x.....",
		"...xxxxx...",
	],
	7: [
		"...x...",
		"...x...",
		"...o...",
		"xxokoxx",
		"...o...",
		"...x...",
		"...x...",
	],
}

static var _next := {}  ## size -> PackedInt32Array: [cell * 4 + d] is the cell beside it, or -1.


class State:
	var size := DEFAULT_SIZE
	var board := PackedInt32Array()  ## One entry per cell: EMPTY, ATTACKER, DEFENDER or KING.
	var turn := 0
	var moves_played := 0
	var quiet := 0  ## Turns in a row with nothing taken.
	var history := PackedStringArray()  ## Position keys at the start of each turn since the last capture.
	var outcome := ONGOING
	var reason := ""  ## How it ended (ESCAPED, FORT, ...), once it has.
	var last_move := -1

	func copy() -> State:
		var s := State.new()
		s.size = size
		s.board = board.duplicate()
		s.turn = turn
		s.moves_played = moves_played
		s.quiet = quiet
		s.history = history.duplicate()
		s.outcome = outcome
		s.reason = reason
		s.last_move = last_move
		return s


# ---------- The board's shape ----------

## The cell beside each cell in each direction, worked out once for each size.
static func neighbours(size: int) -> PackedInt32Array:
	if not _next.has(size):
		var table := PackedInt32Array()
		table.resize(size * size * 4)
		for c in size * size:
			for d in 4:
				var col: int = c % size + DIRS[d][0]
				var row: int = c / size + DIRS[d][1]
				table[c * 4 + d] = Grid.cell(size, col, row) if Grid.inside(size, size, col, row) else -1
		_next[size] = table
	return _next[size]


static func throne(size: int) -> int:
	return (size * size) / 2


static func is_corner(size: int, c: int) -> bool:
	return c == 0 or c == size - 1 or c == size * (size - 1) or c == size * size - 1


static func on_edge(size: int, c: int) -> bool:
	var col := c % size
	var row := c / size
	return col == 0 or row == 0 or col == size - 1 or row == size - 1


## Squares only the king may stop on: the throne and the corners.
static func is_special(size: int, c: int) -> bool:
	return c == throne(size) or is_corner(size, c)


## The name of a cell, as players write it: "a1" to "k11".
static func name_of(size: int, c: int) -> String:
	return "abcdefghijk"[c % size] + str(c / size + 1)


## The player a piece belongs to.
static func side_of(piece: int) -> int:
	return EMPTY if piece == EMPTY else (ATTACKERS if piece == ATTACKER else KINGS_SIDE)


# ---------- Moves ----------

static func encode(size: int, from: int, to: int) -> int:
	return from * size * size + to


static func from_of(size: int, m: int) -> int:
	return m / (size * size)


static func to_of(size: int, m: int) -> int:
	return m % (size * size)


static func new_game(size := DEFAULT_SIZE) -> State:
	var s := State.new()
	s.size = size
	s.board.resize(size * size)
	for row in size:
		var line: String = START[size][size - 1 - row]
		for col in size:
			s.board[Grid.cell(size, col, row)] = {"x": ATTACKER, "o": DEFENDER, "k": KING}.get(line[col], EMPTY)
	s.history.append(key(s))
	return s


## How many attackers, defenders or kings are on the board.
static func count(s: State, piece: int) -> int:
	return s.board.count(piece)


static func king_cell(s: State) -> int:
	return s.board.find(KING)


## The squares the piece on `c` can slide to.
static func targets_from(s: State, c: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var next := neighbours(s.size)
	var king := s.board[c] == KING
	for d in 4:
		var to := next[c * 4 + d]
		while to >= 0 and s.board[to] == EMPTY:
			if king or not is_special(s.size, to):
				out.append(to)
			to = next[to * 4 + d]
	return out


static func legal_moves(s: State) -> PackedInt32Array:
	var out := PackedInt32Array()
	if s.outcome != ONGOING:
		return out
	for c in s.board.size():
		if side_of(s.board[c]) == s.turn:
			for to in targets_from(s, c):
				out.append(encode(s.size, c, to))
	return out


static func is_legal(s: State, m: int) -> bool:
	if s.outcome != ONGOING or m < 0:
		return false
	var from := from_of(s.size, m)
	return from < s.board.size() and side_of(s.board[from]) == s.turn and targets_from(s, from).has(to_of(s.size, m))


static func can_move(s: State, player: int) -> bool:
	for c in s.board.size():
		if side_of(s.board[c]) == player and not targets_from(s, c).is_empty():
			return true
	return false


# ---------- Capturing ----------

## Whether `c` closes a sandwich against an ordinary piece of `victim`'s side: one of the
## other side stands there, or it is a corner or an empty throne.
static func _closes(s: State, c: int, victim: int) -> bool:
	if c < 0:
		return false
	if s.board[c] != EMPTY:
		return side_of(s.board[c]) != victim
	return is_special(s.size, c)


## The pieces taken by the piece that has just moved to `at` (the king aside).
static func _taken_by(s: State, at: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var next := neighbours(s.size)
	var enemy := 1 - side_of(s.board[at])
	for d in 4:
		var c := next[at * 4 + d]
		if c >= 0 and side_of(s.board[c]) == enemy and s.board[c] != KING and _closes(s, next[c * 4 + d], enemy):
			out.append(c)
	if s.size == 11 and on_edge(s.size, at):
		for d in 4:
			for c in _shieldwall(s, at, d):
				if not out.has(c):
					out.append(c)
	return out


## The row on the edge that a move to `at` closes the near end of, going in direction
## `d`, without the king; empty when there is none.
static func _shieldwall(s: State, at: int, d: int) -> PackedInt32Array:
	var none := PackedInt32Array()
	var next := neighbours(s.size)
	var out_dir := -1  # Off the board, beside the row.
	for side: int in [(d + 1) % 4, (d + 3) % 4]:
		if next[at * 4 + side] < 0:
			out_dir = side
	if out_dir < 0:
		return none
	var me := side_of(s.board[at])
	var length := 0
	var taken := PackedInt32Array()
	var c := next[at * 4 + d]
	while c >= 0 and side_of(s.board[c]) == 1 - me:
		if side_of(s.board[next[c * 4 + (out_dir ^ 2)]]) != me:
			return none  # Nobody in front of this one.
		length += 1
		if s.board[c] != KING:
			taken.append(c)
		c = next[c * 4 + d]
	if length < 2 or c < 0 or (side_of(s.board[c]) != me and not is_corner(s.size, c)):
		return none
	return taken


## Whether an attacker that has just moved to `at` takes the king.
static func _takes_king(s: State, at: int) -> bool:
	var next := neighbours(s.size)
	for d in 4:
		var k := next[at * 4 + d]
		if k < 0 or s.board[k] != KING:
			continue
		if s.size == 7 and k != throne(s.size):
			var beyond := next[k * 4 + d]
			return beyond >= 0 and (s.board[beyond] == ATTACKER or is_corner(s.size, beyond))
		for e in 4:
			var c := next[k * 4 + e]
			if c < 0:
				return false  # On the edge he can't be taken.
			if s.board[c] != ATTACKER and not (c == throne(s.size) and s.board[c] == EMPTY):
				return false
		return true
	return false


# ---------- Rings and forts ----------

## Whether the attackers have closed a ring round the king and every defender: none of
## them could reach the edge even if all the other pieces inside were gone. A ring may be
## joined at its corners, since nothing moves diagonally.
static func is_ringed(s: State) -> bool:
	var next := neighbours(s.size)
	var seen := PackedByteArray()
	seen.resize(s.board.size())
	var todo := PackedInt32Array()
	for c in s.board.size():
		if on_edge(s.size, c) and s.board[c] != ATTACKER:
			seen[c] = 1
			todo.append(c)
	while not todo.is_empty():
		var c := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		if s.board[c] != EMPTY:
			return false  # One of the king's side is outside, or on the edge.
		for d in 4:
			var n := next[c * 4 + d]
			if n >= 0 and seen[n] == 0 and s.board[n] != ATTACKER:
				seen[n] = 1
				todo.append(n)
	return true


## Whether the king has an exit fort: he is on the edge, has a square to move to, and the
## squares open to him are walled in by defenders that can never be taken. Judged as if
## the attackers could stand on any square outside at any time, so a "yes" is certain; a
## fort that only holds with good play is a "no", and the game goes on.
static func is_fort(s: State) -> bool:
	var king := king_cell(s)
	if king < 0 or not on_edge(s.size, king):
		return false
	var next := neighbours(s.size)
	var cells := s.board.size()
	# The inside: every empty square the king could walk to.
	var inside := PackedByteArray()
	inside.resize(cells)
	inside[king] = 1
	var walls := PackedInt32Array()
	var todo := PackedInt32Array([king])
	var room := 0
	while not todo.is_empty():
		var c := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		for d in 4:
			var n := next[c * 4 + d]
			if n < 0 or inside[n] == 1:
				continue
			if s.board[n] == ATTACKER:
				return false  # An attacker is in, or can step in.
			if s.board[n] == DEFENDER:
				walls.append(n)
			else:
				inside[n] = 1
				room += 1
				todo.append(n)
	if room == 0:
		return false  # He can't move.
	# Which defenders can never be taken? Suppose all of them, then strike out any that
	# could be, until nothing changes: a piece only counts as cover while it is safe.
	var safe := PackedByteArray()
	safe.resize(cells)
	for c in cells:
		if s.board[c] == DEFENDER:
			safe[c] = 1
	var changed := true
	while changed:
		changed = false
		for c in cells:
			if safe[c] == 0:
				continue
			var lost := false
			for d in 2:
				var a := next[c * 4 + d]
				var b := next[c * 4 + d + 2]
				if _could_close(s.size, a, inside, safe) and _could_close(s.size, b, inside, safe):
					lost = true
			if not lost and s.size == 11 and on_edge(s.size, c):
				lost = _open_to_shieldwall(s.size, c, inside, safe)
			if lost:
				safe[c] = 0
				changed = true
	for w in walls:
		if safe[w] == 0:
			return false
	return true


## Whether `c` could ever close a sandwich or a row against a defender: a square an
## attacker might stand on, or a corner or the empty throne, even one inside the fort.
static func _could_close(size: int, c: int, inside: PackedByteArray, safe: PackedByteArray) -> bool:
	return c >= 0 and (is_special(size, c) or (inside[c] == 0 and safe[c] == 0))


## Whether the row on the edge that `c` stands in could be taken by a shieldwall, with
## the attackers on any square that is neither inside the fort nor safely held.
static func _open_to_shieldwall(size: int, c: int, inside: PackedByteArray, safe: PackedByteArray) -> bool:
	var next := neighbours(size)
	for out_dir in 4:
		if next[c * 4 + out_dir] >= 0:
			continue
		var open := true
		for d: int in [(out_dir + 1) % 4, (out_dir + 3) % 4]:
			var p := c
			while p >= 0 and safe[p] == 1:
				var front := next[p * 4 + (out_dir ^ 2)]
				if inside[front] == 1 or safe[front] == 1:
					open = false
				p = next[p * 4 + d]
			if not _could_close(size, p, inside, safe):
				open = false  # That end can't be closed.
		if open:
			return true
	return false


# ---------- Playing ----------

## Plays `m` in place. Returns the pieces taken (a king who is taken stays on the board
## for the final picture; the outcome says he was). The caller checks the move is legal
## (legal_moves or is_legal).
static func play(s: State, m: int) -> PackedInt32Array:
	var me := s.turn
	var from := from_of(s.size, m)
	var to := to_of(s.size, m)
	s.board[to] = s.board[from]
	s.board[from] = EMPTY
	s.moves_played += 1
	s.last_move = m
	var taken := _taken_by(s, to)
	for c in taken:
		s.board[c] = EMPTY
	if me == ATTACKERS:
		if _takes_king(s, to):
			_end(s, WIN_0, KING_TAKEN)
		elif is_ringed(s):
			_end(s, WIN_0, RING)
	elif s.board[to] == KING and is_corner(s.size, to):
		_end(s, WIN_1, ESCAPED)
	elif s.size == 11 and is_fort(s):
		_end(s, WIN_1, FORT)
	s.turn = 1 - me
	if taken.is_empty():
		s.quiet += 1
	else:
		s.quiet = 0
		s.history = PackedStringArray()  # Fewer pieces: nothing before can come round again.
	var k := key(s)
	s.history.append(k)
	if s.outcome != ONGOING:
		return taken
	if not can_move(s, s.turn):
		_end(s, WIN_0 if me == ATTACKERS else WIN_1, BLOCKED)
	elif s.history.count(k) >= REPEATS:
		_end(s, WIN_0, REPEAT)
	elif s.quiet >= QUIET_LIMIT:
		_end(s, DRAW, QUIET)
	return taken


static func _end(s: State, outcome: int, why: String) -> void:
	s.outcome = outcome
	s.reason = why


## The position after `m` (the original is left as it was).
static func after(s: State, m: int) -> State:
	var a := s.copy()
	play(a, m)
	return a


static func result(s: State) -> int:
	return s.outcome


static func is_over(s: State) -> bool:
	return s.outcome != ONGOING


## Whether playing `m` brings a position up for the third time, or lets the attackers do
## so with their next move. For warning the king's side, who lose by it.
static func risks_repeat(s: State, m: int) -> bool:
	var a := after(s, m)
	if a.reason == REPEAT:
		return true
	if is_over(a) or a.turn != ATTACKERS:
		return false
	# Only a position already seen twice, with the king's side to move, can come up again.
	var twice := false
	for k in a.history:
		twice = twice or (k.ends_with("|%d" % KINGS_SIDE) and a.history.count(k) >= REPEATS - 1)
	if not twice:
		return false
	for r in legal_moves(a):
		if after(a, r).reason == REPEAT:
			return true
	return false


## The position as text: the board and whose turn.
static func key(s: State) -> String:
	return "%s|%d" % [_board_text(s.board), s.turn]


static func _board_text(board: PackedInt32Array) -> String:
	var out := ""
	for v in board:
		out += "." if v < 0 else str(v)
	return out


# ---------- Saving ----------

static func to_dict(s: State) -> Dictionary:
	return {"game": "hnefatafl", "size": s.size, "board": _board_text(s.board), "turn": s.turn,
		"moves_played": s.moves_played, "quiet": s.quiet, "history": Array(s.history),
		"outcome": s.outcome, "reason": s.reason, "last_move": s.last_move}


static func from_dict(d: Dictionary) -> State:
	var size := int(d.get("size", DEFAULT_SIZE))
	var s := new_game(size if SIZES.has(size) else DEFAULT_SIZE)
	var text := str(d.get("board", ""))
	if text.length() == s.board.size():
		for c in text.length():
			s.board[c] = EMPTY if text[c] == "." else clampi(int(text[c]), ATTACKER, KING)
	s.turn = clampi(int(d.get("turn", 0)), 0, 1)
	s.moves_played = int(d.get("moves_played", 0))
	s.quiet = int(d.get("quiet", 0))
	s.history = PackedStringArray(d.get("history", [key(s)]))
	s.outcome = int(d.get("outcome", ONGOING))
	s.reason = str(d.get("reason", ""))
	s.last_move = int(d.get("last_move", -1))
	return s
