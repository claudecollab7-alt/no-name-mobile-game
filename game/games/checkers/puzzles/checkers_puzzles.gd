class_name CheckersPuzzles
extends RefCounted
## Puzzle goals for Checkers, both rule sets, with exact proofs (BUILD_PLAN.md G6.7).
## Every puzzle shipped was proven by these functions: only one first move achieves the
## goal, against every possible defence. The puzzle screen uses the same functions to
## judge moves and pick the computer's toughest defence. You play the side to move.
##
## Goals (n = how many of your moves):
##   "gain": after your n moves and their replies, you are at least `target` pieces
##           better off than at the start (a king counts as one piece), whatever they do
##   "win":  win the game within n of your moves: they lose every piece or have no move
##
## The proofs search with CheckersOpponent's move finder, playing moves on one board and
## taking them back. Draw rules don't come into it: the goals are a few moves long.

const C := preload("res://games/checkers/checkers_rules.gd")

static var nodes := 0  ## Positions searched (for the generator's report).


## A fresh position for a puzzle record.
static func position(p: Dictionary) -> C.State:
	return C.from_dict({"variant": p["variant"], "board": p["board"], "turn": int(p["turn"])})


static func goal_text(p: Dictionary) -> String:
	var n := int(p["n"])
	if str(p["goal"]) == "win":
		return TranslationServer.translate("Your move. Win the game within %d moves, whatever they do.") % n
	var pieces := "a piece" if int(p["target"]) == 1 else "two pieces"
	if n == 1:
		return TranslationServer.translate("Your move. Win %s: after their reply you're still ahead.") % TranslationServer.translate(pieces)
	return TranslationServer.translate("Your move. Win %s within %d moves, whatever they do.") % [TranslationServer.translate(pieces), n]


static func _engine(s: C.State) -> CheckersOpponent:
	var e := CheckersOpponent.new(1)
	e._variant = s.variant
	e._board = s.board.duplicate()
	e._key = 0
	return e


static func _pieces(e: CheckersOpponent, who: int) -> int:
	var n := 0
	for p in e._board:
		if C.owner(p) == who:
			n += 1
	return n


## Does `me`, to move, reach the goal within n of their moves, whatever the other side does?
## `base` is me's piece lead when the puzzle started (for "gain").
static func _reaches(e: CheckersOpponent, me: int, n: int, goal: String, target: int, base: int) -> bool:
	for m: PackedInt32Array in e._moves(me):
		if _move_reaches(e, me, m, n, goal, target, base):
			return true
	return false


## After `me` plays `m`, is the goal reached within n of me's moves (m counting as one)?
static func _move_reaches(e: CheckersOpponent, me: int, m: PackedInt32Array, n: int, goal: String, target: int, base: int) -> bool:
	nodes += 1
	var undo := e._make(m)
	var ok := true
	var replies := e._moves(1 - me)
	if replies.is_empty():
		ok = true  # They have no move (or no pieces): the game is won.
	elif goal == "win" and n <= 1:
		ok = false
	else:
		for r: PackedInt32Array in replies:
			var undo_r := e._make(r)
			var holds: bool
			if n <= 1:
				holds = _pieces(e, me) - _pieces(e, 1 - me) - base >= target
			else:
				holds = _reaches(e, me, n - 1, goal, target, base)
			e._unmake(r, undo_r)
			if not holds:
				ok = false
				break
	e._unmake(m, undo)
	return ok


## The rules' paths for every move that reaches the goal from `s`, with `n` of your
## moves left. `base` is your piece lead when the puzzle started.
static func good_moves(p: Dictionary, s: C.State, n: int, base: int) -> Array:
	var out: Array = []
	if C.result(s) != C.ONGOING:
		return out
	var e := _engine(s)
	var goal := str(p["goal"])
	var target := int(p.get("target", 0))
	for m: C.Move in C.legal_moves(s):
		var sm := PackedInt32Array([m.from_sq(), m.to_sq()])
		sm.append_array(m.captured)
		if _move_reaches(e, s.turn, sm, n, goal, target, base):
			out.append(m.path)
	return out


## Your piece lead in `s` (for "gain" goals).
static func lead(s: C.State, me: int) -> int:
	return C.count(s, me) - C.count(s, 1 - me)


## True when the goal is met in `s`, reached after your move (and their reply, if any).
static func is_solved(p: Dictionary, s: C.State, me: int, moves_left: int, base: int) -> bool:
	var res := C.result(s)
	if res == (C.WIN_0 if me == 0 else C.WIN_1):
		return true
	if str(p["goal"]) == "gain" and moves_left <= 0 and s.turn == me:
		return lead(s, me) - base >= int(p["target"])
	return false


## The computer's defence: the reply that leaves you the fewest good moves (and, if it
## can, keeps you from the goal altogether, which can only happen after a wrong move).
static func toughest_reply(p: Dictionary, s: C.State, moves_left: int, base: int) -> PackedInt32Array:
	var best := PackedInt32Array()
	var best_count := 1 << 30
	for r: C.Move in C.legal_moves(s):
		var after := C.after(s, r)
		var count := 0
		if moves_left > 0:
			count = good_moves(p, after, moves_left, base).size()
		else:
			count = lead(after, 1 - s.turn)  # Last reply: keep your lead as small as it can.
		if count < best_count:
			best_count = count
			best = r.path
	return best
