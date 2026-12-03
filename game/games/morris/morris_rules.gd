class_name MorrisRules
extends RefCounted
## Rules for Nine Men's Morris (DISCUSSION.md section 38, D105–D108). Pure data, no screen
## code.
##
## The board is 24 points on three squares, one inside another, joined at the middle of
## each side. Each player has nine pieces. Players take turns placing a piece on any empty
## point until all are placed, then take turns moving a piece along a line to the next
## empty point; a player down to three pieces may fly one to any empty point (D106).
## Three of your pieces in a row along a line is a mill: making one, by placing or by
## moving, takes one of the opponent's pieces off the board, and only one even when the
## move makes two mills (D107). A piece in a mill can't be taken unless all the
## opponent's pieces are in mills. You win when your opponent is down to two pieces or
## can't move. A draw: the same position for the third time, or 50 moves each without a
## piece taken.
##
## Players are 0 and 1; player 0 moves first. Points are numbered in reading order on a
## 7 × 7 grid (POINTS gives each one's column and row, row 0 at the top):
##
##   0 ----------- 1 ----------- 2
##   |   3 ------- 4 ------- 5   |
##   |   |   6 --- 7 --- 8   |   |
##   9 - 10 - 11       12 - 13 - 14
##   |   |  15 -- 16 -- 17   |   |
##   |  18 ------ 19 ------ 20   |
##  21 ---------- 22 ---------- 23
##
## A whole turn is one move: where the piece comes from (NONE when placing), where it
## goes, and the piece it takes (NONE when it makes no mill). encode() packs the three
## into one number, so a turn is a single message online and a single step for the
## computer's search.

const POINTS_COUNT := 24
const NONE := 24  ## No point: "from" when placing, "take" when nothing is taken.
const PIECES := 9
const QUIET_LIMIT := 100  ## Moves in a row (50 each) with no piece taken before a draw.
const REPEATS := 3  ## The same position this many times is a draw.

const ONGOING := 0
const WIN_0 := 1
const WIN_1 := 2
const DRAW := 3

## How a game ended: the loser was down to two pieces, couldn't move, or a draw by a
## repeated position or by too many moves without a piece taken.
const PIECES_LEFT := "pieces"
const BLOCKED := "blocked"
const REPEAT := "repeat"
const QUIET := "quiet"

## Column and row of each point on a 7 × 7 grid, row 0 at the top.
const POINTS := [
	Vector2i(0, 0), Vector2i(3, 0), Vector2i(6, 0),
	Vector2i(1, 1), Vector2i(3, 1), Vector2i(5, 1),
	Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2),
	Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3),
	Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4),
	Vector2i(1, 5), Vector2i(3, 5), Vector2i(5, 5),
	Vector2i(0, 6), Vector2i(3, 6), Vector2i(6, 6),
]

## The 16 lines of three: the eight along the squares' sides, then the eight across.
const MILLS := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8], [9, 10, 11], [12, 13, 14], [15, 16, 17], [18, 19, 20], [21, 22, 23],
	[0, 9, 21], [3, 10, 18], [6, 11, 15], [1, 4, 7], [16, 19, 22], [8, 12, 17], [5, 13, 20], [2, 14, 23],
]

static var NEIGHBOURS := []  ## NEIGHBOURS[p]: the points one line-step from p.
static var MILLS_AT := []  ## MILLS_AT[p]: the mills through p (two each).


class State:
	var board := PackedInt32Array()  ## One entry per point: -1 empty, 0 or 1.
	var in_hand := PackedInt32Array([PIECES, PIECES])  ## Pieces each player has still to place.
	var turn := 0
	var moves_played := 0
	var quiet := 0  ## Moves in a row with no piece taken.
	var history := PackedStringArray()  ## Position keys since the last piece was taken.
	var outcome := ONGOING
	var reason := ""  ## How it ended (PIECES_LEFT, BLOCKED, REPEAT, QUIET), once it has.
	var last_move := -1

	func copy() -> State:
		var s := State.new()
		s.board = board.duplicate()
		s.in_hand = in_hand.duplicate()
		s.turn = turn
		s.moves_played = moves_played
		s.quiet = quiet
		s.history = history.duplicate()
		s.outcome = outcome
		s.reason = reason
		s.last_move = last_move
		return s


static func _setup() -> void:
	if not NEIGHBOURS.is_empty():
		return
	for p in POINTS_COUNT:
		NEIGHBOURS.append(PackedInt32Array())
		MILLS_AT.append([])
	for mill: Array in MILLS:
		for p: int in mill:
			MILLS_AT[p].append(mill)
		for i in 2:
			var a: int = mill[i]
			var b: int = mill[i + 1]
			NEIGHBOURS[a].append(b)
			NEIGHBOURS[b].append(a)


# ---------- Moves as numbers ----------

static func encode(from: int, to: int, take := NONE) -> int:
	return (from * 25 + to) * 25 + take


static func from_of(m: int) -> int:
	return m / 625


static func to_of(m: int) -> int:
	return (m / 25) % 25


static func take_of(m: int) -> int:
	return m % 25


static func neighbours(p: int) -> PackedInt32Array:
	_setup()
	return NEIGHBOURS[p]


# ---------- The position ----------

static func new_game() -> State:
	_setup()
	var s := State.new()
	s.board.resize(POINTS_COUNT)
	s.board.fill(-1)
	s.history.append(key(s))
	return s


static func on_board(s: State, player: int) -> int:
	return s.board.count(player)


## Pieces a player still has, on the board and in hand.
static func pieces_left(s: State, player: int) -> int:
	return on_board(s, player) + s.in_hand[player]


static func placing(s: State, player: int) -> bool:
	return s.in_hand[player] > 0


## A player with all pieces placed and only three left may fly (D106).
static func can_fly(s: State, player: int) -> bool:
	return s.in_hand[player] == 0 and on_board(s, player) == 3


## Whether the piece on `p` is part of a mill on `board`.
static func in_mill(board: PackedInt32Array, p: int) -> bool:
	_setup()
	var who := board[p]
	if who < 0:
		return false
	for mill: Array in MILLS_AT[p]:
		if board[mill[0]] == who and board[mill[1]] == who and board[mill[2]] == who:
			return true
	return false


## The mills through `p` that are complete on `board`.
static func mills_through(board: PackedInt32Array, p: int) -> Array:
	_setup()
	var out: Array = []
	var who := board[p]
	if who < 0:
		return out
	for mill: Array in MILLS_AT[p]:
		if board[mill[0]] == who and board[mill[1]] == who and board[mill[2]] == who:
			out.append(mill)
	return out


## The opponent's pieces `player` may take on `board`: those not in a mill, or any of
## them when all are in mills.
static func takeable(board: PackedInt32Array, player: int) -> PackedInt32Array:
	var free := PackedInt32Array()
	var all := PackedInt32Array()
	for p in POINTS_COUNT:
		if board[p] == 1 - player:
			all.append(p)
			if not in_mill(board, p):
				free.append(p)
	return free if not free.is_empty() else all


## Where the piece on `from` (or a new piece, with NONE) may go for the player to move.
static func targets(s: State, from: int) -> PackedInt32Array:
	_setup()
	var out := PackedInt32Array()
	var me := s.turn
	if from == NONE:
		if not placing(s, me):
			return out
		for p in POINTS_COUNT:
			if s.board[p] < 0:
				out.append(p)
		return out
	if placing(s, me) or s.board[from] != me:
		return out
	if can_fly(s, me):
		for p in POINTS_COUNT:
			if s.board[p] < 0:
				out.append(p)
		return out
	for p: int in NEIGHBOURS[from]:
		if s.board[p] < 0:
			out.append(p)
	return out


## Whether moving from `from` (NONE to place) to `to` makes a mill for the player to move.
static func makes_mill(s: State, from: int, to: int) -> bool:
	var b := s.board.duplicate()
	if from != NONE:
		b[from] = -1
	b[to] = s.turn
	return in_mill(b, to)


## Every whole move for the player to move: each placing or step, and when it makes a
## mill, one move for each piece it may take. Nothing once the game is over.
static func legal_moves(s: State) -> PackedInt32Array:
	var out := PackedInt32Array()
	if s.outcome != ONGOING:
		return out
	var froms := PackedInt32Array([NONE]) if placing(s, s.turn) else _own(s, s.turn)
	for from in froms:
		for to in targets(s, from):
			_add(s, from, to, out)
	return out


static func _own(s: State, player: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for p in POINTS_COUNT:
		if s.board[p] == player:
			out.append(p)
	return out


static func _add(s: State, from: int, to: int, out: PackedInt32Array) -> void:
	var b := s.board.duplicate()
	if from != NONE:
		b[from] = -1
	b[to] = s.turn
	if not in_mill(b, to):
		out.append(encode(from, to))
		return
	var victims := takeable(b, s.turn)
	if victims.is_empty():
		out.append(encode(from, to))  # A mill with nothing of theirs on the board to take.
	for v in victims:
		out.append(encode(from, to, v))


## Whether the player to move has any move at all (cheaper than listing them).
static func can_move(s: State) -> bool:
	_setup()
	if placing(s, s.turn) or can_fly(s, s.turn):
		return s.board.has(-1)
	for p in POINTS_COUNT:
		if s.board[p] == s.turn:
			for q: int in NEIGHBOURS[p]:
				if s.board[q] < 0:
					return true
	return false


## Plays `m` in place and passes the turn, then settles whether the game is over. The
## caller checks the move is legal (legal_moves).
static func play(s: State, m: int) -> void:
	var me := s.turn
	var from := from_of(m)
	var to := to_of(m)
	var take := take_of(m)
	if from == NONE:
		s.in_hand[me] -= 1
	else:
		s.board[from] = -1
	s.board[to] = me
	if take != NONE:
		s.board[take] = -1
		s.quiet = 0
		s.history = PackedStringArray()  # Fewer pieces: nothing before can come round again.
	else:
		s.quiet += 1
	s.turn = 1 - me
	s.moves_played += 1
	s.last_move = m
	var k := key(s)
	s.history.append(k)
	_settle(s, me, k)


## Ends the game when the player now to move has lost, or it is drawn.
static func _settle(s: State, mover: int, k: String) -> void:
	var other := 1 - mover
	if pieces_left(s, other) < 3:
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


## The position as text: the board, whose turn, and the pieces still in hand.
static func key(s: State) -> String:
	return "%s|%d|%d|%d" % [_board_text(s.board), s.turn, s.in_hand[0], s.in_hand[1]]


static func _board_text(board: PackedInt32Array) -> String:
	var out := ""
	for v in board:
		out += "." if v < 0 else str(v)
	return out


# ---------- Saving ----------

static func to_dict(s: State) -> Dictionary:
	return {"game": "morris", "board": _board_text(s.board), "in_hand": Array(s.in_hand), "turn": s.turn,
		"moves_played": s.moves_played, "quiet": s.quiet, "history": Array(s.history),
		"outcome": s.outcome, "reason": s.reason, "last_move": s.last_move}


static func from_dict(d: Dictionary) -> State:
	var s := new_game()
	var text := str(d.get("board", ""))
	for p in mini(text.length(), POINTS_COUNT):
		s.board[p] = -1 if text[p] == "." else int(text[p])
	var hand: Array = d.get("in_hand", [PIECES, PIECES])
	s.in_hand = PackedInt32Array([int(hand[0]), int(hand[1])])
	s.turn = clampi(int(d.get("turn", 0)), 0, 1)
	s.moves_played = int(d.get("moves_played", 0))
	s.quiet = int(d.get("quiet", 0))
	s.history = PackedStringArray(d.get("history", [key(s)]))
	s.outcome = int(d.get("outcome", ONGOING))
	s.reason = str(d.get("reason", ""))
	s.last_move = int(d.get("last_move", -1))
	return s
