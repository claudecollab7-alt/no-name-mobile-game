extends GdUnitTestSuite
## Dayakattam board (BUILD_PLAN.md G9.2): the board turning so any colour starts at the
## bottom, the stick faces for every throw, tapping the sticks, a throw with no move, a 1
## bringing a token from its pad, hops square by square (and round again while circling),
## tapping a token or its landing dot, a capture sliding back to the pad, tokens waiting on
## their pads and home in the centre, pads the size of Ludo's, and the preview.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const Board := preload("res://games/dayakattam/board/dayakattam_board_view.gd")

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
	board.new_game([true, true, false, false], 0)
	board.played.connect(func(kind: String) -> void: events.append(kind))
	board.human_moved.connect(func(t: int) -> void: moved.append(t))
	board.rolled.connect(func(r: String) -> void: results.append(r))
	board.roll_tapped.connect(func() -> void: asked += 1)


func _pos(tokens: Array, turn := 0, cut := [false, false, false, false]) -> D.State:
	var s := D.new_game([true, true, false, false], turn)
	for c in D.COLOURS:
		for t in D.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else D.YARD
	s.cut = cut.duplicate()
	return s


func test_the_board_turns_so_any_colour_starts_at_the_bottom() -> void:
	var r := board.inner()
	var start := board.cell_pos(D.cell(0, 0))
	assert_float(start.x).is_equal_approx(r.get_center().x, 1.0)
	assert_float(start.y).is_greater(r.get_center().y + board.cell * 2.5)  # Bottom row.
	board.bottom_colour = 2
	start = board.cell_pos(D.cell(2, 0))
	assert_float(start.y).is_greater(r.get_center().y + board.cell * 2.5)
	assert_float(board.pad_pos(2).y).is_greater(board.frame.end.y)  # Your pad below, at the left.
	assert_float(board.pad_pos(2).x).is_less(board.frame.get_center().x)


func test_every_throw_has_stick_faces_that_add_up() -> void:
	assert_object(Board.sticks_for(12)).is_equal(Vector2i(0, 0))
	for v in range(1, 7):
		for pick in 4:
			var f := Board.sticks_for(v, pick)
			assert_int(D.throw_value(f.x, f.y)).is_equal(v)


func test_tapping_the_sticks_asks_for_a_throw() -> void:
	board._tap(board.die_pos(0))
	assert_int(asked).is_equal(1)
	board._tap(board.cell_pos(Vector2i(3, 3)))
	assert_array(events).contains(["nope"])


func test_a_throw_with_no_move_holds_then_passes() -> void:
	board.roll_die(3)
	board.skip()
	assert_array(events).contains(["pass"])
	assert_array(results).is_equal(["pass"])
	assert_int(board.state.turn).is_equal(1)
	board.roll_die(12)  # No move, but a 12 throws again.
	board.skip()
	assert_array(results).is_equal(["pass", "again"])
	assert_int(board.state.turn).is_equal(1)


func test_a_one_brings_a_token_from_its_pad() -> void:
	board.roll_die(1)
	board.skip()
	assert_str(board.state.phase).is_equal(D.MOVE)
	board._tap(board.wait_pos(0, 2))
	assert_array(moved).is_equal([2])
	assert_object(board._anim_points[0]).is_equal(board.to_grid(board.wait_pos(0, 2)))
	board.skip()
	assert_int(board.state.tokens[0][2]).is_equal(0)


func test_a_token_hops_and_circles_round_again_without_a_capture() -> void:
	board.set_state(_pos([[22]], 0))
	board.roll_die(4)
	board.skip()
	board._tap(board.token_pos(0, 0, 22))
	var cells := []
	for g: Vector2 in board._anim_points.slice(1):
		cells.append(g)
	assert_array(cells).is_equal([board.token_grid(0, 0, 23), board.token_grid(0, 0, 0), board.token_grid(0, 0, 1), board.token_grid(0, 0, 2)])
	board.skip()
	assert_int(board.state.tokens[0][0]).is_equal(2)


func test_tapping_where_a_token_would_land_moves_it() -> void:
	board.set_state(_pos([[3, 12]], 0))
	board.roll_die(2)
	board.skip()
	board._tap(board.token_pos(0, 1, 14))
	assert_array(moved).is_equal([1])


func test_a_capture_slides_the_rival_back_to_its_pad() -> void:
	board.reduce_motion = false
	# Red at 7 throws a 3 onto Green's token at its 16 (Red's 10).
	assert_object(D.cell(1, 16)).is_equal(D.cell(0, 10))
	board.set_state(_pos([[7], [16]], 0))
	board.roll_die(3)
	board.skip()
	board.play_token(0)
	assert_int(board._anim_back.size()).is_equal(1)
	assert_object(board._anim_back[0][3]).is_equal(board.token_grid(1, 0, D.YARD))
	for i in 300:
		await get_tree().process_frame
		if not board.busy:
			break
	assert_array(events).contains(["capture"])
	assert_int(board.state.tokens[1][0]).is_equal(D.YARD)
	assert_bool(board.state.cut[0]).is_true()


func test_tokens_wait_on_their_pads_and_rest_in_the_centre_home() -> void:
	board.set_state(_pos([[48, 48, -1, 5]], 0))
	var drawn := board._placed()
	var home: Vector2 = drawn[[0, 0]][0]
	assert_float(home.distance_to(board.cell_pos(Vector2i(3, 3)))).is_less(board.cell * 0.5)
	assert_object(drawn[[0, 2]][0]).is_equal(board.wait_pos(0, 2))
	var pad := Rect2(board.pad_pos(0) - board.pad_size() * 0.5, board.pad_size())
	assert_bool(pad.has_point(board.wait_pos(0, 3))).is_true()


func test_pads_match_ludo_and_the_preview_is_just_the_board() -> void:
	assert_float(board.pad_size().y).is_equal_approx(1.6 * board.unit(), 0.01)
	var p := DayakattamPreview.create(_pos([[3, -1], [16]], 0), 300)
	add_child(p)
	auto_free(p)
	p.size = Vector2(300, 300)
	await get_tree().process_frame
	assert_bool(p.board.compact).is_true()
	assert_float(p.board.frame.size.y).is_less_equal(300.0)
	assert_bool(p.board._placed().has([0, 1])).is_false()  # No pads: waiting tokens aren't drawn.
