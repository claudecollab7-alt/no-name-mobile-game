class_name FanoronaOpponent
extends RefCounted
## Computer opponent for Fanorona (DISCUSSION.md section 40), built like the other games'
## ones: iterative deepening negamax with alpha-beta pruning, a position table, and levels
## that differ in look-ahead, time and how often they slip.
##
## The search plays whole turns, not single steps: a turn is a plain step, or a capture
## and then any chain of further captures by the same stone, stopping wherever the player
## may stop. Its own turn finder follows the same rules as FanoronaRules (checked by the
## tests) and gives each turn as the steps to play, in FanoronaRules' move numbers, ending
## with STOP when the chain is cut short. Captures are compulsory, so at the end of the
## look-ahead it keeps searching while the side to move must capture. A side with no
## stones, or no move, has lost. The draw rules (a third repeat, 50 turns each without a
## capture) are left to the game itself, but the root marks down going back to a position
## when ahead. Thread-safe: it only reads the State given.

const F := preload("res://games/fanorona/fanorona_rules.gd")
const WIN := 100000
const DECIDED := 50000
const EXACT := 0
const LOWER := 1
const UPPER := 2
const QUIET_DEPTH := 2  ## How many forced captures in a row the end of the look-ahead follows.
const QUIET_WIDTH := 3  ## How many of the biggest captures it tries at each of them.

## Scoring, for the side to move. Tune with tools/fanorona_ladder.gd.
const WEIGHTS := {
	"stone": 100,  ## each stone left
	"strong": 3,  ## each stone on a strong point (eight lines instead of four)
	"chase": 6,  ## when ahead with few stones left: each step between their stones and yours (a penalty)
	"repeat": 30,  ## when ahead, going back to a position already seen (a penalty)
}

const LEVELS := {
	"easy": {"depth": 1, "time_ms": 300, "slip": 0.3, "slip_rank": 6},
	"medium": {"depth": 2, "time_ms": 700, "slip": 0.1, "slip_rank": 2},
	"hard": {"depth": 30, "time_ms": 1200, "slip": 0.0, "slip_rank": 1},
}

static var ZOBRIST := []  ## ZOBRIST[point][player]: a random 60-bit number.
static var SIDE := 0

var nodes := 0
var depth_reached := 0
var tuning := {}  ## Overrides for WEIGHTS (ladder experiments).
var _w := WEIGHTS
var _b := PackedInt32Array()
var _count := PackedInt32Array([0, 0])
var _key := 0
var _deadline := 0
var _aborted := false
var _table := {}
var _rng := RandomNumberGenerator.new()
var _step := PackedInt32Array()  ## FanoronaRules' line table.


func _init(seed_value := 0) -> void:
	_setup()
	_step = F.STEP
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


static func _setup() -> void:
	F._setup()
	if not ZOBRIST.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = 9131
	for p in F.POINTS_COUNT:
		ZOBRIST.append([(r.randi() << 30) ^ r.randi(), (r.randi() << 30) ^ r.randi()])
	SIDE = (r.randi() << 30) ^ r.randi()


# ---------- Turns on the search board ----------
# A turn is [steps, start, end, taken]: the steps to play, the point the stone starts and
# ends on, and the stones it takes.

## The stones a step takes on the search board (the stone still on `p`).
func _row(p: int, d: int, kind: int, me: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var go := d if kind == F.APPROACH else (d + 4) % 8
	var to := _step[p * 8 + d]
	var q := _step[to * 8 + d] if kind == F.APPROACH else _step[p * 8 + go]
	var enemy := 1 - me
	while q >= 0 and _b[q] == enemy:
		out.append(q)
		q = _step[q * 8 + go]
	return out


## Every turn for `me` from the start of a turn.
func _turns(me: int) -> Array:
	var out: Array = []
	for p in F.POINTS_COUNT:
		if _b[p] == me:
			_chain(me, p, p, 1 << p, -1, false, PackedInt32Array(), PackedInt32Array(), out)
	if not out.is_empty():
		return out
	for p in F.POINTS_COUNT:
		if _b[p] != me:
			continue
		for d in 8:
			var to := _step[p * 8 + d]
			if to >= 0 and _b[to] < 0:
				out.append([PackedInt32Array([F.encode(p, d, F.PLAIN)]), p, to, PackedInt32Array()])
	return out


## Adds every way the stone on `p` can go on capturing (the turn so far in `steps` and
## `taken`), each stopping point included. Returns whether it found any capture.
func _chain(me: int, start: int, p: int, visited: int, last_dir: int, in_chain: bool,
		steps: PackedInt32Array, taken: PackedInt32Array, out: Array) -> bool:
	var found := false
	for d in 8:
		var to := _step[p * 8 + d]
		if to < 0 or _b[to] >= 0:
			continue
		if in_chain and (((visited >> to) & 1) == 1 or d == last_dir):
			continue
		for kind in [F.APPROACH, F.WITHDRAWAL]:
			var row := _row(p, d, kind, me)
			if row.is_empty():
				continue
			found = true
			_b[p] = -1
			_b[to] = me
			for c in row:
				_b[c] = -1
			_count[1 - me] -= row.size()
			var s2 := steps.duplicate()
			s2.append(F.encode(p, d, kind))
			var t2 := taken.duplicate()
			t2.append_array(row)
			if _count[1 - me] == 0:
				out.append([s2, start, to, t2])
			else:
				var at := out.size()
				if _chain(me, start, to, visited | (1 << to), d, true, s2, t2, out):
					var stopped := s2.duplicate()
					stopped.append(F.STOP)
					out.insert(at, [stopped, start, to, t2])
				else:
					out.append([s2, start, to, t2])
			_count[1 - me] += row.size()
			for c in row:
				_b[c] = 1 - me
			_b[to] = -1
			_b[p] = me
	return found


## The turns left to a stone in the middle of a chain: stop now, or go on.
func _chain_turns(s: F.State) -> Array:
	var visited := 0
	for v in s.visited:
		visited |= 1 << v
	var out: Array = [[PackedInt32Array([F.STOP]), s.chain, s.chain, PackedInt32Array()]]
	_chain(s.turn, s.chain, s.chain, visited, s.last_dir, true, PackedInt32Array(), PackedInt32Array(), out)
	return out


## Whether `me` has a capture to make.
func _must_capture(me: int) -> bool:
	for p in F.POINTS_COUNT:
		if _b[p] != me:
			continue
		for d in 8:
			var to := _step[p * 8 + d]
			if to < 0 or _b[to] >= 0:
				continue
			var ahead := _step[to * 8 + d]
			if ahead >= 0 and _b[ahead] == 1 - me:
				return true
			var behind := _step[p * 8 + (d + 4) % 8]
			if behind >= 0 and _b[behind] == 1 - me:
				return true
	return false


## Plays a whole turn. The taken stones go first: a chain may end on a point where it took
## a stone earlier in the turn.
func _make(me: int, t: Array) -> void:
	var start: int = t[1]
	var end: int = t[2]
	var taken: PackedInt32Array = t[3]
	for c in taken:
		_b[c] = -1
		_key ^= ZOBRIST[c][1 - me]
	_count[1 - me] -= taken.size()
	_b[start] = -1
	_key ^= ZOBRIST[start][me]
	_b[end] = me
	_key ^= ZOBRIST[end][me]


func _unmake(me: int, t: Array) -> void:
	var start: int = t[1]
	var end: int = t[2]
	var taken: PackedInt32Array = t[3]
	_b[end] = -1
	_key ^= ZOBRIST[end][me]
	_b[start] = me
	_key ^= ZOBRIST[start][me]
	for c in taken:
		_b[c] = 1 - me
		_key ^= ZOBRIST[c][1 - me]
	_count[1 - me] += taken.size()


func _hash() -> int:
	var k := 0
	for p in F.POINTS_COUNT:
		if _b[p] >= 0:
			k ^= ZOBRIST[p][_b[p]]
	return k


func _load(s: F.State) -> void:
	_b = s.board.duplicate()
	_count = PackedInt32Array([F.count(s, 0), F.count(s, 1)])
	_key = _hash()


# ---------- Choosing a turn ----------

## The turn to play, as the steps to play one after another (FanoronaRules move numbers),
## or an empty array with no move. Works from the start of a turn or in the middle of a
## chain. time_cap_ms > 0 shortens thinking, e.g. in the browser.
func choose_turn(s: F.State, level: String, time_cap_ms := 0) -> PackedInt32Array:
	var cfg: Dictionary = LEVELS.get(level, LEVELS["medium"])
	var time_ms := int(cfg["time_ms"])
	if time_cap_ms > 0:
		time_ms = mini(time_ms, time_cap_ms)
	return search(s, int(cfg["depth"]), time_ms, float(cfg["slip"]), int(cfg["slip_rank"]))


## The first step of the turn choose_turn would play (online time-outs, hints).
func choose_move(s: F.State, level: String, time_cap_ms := 0) -> int:
	var t := choose_turn(s, level, time_cap_ms)
	return t[0] if not t.is_empty() else -1


## Full control, used by levels and by the ladder.
func search(s: F.State, max_depth: int, time_ms: int, slip := 0.0, slip_rank := 1) -> PackedInt32Array:
	_w = WEIGHTS.merged(tuning, true)
	if F.is_over(s):
		return PackedInt32Array()
	_load(s)
	var me := s.turn
	var root := _chain_turns(s) if s.chain >= 0 else _turns(me)
	if root.is_empty():
		return PackedInt32Array()
	if root.size() == 1:
		return root[0][0]
	nodes = 0
	depth_reached = 0
	_aborted = false
	_deadline = Time.get_ticks_msec() + time_ms
	if _table.size() > 300000:
		_table.clear()
	var scored: Array = []  ## [value, turn index], best first.
	var first: Array = range(root.size())
	first.sort_custom(func(a: int, b: int) -> bool: return root[a][3].size() > root[b][3].size())
	for depth in range(1, max_depth + 1):
		var round_scores: Array = []
		var best := -WIN * 4
		var order: Array = first if scored.is_empty() else scored.map(func(e: Array) -> int: return e[1])
		for i: int in order:
			var t: Array = root[i]
			# Only turns that might beat the best so far need an exact score.
			var alpha := -WIN * 4 if slip > 0.0 or best == -WIN * 4 else best - 1
			_make(me, t)
			var v := -_negamax(1 - me, depth - 1, -WIN * 4, -alpha, 1)
			_unmake(me, t)
			if _aborted:
				break
			v = _with_history(s, t, v)
			best = maxi(best, v)
			round_scores.append([v, i])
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
		return root[first[0]][0]
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var best_value: int = scored[0][0]
	var pick: int = scored[0][1]
	if best_value <= DECIDED and slip > 0.0 and _rng.randf() < slip and scored.size() > 1:
		pick = scored[mini(_rng.randi_range(1, slip_rank), scored.size() - 1)][1]
	elif best_value <= DECIDED:
		var ties: Array = scored.filter(func(e: Array) -> bool: return e[0] == best_value)
		pick = ties[_rng.randi_range(0, ties.size() - 1)][1]
	return root[pick][0]


## The game's own history, which the search doesn't see: a turn that brings a position
## round for the third time is a draw, and one that repeats it at all, when ahead, is
## marked down so the computer presses on instead of shuffling.
func _with_history(s: F.State, t: Array, v: int) -> int:
	if absi(v) >= DECIDED or not (t[3] as PackedInt32Array).is_empty() or s.took:
		return v  # A capture never repeats a position.
	_make(s.turn, t)
	var k := _board_text() + "|" + str(1 - s.turn)
	_unmake(s.turn, t)
	var seen := s.history.count(k)
	if seen >= F.REPEATS - 1:
		return 0
	if seen > 0 and v > 0:
		return maxi(1, v - int(_w["repeat"]))
	return v


func _board_text() -> String:
	var out := ""
	for v in _b:
		out += "." if v < 0 else str(v)
	return out


## Turns that take the most first; `first` (the table's best) before all.
func _ordered(turns: Array, first: int) -> Array:
	var order: Array = range(turns.size())
	order.sort_custom(func(a: int, b: int) -> bool: return turns[a][3].size() > turns[b][3].size())
	if first >= 0 and first < turns.size():
		order.erase(first)
		order.push_front(first)
	return order


func _negamax(me: int, depth: int, alpha: int, beta: int, ply: int) -> int:
	nodes += 1
	if (nodes & 127) == 0 and Time.get_ticks_msec() >= _deadline:
		_aborted = true
		return 0
	if _count[me] == 0:
		return -(WIN - ply)
	if depth <= 0:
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
	var turns := _turns(me)
	if turns.is_empty():
		return -(WIN - ply)  # No move: lost.
	var best := -WIN * 4
	var best_i := -1
	for i: int in _ordered(turns, tt_move):
		var t: Array = turns[i]
		_make(me, t)
		var v := -_negamax(1 - me, depth - 1, -beta, -alpha, ply + 1)
		_unmake(me, t)
		if _aborted:
			return 0
		if v > best:
			best = v
			best_i = i
		alpha = maxi(alpha, v)
		if alpha >= beta:
			break
	var flag := EXACT
	if best <= alpha0:
		flag = UPPER
	elif best >= beta:
		flag = LOWER
	_table[key] = [depth, best, flag, best_i]
	return best


## At the end of the look-ahead: a side that must capture can't stop there, so follow its
## biggest captures (up to `left` turns); otherwise the plain score.
func _quiet(me: int, alpha: int, beta: int, ply: int, left: int) -> int:
	nodes += 1
	if (nodes & 127) == 0 and Time.get_ticks_msec() >= _deadline:
		_aborted = true
		return 0
	if _count[me] == 0:
		return -(WIN - ply)
	if left <= 0 or not _must_capture(me):
		return evaluate(me)
	var turns := _turns(me)
	var best := -WIN * 4
	var order := _ordered(turns, -1)
	for i: int in order.slice(0, QUIET_WIDTH):
		var t: Array = turns[i]
		_make(me, t)
		var v := -_quiet(1 - me, -beta, -alpha, ply + 1, left - 1)
		_unmake(me, t)
		if _aborted:
			return 0
		best = maxi(best, v)
		alpha = maxi(alpha, v)
		if alpha >= beta:
			break
	return best


## A rule-of-thumb score for `me`: stones left, stones on strong points, and, once few
## stones are left, the side ahead closing in on the other.
func evaluate(me: int) -> int:
	var score := [0, 0]
	var strong_w: int = _w["strong"]
	for p in F.POINTS_COUNT:
		var who := _b[p]
		if who >= 0 and ((p % F.COLS) + (p / F.COLS)) % 2 == 0:
			score[who] += strong_w
	for who in 2:
		score[who] += _count[who] * int(_w["stone"])
	var ahead := 0 if _count[0] > _count[1] else (1 if _count[1] > _count[0] else -1)
	if ahead >= 0 and _count[0] + _count[1] <= 14:
		score[ahead] -= int(_w["chase"]) * _distance(ahead)
	return score[me] - score[1 - me]


## For each of the other side's stones, the steps (in any direction) to the nearest of
## `who`'s, added up.
func _distance(who: int) -> int:
	var total := 0
	for q in F.POINTS_COUNT:
		if _b[q] != 1 - who:
			continue
		var near := 99
		for p in F.POINTS_COUNT:
			if _b[p] == who:
				near = mini(near, maxi(absi(p % F.COLS - q % F.COLS), absi(p / F.COLS - q / F.COLS)))
		total += near
	return total
