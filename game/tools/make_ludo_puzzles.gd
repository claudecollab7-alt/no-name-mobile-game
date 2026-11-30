extends SceneTree
## Puzzle generator for Ludo (BUILD_PLAN.md G7.8, D88–D90). Plays varied computer games (2,
## 3 or 4 players, mixed levels, random dice) and, before each roll, tries every number:
## a position is kept when exactly one token reaches a goal (LudoPuzzles), and the tokens
## that can move all stand on different squares, so there's no doubt which was meant.
## At least three tokens must be able to move, and each game gives at most one puzzle of
## each goal, so the puzzles come from many different games.
## Writes games/ludo/puzzles/ludo_puzzle_data.gd.
##   godot --headless --path game -s res://tools/make_ludo_puzzles.gd -- --games=600

const L := preload("res://games/ludo/ludo_rules.gd")
const OUT := "res://games/ludo/puzzles/ludo_puzzle_data.gd"
const QUOTA := 25  ## Per goal.
const LEVELS := ["easy", "medium", "medium", "hard"]

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 600
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
	var t0 := Time.get_ticks_msec()
	_rng.seed = 7307
	var ai := LudoOpponent.new(31)
	var found := {}
	for g: String in LudoPuzzles.GOALS:
		found[g] = []
	var seen := {}
	var checked := 0
	for game in games:
		var seats := _seats()
		var playing := []
		for c in L.COLOURS:
			if seats[c]:
				playing.append(c)
		var s := L.new_game(seats, 4, playing[_rng.randi_range(0, playing.size() - 1)])
		var levels := []
		for c in L.COLOURS:
			levels.append(LEVELS[_rng.randi_range(0, LEVELS.size() - 1)])
		var taken := {}  ## Goals this game has already given a puzzle for.
		var guard := 0
		while not L.is_over(s) and guard < 3000:
			guard += 1
			if s.phase == L.ROLL:
				var key := "%s/%d" % [str(s.tokens), s.turn]
				if not seen.has(key):
					seen[key] = true
					checked += 1
					_consider(s, found, taken)
				L.roll(s, _rng.randi_range(1, 6))
			else:
				L.move(s, ai.choose_token(s, levels[s.turn]))
		if game % 50 == 49:
			var counts := []
			for g: String in LudoPuzzles.GOALS:
				counts.append("%s %d" % [g, found[g].size()])
			print("  %d games, %d positions: %s (%d s)" % [game + 1, checked, ", ".join(counts), floori((Time.get_ticks_msec() - t0) / 1000.0)])
			if _full(found):
				break
	var puzzles: Array = []
	for g: String in LudoPuzzles.GOALS:
		var list: Array = found[g]
		_shuffle(list)
		var chosen := list.slice(0, QUOTA)
		chosen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["choices"]) < int(b["choices"]))
		puzzles.append_array(chosen)
	for i in puzzles.size():
		puzzles[i]["id"] = i + 1
	_write(puzzles)
	print("Wrote %d puzzles to %s in %d s" % [puzzles.size(), OUT, floori((Time.get_ticks_msec() - t0) / 1000.0)])
	quit()


## Which colours play: two (opposite corners), three or four.
func _seats() -> Array:
	match _rng.randi_range(0, 4):
		0, 1:
			return [true, false, true, false] if _rng.randf() < 0.5 else [false, true, false, true]
		2:
			var s := [true, true, true, true]
			s[_rng.randi_range(0, 3)] = false
			return s
	return [true, true, true, true]


func _full(found: Dictionary) -> bool:
	for g: String in LudoPuzzles.GOALS:
		if found[g].size() < QUOTA * 4:  # Four times the quota, to choose from.
			return false
	return true


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t


## Every roll from this position: does exactly one token reach a goal?
func _consider(s: L.State, found: Dictionary, taken: Dictionary) -> void:
	var me := s.turn
	var danger_now := not LudoPuzzles.exposed(s, me).is_empty()
	for r in range(1, 7):
		var a := s.copy()
		if L.roll(a, r) != "move":
			continue
		var legal := L.legal_moves(a)
		var squares := {}
		for t in legal:
			squares[a.tokens[me][t]] = true
		if legal.size() < 3 or squares.size() != legal.size():
			continue  # Too few choices, or tokens sharing a square.
		var captures := 0
		for t in legal:
			if LudoPuzzles.after(a, t)[1]:
				captures += 1
		for g: String in ["capture", "escape", "safe_capture"]:
			if found[g].size() >= QUOTA * 4 or taken.has(g):
				continue
			if g == "escape" and not danger_now:
				continue
			if g == "safe_capture" and captures < 2:
				continue  # A real choice between captures.
			var p := {"goal": g, "rolls": [r]}
			var ans := LudoPuzzles.answers(p, a)
			if ans.size() == 1:
				found[g].append(_record(s, p, ans[0], legal.size()))
				taken[g] = true
				return  # One puzzle per position.
		if r == 6 and found["two"].size() < QUOTA * 4 and not taken.has("two"):
			for r2 in range(1, 7):
				var p := {"goal": "two", "rolls": [6, r2]}
				var ans := LudoPuzzles.answers(p, a)
				if ans.size() == 1:
					found["two"].append(_record(s, p, ans[0], legal.size()))
					taken["two"] = true
					return


func _record(s: L.State, p: Dictionary, answer: int, choices: int) -> Dictionary:
	return {
		"id": 0, "goal": p["goal"], "difficulty": LudoPuzzles.DIFFICULTY[p["goal"]], "rolls": p["rolls"],
		"seats": s.seats.duplicate(), "tokens": s.tokens.duplicate(true), "turn": s.turn,
		"places": s.places.duplicate(), "answer": answer, "choices": choices,
	}


func _write(puzzles: Array) -> void:
	var lines := PackedStringArray()
	lines.append("class_name LudoPuzzleData")
	lines.append("extends RefCounted")
	lines.append("## Generated by tools/make_ludo_puzzles.gd. Do not edit by hand: in every puzzle here")
	lines.append("## exactly one token (\"answer\") reaches the goal with the roll shown (LudoPuzzles).")
	lines.append("## You play the colour to move (\"turn\"). rolls: [the roll] or, for \"two\", [6, the next roll].")
	lines.append("## tokens[colour]: positions from that colour's start (-1 yard, 0..50 track, 51..55 home column, 56 home).")
	lines.append("")
	lines.append("const PUZZLES := [")
	for p: Dictionary in puzzles:
		lines.append("\t" + JSON.stringify(p) + ",")
	lines.append("]")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
