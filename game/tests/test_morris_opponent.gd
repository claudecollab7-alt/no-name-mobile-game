extends GdUnitTestSuite
## The Nine Men's Morris computer (BUILD_PLAN.md G11.3): its own move finder agrees with
## the rules, moves are taken back exactly, it takes a mill when offered, blocks one,
## finishes a won game at every level, and always answers legally and in time.

const M := preload("res://games/morris/morris_rules.gd")


func _pos(zeros: Array, ones: Array, hand0 := 0, hand1 := 0, turn := 0) -> M.State:
	var s := M.new_game()
	for p in 24:
		s.board[p] = 0 if zeros.has(p) else (1 if ones.has(p) else -1)
	s.in_hand = PackedInt32Array([hand0, hand1])
	s.turn = turn
	s.history = PackedStringArray([M.key(s)])
	return s


func _load(ai: MorrisOpponent, s: M.State) -> void:
	ai._board = s.board.duplicate()
	ai._hand = s.in_hand.duplicate()
	ai._count = PackedInt32Array([M.on_board(s, 0), M.on_board(s, 1)])
	ai._key = ai._hash()


## Positions from random games: placing, moving and flying.
func _positions(n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var out: Array = []
	while out.size() < n:
		var s := M.new_game()
		while not M.is_over(s):
			if rng.randf() < 0.15:
				out.append(s.copy())
			var moves := M.legal_moves(s)
			M.play(s, moves[rng.randi_range(0, moves.size() - 1)])
	return out.slice(0, n)


func test_the_search_finds_the_same_moves_as_the_rules() -> void:
	var ai := MorrisOpponent.new(3)
	var flying := 0
	for s: M.State in _positions(300):
		_load(ai, s)
		var mine := Array(ai._moves(s.turn))
		var rules := Array(M.legal_moves(s))
		mine.sort()
		rules.sort()
		assert_array(mine).is_equal(rules)
		if M.can_fly(s, s.turn):
			flying += 1
	assert_int(flying).is_greater(0)  # Flying positions were checked too.


func test_moves_are_taken_back_exactly() -> void:
	var ai := MorrisOpponent.new(3)
	for s: M.State in _positions(60):
		_load(ai, s)
		var key: int = ai._key
		var board: PackedInt32Array = ai._board.duplicate()
		for m in M.legal_moves(s):
			ai._make(s.turn, m)
			assert_int(ai._key).is_equal(ai._hash())
			var after := M.after(s, m)
			assert_array(Array(ai._board)).is_equal(Array(after.board))
			ai._unmake(s.turn, m)
		assert_int(ai._key).is_equal(key)
		assert_array(Array(ai._board)).is_equal(Array(board))


func test_hard_takes_a_stone_when_it_can_make_a_mill() -> void:
	# Medium may first box them in (18 to 10) and take next move, since taking now leaves
	# them three stones that fly; Hard sees far enough to take at once.
	var s := _pos([0, 1, 14, 18], [9, 13, 19, 22])
	var m := MorrisOpponent.new(5).choose_move(s, "hard")
	assert_int(M.take_of(m)).is_not_equal(M.NONE)


func test_it_blocks_a_mill_while_placing() -> void:
	var s := _pos([4, 15], [0, 1], 7, 7)
	for level: String in ["medium", "hard"]:
		var m := MorrisOpponent.new(5).choose_move(s, level)
		assert_int(M.to_of(m)).override_failure_message(level).is_equal(2)


func test_every_level_finishes_a_won_game() -> void:
	var s := _pos([0, 2, 4, 6], [9, 13, 19])  # 4 to 1 makes a mill; they're down to two.
	for level: String in ["easy", "medium", "hard"]:
		for i in 5:
			var m := MorrisOpponent.new(i + 1).choose_move(s, level)
			var after := M.after(s, m)
			assert_int(M.result(after)).override_failure_message(level).is_equal(M.WIN_0)


func test_it_traps_a_player_who_has_one_way_out() -> void:
	var s := _pos([4, 14, 10, 22], [0, 1, 2, 9])  # 22 to 21 leaves them no move.
	var m := MorrisOpponent.new(5).choose_move(s, "hard")
	assert_int(M.result(M.after(s, m))).is_equal(M.WIN_0)


func test_every_level_answers_legally_and_in_time() -> void:
	var positions := _positions(12)
	positions.push_front(M.new_game())
	for level: String in ["easy", "medium", "hard"]:
		var ai := MorrisOpponent.new(9)
		for s: M.State in positions if level != "hard" else positions.slice(0, 4):  # Hard thinks 1.2 s.
			if M.is_over(s):
				continue
			var t0 := Time.get_ticks_msec()
			var m := ai.choose_move(s, level)
			var took := Time.get_ticks_msec() - t0
			assert_bool(M.legal_moves(s).has(m)).override_failure_message("%s: %d" % [level, m]).is_true()
			assert_int(took).override_failure_message(level).is_less(1600)
	assert_int(MorrisOpponent.new(1).choose_move(_pos([4, 14, 10, 21], [0, 1, 2, 9], 0, 0, 1), "hard")).is_equal(-1)
