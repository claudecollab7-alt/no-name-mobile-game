class_name LudoOpponent
extends RefCounted
## Computer opponent for Ludo (DISCUSSION.md section 34). With dice, luck decides more
## than in the other games, so the levels differ in how well they choose among the moves
## a roll allows (D71: strong but beatable):
##   easy    plays like a beginner: takes a capture or brings a token out when it sees
##           one, otherwise moves any token, and often just moves any token at all.
##   medium  scores the position after each move: progress, safety, the chance of being
##           captured before its next turn, and the rivals' tokens; an extra roll counts.
##   hard    looks a roll ahead as well: for each move, every roll the next player might
##           make and their best answer to it (or its own extra roll, when it earns one).
## Rolls are chosen by the game, never here. Thread-safe: it only reads the State given.

const L := preload("res://games/ludo/ludo_rules.gd")

## Scoring, for one token. Tune with tools/ludo_ladder.gd.
const WEIGHTS := {
	"out": 14.0,  ## on the board at all
	"step": 1.0,  ## per square it has come
	"column": 18.0,  ## in its home column, where nobody can capture it
	"home": 20.0,  ## home (on top of the column)
	"safe": 5.0,  ## on a start square or a star
	"risk": 1.0,  ## times the chance of being captured before its next turn
	"again": 9.0,  ## an extra roll (medium; hard plays the roll out)
	"rivals": 0.9,  ## how much the rivals' tokens count against its own
}

const LEVELS := {
	"easy": {"look": 0, "slip": 0.3},
	"medium": {"look": 1, "slip": 0.3},
	"hard": {"look": 2, "slip": 0.0},
}

var tuning := {}  ## Overrides for WEIGHTS (ladder experiments).
var _w := WEIGHTS
var _rng := RandomNumberGenerator.new()


func _init(seed_value := 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## The token to move for the player to move (phase MOVE), or -1 if none can move.
func choose_token(s: L.State, level: String) -> int:
	var moves := L.legal_moves(s)
	if moves.is_empty():
		return -1
	if moves.size() == 1:
		return moves[0]
	_w = WEIGHTS.merged(tuning, true)
	var cfg: Dictionary = LEVELS.get(level, LEVELS["medium"])
	if _rng.randf() < float(cfg["slip"]):
		return moves[_rng.randi_range(0, moves.size() - 1)]
	match int(cfg["look"]):
		0:
			return _beginner(s, moves)
		1:
			return _best(s, moves, false)
		_:
			return _best(s, moves, true)


## A beginner's move: a capture, else coming out, else reaching home, else any token.
func _beginner(s: L.State, moves: PackedInt32Array) -> int:
	for want: String in ["capture", "out", "home"]:
		var pool := []
		for t in moves:
			var c := s.copy()
			var from: int = c.tokens[c.turn][t]
			var r := L.move(c, t)
			if (want == "capture" and not r["captured"].is_empty()) or (want == "out" and from == L.YARD) or (want == "home" and r["home"]):
				pool.append(t)
		if not pool.is_empty():
			return pool[_rng.randi_range(0, pool.size() - 1)]
	return moves[_rng.randi_range(0, moves.size() - 1)]


## The move with the best score; ties go to the token furthest along.
func _best(s: L.State, moves: PackedInt32Array, look: bool) -> int:
	var me := s.turn
	var best := -1
	var best_score := -INF
	for t in moves:
		var c := s.copy()
		var r := L.move(c, t)
		var score: float = _ahead(c, me) if look and not L.is_over(c) else evaluate(c, me) + (_w["again"] if r["again"] else 0.0)
		score += s.tokens[me][t] * 0.001
		if score > best_score:
			best_score = score
			best = t
	return best


## Hard's look ahead: the average over the next roll of the position after the best
## answer to it (the next player's, judged by their own score, or its own extra roll).
func _ahead(s: L.State, me: int) -> float:
	var total := 0.0
	var who := s.turn
	for v in range(1, 7):
		var c := s.copy()
		if L.roll(c, v) == "move":
			var pick := -1
			var pick_score := -INF
			for t in L.legal_moves(c):
				var d := c.copy()
				var r := L.move(d, t)
				var sc: float = evaluate(d, who) + (_w["again"] if r["again"] else 0.0)
				if sc > pick_score:
					pick_score = sc
					pick = t
			L.move(c, pick)
		total += evaluate(c, me)
	return total / 6.0


## How good the position is for `me`: its tokens' worth less the rivals'.
func evaluate(s: L.State, me: int) -> float:
	var mine := 0.0
	var theirs := 0.0
	var rivals := 0
	for c in L.COLOURS:
		if not s.seats[c]:
			continue
		var worth := 0.0
		for t in s.tokens_each:
			worth += token_worth(s, c, t)
		if c == me:
			mine = worth
		else:
			theirs += worth
			rivals += 1
	if rivals > 0:
		theirs /= rivals
	return mine - _w["rivals"] * theirs


## One token's worth: how far it has come and how safe it is, less what it would lose
## times the chance of being captured before its owner's next turn.
func token_worth(s: L.State, colour: int, t: int) -> float:
	var pos: int = s.tokens[colour][t]
	if pos == L.YARD:
		return 0.0
	var worth: float = _w["out"] + (pos + 1) * _w["step"]
	if pos >= L.HOME_COLUMN:
		return worth + _w["column"] + (_w["home"] if pos == L.HOME else 0.0)
	var sq := L.track_square(colour, pos)
	if L.is_safe(sq):
		return worth + _w["safe"]
	return worth - worth * _w["risk"] * danger(s, colour, sq)


## The chance a rival lands on track square `sq` before `colour` moves again: each rival
## token 1 to 6 squares behind hits it with one roll in six, 7 to 12 behind with a 6 and
## then the rest (one in 36). Rivals don't always take the chance, so this is an upper guess.
static func danger(s: L.State, colour: int, sq: int) -> float:
	var miss := 1.0
	for r in L.COLOURS:
		if r == colour or not s.seats[r] or s.places.has(r):
			continue
		for t in s.tokens_each:
			var q: int = s.tokens[r][t]
			if q == L.YARD or q >= L.HOME_COLUMN:
				continue
			var d := posmod(sq - L.track_square(r, q), L.TRACK)
			if d == 0 or q + d > L.HOME_COLUMN - 1:
				continue  # It would turn off into its own column first.
			if d <= 6:
				miss *= 5.0 / 6.0
			elif d <= 12:
				miss *= 35.0 / 36.0
	return 1.0 - miss
