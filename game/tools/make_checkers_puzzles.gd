extends SceneTree
## Puzzle generator for Checkers, both rule sets (BUILD_PLAN.md G6.7). Plays varied
## computer games (a few random opening moves, then short searches with slips and the odd
## random move), and keeps only positions where CheckersPuzzles proves exactly one right
## first move. Each rule set runs on its own (they take a while), saving its list as JSON;
## --merge then writes games/checkers/puzzles/checkers_puzzle_data.gd from both.
##   godot --headless --path game -s res://tools/make_checkers_puzzles.gd -- --variant=english --games=300
##   godot --headless --path game -s res://tools/make_checkers_puzzles.gd -- --variant=international --games=300
##   godot --headless --path game -s res://tools/make_checkers_puzzles.gd -- --merge

const C := preload("res://games/checkers/checkers_rules.gd")
const OUT := "res://games/checkers/puzzles/checkers_puzzle_data.gd"
## Kinds, easiest first: [goal, n, target, difficulty, how many per rule set].
const KINDS := {
	"gain1": ["gain", 1, 1, 1, 20],
	"gain2": ["gain", 2, 1, 2, 20],
	"gain2x2": ["gain", 2, 2, 3, 15],
	"win2": ["win", 2, 0, 4, 15],
	"win3": ["win", 3, 0, 5, 10],
}
const WIN3_PIECES := 10  ## Only look for wins in 3 with this many pieces or fewer (search cost).
const SPARE := {"gain": 2, "win": 1}  ## Candidates to collect, as a multiple of the quota.

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 300
	var variant := ""
	var merge := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--variant="):
			variant = arg.trim_prefix("--variant=")
		elif arg == "--merge":
			merge = true
	var t0 := Time.get_ticks_msec()
	if merge:
		var lists := {}
		for v: String in C.VARIANTS:
			lists[v] = JSON.parse_string(FileAccess.get_file_as_string(_part(v)))
		_write(lists)
		print("Wrote %d + %d puzzles to %s" % [lists[C.ENGLISH].size(), lists[C.INTERNATIONAL].size(), OUT])
		quit()
		return
	if variant not in C.VARIANTS:
		push_error("--variant=english or --variant=international, or --merge")
		quit(1)
		return
	_rng.seed = 6061 if variant == C.ENGLISH else 6067
	var list := _make(variant, games, t0)
	var f := FileAccess.open(_part(variant), FileAccess.WRITE)
	f.store_string(JSON.stringify(list))
	f.close()
	print("Saved %d %s puzzles to %s in %d s" % [list.size(), variant, _part(variant), floori((Time.get_ticks_msec() - t0) / 1000.0)])
	quit()


## Where one rule set's list waits for --merge (outside the project's own files).
func _part(variant: String) -> String:
	return "user://checkers_puzzles_%s.json" % variant


func _want(kind: String) -> int:
	var k: Array = KINDS[kind]
	return int(k[4]) * int(SPARE[k[0]])


func _room(found: Dictionary, kind: String) -> bool:
	return found[kind].size() < _want(kind)


func _make(variant: String, games: int, t0: int) -> Array:
	var ai := CheckersOpponent.new(23)
	var seen := {}
	var found := {}
	for kind: String in KINDS:
		found[kind] = []
	var checked := 0
	for g in games:
		var s := C.new_game(variant)
		for i in _rng.randi_range(2, 6):
			var opening := C.legal_moves(s)
			C.play(s, opening[_rng.randi_range(0, opening.size() - 1)])
		while C.result(s) == C.ONGOING and s.moves_played < 160:
			var key := C.key(s)
			if not seen.has(key):
				seen[key] = true
				checked += 1
				_consider(s, found)
			var legal := C.legal_moves(s)
			if _rng.randf() < 0.15:
				C.play(s, legal[_rng.randi_range(0, legal.size() - 1)])
			else:
				C.play(s, C.find_move(s, ai.search(s, 2, 100, 0.3, 3)))
		if g % 25 == 24:
			var counts := []
			for kind: String in KINDS:
				counts.append("%s %d" % [kind, found[kind].size()])
			print("  %s: %d games, %d positions checked: %s (%d s, %d proof positions)" % [
				variant, g + 1, checked, ", ".join(counts), floori((Time.get_ticks_msec() - t0) / 1000.0), CheckersPuzzles.nodes])
			if _full(found):
				break
	var puzzles: Array = []
	for kind: String in KINDS:
		var list: Array = found[kind]
		_shuffle(list)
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
## and skipped for harder kinds when an easier goal already works from it.
func _consider(s: C.State, found: Dictionary) -> void:
	var legal := C.legal_moves(s)
	if legal.size() < 3:
		return
	var me := s.turn
	var base := CheckersPuzzles.lead(s, me)
	var pieces := C.count(s, 0) + C.count(s, 1)
	var probe := {"goal": "gain", "target": 1}
	# Gains (skipped once there are enough of each).
	if _room(found, "gain1") or _room(found, "gain2"):
		var g1 := CheckersPuzzles.good_moves(probe, s, 1, base)
		if g1.size() == 1:
			_keep(found, "gain1", s, g1[0])
		if g1.is_empty() and _room(found, "gain2"):
			var g2 := CheckersPuzzles.good_moves(probe, s, 2, base)
			if g2.size() == 1:
				_keep(found, "gain2", s, g2[0])
	var two := {"goal": "gain", "target": 2}
	if _room(found, "gain2x2") and CheckersPuzzles.good_moves(two, s, 1, base).is_empty():
		var g22 := CheckersPuzzles.good_moves(two, s, 2, base)
		if g22.size() == 1:
			_keep(found, "gain2x2", s, g22[0])
	# Wins, late in the game.
	if pieces > 12:
		return
	var win := {"goal": "win"}
	if not CheckersPuzzles.good_moves(win, s, 1, base).is_empty():
		return
	var w2 := CheckersPuzzles.good_moves(win, s, 2, base)
	if w2.size() == 1:
		_keep(found, "win2", s, w2[0])
	elif w2.is_empty() and pieces <= WIN3_PIECES and _room(found, "win3"):
		var w3 := CheckersPuzzles.good_moves(win, s, 3, base)
		if w3.size() == 1:
			_keep(found, "win3", s, w3[0])


func _keep(found: Dictionary, kind: String, s: C.State, answer: PackedInt32Array) -> void:
	var k: Array = KINDS[kind]
	if not _room(found, kind):
		return
	var d := C.to_dict(s)
	found[kind].append({
		"id": 0, "goal": k[0], "n": k[1], "target": k[2], "difficulty": k[3],
		"variant": s.variant, "board": d["board"], "turn": s.turn, "answer": Array(answer),
	})


func _write(lists: Dictionary) -> void:
	var lines := PackedStringArray()
	lines.append("class_name CheckersPuzzleData")
	lines.append("extends RefCounted")
	lines.append("## Generated by tools/make_checkers_puzzles.gd. Do not edit by hand: every puzzle here was")
	lines.append("## proven to have exactly one correct first move (\"answer\", a path of squares). You play")
	lines.append("## the side to move. goal: gain (be `target` pieces better off after n moves and their")
	lines.append("## replies) | win (win the game within n moves). board: the 32 dark squares from square 0.")
	lines.append("")
	for pair: Array in [["ENGLISH", C.ENGLISH], ["INTERNATIONAL", C.INTERNATIONAL]]:
		lines.append("const %s := [" % pair[0])
		for p: Dictionary in lists[pair[1]]:
			lines.append("\t" + JSON.stringify(p) + ",")
		lines.append("]")
		lines.append("")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
