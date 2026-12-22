class_name HnefataflOpponent
extends RefCounted
## Computer opponent for Hnefatafl (DISCUSSION.md section 41), for both sides and both
## boards, built like the other games' ones: iterative deepening negamax with alpha-beta
## pruning, a position table, and levels that differ in look-ahead, time and how often
## they slip.
##
## The search keeps its own board and plays moves with the same captures as
## HnefataflRules (sandwiches, corners and throne, the shieldwall on 11 × 11, and taking
## the king by each board's rule; checked by the tests), undoing them exactly. Inside the
## search a game ends when the king reaches a corner, is taken, or a side can't move; a
## king's side to move with a clear line to a corner has won, and one that can slide to a
## square with two corners open (a fork) has nearly won. The rarer endings (a ring,
## an exit fort, repeating, draws) are judged at the root with the rules themselves, so
## a move that ends the game at once is always seen, and the king's side never lets the
## attackers repeat a position a third time. Thread-safe: it only reads the State.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const WIN := 100000
const DECIDED := 50000
const FORK := 30000  ## The king can reach a square with two corners open: nearly won.
const EXACT := 0
const LOWER := 1
const UPPER := 2

## Scoring, from the attackers' side (the king's side scores the opposite). Tune with
## tools/hnefatafl_ladder.gd.
const WEIGHTS := {
	"attacker": 100,  ## each attacker left
	"defender": 180,  ## each defender left (a bonus for the king's side)
	"route": 900,  ## each corner the king could reach with his next move (for the king's side)
	"route2": 140,  ## each corner he could reach in two moves (for the king's side)
	"freedom": 6,  ## each square the king can slide to (for the king's side)
	"near": 10,  ## each step from the king to his nearest corner (for the attackers)
	"press": 45,  ## each attacker beside the king (for the attackers)
	"guard": 30,  ## each attacker on the squares that close off a corner (for the attackers)
}

const LEVELS := {
	"easy": {"depth": 1, "time_ms": 300, "slip": 0.3, "slip_rank": 6},
	"medium": {"depth": 2, "time_ms": 800, "slip": 0.1, "slip_rank": 2},
	"hard": {"depth": 30, "time_ms": 1500, "slip": 0.0, "slip_rank": 1},
}

static var ZOBRIST := []  ## ZOBRIST[cell][piece]: a random 60-bit number.
static var SIDE := 0

var nodes := 0
var depth_reached := 0
var tuning := {}  ## Overrides for WEIGHTS (ladder experiments).
var _w := WEIGHTS
var _n := 11
var _b := PackedInt32Array()
var _next := PackedInt32Array()
var _special := PackedByteArray()  ## 1 on the throne and the corners.
var _corner := PackedByteArray()
var _guards := PackedInt32Array()  ## The squares that close off the corners.
var _throne := 60
var _king := 60
var _count := PackedInt32Array([0, 0])  ## Attackers, defenders.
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
	if not ZOBRIST.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = 14141
	for c in 121:
		ZOBRIST.append([(r.randi() << 30) ^ r.randi(), (r.randi() << 30) ^ r.randi(), (r.randi() << 30) ^ r.randi()])
	SIDE = (r.randi() << 30) ^ r.randi()


func _load(s: H.State) -> void:
	if s.size != _n or _next.is_empty():
		_n = s.size
		_table.clear()
		_next = H.neighbours(_n)
		_throne = H.throne(_n)
		_special = PackedByteArray()
		_corner = PackedByteArray()
		_special.resize(_n * _n)
		_corner.resize(_n * _n)
		_guards = PackedInt32Array()
		var far := _n - 1
		for c in _n * _n:
			_special[c] = 1 if H.is_special(_n, c) else 0
			_corner[c] = 1 if H.is_corner(_n, c) else 0
		for cx: int in [0, far]:
			for cy: int in [0, far]:
				var sx := 1 if cx == 0 else -1
				var sy := 1 if cy == 0 else -1
				for d: Vector2i in [Vector2i(1, 2), Vector2i(2, 1), Vector2i(1, 1)]:
					_guards.append(Grid.cell(_n, cx + sx * d.x, cy + sy * d.y))
	_b = s.board.duplicate()
	_king = H.king_cell(s)
	_count = PackedInt32Array([H.count(s, H.ATTACKER), H.count(s, H.DEFENDER)])
	_key = 0
	for c in _b.size():
		if _b[c] >= 0:
			_key ^= ZOBRIST[c][_b[c]]


# ---------- Moves on the search board ----------

func _side(v: int) -> int:
	return -1 if v < 0 else (0 if v == H.ATTACKER else 1)


## Every move for `me`, as from * cells + to.
func _moves(me: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var cells := _n * _n
	for c in cells:
		var v := _b[c]
		if v < 0 or (v == H.ATTACKER) != (me == 0):
			continue
		var king := v == H.KING
		for d in 4:
			var to := _next[c * 4 + d]
			while to >= 0 and _b[to] < 0:
				if king or _special[to] == 0:
					out.append(c * cells + to)
				to = _next[to * 4 + d]
	return out


## Whether square `c` closes a sandwich against an ordinary piece of `victim`'s side.
func _closes(c: int, victim: int) -> bool:
	if c < 0:
		return false
	if _b[c] >= 0:
		return _side(_b[c]) != victim
	return _special[c] == 1


## Plays a move; returns the undo record [from, to, piece, taken..., king_taken flag].
## The taken pieces are removed; `_king` stays where he was when taken.
func _make(m: int) -> PackedInt32Array:
	var cells := _n * _n
	var from := m / cells
	var to := m % cells
	var piece := _b[from]
	var me := _side(piece)
	var enemy := 1 - me
	_b[from] = -1
	_b[to] = piece
	_key ^= ZOBRIST[from][piece] ^ ZOBRIST[to][piece]
	if piece == H.KING:
		_king = to
	var rec := PackedInt32Array([from, to, piece])
	for d in 4:
		var c := _next[to * 4 + d]
		if c >= 0 and _b[c] >= 0 and _b[c] != H.KING and _side(_b[c]) == enemy and _closes(_next[c * 4 + d], enemy):
			rec.append(c)
	if _n == 11 and (to % 11 == 0 or to % 11 == 10 or to < 11 or to >= 110):
		for d in 4:
			_shieldwall(to, d, me, rec)
	for i in range(3, rec.size()):
		var c := rec[i]
		_key ^= ZOBRIST[c][_b[c]]
		_count[enemy] -= 1
		_b[c] = -1
	rec.append(1 if me == 0 and _takes_king(to) else 0)
	return rec


func _unmake(rec: PackedInt32Array) -> void:
	var from := rec[0]
	var to := rec[1]
	var piece := rec[2]
	var enemy_piece := H.DEFENDER if piece == H.ATTACKER else H.ATTACKER
	for i in range(3, rec.size() - 1):
		var c := rec[i]
		_b[c] = enemy_piece
		_key ^= ZOBRIST[c][enemy_piece]
		_count[_side(enemy_piece)] += 1
	_b[to] = -1
	_b[from] = piece
	_key ^= ZOBRIST[from][piece] ^ ZOBRIST[to][piece]
	if piece == H.KING:
		_king = from


## Adds the row on the edge that a move to `at` closes the near end of, going in
## direction `d`, without the king (as HnefataflRules._shieldwall).
func _shieldwall(at: int, d: int, me: int, rec: PackedInt32Array) -> void:
	var out_dir := -1
	for side: int in [(d + 1) % 4, (d + 3) % 4]:
		if _next[at * 4 + side] < 0:
			out_dir = side
	if out_dir < 0:
		return
	var length := 0
	var taken := PackedInt32Array()
	var c := _next[at * 4 + d]
	while c >= 0 and _b[c] >= 0 and _side(_b[c]) == 1 - me:
		var front := _next[c * 4 + (out_dir ^ 2)]
		if _b[front] < 0 or _side(_b[front]) != me:
			return
		length += 1
		if _b[c] != H.KING:
			taken.append(c)
		c = _next[c * 4 + d]
	if length < 2 or c < 0:
		return
	if not ((_b[c] >= 0 and _side(_b[c]) == me) or _corner[c] == 1):
		return
	for t in taken:
		if not rec.slice(3).has(t):
			rec.append(t)


## Whether an attacker that has just moved to `at` takes the king (as the rules).
func _takes_king(at: int) -> bool:
	for d in 4:
		var k := _next[at * 4 + d]
		if k < 0 or _b[k] != H.KING:
			continue
		if _n == 7 and k != _throne:
			var beyond := _next[k * 4 + d]
			return beyond >= 0 and (_b[beyond] == H.ATTACKER or _corner[beyond] == 1)
		for e in 4:
			var c := _next[k * 4 + e]
			if c < 0:
				return false
			if _b[c] != H.ATTACKER and not (c == _throne and _b[c] < 0):
				return false
		return true
	return false


## Whether the king could slide into a corner now.
func _clear_to_corner() -> bool:
	for d in 4:
		var c := _next[_king * 4 + d]
		while c >= 0 and _b[c] < 0:
			if _corner[c] == 1:
				return true
			c = _next[c * 4 + d]
	return false


## Whether the king could slide to a square from which two corners are open.
func _fork() -> bool:
	for d in 4:
		var c := _next[_king * 4 + d]
		while c >= 0 and _b[c] < 0:
			if c % _n == 0 or c % _n == _n - 1 or c < _n or c >= _n * (_n - 1):
				var open := 0
				for e in 4:
					var q := _next[c * 4 + e]
					while q >= 0 and _b[q] < 0:
						if _corner[q] == 1:
							open += 1
						q = _next[q * 4 + e]
				if open >= 2:
					return true
			c = _next[c * 4 + d]
	return false


## The corners the king could slide into now, and those he could reach in two slides.
func _routes() -> Vector2i:
	var direct := 0
	var two := 0
	var seen := 0  # Corners counted for two slides, as bits.
	for d in 4:
		var c := _next[_king * 4 + d]
		while c >= 0 and _b[c] < 0:
			if _corner[c] == 1:
				direct += 1
			elif c % _n == 0 or c % _n == _n - 1 or c < _n or c >= _n * (_n - 1):
				# On an edge: which corners are clear along it?
				for e in 4:
					var q := _next[c * 4 + e]
					while q >= 0 and _b[q] < 0:
						if _corner[q] == 1:
							var bit := 1 << (0 if q == 0 else (1 if q == _n - 1 else (2 if q < _n * _n - 1 else 3)))
							if (seen & bit) == 0:
								seen |= bit
								two += 1
						q = _next[q * 4 + e]
			c = _next[c * 4 + d]
	return Vector2i(direct, two)


# ---------- Choosing a move ----------

## The move to play (HnefataflRules move numbers), or -1 with no move. time_cap_ms > 0
## shortens thinking, e.g. in the browser.
func choose_move(s: H.State, level: String, time_cap_ms := 0) -> int:
	var cfg: Dictionary = LEVELS.get(level, LEVELS["medium"])
	var time_ms := int(cfg["time_ms"])
	if time_cap_ms > 0:
		time_ms = mini(time_ms, time_cap_ms)
	return search(s, int(cfg["depth"]), time_ms, float(cfg["slip"]), int(cfg["slip_rank"]))


## Full control, used by levels and by the ladder.
func search(s: H.State, max_depth: int, time_ms: int, slip := 0.0, slip_rank := 1) -> int:
	_w = WEIGHTS.merged(tuning, true)
	if H.is_over(s):
		return -1
	var root := H.legal_moves(s)
	if root.is_empty():
		return -1
	if root.size() == 1:
		return root[0]
	_load(s)
	var me := s.turn
	nodes = 0
	depth_reached = 0
	_aborted = false
	_deadline = Time.get_ticks_msec() + time_ms
	if _table.size() > 300000:
		_table.clear()
	# Moves that end the game at once, judged by the rules themselves.
	var settled := {}  ## index -> value
	# Boards already seen twice with the king's side to move: if one attacker's slide could
	# bring one back, the attackers win by it, so the king's side keeps clear.
	var twice: Array = []
	if me == H.KINGS_SIDE:
		for k in s.history:
			if k.ends_with("|1") and s.history.count(k) >= H.REPEATS - 1 and not twice.has(k):
				twice.append(k)
	for i in root.size():
		var a := H.after(s, root[i])
		if H.is_over(a):
			if a.outcome == H.DRAW:
				settled[i] = 0
			else:
				settled[i] = WIN if (a.outcome == H.WIN_0) == (me == H.ATTACKERS) else -WIN
			if settled[i] == WIN:
				return root[i]
		elif not twice.is_empty() and _repeat_threat(a.board, twice):
			settled[i] = -WIN + 2  # The attackers could repeat a position a third time.
	var scored: Array = []  ## [value, index], best first.
	var first: Array = range(root.size())
	first.sort_custom(func(x: int, y: int) -> bool: return _rough(root[x]) > _rough(root[y]))
	for depth in range(1, max_depth + 1):
		var round_scores: Array = []
		var best := -WIN * 4
		var order: Array = first if scored.is_empty() else scored.map(func(e: Array) -> int: return e[1])
		for i: int in order:
			var v: int
			if settled.has(i):
				v = settled[i]
			else:
				var alpha := -WIN * 4 if slip > 0.0 or best == -WIN * 4 else best - 1
				var rec := _make(root[i])
				v = -_negamax(1 - me, depth - 1, -WIN * 4, -alpha, 1, rec)
				_unmake(rec)
				if _aborted:
					break
			best = maxi(best, v)
			round_scores.append([v, i])
		if _aborted:
			if scored.is_empty():
				scored = round_scores
			break
		round_scores.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		scored = round_scores
		depth_reached = depth
		if absi(scored[0][0]) > DECIDED:
			break  # Won or lost whatever happens; looking deeper changes nothing.
	if scored.is_empty():
		return root[first[0]]
	scored.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var best_value: int = scored[0][0]
	var pick: int = scored[0][1]
	# A slip never picks a move already seen to lose.
	var fair: Array = scored.filter(func(e: Array) -> bool: return e[0] > -DECIDED)
	if best_value <= DECIDED and slip > 0.0 and _rng.randf() < slip and fair.size() > 1:
		pick = fair[mini(_rng.randi_range(1, slip_rank), fair.size() - 1)][1]
	elif best_value <= DECIDED:
		var ties: Array = scored.filter(func(e: Array) -> bool: return e[0] == best_value)
		pick = ties[_rng.randi_range(0, ties.size() - 1)][1]
	return root[pick]


## Whether one attacker's slide turns `board` into one of the `twice` positions.
func _repeat_threat(board: PackedInt32Array, twice: Array) -> bool:
	for k: String in twice:
		var from := -1
		var to := -1
		var same := true
		for c in board.size():
			var then := -1 if k[c] == "." else int(k[c])
			if then == board[c]:
				continue
			if board[c] == H.ATTACKER and then == -1 and from < 0:
				from = c
			elif board[c] == -1 and then == H.ATTACKER and to < 0:
				to = c
			else:
				same = false
				break
		if not same or from < 0 or to < 0:
			continue
		# The two squares must share a row or column with nothing between.
		var fx := from % _n
		var fy := from / _n
		var tx := to % _n
		var ty := to / _n
		if fx != tx and fy != ty:
			continue
		var step := (1 if tx > fx else -1) if fy == ty else ((1 if ty > fy else -1) * _n)
		var c := from + step
		var clear := _special[to] == 0
		while clear and c != to:
			clear = board[c] == -1
			c += step
		if clear:
			return true
	return false


## A quick guess at a move's worth, for trying likely moves first: captures, then king
## moves, then moves next to the king.
func _rough(m: int) -> int:
	var cells := _n * _n
	var from := m / cells
	var to := m % cells
	var score := 0
	var me := _side(_b[from])
	for d in 4:
		var c := _next[to * 4 + d]
		if c < 0 or c == from:
			continue
		if _b[c] >= 0 and _b[c] != H.KING and _side(_b[c]) != me:
			var beyond := _next[c * 4 + d]
			if beyond >= 0 and beyond != from and ((_b[beyond] >= 0 and _side(_b[beyond]) == me) or (_b[beyond] < 0 and _special[beyond] == 1)):
				score += 100
		if c == _king:
			score += 20
	if _b[from] == H.KING:
		score += 30
	return score


func _negamax(me: int, depth: int, alpha: int, beta: int, ply: int, last: PackedInt32Array) -> int:
	nodes += 1
	if (nodes & 127) == 0 and Time.get_ticks_msec() >= _deadline:
		_aborted = true
		return 0
	# Did the move just played end the game?
	if last[last.size() - 1] == 1:
		return -(WIN - ply)  # The attackers took the king.
	if last[2] == H.KING and _corner[last[1]] == 1:
		return -(WIN - ply)  # He escaped.
	if me == 1 and _clear_to_corner():
		return WIN - ply - 1  # The king slides to a corner next.
	if me == 1 and _fork():
		return FORK  # He can open two corners at once; only one can be shut.
	if depth <= 0:
		return evaluate(me)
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
	var order: Array = Array(moves)
	if depth >= 2:
		var rough := {}
		for m in moves:
			rough[m] = _rough(m)
		order.sort_custom(func(x: int, y: int) -> bool: return rough[x] > rough[y])
	if tt_move >= 0 and moves.has(tt_move):
		order.erase(tt_move)
		order.push_front(tt_move)
	var best := -WIN * 4
	var best_m := -1
	for m: int in order:
		var rec := _make(m)
		var v := -_negamax(1 - me, depth - 1, -beta, -alpha, ply + 1, rec)
		_unmake(rec)
		if _aborted:
			return 0
		if v > best:
			best = v
			best_m = m
		alpha = maxi(alpha, v)
		if alpha >= beta:
			break
	var flag := EXACT
	if best <= alpha0:
		flag = UPPER
	elif best >= beta:
		flag = LOWER
	_table[key] = [depth, best, flag, best_m]
	return best


## A rule-of-thumb score for `me`: pieces left, the king's ways to the corners and how
## free he is, how close the attackers press him, and how well they guard the corners.
func evaluate(me: int) -> int:
	var score := _count[0] * int(_w["attacker"]) - _count[1] * int(_w["defender"])
	var routes := _routes()
	score -= routes.x * int(_w["route"]) + routes.y * int(_w["route2"])
	if me == 0 and routes.x >= 2:
		score -= DECIDED / 2  # He can go two ways; only one can be shut.
	var free := 0
	var press := 0
	var kx := _king % _n
	var ky := _king / _n
	for d in 4:
		var c := _next[_king * 4 + d]
		if c >= 0 and (_b[c] == H.ATTACKER or (c == _throne and _b[c] < 0)):
			press += 1
		while c >= 0 and _b[c] < 0:
			free += 1
			c = _next[c * 4 + d]
	score -= free * int(_w["freedom"])
	score += press * int(_w["press"])
	var far := _n - 1
	score += (mini(kx, far - kx) + mini(ky, far - ky)) * int(_w["near"])
	var guard := 0
	for g in _guards:
		if _b[g] == H.ATTACKER:
			guard += 1
	score += guard * int(_w["guard"])
	return score if me == 0 else -score
