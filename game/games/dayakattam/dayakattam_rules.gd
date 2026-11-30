class_name DayakattamRules
extends RefCounted
## Rules for Dayakattam (DISCUSSION.md section 36, D96–D100): Tamil Nadu's race game on a
## 7 by 7 board. Pure data, no screen code, and no dice: a throw comes in as a number (the
## screen or the server throws the two stick dice), so the server can throw online and the
## tests can choose throws. The shape of the API follows Ludo's rules, so the board, the
## computer and the screens can follow Ludo's too.
##
## Colours (seats) clockwise from the bottom: 0 red (bottom), 1 green (left), 2 yellow
## (top), 3 blue (right). Any seat may be empty. Four tokens each.
##
## A token's position counts along its own route:
##   -1        off the board
##   0 .. 23   the outer ring, from its start square (the middle of its side), anticlockwise
##   24 .. 39  the middle ring, entered from the square just before its start, clockwise
##   40 .. 47  the inner ring, clockwise
##   48        the centre (home)
## The rings are shared: tokens of every colour meet on them. Grid cells are Vector2i(x, y)
## with (0, 0) top left and the centre at (3, 3).
##
## A turn: throw the two sticks, then move one token by the throw (D97). A 1 (the dayam)
## brings a token onto its start square; each token needs its own (D98). Until a player has
## captured a rival token, their tokens can't go in: they keep circling the outer ring (D99).
## Landing on rival tokens off the safe squares sends every one of them off the board; the
## eight safe squares are the four start squares and the four corners of the middle ring.
## A throw of 1, 5, 6 or 12, or a capture, earns another throw (D100). The centre needs the
## exact throw. If no token can move, the turn passes (but a throw that earns another still
## throws again). The first player with every token home is 1st; the others play on for the
## places, and the game ends when one player is left.

const COLOURS := 4
const TOKENS := 4
const OUTER := 24  ## Squares on the outer ring.
const MIDDLE := 24  ## Position where the middle ring begins.
const INNER := 40  ## Position where the inner ring begins.
const HOME := 48  ## The centre.
const YARD := -1

const ROLL := "roll"  ## Waiting for the player to move to throw.
const MOVE := "move"  ## Waiting for them to pick a token for the throw.
const OVER := "over"

const COLOUR_NAMES := ["Red", "Green", "Yellow", "Blue"]
const THROWS := [1, 2, 3, 4, 5, 6, 12]  ## Every throw two sticks can make.
const AGAIN := [1, 5, 6, 12]  ## Throws that earn another (D100).

## Red's route, as grid cells: the outer ring anticlockwise from the middle of the bottom
## side, then the middle ring and the inner ring clockwise, then the centre.
const RED_ROUTE := [
	Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4),
	Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1), Vector2i(6, 0), Vector2i(5, 0), Vector2i(4, 0),
	Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2),
	Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5), Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6),
	Vector2i(2, 5), Vector2i(1, 5), Vector2i(1, 4), Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1),
	Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3),
	Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5),
	Vector2i(3, 4), Vector2i(2, 4), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2),
	Vector2i(4, 3), Vector2i(4, 4),
	Vector2i(3, 3),
]
## The safe squares: the four start squares and the four corners of the middle ring.
const SAFE := [
	Vector2i(3, 6), Vector2i(0, 3), Vector2i(3, 0), Vector2i(6, 3),
	Vector2i(1, 1), Vector2i(5, 1), Vector2i(1, 5), Vector2i(5, 5),
]


class State:
	var seats := [true, true, true, true]  ## Which colours are playing.
	var tokens_each := TOKENS
	var tokens := []  ## tokens[colour][i]: a position as above.
	var cut := [false, false, false, false]  ## Each colour has captured a rival token (may go in).
	var turn := 0
	var phase := ROLL
	var dice := 0  ## The throw being played (phase MOVE), else the last throw.
	var places := []  ## Colours in the order they finished.
	var rolls := []  ## Every throw so far, as [colour, value] (the roll history).
	var moves_played := 0
	var last_move := []  ## [colour, token, from, to] of the last move, or [].

	func copy() -> State:
		var s := State.new()
		s.seats = seats.duplicate()
		s.tokens_each = tokens_each
		s.tokens = tokens.duplicate(true)
		s.cut = cut.duplicate()
		s.turn = turn
		s.phase = phase
		s.dice = dice
		s.places = places.duplicate()
		s.rolls = rolls.duplicate(true)
		s.moves_played = moves_played
		s.last_move = last_move.duplicate()
		return s


## A new game. `seats`: which colours play (at least two); `first`: the colour that starts
## (chosen at random by the caller).
static func new_game(seats := [true, true, true, true], first := 0) -> State:
	var s := State.new()
	s.seats = seats.duplicate()
	for c in COLOURS:
		var row := []
		for i in TOKENS:
			row.append(YARD)
		s.tokens.append(row)
	s.turn = first if s.seats[clampi(first, 0, 3)] else next_colour(s, first)
	return s


## A throw of the two sticks, each showing 0 (blank) to 3: their sum, or 12 for two blanks.
static func throw_value(a: int, b: int) -> int:
	return a + b if a + b > 0 else 12


static func players(s: State) -> Array:
	var out := []
	for c in COLOURS:
		if s.seats[c]:
			out.append(c)
	return out


# ---------- Squares ----------

## Turns a cell `k` quarter turns clockwise about the centre (screen directions).
static func rot(c: Vector2i, k: int) -> Vector2i:
	for i in posmod(k, 4):
		c = Vector2i(6 - c.y, c.x)
	return c


## The grid cell of a token of `colour` at `pos`, or Vector2i(-1, -1) off the board.
static func cell(colour: int, pos: int) -> Vector2i:
	if pos < 0 or pos > HOME:
		return Vector2i(-1, -1)
	return rot(RED_ROUTE[pos], colour)


static func is_safe(c: Vector2i) -> bool:
	return SAFE.has(c)


## Where a token would go with a throw of `value`, or -2 if it can't move. Without a
## capture yet, a token on the outer ring keeps circling it (D99).
static func target(s: State, colour: int, token: int, value: int) -> int:
	var pos: int = s.tokens[colour][token]
	if pos == HOME:
		return -2
	if pos == YARD:
		return 0 if value == 1 else -2
	if pos < OUTER and not s.cut[colour]:
		return (pos + value) % OUTER
	var to := pos + value
	return to if to <= HOME else -2


# ---------- A turn ----------

## Plays a throw of `value` for the player to move. Afterwards the phase says what happens
## next: MOVE (pick a token: legal_moves), or ROLL (the turn passed, or they throw again).
## Returns "move", "again" (no move, but the throw earns another) or "pass" (no move).
static func roll(s: State, value: int) -> String:
	if s.phase != ROLL:
		return ""
	s.dice = value
	s.rolls.append([s.turn, value])
	if legal_moves(s).is_empty():
		if AGAIN.has(value):
			return "again"
		_pass_turn(s)
		return "pass"
	s.phase = MOVE
	return "move"


## The tokens the player to move may move with the throw (phase MOVE).
static func legal_moves(s: State) -> PackedInt32Array:
	var out := PackedInt32Array()
	if s.phase == OVER:
		return out
	for i in s.tokens_each:
		if target(s, s.turn, i, s.dice) != -2:
			out.append(i)
	return out


## Moves token `i` of the player to move by the throw. Returns what happened:
## {"from", "to", "captured": [[colour, token], ...], "home": bool, "again": bool,
## "finished": bool, "went_in": bool (the token moved from the outer ring inward)}.
static func move(s: State, i: int) -> Dictionary:
	var me := s.turn
	var from: int = s.tokens[me][i]
	var to := target(s, me, i, s.dice)
	s.tokens[me][i] = to
	var captured := []
	var at := cell(me, to)
	if to < HOME and not is_safe(at):
		for c in COLOURS:
			if c == me or not s.seats[c]:
				continue
			for t in s.tokens_each:
				var p: int = s.tokens[c][t]
				if p >= 0 and p < HOME and cell(c, p) == at:
					s.tokens[c][t] = YARD
					captured.append([c, t])
	if not captured.is_empty():
		s.cut[me] = true
	var home := to == HOME
	var finished := home and _all_home(s, me)
	if finished:
		s.places.append(me)
	s.moves_played += 1
	s.last_move = [me, i, from, to]
	var again := (AGAIN.has(s.dice) or not captured.is_empty()) and not finished
	if _unfinished(s).size() <= 1:
		for c: int in _unfinished(s):
			s.places.append(c)  # The last player left takes the last place.
		s.phase = OVER
	elif again:
		s.phase = ROLL
	else:
		_pass_turn(s)
	return {"from": from, "to": to, "captured": captured, "home": home, "again": again and s.phase != OVER,
		"finished": finished, "went_in": from >= 0 and from < OUTER and to >= OUTER}


static func _all_home(s: State, colour: int) -> bool:
	for t in s.tokens_each:
		if s.tokens[colour][t] != HOME:
			return false
	return true


static func _unfinished(s: State) -> Array:
	return players(s).filter(func(c: int) -> bool: return not s.places.has(c))


static func _pass_turn(s: State) -> void:
	s.turn = next_colour(s, s.turn)
	s.phase = ROLL


## The next colour clockwise that is playing and hasn't finished.
static func next_colour(s: State, from: int) -> int:
	for k in range(1, COLOURS + 1):
		var c := (from + k) % COLOURS
		if s.seats[c] and not s.places.has(c):
			return c
	return from


static func is_over(s: State) -> bool:
	return s.phase == OVER


static func winner(s: State) -> int:
	return s.places[0] if not s.places.is_empty() else -1


static func home_count(s: State, colour: int) -> int:
	var n := 0
	for t in s.tokens_each:
		if s.tokens[colour][t] == HOME:
			n += 1
	return n


## How many times each colour threw each value: counts[colour][THROWS.find(value)].
static func roll_counts(s: State) -> Array:
	var counts := []
	for c in COLOURS:
		counts.append([0, 0, 0, 0, 0, 0, 0])
	for r: Array in s.rolls:
		var k := THROWS.find(int(r[1]))
		if k >= 0:
			counts[int(r[0])][k] += 1
	return counts


# ---------- Saving ----------

static func to_dict(s: State) -> Dictionary:
	return {
		"game": "dayakattam", "seats": s.seats.duplicate(), "tokens": s.tokens.duplicate(true), "cut": s.cut.duplicate(),
		"turn": s.turn, "phase": s.phase, "dice": s.dice, "places": s.places.duplicate(),
		"rolls": s.rolls.duplicate(true), "moves_played": s.moves_played, "last_move": s.last_move.duplicate(),
	}


static func from_dict(d: Dictionary) -> State:
	var s := State.new()
	var seats: Array = d.get("seats", [true, true, true, true])
	var tokens: Array = d.get("tokens", [])
	var cut: Array = d.get("cut", [])
	s.seats = []
	s.cut = []
	for c in COLOURS:
		s.seats.append(bool(seats[c]) if c < seats.size() else false)
		s.cut.append(bool(cut[c]) if c < cut.size() else false)
		var row := []
		for t in TOKENS:
			var pos := YARD
			if c < tokens.size() and t < (tokens[c] as Array).size():
				pos = clampi(int(tokens[c][t]), YARD, HOME)
			row.append(pos)
		s.tokens.append(row)
	s.turn = clampi(int(d.get("turn", 0)), 0, 3)
	s.phase = str(d.get("phase", ROLL))
	if s.phase not in [ROLL, MOVE, OVER]:
		s.phase = ROLL
	s.dice = int(d.get("dice", 0))
	for c: Variant in d.get("places", []):
		s.places.append(int(c))
	for r: Variant in d.get("rolls", []):
		s.rolls.append([int(r[0]), int(r[1])])
	s.moves_played = int(d.get("moves_played", 0))
	for v: Variant in d.get("last_move", []):
		s.last_move.append(int(v))
	return s
