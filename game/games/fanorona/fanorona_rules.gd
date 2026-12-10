class_name FanoronaRules
extends RefCounted
## Rules for Fanorona, the full 5 × 9 game, Fanoron-Tsivy (DISCUSSION.md section 40,
## D113–D116). Pure data, no screen code.
##
## The board is 5 rows of 9 points. Lines join each point to the points next to it across
## and down; the "strong" points (column + row even, the corners and the centre among
## them) are also joined diagonally to their diagonal neighbours, which are strong too.
## Each player has 22 pieces filling every point but the centre: player 0 (light) on the
## two bottom rows, player 1 (dark) on the two top rows, and the middle row, from a to i,
## dark, light, dark, light, empty, dark, light, dark, light.
##
## A step moves a piece along a line to the next empty point. A step captures:
##   by approach, when the point beyond where it lands (same line, same way) holds an
##     enemy piece: that piece goes, with every enemy piece behind it in an unbroken row;
##   by withdrawal, when the point it leaves from holds an enemy piece directly behind it
##     (the other way along the same line): that row goes instead.
## One step can't do both; when both are possible they are two different moves (D115).
## If any capture is possible, the turn must start with one. After a capture the same
## piece may capture again, as often as it can, or stop (the STOP move); in one turn it
## may not land on a point it has already been on (its starting point included), nor step
## twice running in the same direction. With no capture to make, a turn is one plain step
## (paika). You win when the other side has no pieces left, or no move on their turn. A
## draw: the same position for the third time at the start of a turn, or 50 turns each in
## a row with nothing captured.
##
## Players are 0 and 1; player 0 moves first. Points are numbered p = row * 9 + column,
## column 0 to 8 (a to i), row 0 to 4 (1 to 5), row 0 at the bottom, light's side.
##
## A move is one step, the way a Dots and Boxes move is one line: a turn can be several
## moves, and the turn stays with you while your piece is in a chain. encode() packs the
## step's start, direction and kind (plain, approach, withdrawal) into one number.

const COLS := 9
const ROWS := 5
const POINTS_COUNT := 45
const PIECES := 22
const CENTRE := 22  ## e3, empty at the start.

const PLAIN := 0
const APPROACH := 1
const WITHDRAWAL := 2
const STOP := 45 * 24  ## Ends a chain of captures before it has to end.

const QUIET_LIMIT := 100  ## Turns in a row (50 each) with nothing captured before a draw.
const REPEATS := 3  ## The same position this many times is a draw.

const ONGOING := 0
const WIN_0 := 1
const WIN_1 := 2
const DRAW := 3

## How a game ended: the loser had no pieces left or no move, or a draw by a repeated
## position or by too many turns without a capture.
const PIECES_LEFT := "pieces"
const BLOCKED := "blocked"
const REPEAT := "repeat"
const QUIET := "quiet"

## The eight directions as [column step, row step]: right, up-right, up, up-left, left,
## down-left, down, down-right. Direction d + 4 is d's opposite.
const DIRS := [[1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], [0, -1], [1, -1]]

## The starting middle row, a to i: 1 dark, 0 light, -1 empty.
const MIDDLE := [1, 0, 1, 0, -1, 1, 0, 1, 0]

static var STEP := PackedInt32Array()  ## STEP[p * 8 + d]: the point one step from p in direction d along a line, or -1.


class State:
	var board := PackedInt32Array()  ## One entry per point: -1 empty, 0 or 1.
	var turn := 0
	var chain := -1  ## The point of the piece in the middle of a chain of captures, or -1.
	var visited := PackedInt32Array()  ## Points that piece has been on this turn.
	var last_dir := -1  ## The direction of its last step, or -1.
	var moves_played := 0
	var quiet := 0  ## Turns in a row with nothing captured.
	var took := false  ## Something was captured this turn.
	var history := PackedStringArray()  ## Position keys at the start of each turn since the last capture.
	var outcome := ONGOING
	var reason := ""  ## How it ended (PIECES_LEFT, BLOCKED, REPEAT, QUIET), once it has.
	var last_move := -1

	func copy() -> State:
		var s := State.new()
		s.board = board.duplicate()
		s.turn = turn
		s.chain = chain
		s.visited = visited.duplicate()
		s.last_dir = last_dir
		s.moves_played = moves_played
		s.quiet = quiet
		s.took = took
		s.history = history.duplicate()
		s.outcome = outcome
		s.reason = reason
		s.last_move = last_move
		return s


static func _setup() -> void:
	if not STEP.is_empty():
		return
	var table := PackedInt32Array()
	table.resize(POINTS_COUNT * 8)
	for p in POINTS_COUNT:
		var c := col_of(p)
		var r := row_of(p)
		for d in 8:
			var q := -1
			var dc: int = DIRS[d][0]
			var dr: int = DIRS[d][1]
			var nc := c + dc
			var nr := r + dr
			var diagonal := dc != 0 and dr != 0
			if nc >= 0 and nc < COLS and nr >= 0 and nr < ROWS and (not diagonal or is_strong(p)):
				q = point(nc, nr)
			table[p * 8 + d] = q
	STEP = table


# ---------- The board ----------

static func point(c: int, r: int) -> int:
	return r * COLS + c


static func col_of(p: int) -> int:
	return p % COLS


static func row_of(p: int) -> int:
	return p / COLS


## A strong point has diagonal lines.
static func is_strong(p: int) -> bool:
	return (col_of(p) + row_of(p)) % 2 == 0


## The point one step from `p` in direction `d` along a line, or -1.
static func step(p: int, d: int) -> int:
	_setup()
	return STEP[p * 8 + d]


## The name of a point, as players write it: "a1" to "i5".
static func name_of(p: int) -> String:
	return "abcdefghi"[col_of(p)] + str(row_of(p) + 1)


# ---------- Moves ----------

static func encode(from: int, dir: int, kind: int) -> int:
	return from * 24 + dir * 3 + kind


static func from_of(m: int) -> int:
	return m / 24


static func dir_of(m: int) -> int:
	return (m / 3) % 8


static func kind_of(m: int) -> int:
	return m % 3


static func to_of(m: int) -> int:
	return step(from_of(m), dir_of(m))


static func is_capture(m: int) -> bool:
	return m != STOP and kind_of(m) != PLAIN


## The pieces a step takes, nearest first (none for a plain step or STOP). Reads the
## board as it is before the step.
static func captured(s: State, m: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not is_capture(m):
		return out
	var d := dir_of(m)
	var enemy := 1 - s.board[from_of(m)]
	var go := d if kind_of(m) == APPROACH else (d + 4) % 8
	var p := step(to_of(m), d) if kind_of(m) == APPROACH else step(from_of(m), go)
	while p >= 0 and s.board[p] == enemy:
		out.append(p)
		p = step(p, go)
	return out


static func new_game() -> State:
	_setup()
	var s := State.new()
	s.board.resize(POINTS_COUNT)
	for p in POINTS_COUNT:
		var r := row_of(p)
		s.board[p] = 0 if r < 2 else (1 if r > 2 else MIDDLE[col_of(p)])
	s.history.append(key(s))
	return s


static func count(s: State, player: int) -> int:
	return s.board.count(player)


## The capturing steps the piece on `p` can make now (the chain limits apply when it is
## the piece in a chain).
static func captures_from(s: State, p: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var me := s.board[p]
	for d in 8:
		var to := step(p, d)
		if to < 0 or s.board[to] != -1:
			continue
		if s.chain >= 0 and (s.visited.has(to) or d == s.last_dir):
			continue
		var ahead := step(to, d)
		if ahead >= 0 and s.board[ahead] == 1 - me:
			out.append(encode(p, d, APPROACH))
		var behind := step(p, (d + 4) % 8)
		if behind >= 0 and s.board[behind] == 1 - me:
			out.append(encode(p, d, WITHDRAWAL))
	return out


## Every move the player to move may make: in a chain, the piece's next captures and STOP;
## otherwise every capture if there is one, else every plain step.
static func legal_moves(s: State) -> PackedInt32Array:
	_setup()
	var out := PackedInt32Array()
	if s.outcome != ONGOING:
		return out
	if s.chain >= 0:
		out = captures_from(s, s.chain)
		out.append(STOP)
		return out
	for p in POINTS_COUNT:
		if s.board[p] == s.turn:
			out.append_array(captures_from(s, p))
	if not out.is_empty():
		return out
	for p in POINTS_COUNT:
		if s.board[p] != s.turn:
			continue
		for d in 8:
			var to := step(p, d)
			if to >= 0 and s.board[to] == -1:
				out.append(encode(p, d, PLAIN))
	return out


static func is_legal(s: State, m: int) -> bool:
	return legal_moves(s).has(m)


## Whether the player to move must capture (a capture is possible and no chain is on).
static func must_capture(s: State) -> bool:
	if s.chain >= 0:
		return false
	for m in legal_moves(s):
		return is_capture(m)
	return false


## Whether the player to move has any move at all.
static func can_move(s: State) -> bool:
	for p in POINTS_COUNT:
		if s.board[p] != s.turn:
			continue
		for d in 8:
			var to := step(p, d)
			if to >= 0 and s.board[to] == -1:
				return true
	return false


## Plays `m` in place: moves the piece and takes what it captures, then either keeps the
## turn (a chain that can go on) or passes it and settles whether the game is over.
## Returns the pieces taken. The caller checks the move is legal (legal_moves).
static func play(s: State, m: int) -> PackedInt32Array:
	_setup()
	var me := s.turn
	s.moves_played += 1
	s.last_move = m
	if m == STOP:
		_end_turn(s, me)
		return PackedInt32Array()
	var from := from_of(m)
	var to := to_of(m)
	var taken := captured(s, m)
	s.board[from] = -1
	s.board[to] = me
	for p in taken:
		s.board[p] = -1
	if taken.is_empty():
		_end_turn(s, me)
		return taken
	s.took = true
	if s.chain < 0:
		s.visited = PackedInt32Array([from])
	s.visited.append(to)
	s.chain = to
	s.last_dir = dir_of(m)
	if count(s, 1 - me) == 0 or captures_from(s, to).is_empty():
		_end_turn(s, me)
	return taken


## Passes the turn to the other player and checks for the end.
static func _end_turn(s: State, mover: int) -> void:
	s.chain = -1
	s.visited = PackedInt32Array()
	s.last_dir = -1
	s.turn = 1 - mover
	if s.took:
		s.quiet = 0
		s.history = PackedStringArray()  # Fewer pieces: nothing before can come round again.
	else:
		s.quiet += 1
	s.took = false
	var k := key(s)
	s.history.append(k)
	if count(s, 1 - mover) == 0:
		_end(s, mover, PIECES_LEFT)
	elif not can_move(s):
		_end(s, mover, BLOCKED)
	elif s.history.count(k) >= REPEATS:
		_end(s, -1, REPEAT)
	elif s.quiet >= QUIET_LIMIT:
		_end(s, -1, QUIET)


static func _end(s: State, winner: int, why: String) -> void:
	s.outcome = DRAW if winner < 0 else (WIN_0 if winner == 0 else WIN_1)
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


## The position as text: the board and whose turn (taken at the start of a turn).
static func key(s: State) -> String:
	return "%s|%d" % [_board_text(s.board), s.turn]


static func _board_text(board: PackedInt32Array) -> String:
	var out := ""
	for v in board:
		out += "." if v < 0 else str(v)
	return out


# ---------- Saving ----------

static func to_dict(s: State) -> Dictionary:
	return {"game": "fanorona", "board": _board_text(s.board), "turn": s.turn, "chain": s.chain,
		"visited": Array(s.visited), "last_dir": s.last_dir, "moves_played": s.moves_played,
		"quiet": s.quiet, "took": s.took, "history": Array(s.history), "outcome": s.outcome,
		"reason": s.reason, "last_move": s.last_move}


static func from_dict(d: Dictionary) -> State:
	var s := new_game()
	var text := str(d.get("board", ""))
	for p in mini(text.length(), POINTS_COUNT):
		s.board[p] = -1 if text[p] == "." else clampi(int(text[p]), 0, 1)
	s.turn = clampi(int(d.get("turn", 0)), 0, 1)
	s.chain = int(d.get("chain", -1))
	s.visited = PackedInt32Array(d.get("visited", []))
	s.last_dir = int(d.get("last_dir", -1))
	s.moves_played = int(d.get("moves_played", 0))
	s.quiet = int(d.get("quiet", 0))
	s.took = bool(d.get("took", false))
	s.history = PackedStringArray(d.get("history", [key(s)]))
	s.outcome = int(d.get("outcome", ONGOING))
	s.reason = str(d.get("reason", ""))
	s.last_move = int(d.get("last_move", -1))
	return s
