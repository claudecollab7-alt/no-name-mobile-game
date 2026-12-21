class_name FanoronaPuzzles
extends RefCounted
## Puzzle goals for Fanorona, with exact proofs (BUILD_PLAN.md G13.7). A puzzle's answer
## is a whole turn: a step, or a capture and its chain, as the steps to play one after
## another. The puzzle screen uses the same functions to judge a turn once it is over and
## to pick the computer's toughest defence. You play the side to move.
##
## Goals:
##   "take": take `target` stones this turn, the most there are to take. Exactly one turn
##           takes that many.
##   "win":  win the game within n of your turns, whatever they do: they have no stones
##           left, or no move. Every winning first turn ends in the same position.
##
## The proofs search whole turns on FanoronaOpponent's board, playing them and taking them
## back. The draw rules don't come into it: the goals are too short for a third repeat or
## 50 turns each.

const F := preload("res://games/fanorona/fanorona_rules.gd")


## Searches wins for one side. Positions already settled are remembered, so one Search can
## serve a whole puzzle.
class Search:
	var e := FanoronaOpponent.new(1)
	var nodes := 0
	var budget := 0  ## When set, give up after this many positions (`gave_up`): the generator only.
	var gave_up := false
	var _known: Array = [{}, {}, {}, {}]  ## By turns left: position -> whether `me`, to move, wins.
	var _me := -1

	func load_state(s: F.State, me: int) -> void:
		if me != _me:
			_known = [{}, {}, {}, {}]
		_me = me
		e._load(s)

	func can_move(who: int) -> bool:
		for p in F.POINTS_COUNT:
			if e._b[p] != who:
				continue
			for d in 8:
				var to := e._step[p * 8 + d]
				if to >= 0 and e._b[to] < 0:
					return true
		return false

	func lost(who: int) -> bool:
		return e._count[who] == 0 or not can_move(who)

	## Does `_me`, to move, win within n turns, whatever the other side does?
	func wins(n: int) -> bool:
		if _known[n].has(e._key):
			return _known[n][e._key]
		var out := n > 1 and wins(1)
		if not out:
			var turns := e._turns(_me)
			for i: int in e._ordered(turns, -1):
				if turn_wins(turns[i], n):
					out = true
					break
		if not gave_up:
			_known[n][e._key] = out
		return out

	## After `_me` plays `t`, is the game won within n turns, this one counting as one?
	func turn_wins(t: Array, n: int) -> bool:
		if n == 1 and t[3].size() < e._count[1 - _me] and e._count[1 - _me] - t[3].size() > 6:
			return false  # Far too many left to be out of moves.
		e._make(_me, t)
		var out := holds(n - 1)
		e._unmake(_me, t)
		return out

	## The other side is to move: is every reply answered by a win within n more turns?
	func holds(n: int) -> bool:
		nodes += 1
		if budget > 0 and nodes > budget:
			gave_up = true
			return false
		var they := 1 - _me
		if lost(they):
			return true
		if n <= 0:
			return false
		var replies := e._turns(they)
		for i: int in e._ordered(replies, -1):
			e._make(they, replies[i])
			var ok := not lost(_me) and wins(n)
			e._unmake(they, replies[i])
			if not ok:
				return false
		return true


## A fresh position for a puzzle record.
static func position(p: Dictionary) -> F.State:
	return F.from_dict({"board": p["board"], "turn": int(p["turn"])})


static func answer(p: Dictionary) -> PackedInt32Array:
	return PackedInt32Array(p["answer"])


static func goal_text(p: Dictionary) -> String:
	if str(p["goal"]) == "win":
		return TranslationServer.translate("Win the game within %d turns, whatever they do.") % int(p["n"])
	return TranslationServer.translate("Take %d stones this turn, the most you can.") % int(p["target"])


## Plays a turn's steps from `s` (the original is left as it was).
static func after_turn(s: F.State, steps: PackedInt32Array) -> F.State:
	var a := s.copy()
	for m in steps:
		F.play(a, m)
	return a


## The turns that reach the goal from `s`, the start of your turn, with `n` of your turns
## left; each as its steps.
static func good_turns(p: Dictionary, s: F.State, n: int, search: Search = null) -> Array:
	var out: Array = []
	if F.is_over(s):
		return out
	if search == null:
		search = Search.new()
	search.load_state(s, s.turn)
	for t: Array in search.e._turns(s.turn):
		if str(p["goal"]) == "take":
			if t[3].size() == int(p["target"]):
				out.append(t[0])
		elif search.turn_wins(t, n):
			out.append(t[0])
	return out


## Whether your turn did its part: `s` is the position once it is over, `taken` the stones
## it took, `left` how many more turns you have.
static func turn_was_good(p: Dictionary, s: F.State, me: int, taken: int, left: int) -> bool:
	if str(p["goal"]) == "take":
		return taken >= int(p["target"])
	if F.is_over(s):
		return has_won(s, me)
	var search := Search.new()
	search.load_state(s, me)
	return search.holds(left)


static func has_won(s: F.State, me: int) -> bool:
	return F.result(s) == (F.WIN_0 if me == 0 else F.WIN_1)


## The computer's defence, as the steps to play: the reply that leaves you the fewest
## winning turns with `left` turns to go. After a right turn there is always one, so a
## reply leaving exactly one ends the search. With `time_ms` set it stops when time is up,
## with the toughest reply found so far (any reply is a fair defence: the puzzle's answer
## works against all of them).
static func toughest_reply(p: Dictionary, s: F.State, left: int, time_ms := 0) -> PackedInt32Array:
	var deadline := Time.get_ticks_msec() + time_ms
	var best := PackedInt32Array()
	var best_count := 1 << 30
	var search := Search.new()
	var gen := FanoronaOpponent.new(1)
	gen._load(s)
	var replies := gen._turns(s.turn)
	for i: int in gen._ordered(replies, -1):
		var a := after_turn(s, replies[i][0])
		var count := -1 if F.is_over(a) else good_turns(p, a, left, search).size()
		if count < best_count:
			best_count = count
			best = replies[i][0]
		if best_count <= 1 or (time_ms > 0 and Time.get_ticks_msec() >= deadline):
			break
	return best
