class_name MorrisOpponent
extends RefCounted
## Computer opponent for Nine Men's Morris (DISCUSSION.md section 38), built like the
## other games' ones: iterative deepening negamax with alpha-beta pruning, a position
## table, and levels that differ in look-ahead, time and how often they slip. Hard stays
## strong but beatable.
##
## The search plays whole moves (place or move, plus the stone taken) on its own board in
## place and takes them back, with its own move finder that follows the same rules as
## MorrisRules (checked by the tests) and uses the same move numbers. A player down to two
## stones, or with no move, has lost. The draw rules (a third repeat, 50 moves each without
## a stone taken) are left to the game itself. Thread-safe: it only reads the State given.

const M := preload("res://games/morris/morris_rules.gd")
const WIN := 100000
const DECIDED := 50000
const EXACT := 0
const LOWER := 1
const UPPER := 2
const QUIET_DEPTH := 4  ## How many mills in a row the quiet search follows.

## Scoring, for the side to move. Tune with tools/morris_ladder.gd.
const WEIGHTS := {
	"stone": 100,  ## each stone still in the game (on the board or to place)
	"mill": 25,  ## each mill standing
	"two": 18,  ## each line with two of your stones and the third point empty
	"mobility": 4,  ## each move a stone has along its lines (once placing is over)
	"blocked": 8,  ## each stone that can't move (a penalty)
	"repeat": 30,  ## when ahead, going back to a position already seen (a penalty)
	"take_now": 20,  ## a stone taken this move, over the same stone taken later: the
	## opponent would have a move to protect it, and people expect the computer to take
}

const LEVELS := {
	"easy": {"depth": 1, "time_ms": 300, "slip": 0.45, "slip_rank": 4},
	"medium": {"depth": 3, "time_ms": 700, "slip": 0.1, "slip_rank": 2},
	"hard": {"depth": 30, "time_ms": 1200, "slip": 0.0, "slip_rank": 1},
}

static var ZOBRIST := []  ## ZOBRIST[point][player]: a random 60-bit number.
static var HAND := []  ## HAND[player][stones to place].
static var SIDE := 0

var nodes := 0
var depth_reached := 0
var tuning := {}  ## Overrides for WEIGHTS (ladder experiments).
var _w := WEIGHTS
var _board := PackedInt32Array()
var _hand := PackedInt32Array([0, 0])
var _count := PackedInt32Array([0, 0])  ## Stones on the board.
var _key := 0
var _deadline := 0
var _aborted := false
var _table := {}
var _rng := RandomNumberGenerator.new()


func _init(seed_value := 0) -> void:
	_setup()
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


static func _setup() -> void:
	M._setup()
	if not ZOBRIST.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = 7151
	for p in M.POINTS_COUNT:
		ZOBRIST.append([(r.randi() << 30) ^ r.randi(), (r.randi() << 30) ^ r.randi()])
	for player in 2:
		var row: Array = []
		for n in M.PIECES + 1:
			row.append((r.randi() << 30) ^ r.randi())
		HAND.append(row)
	SIDE = (r.randi() << 30) ^ r.randi()


# ---------- Moves on the search board ----------

func _in_mill(p: int) -> bool:
	var who := _board[p]
	for mill: Array in M.MILLS_AT[p]:
		if _board[mill[0]] == who and _board[mill[1]] == who and _board[mill[2]] == who:
			return true
	return false


## Every whole move for `me`, as MorrisRules numbers them.
func _moves(me: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var empties := PackedInt32Array()
	for p in M.POINTS_COUNT:
		if _board[p] < 0:
			empties.append(p)
	if _hand[me] > 0:
		for to in empties:
			_add(me, M.NONE, to, out)
		return out
	var fly := _count[me] == 3
	for from in M.POINTS_COUNT:
		if _board[from] != me:
			continue
		if fly:
			for to in empties:
				_add(me, from, to, out)
		else:
			for to: int in M.NEIGHBOURS[from]:
				if _board[to] < 0:
					_add(me, from, to, out)
	return out


func _add(me: int, from: int, to: int, out: PackedInt32Array) -> void:
	if from != M.NONE:
		_board[from] = -1
	_board[to] = me
	var mill := _in_mill(to)
	if not mill:
		_board[to] = -1
		if from != M.NONE:
			_board[from] = me
		out.append(M.encode(from, to))
		return
	var free := PackedInt32Array()
	var all := PackedInt32Array()
	for p in M.POINTS_COUNT:
		if _board[p] == 1 - me:
			all.append(p)
			if not _in_mill(p):
				free.append(p)
	_board[to] = -1
	if from != M.NONE:
		_board[from] = me
	var victims := free if not free.is_empty() else all
	if victims.is_empty():
		out.append(M.encode(from, to))
	for v in victims:
		out.append(M.encode(from, to, v))


## Whether any of `me`'s stones has an empty point next to it.
func _can_step(me: int) -> bool:
	for p in M.POINTS_COUNT:
		if _board[p] == me:
			for q: int in M.NEIGHBOURS[p]:
				if _board[q] < 0:
					return true
	return false


func _make(me: int, m: int) -> void:
	var from := M.from_of(m)
	var to := M.to_of(m)
	var take := M.take_of(m)
	if from == M.NONE:
		_key ^= HAND[me][_hand[me]]
		_hand[me] -= 1
		_key ^= HAND[me][_hand[me]]
		_count[me] += 1
	else:
		_board[from] = -1
		_key ^= ZOBRIST[from][me]
	_board[to] = me
	_key ^= ZOBRIST[to][me]
	if take != M.NONE:
		_board[take] = -1
		_key ^= ZOBRIST[take][1 - me]
		_count[1 - me] -= 1


func _unmake(me: int, m: int) -> void:
	var from := M.from_of(m)
	var to := M.to_of(m)
	var take := M.take_of(m)
	if take != M.NONE:
		_board[take] = 1 - me
		_key ^= ZOBRIST[take][1 - me]
		_count[1 - me] += 1
	_board[to] = -1
	_key ^= ZOBRIST[to][me]
	if from == M.NONE:
		_key ^= HAND[me][_hand[me]]
		_hand[me] += 1
		_key ^= HAND[me][_hand[me]]
		_count[me] -= 1
	else:
		_board[from] = me
		_key ^= ZOBRIST[from][me]


func _hash() -> int:
	var k := 0
	for p in M.POINTS_COUNT:
		if _board[p] >= 0:
			k ^= ZOBRIST[p][_board[p]]
	return k ^ HAND[0][_hand[0]] ^ HAND[1][_hand[1]]


# ---------- Choosing a move ----------

## The move to play (a MorrisRules move number), or -1 with no move.
## time_cap_ms > 0 shortens thinking, e.g. in the browser, where search blocks the screen.
func choose_move(s: M.State, level: String, time_cap_ms := 0) -> int:
	var cfg: Dictionary = LEVELS.get(level, LEVELS["medium"])
	var time_ms := int(cfg["time_ms"])
	if time_cap_ms > 0:
		time_ms = mini(time_ms, time_cap_ms)
	return search(s, int(cfg["depth"]), time_ms, float(cfg["slip"]), int(cfg["slip_rank"]))


## Full control, used by levels and by the ladder.
func search(s: M.State, max_depth: int, time_ms: int, slip := 0.0, slip_rank := 1) -> int:
	_w = WEIGHTS.merged(tuning, true)
	_board = s.board.duplicate()
	_hand = s.in_hand.duplicate()
	_count = PackedInt32Array([M.on_board(s, 0), M.on_board(s, 1)])
	_key = _hash()
	var me := s.turn
	if M.is_over(s):
		return -1
	var root := _ordered(_moves(me), -1)
	if root.is_empty():
		return -1
	if root.size() == 1:
		return root[0]
	nodes = 0
	depth_reached = 0
	_aborted = false
	_deadline = Time.get_ticks_msec() + time_ms
	if _table.size() > 300000:
		_table.clear()
	var scored: Array = []  ## [value, move], best first.
	for depth in range(1, max_depth + 1):
		var round_scores: Array = []
		var best := -WIN * 4
		var order: Array = Array(root) if scored.is_empty() else scored.map(func(e: Array) -> int: return e[1])
		for m: int in order:
			var bonus: int = _w["take_now"] if M.take_of(m) != M.NONE else 0
			# Only moves that might beat the best so far need an exact score (the bonus
			# comes off the bar, so a capture is never judged on a bound).
			var alpha := -WIN * 4 if slip > 0.0 or best == -WIN * 4 else best - 1 - bonus
			_make(me, m)
			var v := -_negamax(1 - me, depth - 1, -WIN * 4, -alpha, 1)
			_unmake(me, m)
			if _aborted:
				break
			if absi(v) < DECIDED:
				v += bonus
			v = _with_history(s, m, v)
			best = maxi(best, v)
			round_scores.append([v, m])
		if _aborted:
			if scored.is_empty():
				scored = round_scores
			break
		round_scores.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		scored = round_scores
		depth_reached = depth
		if absi(scored[0][0]) > DECIDED:
			break  # Won or lost whatever happens; looking deeper changes nothing.
	if scored.is_empty():
		return root[_rng.randi_range(0, root.size() - 1)]
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var best_value: int = scored[0][0]
	if best_value > DECIDED:
		return scored[0][1]  # A won game: never slip away from it.
	if slip > 0.0 and _rng.randf() < slip and scored.size() > 1:
		var pick := mini(_rng.randi_range(1, slip_rank), scored.size() - 1)
		return scored[pick][1]
	var ties: Array = scored.filter(func(e: Array) -> bool: return e[0] == best_value)
	return ties[_rng.randi_range(0, ties.size() - 1)][1]


## The game's own history, which the search doesn't see: a move that brings a position
## round for the third time is a draw, and one that repeats it at all, when ahead, is
## marked down so the computer presses on instead of shuffling.
func _with_history(s: M.State, m: int, v: int) -> int:
	if absi(v) >= DECIDED or M.take_of(m) != M.NONE:
		return v  # A capture never repeats a position.
	var seen := s.history.count(M.key(M.after(s, m)))
	if seen >= M.REPEATS - 1:
		return 0
	if seen > 0 and v > 0:
		return maxi(1, v - int(_w["repeat"]))
	return v


## Moves that take a stone first, then the rest; `first` (the table's best move) before all.
func _ordered(moves: PackedInt32Array, first: int) -> PackedInt32Array:
	if moves.size() < 2:
		return moves
	var takes := PackedInt32Array()
	var rest := PackedInt32Array()
	for m in moves:
		if m == first:
			continue
		if M.take_of(m) != M.NONE:
			takes.append(m)
		else:
			rest.append(m)
	var out := PackedInt32Array()
	if first >= 0 and moves.has(first):
		out.append(first)
	out.append_array(takes)
	out.append_array(rest)
	return out


func _negamax(me: int, depth: int, alpha: int, beta: int, ply: int) -> int:
	nodes += 1
	if (nodes & 255) == 0 and Time.get_ticks_msec() >= _deadline:
		_aborted = true
		return 0
	if _hand[me] + _count[me] < 3:
		return -(WIN - ply)  # Down to two: lost.
	if depth <= 0:
		if _hand[me] == 0 and _count[me] > 3 and not _can_step(me):
			return -(WIN - ply)  # Blocked at the end of the look-ahead: lost.
		return _quiet(me, alpha, beta, ply, QUIET_DEPTH)
	var key := _key ^ (SIDE if me == 1 else 0)
	var alpha0 := alpha
	var tt_move := -1
	var entry: Array = _table.get(key, [])
	if not entry.is_empty():
		tt_move = entry[3]
		if entry[0] >= depth:
			var v: int = entry[1]
			match int(entry[2]):
				EXACT:
					return v
				LOWER:
					alpha = maxi(alpha, v)
				UPPER:
					beta = mini(beta, v)
			if alpha >= beta:
				return v
	var moves := _moves(me)
	if moves.is_empty():
		return -(WIN - ply)  # No move: lost.
	var best := -WIN * 4
	var best_move := -1
	for m in _ordered(moves, tt_move):
		_make(me, m)
		var v := -_negamax(1 - me, depth - 1, -beta, -alpha, ply + 1)
		_unmake(me, m)
		if _aborted:
			return 0
		if v > best:
			best = v
			best_move = m
		alpha = maxi(alpha, v)
		if alpha >= beta:
			break
	var flag := EXACT
	if best <= alpha0:
		flag = UPPER
	elif best >= beta:
		flag = LOWER
	_table[key] = [depth, best, flag, best_move]
	return best


## At the end of the look-ahead: stop here, or carry on making mills if that is better
## (a mill to be made next move is worth a stone, which a plain score would miss).
func _quiet(me: int, alpha: int, beta: int, ply: int, left: int) -> int:
	nodes += 1
	if (nodes & 255) == 0 and Time.get_ticks_msec() >= _deadline:
		_aborted = true
		return 0
	if _hand[me] + _count[me] < 3:
		return -(WIN - ply)
	var stand := evaluate(me)
	if stand >= beta or left <= 0:
		return stand
	alpha = maxi(alpha, stand)
	var best := stand
	for m in _moves(me):
		if M.take_of(m) == M.NONE:
			continue
		_make(me, m)
		var v := -_quiet(1 - me, -beta, -alpha, ply + 1, left - 1)
		_unmake(me, m)
		if _aborted:
			return 0
		if v > best:
			best = v
		alpha = maxi(alpha, v)
		if alpha >= beta:
			break
	return best


## A rule-of-thumb score for `me`: stones left, mills standing, lines two-thirds made with
## the third point open, and, once placing is over, how freely the stones can move.
func evaluate(me: int) -> int:
	var score := [0, 0]
	for who in 2:
		score[who] += (_hand[who] + _count[who]) * int(_w["stone"])
	var mill_w: int = _w["mill"]
	var two_w: int = _w["two"]
	for mill: Array in M.MILLS:
		var a := _board[mill[0]]
		var b := _board[mill[1]]
		var c := _board[mill[2]]
		var n := [0, 0]
		var empty := 0
		for v: int in [a, b, c]:
			if v < 0:
				empty += 1
			else:
				n[v] += 1
		for who in 2:
			if n[who] == 3:
				score[who] += mill_w
			elif n[who] == 2 and empty == 1:
				score[who] += two_w
	var mob_w: int = _w["mobility"]
	var blocked_w: int = _w["blocked"]
	for who in 2:
		if _hand[who] > 0 or _count[who] <= 3:
			continue  # Still placing, or flying: every stone can go anywhere.
		var free := 0
		for p in M.POINTS_COUNT:
			if _board[p] != who:
				continue
			var steps := 0
			for q: int in M.NEIGHBOURS[p]:
				if _board[q] < 0:
					steps += 1
			free += steps
			if steps == 0:
				score[who] -= blocked_w
		score[who] += free * mob_w
	return score[me] - score[1 - me]
