extends GdUnitTestSuite
## Nine Men's Morris rules (BUILD_PLAN.md G11.1, DISCUSSION.md section 38): placing,
## moving, mills and what they may take, flying at three, two mills taking one piece, the
## two ways to lose and the two draws, saving, and random games that always end.

const M := preload("res://games/morris/morris_rules.gd")


## A position from 24 characters ("." empty, "0", "1"), pieces in hand and whose turn.
func _pos(text: String, hand0 := 0, hand1 := 0, turn := 0) -> M.State:
	var s := M.new_game()
	for p in 24:
		s.board[p] = -1 if text[p] == "." else int(text[p])
	s.in_hand = PackedInt32Array([hand0, hand1])
	s.turn = turn
	s.history = PackedStringArray([M.key(s)])
	return s


## The text for a board with player 0 on `zeros` and player 1 on `ones`.
func _text(zeros: Array, ones: Array) -> String:
	var out := ""
	for p in 24:
		out += "0" if zeros.has(p) else ("1" if ones.has(p) else ".")
	return out


func test_a_new_game_is_empty_with_nine_each_to_place() -> void:
	var s := M.new_game()
	assert_int(s.board.count(-1)).is_equal(24)
	assert_array(Array(s.in_hand)).is_equal([9, 9])
	assert_int(s.turn).is_equal(0)
	assert_int(M.legal_moves(s).size()).is_equal(24)
	for m in M.legal_moves(s):
		assert_int(M.from_of(m)).is_equal(M.NONE)
		assert_int(M.take_of(m)).is_equal(M.NONE)


func test_the_board_has_24_points_32_lines_and_16_mills() -> void:
	var degree := 0
	for p in 24:
		degree += M.neighbours(p).size()
		for q in M.neighbours(p):
			assert_bool(M.neighbours(q).has(p)).is_true()  # Lines go both ways.
	assert_int(degree).is_equal(64)
	assert_int(M.MILLS.size()).is_equal(16)
	assert_array(Array(M.neighbours(0))).contains_exactly_in_any_order([1, 9])
	assert_array(Array(M.neighbours(4))).contains_exactly_in_any_order([1, 3, 5, 7])
	assert_array(Array(M.neighbours(1))).contains_exactly_in_any_order([0, 2, 4])


func test_a_move_number_holds_from_to_and_take() -> void:
	for t in [[M.NONE, 5, M.NONE], [3, 4, 22], [23, 0, 0]]:
		var m := M.encode(t[0], t[1], t[2])
		assert_array([M.from_of(m), M.to_of(m), M.take_of(m)]).is_equal(t)


func test_placing_a_mill_takes_one_of_their_pieces() -> void:
	var s := _pos(_text([0, 1], [9, 10]), 7, 7)
	var moves := Array(M.legal_moves(s)).filter(func(m: int) -> bool: return M.to_of(m) == 2)
	assert_array(moves).contains_exactly_in_any_order([M.encode(M.NONE, 2, 9), M.encode(M.NONE, 2, 10)])
	M.play(s, M.encode(M.NONE, 2, 9))
	assert_int(s.board[9]).is_equal(-1)
	assert_int(s.board[2]).is_equal(0)
	assert_array(Array(s.in_hand)).is_equal([6, 7])
	assert_int(s.turn).is_equal(1)


func test_a_piece_in_a_mill_is_safe_unless_all_are_in_mills() -> void:
	var b := _pos(_text([], [21, 22, 23, 10])).board
	assert_array(Array(M.takeable(b, 0))).is_equal([10])
	b = _pos(_text([], [21, 22, 23])).board
	assert_array(Array(M.takeable(b, 0))).is_equal([21, 22, 23])


func test_two_mills_at_once_take_only_one_piece() -> void:
	var s := _pos(_text([1, 2, 9, 21], [4, 10, 14, 22]), 5, 5)
	var moves := Array(M.legal_moves(s)).filter(func(m: int) -> bool: return M.to_of(m) == 0)
	assert_int(moves.size()).is_equal(4)  # One move for each piece it may take.
	M.play(s, moves[0])
	assert_int(M.on_board(s, 1)).is_equal(3)


func test_pieces_move_along_a_line_to_the_next_empty_point() -> void:
	var s := _pos(_text([4, 0, 9, 18], [1, 7, 20, 23]))
	assert_array(Array(M.targets(s, 4))).contains_exactly_in_any_order([3, 5])
	assert_array(Array(M.targets(s, 7))).is_empty()  # Not yours.
	assert_array(Array(M.targets(s, M.NONE))).is_empty()  # Nothing left to place.


func test_you_cannot_move_while_you_still_have_pieces_to_place() -> void:
	var s := _pos(_text([4], [7]), 8, 8)
	assert_array(Array(M.targets(s, 4))).is_empty()
	for m in M.legal_moves(s):
		assert_int(M.from_of(m)).is_equal(M.NONE)


func test_moving_into_a_line_makes_a_mill_and_doing_it_again_makes_another() -> void:
	var s := _pos(_text([0, 1, 14, 18], [9, 13, 19, 22]))
	assert_bool(M.makes_mill(s, 14, 2)).is_true()
	M.play(s, M.encode(14, 2, 9))
	assert_int(s.board[9]).is_equal(-1)
	M.play(s, M.encode(13, 12))
	M.play(s, M.encode(2, 14))  # Out of the mill...
	M.play(s, M.encode(12, 13))
	assert_bool(M.makes_mill(s, 14, 2)).is_true()  # ...and back in: a mill again.
	assert_bool(Array(M.legal_moves(s)).has(M.encode(14, 2, 13))).is_true()


func test_a_mill_made_by_moving_along_its_own_line_is_not_a_mill() -> void:
	var s := _pos(_text([0, 1, 5], [9, 13, 19, 22]))
	assert_bool(M.makes_mill(s, 1, 2)).is_false()  # 1 leaves the line it would complete.


func test_three_pieces_fly_to_any_empty_point() -> void:
	var s := _pos(_text([3, 10, 22], [0, 7, 14, 20]))
	assert_bool(M.can_fly(s, 0)).is_true()
	assert_int(M.targets(s, 3).size()).is_equal(17)  # Every empty point.
	s = _pos(_text([3, 10, 22, 16], [0, 7, 14, 20]))
	assert_bool(M.can_fly(s, 0)).is_false()
	assert_array(Array(M.targets(s, 3))).contains_exactly_in_any_order([4])


func test_three_pieces_with_some_still_in_hand_do_not_fly() -> void:
	var s := _pos(_text([3, 10, 22], [0, 7, 14]), 2, 3)
	assert_bool(M.can_fly(s, 0)).is_false()


func test_a_player_down_to_two_pieces_loses() -> void:
	var s := _pos(_text([0, 2, 4, 6], [9, 13, 19]))
	M.play(s, M.encode(4, 1, 13))
	assert_int(M.result(s)).is_equal(M.WIN_0)
	assert_str(s.reason).is_equal(M.PIECES_LEFT)
	assert_array(Array(M.legal_moves(s))).is_empty()


func test_a_player_who_cannot_move_loses() -> void:
	var s := _pos(_text([4, 14, 10, 22], [0, 1, 2, 9]))
	M.play(s, M.encode(22, 21))
	assert_int(M.result(s)).is_equal(M.WIN_0)
	assert_str(s.reason).is_equal(M.BLOCKED)


func test_a_player_still_placing_is_never_blocked() -> void:
	var s := _pos(_text([4, 14, 10, 22], [0, 1, 2, 9]), 1, 1)
	M.play(s, M.encode(M.NONE, 21))
	assert_int(M.result(s)).is_equal(M.ONGOING)


func test_the_same_position_three_times_is_a_draw() -> void:
	var s := _pos(_text([3, 5, 18, 20], [6, 8, 15, 17]))
	var shuffle := [M.encode(3, 4), M.encode(6, 7), M.encode(4, 3), M.encode(7, 6)]
	for i in 7:
		M.play(s, shuffle[i % 4])
		assert_int(M.result(s)).override_failure_message("move %d" % i).is_equal(M.ONGOING)
	M.play(s, shuffle[3])  # The start, for the third time.
	assert_int(M.result(s)).is_equal(M.DRAW)
	assert_str(s.reason).is_equal(M.REPEAT)


func test_fifty_moves_each_without_a_piece_taken_is_a_draw() -> void:
	var s := _pos(_text([3, 5, 18, 20], [6, 8, 15, 17]))
	s.quiet = M.QUIET_LIMIT - 1
	M.play(s, M.encode(3, 4))
	assert_int(M.result(s)).is_equal(M.DRAW)
	assert_str(s.reason).is_equal(M.QUIET)


func test_taking_a_piece_starts_the_count_and_the_positions_again() -> void:
	var s := _pos(_text([0, 1, 14, 18], [9, 13, 19, 22]))
	s.quiet = 40
	s.history.append("an old position")
	M.play(s, M.encode(14, 2, 9))
	assert_int(s.quiet).is_equal(0)
	assert_array(Array(s.history)).is_equal([M.key(s)])


func test_a_game_saves_and_loads_with_its_history() -> void:
	var s := _pos(_text([3, 5, 18, 20], [6, 8, 15, 17]))
	M.play(s, M.encode(3, 4))
	M.play(s, M.encode(6, 7))
	var back := M.from_dict(JSON.parse_string(JSON.stringify(M.to_dict(s))))
	assert_dict(M.to_dict(back)).is_equal(M.to_dict(s))
	M.play(back, M.encode(4, 3))
	M.play(back, M.encode(7, 6))
	assert_int(back.history.count(M.key(back))).is_equal(2)  # The repeat count survives.


func test_random_games_always_end_with_a_reason() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var reasons := {}
	for g in 120:
		var s := M.new_game()
		var guard := 0
		while not M.is_over(s) and guard < 2000:
			var moves := M.legal_moves(s)
			assert_bool(moves.is_empty()).is_false()
			M.play(s, moves[rng.randi_range(0, moves.size() - 1)])
			for p in 2:
				assert_int(M.pieces_left(s, p)).is_less_equal(9)
			guard += 1
		assert_bool(M.is_over(s)).is_true()
		assert_bool(s.reason in [M.PIECES_LEFT, M.BLOCKED, M.REPEAT, M.QUIET]).is_true()
		reasons[s.reason] = int(reasons.get(s.reason, 0)) + 1
	assert_int(int(reasons.get(M.PIECES_LEFT, 0))).is_greater(0)
