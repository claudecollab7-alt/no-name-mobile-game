class_name MorrisPuzzles
extends RefCounted
## Puzzle goals for Nine Men's Morris, with exact proofs (BUILD_PLAN.md G11.7). Every
## puzzle shipped was proven by these functions: only one first move achieves the goal,
## against every possible defence. A move here is the whole move, as the rules number it:
## the stone, the point it goes to, and the stone it takes. The puzzle screen uses the
## same functions to judge moves and pick the computer's toughest defence. You play the
## side to move.
##
## Goals (n = how many of your moves):
##   "gain": after your n moves and their replies, you are at least `target` stones better
##           off than at the start (stones still to place count), whatever they do
##   "win":  win the game within n of your moves: they are down to two stones, or have
##           no move on their turn
##
## The proofs search on MorrisOpponent's board, playing moves and taking them back. The
## draw rules don't come into it: the goals are too short for a third repeat or 50 moves.

const M := preload("res://games/morris/morris_rules.gd")

static var nodes := 0  ## Positions searched (for the generator's report).


## A fresh position for a puzzle record.
static func position(p: Dictionary) -> M.State:
	return M.from_dict({"board": p["board"], "in_hand": p["in_hand"], "turn": int(p["turn"])})


static func goal_text(p: Dictionary) -> String:
	var n := int(p["n"])
	if str(p["goal"]) == "win":
		return TranslationServer.translate("Your move. Win the game within %d moves, whatever they do.") % n
	var stones := "a stone" if int(p["target"]) == 1 else "two stones"
	if n == 1:
		return TranslationServer.translate("Your move. Win %s: after their reply you're still ahead.") % TranslationServer.translate(stones)
	return TranslationServer.translate("Your move. Win %s within %d moves, whatever they do.") % [TranslationServer.translate(stones), n]


static func _engine(s: M.State) -> MorrisOpponent:
	var e := MorrisOpponent.new(1)
	e._board = s.board.duplicate()
	e._hand = s.in_hand.duplicate()
	e._count = PackedInt32Array([M.on_board(s, 0), M.on_board(s, 1)])
	e._key = 0
	return e


static func _stones(e: MorrisOpponent, who: int) -> int:
	return e._hand[who] + e._count[who]


## True when `who`, about to move, has lost: down to two stones, or no move.
static func _lost(e: MorrisOpponent, who: int) -> bool:
	if _stones(e, who) < 3:
		return true
	return e._hand[who] == 0 and e._count[who] > 3 and not e._can_step(who)


## Does `me`, to move, reach the goal within n moves, whatever the other side does?
## `base` is me's stone lead when the puzzle started (for "gain").
static func _reaches(e: MorrisOpponent, me: int, n: int, goal: String, target: int, base: int) -> bool:
	for m in e._moves(me):
		if _move_reaches(e, me, m, n, goal, target, base):
			return true
	return false


## After `me` plays `m`, is the goal reached within n of me's moves (m counting as one)?
static func _move_reaches(e: MorrisOpponent, me: int, m: int, n: int, goal: String, target: int, base: int) -> bool:
	nodes += 1
	e._make(me, m)
	var ok := true
	if _lost(e, 1 - me):
		ok = true  # Down to two, or no move: the game is won.
	elif goal == "win" and n <= 1:
		ok = false
	elif not _still_possible(e, me, n - 1, goal, target, base):
		ok = false
	else:
		for r in _replies(e, 1 - me):
			e._make(1 - me, r)
			var holds: bool
			if _lost(e, me):
				holds = false
			elif n <= 1:
				holds = _stones(e, me) - _stones(e, 1 - me) - base >= target
			else:
				holds = _reaches(e, me, n - 1, goal, target, base)
			e._unmake(1 - me, r)
			if not holds:
				ok = false
				break
	e._unmake(me, m)
	return ok


## Cuts lines that can't reach the goal, after one of me's moves with `left` more to come.
## Each move takes at most one stone, and replies never add to me's lead. To win, they
## must be down to two, unless they could be left with no move: only once they have no
## stones left to place.
static func _still_possible(e: MorrisOpponent, me: int, left: int, goal: String, target: int, base: int) -> bool:
	if goal == "gain":
		return _stones(e, me) - _stones(e, 1 - me) - base + left >= target
	if _stones(e, 1 - me) - left < 3:
		return true
	return e._hand[1 - me] <= left


## Their replies, the ones that take a stone first (they refute most lines soonest).
static func _replies(e: MorrisOpponent, who: int) -> PackedInt32Array:
	var takes := PackedInt32Array()
	var rest := PackedInt32Array()
	for r in e._moves(who):
		if M.take_of(r) != M.NONE:
			takes.append(r)
		else:
			rest.append(r)
	takes.append_array(rest)
	return takes


## Every move that reaches the goal from `s`, with `n` of your moves left. `base` is your
## stone lead when the puzzle started.
static func good_moves(p: Dictionary, s: M.State, n: int, base: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if M.is_over(s):
		return out
	var e := _engine(s)
	var goal := str(p["goal"])
	var target := int(p.get("target", 0))
	for m in M.legal_moves(s):
		if _move_reaches(e, s.turn, m, n, goal, target, base):
			out.append(m)
	return out


## Your stone lead in `s` (stones still to place count).
static func lead(s: M.State, me: int) -> int:
	return M.pieces_left(s, me) - M.pieces_left(s, 1 - me)


## True when the goal is met in `s`, reached after your move (and their reply, if any).
static func is_solved(p: Dictionary, s: M.State, me: int, moves_left: int, base: int) -> bool:
	if M.result(s) == (M.WIN_0 if me == 0 else M.WIN_1):
		return true
	if str(p["goal"]) == "gain" and moves_left <= 0 and s.turn == me:
		return lead(s, me) - base >= int(p["target"])
	return false


## The computer's defence: the reply that leaves you the fewest good moves. After a right
## move there is always at least one, so a reply leaving exactly one ends the search.
## Replies that take a stone are tried first. With `time_ms` set, it stops when time is up
## and plays the toughest reply found so far (any reply is still a fair defence: the
## puzzle's answer works against all of them).
static func toughest_reply(p: Dictionary, s: M.State, moves_left: int, base: int, time_ms := 0) -> int:
	var deadline := Time.get_ticks_msec() + time_ms
	var best := -1
	var best_count := 1 << 30
	var replies := PackedInt32Array()
	var quiet := PackedInt32Array()
	for r in M.legal_moves(s):
		if M.take_of(r) != M.NONE:
			replies.append(r)
		else:
			quiet.append(r)
	replies.append_array(quiet)
	for r in replies:
		var a := M.after(s, r)
		var count := 0
		if M.is_over(a):
			count = -1000  # A reply that wins or draws the game outright.
		elif moves_left > 0:
			count = good_moves(p, a, moves_left, base).size()
		else:
			count = lead(a, 1 - s.turn)  # Last reply: keep your lead as small as it can.
		if count < best_count:
			best_count = count
			best = r
		if moves_left > 0 and best_count <= 1:
			break
		if time_ms > 0 and Time.get_ticks_msec() >= deadline:
			break
	return best
