class_name PachisiPuzzles
extends RefCounted
## Puzzle goals for Pachisi (DISCUSSION.md section 42; BUILD_PLAN.md G15.7), in Ludo's
## "which token?" form (D88): the throw is shown, the goal is in words, and exactly one
## choice reaches it, proven by these functions. In Pachisi you may also pass, so Pass is
## one of the choices (PASS here), and sometimes it is the answer. The puzzle screen uses
## these to judge taps and to say why a choice is wrong.
##
## Goals (you play the colour to move; in Partners your partner's pieces are never a threat):
##   "capture"       capture a rival piece with this throw
##   "escape"        move (or pass) so none of your pieces can be captured next throw
##   "safe_capture"  capture, and land where you can't be captured straight back
##   "two"           a grace (6, 10 or 25) earns another throw, and the next is shown too:
##                   capture with one of them, and end with none of your pieces in reach
## Out of reach: on a castle, in your own column, in the Charkoni or home, or where no
## rival piece could land with one throw, along its own route (a rival's first throw
## brings a piece out as far as the throw, less one).

const P := preload("res://games/pachisi/pachisi_rules.gd")

const GOALS := ["capture", "escape", "safe_capture", "two"]
const DIFFICULTY := {"capture": 1, "escape": 2, "safe_capture": 3, "two": 4}
const PASS := -2  ## The choice to decline the throw.


## A fresh position for a puzzle record, before the throw.
static func position(p: Dictionary) -> P.State:
	return P.from_dict({
		"game": "pachisi", "partners": bool(p["partners"]), "seats": p["seats"], "tokens": p["tokens"],
		"started": p["started"], "turn": int(p["turn"]), "phase": P.ROLL, "dice": 0, "places": p.get("places", []),
	})


## The puzzle's position with its first throw played: the player picks a piece, or passes.
static func rolled(p: Dictionary) -> P.State:
	var s := position(p)
	P.roll(s, int(p["rolls"][0]))
	return s


static func goal_text(p: Dictionary) -> String:
	var r: Array = p["rolls"]
	match str(p["goal"]):
		"capture":
			return _t("You threw a %d. Capture a rival piece.") % int(r[0])
		"escape":
			return _t("You threw a %d. Keep every piece of yours out of reach: move one, or pass.") % int(r[0])
		"safe_capture":
			return _t("You threw a %d. Capture, and land where you can't be captured back.") % int(r[0])
		"two":
			return _t("You threw a %d, a grace, so you throw again: a %d. Capture with one of them, and end with every piece out of reach.") % [int(r[0]), int(r[1])]
	return ""


# ---------- Out of reach ----------

## The rival that could capture a piece of `colour` standing at `pos` with one throw, as
## [rival colour, throw] (the smallest throw), or [] if it is out of reach.
static func threat(s: P.State, colour: int, pos: int) -> Array:
	if pos < 0 or pos >= P.HOME:
		return []
	var at := P.cell(colour, pos)
	if P.is_castle(at):
		return []
	var best := []
	for r in P.COLOURS:
		if r == colour or not s.seats[r] or s.places.has(r) or not P.rivals(s, colour, r):
			continue
		for t in s.tokens_each:
			for k: int in P.THROWS:
				if not best.is_empty() and k >= int(best[1]):
					break
				var to := P.target(s, r, t, k)
				if to >= 0 and to < P.HOME and P.cell(r, to) == at:
					best = [r, k]
					break
	return best


## The pieces of `colour` that a rival could capture next throw.
static func exposed(s: P.State, colour: int) -> Array:
	var out := []
	for t in s.tokens_each:
		if not threat(s, colour, s.tokens[colour][t]).is_empty():
			out.append(t)
	return out


# ---------- Goals ----------

## Plays choice `t` in `s` (phase MOVE): a piece, or PASS. [the position after, whether it captured].
static func after(s: P.State, t: int) -> Array:
	var a := s.copy()
	if t == PASS:
		P.pass_throw(a)
		return [a, false]
	var r := P.move(a, t)
	return [a, not (r["captured"] as Array).is_empty()]


## The choices with the throw: every piece that can move, then PASS.
static func choices(s: P.State) -> Array:
	var out := Array(P.legal_moves(s))
	if s.phase == P.MOVE:
		out.append(PASS)
	return out


## True if choice `t` now (the first throw) reaches the puzzle's goal; for "two", if some
## choice with the second throw then does.
static func meets(p: Dictionary, s: P.State, t: int) -> bool:
	if not choices(s).has(t):
		return false
	var me := s.turn
	var res := after(s, t)
	var a: P.State = res[0]
	var took: bool = res[1]
	match str(p["goal"]):
		"capture":
			return took
		"escape":
			return exposed(a, me).is_empty()
		"safe_capture":
			return took and threat(a, me, a.tokens[me][t]).is_empty()
		"two":
			if a.phase != P.ROLL or a.turn != me:
				return false
			P.roll(a, int(p["rolls"][1]))
			if a.phase != P.MOVE:
				return false
			for t2: int in choices(a):
				if second_meets(a, t2, took):
					return true
	return false


## In a "two" puzzle, after the second throw: true if choice `t2` completes the goal
## (`took`: the first move captured).
static func second_meets(s: P.State, t2: int, took: bool) -> bool:
	if not choices(s).has(t2):
		return false
	var me := s.turn
	var res := after(s, t2)
	return (took or bool(res[1])) and exposed(res[0], me).is_empty()


## The choices that reach the goal now, one per square (pieces sharing a square are one move).
static func answers(p: Dictionary, s: P.State) -> Array:
	var out := []
	var seen := {}
	for t: int in choices(s):
		var key: int = s.tokens[s.turn][t] if t != PASS else -100
		if not seen.has(key) and meets(p, s, t):
			seen[key] = true
			out.append(t)
	return out


## In a "two" puzzle, the second-throw choices that complete it.
static func second_answers(s: P.State, took: bool) -> Array:
	var out := []
	for t: int in choices(s):
		if second_meets(s, t, took):
			out.append(t)
	return out


# ---------- Why not ----------

## Why choice `t` (the first throw) misses the goal, in a sentence.
static func why_not(p: Dictionary, s: P.State, t: int) -> String:
	var me := s.turn
	var res := after(s, t)
	var a: P.State = res[0]
	var took: bool = res[1]
	match str(p["goal"]):
		"capture", "safe_capture":
			if t == PASS:
				return _t("Passing captures nothing.")
			if not took:
				return _no_capture(s, t)
			var th := threat(a, me, a.tokens[me][t])
			return _t("That captures, but %s could throw a %d and capture it straight back.") % [_t(P.COLOUR_NAMES[th[0]]), int(th[1])]
		"escape":
			return _still_exposed(a, me)
		"two":
			var what := _t("passing") if t == PASS else _t("that move")
			return _t("After %s, no choice with the %d both captures and leaves every piece out of reach.") % [what, int(p["rolls"][1])]
	return ""


## Why `t2` (the second throw in a "two" puzzle) misses the goal.
static func why_not_second(s: P.State, t2: int, took: bool) -> String:
	var res := after(s, t2)
	if not took and not bool(res[1]):
		return _t("Neither choice captured anything.")
	return _still_exposed(res[0], s.turn)


static func _no_capture(s: P.State, t: int) -> String:
	var me := s.turn
	var to := P.target(s, me, t, s.dice)
	if to >= 0 and to < P.HOME:
		var at := P.cell(me, to)
		for r in P.COLOURS:
			if r == me or not s.seats[r]:
				continue
			for k in s.tokens_each:
				var q: int = s.tokens[r][k]
				if q >= 0 and q < P.HOME and P.cell(r, q) == at:
					if not P.rivals(s, me, r):
						return _t("That's your partner's piece: partners never capture each other.")
	return _t("That lands on an empty square: nothing to capture.")


static func _still_exposed(a: P.State, me: int) -> String:
	for t in a.tokens_each:
		var th := threat(a, me, a.tokens[me][t])
		if not th.is_empty():
			return _t("Then %s could throw a %d and capture one of your pieces.") % [_t(P.COLOUR_NAMES[th[0]]), int(th[1])]
	return _t("That doesn't reach the goal.")


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
