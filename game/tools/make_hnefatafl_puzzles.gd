extends SceneTree
## Puzzle generator for Hnefatafl (BUILD_PLAN.md G14.7), one board at a time. Plays varied
## computer games (a few random moves, then short searches with slips and the odd random
## move) and keeps only positions where HnefataflPuzzles proves the answer: exactly one
## first move wins within n moves, and nothing wins sooner. To use several processor
## cores, run it a few times side by side, each with its own seed and part file, then put
## the parts together into games/hnefatafl/puzzles/hnefatafl_puzzle_data.gd:
##   godot --headless --path game -s res://tools/make_hnefatafl_puzzles.gd -- --size=7 --seed=1 --seconds=50 --part=C:/tmp/p1.json
##   godot --headless --path game -s res://tools/make_hnefatafl_puzzles.gd -- --join=C:/tmp/p1.json,C:/tmp/p2.json

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const OUT := "res://games/hnefatafl/puzzles/hnefatafl_puzzle_data.gd"
## Kinds, easiest first: [side, n, difficulty, how many on 7 x 7, how many on 11 x 11].
## Captures stop at two moves, and so does everything on the big board: proving three
## takes too long there, here and on phones, and captures in three hardly ever come up.
const KINDS := {
	"king1": [H.KINGS_SIDE, 1, 1, 6, 8],
	"capture1": [H.ATTACKERS, 1, 1, 8, 8],
	"king2": [H.KINGS_SIDE, 2, 2, 10, 14],
	"capture2": [H.ATTACKERS, 2, 3, 10, 0],
	"king3": [H.KINGS_SIDE, 3, 4, 8, 0],
}
const MOST_MOVES := {7: [2, 3], 11: [2, 2]}  ## By board, then side: attackers, king's side.
const VARIANTS := 6  ## Capture hunts: nearby boards tried from each, with one attacker moved in.
const BUDGET := {2: 30000, 3: 120000}  ## Positions a proof may search: keeps the tests and phones quick.

var _rng := RandomNumberGenerator.new()
var _size := 7
var _only := -1  ## --side=king or --side=capture: only puzzles for that side, from games it plays well.


func _init() -> void:
	var seconds := 50
	var part := ""
	var join := ""
	_rng.seed = 1414
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			seconds = int(arg.trim_prefix("--seconds="))
		elif arg.begins_with("--seed="):
			_rng.seed = 1414 + 7919 * int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--side="):
			_only = H.KINGS_SIDE if arg.trim_prefix("--side=") == "king" else H.ATTACKERS
		elif arg.begins_with("--size="):
			_size = int(arg.trim_prefix("--size="))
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
	var ai := HnefataflOpponent.new(int(_rng.randi() % 100000) + 1)
	var found: Array = []
	var seen := {}
	var games := 0
	var checked := 0
	var slowest := 0
	while Time.get_ticks_msec() < stop:
		games += 1
		var had := {}  # One puzzle of a kind from each game, so they come from many games.
		var s := H.new_game(_size)
		var moves := 0
		var random_moves := _rng.randi_range(2, 8)
		var weak := _rng.randi_range(0, 1)  # This side plays loosely, so the other gets chances.
		if _only >= 0:
			weak = 1 - _only
		while not H.is_over(s) and moves < 160 and Time.get_ticks_msec() < stop:
			if moves >= 6 and not seen.has(H.key(s)):
				seen[H.key(s)] = true
				checked += 1
				var t := Time.get_ticks_msec()
				_consider(s, found, had, games)
				if _only == H.ATTACKERS and s.turn == H.ATTACKERS:
					var vhad := {}
					for i in VARIANTS:
						var v := _variant(s)
						if v != null and not seen.has(H.key(v)):
							seen[H.key(v)] = true
							_consider(v, found, vhad, games)
				slowest = maxi(slowest, Time.get_ticks_msec() - t)
			var m: int
			var all := H.legal_moves(s)
			var loose := (0.4 if _only < 0 else 0.6) if s.turn == weak else 0.05
			if moves < random_moves or _rng.randf() < loose:
				m = all[_rng.randi_range(0, all.size() - 1)]
			else:
				m = ai.search(s, 2, 25, 0.3, 4)
			H.play(s, m)
			moves += 1
	var counts := {}
	for p: Dictionary in found:
		counts[p["kind"]] = int(counts.get(p["kind"], 0)) + 1
	print("%d x %d: %d games, %d positions checked in %d s (slowest %d ms): %s" % [_size, _size, games, checked, (Time.get_ticks_msec() - t0) / 1000, slowest, counts])
	var f := FileAccess.open(part, FileAccess.WRITE)
	f.store_string(JSON.stringify(found))
	f.close()


func _consider(s: H.State, found: Array, had: Dictionary, game: int) -> void:
	var me := s.turn
	if _only >= 0 and me != _only:
		return
	var side := "king" if me == H.KINGS_SIDE else "capture"
	var search := HnefataflPuzzles.Search.new()
	search.load_state(s, me)
	var moves := search.ordered(me)
	if moves.size() < 4:
		return  # Too little choice.
	for n in range(1, MOST_MOVES[_size][me] + 1):
		if n > 1 and not _promising(search, me):
			return
		search.nodes = 0
		search.budget = BUDGET.get(n, 0)
		search.gave_up = false
		var good := PackedInt32Array()
		for m in moves:
			if search.move_wins(m, n):
				good.append(m)
			if search.gave_up or good.size() > 1:
				break
		if search.gave_up or good.size() > 1:
			return  # Too slow to prove, or more than one way.
		if good.size() == 1:
			var kind := "%s%d" % [side, n]
			if not had.has(kind):
				had[kind] = true
				_keep(found, kind, s, good[0], game, search.nodes + moves.size())
			return  # Won within n: not a puzzle for more moves.


## The same board with an attacker or two, away from the king, moved in close to him (on
## 7 x 7 within two squares, on 11 x 11 beside him, where it takes four to capture him):
## positions where the king is pressed come up seldom in play. null if none.
func _variant(s: H.State) -> H.State:
	var v := H.from_dict({"size": _size, "board": H.to_dict(s)["board"], "turn": H.ATTACKERS})
	for i in (1 if _size == 7 else _rng.randi_range(1, 2)):
		if not _move_in(v):
			return null
	v.history = PackedStringArray([H.key(v)])
	return v


func _move_in(v: H.State) -> bool:
	var s := v
	var king := H.king_cell(s)
	var kr := king / _size
	var kc := king % _size
	var near := func(c: int, most: int) -> bool: return absi(c / _size - kr) + absi(c % _size - kc) <= most
	var movers: Array = []
	var spots: Array = []
	for c in s.board.size():
		if s.board[c] == H.ATTACKER and not near.call(c, 1):
			movers.append(c)
		elif s.board[c] == H.EMPTY and not H.is_special(_size, c) and near.call(c, 2 if _size == 7 else 1):
			spots.append(c)
	if movers.is_empty() or spots.is_empty():
		return false
	v.board[movers[_rng.randi_range(0, movers.size() - 1)]] = H.EMPTY
	v.board[spots[_rng.randi_range(0, spots.size() - 1)]] = H.ATTACKER
	return true


## Only look for longer wins where one seems near (this only saves time: the proof itself
## is exact): the king a slide from an edge with a corner open along it, or an attacker
## within two squares of him.
func _promising(search: HnefataflPuzzles.Search, me: int) -> bool:
	var e: HnefataflOpponent = search.e
	if me == H.KINGS_SIDE:
		return e._routes().y > 0
	var kr: int = e._king / _size
	var kc: int = e._king % _size
	for c in _size * _size:
		if e._b[c] == H.ATTACKER and absi(c / _size - kr) + absi(c % _size - kc) <= 2:
			return true
	return false


func _keep(found: Array, kind: String, s: H.State, answer: int, game: int, work: int) -> void:
	found.append({
		"kind": kind, "game": "%d-%d" % [_rng.seed, game], "work": work,
		"n": KINDS[kind][1], "difficulty": KINDS[kind][2], "size": s.size,
		"board": H.to_dict(s)["board"], "turn": s.turn, "answer": answer,
	})


## Whether a piece in the puzzle sits where it would be taken had an enemy just moved in:
## legal, as only a move captures, but it reads as a mistake.
func _looks_taken(p: Dictionary) -> bool:
	var s := HnefataflPuzzles.position(p)
	var n := s.size
	var next := H.neighbours(n)
	var throne := H.throne(n)
	var hostile := func(c: int, victim: int) -> bool:
		if c < 0:
			return false
		var v := s.board[c]
		if v == H.EMPTY:
			return H.is_special(n, c)
		return H.side_of(v) != victim
	for c in s.board.size():
		var v := s.board[c]
		if v == H.EMPTY:
			continue
		if v == H.KING and (n == 11 or c == throne):
			var around := 0
			for d in 4:
				var q := next[c * 4 + d]
				if q >= 0 and (s.board[q] == H.ATTACKER or (q == throne and s.board[q] == H.EMPTY)):
					around += 1
			if around == 4:
				return true
			continue
		var side := H.side_of(v)
		for d in 2:
			var a := next[c * 4 + d]
			var b := next[c * 4 + d + 2]
			if v == H.KING:
				if a >= 0 and b >= 0 and (s.board[a] == H.ATTACKER or H.is_corner(n, a)) and (s.board[b] == H.ATTACKER or H.is_corner(n, b)):
					return true
			elif hostile.call(a, side) and hostile.call(b, side):
				return true
	return false


func _join(files: PackedStringArray) -> void:
	var lists := {7: [], 11: []}
	for size: int in [7, 11]:
		var by_kind := {}
		var seen := {}
		for kind: String in KINDS:
			by_kind[kind] = []
		for path in files:
			for p: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
				if int(p["size"]) == size and not seen.has(p["board"] + str(p["turn"])) and not _looks_taken(p):
					seen[p["board"] + str(p["turn"])] = true
					by_kind[p["kind"]].append(p)
		for kind: String in KINDS:
			var all: Array = by_kind[kind]
			for i in range(all.size() - 1, 0, -1):
				var j := _rng.randi_range(0, i)
				var t: Variant = all[i]
				all[i] = all[j]
				all[j] = t
			var some := all.slice(0, int(KINDS[kind][3 if size == 7 else 4]))
			# Within a level: the less there is to see through, the earlier.
			some.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["work"] < b["work"])
			print("%d x %d %s: %d found, %d kept" % [size, size, kind, all.size(), some.size()])
			lists[size].append_array(some)
	var lines := PackedStringArray()
	lines.append("class_name HnefataflPuzzleData")
	lines.append("extends RefCounted")
	lines.append("## Generated by tools/make_hnefatafl_puzzles.gd. Do not edit by hand: every puzzle here was")
	lines.append("## proven to have exactly one right first move (\"answer\", as the rules number moves), and")
	lines.append("## no faster win. You play the side to move (turn: 0 the attackers, 1 the king's side) and")
	lines.append("## win within n moves, whatever they do. board: a1 to the end of row 1, then row 2 and so on.")
	for size: int in [7, 11]:
		lines.append("")
		lines.append("const %s := [" % ("SEVEN" if size == 7 else "ELEVEN"))
		var list: Array = lists[size]
		for i in list.size():
			var p: Dictionary = list[i]
			var q := {"id": i + 1, "size": size, "board": p["board"]}
			for key: String in ["n", "difficulty", "turn", "answer"]:
				q[key] = int(p[key])
			lines.append("\t" + JSON.stringify(q, "", true) + ",")
		lines.append("]")
	lines.append("")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("Wrote %d + %d puzzles to %s" % [lists[7].size(), lists[11].size(), OUT])
