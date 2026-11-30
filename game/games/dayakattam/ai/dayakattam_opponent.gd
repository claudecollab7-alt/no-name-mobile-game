class_name DayakattamOpponent
extends RefCounted
## Computer opponent for Dayakattam (DISCUSSION.md section 36), adapted from Ludo's. The
## levels differ in how well they choose among the moves a throw allows (D71: strong but
## beatable):
##   easy    plays like a beginner: takes a capture or brings a token in when it sees one,
##           otherwise moves any token, and often just moves any token at all.
##   medium  scores the position after each move: progress, the rings reached, safety, the
##           chance of being captured before its next turn, having captured (until then no
##           token can go in, D99), and the rivals' tokens; an extra throw counts.
##   hard    looks a throw ahead as well: every throw the next player might make (weighted
##           by the real stick odds) and their best answer to it, or its own extra throw.
## Throws are chosen by the game, never here. Thread-safe: it only reads the State given.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")

## Ways out of 16 to throw each value with two four-sided sticks.
const WAYS := {1: 2, 2: 3, 3: 4, 4: 3, 5: 2, 6: 1, 12: 1}

## Scoring, for one token. Tune with tools/dayakattam_ladder.gd.
const WEIGHTS := {
	"out": 10.0,  ## on the board at all
	"step": 1.0,  ## per square it has come along its route
	"middle": 10.0,  ## inside the middle ring (past the outer lap)
	"inner": 6.0,  ## inside the inner ring as well
	"home": 20.0,  ## home in the centre
	"safe": 4.0,  ## on a safe square
	"risk": 1.0,  ## times the chance of being captured before its next turn
	"again": 7.0,  ## an extra throw (medium; hard plays the throw out)
	"cut": 14.0,  ## its player has captured, so its tokens may go in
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
var _threats := {}  ## While evaluating: cell -> [[rival colour, chance], ...] (see threats()).

static var _cells: Array = []  ## _cells[colour][pos]: the route's cells, worked out once.


func _init(seed_value := 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## The token to move for the player to move (phase MOVE), or -1 if none can move.
func choose_token(s: D.State, level: String) -> int:
	var moves := D.legal_moves(s)
	if moves.is_empty():
		return -1
	if moves.size() == 1:
		return moves[0]
	_w = WEIGHTS.merged(tuning, true)
	s = s.copy()
	s.rolls = []  # The search copies the position many times; the throw history isn't needed.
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


## A beginner's move: a capture, else bringing a token in, else reaching home, else any.
func _beginner(s: D.State, moves: PackedInt32Array) -> int:
	for want: String in ["capture", "in", "home"]:
		var pool := []
		for t in moves:
			var c := s.copy()
			var from: int = c.tokens[c.turn][t]
			var r := D.move(c, t)
			if (want == "capture" and not r["captured"].is_empty()) or (want == "in" and from == D.YARD) or (want == "home" and r["home"]):
				pool.append(t)
		if not pool.is_empty():
			return pool[_rng.randi_range(0, pool.size() - 1)]
	return moves[_rng.randi_range(0, moves.size() - 1)]


## The move with the best score; ties go to the token furthest along.
func _best(s: D.State, moves: PackedInt32Array, look: bool) -> int:
	var me := s.turn
	var best := -1
	var best_score := -INF
	for t in moves:
		var c := s.copy()
		var r := D.move(c, t)
		var score: float = _ahead(c, me) if look and not D.is_over(c) else evaluate(c, me) + (_w["again"] if r["again"] else 0.0)
		score += s.tokens[me][t] * 0.001
		if score > best_score:
			best_score = score
			best = t
	return best


## Hard's look ahead: the odds-weighted average over the next throw of the position after
## the best answer to it (the next player's, judged by their own score, or its own extra throw).
func _ahead(s: D.State, me: int) -> float:
	var total := 0.0
	var who := s.turn
	for v: int in WAYS:
		var c := s.copy()
		if D.roll(c, v) == "move":
			var pick := -1
			var pick_score := -INF
			for t in D.legal_moves(c):
				var d := c.copy()
				var r := D.move(d, t)
				var sc: float = evaluate(d, who) + (_w["again"] if r["again"] else 0.0)
				if sc > pick_score:
					pick_score = sc
					pick = t
			D.move(c, pick)
		total += evaluate(c, me) * WAYS[v] / 16.0
	return total


## How good the position is for `me`: its tokens' worth less the rivals'.
func evaluate(s: D.State, me: int) -> float:
	_threats = threats(s)
	var mine := 0.0
	var theirs := 0.0
	var rivals := 0
	for c in D.COLOURS:
		if not s.seats[c]:
			continue
		var worth: float = _w["cut"] if s.cut[c] else 0.0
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


## One token's worth: how far it has come, the rings it has reached and how safe it is,
## less what it would lose times the chance of being captured before its next turn.
func token_worth(s: D.State, colour: int, t: int) -> float:
	var pos: int = s.tokens[colour][t]
	if pos == D.YARD:
		return 0.0
	var worth: float = _w["out"] + (pos + 1) * _w["step"]
	if pos >= D.MIDDLE:
		worth += _w["middle"]
	if pos >= D.INNER:
		worth += _w["inner"]
	if pos == D.HOME:
		return worth + _w["home"]
	var at := cell_of(colour, pos)
	if D.is_safe(at):
		return worth + _w["safe"]
	var miss := 1.0
	for hit: Array in _threats.get(at, []):
		if int(hit[0]) != colour:
			miss *= 1.0 - float(hit[1])
	return worth - worth * _w["risk"] * (1.0 - miss)


static func cell_of(colour: int, pos: int) -> Vector2i:
	if _cells.is_empty():
		for c in D.COLOURS:
			var row := []
			for p in D.HOME + 1:
				row.append(D.cell(c, p))
			_cells.append(row)
	return _cells[colour][pos]


## Every square a rival token could reach before its owner's next turn but one, walked
## once per position: cell -> [[colour, chance of landing there], ...] (each token's first
## arrival only). Following its own route, round the outside again while it has no capture.
static func threats(s: D.State) -> Dictionary:
	var out := {}
	for r in D.COLOURS:
		if not s.seats[r] or s.places.has(r):
			continue
		for t in s.tokens_each:
			var q: int = s.tokens[r][t]
			if q == D.YARD or q == D.HOME:
				continue
			var p := q
			var seen := {}
			for k in range(1, 19):
				p = (p + 1) % D.OUTER if not s.cut[r] and p < D.OUTER else p + 1
				if p > D.HOME:
					break
				var at := cell_of(r, p)
				if seen.has(at):
					continue
				seen[at] = true
				var chance := hit_chance(k)
				if chance > 0.0:
					if not out.has(at):
						out[at] = []
					out[at].append([r, chance])
	return out


## The chance a rival lands on cell `at` before `colour` moves again. Each rival token
## that would reach it in k steps (following its own route, round the outside again while
## it has no capture) hits with the odds of throwing k, or of an extra throw (1, 5, 6, 12)
## followed by the rest. Rivals don't always take the chance, so this is an upper guess.
static func danger(s: D.State, colour: int, at: Vector2i) -> float:
	var miss := 1.0
	for hit: Array in threats(s).get(at, []):
		if int(hit[0]) != colour:
			miss *= 1.0 - float(hit[1])
	return 1.0 - miss


## The chance of moving exactly `k` squares in one turn's first throw or two.
static func hit_chance(k: int) -> float:
	var p := float(WAYS.get(k, 0)) / 16.0
	for a: int in [1, 5, 6, 12]:
		if a < k and WAYS.has(k - a):
			p += float(WAYS[a]) / 16.0 * float(WAYS[k - a]) / 16.0
	return minf(p, 1.0)
