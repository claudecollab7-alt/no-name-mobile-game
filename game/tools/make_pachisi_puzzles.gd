extends SceneTree
## Puzzle generator for Pachisi (BUILD_PLAN.md G15.7), on Dayakattam's (D88). Plays varied
## computer games (Partners, or Alone with 2, 3 or 4 players; mixed levels; real cowrie
## throws) and, before each throw, tries every value: a position is kept when exactly one
## choice (a piece, or Pass) reaches a goal (PachisiPuzzles), and the pieces that can move
## all stand on different squares, so there's no doubt which was meant. At least three
## pieces must be able to move, and each game gives at most one puzzle of each goal, so
## the puzzles come from many different games (Escape: one answered by a piece and one by
## Pass). Escape keeps up to PASS_ANSWERS puzzles whose answer is Pass.
##
## Slow, so it runs in parts at once, each with its own seed, and then joins them:
##   godot --headless --path game -s res://tools/make_pachisi_puzzles.gd -- --games=150 --seed=1 --part=PATH
##   godot --headless --path game -s res://tools/make_pachisi_puzzles.gd -- --join=PATH1,PATH2,...
## The join writes games/pachisi/puzzles/pachisi_puzzle_data.gd.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Z := preload("res://games/pachisi/puzzles/pachisi_puzzles.gd")
const OUT := "res://games/pachisi/puzzles/pachisi_puzzle_data.gd"
const QUOTA := 25  ## Per goal.
const PASS_ANSWERS := 8  ## Escape puzzles whose answer is Pass.
const LEVELS := ["easy", "medium", "medium", "hard"]

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 100
	var seed_value := 1
	var part := ""
	var join := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--part="):
			part = arg.trim_prefix("--part=")
		elif arg.begins_with("--join="):
			join = arg.trim_prefix("--join=")
	if join != "":
		_join(join.split(","))
	else:
		_make(games, seed_value, part)
	quit()


func _make(games: int, seed_value: int, part: String) -> void:
	var t0 := Time.get_ticks_msec()
	_rng.seed = 7300 + seed_value
	var ai := PachisiOpponent.new(31 + seed_value)
	var found := {}
	for g: String in Z.GOALS:
		found[g] = []
	var seen := {}
	var checked := 0
	for game in games:
		var partners := _rng.randf() < 0.5
		var seats := [true, true, true, true] if partners else _seats()
		var playing := []
		for c in P.COLOURS:
			if seats[c]:
				playing.append(c)
		var s := P.new_game(partners, seats, playing[_rng.randi_range(0, playing.size() - 1)])
		var levels := []
		for c in P.COLOURS:
			levels.append(LEVELS[_rng.randi_range(0, LEVELS.size() - 1)])
		var taken := {}  ## Goals this game has already given a puzzle for.
		var guard := 0
		while not P.is_over(s) and guard < 4000:
			guard += 1
			if s.phase == P.ROLL:
				var key := "%s/%d/%s" % [str(s.tokens), s.turn, str(s.started)]
				if not seen.has(key):
					seen[key] = true
					checked += 1
					_consider(s, found, taken)
				var up := 0
				for k in 6:
					up += _rng.randi_range(0, 1)
				P.roll(s, P.shells_value(up))
			else:
				var t := ai.choose_token(s, levels[s.turn])
				if t == PachisiOpponent.PASS or t < 0:
					P.pass_throw(s)
				else:
					P.move(s, t)
		if game % 10 == 9:
			var counts := []
			for g: String in Z.GOALS:
				counts.append("%s %d" % [g, found[g].size()])
			print("  %d games, %d positions: %s (%d s)" % [game + 1, checked, ", ".join(counts), floori((Time.get_ticks_msec() - t0) / 1000.0)])
	var all: Array = []
	for g: String in Z.GOALS:
		all.append_array(found[g])
	if part != "":
		var f := FileAccess.open(part, FileAccess.WRITE)
		f.store_string(JSON.stringify(all))
		f.close()
	print("Part: %d candidates from %d positions in %d s" % [all.size(), checked, floori((Time.get_ticks_msec() - t0) / 1000.0)])


## Alone: two (opposite), three or four players.
func _seats() -> Array:
	match _rng.randi_range(0, 3):
		0:
			return [true, false, true, false] if _rng.randf() < 0.5 else [false, true, false, true]
		1:
			var s := [true, true, true, true]
			s[_rng.randi_range(0, 3)] = false
			return s
	return [true, true, true, true]


## Every throw from this position: does exactly one choice reach a goal?
func _consider(s: P.State, found: Dictionary, taken: Dictionary) -> void:
	var me := s.turn
	var danger_now := not Z.exposed(s, me).is_empty()
	for r: int in P.THROWS:
		var a := s.copy()
		if P.roll(a, r) != "move":
			continue
		var legal := P.legal_moves(a)
		var squares := {}
		for t in legal:
			squares[a.tokens[me][t]] = true
		if legal.size() < 3 or squares.size() != legal.size():
			continue  # Too few choices, or pieces sharing a square.
		var captures := 0
		for t in legal:
			if Z.after(a, t)[1]:
				captures += 1
		if not (taken.has("escape") and taken.has("escape_pass")):
			# Escape: a piece is in reach now and one move saves everything; or nothing is in
			# reach now, every move would put a piece in reach, and the answer is to pass.
			var pe := {"goal": "escape", "rolls": [r]}
			var ae := Z.answers(pe, a)
			if ae.size() == 1:
				var kind := "escape_pass" if int(ae[0]) == Z.PASS else "escape"
				if not taken.has(kind) and (danger_now or kind == "escape_pass"):
					found["escape"].append(_record(s, pe, ae[0], legal.size()))
					taken[kind] = true
					return
		for g: String in ["capture", "safe_capture"]:
			if taken.has(g):
				continue
			if captures == 0:
				continue
			if g == "safe_capture" and captures < 2:
				continue  # A real choice between captures.
			var p := {"goal": g, "rolls": [r]}
			var ans := Z.answers(p, a)
			if ans.size() == 1:
				found[g].append(_record(s, p, ans[0], legal.size()))
				taken[g] = true
				return  # One puzzle per position.
		if P.is_grace(r) and not taken.has("two"):
			for r2: int in P.THROWS:
				var p := {"goal": "two", "rolls": [r, r2]}
				var ans := Z.answers(p, a)
				if ans.size() == 1:
					found["two"].append(_record(s, p, ans[0], legal.size()))
					taken["two"] = true
					return


func _record(s: P.State, p: Dictionary, answer: int, choices: int) -> Dictionary:
	return {
		"id": 0, "goal": p["goal"], "difficulty": Z.DIFFICULTY[p["goal"]], "rolls": p["rolls"], "partners": s.partners,
		"seats": s.seats.duplicate(), "tokens": s.tokens.duplicate(true), "started": s.started.duplicate(), "turn": s.turn,
		"places": s.places.duplicate(), "answer": answer, "choices": choices,
	}


func _join(paths: PackedStringArray) -> void:
	_rng.seed = 7307
	var found := {}
	for g: String in Z.GOALS:
		found[g] = []
	for path in paths:
		var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		for p: Dictionary in list:
			for k: String in ["id", "difficulty", "turn", "answer", "choices"]:
				p[k] = int(p[k])
			p["rolls"] = (p["rolls"] as Array).map(func(v: Variant) -> int: return int(v))
			p["places"] = (p["places"] as Array).map(func(v: Variant) -> int: return int(v))
			p["tokens"] = (p["tokens"] as Array).map(func(row: Array) -> Array: return row.map(func(v: Variant) -> int: return int(v)))
			found[p["goal"]].append(p)
	var puzzles: Array = []
	for g: String in Z.GOALS:
		var list: Array = found[g]
		_shuffle(list)
		var chosen: Array
		if g == "escape":  # Some whose answer is Pass, the rest a piece.
			var passes := list.filter(func(p: Dictionary) -> bool: return int(p["answer"]) == Z.PASS).slice(0, PASS_ANSWERS)
			var moves := list.filter(func(p: Dictionary) -> bool: return int(p["answer"]) != Z.PASS)
			chosen = passes + moves.slice(0, QUOTA - passes.size())
		else:
			chosen = list.slice(0, QUOTA)
		chosen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["choices"]) < int(b["choices"]))
		puzzles.append_array(chosen)
		print("%s: %d candidates, %d kept%s" % [g, list.size(), chosen.size(),
			(", %d answered by Pass" % chosen.filter(func(p: Dictionary) -> bool: return int(p["answer"]) == Z.PASS).size()) if g == "escape" else ""])
	for i in puzzles.size():
		puzzles[i]["id"] = i + 1
	var lines := PackedStringArray()
	lines.append("class_name PachisiPuzzleData")
	lines.append("extends RefCounted")
	lines.append("## Generated by tools/make_pachisi_puzzles.gd. Do not edit by hand: in every puzzle here")
	lines.append("## exactly one choice (\"answer\": a piece, or -2 for Pass) reaches the goal with the throw shown (PachisiPuzzles).")
	lines.append("## You play the colour to move (\"turn\"). rolls: [the throw] or, for \"two\", [a grace, the next throw].")
	lines.append("## tokens[colour]: positions along that colour's route (-1 in the Charkoni, 0..82 along the route, 83 home);")
	lines.append("## started: who has thrown before; partners: Partners or Alone.")
	lines.append("")
	lines.append("const PUZZLES := [")
	for p: Dictionary in puzzles:
		lines.append("\t" + JSON.stringify(p) + ",")
	lines.append("]")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("Wrote %d puzzles to %s" % [puzzles.size(), OUT])


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t
