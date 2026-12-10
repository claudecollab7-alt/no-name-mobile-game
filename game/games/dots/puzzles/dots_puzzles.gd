class_name DotsPuzzles
extends RefCounted
## Puzzles for Dots and Boxes, with exact proofs (BUILD_PLAN.md G12.7). A puzzle is a
## position some way into a game, you to move, and one goal: take at least `target` of the
## `left` boxes still open, whatever they do. The target is the most you can take against
## the best defence, found by searching every line to the end of the game, so every line
## you draw must keep it in reach. Every puzzle shipped has exactly one right first line.
## The puzzle screen uses the same search to judge your later lines (there may be several
## right ones by then, such as which box of a chain to take first) and to pick the
## computer's toughest defence. You play the side to move.
##
## The search is DotsOpponent's full search (alpha-beta on a bit-per-line board with a
## table of positions), here with no time limit. One Solver keeps its table for a whole
## puzzle, so later positions come back fast.
##
## Themes, from the answer: "giveback" (boxes are on offer and the answer leaves some for
## them), "sacrifice" (a safe line is left, but the answer gives boxes away), "safe" (the
## one safe line that keeps control), "open" (no safe lines: which chain to open, and
## where).

const D := preload("res://games/dots/dots_rules.gd")
const AI := preload("res://games/dots/ai/dots_opponent.gd")

const THEME_TEXT := {
	"giveback": "Taking every box on offer would leave you to open the next chain. Leaving the last ones for them keeps you in control.",
	"sacrifice": "Giving boxes away now, while a safe line is still there, makes them run out of safe lines first.",
	"safe": "Only that line kept the count of safe lines in your favour, so they have to open the first chain.",
	"open": "With no safe lines left, what you open, and where, decides how much they can take and keep control.",
}


## Holds one search table for a puzzle's positions.
class Solver:
	var e: DotsOpponent

	func _init(size: int) -> void:
		e = AI.new(1)
		e._setup(size)

	## The most boxes the player to move can win by, over the boxes still open.
	func value(s: D.State) -> int:
		if D.is_over(s):
			return 0
		e._deadline = Time.get_ticks_msec() + 1000000000
		e._aborted = false
		return e._solve(AI.mask_of(s), -e._boxes - 1, e._boxes + 1)

	## How many boxes the player to move wins by, over the boxes still open, after `line`.
	func line_value(s: D.State, line: int) -> int:
		var a := D.after(s, line)
		var took := a.score[s.turn] - s.score[s.turn]
		return took + value(a) if a.turn == s.turn else took - value(a)

	## Every line that keeps the best result in reach.
	func good_lines(s: D.State) -> PackedInt32Array:
		var out := PackedInt32Array()
		if D.is_over(s):
			return out
		var best := -(1 << 30)
		for l in D.legal_moves(s):
			var v := line_value(s, l)
			if v > best:
				best = v
				out = PackedInt32Array([l])
			elif v == best:
				out.append(l)
		return out

	## The computer's defence for the player to move: a line that holds you to the
	## puzzle's target, and of those the one leaving you the fewest right lines when your
	## turn comes. With `time_ms` set, the narrowing stops when time is up (any line that
	## holds you to the target is a fair defence: the puzzle's answer works against all).
	func toughest(s: D.State, time_ms := 0) -> int:
		var deadline := Time.get_ticks_msec() + time_ms
		var best := PackedInt32Array()
		var best_v := -(1 << 30)
		for l in D.legal_moves(s):
			var v := line_value(s, l)
			if v > best_v:
				best_v = v
				best = PackedInt32Array([l])
			elif v == best_v:
				best.append(l)
		var pick := best[0]
		var fewest := 1 << 30
		for l in best:
			var a := D.after(s, l)
			if a.turn == s.turn or D.is_over(a):
				continue  # They go again: no choice of yours to narrow yet.
			var n := good_lines(a).size()
			if n < fewest:
				fewest = n
				pick = l
			if fewest <= 1 or (time_ms > 0 and Time.get_ticks_msec() >= deadline):
				break
		return pick


## A fresh position for a puzzle record: the score is the boxes each side holds.
static func position(p: Dictionary) -> D.State:
	var s := D.from_dict({"size": int(p["size"]), "lines": str(p["lines"]), "boxes": str(p["boxes"]), "turn": int(p["turn"])})
	s.score = PackedInt32Array([0, 0])
	for b in s.boxes:
		if b >= 0:
			s.score[b] += 1
	s.moves_played = D.line_count(s.size) - s.lines.count(-1)
	return s


static func goal_text(p: Dictionary) -> String:
	return TranslationServer.translate("Your move. Take at least %d of the %d boxes left, whatever they do.") % [int(p["target"]), int(p["left"])]


## What the answer was about, said once the puzzle is solved.
static func lesson(p: Dictionary) -> String:
	return TranslationServer.translate(str(THEME_TEXT.get(str(p.get("theme", "")), "")))


## The theme of `answer` in position `s` (see the top of this file).
static func theme_of(s: D.State, answer: int) -> String:
	var moves := D.legal_moves(s)
	var on_offer := Array(moves).any(func(l: int) -> bool: return D.closes(s, l) > 0)
	var any_safe := Array(moves).any(func(l: int) -> bool: return D.closes(s, l) == 0 and D.gives(s, l) == 0)
	if on_offer and D.closes(s, answer) == 0:
		return "giveback"
	if D.closes(s, answer) > 0:
		return "take"
	if D.gives(s, answer) == 0:
		return "safe"
	return "sacrifice" if any_safe else "open"


## The lines a careful beginner would draw: a box on offer if there is one, else a safe
## line, else one giving away as few boxes as possible. A puzzle is only kept if one of
## these is wrong.
static func natural_lines(s: D.State) -> PackedInt32Array:
	var moves := D.legal_moves(s)
	var take := PackedInt32Array()
	var safe := PackedInt32Array()
	for l in moves:
		if D.closes(s, l) > 0:
			take.append(l)
		elif D.gives(s, l) == 0:
			safe.append(l)
	if not take.is_empty():
		return take
	if not safe.is_empty():
		return safe
	var e := AI.new(1)
	e._setup(s.size)
	var mask := AI.mask_of(s)
	var fewest := 1 << 30
	var out := PackedInt32Array()
	for l in moves:
		var n := _given(e, mask, l)
		if n < fewest:
			fewest = n
			out = PackedInt32Array([l])
		elif n == fewest:
			out.append(l)
	return out


## Boxes the other side can take at once after `line` is drawn (greedily, in a row).
static func _given(e: DotsOpponent, mask: int, line: int) -> int:
	return int(e._greedy_take(mask | (1 << line))[0])
