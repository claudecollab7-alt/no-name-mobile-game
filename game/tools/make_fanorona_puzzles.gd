extends SceneTree
## Puzzle generator for Fanorona (BUILD_PLAN.md G13.7). Plays varied computer games (a few
## random turns, then short searches with slips and the odd random turn) and keeps only
## positions where FanoronaPuzzles proves the answer. To use several processor cores, run
## it a few times side by side, each with its own seed and part file, then put the parts
## together into games/fanorona/puzzles/fanorona_puzzle_data.gd:
##   godot --headless --path game -s res://tools/make_fanorona_puzzles.gd -- --seed=1 --seconds=50 --part=C:/tmp/p1.json
##   godot --headless --path game -s res://tools/make_fanorona_puzzles.gd -- --join=C:/tmp/p1.json,C:/tmp/p2.json

const F := preload("res://games/fanorona/fanorona_rules.gd")
const OUT := "res://games/fanorona/puzzles/fanorona_puzzle_data.gd"
## Kinds, easiest first: [goal, n, difficulty, how many].
const KINDS := {
	"take1": ["take", 1, 1, 25],  ## A chain of two or three steps, a few turns to choose from.
	"take2": ["take", 1, 2, 25],  ## Three steps or more, among more turns.
	"take3": ["take", 1, 3, 20],  ## Four steps or more among many, and not starting with the biggest row.
	"win2": ["win", 2, 4, 20],
	"win3": ["win", 3, 5, 10],
}
const WIN_STONES := 12  ## Only look for wins with this many stones on the board, or fewer.
const WIN_THEIRS := {2: 5, 3: 3}  ## And with the other side down to this many, by turns to win.
const BUDGET := {2: 6000, 3: 25000}  ## Positions a proof may search: keeps the tests and phones quick.

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var seconds := 50
	var part := ""
	var join := ""
	_rng.seed = 1313
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			seconds = int(arg.trim_prefix("--seconds="))
		elif arg.begins_with("--seed="):
			_rng.seed = 1313 + 7919 * int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--part="):
			part = arg.trim_prefix("--part=")
		elif arg.begins_with("--join="):
			join = arg.trim_prefix("--join=")
	if join != "":
		_join(join.split(","))
	elif part != "":
		_search(seconds, part)
	else:
		print("Give --part=FILE to search, or --join=FILES to write the puzzles.")
	quit()


func _search(seconds: int, part: String) -> void:
	var t0 := Time.get_ticks_msec()
	var stop := t0 + seconds * 1000
	var ai := FanoronaOpponent.new(int(_rng.randi() % 100000) + 1)
	var found: Array = []
	var seen := {}
	var games := 0
	var checked := 0
	while Time.get_ticks_msec() < stop:
		games += 1
		var had := {}  # One puzzle of a kind from each game, so they come from many games.
		var s := F.new_game()
		var turns := 0
		var random_turns := _rng.randi_range(1, 4)
		while not F.is_over(s) and turns < 90 and Time.get_ticks_msec() < stop:
			if turns >= 4 and not seen.has(F.key(s)):
				seen[F.key(s)] = true
				checked += 1
				_consider(s, found, had, games)
			ai._load(s)
			var all := ai._turns(s.turn)
			var steps: PackedInt32Array
			if turns < random_turns or _rng.randf() < 0.12:
				steps = all[_rng.randi_range(0, all.size() - 1)][0]
			else:
				steps = ai.search(s, 2, 50, 0.25, 3)
			for m in steps:
				F.play(s, m)
			turns += 1
	var counts := {}
	for p: Dictionary in found:
		counts[p["kind"]] = int(counts.get(p["kind"], 0)) + 1
	print("%d games, %d positions checked in %d s: %s" % [games, checked, (Time.get_ticks_msec() - t0) / 1000, counts])
	var f := FileAccess.open(part, FileAccess.WRITE)
	f.store_string(JSON.stringify(found))
	f.close()


func _consider(s: F.State, found: Array, had: Dictionary, game: int) -> void:
	var search := FanoronaPuzzles.Search.new()
	search.load_state(s, s.turn)
	var turns := search.e._turns(s.turn)
	if turns.size() < 3 or F.legal_moves(s).size() < 2 or search.wins(1):
		return  # Too little choice, or won at once.
	var theirs := F.count(s, 1 - s.turn)
	if F.must_capture(s):
		var kind := _take_kind(s, turns)
		if kind != "" and not had.has(kind):
			had[kind] = true
			var best := _biggest(turns)
			_keep(found, kind, s, best[0][0], best[0][3].size(), game, turns.size())
	if F.count(s, 0) + F.count(s, 1) > WIN_STONES:
		return
	for n in [2, 3]:
		if theirs > int(WIN_THEIRS[n]):
			return
		search.nodes = 0
		search.budget = BUDGET[n]
		search.gave_up = false
		var good: Array = []
		var ends := {}
		for t: Array in turns:
			if search.turn_wins(t, n):
				good.append(t[0])
				ends[F.key(FanoronaPuzzles.after_turn(s, t[0]))] = true
			if search.gave_up or ends.size() > 1:
				break
		if search.gave_up or ends.size() > 1:
			return
		if ends.size() == 1:  # A win in 2 is never looked at as a win in 3.
			if had.has("win%d" % n):
				return
			had["win%d" % n] = true
			good.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool: return a.size() < b.size())
			_keep(found, "win%d" % n, s, good[0], 0, game, search.nodes)
			return


func _biggest(turns: Array) -> Array:
	var most := 0
	for t: Array in turns:
		most = maxi(most, t[3].size())
	return turns.filter(func(t: Array) -> bool: return t[3].size() == most)


## Which "take" puzzle this position is, or "": exactly one turn takes the most.
func _take_kind(s: F.State, turns: Array) -> String:
	var best := _biggest(turns)
	if best.size() != 1:
		return ""
	var steps: PackedInt32Array = best[0][0]
	var options := turns.size()
	var rows := {}
	for t: Array in turns:
		rows[t[0][0]] = F.captured(s, t[0][0]).size()
	var trap: bool = rows[steps[0]] < rows.values().max()
	if steps.size() >= 4 and options >= 25 and trap:
		return "take3"
	if steps.size() >= 3 and options >= 12 and options < 40:
		return "take2"
	if steps.size() in [2, 3] and options >= 4 and options < 12:
		return "take1"
	return ""


func _keep(found: Array, kind: String, s: F.State, answer: PackedInt32Array, target: int, game: int, size: int) -> void:
	found.append({
		"kind": kind, "game": "%d-%d" % [_rng.seed, game], "size": size,
		"goal": KINDS[kind][0], "n": KINDS[kind][1], "target": target, "difficulty": KINDS[kind][2],
		"board": F.to_dict(s)["board"], "turn": s.turn, "answer": Array(answer),
	})


func _join(files: PackedStringArray) -> void:
	var by_kind := {}
	var seen := {}
	for kind: String in KINDS:
		by_kind[kind] = []
	for path in files:
		for p: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
			if not seen.has(p["board"]):
				seen[p["board"]] = true
				by_kind[p["kind"]].append(p)
	var list: Array = []
	for kind: String in KINDS:
		var all: Array = by_kind[kind]
		for i in range(all.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var t: Variant = all[i]
			all[i] = all[j]
			all[j] = t
		var some := all.slice(0, int(KINDS[kind][3]))
		# Within a level: the fewer turns to choose from (or lines to see through), the earlier.
		some.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["size"] < b["size"])
		print("%s: %d found, %d kept" % [kind, all.size(), some.size()])
		list.append_array(some)
	var lines := PackedStringArray()
	lines.append("class_name FanoronaPuzzleData")
	lines.append("extends RefCounted")
	lines.append("## Generated by tools/make_fanorona_puzzles.gd. Do not edit by hand: every puzzle here was")
	lines.append("## proven to have one right first turn (\"answer\", its steps as the rules number them). You")
	lines.append("## play the side to move. goal: take (take `target` stones this turn, the most there are) |")
	lines.append("## win (win the game within n turns). board: the 45 points, a1 to i1, then a2 and so on.")
	lines.append("")
	lines.append("const PUZZLES := [")
	for i in list.size():
		var p: Dictionary = list[i]
		var q := {"id": i + 1, "goal": p["goal"], "board": p["board"]}
		for key: String in ["n", "target", "difficulty", "turn"]:
			q[key] = int(p[key])
		q["answer"] = (p["answer"] as Array).map(func(m: float) -> int: return int(m))
		lines.append("\t" + JSON.stringify(q, "", true) + ",")
	lines.append("]")
	lines.append("")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("Wrote %d puzzles to %s" % [list.size(), OUT])
