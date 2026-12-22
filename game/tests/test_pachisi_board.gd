extends GdUnitTestSuite
## Pachisi board (BUILD_PLAN.md G15.2): the cross turning so any colour's arm is at the
## bottom, shells that show every throw, tapping the pad to throw, the first throw bringing
## a piece out of the Charkoni, a lost throw and a grace, a long throw's hops kept short, a
## grace taking a piece home onto its pad, a capture sliding a pile back to the Charkoni,
## passing, tapping a landing dot, where waiting and home pieces sit, the pads in the
## corners, and the preview.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Board := preload("res://games/pachisi/board/pachisi_board_view.gd")

var board: Board
var events: Array = []
var moved: Array = []
var results: Array = []
var asked := 0
var passed := 0


func before_test() -> void:
	events = []
	moved = []
	results = []
	asked = 0
	passed = 0
	board = auto_free(Board.new())
	add_child(board)
	board.layout(Vector2(1000, 1400))
	board.new_game(true, [true, true, true, true], 0)
	board.played.connect(func(kind: String) -> void: events.append(kind))
	board.human_moved.connect(func(t: int) -> void: moved.append(t))
	board.human_passed.connect(func() -> void: passed += 1)
	board.rolled.connect(func(r: String) -> void: results.append(r))
	board.roll_tapped.connect(func() -> void: asked += 1)


## A Partners game with every colour started; missing pieces wait in the Charkoni.
func _pos(tokens: Array, turn := 0) -> P.State:
	var s := P.new_game(true, [true, true, true, true], turn)
	s.started = [true, true, true, true]
	for c in P.COLOURS:
		for t in P.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else P.CHARKONI
	return s


func _throw(value: int) -> void:
	board.roll_die(value)
	board.skip()


func test_the_cross_turns_so_any_colour_starts_at_the_bottom() -> void:
	var mid := board.inner().get_center()
	var start := board.cell_pos(P.cell(0, 0))
	assert_float(start.x).is_equal_approx(mid.x, 1.0)
	assert_float(start.y).is_greater(mid.y + board.cell)  # Just below the Charkoni.
	assert_float(board.cell_pos(P.cell(0, P.TIP)).y).is_greater(mid.y + board.cell * 8.0)
	board.bottom_colour = 2
	assert_float(board.cell_pos(P.cell(2, 0)).y).is_greater(mid.y + board.cell)
	assert_float(board.cell_pos(P.cell(0, 0)).y).is_less(mid.y - board.cell)
	var pad := board.pad_rect(2)  # Your pad in the bottom left corner.
	assert_float(pad.position.y).is_greater(mid.y + board.cell * 1.5)
	assert_float(pad.end.x).is_less(mid.x - board.cell * 1.5)
	for c in P.COLOURS:  # Each waiting row lies on its own arm's side.
		var w := board.grid_pos(board.charkoni_grid(c, 0))
		var arm := board.cell_pos(P.cell(c, 0))
		assert_float(w.distance_to(arm)).is_less(board.cell * 1.5)


func test_the_shells_show_every_throw() -> void:
	for v: int in P.THROWS:
		for pick in 5:
			var shells := Board.shells_for(v, pick)
			var up := 0
			for k in 6:
				up += shells[k]
			assert_int(P.shells_value(up)).is_equal(v)
	assert_bool(Board.shells_for(4, 1) != Board.shells_for(4, 2) or Board.shells_for(4, 1) != Board.shells_for(4, 3)).is_true()


func test_tapping_your_pad_asks_for_a_throw() -> void:
	board._tap(board.die_pos(0))
	board._tap(board.pad_rect(0).position + Vector2(board.cell, board.cell))
	assert_int(asked).is_equal(2)
	board._tap(board.pad_rect(2).get_center())  # Not your pad.
	board._tap(board.cell_pos(Vector2i(9, 9)))
	assert_int(asked).is_equal(2)
	assert_array(events).contains(["nope"])


func test_the_first_throw_brings_a_piece_out_of_the_charkoni() -> void:
	_throw(4)
	assert_array(results).is_equal(["move"])
	board._tap(board.grid_pos(board.charkoni_grid(0, 2)))  # Any waiting piece will do.
	assert_array(moved).is_equal([0])
	assert_object(board._anim_points[0]).is_equal(board.charkoni_grid(0, 0))
	assert_array(board._anim_points.slice(1)).is_equal([board.token_grid(0, 0, 0), board.token_grid(0, 0, 1), board.token_grid(0, 0, 2), board.token_grid(0, 0, 3)])
	board.skip()
	assert_int(board.state.tokens[0][0]).is_equal(3)
	assert_int(board.state.turn).is_equal(3)  # To the right: black.


func test_a_lost_throw_holds_then_passes_and_a_grace_brings_a_piece_out() -> void:
	board.set_state(_pos([], 0))
	_throw(3)
	assert_array(events).contains(["pass"])
	assert_array(results).is_equal(["pass"])
	assert_int(board.state.turn).is_equal(3)
	_throw(25)
	assert_array(results).is_equal(["pass", "move"])
	board.play_token(0)
	board.skip()
	assert_int(board.state.tokens[3][0]).is_equal(0)
	assert_int(board.state.turn).is_equal(3)  # A grace throws again.
	assert_str(board.state.phase).is_equal(P.ROLL)


func test_a_long_throw_hops_every_square_but_not_for_long() -> void:
	board.reduce_motion = false
	board.set_state(_pos([[20]], 0))
	_throw(25)
	board.play_token(0)
	assert_int(board._anim_points.size()).is_equal(26)
	assert_object(board._anim_points[25]).is_equal(board.token_grid(0, 0, 45))
	assert_float(board._anim_len).is_less_equal(Board.MOVE_MOST + 0.01)


func test_a_grace_takes_a_piece_one_short_home_onto_its_pad() -> void:
	board.set_state(_pos([[P.HOME - 1, P.HOME, P.HOME, 30]], 0))
	_throw(10)
	board._tap(board.token_pos(0, 0, P.HOME - 1))
	assert_array(moved).is_equal([0])
	board.skip()
	assert_array(events).contains(["home"])
	assert_int(board.state.tokens[0][0]).is_equal(P.HOME)
	var drawn := board._placed()
	assert_object(drawn[[0, 0]][0]).is_equal(board.home_pos(0, 0))
	assert_bool(board.pad_rect(0).has_point(board.home_pos(0, 3))).is_true()


func test_a_capture_slides_the_whole_pile_back_to_the_charkoni() -> void:
	board.reduce_motion = false
	# Red at 6 throws a 10 onto Yellow's two pieces at its 33 (Red's 16).
	assert_object(P.cell(1, 33)).is_equal(P.cell(0, 16))
	board.set_state(_pos([[6], [33, 33]], 0))
	_throw(10)
	board.play_token(0)
	assert_int(board._anim_back.size()).is_equal(2)
	assert_object(board._anim_back[1][3]).is_equal(board.charkoni_grid(1, 1))
	for i in 300:
		await get_tree().process_frame
		if not board.busy:
			break
	assert_array(events).contains(["capture"])
	assert_int(board.state.tokens[1][0]).is_equal(P.CHARKONI)
	assert_int(board.state.tokens[1][1]).is_equal(P.CHARKONI)
	assert_int(board.state.turn).is_equal(0)  # A capture throws again.


func test_passing_declines_the_throw() -> void:
	board.set_state(_pos([[12]], 0))
	_throw(4)
	board.pass_move()
	assert_int(passed).is_equal(1)
	assert_array(events).contains(["declined"])
	assert_int(board.state.tokens[0][0]).is_equal(12)
	assert_int(board.state.turn).is_equal(3)
	board.set_state(_pos([[], [], [], [12]], 3))
	_throw(6)
	board.pass_move()
	assert_int(board.state.turn).is_equal(3)  # A grace still throws again.
	assert_str(board.state.phase).is_equal(P.ROLL)


func test_tapping_where_a_piece_would_land_moves_it() -> void:
	board.set_state(_pos([[12, 30]], 0))
	_throw(5)
	assert_int(board.token_at(board.token_pos(0, 0, 12))).is_equal(0)
	board._tap(board.token_pos(0, 1, 35))
	assert_array(moved).is_equal([1])


func test_waiting_pieces_sit_in_the_charkoni_and_the_preview_is_just_the_cross() -> void:
	board.set_state(_pos([[-1, -1, 12, P.HOME]], 0))
	var drawn := board._placed()
	var charkoni := Rect2(board.grid_pos(Vector2(8, 8)), Vector2(3, 3) * board.cell)
	for c in P.COLOURS:
		for t in P.TOKENS:
			if board.state.tokens[c][t] == P.CHARKONI:
				assert_bool(charkoni.has_point(drawn[[c, t]][0])).is_true()
	assert_float(drawn[[0, 0]][0].distance_to(drawn[[0, 1]][0])).is_greater(board.cell * 0.35)
	for c in P.COLOURS:  # Pads stay off the cross.
		var pad := board.pad_rect(c)
		assert_bool(board.frame.encloses(pad)).is_true()
		for x in P.SIZE:
			for k in 3:
				assert_bool(pad.has_point(board.cell_pos(Vector2i(x, 8 + k)))).is_false()
				assert_bool(pad.has_point(board.cell_pos(Vector2i(8 + k, x)))).is_false()
	var p := PachisiPreview.create(_pos([[3, P.HOME], [16]], 0), 300)
	add_child(p)
	auto_free(p)
	p.size = Vector2(300, 300)
	await get_tree().process_frame
	assert_bool(p.board.compact).is_true()
	assert_float(p.board.frame.size.y).is_less_equal(300.0)
	assert_bool(p.board._placed().has([0, 1])).is_false()  # No pads: home pieces aren't drawn.
	assert_bool(p.board._placed().has([0, 0])).is_true()
