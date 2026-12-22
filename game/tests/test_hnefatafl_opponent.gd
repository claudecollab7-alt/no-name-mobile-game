extends GdUnitTestSuite
## The Hnefatafl computer (BUILD_PLAN.md G14.3): its own moves and captures agree with the
## rules on both boards and are taken back exactly; it takes a win when there is one
## (escape, taking the king, a ring), blocks the king's way to a corner, finds a fork of
## two corners, keeps the king's side from losing by repetition, and every level answers
## with a legal move, in time, for both sides on both boards.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")


## An empty board of `size` with pieces put on it: "x a4", "k d1" and so on.
func _place(size: int, pieces: Array, turn := H.ATTACKERS) -> H.State:
	var s := H.new_game(size)
	s.board.fill(H.EMPTY)
	for p: String in pieces:
		s.board[_c(size, p.substr(2))] = {"x": H.ATTACKER, "o": H.DEFENDER, "k": H.KING}[p[0]]
	s.turn = turn
	s.moves_played = 20
	s.history = PackedStringArray([H.key(s)])
	return s


func _c(size: int, name: String) -> int:
	return Grid.cell(size, "abcdefghijk".find(name[0]), int(name.substr(1)) - 1)


func _m(size: int, from: String, to: String) -> int:
	return H.encode(size, _c(size, from), _c(size, to))


## Positions from random games on both boards, and scattered ones crowded on the edges so
## that rows on the edge and kings beside the throne come up.
func _positions(n: int, seed_value := 23) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array = []
	while out.size() < n:
		var size: int = H.SIZES[out.size() % 2]
		var s := H.new_game(size)
		if out.size() % 3 == 2:
			s.board.fill(H.EMPTY)
			for i in rng.randi_range(10, 40 if size == 11 else 18):
				var c := rng.randi_range(0, size * size - 1)
				if rng.randi() % 2:
					c = Grid.cell(size, rng.randi_range(1, size - 2), rng.randi_range(0, 1))
				if not H.is_special(size, c):
					s.board[c] = rng.randi() % 2
			s.board[[H.throne(size) - 1, H.throne(size) - size, rng.randi_range(1, size - 2)][rng.randi() % 3]] = H.KING
			s.turn = rng.randi() % 2
			s.history = PackedStringArray([H.key(s)])
		for i in rng.randi_range(0, 30):
			if H.is_over(s):
				break
			var moves := H.legal_moves(s)
			H.play(s, moves[rng.randi_range(0, moves.size() - 1)])
		if not H.is_over(s):
			out.append(s)
	return out


func test_its_moves_and_captures_agree_with_the_rules_and_are_taken_back_exactly() -> void:
	var ai := HnefataflOpponent.new(1)
	var checked := 0
	var taken := 0
	var kings := 0
	for s: H.State in _positions(60):
		ai._load(s)
		var mine := Array(ai._moves(s.turn))
		var rules := Array(H.legal_moves(s))
		mine.sort()
		rules.sort()
		assert_array(mine).is_equal(rules)
		var board := ai._b.duplicate()
		var key := ai._key
		for m in rules:
			var a := H.after(s, m)
			var rec := ai._make(m)
			checked += 1
			assert_array(Array(ai._b)).override_failure_message("%s %d" % [H.key(s), m]).is_equal(Array(a.board))
			assert_bool(rec[rec.size() - 1] == 1).is_equal(a.reason == H.KING_TAKEN)
			assert_int(ai._count[0]).is_equal(H.count(a, H.ATTACKER))
			assert_int(ai._count[1]).is_equal(H.count(a, H.DEFENDER))
			taken += rec.size() - 4
			kings += rec[rec.size() - 1]
			ai._unmake(rec)
			assert_array(Array(ai._b)).is_equal(Array(board))
			assert_int(ai._key).is_equal(key)
			assert_int(ai._king).is_equal(H.king_cell(s))
	assert_int(checked).is_greater(3000)
	assert_int(taken).is_greater(20)
	assert_int(kings).is_greater(0)


func test_it_takes_a_win_when_there_is_one() -> void:
	for level: String in ["easy", "medium", "hard"]:
		var ai := HnefataflOpponent.new(3)
		# The king's way to a corner is open.
		var s := _place(7, ["k a3", "o a4", "x c5", "x e2", "x f6", "o e5"], H.KINGS_SIDE)
		assert_int(ai.choose_move(s, level)).override_failure_message(level).is_equal(_m(7, "a3", "a1"))
		# The king can be taken.
		s = _place(11, ["k d4", "x c4", "x e4", "x d5", "x h3", "o j9", "o b9"])
		assert_int(ai.choose_move(s, level)).override_failure_message(level).is_equal(_m(11, "h3", "d3"))
		# A ring can be closed round the king on his throne: judged at the root by the rules.
		s = _place(7, ["x d6", "x c5", "x e5", "x e4", "x d3", "k d4", "o d5", "x a4"])
		assert_str(H.after(s, _m(7, "a4", "c4")).reason).is_equal(H.RING)
		assert_int(ai.choose_move(s, level)).override_failure_message(level).is_equal(_m(7, "a4", "c4"))


func test_the_attackers_block_the_kings_way_to_a_corner() -> void:
	for level: String in ["medium", "hard"]:
		var ai := HnefataflOpponent.new(5)
		# The king on a3 could slide to a1 next; only e2 to a2 stops him.
		var s := _place(7, ["k a3", "o a4", "x e2", "x f6", "x c6"])
		assert_int(ai.choose_move(s, level)).override_failure_message(level).is_equal(_m(7, "e2", "a2"))


func test_the_king_finds_a_fork_of_two_corners() -> void:
	for level: String in ["medium", "hard"]:
		var ai := HnefataflOpponent.new(7)
		# From d3 the king can reach an edge with both its corners open (d1, a3 or g3):
		# the attackers can shut only one of them.
		var s := _place(7, ["k d3", "x b6", "x f6", "x d6", "o c5"], H.KINGS_SIDE)
		var a := H.after(s, ai.choose_move(s, level))
		ai._load(a)
		assert_int(ai._routes().x).override_failure_message(level).is_equal(2)


func test_the_kings_side_never_lets_a_position_come_up_a_third_time() -> void:
	var s := _place(7, ["k c3", "x e5", "o f2", "x b6"], H.KINGS_SIDE)
	for i in 6:
		var pair: Array = [["c3", "c4"], ["e5", "e6"], ["c4", "c3"], ["e6", "e5"]][i % 4]
		H.play(s, _m(7, pair[0], pair[1]))
	# The king is back on c4 and the attacker on e6: c4 to c3 would let e6 to e5 bring
	# the start round a third time.
	var trap := _m(7, "c4", "c3")
	assert_bool(H.risks_repeat(s, trap)).is_true()
	for level: String in ["easy", "medium", "hard"]:
		for seed_value in 4:
			var ai := HnefataflOpponent.new(seed_value + 1)
			assert_int(ai.choose_move(s, level)).override_failure_message(level).is_not_equal(trap)
	var ai := HnefataflOpponent.new(2)
	ai._load(s)
	var twice: Array = []
	for k in s.history:
		if k.ends_with("|1") and s.history.count(k) >= 2 and not twice.has(k):
			twice.append(k)
	assert_bool(ai._repeat_threat(H.after(s, trap).board, twice)).is_true()
	assert_bool(ai._repeat_threat(H.after(s, _m(7, "c4", "d4")).board, twice)).is_false()


func test_every_level_answers_with_a_legal_move_in_time_on_both_boards() -> void:
	var limits := {"easy": 400, "medium": 1000, "hard": 1700}
	var positions := _positions(8, 77)
	positions.push_front(H.new_game(7))
	positions.push_front(H.new_game(11))
	var s1 := H.new_game(11)
	H.play(s1, _m(11, "d11", "d9"))
	positions.push_front(s1)  # The king's side to move on the big board.
	for level: String in ["easy", "medium", "hard"]:
		var ai := HnefataflOpponent.new(9)
		for s: H.State in positions if level != "hard" else positions.slice(0, 4):  # Hard thinks 1.5 s.
			var t0 := Time.get_ticks_msec()
			var m := ai.choose_move(s, level)
			var took := Time.get_ticks_msec() - t0
			assert_int(took).override_failure_message("%s on %d: %d ms" % [level, s.size, took]).is_less(int(limits[level]))
			assert_bool(H.is_legal(s, m)).override_failure_message(level).is_true()
	# A browser can cap the thinking time.
	var t1 := Time.get_ticks_msec()
	HnefataflOpponent.new(4).choose_move(H.new_game(11), "hard", 300)
	assert_int(Time.get_ticks_msec() - t1).is_less(500)
	# Nothing to choose once the game is over.
	var over := _place(7, ["k a3", "x f5"], H.KINGS_SIDE)
	H.play(over, _m(7, "a3", "a1"))
	assert_int(HnefataflOpponent.new(1).choose_move(over, "hard")).is_equal(-1)
