class_name PachisiRules
extends RefCounted
## Rules for Pachisi (DISCUSSION.md section 42, D120–D124): India's race game on a cross
## of four arms round the Charkoni, with six cowrie shells. Pure data, no screen code, and
## no shells: a throw comes in as a number (the screen or the server throws the shells), so
## the server can throw online and the tests can choose throws. The shape of the API
## follows Ludo's and Dayakattam's rules, so the board, the computer and the screens can too.
##
## Colours (seats) from the bottom, clockwise round the board: 0 red (bottom), 1 yellow
## (left), 2 green (top), 3 black (right). In a Partners game (D121) red and green play
## against yellow and black, partners sitting opposite, and all four seats play. Alone,
## any seat may be empty. Turns pass to the right, anticlockwise, as the pieces go:
## red, black, green, yellow.
##
## The board is a 19 by 19 grid, (0, 0) top left: each arm is three columns of eight
## squares, and the Charkoni is the 3 by 3 middle. A piece's position counts along its
## own route (84 steps, the step out of the Charkoni included):
##   -1        in the Charkoni, not yet out (or sent back)
##   0 .. 6    down the middle column of its own arm
##   7         the end of that column (a castle)
##   8 .. 74   anticlockwise round the outer columns of all four arms
##   75        the end of its own middle column again
##   76 .. 82  up the middle column
##   83        home in the Charkoni
## The outer columns and the ends of the middle columns form one shared loop of 68 squares;
## a middle column is used only by its own colour.
##
## A turn: throw the shells, then move one of your own pieces by the throw (D124), or pass.
## Six cowries: none mouth up is 25, one is 10, two to six count as themselves (D122). A 6,
## 10 or 25 is a grace and earns another throw. Each player's first throw brings their
## first piece out, that many steps from the Charkoni; after that only a grace brings a
## piece out, onto the first square of its column (D123). Landing on rival pieces off a
## castle sends them all back to the Charkoni and earns another throw; no piece may stop on
## a castle held by a rival. Home needs the exact throw; no throw is 1, so a piece one step
## short goes home with any grace. A throw no piece can use is lost (a grace still throws
## again).
##
## Partners: a player whose pieces are all home stops throwing, and the first team with
## all eight home wins. Alone: the first player home is 1st and the others play on for the
## places, as in Ludo.

const COLOURS := 4
const TOKENS := 4
const SIZE := 19  ## Grid squares across.
const LOOP := 68  ## The shared outer loop.
const TIP := 7  ## The end of a piece's own middle column, on the way out.
const BACK := 75  ## The same square on the way back.
const HOME := 83
const CHARKONI := -1

const ROLL := "roll"  ## Waiting for the player to move to throw.
const MOVE := "move"  ## Waiting for them to pick a piece for the throw (or pass).
const OVER := "over"

const COLOUR_NAMES := ["Red", "Yellow", "Green", "Black"]
const TEAM_NAMES := ["Red and Green", "Yellow and Black"]
const THROWS := [2, 3, 4, 5, 6, 10, 25]  ## Every throw six cowries can make.
const GRACES := [6, 10, 25]  ## Throws that earn another and can bring a piece out.
## Ways six fair shells fall with 0..6 mouths up, out of 64.
const WAYS := [1, 6, 15, 20, 15, 6, 1]

static var _route := []  ## Red's route as grid cells, built once.
static var _castles := {}


class State:
	var partners := true  ## Two teams of two (D121), or each player alone.
	var seats := [true, true, true, true]  ## Which colours are playing.
	var tokens_each := TOKENS
	var tokens := []  ## tokens[colour][i]: a position as above.
	var started := [false, false, false, false]  ## Each colour has had its first throw.
	var turn := 0
	var phase := ROLL
	var dice := 0  ## The throw being played (phase MOVE), else the last throw.
	var places := []  ## Colours in the order they got all their pieces home.
	var team_won := -1  ## Partners: the winning team (0 red and green, 1 yellow and black).
	var rolls := []  ## Every throw so far, as [colour, value] (the throw history).
	var moves_played := 0
	var last_move := []  ## [colour, token, from, to] of the last move, or [].

	func copy() -> State:
		var s := State.new()
		s.partners = partners
		s.seats = seats.duplicate()
		s.tokens_each = tokens_each
		s.tokens = tokens.duplicate(true)
		s.started = started.duplicate()
		s.turn = turn
		s.phase = phase
		s.dice = dice
		s.places = places.duplicate()
		s.team_won = team_won
		s.rolls = rolls.duplicate(true)
		s.moves_played = moves_played
		s.last_move = last_move.duplicate()
		return s


## A new game. `partners`: two teams, all four seats playing; else `seats` says which
## colours play (at least two). `first`: the colour that starts (chosen at random by the
## caller). `tokens_each`: 4, or fewer for a shorter game.
static func new_game(partners := true, seats := [true, true, true, true], first := 0, tokens_each := TOKENS) -> State:
	var s := State.new()
	s.partners = partners
	s.seats = [true, true, true, true] if partners else seats.duplicate()
	s.tokens_each = clampi(tokens_each, 1, TOKENS)
	for c in COLOURS:
		var row := []
		for i in TOKENS:
			row.append(CHARKONI if i < s.tokens_each else HOME)
		s.tokens.append(row)
	s.turn = first if s.seats[clampi(first, 0, 3)] else next_colour(s, first)
	return s


## The throw when `up` of the six shells land mouth up.
static func shells_value(up: int) -> int:
	return 25 if up == 0 else (10 if up == 1 else clampi(up, 2, 6))


## The chance of each throw, out of 64.
static func ways(value: int) -> int:
	match value:
		25: return WAYS[0]
		10: return WAYS[1]
	return WAYS[value] if value >= 2 and value <= 6 else 0


static func is_grace(value: int) -> bool:
	return GRACES.has(value)


static func players(s: State) -> Array:
	var out := []
	for c in COLOURS:
		if s.seats[c]:
			out.append(c)
	return out


static func team(colour: int) -> int:
	return colour % 2


static func partner(colour: int) -> int:
	return (colour + 2) % 4


## Whether colours `a` and `b` are rivals: different teams in Partners, different colours alone.
static func rivals(s: State, a: int, b: int) -> bool:
	if a == b:
		return false
	return team(a) != team(b) if s.partners else true


# ---------- Squares ----------

## Red's route: down the middle column of the bottom arm, round the loop anticlockwise
## (on screen: right, then up), back to the end of the column and up it, then home.
static func route() -> Array:
	if _route.is_empty():
		var loop := loop_cells()
		for y in range(11, 18):
			_route.append(Vector2i(9, y))
		_route.append_array(loop)
		_route.append(loop[0])
		for y in range(17, 10, -1):
			_route.append(Vector2i(9, y))
		_route.append(Vector2i(9, 9))
	return _route


## The shared loop of 68 squares, from the end of the bottom arm's middle column,
## anticlockwise on screen. Each arm gives its two outer columns and the end square between
## them; from one arm to the next the way cuts across the corner of the Charkoni.
static func loop_cells() -> Array:
	var out := []
	for k in 4:
		var arm := [Vector2i(9, 18)]
		for y in range(18, 10, -1):
			arm.append(Vector2i(10, y))  # Up the right-hand column of the bottom arm...
		for x in range(11, 19):
			arm.append(Vector2i(x, 10))  # ...then out along the lower row of the right arm.
		for c: Vector2i in arm:
			out.append(rot(c, -k))
		# The right arm's end square starts the next quarter, turned.
	return out


## Turns a cell `k` quarter turns clockwise about the centre (screen directions).
static func rot(c: Vector2i, k: int) -> Vector2i:
	for i in posmod(k, 4):
		c = Vector2i(SIZE - 1 - c.y, c.x)
	return c


## The grid cell of a piece of `colour` at `pos`, or Vector2i(-1, -1) in the Charkoni
## before it comes out. Home is the centre square.
static func cell(colour: int, pos: int) -> Vector2i:
	if pos < 0 or pos > HOME:
		return Vector2i(-1, -1)
	return rot(route()[pos], colour)


## The castles: the end of each middle column, and the fourth square from the end of
## every outer column.
static func is_castle(c: Vector2i) -> bool:
	if _castles.is_empty():
		for k in 4:
			for q: Vector2i in [Vector2i(9, 18), Vector2i(8, 15), Vector2i(10, 15)]:
				_castles[rot(q, k)] = true
	return _castles.has(c)


## Whether a rival of `colour` has a piece on cell `at`.
static func rival_at(s: State, colour: int, at: Vector2i) -> bool:
	for c in COLOURS:
		if not s.seats[c] or not rivals(s, colour, c):
			continue
		for t in s.tokens_each:
			var p: int = s.tokens[c][t]
			if p >= 0 and p < HOME and cell(c, p) == at:
				return true
	return false


## Where a piece would go with a throw of `value`, or -2 if it can't move.
static func target(s: State, colour: int, token: int, value: int) -> int:
	var pos: int = s.tokens[colour][token]
	if pos == HOME:
		return -2
	var to: int
	if pos == CHARKONI:
		if not s.started[colour]:
			to = value - 1  # The first throw brings the first piece out (D123).
		elif is_grace(value):
			to = 0
		else:
			return -2
	elif pos == HOME - 1:
		to = HOME if is_grace(value) else -2  # No throw is 1: a grace takes it home.
	else:
		to = pos + value
	if to > HOME:
		return -2
	if to < HOME:
		var at := cell(colour, to)
		if is_castle(at) and rival_at(s, colour, at):
			return -2
	return to


# ---------- A turn ----------

## Plays a throw of `value` for the player to move. Afterwards the phase says what happens
## next: MOVE (pick a piece: legal_moves, or pass), or ROLL (the turn passed, or they throw
## again). Returns "move", "again" (no move, but a grace throws again) or "pass" (no move).
static func roll(s: State, value: int) -> String:
	if s.phase != ROLL:
		return ""
	s.dice = value
	s.rolls.append([s.turn, value])
	if legal_moves(s).is_empty():
		s.started[s.turn] = true
		if is_grace(value):
			return "again"
		_pass_turn(s)
		return "pass"
	s.phase = MOVE
	return "move"


## The pieces the player to move may move with the throw (phase MOVE). Pieces still in
## the Charkoni all go to the same square, so only the first of them is listed.
static func legal_moves(s: State) -> PackedInt32Array:
	var out := PackedInt32Array()
	if s.phase == OVER:
		return out
	var waiting := false
	for i in s.tokens_each:
		if s.tokens[s.turn][i] == CHARKONI:
			if waiting:
				continue
			waiting = true
		if target(s, s.turn, i, s.dice) != -2:
			out.append(i)
	return out


## Declines to move (phase MOVE). A grace still earns another throw. Returns whether the
## player throws again.
static func pass_throw(s: State) -> bool:
	if s.phase != MOVE:
		return false
	s.started[s.turn] = true
	if is_grace(s.dice):
		s.phase = ROLL
		return true
	_pass_turn(s)
	return false


## Moves piece `i` of the player to move by the throw. Returns what happened:
## {"from", "to", "captured": [[colour, token], ...], "home": bool, "again": bool,
## "finished": bool, "came_out": bool}.
static func move(s: State, i: int) -> Dictionary:
	var me := s.turn
	var from: int = s.tokens[me][i]
	var to := target(s, me, i, s.dice)
	s.tokens[me][i] = to
	s.started[me] = true
	var captured := []
	if to < HOME:
		var at := cell(me, to)
		if not is_castle(at):
			for c in COLOURS:
				if not s.seats[c] or not rivals(s, me, c):
					continue
				for t in s.tokens_each:
					var p: int = s.tokens[c][t]
					if p >= 0 and p < HOME and cell(c, p) == at:
						s.tokens[c][t] = CHARKONI
						captured.append([c, t])
	var home := to == HOME
	var finished := home and all_home(s, me)
	if finished:
		s.places.append(me)
	s.moves_played += 1
	s.last_move = [me, i, from, to]
	var again := (is_grace(s.dice) or not captured.is_empty()) and not finished
	_check_end(s)
	if s.phase != OVER:
		if again:
			s.phase = ROLL
		else:
			_pass_turn(s)
	return {"from": from, "to": to, "captured": captured, "home": home, "again": again and s.phase != OVER,
		"finished": finished, "came_out": from == CHARKONI}


static func _check_end(s: State) -> void:
	if s.partners:
		for c: int in s.places:
			if s.places.has(partner(c)):
				s.team_won = team(c)
				s.phase = OVER
				return
		return
	var left := _unfinished(s)
	if left.size() <= 1:
		for c: int in left:
			s.places.append(c)  # The last player left takes the last place.
		s.phase = OVER


static func all_home(s: State, colour: int) -> bool:
	for t in s.tokens_each:
		if s.tokens[colour][t] != HOME:
			return false
	return true


static func _unfinished(s: State) -> Array:
	return players(s).filter(func(c: int) -> bool: return not s.places.has(c))


static func _pass_turn(s: State) -> void:
	s.turn = next_colour(s, s.turn)
	s.phase = ROLL


## The next colour to the right (anticlockwise) that is playing and hasn't finished.
static func next_colour(s: State, from: int) -> int:
	for k in range(1, COLOURS + 1):
		var c := posmod(from - k, COLOURS)
		if s.seats[c] and not s.places.has(c):
			return c
	return from


static func is_over(s: State) -> bool:
	return s.phase == OVER


## Alone: the colour placed 1st. Partners: the first of the winning team home. -1 while
## the game goes on.
static func winner(s: State) -> int:
	if s.phase != OVER or s.places.is_empty():
		return -1
	if s.partners:
		for c: int in s.places:
			if team(c) == s.team_won:
				return c
	return s.places[0]


## Whether `colour` won: its team in Partners, 1st place alone.
static func has_won(s: State, colour: int) -> bool:
	if s.phase != OVER:
		return false
	return team(colour) == s.team_won if s.partners else winner(s) == colour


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
		"game": "pachisi", "partners": s.partners, "seats": s.seats.duplicate(), "tokens_each": s.tokens_each,
		"tokens": s.tokens.duplicate(true), "started": s.started.duplicate(), "turn": s.turn, "phase": s.phase,
		"dice": s.dice, "places": s.places.duplicate(), "team_won": s.team_won, "rolls": s.rolls.duplicate(true),
		"moves_played": s.moves_played, "last_move": s.last_move.duplicate(),
	}


static func from_dict(d: Dictionary) -> State:
	var s := State.new()
	s.partners = bool(d.get("partners", true))
	var seats: Array = d.get("seats", [true, true, true, true])
	var tokens: Array = d.get("tokens", [])
	var started: Array = d.get("started", [])
	s.tokens_each = clampi(int(d.get("tokens_each", TOKENS)), 1, TOKENS)
	s.seats = []
	s.started = []
	for c in COLOURS:
		s.seats.append(bool(seats[c]) if c < seats.size() else false)
		s.started.append(bool(started[c]) if c < started.size() else false)
		var row := []
		for t in TOKENS:
			var pos := CHARKONI if t < s.tokens_each else HOME
			if c < tokens.size() and t < (tokens[c] as Array).size():
				pos = clampi(int(tokens[c][t]), CHARKONI, HOME)
			row.append(pos)
		s.tokens.append(row)
	if s.partners:
		s.seats = [true, true, true, true]
	s.turn = clampi(int(d.get("turn", 0)), 0, 3)
	s.phase = str(d.get("phase", ROLL))
	if s.phase not in [ROLL, MOVE, OVER]:
		s.phase = ROLL
	s.dice = int(d.get("dice", 0))
	for c: Variant in d.get("places", []):
		s.places.append(int(c))
	s.team_won = int(d.get("team_won", -1))
	for r: Variant in d.get("rolls", []):
		s.rolls.append([int(r[0]), int(r[1])])
	s.moves_played = int(d.get("moves_played", 0))
	for v: Variant in d.get("last_move", []):
		s.last_move.append(int(v))
	return s
