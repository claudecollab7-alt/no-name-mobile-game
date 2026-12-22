class_name PachisiOpponent
extends RefCounted
## Computer opponent for Pachisi (DISCUSSION.md section 42), adapted from Dayakattam's. The
## levels differ in how well they choose among the moves a throw allows (D71: strong but
## beatable):
##   easy    plays like a beginner: takes a capture, brings a piece out or takes one home
##           when it sees one, otherwise moves any piece, and often just moves any piece.
##   medium  scores the position after each move (or a pass): progress, the safe squares,
##           the chance of being captured before its next turn, and the rivals' pieces; an
##           extra throw counts.
##   hard    looks a throw ahead as well: every throw the next player might make (weighted
##           by the real shell odds) and their best answer to it, or its own extra throw.
## In Partners it plays for the team: its partner's pieces count as its own, so it won't
## leave them open to no purpose and values capturing the pieces that threaten them, and
## both partners' rivals count against it. Throws are chosen by the game, never here.
## Thread-safe: it only reads the State given.

const P := preload("res://games/pachisi/pachisi_rules.gd")

const PASS := -2  ## choose_token's answer when declining the throw is best.

## Scoring, for one piece. Tune with tools/pachisi_ladder.gd.
const WEIGHTS := {
	"out": 14.0,  ## out of the Charkoni at all
	"step": 1.0,  ## per square it has come along its route
	"back": 8.0,  ## back in its own column, where no rival can reach it
	"home": 24.0,  ## home
	"castle": 1.5,  ## on a castle out on the loop (its safety counts through "risk")
	"risk": 1.0,  ## times the chance of being captured before its next turn
	"again": 9.0,  ## an extra throw (medium; hard plays the throw out)
	"lag": 0.0,  ## Partners: how much the team's slower player counts again
	"rivals": 0.9,  ## how much the rivals' pieces count against its own
	"pass": 1.0,  ## what declining costs, so it passes only for a reason
}

const LEVELS := {
	"easy": {"look": 0, "slip": 0.3},
	"medium": {"look": 1, "slip": 0.25},
	"hard": {"look": 2, "slip": 0.0},
}

var tuning := {}  ## Overrides for WEIGHTS (ladder experiments).
var _w := WEIGHTS
var _rng := RandomNumberGenerator.new()
var _threats := {}  ## While evaluating: cell -> [[rival colour, chance], ...] (see threats()).

static var _cells: Array = []  ## _cells[colour][pos]: the route's cells, worked out once.
static var _reach: Dictionary = {}  ## Steps -> the chance of moving that far in a turn's first throw or two.


func _init(seed_value := 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## The piece to move for the player to move (phase MOVE), PASS to decline the throw, or -1
## if no piece can move.
func choose_token(s: P.State, level: String) -> int:
	var moves := P.legal_moves(s)
	if moves.is_empty():
		return -1
	_w = WEIGHTS.merged(tuning, true)
	s = s.copy()
	s.rolls = []  # The search copies the position many times; the throw history isn't needed.
	var cfg: Dictionary = LEVELS.get(level, LEVELS["medium"])
	if int(cfg["look"]) == 0 or _rng.randf() < float(cfg["slip"]):
		if moves.size() == 1:
			return moves[0]
		if int(cfg["look"]) == 0 and _rng.randf() >= float(cfg["slip"]):
			return _beginner(s, moves)
		return moves[_rng.randi_range(0, moves.size() - 1)]
	return _best(s, moves, int(cfg["look"]) >= 2)


## A beginner's move: a capture, else bringing a piece out, else taking one home, else any.
func _beginner(s: P.State, moves: PackedInt32Array) -> int:
	for want: String in ["capture", "out", "home"]:
		var pool := []
		for t in moves:
			var c := s.copy()
			var r := P.move(c, t)
			if (want == "capture" and not r["captured"].is_empty()) or (want == "out" and r["came_out"]) or (want == "home" and r["home"]):
				pool.append(t)
		if not pool.is_empty():
			return pool[_rng.randi_range(0, pool.size() - 1)]
	return moves[_rng.randi_range(0, moves.size() - 1)]


## The move (or pass) with the best score; ties go to the piece furthest along.
func _best(s: P.State, moves: PackedInt32Array, look: bool) -> int:
	var me := s.turn
	var best := -1
	var best_score := -INF
	var options := Array(moves)
	options.append(PASS)
	for t: int in options:
		var c := s.copy()
		var again := false
		var score := 0.0
		if t == PASS:
			again = P.pass_throw(c)
			score -= _w["pass"]
		else:
			again = bool(P.move(c, t)["again"])
			score += s.tokens[me][t] * 0.001
		if look and not P.is_over(c):
			score += _ahead(c, me)
		else:
			score += evaluate(c, me) + (_w["again"] if again else 0.0)
		if score > best_score:
			best_score = score
			best = t
	return best


## Hard's look ahead: the odds-weighted average over the next throw of the position after
## the best answer to it (the next player's, judged by their own score, or its own extra
## throw). A grace with no move is counted as a lost throw.
func _ahead(s: P.State, me: int) -> float:
	var total := 0.0
	var who := s.turn
	for v: int in P.THROWS:
		var c := s.copy()
		if P.roll(c, v) == "move":
			var pick := -1
			var pick_score := -INF
			for t in P.legal_moves(c):
				var d := c.copy()
				var r := P.move(d, t)
				var sc: float = evaluate(d, who) + (_w["again"] if r["again"] else 0.0)
				if sc > pick_score:
					pick_score = sc
					pick = t
			P.move(c, pick)
		total += evaluate(c, me) * P.ways(v) / 64.0
	return total


## How good the position is for `me`: its side's pieces' worth less the rivals'. In
## Partners its side is its team, and it wins only when both are home.
func evaluate(s: P.State, me: int) -> float:
	if P.is_over(s):
		return 10000.0 if P.has_won(s, me) else -10000.0
	_threats = threats(s)
	var mine := 0.0
	var theirs := 0.0
	var rivals := 0
	var own: Array = []
	for c in P.COLOURS:
		if not s.seats[c]:
			continue
		var worth := 0.0
		for t in s.tokens_each:
			worth += token_worth(s, c, t)
		if c == me or (s.partners and c == P.partner(me)):
			mine += worth
			own.append(worth)
		else:
			theirs += worth
			rivals += 1
	if s.partners:
		mine += _w["lag"] * minf(own[0], own[1])
		return mine / 2.0 - _w["rivals"] * theirs / 2.0
	if rivals > 0:
		theirs /= rivals
	return mine - _w["rivals"] * theirs


## One piece's worth: how far it has come and how safe it is, less what it would lose times
## the chance of being captured before its next turn.
func token_worth(s: P.State, colour: int, t: int) -> float:
	var pos: int = s.tokens[colour][t]
	if pos == P.CHARKONI:
		return 0.0
	var worth: float = _w["out"] + (pos + 1) * _w["step"]
	if pos == P.HOME:
		return worth + _w["back"] + _w["home"]
	if pos > P.BACK:
		return worth + _w["back"]
	if pos < P.TIP:
		return worth  # Still in its own column, where no rival can reach it.
	var at := cell_of(colour, pos)
	if P.is_castle(at):
		return worth + _w["castle"]
	var miss := 1.0
	for hit: Array in _threats.get(at, []):
		if P.rivals(s, colour, int(hit[0])):
			miss *= 1.0 - float(hit[1])
	return worth - worth * _w["risk"] * (1.0 - miss)


static func cell_of(colour: int, pos: int) -> Vector2i:
	if _cells.is_empty():
		for c in P.COLOURS:
			var row := []
			for p in P.HOME:
				row.append(P.cell(c, p))
			_cells.append(row)
	return _cells[colour][pos]


## Every loop square a piece could land on in its owner's next turn, walked once per
## position: cell -> [[colour, chance of landing there], ...]. A piece in the Charkoni
## needs a grace to come out first (or, before its owner's first throw, comes out by it).
static func threats(s: P.State) -> Dictionary:
	var reach := reach_chances()
	var out := {}
	for r in P.COLOURS:
		if not s.seats[r] or s.places.has(r):
			continue
		var waiting := false
		for t in s.tokens_each:
			var q: int = s.tokens[r][t]
			if q == P.HOME or q >= P.BACK:
				continue
			var chances := reach
			var base := q
			if q == P.CHARKONI:
				if waiting:
					continue
				waiting = true
				chances = _from_charkoni(s.started[r])
				base = 0
			for k: int in chances:
				var p := base + k
				if p < P.TIP or p > P.BACK:
					continue
				var at := cell_of(r, p)
				if not out.has(at):
					out[at] = []
				out[at].append([r, chances[k]])
	return out


## The chance a rival lands on cell `at` before `colour` moves again (an upper guess:
## rivals don't always take the chance).
static func danger(s: P.State, colour: int, at: Vector2i) -> float:
	var miss := 1.0
	for hit: Array in threats(s).get(at, []):
		if P.rivals(s, colour, int(hit[0])):
			miss *= 1.0 - float(hit[1])
	return 1.0 - miss


## Steps -> the chance of moving exactly that far with a turn's first throw, or a grace
## and then the next throw.
static func reach_chances() -> Dictionary:
	if _reach.is_empty():
		for v: int in P.THROWS:
			_reach[v] = _reach.get(v, 0.0) + P.ways(v) / 64.0
			if P.is_grace(v):
				for w: int in P.THROWS:
					_reach[v + w] = _reach.get(v + w, 0.0) + P.ways(v) / 64.0 * P.ways(w) / 64.0
	return _reach


## Squares along the route a piece in the Charkoni could reach this turn -> chance.
static func _from_charkoni(started: bool) -> Dictionary:
	var out := {}
	for v: int in P.THROWS:
		if not started:
			out[v - 1] = out.get(v - 1, 0.0) + P.ways(v) / 64.0
		elif P.is_grace(v):
			for w: int in P.THROWS:  # Out onto its first square, then the next throw.
				out[w] = out.get(w, 0.0) + P.ways(v) / 64.0 * P.ways(w) / 64.0
	out.erase(-1)
	return out


## The chance of moving exactly `k` squares in a turn's first throw or two.
static func hit_chance(k: int) -> float:
	return float(reach_chances().get(k, 0.0))
