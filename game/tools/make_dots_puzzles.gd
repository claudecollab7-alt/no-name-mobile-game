extends SceneTree
## Puzzle generator for Dots and Boxes (BUILD_PLAN.md G12.7). Plays varied computer games
## on each board (Medium with slips, the odd random line, Hard now and then) and keeps
## positions where DotsPuzzles proves exactly one right first line, and where a line a
## careful beginner would draw (a box on offer, a safe line, or the cheapest giveaway) is
## wrong. Writes games/dots/puzzles/dots_puzzle_data.gd.
##   godot --headless --path game -s res://tools/make_dots_puzzles.gd -- --games=200
## --size=3 or --size=5 makes one board only (the other is kept as written).

const D := preload("res://games/dots/dots_rules.gd")
const AI := preload("res://games/dots/ai/dots_opponent.gd")
const OUT := "res://games/dots/puzzles/dots_puzzle_data.gd"
## Per board: open lines a puzzle may have [fewest, most], and how many puzzles.
const RANGE := {3: [6, 17], 5: [10, 26]}
const QUOTA := {3: 30, 5: 30}
const SLOW_MS := 800  ## Positions taking longer than this to prove are skipped.

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 200
	var sizes := [3, 5]
	_rng.seed = 2412
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--seed="):
			_rng.seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--size="):
			sizes = [int(arg.trim_prefix("--size="))]
	var lists := {3: [], 5: []}
	if ResourceLoader.exists(OUT):
		var old: Script = load(OUT)
		lists[3] = (old.get("THREE") as Array).duplicate(true)
		lists[5] = (old.get("FIVE") as Array).duplicate(true)
	var t0 := Time.get_ticks_msec()
	for size: int in sizes:
		lists[size] = _make(size, games)
	_write(lists)
	for size: int in [3, 5]:
		var counts := {}
		var themes := {}
		for p: Dictionary in lists[size]:
			counts[int(p["difficulty"])] = int(counts.get(int(p["difficulty"]), 0)) + 1
			themes[str(p["theme"])] = int(themes.get(str(p["theme"]), 0)) + 1
		print("%dx%d: %d puzzles, difficulty %s, themes %s" % [size, size, lists[size].size(), counts, themes])
	print("Done in %d s" % floori((Time.get_ticks_msec() - t0) / 1000.0))
	quit()


## A line for the game's next move: mostly Medium, some slips and random lines, Hard now
## and then (kept short on 5 x 5).
func _line(ai: DotsOpponent, s: D.State) -> int:
	var r := _rng.randf()
	if r < 0.12:
		var all := D.legal_moves(s)
		return all[_rng.randi_range(0, all.size() - 1)]
	if r < 0.3:
		return ai.choose_move(s, "easy")
	if r < 0.45 and D.legal_moves(s).size() <= RANGE[s.size][1] + 4:
		return ai.choose_move(s, "hard", 300)
	return ai.choose_move(s, "medium")


func _make(size: int, games: int) -> Array:
	var found := {}  ## theme -> [candidate puzzles]
	var seen := {}
	var lo: int = RANGE[size][0]
	var hi: int = RANGE[size][1]
	var ai := AI.new(_rng.randi() + 1)
	var t0 := Time.get_ticks_msec()
	for g in games:
		var s := D.new_game(size)
		while not D.is_over(s):
			var open := D.legal_moves(s).size()
			if open >= lo and open <= hi and not seen.has(D.key(s)):
				seen[D.key(s)] = true
				var p := _try(s)
				if not p.is_empty():
					var list: Array = found.get(p["theme"], [])
					list.append(p)
					found[p["theme"]] = list
			D.play(s, _line(ai, s))
		if g % 20 == 19:
			var sizes := {}
			for k: String in found:
				sizes[k] = (found[k] as Array).size()
			print("  %dx%d: %d games, %d positions, found %s, %d s" % [size, size, g + 1, seen.size(), sizes, (Time.get_ticks_msec() - t0) / 1000])
	return _choose(size, found)


## A puzzle from position `s`, or {} if it doesn't make one.
func _try(s: D.State) -> Dictionary:
	var start := Time.get_ticks_msec()
	var solver := DotsPuzzles.Solver.new(s.size)
	var best := -(1 << 30)
	var good := PackedInt32Array()
	for l in D.legal_moves(s):
		var v := solver.line_value(s, l)
		if v > best:
			best = v
			good = PackedInt32Array([l])
		elif v == best:
			good.append(l)
		if Time.get_ticks_msec() - start > SLOW_MS:
			return {}
	if good.size() != 1:
		return {}
	var answer := good[0]
	var theme := DotsPuzzles.theme_of(s, answer)
	if theme == "take":
		return {}
	var natural := DotsPuzzles.natural_lines(s)
	if not Array(natural).any(func(l: int) -> bool: return l != answer):
		return {}
	var left := D.boxes_left(s)
	var target := (left + best) / 2
	if target < 1:
		return {}
	# How much the best wrong natural line gives up.
	var worst_gap := 0
	for l in natural:
		if l != answer:
			worst_gap = maxi(worst_gap, (best - solver.line_value(s, l)) / 2)
	var d := D.to_dict(s)
	return {"size": s.size, "lines": d["lines"], "boxes": d["boxes"], "turn": s.turn,
		"left": left, "target": target, "answer": answer, "theme": theme,
		"open": D.legal_moves(s).size(), "cost": worst_gap,
		"ms": Time.get_ticks_msec() - start}


## Picks the quota for a board, spread over the themes, easiest first, and numbers them.
func _choose(size: int, found: Dictionary) -> Array:
	var quota: int = QUOTA[size]
	var themes := ["giveback", "safe", "sacrifice", "open"]
	var pools := {}
	for t: String in themes:
		var list: Array = found.get(t, [])
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["open"]) < int(b["open"]))
		pools[t] = list
	# Take from each theme in turn, spread across each pool from small to large.
	var picked: Array = []
	var taken := {}
	var want := {}
	for t: String in themes:  # An even share each, as far as each theme has puzzles.
		want[t] = mini((pools[t] as Array).size(), quota / themes.size())
	var count := 0
	for t: String in themes:
		count += int(want[t])
	# Fill any gap from the largest pools.
	while count < quota:
		var grew := false
		for t: String in themes:
			if count < quota and int(want[t]) < (pools[t] as Array).size():
				want[t] = int(want[t]) + 1
				count += 1
				grew = true
		if not grew:
			break
	for t: String in themes:
		var pool: Array = pools[t]
		var n: int = want[t]
		for i in n:
			var idx := roundi(float(i) * (pool.size() - 1) / maxf(n - 1, 1))
			while taken.has("%s%d" % [t, idx]) and idx < pool.size() - 1:
				idx += 1
			taken["%s%d" % [t, idx]] = true
			picked.append(pool[idx])
	for p: Dictionary in picked:
		p["difficulty"] = _difficulty(p)
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["difficulty"]) != int(b["difficulty"]):
			return int(a["difficulty"]) < int(b["difficulty"])
		return int(a["open"]) < int(b["open"]))
	for i in picked.size():
		picked[i]["id"] = i + 1
		picked[i].erase("ms")
	return picked


## 1 to 5: more open lines is harder, and so are the quieter ideas (a safe line or a
## sacrifice, where nothing is on offer yet).
func _difficulty(p: Dictionary) -> int:
	var lo: int = RANGE[int(p["size"])][0]
	var hi: int = RANGE[int(p["size"])][1]
	var f := float(int(p["open"]) - lo) / maxf(hi - lo, 1)
	var d := 1 + floori(f * 3.0)
	if str(p["theme"]) in ["safe", "sacrifice"]:
		d += 1
	return clampi(d, 1, 5)


func _write(lists: Dictionary) -> void:
	var out := "class_name DotsPuzzleData\nextends RefCounted\n"
	out += "## Generated by tools/make_dots_puzzles.gd. Do not edit by hand: every puzzle here was\n"
	out += "## proven to have exactly one right first line (\"answer\", a line number as the rules\n"
	out += "## number it), and a line a careful beginner would draw is wrong. You play the side to\n"
	out += "## move; the goal is to take at least `target` of the `left` boxes still open, the most\n"
	out += "## the best defence allows. lines and boxes: who drew each line and closed each box, as\n"
	out += "## DotsRules saves them. theme: giveback | safe | sacrifice | open. cost: how many boxes\n"
	out += "## the best wrong beginner's line loses.\n\n"
	for pair: Array in [["THREE", 3], ["FIVE", 5]]:
		out += "const %s := [\n" % pair[0]
		for p: Dictionary in lists[pair[1]]:
			var keys := p.keys()
			keys.sort()
			var parts: Array = []
			for k: String in keys:
				parts.append("%s:%s" % [JSON.stringify(k), JSON.stringify(p[k])])
			out += "\t{%s},\n" % ",".join(parts)
		out += "]\n\n"
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(out.strip_edges() + "\n")
	f.close()
