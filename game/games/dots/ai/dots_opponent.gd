class_name DotsOpponent
extends RefCounted
## Computer opponent for Dots and Boxes (DISCUSSION.md section 39). It works on its own
## copy of the board as one number, a bit for each line drawn, with the same line numbers
## as DotsRules. Thread-safe: it only reads the State given.
##
## The three levels:
## - Easy takes any box it can, otherwise draws a safe line half the time and any line
##   the rest, so it often gives boxes away.
## - Medium takes every box it can, draws safe lines (ones that leave no box with three
##   sides) while there are any, and then gives away as few boxes as it can.
## - Hard plays for the chains. Near the end it searches every line to the end of the game.
##   Before that: when it is offered a chain it takes all but the last two boxes and gives
##   those back (a "double-deal") whenever that makes the other player open the next
##   chain to its profit; once few safe lines are left it looks through them all to make
##   the other player run out first; and when it must open a chain it opens the one that
##   costs least, splitting a chain of two down the middle so it can't be double-dealt.
##
## Words used here: a box is "capturable" with three sides drawn. A "safe" line leaves
## every box beside it with at most two sides. Once no safe lines are left, the open boxes
## form chains (a row of boxes, each with two sides drawn, ending at the board's edge) and
## loops (a ring of them); every line then gives a chain or a loop away.

const D := preload("res://games/dots/dots_rules.gd")

const LEVELS := {
	"easy": {"safe": 0.5},
	"medium": {},
	"hard": {"exact": 22, "ms": 1500, "safe_search": 16},
}

var nodes := 0
var tuning := {}  ## Overrides for Hard's settings (ladder experiments).
var exact_used := false  ## Whether the last Hard move came from the full search.

var _rng := RandomNumberGenerator.new()
var _size := 0
var _lines := 0
var _boxes := 0
var _full := 0
var _bl := PackedInt32Array()  ## Each box's four lines, four entries a box.
var _lb := PackedInt32Array()  ## Each line's two boxes (-1 for the board's edge), two entries a line.
var _table := {}
var _safe_memo := {}
var _v_memo := {}
var _deadline := 0
var _aborted := false


func _init(seed_value := 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


func _hard_cfg(key: String) -> int:
	return int(tuning.get(key, LEVELS["hard"][key]))


func _setup(size: int) -> void:
	if size == _size:
		return
	_size = size
	_lines = D.line_count(size)
	_boxes = D.box_count(size)
	_full = (1 << _lines) - 1
	_bl = PackedInt32Array()
	for b in _boxes:
		_bl.append_array(D.box_lines(size, b))
	_lb = PackedInt32Array()
	for l in _lines:
		var two := D.line_boxes(size, l)
		_lb.append(two[0])
		_lb.append(two[1] if two.size() > 1 else -1)
	_v_memo = {}


static func mask_of(s: D.State) -> int:
	var m := 0
	for l in s.lines.size():
		if s.lines[l] >= 0:
			m |= 1 << l
	return m


## The line to draw (a DotsRules line number), or -1 when the game is over.
## time_cap_ms > 0 shortens thinking, e.g. in the browser, where search blocks the screen.
func choose_move(s: D.State, level: String, time_cap_ms := 0) -> int:
	if D.is_over(s):
		return -1
	_setup(s.size)
	var mask := mask_of(s)
	exact_used = false
	match level:
		"easy":
			return _easy(mask)
		"medium":
			return _medium(mask)
	var ms := _hard_cfg("ms")
	if time_cap_ms > 0:
		ms = mini(ms, time_cap_ms)
	return _hard(mask, ms)


# ---------- Looking at the board ----------

func _sides(mask: int, b: int) -> int:
	var o := b * 4
	return ((mask >> _bl[o]) & 1) + ((mask >> _bl[o + 1]) & 1) + ((mask >> _bl[o + 2]) & 1) + ((mask >> _bl[o + 3]) & 1)


func _open(mask: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for l in _lines:
		if mask & (1 << l) == 0:
			out.append(l)
	return out


## Boxes drawing `l` would close.
func _closes(mask: int, l: int) -> int:
	var n := 0
	for k in 2:
		var b := _lb[l * 2 + k]
		if b >= 0 and _sides(mask, b) == 3:
			n += 1
	return n


## The most sides any box beside `l` has.
func _most_beside(mask: int, l: int) -> int:
	var most := 0
	for k in 2:
		var b := _lb[l * 2 + k]
		if b >= 0:
			most = maxi(most, _sides(mask, b))
	return most


func _safe(mask: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for l in _lines:
		if mask & (1 << l) == 0 and _most_beside(mask, l) <= 1:
			out.append(l)
	return out


func _captures(mask: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for l in _lines:
		if mask & (1 << l) == 0 and _most_beside(mask, l) == 3:
			out.append(l)
	return out


## The other player taking every box they can: [boxes taken, the board after].
func _greedy_take(mask: int) -> Array:
	var taken := 0
	var again := true
	while again:
		again = false
		for l in _lines:
			if mask & (1 << l) == 0:
				var c := _closes(mask, l)
				if c > 0:
					taken += c
					mask |= 1 << l
					again = true
	return [taken, mask]


## Boxes the other player can take after `l` (which closes nothing).
func _gives(mask: int, l: int) -> int:
	return _greedy_take(mask | (1 << l))[0]


func _pick(list: PackedInt32Array) -> int:
	return list[_rng.randi_range(0, list.size() - 1)]


# ---------- Easy and Medium ----------

func _easy(mask: int) -> int:
	var caps := _captures(mask)
	if not caps.is_empty():
		return _pick(caps)
	var safe := _safe(mask)
	if not safe.is_empty() and _rng.randf() < float(LEVELS["easy"]["safe"]):
		return _pick(safe)
	return _pick(_open(mask))


func _medium(mask: int) -> int:
	var caps := _captures(mask)
	if not caps.is_empty():
		return _pick(caps)
	var safe := _safe(mask)
	if not safe.is_empty():
		return _pick(safe)
	return _fewest_given(mask)


## The line that gives the other player the fewest boxes (ties at random).
func _fewest_given(mask: int) -> int:
	var best := PackedInt32Array()
	var least := 1 << 30
	for l in _open(mask):
		var g := _gives(mask, l)
		if g < least:
			least = g
			best = PackedInt32Array([l])
		elif g == least:
			best.append(l)
	return _pick(best)


# ---------- Hard ----------

func _hard(mask: int, ms: int) -> int:
	var start := Time.get_ticks_msec()
	_table = {}
	_safe_memo = {}
	var open := _lines - _popcount(mask)
	if open <= _hard_cfg("exact"):
		_aborted = false
		_deadline = start + ms * 3 / 5
		var m := _solve_root(mask)
		if m >= 0:
			exact_used = true
			return m
	_aborted = false
	_deadline = start + ms
	var caps := _captures(mask)
	if not caps.is_empty():
		return _hard_capture(mask)
	var safe := _safe(mask)
	if not safe.is_empty():
		if safe.size() <= _hard_cfg("safe_search"):
			var m := _safe_root(mask, safe)
			if m >= 0:
				return m
		return _pick(safe)
	return _open_cheapest(mask)


func _popcount(x: int) -> int:
	var n := 0
	while x != 0:
		x &= x - 1
		n += 1
	return n


## A capturable box where taking or declining is a real choice. Either box `b` (three
## sides) leads into a box with two sides that ends the chain, so the last two boxes can
## be given back by drawing that box's far line instead; or `b` is one end of the last
## four boxes of an opened loop, which can be given back as two pairs by drawing the
## line across their middle. Returns [line to take, line that gives them back], or []
## when taking is simply right.
func _double_deal_at(mask: int, b: int) -> Array:
	var take := _open_side(mask, b, -1)
	var b2 := _across(take, b)
	if b2 < 0 or _sides(mask, b2) != 2:
		return []
	var far := _open_side(mask, b2, take)
	var b3 := _across(far, b2)
	if b3 < 0 or _sides(mask, b3) < 2:
		return [take, far]  # The end of a chain.
	if _sides(mask, b3) == 2:
		var on := _open_side(mask, b3, far)
		var b4 := _across(on, b3)
		if b4 >= 0 and b4 != b and _sides(mask, b4) == 3:
			return [take, far]  # The last four of a loop: `far` is the middle line.
	return []  # The chain goes on (or another box is being taken there).


## An undrawn line of box `b` other than `not_this`.
func _open_side(mask: int, b: int, not_this: int) -> int:
	for k in 4:
		var l := _bl[b * 4 + k]
		if l != not_this and mask & (1 << l) == 0:
			return l
	return -1


## The box on the other side of line `l` from box `b`, or -1 at the edge.
func _across(l: int, b: int) -> int:
	var a := _lb[l * 2]
	return _lb[l * 2 + 1] if a == b else a


## The capturable boxes, split into those simply taken and the double-deal choices.
func _capture_options(mask: int) -> Array:
	var plain := PackedInt32Array()
	var choices: Array = []
	for b in _boxes:
		if _sides(mask, b) == 3:
			var dd := _double_deal_at(mask, b)
			if dd.is_empty():
				plain.append(_open_side(mask, b, -1))
			elif not choices.any(func(c: Array) -> bool: return c[1] == dd[1]):
				choices.append(dd)  # An opened loop's two ends are one choice.
	return [plain, choices]


## Offered boxes: take them, except perhaps the last two of the last chain.
func _hard_capture(mask: int) -> int:
	var opts := _capture_options(mask)
	var plain: PackedInt32Array = opts[0]
	var choices: Array = opts[1]
	if not plain.is_empty():
		return plain[0]
	if choices.size() > 1:
		return choices[0][0]
	var take: int = choices[0][0]
	var back: int = choices[0][1]
	var given: Array = _greedy_take(mask | (1 << back))  # Two boxes, or four from a loop.
	var n: int = given[0]
	var after: int = given[1]
	if not _safe(after).is_empty():
		return take  # Safe lines left elsewhere: no reason to give anything back.
	# Taking them, we must open the rest: +n + V. Giving them back, they take them and must
	# open it: -n - V. Give them back when V < -n.
	var v := _value(after)
	return back if v < -n else take


## Few safe lines left: try them all to see who will have to open the first chain.
func _safe_root(mask: int, safe: PackedInt32Array) -> int:
	var best := PackedInt32Array()
	var best_v := -(1 << 30)
	for l in safe:
		var v := -_safe_value(mask | (1 << l))
		if _aborted:
			return -1
		if v > best_v:
			best_v = v
			best = PackedInt32Array([l])
		elif v == best_v:
			best.append(l)
	return _pick(best)


func _safe_value(mask: int) -> int:
	if _safe_memo.has(mask):
		return _safe_memo[mask]
	nodes += 1
	if nodes % 256 == 0 and Time.get_ticks_msec() > _deadline:
		_aborted = true
	if _aborted:
		return 0
	var safe := _safe(mask)
	var v := 0
	if safe.is_empty():
		v = _value(mask)
	else:
		v = -(1 << 30)
		for l in safe:
			v = maxi(v, -_safe_value(mask | (1 << l)))
	_safe_memo[mask] = v
	return v


## No safe lines and nothing to take: open the chain or loop that costs least.
func _open_cheapest(mask: int) -> int:
	var parts := _parts(mask)
	if not parts["simple"]:
		var m := _solve_root(mask)  # Few lines worth trying here: search them.
		return m if m >= 0 else _fewest_given(mask)
	var comps: Array = parts["comps"]
	var best := -1
	var best_v := -(1 << 30)
	for i in comps.size():
		var c: int = comps[i]
		var rest := comps.duplicate()
		rest.remove_at(i)
		var v := -_opponent_gain(c, _v(rest))
		if v > best_v:
			best_v = v
			best = i
	return _opening_line(mask, parts["boxes"][best], comps[best])


## What the other player nets from a chain (c > 0) or loop (c < 0) opened for them, when
## the rest is worth `vr` to whoever must open it: take it all and open next, or give back
## the last two (four for a loop) and make the opener open next.
static func _opponent_gain(c: int, vr: int) -> int:
	var n := absi(c)
	var g := n + vr
	if c >= 3:
		g = maxi(g, n - 4 - vr)
	elif c < 0:
		g = maxi(g, n - 8 - vr)
	return g


## The line that opens a component: a chain of two down the middle (so it can't be given
## back), a longer chain at one end, a loop anywhere.
func _opening_line(mask: int, boxes: Array, c: int) -> int:
	if c == 2:
		var a: int = boxes[0]
		var b: int = boxes[1]
		for k in 4:
			var l := _bl[a * 4 + k]
			if mask & (1 << l) == 0 and _across(l, a) == b:
				return l
	var first: int = boxes[0]
	if c > 0:
		for k in 4:
			var l := _bl[first * 4 + k]
			if mask & (1 << l) == 0 and _across(l, first) < 0:
				return l  # The chain's end at the board's edge.
	return _open_side(mask, first, -1)


## What the position is worth to the player who must move, once no safe lines are left
## and nothing can be taken: every move opens a chain or a loop. Plain chains and loops
## are worked out from their sizes; where a box joins three or four of them, by search
## (only a few lines per chain are worth trying), or a rough guess when time runs out.
func _value(mask: int) -> int:
	var parts := _parts(mask)
	if parts["simple"] or _aborted:
		return _v(parts["comps"])
	var v := _solve(mask, -_boxes - 1, _boxes + 1)
	return _v(parts["comps"]) if _aborted else v


## Value of a set of chains (c > 0) and loops (c < 0) for the player who must open one.
func _v(comps: Array) -> int:
	if comps.is_empty():
		return 0
	var sorted := comps.duplicate()
	sorted.sort()
	var key := str(sorted)
	if _v_memo.has(key):
		return _v_memo[key]
	var best := -(1 << 30)
	var tried := {}
	for i in sorted.size():
		var c: int = sorted[i]
		if tried.has(c):
			continue
		tried[c] = true
		var rest := sorted.duplicate()
		rest.remove_at(i)
		best = maxi(best, -_opponent_gain(c, _v(rest)))
	_v_memo[key] = best
	return best


## The open boxes as chains and loops: {"comps": sizes (loops negative), "boxes": each
## one's boxes in order from an end, "simple": false when some open box has three or four
## open sides (a junction), in which case junction boxes are counted into a neighbouring
## chain, a rough guess}.
func _parts(mask: int) -> Dictionary:
	var seen := {}
	var comps: Array = []
	var lists: Array = []
	var simple := true
	var junctions: Array = []
	for b in _boxes:
		var s := _sides(mask, b)
		if s < 2:
			simple = false
			junctions.append(b)
			seen[b] = true
	# Chains first: walk from each box with an open edge line, or touching a junction.
	for b in _boxes:
		if seen.has(b) or _sides(mask, b) == 4:
			continue
		if not _is_end(mask, b, seen):
			continue
		var run := _walk(mask, b, seen)
		comps.append(run.size())
		lists.append(run)
	# What's left goes round in loops.
	for b in _boxes:
		if seen.has(b) or _sides(mask, b) == 4:
			continue
		var ring := _walk(mask, b, seen)
		comps.append(-ring.size())
		lists.append(ring)
	for j: int in junctions:
		if comps.is_empty():
			comps.append(1)
			lists.append([j])
		else:
			var longest := 0
			for i in comps.size():
				if absi(comps[i]) > absi(comps[longest]):
					longest = i
			comps[longest] = comps[longest] + (1 if comps[longest] > 0 else -1)
	return {"comps": comps, "boxes": lists, "simple": simple}


## Whether box `b` ends a chain: an open line to the edge or to a box already set aside.
func _is_end(mask: int, b: int, seen: Dictionary) -> bool:
	for k in 4:
		var l := _bl[b * 4 + k]
		if mask & (1 << l) == 0:
			var o := _across(l, b)
			if o < 0 or (seen.has(o) and _sides(mask, o) < 2):
				return true
	return false


## The boxes joined to `b` through open lines, in order, marking them seen.
func _walk(mask: int, b: int, seen: Dictionary) -> Array:
	var out: Array = []
	var at := b
	while at >= 0 and not seen.has(at):
		seen[at] = true
		out.append(at)
		var next := -1
		for k in 4:
			var l := _bl[at * 4 + k]
			if mask & (1 << l) == 0:
				var o := _across(l, at)
				if o >= 0 and not seen.has(o) and _sides(mask, o) >= 2:
					next = o
					break
		at = next
	return out


# ---------- The full search, near the end ----------

## Searches every line to the end of the game; -1 if time ran out.
func _solve_root(mask: int) -> int:
	var moves := _search_moves(mask)
	if moves.size() == 1:
		return moves[0]  # A box simply taken: nothing to weigh.
	var best := PackedInt32Array()
	var best_v := -(1 << 30)
	for l in moves:
		var c := _closes(mask, l)
		var child := mask | (1 << l)
		var v := c + _solve(child, -_boxes - 1, _boxes + 1) if c > 0 else -_solve(child, -_boxes - 1, _boxes + 1)
		if _aborted:
			return -1
		if v > best_v:
			best_v = v
			best = PackedInt32Array([l])
		elif v == best_v:
			best.append(l)
	return _pick(best)


## The moves worth searching. With boxes on offer: take one, or, at the last two boxes of
## a chain, take them or give them back (Barker and Korf showed nothing else need be
## tried). Otherwise every line, safe ones first, then those giving least.
func _search_moves(mask: int) -> PackedInt32Array:
	var opts := _capture_options(mask)
	var plain: PackedInt32Array = opts[0]
	var choices: Array = opts[1]
	if not plain.is_empty():
		return PackedInt32Array([plain[0]])
	if choices.size() > 1:
		return PackedInt32Array([choices[0][0]])
	if choices.size() == 1:
		return PackedInt32Array([choices[0][0], choices[0][1]])
	if _safe(mask).is_empty():
		return _loony_moves(mask)
	var safe := PackedInt32Array()
	var rest := PackedInt32Array()
	for l in _lines:
		if mask & (1 << l) == 0:
			if _most_beside(mask, l) <= 1:
				safe.append(l)
			else:
				rest.append(l)
	safe.append_array(rest)
	return safe


## With no safe lines and nothing to take, the lines worth trying: both ends of each
## chain (the line from its end box to the edge or to a box joining chains), the middle
## of a chain of two (which can't be given back), and one line of each loop. A line
## inside a longer chain does just what an end line does.
func _loony_moves(mask: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var covered := {}
	var inner := PackedInt32Array()
	for l in _lines:
		if mask & (1 << l) != 0:
			continue
		var a := _lb[l * 2]
		var b := _lb[l * 2 + 1]
		var a2 := a >= 0 and _sides(mask, a) == 2
		var b2 := b >= 0 and _sides(mask, b) == 2
		if a2 and b2:
			inner.append(l)
			continue
		out.append(l)
		for x in [a, b]:
			if x >= 0 and _sides(mask, x) == 2 and not covered.has(x):
				_walk(mask, x, covered)
	for l in inner:
		var a := _lb[l * 2]
		var b := _lb[l * 2 + 1]
		if not covered.has(a):
			_walk(mask, a, covered)  # A loop: one line of it is enough.
			out.append(l)
		elif _chain_of_two(mask, a, b, l):
			out.append(l)
	return out


## Whether boxes `a` and `b`, joined by `l`, make a whole chain of two.
func _chain_of_two(mask: int, a: int, b: int, l: int) -> bool:
	for pair in [[a, b], [b, a]]:
		var far := _open_side(mask, pair[0], l)
		var o := _across(far, pair[0])
		if o >= 0 and _sides(mask, o) == 2:
			return false
	return true


## The most boxes the player to move can still win over the other, from here.
func _solve(mask: int, alpha: int, beta: int) -> int:
	if mask == _full:
		return 0
	nodes += 1
	if nodes % 512 == 0 and Time.get_ticks_msec() > _deadline:
		_aborted = true
	if _aborted:
		return 0
	var a0 := alpha
	var entry: Array = _table.get(mask, [])
	if not entry.is_empty():
		var tv: int = entry[0]
		match int(entry[1]):
			0:
				return tv
			1:
				alpha = maxi(alpha, tv)
			2:
				beta = mini(beta, tv)
		if alpha >= beta:
			return tv
	var best := -(1 << 30)
	for l in _search_moves(mask):
		var c := _closes(mask, l)
		var child := mask | (1 << l)
		var v := 0
		if c > 0:
			v = c + _solve(child, alpha - c, beta - c)
		else:
			v = -_solve(child, -beta, -alpha)
		if v > best:
			best = v
		alpha = maxi(alpha, v)
		if alpha >= beta:
			break
	if not _aborted:
		var flag := 0
		if best <= a0:
			flag = 2
		elif best >= beta:
			flag = 1
		_table[mask] = [best, flag]
	return best
