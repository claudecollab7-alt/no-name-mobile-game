class_name DayakattamPuzzles
extends RefCounted
## Puzzle goals for Dayakattam (DISCUSSION.md section 36; BUILD_PLAN.md G9.7), in Ludo's
## "which token?" form (D88): the throw is shown, the goal is in words, and exactly one
## token reaches it, proven by these functions. The puzzle screen uses them to judge taps
## and to say why a token is wrong.
##
## Goals (you play the colour to move):
##   "capture"       capture a rival token with this throw
##   "escape"        move so that none of your tokens can be captured next throw
##   "safe_capture"  capture, and land where you can't be captured straight back
##   "two"           your throw earns another (1, 5, 6 or 12) and the next is shown too:
##                   capture with one of them, and end with none of your tokens in reach
## Out of reach: on a crossed (safe) square, off the board or home, or where no rival token
## could land with one throw (1 to 6, or 12), following its own route (round the outside
## again while that rival has no capture).

const L := preload("res://games/dayakattam/dayakattam_rules.gd")

const GOALS := ["capture", "escape", "safe_capture", "two"]
const DIFFICULTY := {"capture": 1, "escape": 2, "safe_capture": 3, "two": 4}


## A fresh position for a puzzle record, before the roll.
static func position(p: Dictionary) -> L.State:
	return L.from_dict({
		"seats": p["seats"], "tokens": p["tokens"], "cut": p.get("cut", []), "turn": int(p["turn"]),
		"phase": L.ROLL, "dice": 0, "places": p.get("places", []),
	})


## The puzzle's position with its first roll played: the player picks a token.
static func rolled(p: Dictionary) -> L.State:
	var s := position(p)
	L.roll(s, int(p["rolls"][0]))
	return s


static func goal_text(p: Dictionary) -> String:
	var r: Array = p["rolls"]
	match str(p["goal"]):
		"capture":
			return _t("You threw a %d. Capture a rival token.") % int(r[0])
		"escape":
			return _t("You threw a %d. Move so none of your tokens can be captured next throw.") % int(r[0])
		"safe_capture":
			return _t("You threw a %d. Capture, and land where you can't be captured back.") % int(r[0])
		"two":
			return _t("You threw a %d, so you throw again: a %d. Capture with one of them, and end with every token out of reach.") % [int(r[0]), int(r[1])]
	return ""


# ---------- Out of reach (D89) ----------

## The rival that could capture a token of `colour` standing at `pos` with one roll, as
## [rival colour, squares behind] (the nearest), or [] if it is out of reach.
static func threat(s: L.State, colour: int, pos: int) -> Array:
	if pos < 0 or pos >= L.HOME:
		return []
	var at := L.cell(colour, pos)
	if L.is_safe(at):
		return []
	var best := []
	for r in L.COLOURS:
		if r == colour or not s.seats[r] or s.places.has(r):
			continue
		for t in s.tokens_each:
			var q: int = s.tokens[r][t]
			if q < 0 or q >= L.HOME:
				continue
			var p := q
			for k in range(1, 13):
				p = (p + 1) % L.OUTER if not s.cut[r] and p < L.OUTER else p + 1
				if p > L.HOME:
					break
				if L.cell(r, p) == at:
					if L.THROWS.has(k) and (best.is_empty() or k < int(best[1])):
						best = [r, k]
					break
	return best


## The tokens of `colour` that a rival could capture next roll.
static func exposed(s: L.State, colour: int) -> Array:
	var out := []
	for t in s.tokens_each:
		if not threat(s, colour, s.tokens[colour][t]).is_empty():
			out.append(t)
	return out


# ---------- Goals ----------

## Moves token `t` in `s` (phase MOVE): [the position after, whether it captured].
static func after(s: L.State, t: int) -> Array:
	var a := s.copy()
	var r := L.move(a, t)
	return [a, not (r["captured"] as Array).is_empty()]


## True if moving token `t` now (the first roll) reaches the puzzle's goal; for "two",
## if some move with the second roll then does.
static func meets(p: Dictionary, s: L.State, t: int) -> bool:
	if not L.legal_moves(s).has(t):
		return false
	var me := s.turn
	var res := after(s, t)
	var a: L.State = res[0]
	var took: bool = res[1]
	match str(p["goal"]):
		"capture":
			return took
		"escape":
			return exposed(a, me).is_empty()
		"safe_capture":
			return took and threat(a, me, a.tokens[me][t]).is_empty()
		"two":
			if a.phase != L.ROLL or a.turn != me:
				return false
			L.roll(a, int(p["rolls"][1]))
			if a.phase != L.MOVE:
				return false
			for t2 in L.legal_moves(a):
				if second_meets(a, t2, took):
					return true
	return false


## In a "two" puzzle, after the second roll: true if moving `t2` completes the goal
## (`took`: the first move captured).
static func second_meets(s: L.State, t2: int, took: bool) -> bool:
	if not L.legal_moves(s).has(t2):
		return false
	var me := s.turn
	var res := after(s, t2)
	return (took or bool(res[1])) and exposed(res[0], me).is_empty()


## The tokens that reach the goal now, one per square (tokens sharing a square are one move).
static func answers(p: Dictionary, s: L.State) -> PackedInt32Array:
	var out := PackedInt32Array()
	var seen := {}
	for t in L.legal_moves(s):
		var pos: int = s.tokens[s.turn][t]
		if not seen.has(pos) and meets(p, s, t):
			seen[pos] = true
			out.append(t)
	return out


## In a "two" puzzle, the second-roll tokens that complete it.
static func second_answers(s: L.State, took: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in L.legal_moves(s):
		if second_meets(s, t, took):
			out.append(t)
	return out


# ---------- Why not ----------

## Why token `t` (the first roll) misses the goal, in a sentence.
static func why_not(p: Dictionary, s: L.State, t: int) -> String:
	var me := s.turn
	var res := after(s, t)
	var a: L.State = res[0]
	var took: bool = res[1]
	match str(p["goal"]):
		"capture":
			return _no_capture(s, t)
		"escape":
			return _still_exposed(a, me)
		"safe_capture":
			if not took:
				return _no_capture(s, t)
			var th := threat(a, me, a.tokens[me][t])
			return _t("That captures, but %s could throw a %d and capture it straight back.") % [_t(L.COLOUR_NAMES[th[0]]), int(th[1])]
		"two":
			return _t("After that move, no move with the %d both captures and leaves every token out of reach.") % int(p["rolls"][1])
	return ""


## Why `t2` (the second roll in a "two" puzzle) misses the goal.
static func why_not_second(s: L.State, t2: int, took: bool) -> String:
	var res := after(s, t2)
	if not took and not bool(res[1]):
		return _t("Neither move captured anything.")
	return _still_exposed(res[0], s.turn)


static func _no_capture(s: L.State, t: int) -> String:
	var me := s.turn
	var to := L.target(s, me, t, s.dice)
	if to >= 0 and to < L.HOME and L.is_safe(L.cell(me, to)):
		for r in L.COLOURS:
			if r != me and s.seats[r]:
				for k in s.tokens_each:
					var q: int = s.tokens[r][k]
					if q >= 0 and q < L.HOME and L.cell(r, q) == L.cell(me, to):
						return _t("That %s token is on a crossed square, so it can't be captured.") % _t(L.COLOUR_NAMES[r])
	return _t("That lands on an empty square: nothing to capture.")


static func _still_exposed(a: L.State, me: int) -> String:
	for t in a.tokens_each:
		var th := threat(a, me, a.tokens[me][t])
		if not th.is_empty():
			return _t("Then %s could throw a %d and capture one of your tokens.") % [_t(L.COLOUR_NAMES[th[0]]), int(th[1])]
	return _t("That doesn't reach the goal.")


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
