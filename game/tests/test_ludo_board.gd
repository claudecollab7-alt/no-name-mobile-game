extends GdUnitTestSuite
## The Ludo board view (BUILD_PLAN.md G7.2): the track and its squares, home columns,
## turning the board round, rolling the die, picking a token, hopping, capturing, the
## roll that passes the turn, lessons' token limits, and the small preview.

const L := preload("res://games/ludo/ludo_rules.gd")
const Board := preload("res://games/ludo/board/ludo_board_view.gd")

var board: Board
var events: Array = []
var moved: Array = []
var results: Array = []
var asked := 0


func before_test() -> void:
	events = []
	moved = []
	results = []
	asked = 0
	board = auto_free(Board.new())
	add_child(board)
	board.layout(Vector2(1000, 1400))
	board.new_game()
	board.played.connect(func(kind: String) -> void: events.append(kind))
	board.human_moved.connect(func(t: int) -> void: moved.append(t))
	board.rolled.connect(func(r: String) -> void: results.append(r))
	board.roll_tapped.connect(func() -> void: asked += 1)


func _settle() -> void:
	for i in 600:
		if not board.busy:
			return
		await get_tree().process_frame


func _pos(tokens: Array, turn := 0, seats := [true, true, true, true]) -> L.State:
	var s := L.new_game(seats, 4, turn)
	for c in L.COLOURS:
		for t in 4:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else L.YARD
	return s


func test_the_track_is_52_touching_squares_round_the_cross() -> void:
	var cells: Array = Board.loop_cells()
	assert_int(cells.size()).is_equal(L.TRACK)
	var seen := {}
	for i in cells.size():
		var a: Vector2i = cells[i]
		var b: Vector2i = cells[(i + 1) % cells.size()]
		assert_int(maxi(absi(a.x - b.x), absi(a.y - b.y))).is_equal(1)  # Next door (corners cut diagonally).
		var in_arm := (a.x >= 6 and a.x <= 8) or (a.y >= 6 and a.y <= 8)
		var in_middle := a.x >= 6 and a.x <= 8 and a.y >= 6 and a.y <= 8
		assert_bool(in_arm and not in_middle).is_true()
		seen[a] = true
	assert_int(seen.size()).is_equal(L.TRACK)
	# Start squares (Red, Green, Yellow, Blue) and the stars, as on a classic board.
	assert_array([Board.track_cell(0), Board.track_cell(13), Board.track_cell(26), Board.track_cell(39)]).is_equal([Vector2i(6, 13), Vector2i(1, 6), Vector2i(8, 1), Vector2i(13, 8)])
	assert_array([Board.track_cell(8), Board.track_cell(21), Board.track_cell(34), Board.track_cell(47)]).is_equal([Vector2i(2, 8), Vector2i(6, 2), Vector2i(12, 6), Vector2i(8, 12)])


func test_each_colour_turns_off_up_its_own_column_to_the_middle() -> void:
	var middle := Vector2(7.5, 7.5)
	for c in L.COLOURS:
		var last := board.token_grid(c, 0, 50)
		var first := board.token_grid(c, 0, L.HOME_COLUMN)
		assert_float(last.distance_to(first)).is_equal_approx(1.0, 0.001)
		for p in range(L.HOME_COLUMN, L.HOME - 1):
			var a := board.token_grid(c, 0, p)
			var b := board.token_grid(c, 0, p + 1)
			assert_float(a.distance_to(b)).is_equal_approx(1.0, 0.001)
			assert_float(b.distance_to(middle)).is_less(a.distance_to(middle))
		assert_float(board.token_grid(c, 0, L.HOME).distance_to(middle)).is_less(1.0)
	# The four yard spots of a colour are all different, and inside its corner.
	var red := []
	for t in 4:
		var g := board.token_grid(0, t, L.YARD)
		assert_bool(g.x < 6.0 and g.y > 9.0).is_true()  # Red: bottom left.
		red.append(g)
	assert_int(red.size()).is_equal(4)


func test_the_board_fits_and_turns_so_any_colour_sits_bottom_left() -> void:
	var area := Rect2(Vector2.ZERO, Vector2(1000, 1400))
	assert_bool(area.encloses(board.frame)).is_true()
	for c in L.COLOURS:
		assert_bool(area.has_point(board.die_pos(c))).is_true()
	var mid := board.frame.get_center()
	var red_yard := board.token_pos(0, 0, L.YARD)
	assert_bool(red_yard.x < mid.x and red_yard.y > mid.y).is_true()
	assert_float(board.die_pos(0).y).is_greater(board.frame.end.y)  # Red's die below the board.
	board.bottom_colour = 1
	var green_yard := board.token_pos(1, 0, L.YARD)
	assert_bool(green_yard.x < mid.x and green_yard.y > mid.y).is_true()
	assert_float(board.die_pos(1).y).is_greater(board.frame.end.y)
	assert_float(board.die_pos(0).x).is_greater(mid.x)  # Red now bottom right.
	# Turning keeps the way round: the next square is still clockwise.
	var a := board.token_pos(1, 0, 0) - mid
	var b := board.token_pos(1, 0, 6) - mid
	assert_float(a.cross(b)).is_greater(0.0)


func test_tapping_the_die_asks_for_a_roll_and_a_roll_with_no_move_passes() -> void:
	board._tap(board.die_pos(0))
	assert_int(asked).is_equal(1)
	board._tap(board.frame.get_center())  # Not the die.
	assert_array(events).is_equal(["nope"])
	board.roll_die(3)
	assert_bool(board.busy).is_true()
	await _settle()
	assert_array(events).is_equal(["nope", "roll", "pass"])
	assert_array(results).is_equal(["pass"])
	assert_int(board.state.turn).is_equal(1)
	assert_int(board._die_colour).is_equal(1)  # The die moves on to Green's pad.


func test_a_six_brings_a_token_out_when_tapped() -> void:
	board.roll_die(6)
	board.skip()
	assert_array(results).is_equal(["move"])
	assert_array(Array(board.movable())).is_equal([0, 1, 2, 3])
	assert_int(board.token_at(board.token_pos(0, 2, L.YARD))).is_equal(2)
	assert_int(board.token_at(board.frame.position)).is_equal(-1)
	board._tap(board.token_pos(0, 2, L.YARD))
	assert_array(moved).is_equal([2])
	assert_bool(board.busy).is_true()
	await _settle()
	assert_int(board.state.tokens[0][2]).is_equal(0)
	assert_bool(events.has("out")).is_true()
	assert_str(board.state.phase).is_equal(L.ROLL)  # A 6: Red rolls again.
	assert_int(board.state.turn).is_equal(0)


func test_tapping_where_a_token_would_land_moves_it() -> void:
	board.set_state(_pos([[5, 20]]))
	board.roll_die(2)
	board.skip()
	board._tap(board.token_pos(0, 1, 22))
	assert_array(moved).is_equal([1])
	board.skip()
	assert_int(board.state.tokens[0][1]).is_equal(22)
	assert_bool(board.busy).is_false()


func test_a_tap_on_a_token_means_that_token_even_where_another_would_land() -> void:
	board.set_state(_pos([[9, 10]]))  # A 1 takes the first token onto the second's square.
	board.roll_die(1)
	board.skip()
	board._tap(board.token_pos(0, 1, 10))
	assert_array(moved).is_equal([1])


func test_a_capture_hops_square_by_square_and_slides_the_rival_home() -> void:
	var green_at_5 := 5 - 13 + 52
	board.set_state(_pos([[1], [green_at_5]]))
	board.roll_die(4)
	board.skip()
	board._tap(board.token_pos(0, 0, 1))
	assert_int(board._anim_points.size()).is_equal(5)  # From 1, hopping 2, 3, 4, 5.
	assert_int(board.state.tokens[1][0]).is_equal(L.YARD)  # Already back in the rules...
	assert_bool(board._animating(1, 0)).is_true()  # ...but shown sliding home.
	await _settle()
	assert_int(events.count("step")).is_greater_equal(1)
	assert_int(events.count("capture")).is_equal(1)
	assert_bool(board._animating(1, 0)).is_false()
	assert_str(board.state.phase).is_equal(L.ROLL)  # A capture rolls again.


func test_tokens_sharing_a_square_are_drawn_side_by_side() -> void:
	board.set_state(_pos([[10, 10, 3], [10 - 13 + 52 + 0]]))
	var drawn := board._placed()
	var a: Vector2 = drawn[[0, 0]][0]
	var b: Vector2 = drawn[[0, 1]][0]
	assert_float(a.distance_to(b)).is_greater(board.cell * 0.2)
	assert_float(float(drawn[[0, 0]][1])).is_less(1.0)
	assert_float(float(drawn[[0, 2]][1])).is_equal(1.0)  # Alone on its square.


func test_lessons_can_limit_the_tokens_and_three_sixes_pass() -> void:
	board.set_state(_pos([[5, 20, 30]]))
	board.only_tokens = PackedInt32Array([1])
	board.roll_die(2)
	board.skip()
	assert_array(Array(board.movable())).is_equal([1])
	board._tap(board.token_pos(0, 0, 5))
	assert_array(events.slice(-1)).is_equal(["nope"])
	board.only_tokens = PackedInt32Array()
	# Three 6s in a row lose the turn.
	board.set_state(_pos([[L.HOME - 2, L.HOME, L.HOME, L.HOME]], 0, [true, true, false, false]))
	for i in 3:
		board.roll_die(6)
		board.skip()
	assert_array(results.slice(-3)).is_equal(["again", "again", "three"])
	assert_int(board.state.turn).is_equal(1)


func test_the_preview_shows_a_position_without_pads() -> void:
	var p: LudoPreview = auto_free(LudoPreview.create(L.new_game([true, false, true, false], 2), 300.0))
	add_child(p)
	p.size = Vector2(300, 300)
	await get_tree().process_frame
	assert_bool(p.board.compact).is_true()
	assert_bool(Rect2(Vector2.ZERO, p.size).encloses(p.board.frame)).is_true()
	assert_bool(p.board.interactive).is_false()
