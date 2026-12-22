class_name HnefataflPuzzles
extends RefCounted
## Puzzle goals for Hnefatafl, with exact proofs (BUILD_PLAN.md G14.7). You play the side
## to move: the king's side gets the king out, the attackers capture him, within n of your
## moves, whatever the other side does. Exactly one first move does it, and none does it
## in fewer moves. The puzzle screen uses the same functions to judge each move and to
## pick the computer's toughest defence.
##
## A win is any win the rules give: for the king's side a corner, an exit fort or the
## attackers left with no move; for the attackers the king taken, a ring, or the king's
## side left with no move. The proofs search on HnefataflOpponent's fast board, which plays
## moves and captures exactly as the rules do; rings and forts are judged by the rules
## themselves, whenever one could have been made. The draw and repeat rules don't come
## into it: three moves each are too few to bring a position round a third time.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
## A square's eight neighbours in order round it (row, column steps); the even ones are
## beside it, the odd ones diagonal.
const RING := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]


## Searches wins for one side. Positions already settled are remembered, so one Search can
## serve a whole puzzle.
class Search:
	var e := HnefataflOpponent.new(1)
	var nodes := 0
	var budget := 0  ## When set, give up after this many positions (`gave_up`): the generator only.
	var gave_up := false
	var _wins: Array = [{}, {}, {}, {}]  ## By moves left: position -> whether `_me`, to move, wins.
	var _holds: Array = [{}, {}, {}, {}]  ## By moves left: position -> whether `_me` wins whatever is played.
	var _me := -1
	var _size := 0
	var _probe: H.State  ## For the rules' own ring and fort checks.

	func load_state(s: H.State, me: int) -> void:
		if me != _me or s.size != _size:
			_wins = [{}, {}, {}, {}]
			_holds = [{}, {}, {}, {}]
		_me = me
		_size = s.size
		_probe = H.new_game(s.size)
		e._load(s)

	## Whether `who` has any move.
	func can_move(who: int) -> bool:
		var cells := _size * _size
		for c in cells:
			var v: int = e._b[c]
			if v < 0 or (v == H.ATTACKER) != (who == H.ATTACKERS):
				continue
			for d in 4:
				var to: int = e._next[c * 4 + d]
				while to >= 0 and e._b[to] < 0:
					if v == H.KING or e._special[to] == 0:
						return true
					to = e._next[to * 4 + d]
		return false

	## After `mover` has played the move recorded in `rec`: has `mover` won?
	func won(mover: int, rec: PackedInt32Array) -> bool:
		if mover == H.ATTACKERS:
			if rec[rec.size() - 1] == 1:
				return true  # The king is taken.
			if _could_ring(rec) and not _side_on_edge() and _ringed():
				return true
		else:
			if rec[2] == H.KING and e._corner[rec[1]] == 1:
				return true  # He escaped.
			if _size == 11 and _on_edge(e._king) and _fort():
				return true
		return not can_move(1 - mover)

	## Whether the attackers' move in `rec` could have closed a ring: it took a piece (one
	## left outside may have gone), or the square it moved to splits the open ground.
	func _could_ring(rec: PackedInt32Array) -> bool:
		return rec.size() > 4 or _splits(rec[1], -1)

	## Whether an attacker on `to` (with `from` empty) could cut the open ground in two.
	## Going round its eight neighbours, the open ones (anything but an attacker, and off
	## the board, which joins the whole edge) fall into runs; only if two runs each hold a
	## square beside it, not just a diagonal, can it split them. With one, any way through
	## `to` can go round it instead.
	func _splits(to: int, from: int) -> bool:
		var r := to / _size
		var c := to % _size
		var open := PackedByteArray()
		open.resize(8)
		var walls := 0
		for i in 8:
			var rr: int = r + RING[i].x
			var cc: int = c + RING[i].y
			if rr < 0 or cc < 0 or rr >= _size or cc >= _size:
				open[i] = 1
			else:
				var q := rr * _size + cc
				open[i] = 1 if q == from or e._b[q] != H.ATTACKER else 0
			walls += 1 - open[i]
		if walls == 0:
			return false
		var start := 0
		while open[start] == 1:
			start += 1  # Begin at a wall, so no run wraps round.
		var runs := 0
		var in_run := false
		var beside := false
		for k in range(1, 9):
			var i := (start + k) % 8
			if open[i] == 1:
				in_run = true
				beside = beside or i % 2 == 0
			elif in_run:
				if beside:
					runs += 1
				in_run = false
				beside = false
		return runs >= 2

	func _on_edge(c: int) -> bool:
		var col := c % _size
		return col == 0 or col == _size - 1 or c < _size or c >= _size * (_size - 1)

	## Whether any of the king's side stands on the edge (then there is no ring).
	func _side_on_edge() -> bool:
		var far := _size - 1
		for i in _size:
			for c: int in [i, far * _size + i, i * _size, i * _size + far]:
				if e._b[c] > 0:
					return true
		return false

	func _ringed() -> bool:
		_probe.board = e._b.duplicate()
		return H.is_ringed(_probe)

	## The rules' fort check, after a quick look that rules most out: the squares the king
	## can walk to must have room and touch no attacker.
	func _fort() -> bool:
		var seen := {e._king: true}
		var todo := [e._king]
		var room := 0
		while not todo.is_empty():
			var c: int = todo.pop_back()
			for d in 4:
				var q: int = e._next[c * 4 + d]
				if q < 0 or seen.has(q):
					continue
				seen[q] = true
				if e._b[q] == H.ATTACKER:
					return false
				if e._b[q] < 0:
					room += 1
					todo.append(q)
		if room == 0:
			return false
		_probe.board = e._b.duplicate()
		return H.is_fort(_probe)

	## Whether piece `c` has a move.
	func _mobile(c: int) -> bool:
		var v: int = e._b[c]
		for d in 4:
			var to: int = e._next[c * 4 + d]
			while to >= 0 and e._b[to] < 0:
				if v == H.KING or e._special[to] == 0:
					return true
				to = e._next[to * 4 + d]
		return false

	## The pieces of `side` that have a move now. One move by the other side leaves them
	## none only if it deals with each: by taking it (next to the square moved to, or in
	## a shieldwall along the same edge on 11 x 11) or by filling the square it needed (in
	## line with it, at most two away, as only a throne or corner can be passed over).
	func _mobiles(side: int) -> PackedInt32Array:
		var out := PackedInt32Array()
		for c in _size * _size:
			var v: int = e._b[c]
			if v >= 0 and (v == H.ATTACKER) == (side == H.ATTACKERS) and _mobile(c):
				out.append(c)
		return out

	## Whether a move to `to` could leave all of `mobiles` without a move (see _mobiles).
	func _may_block(to: int, mobiles: PackedInt32Array) -> bool:
		var tr := to / _size
		var tc := to % _size
		for c in mobiles:
			if absi(c / _size - tr) + absi(c % _size - tc) <= 2:
				continue
			if _size == 11 and _same_edge(c, to):
				continue
			return false
		return true

	func _same_edge(a: int, b: int) -> bool:
		var far := _size - 1
		var ar := a / _size
		var ac := a % _size
		var br := b / _size
		var bc := b % _size
		return (ar == 0 and br == 0) or (ar == far and br == far) or (ac == 0 and bc == 0) or (ac == far and bc == far)

	## Could the attackers' move to `to` close a ring? Every piece of the king's side on the
	## edge must be taken by it (next to `to`, or in a shieldwall), and the move must either
	## take a piece or join two walls (see _could_ring). Judged on the board before the
	## move, which only errs towards yes.
	func _may_ring(from: int, to: int, on_edge: PackedInt32Array) -> bool:
		var tr := to / _size
		var tc := to % _size
		for c in on_edge:
			if absi(c / _size - tr) + absi(c % _size - tc) == 1:
				continue
			if _size == 11 and _same_edge(c, to):
				continue
			return false
		return _may_take(to) or _splits(to, from)

	## Could the attackers' move to `to` take a piece? Judged on the board before it, which
	## only errs towards yes.
	func _may_take(to: int) -> bool:
		var edge := _size == 11 and _on_edge(to)
		for d in 4:
			var c: int = e._next[to * 4 + d]
			if c >= 0 and e._b[c] >= 0 and e._b[c] != H.ATTACKER:
				if edge and _on_edge(c):
					return true  # A shieldwall could start here.
				var far: int = e._next[c * 4 + d]
				if far >= 0 and (e._b[far] == H.ATTACKER or (e._special[far] == 1 and e._b[far] < 0)):
					return true
		return false

	## Does `_me`, to move, win with this move? The same answer as trying every move, but
	## only the moves that could win are tried: for the king's side a corner (seen at once),
	## a fort (only with the king on the edge, or moving there) or leaving the attackers no
	## move; for the attackers the king taken (a move next to him), a ring or leaving the
	## king's side no move.
	func _wins_now() -> bool:
		var cells := _size * _size
		var king: int = e._king
		if _me == H.KINGS_SIDE:
			if e._clear_to_corner():
				return true
			var theirs := _mobiles(H.ATTACKERS)
			var king_on_edge := _on_edge(king)
			for m in e._moves(_me):
				var to := m % cells
				var fort := _size == 11 and (king_on_edge or (m / cells == king and _on_edge(to)))
				if (fort or _may_block(to, theirs)) and move_wins(m, 1):
					return true
			return false
		var mine := _mobiles(H.KINGS_SIDE)
		var on_edge := PackedInt32Array()
		for c in cells:
			if e._b[c] > 0 and _on_edge(c):
				on_edge.append(c)
		var kr := king / _size
		var kc := king % _size
		for m in e._moves(_me):
			var to := m % cells
			var next_to_king := absi(to / _size - kr) + absi(to % _size - kc) == 1
			if (next_to_king or _may_block(to, mine) or _may_ring(m / cells, to, on_edge)) and move_wins(m, 1):
				return true
		return false

	## The moves for `who`, the likeliest to matter first: the king's moves, moves next to
	## him and moves into his lines.
	func ordered(who: int) -> PackedInt32Array:
		var moves: PackedInt32Array = e._moves(who)
		var first := PackedInt32Array()
		var rest := PackedInt32Array()
		var cells := _size * _size
		var king: int = e._king
		var kr := king / _size
		var kc := king % _size
		for m in moves:
			var to := m % cells
			if m / cells == king or to / _size == kr or to % _size == kc:
				first.append(m)
			else:
				rest.append(m)
		first.append_array(rest)
		return first

	## Does `_me`, to move, win within n moves, whatever the other side does?
	func wins(n: int) -> bool:
		if _wins[n].has(e._key):
			return _wins[n][e._key]
		var out := false
		if n == 1:
			out = _wins_now()
		elif _me == H.KINGS_SIDE and e._clear_to_corner():
			out = true
		else:
			for m in ordered(_me):
				if move_wins(m, n):
					out = true
					break
				if gave_up:
					break
		if not gave_up:
			_wins[n][e._key] = out
		return out

	## After `_me` plays `m`, is the game won within n moves, this one counting as one?
	func move_wins(m: int, n: int) -> bool:
		nodes += 1
		if budget > 0 and nodes > budget:
			gave_up = true
			return false
		var rec: PackedInt32Array = e._make(m)
		var out := won(_me, rec) or (n > 1 and holds(n - 1))
		e._unmake(rec)
		return out

	## The other side is to move: is every reply answered by a win within n more moves?
	func holds(n: int) -> bool:
		nodes += 1
		if budget > 0 and nodes > budget:
			gave_up = true
			return false
		if _holds[n].has(e._key):
			return _holds[n][e._key]
		var they := 1 - _me
		var out := true
		for r in ordered(they):
			var rec: PackedInt32Array = e._make(r)
			var ok := not won(they, rec) and wins(n)
			e._unmake(rec)
			if not ok:
				out = false
				break
		if not gave_up:
			_holds[n][e._key] = out
		return out


## A fresh position for a puzzle record.
static func position(p: Dictionary) -> H.State:
	return H.from_dict({"size": int(p["size"]), "board": p["board"], "turn": int(p["turn"])})


static func answer(p: Dictionary) -> int:
	return int(p["answer"])


static func goal_text(p: Dictionary) -> String:
	var n := int(p["n"])
	if int(p["turn"]) == H.KINGS_SIDE:
		if n == 1:
			return TranslationServer.translate("Get the king out in one move.")
		return TranslationServer.translate("Get the king out within %d moves, whatever they do.") % n
	if n == 1:
		return TranslationServer.translate("Capture the king in one move.")
	return TranslationServer.translate("Capture the king within %d moves, whatever they do.") % n


## The moves that win from `s` (your move) within `n` of your moves.
static func good_moves(s: H.State, n: int, search: Search = null) -> PackedInt32Array:
	var out := PackedInt32Array()
	if H.is_over(s):
		return out
	if search == null:
		search = Search.new()
	search.load_state(s, s.turn)
	for m in search.ordered(s.turn):
		if search.move_wins(m, n):
			out.append(m)
	return out


## Whether your move did its part: `s` is the position after it, `left` how many more
## moves you have.
static func move_was_good(s: H.State, me: int, left: int) -> bool:
	if H.is_over(s):
		return has_won(s, me)
	if left <= 0:
		return false
	var search := Search.new()
	search.load_state(s, me)
	return search.holds(left)


static func has_won(s: H.State, me: int) -> bool:
	return H.result(s) == (H.WIN_0 if me == H.ATTACKERS else H.WIN_1)


## The computer's defence: the reply that leaves you the fewest winning moves with `left`
## moves to go. After a right move there is always one, so a reply leaving exactly one
## ends the search. With `time_ms` set it stops when time is up, with the toughest reply
## found so far (any reply is a fair defence: the puzzle's answer works against all).
static func toughest_reply(s: H.State, left: int, time_ms := 0) -> int:
	var deadline := Time.get_ticks_msec() + time_ms
	var best := -1
	var best_count := 1 << 30
	var search := Search.new()
	search.load_state(s, s.turn)
	var replies := search.ordered(s.turn)
	for r in replies:
		var a := H.after(s, r)
		var count := -1 if H.is_over(a) else good_moves(a, left, search).size()
		if count < best_count:
			best_count = count
			best = r
		if best_count <= 1 or (time_ms > 0 and Time.get_ticks_msec() >= deadline):
			break
	return best
