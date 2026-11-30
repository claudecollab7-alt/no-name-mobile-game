class_name SnakesRules
extends RefCounted
## Rules for Snakes and Ladders and Paramapadham (DISCUSSION.md section 35, D91–D95). Pure
## data, no screen code, and no dice: a roll comes in as a number, so the server can roll
## online and the tests can choose rolls (as in Ludo).
##
## Up to four colours (seats) take turns clockwise: 0 red, 1 green, 2 yellow, 3 blue; any
## may be empty. Each has one token. Its position is a square number, 1 to the board's
## last; 0 is off the board, before square 1.
##
## A turn: roll and move that many squares. A ladder's foot lifts the token to its top; a
## snake's head takes it down to its tail. Tokens share squares; nobody is captured.
## A 6 earns another roll; three 6s in a row end the turn and the third isn't played (D93).
## The classic board starts straight away; on Paramapadham a token waits off the board
## until it rolls a 1, then enters on square 1 (D94). The last square needs the exact
## number: a bigger roll goes to the end and back by the extra, and the square it lands on
## still counts (D92). The first to the last square is 1st; the others play on for the
## places, and the game ends when one player is left.

const COLOURS := 4
const ROLL := "roll"
const OVER := "over"
const COLOUR_NAMES := ["Red", "Green", "Yellow", "Blue"]

const CLASSIC := "classic"
const PARAMAPADHAM := "paramapadham"

## The boards. jumps: {from: [to, name]}; a ladder goes up, a snake down. Layouts are our
## own (not copied from any published board), balanced by tools/snakes_sim.gd.
const BOARDS := {
	CLASSIC: {
		"title": "Classic", "squares": 100, "cols": 10, "rows": 10, "start_on": 0,
		"jumps": {
			3: [22, ""], 8: [30, ""], 21: [42, ""], 28: [55, ""], 36: [44, ""],
			51: [67, ""], 58: [77, ""], 71: [91, ""], 80: [96, ""],
			17: [6, ""], 32: [10, ""], 48: [26, ""], 57: [40, ""], 62: [19, ""],
			64: [45, ""], 87: [56, ""], 93: [84, ""], 98: [79, ""],
		},
	},
	PARAMAPADHAM: {
		"title": "Paramapadham", "squares": 132, "cols": 12, "rows": 11, "start_on": 1,
		"jumps": {
			5: [27, "Kindness"], 12: [38, "Truth"], 20: [43, "Patience"], 33: [58, "Generosity"],
			41: [64, "Devotion"], 50: [79, "Humility"], 66: [88, "Courage"], 75: [101, "Gratitude"],
			86: [109, "Honesty"], 97: [118, "Wisdom"], 106: [125, "Faith"], 110: [126, "Peace"],
			18: [3, "Anger"], 31: [9, "Greed"], 47: [22, "Envy"], 55: [35, "Lies"], 62: [40, "Laziness"],
			71: [46, "Cruelty"], 83: [61, "Selfishness"], 92: [68, "Theft"], 104: [85, "Gossip"],
			115: [94, "Vanity"], 122: [103, "Hatred"], 100: [74, "Deceit"], 131: [108, "Pride"],
		},
	},
}


class State:
	var board := CLASSIC
	var seats := [true, true, true, true]  ## Which colours are playing.
	var pos := [0, 0, 0, 0]  ## Each colour's square (0: off the board).
	var turn := 0  ## The colour whose turn it is.
	var phase := ROLL
	var dice := 0  ## The last roll.
	var sixes := 0  ## 6s rolled in a row this turn.
	var places := []  ## Colours in the order they finished.
	var rolls := []  ## Every roll so far, as [colour, value] (the roll history).
	var moves_played := 0
	var last_move := []  ## [colour, from, square reached, to] of the last move, or [].

	func copy() -> State:
		var s := State.new()
		s.board = board
		s.seats = seats.duplicate()
		s.pos = pos.duplicate()
		s.turn = turn
		s.phase = phase
		s.dice = dice
		s.sixes = sixes
		s.places = places.duplicate()
		s.rolls = rolls.duplicate(true)
		s.moves_played = moves_played
		s.last_move = last_move.duplicate()
		return s


## A new game on `board` with `seats` playing (at least two); `first` starts (chosen at
## random by the caller).
static func new_game(board := CLASSIC, seats := [true, true, true, true], first := 0) -> State:
	var s := State.new()
	s.board = board if BOARDS.has(board) else CLASSIC
	s.seats = seats.duplicate()
	s.turn = first if s.seats[clampi(first, 0, 3)] else next_colour(s, first)
	return s


static func info(board: String) -> Dictionary:
	return BOARDS.get(board, BOARDS[CLASSIC])


static func last_square(s: State) -> int:
	return int(info(s.board)["squares"])


static func players(s: State) -> Array:
	var out := []
	for c in COLOURS:
		if s.seats[c]:
			out.append(c)
	return out


## Where a ladder or snake starting on `square` leads, or `square` if none.
static func jump(board: String, square: int) -> int:
	var j: Variant = (info(board)["jumps"] as Dictionary).get(square)
	return int(j[0]) if j != null else square


## The name on a ladder or snake starting on `square` (Paramapadham), or "".
static func jump_name(board: String, square: int) -> String:
	var j: Variant = (info(board)["jumps"] as Dictionary).get(square)
	return str(j[1]) if j != null else ""


## Where a token on `from` stops with a roll of `value`, before any ladder or snake:
## the exact roll reaches the end, a bigger one bounces back by the extra.
static func step_to(board: String, from: int, value: int) -> int:
	var last := int(info(board)["squares"])
	var to := from + value
	return last - (to - last) if to > last else to


## Plays a roll of `value` (1..6) for the player to move. Returns what happened:
## {"result": "move", "wait" (Paramapadham, not a 1 yet) or "three" (three 6s: the turn
## is lost); "from", "reached" (the square the count stopped on), "to" (after any ladder
## or snake), "jump": "ladder", "snake" or "", "bounced": bool, "again": bool (rolls
## again), "finished": bool}.
static func roll(s: State, value: int) -> Dictionary:
	var me := s.turn
	var from: int = s.pos[me]
	var out := {"result": "move", "from": from, "reached": from, "to": from, "jump": "", "bounced": false, "again": false, "finished": false}
	if s.phase != ROLL:
		out["result"] = ""
		return out
	s.dice = value
	s.rolls.append([me, value])
	s.sixes = s.sixes + 1 if value == 6 else 0
	if s.sixes >= 3:
		_pass_turn(s)
		out["result"] = "three"
		return out
	if from == 0 and int(info(s.board)["start_on"]) > 0 and value != int(info(s.board)["start_on"]):
		out["result"] = "wait"  # Paramapadham: off the board until a 1.
		out["again"] = value == 6
		if not out["again"]:
			_pass_turn(s)
		return out
	var reached := step_to(s.board, from, value)
	var to := jump(s.board, reached)
	s.pos[me] = to
	s.moves_played += 1
	s.last_move = [me, from, reached, to]
	out["reached"] = reached
	out["to"] = to
	out["bounced"] = from + value > last_square(s)
	out["jump"] = "" if to == reached else ("ladder" if to > reached else "snake")
	var finished := to == last_square(s)
	out["finished"] = finished
	if finished:
		s.places.append(me)
	if _unfinished(s).size() <= 1:
		for c: int in _unfinished(s):
			s.places.append(c)  # The last player left takes the last place.
		s.phase = OVER
	elif value == 6 and not finished:
		out["again"] = true  # Another roll; a run of 6s carries on.
	else:
		_pass_turn(s)
	return out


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


## How many times each colour rolled each number: counts[colour][value - 1].
static func roll_counts(s: State) -> Array:
	var counts := []
	for c in COLOURS:
		counts.append([0, 0, 0, 0, 0, 0])
	for r: Array in s.rolls:
		counts[int(r[0])][int(r[1]) - 1] += 1
	return counts


## Where square `n` sits on its board: Vector2i(column from the left, row from the bottom).
## Square 1 is bottom left; the rows wind back and forth up the board.
static func cell_of(board: String, n: int) -> Vector2i:
	var cols := int(info(board)["cols"])
	var row := (n - 1) / cols
	var k := (n - 1) % cols
	return Vector2i(k if row % 2 == 0 else cols - 1 - k, row)


# ---------- Saving ----------

static func to_dict(s: State) -> Dictionary:
	return {
		"game": "snakes", "board": s.board, "seats": s.seats.duplicate(), "pos": s.pos.duplicate(),
		"turn": s.turn, "phase": s.phase, "dice": s.dice, "sixes": s.sixes, "places": s.places.duplicate(),
		"rolls": s.rolls.duplicate(true), "moves_played": s.moves_played, "last_move": s.last_move.duplicate(),
	}


static func from_dict(d: Dictionary) -> State:
	var s := State.new()
	s.board = str(d.get("board", CLASSIC))
	if not BOARDS.has(s.board):
		s.board = CLASSIC
	var seats: Array = d.get("seats", [true, true, true, true])
	var pos: Array = d.get("pos", [])
	s.seats = []
	s.pos = []
	for c in COLOURS:
		s.seats.append(bool(seats[c]) if c < seats.size() else false)
		s.pos.append(clampi(int(pos[c]), 0, int(info(s.board)["squares"])) if c < pos.size() else 0)
	s.turn = clampi(int(d.get("turn", 0)), 0, 3)
	s.phase = OVER if str(d.get("phase", ROLL)) == OVER else ROLL
	s.dice = int(d.get("dice", 0))
	s.sixes = int(d.get("sixes", 0))
	for c: Variant in d.get("places", []):
		s.places.append(int(c))
	for r: Variant in d.get("rolls", []):
		s.rolls.append([int(r[0]), int(r[1])])
	s.moves_played = int(d.get("moves_played", 0))
	for v: Variant in d.get("last_move", []):
		s.last_move.append(int(v))
	return s
