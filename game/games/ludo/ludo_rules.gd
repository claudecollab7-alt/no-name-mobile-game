class_name LudoRules
extends RefCounted
## Rules for Ludo (DISCUSSION.md section 34, D82–D87), classic, as played in India. Pure
## data, no screen code, and no dice: a roll comes in as a number, so the server can roll
## online and the tests can choose rolls.
##
## Colours (seats) clockwise: 0 red, 1 green, 2 yellow, 3 blue. Any seat may be empty
## (D84). Each player has 4 tokens (2 in Quick mode, D87).
##
## A token's position counts from its own start square:
##   -1        in the yard
##   0 .. 50   on the shared track (0 is its start square)
##   51 .. 55  in its own home column
##   56        home
## The shared track has 52 squares; colour c starts on track square 13 * c. Safe squares,
## where nobody can be captured: each start square and each star, 8 squares after a start.
##
## A turn: roll, then move one token by the roll. A 6 is needed to come out of the yard.
## Rolling a 6, capturing, or bringing a token home earns another roll; three 6s in a row
## end the turn and the third isn't played. If no token can move, the turn passes (after a
## 6 you still roll again). Landing on rival tokens (off the safe squares) sends every one
## of them home to its yard; your own tokens may share a square. A token needs the exact
## roll to reach home. The first player with every token home is 1st; the others play on
## for the places, and the game ends when one player is left.

const COLOURS := 4
const TRACK := 52
const HOME_COLUMN := 51  ## Positions 51..55 are the home column.
const HOME := 56
const YARD := -1
const STAR_OFFSET := 8  ## A star square sits this many squares after each start.

const ROLL := "roll"  ## Waiting for the player to move to roll.
const MOVE := "move"  ## Waiting for them to pick a token for the roll.
const OVER := "over"

const COLOUR_NAMES := ["Red", "Green", "Yellow", "Blue"]


class State:
	var seats := [true, true, true, true]  ## Which colours are playing.
	var tokens_each := 4
	var tokens := []  ## tokens[colour][i]: a position as above.
	var turn := 0  ## The colour whose turn it is.
	var phase := ROLL
	var dice := 0  ## The roll being played (phase MOVE), else the last roll.
	var sixes := 0  ## 6s rolled in a row this turn.
	var places := []  ## Colours in the order they finished.
	var rolls := []  ## Every roll so far, as [colour, value] (the roll history, D83).
	var moves_played := 0
	var last_move := []  ## [colour, token, from, to] of the last move, or [].

	func copy() -> State:
		var s := State.new()
		s.seats = seats.duplicate()
		s.tokens_each = tokens_each
		s.tokens = tokens.duplicate(true)
		s.turn = turn
		s.phase = phase
		s.dice = dice
		s.sixes = sixes
		s.places = places.duplicate()
		s.rolls = rolls.duplicate(true)
		s.moves_played = moves_played
		s.last_move = last_move.duplicate()
		return s


## A new game. `seats`: which colours play (at least two); `tokens_each`: 4, or 2 for
## Quick; `first`: the colour that starts (chosen at random by the caller).
static func new_game(seats := [true, true, true, true], tokens_each := 4, first := 0) -> State:
	var s := State.new()
	s.seats = seats.duplicate()
	s.tokens_each = clampi(tokens_each, 1, 4)
	for c in COLOURS:
		var row := []
		for i in s.tokens_each:
			row.append(YARD)
		s.tokens.append(row)
	s.turn = first if s.seats[clampi(first, 0, 3)] else next_colour(s, first)
	return s


static func players(s: State) -> Array:
	var out := []
	for c in COLOURS:
		if s.seats[c]:
			out.append(c)
	return out


# ---------- Squares ----------

## The shared-track square (0..51) of a token at position `pos`, or -1 off the track.
static func track_square(colour: int, pos: int) -> int:
	if pos < 0 or pos >= HOME_COLUMN:
		return -1
	return (colour * 13 + pos) % TRACK


static func is_safe(square: int) -> bool:
	return square >= 0 and (square % 13 == 0 or square % 13 == STAR_OFFSET)


## Where a token would go with a roll of `value`, or -2 if it can't move.
static func target(s: State, colour: int, token: int, value: int) -> int:
	var pos: int = s.tokens[colour][token]
	if pos == HOME:
		return -2
	if pos == YARD:
		return 0 if value == 6 else -2
	var to := pos + value
	return to if to <= HOME else -2


# ---------- A turn ----------

## Plays a roll of `value` (1..6) for the player to move. Afterwards the phase says what
## happens next: MOVE (pick a token: legal_moves), or ROLL (the turn passed, or they roll
## again). Returns "move", "again" (no move, but a 6: roll again), "pass" (no move) or
## "three" (three 6s: the turn is lost).
static func roll(s: State, value: int) -> String:
	if s.phase != ROLL:
		return ""
	s.dice = value
	s.rolls.append([s.turn, value])
	s.sixes = s.sixes + 1 if value == 6 else 0
	if s.sixes >= 3:
		_pass_turn(s)
		return "three"
	if legal_moves(s).is_empty():
		if value == 6:
			return "again"  # Still their roll.
		_pass_turn(s)
		return "pass"
	s.phase = MOVE
	return "move"


## The tokens the player to move may move with the roll (phase MOVE).
static func legal_moves(s: State) -> PackedInt32Array:
	var out := PackedInt32Array()
	if s.phase == OVER:
		return out
	for i in s.tokens_each:
		if target(s, s.turn, i, s.dice) != -2:
			out.append(i)
	return out


## Moves token `i` of the player to move by the roll. Returns what happened:
## {"from", "to", "captured": [[colour, token], ...], "home": bool, "again": bool,
## "finished": bool}. The caller checks the move is legal (legal_moves).
static func move(s: State, i: int) -> Dictionary:
	var me := s.turn
	var from: int = s.tokens[me][i]
	var to := target(s, me, i, s.dice)
	s.tokens[me][i] = to
	var captured := []
	var square := track_square(me, to)
	if square >= 0 and not is_safe(square):
		for c in COLOURS:
			if c == me or not s.seats[c]:
				continue
			for t in s.tokens_each:
				if track_square(c, s.tokens[c][t]) == square:
					s.tokens[c][t] = YARD
					captured.append([c, t])
	var home := to == HOME
	var finished := home and _all_home(s, me)
	if finished:
		s.places.append(me)
	s.moves_played += 1
	s.last_move = [me, i, from, to]
	var again := (s.dice == 6 or not captured.is_empty() or home) and not finished
	if _unfinished(s).size() <= 1:
		for c: int in _unfinished(s):
			s.places.append(c)  # The last player left takes the last place.
		s.phase = OVER
	elif again:
		s.phase = ROLL  # Another roll; a run of 6s carries on.
	else:
		_pass_turn(s)
	return {"from": from, "to": to, "captured": captured, "home": home, "again": again and s.phase != OVER, "finished": finished}


static func _all_home(s: State, colour: int) -> bool:
	for t in s.tokens_each:
		if s.tokens[colour][t] != HOME:
			return false
	return true


static func _unfinished(s: State) -> Array:
	return players(s).filter(func(c: int) -> bool: return not s.places.has(c))


static func _pass_turn(s: State) -> void:
	s.sixes = 0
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


## The colour in 1st place, or -1 while the game goes on.
static func winner(s: State) -> int:
	return s.places[0] if not s.places.is_empty() else -1


## Tokens home for a colour.
static func home_count(s: State, colour: int) -> int:
	var n := 0
	for t in s.tokens_each:
		if s.tokens[colour][t] == HOME:
			n += 1
	return n


## How many times each colour rolled each number: counts[colour][value - 1].
static func roll_counts(s: State) -> Array:
	var counts := []
	for c in COLOURS:
		counts.append([0, 0, 0, 0, 0, 0])
	for r: Array in s.rolls:
		counts[int(r[0])][int(r[1]) - 1] += 1
	return counts


# ---------- Saving ----------

static func to_dict(s: State) -> Dictionary:
	return {
		"game": "ludo", "seats": s.seats.duplicate(), "tokens_each": s.tokens_each, "tokens": s.tokens.duplicate(true),
		"turn": s.turn, "phase": s.phase, "dice": s.dice, "sixes": s.sixes, "places": s.places.duplicate(),
		"rolls": s.rolls.duplicate(true), "moves_played": s.moves_played, "last_move": s.last_move.duplicate(),
	}


static func from_dict(d: Dictionary) -> State:
	var s := State.new()
	var seats: Array = d.get("seats", [true, true, true, true])
	s.seats = []
	for c in COLOURS:
		s.seats.append(bool(seats[c]) if c < seats.size() else false)
	s.tokens_each = clampi(int(d.get("tokens_each", 4)), 1, 4)
	var tokens: Array = d.get("tokens", [])
	for c in COLOURS:
		var row := []
		for t in s.tokens_each:
			var pos := YARD
			if c < tokens.size() and t < (tokens[c] as Array).size():
				pos = clampi(int(tokens[c][t]), YARD, HOME)
			row.append(pos)
		s.tokens.append(row)
	s.turn = clampi(int(d.get("turn", 0)), 0, 3)
	s.phase = str(d.get("phase", ROLL))
	if s.phase not in [ROLL, MOVE, OVER]:
		s.phase = ROLL
	s.dice = clampi(int(d.get("dice", 0)), 0, 6)
	s.sixes = int(d.get("sixes", 0))
	for c: Variant in d.get("places", []):
		s.places.append(int(c))
	for r: Variant in d.get("rolls", []):
		s.rolls.append([int(r[0]), int(r[1])])
	s.moves_played = int(d.get("moves_played", 0))
	for v: Variant in d.get("last_move", []):
		s.last_move.append(int(v))
	return s
