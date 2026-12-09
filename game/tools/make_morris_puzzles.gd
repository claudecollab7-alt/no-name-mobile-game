extends SceneTree
## Puzzle generator for Nine Men's Morris (BUILD_PLAN.md G11.7). Plays varied computer
## games (a few random placements, then short searches with slips and the odd random
## move), and keeps only positions where MorrisPuzzles proves exactly one right first move
## (the whole move: stone, point and the stone taken). Writes
## games/morris/puzzles/morris_puzzle_data.gd.
##   godot --headless --path game -s res://tools/make_morris_puzzles.gd -- --games=300
## --top-up=win3 keeps the puzzles already written and searches only for more of that
## kind (with --seed= for different games), then writes them all again.

const M := preload("res://games/morris/morris_rules.gd")
const OUT := "res://games/morris/puzzles/morris_puzzle_data.gd"
## Kinds, easiest first: [goal, n, target, difficulty, how many].
const KINDS := {
	"gain1": ["gain", 1, 1, 1, 25],
	"gain2": ["gain", 2, 1, 2, 25],
	"gain2x2": ["gain", 2, 2, 3, 15],
	"win2": ["win", 2, 0, 4, 15],
	"win3": ["win", 3, 0, 5, 10],
}
const WIN_STONES := 12  ## Only look for wins with this many stones left in all, or fewer.
const WIN3_STONES := 10  ## And for wins in 3 with this many or fewer (search cost).
const SPARE := 2  ## Candidates to collect, as a multiple of the quota.

var _rng := RandomNumberGenerator.new()
var _only := ""  ## --top-up: the one kind to search for.
var _kept: Array = []  ## --top-up: the puzzles already written.


func _init() -> void:
	var games := 400
	_rng.seed = 1111
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--seed="):
			_rng.seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--top-up="):
			_only = arg.trim_prefix("--top-up=")
			_kept = (load(OUT).get("PUZZLES") as Array).duplicate(true)
	var t0 := Time.get_ticks_msec()
	var list := _make(games, t0)
	_write(list)
	var counts := {}
	for p: Dictionary in list:
		counts[int(p["difficulty"])] = int(counts.get(int(p["difficulty"]), 0)) + 1
	print("Wrote %d puzzles to %s in %d s: %s" % [list.size(), OUT, floori((Time.get_ticks_msec() - t0) / 1000.0), counts])
	quit()


func _want(kind: String) -> int:
	return int(KINDS[kind][4]) * SPARE


func _room(found: Dictionary, kind: String) -> bool:
	if _only != "" and kind != _only:
		return false
	return found[kind].size() < _want(kind)


func _kind_of(p: Dictionary) -> String:
	for kind: String in KINDS:
		var k: Array = KINDS[kind]
		if str(p["goal"]) == k[0] and int(p["n"]) == k[1] and int(p["target"]) == k[2]:
			return kind
	return ""


func _make(games: int, t0: int) -> Array:
	var ai := MorrisOpponent.new(23)
	var seen := {}
	var found := {}
	for kind: String in KINDS:
		found[kind] = []
	for p: Dictionary in _kept:
		var kept := p.duplicate()
		for key: String in ["id", "n", "target", "difficulty", "turn", "answer"]:
			kept[key] = int(kept[key])
		kept["in_hand"] = [int(p["in_hand"][0]), int(p["in_hand"][1])]
		found[_kind_of(p)].append(kept)
		seen[M.key(MorrisPuzzles.position(p))] = true
	var checked := 0
	for g in games:
		var s := M.new_game()
		for i in _rng.randi_range(2, 6):
			var opening := M.legal_moves(s)
			M.play(s, opening[_rng.randi_range(0, opening.size() - 1)])
		while not M.is_over(s) and s.moves_played < 160:
			var key := M.key(s)
			if not seen.has(key):
				seen[key] = true
				checked += 1
				_consider(s, found)
			var legal := M.legal_moves(s)
			if _rng.randf() < 0.15:
				M.play(s, legal[_rng.randi_range(0, legal.size() - 1)])
			else:
				M.play(s, ai.search(s, 2, 100, 0.3, 3))
		if g % 5 == 4:
			var counts := []
			for kind: String in KINDS:
				counts.append("%s %d" % [kind, found[kind].size()])
			print("  %d games, %d positions checked: %s (%d s, %d proof positions)" % [
				g + 1, checked, ", ".join(counts), floori((Time.get_ticks_msec() - t0) / 1000.0), MorrisPuzzles.nodes])
			if _full(found):
				break
	var puzzles: Array = []
	for kind: String in KINDS:
		var list: Array = found[kind]
		if kind != _only:
			_shuffle(list)  # A top-up keeps the puzzles it started with, adding new ones after.
		puzzles.append_array(list.slice(0, int(KINDS[kind][4])))
	puzzles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["difficulty"] < b["difficulty"])
	for i in puzzles.size():
		puzzles[i]["id"] = i + 1
	return puzzles


func _full(found: Dictionary) -> bool:
	for kind: String in KINDS:
		if _room(found, kind):
			return false
	return true


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t


## Checks each kind in turn; a position is kept as the easiest kind it is a puzzle of,
## and skipped for harder kinds when an easier goal already works from it. Positions that
## can be won in one move are skipped altogether: there is nothing to find.
func _consider(s: M.State, found: Dictionary) -> void:
	if M.legal_moves(s).size() < 3:
		return
	var me := s.turn
	var base := MorrisPuzzles.lead(s, me)
	var win := {"goal": "win"}
	if not MorrisPuzzles.good_moves(win, s, 1, base).is_empty():
		return
	var one := {"goal": "gain", "target": 1}
	if _room(found, "gain1") or _room(found, "gain2"):
		var g1 := MorrisPuzzles.good_moves(one, s, 1, base)
		if g1.size() == 1:
			_keep(found, "gain1", s, g1[0])
		if g1.is_empty() and _room(found, "gain2"):
			var g2 := MorrisPuzzles.good_moves(one, s, 2, base)
			if g2.size() == 1:
				_keep(found, "gain2", s, g2[0])
	var two := {"goal": "gain", "target": 2}
	if _room(found, "gain2x2") and MorrisPuzzles.good_moves(two, s, 1, base).is_empty():
		var g22 := MorrisPuzzles.good_moves(two, s, 2, base)
		if g22.size() == 1:
			_keep(found, "gain2x2", s, g22[0])
	var stones := M.pieces_left(s, 0) + M.pieces_left(s, 1)
	if stones > WIN_STONES or not (_room(found, "win2") or _room(found, "win3")):
		return
	var w2 := MorrisPuzzles.good_moves(win, s, 2, base)
	if w2.size() == 1:
		_keep(found, "win2", s, w2[0])
	elif w2.is_empty() and stones <= WIN3_STONES and _room(found, "win3"):
		var w3 := MorrisPuzzles.good_moves(win, s, 3, base)
		if w3.size() == 1:
			_keep(found, "win3", s, w3[0])


func _keep(found: Dictionary, kind: String, s: M.State, answer: int) -> void:
	var k: Array = KINDS[kind]
	if not _room(found, kind):
		return
	var d := M.to_dict(s)
	found[kind].append({
		"id": 0, "goal": k[0], "n": k[1], "target": k[2], "difficulty": k[3],
		"board": d["board"], "in_hand": Array(s.in_hand), "turn": s.turn, "answer": answer,
	})


func _write(list: Array) -> void:
	var lines := PackedStringArray()
	lines.append("class_name MorrisPuzzleData")
	lines.append("extends RefCounted")
	lines.append("## Generated by tools/make_morris_puzzles.gd. Do not edit by hand: every puzzle here was")
	lines.append("## proven to have exactly one correct first move (\"answer\", the whole move as the rules")
	lines.append("## number it). You play the side to move. goal: gain (be `target` stones better off after")
	lines.append("## n moves and their replies) | win (win the game within n moves). board: the 24 points")
	lines.append("## in reading order; in_hand: stones still to place [light, dark].")
	lines.append("")
	lines.append("const PUZZLES := [")
	for p: Dictionary in list:
		lines.append("\t" + JSON.stringify(p, "", true) + ",")
	lines.append("]")
	lines.append("")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
