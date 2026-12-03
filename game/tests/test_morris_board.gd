extends GdUnitTestSuite
## The Nine Men's Morris board (BUILD_PLAN.md G11.2, DISCUSSION.md section 38): where
## the points and the rows of stones sit, placing and moving by tapping, a mill waiting
## for the stone to take, putting a stone back, flying, moves from elsewhere, skipping a
## move that still reports its mill and capture, lessons limiting the moves, and the end.

const M := preload("res://games/morris/morris_rules.gd")
const Board := preload("res://games/morris/board/morris_board_view.gd")


func _board(text := "", hand0 := 9, hand1 := 9, turn := 0) -> Board:
	var b: Board = Board.new()
	add_child(auto_free(b))
	b.layout(Vector2(1000, 1300))
	var s := M.new_game()
	if text != "":
		for p in 24:
			s.board[p] = -1 if text[p] == "." else int(text[p])
		s.in_hand = PackedInt32Array([hand0, hand1])
		s.turn = turn
		s.history = PackedStringArray([M.key(s)])
	b.set_state(s)
	return b


func _text(zeros: Array, ones: Array) -> String:
	var out := ""
	for p in 24:
		out += "0" if zeros.has(p) else ("1" if ones.has(p) else ".")
	return out


func _settle(b: Board) -> void:
	var guard := 0
	while b.busy and guard < 600:
		b._process(1.0 / 60.0)
		guard += 1


func _sounds(b: Board) -> Array:
	var out: Array = []
	b.played.connect(func(k: String) -> void: out.append(k))
	return out


func test_the_points_form_three_squares_inside_the_board_with_a_row_of_stones_each_side() -> void:
	var b := _board()
	assert_bool(Rect2(Vector2.ZERO, Vector2(1000, 1300)).encloses(b.frame)).is_true()
	for p in 24:
		assert_bool(b.frame.has_point(b.point_pos(p))).is_true()
		assert_int(b.point_at(b.point_pos(p))).is_equal(p)
	assert_float(b.point_pos(1).x).is_equal_approx(b.point_pos(22).x, 0.01)  # Square.
	assert_float(b.point_pos(9).y).is_equal_approx(b.point_pos(14).y, 0.01)
	assert_float(b.point_pos(2).x - b.point_pos(0).x).is_equal_approx(b.point_pos(21).y - b.point_pos(0).y, 0.01)
	assert_float(b.hand_pos(0, 0).y).is_greater(b.frame.end.y)  # Yours below...
	assert_float(b.hand_pos(1, 0).y).is_less(b.frame.position.y)  # ...theirs above.
	assert_float(b.hand_pos(0, 8).y).is_less(1300.0)
	b.bottom = 1
	assert_float(b.hand_pos(1, 0).y).is_greater(b.frame.end.y)


func test_tapping_an_empty_point_places_a_stone_from_your_row() -> void:
	var b := _board()
	var sounds := _sounds(b)
	var sent: Array = []
	b.human_moved.connect(func(m: int) -> void: sent.append(m))
	b._tap(4)
	assert_bool(b.busy).is_true()
	assert_array(sounds).is_equal(["place"])
	assert_array(sent).is_equal([M.encode(M.NONE, 4)])
	_settle(b)
	assert_int(b.state.board[4]).is_equal(0)
	assert_array(Array(b.state.in_hand)).is_equal([8, 9])
	b._tap(4)  # Taken now, and it's their turn anyway.
	assert_bool(b.busy).is_false()


func test_a_mill_waits_for_the_stone_to_take_then_takes_it() -> void:
	var b := _board(_text([0, 1], [21, 22, 23, 10]), 7, 5)
	var sounds := _sounds(b)
	b._tap(2)
	assert_bool(b.busy).is_false()
	assert_int(b.pending).is_equal(2)
	assert_array(sounds).is_equal(["mill"])
	assert_array(Array(b.takes_for(M.NONE, 2))).is_equal([10])  # Their mill is safe.
	b._tap(22)
	assert_str(sounds[-1]).is_equal("nope")
	assert_bool(b.busy).is_false()
	b._tap(10)
	assert_bool(b.busy).is_true()
	_settle(b)
	assert_int(sounds.count("mill")).is_equal(1)
	assert_bool(sounds.has("capture")).is_true()
	assert_int(b.state.board[10]).is_equal(-1)
	assert_int(b.state.board[2]).is_equal(0)


func test_tapping_the_stone_waiting_for_a_take_puts_it_back() -> void:
	var b := _board(_text([0, 1], [9, 10]), 7, 7)
	b._tap(2)
	assert_int(b.pending).is_equal(2)
	b._tap(2)
	assert_int(b.pending).is_equal(-1)
	assert_int(b.state.board[2]).is_equal(-1)  # Nothing was played.
	b._tap(5)
	assert_bool(b.busy).is_true()


func test_moving_is_pick_then_point_and_the_stone_can_be_put_back() -> void:
	var b := _board(_text([4, 0, 9, 18], [1, 7, 20, 23]), 0, 0)
	var sounds := _sounds(b)
	b._tap(7)  # Theirs.
	assert_array(sounds).is_equal(["nope"])
	b._tap(4)
	assert_int(b.picked).is_equal(4)
	assert_array(Array(b.targets_from(4))).contains_exactly_in_any_order([3, 5])
	b._tap(4)
	assert_int(b.picked).is_equal(-1)  # Put back.
	b._tap(4)
	b._tap(9)  # Another of yours: picks that one instead.
	assert_int(b.picked).is_equal(9)
	b._tap(22)  # Not a line away.
	assert_str(sounds[-1]).is_equal("nope")
	b._tap(10)
	assert_str(sounds[-1]).is_equal("move")
	_settle(b)
	assert_int(b.state.board[10]).is_equal(0)
	assert_int(b.state.board[9]).is_equal(-1)


func test_with_three_left_a_stone_flies_anywhere() -> void:
	var b := _board(_text([3, 10, 22], [0, 7, 14, 20]), 0, 0)
	var sounds := _sounds(b)
	b._tap(3)
	assert_int(b.targets_from(3).size()).is_equal(17)
	b._tap(23)
	assert_str(sounds[-1]).is_equal("fly")
	_settle(b)
	assert_int(b.state.board[23]).is_equal(0)


func test_a_move_from_elsewhere_plays_and_a_skip_still_reports_its_mill_and_capture() -> void:
	var b := _board(_text([0, 1, 14, 18], [9, 13, 19, 22]), 0, 0)
	var sounds := _sounds(b)
	b.play_move(M.encode(14, 2, 9))
	assert_bool(b.busy).is_true()
	b.skip()
	assert_bool(b.busy).is_false()
	assert_bool(sounds.has("mill") and sounds.has("capture")).is_true()
	assert_int(b.state.board[9]).is_equal(-1)
	b.play_move(M.encode(0, 9))  # Not their move: ignored.
	assert_bool(b.busy).is_false()


func test_a_lesson_allows_only_its_own_moves() -> void:
	var b := _board()
	b.only_moves = PackedInt32Array([M.encode(M.NONE, 4)])
	var sounds := _sounds(b)
	b._tap(0)
	assert_array(sounds).is_equal(["nope"])
	b._tap(4)
	assert_bool(b.busy).is_true()


func test_the_board_says_when_the_game_is_over() -> void:
	var b := _board(_text([4, 14, 10, 22], [0, 1, 2, 9]), 0, 0)
	var sounds := _sounds(b)
	b._tap(22)
	b._tap(21)
	_settle(b)
	assert_bool(M.is_over(b.state)).is_true()
	assert_str(sounds[-1]).is_equal("end")
	b._tap(0)
	assert_bool(b.busy).is_false()


func test_the_preview_draws_a_position_without_rows_or_taps() -> void:
	var p := MorrisPreview.create(M.new_game(), 200.0, true)
	add_child(auto_free(p))
	p.size = Vector2(300, 200)
	await get_tree().process_frame
	assert_bool(p.board.interactive).is_false()
	assert_float(p.board.frame.size.y).is_less_equal(200.0)
