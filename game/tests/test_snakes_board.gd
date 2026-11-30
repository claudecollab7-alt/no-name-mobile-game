extends GdUnitTestSuite
## Snakes and Ladders board (BUILD_PLAN.md G8.2): squares winding from the bottom left on
## both boards, the die as the only thing to tap, a roll playing the whole move (hops, a
## climb, a slide, a bounce), Paramapadham's wait for a 1, the finish, skipping, tokens
## waiting on their pads, pads the same size as Ludo's, and the preview.

const S := preload("res://games/snakes/snakes_rules.gd")
const Board := preload("res://games/snakes/board/snakes_board_view.gd")
const LudoBoard := preload("res://games/ludo/board/ludo_board_view.gd")

var board: Board
var events: Array = []
var results: Array = []
var asked := 0


func before_test() -> void:
	events = []
	results = []
	asked = 0
	board = auto_free(Board.new())
	add_child(board)
	board.new_game(S.CLASSIC, [true, true, false, false], 0)
	board.layout(Vector2(1000, 1400))
	board.played.connect(func(kind: String) -> void: events.append(kind))
	board.rolled.connect(func(r: Dictionary) -> void: results.append(r))
	board.roll_tapped.connect(func() -> void: asked += 1)


func _at(b: String, pos: Array, turn := 0, seats := [true, true, false, false]) -> S.State:
	var s := S.new_game(b, seats, turn)
	for c in S.COLOURS:
		s.pos[c] = pos[c] if c < pos.size() else 0
	return s


func test_squares_wind_up_from_the_bottom_left_on_both_boards() -> void:
	var r := board.inner()
	assert_bool(r.has_point(board.square_pos(1))).is_true()
	assert_float(board.square_pos(1).x).is_less(board.square_pos(10).x)  # Left to right...
	assert_float(board.square_pos(11).x).is_equal_approx(board.square_pos(10).x, 0.01)  # ...then up...
	assert_float(board.square_pos(11).y).is_less(board.square_pos(10).y)
	assert_float(board.square_pos(20).x).is_equal_approx(board.square_pos(1).x, 0.01)  # ...and back.
	assert_float(board.square_pos(100).y).is_less(board.square_pos(91).y + 0.01)
	assert_bool(board.frame.size.x <= 1000.0 and board.frame.position.y > 0.0).is_true()
	board.set_state(_at(S.PARAMAPADHAM, []))
	board.layout(Vector2(1000, 1400))
	assert_float(board.square_pos(132).x).is_greater(board.square_pos(121).x)  # Top right.
	assert_float(board.square_pos(1).y - board.square_pos(132).y).is_equal_approx(board.cell * 10.0, 0.5)


func test_the_die_is_the_only_thing_to_tap() -> void:
	board._tap(board.die_pos(0))
	assert_int(asked).is_equal(1)
	board._tap(board.square_pos(50))
	assert_array(events).contains(["nope"])
	assert_int(asked).is_equal(1)
	board._tap(board.pad_pos(0))  # Anywhere on the pad works too.
	assert_int(asked).is_equal(2)


func test_a_roll_plays_the_whole_move_hop_by_hop() -> void:
	board.set_state(_at(S.CLASSIC, [10, 0]))
	board.roll_die(4)
	assert_bool(board.busy).is_true()
	board._settle_roll()
	assert_int(board._anim_ends.size()).is_equal(4)  # 11, 12, 13, 14.
	board.skip()
	assert_bool(board.busy).is_false()
	assert_int(board.state.pos[0]).is_equal(14)
	assert_int(results.size()).is_equal(1)
	assert_int(int(results[0]["to"])).is_equal(14)
	assert_int(board.state.turn).is_equal(1)


func test_a_ladder_climbs_and_a_snake_slides_down_its_body() -> void:
	board.set_state(_at(S.CLASSIC, [1, 13]))
	board.reduce_motion = false
	board.roll_die(2)  # 3: up the ladder to 22.
	board._settle_roll()
	assert_int(board._anim_jump_at).is_equal(2)
	assert_object(board._anim_points[-1]).is_equal(board.grid_point(22))
	for i in 200:
		await get_tree().process_frame
		if not board.busy:
			break
	assert_array(events).contains(["ladder"])
	assert_int(board.state.pos[0]).is_equal(22)
	events.clear()
	board.roll_die(4)  # Green 13 + 4 = 17: the snake down to 6, following its curve.
	board._settle_roll()
	assert_int(board._anim_points.size() - 1 - board._anim_jump_at).is_equal(board.snake_points(17, 6).size() - 1)
	for i in 200:
		await get_tree().process_frame
		if not board.busy:
			break
	assert_array(events).contains(["snake"])
	assert_int(board.state.pos[1]).is_equal(6)


func test_a_bounce_goes_to_the_end_and_back() -> void:
	board.set_state(_at(S.CLASSIC, [97, 10]))
	board.roll_die(5)  # 98, 99, 100, then back to 99 and 98: the snake to 79.
	board._settle_roll()
	var hops: Array = board._anim_points.slice(1, 6)
	assert_array(hops).is_equal([board.grid_point(98), board.grid_point(99), board.grid_point(100), board.grid_point(99), board.grid_point(98)])
	board.skip()
	assert_int(board.state.pos[0]).is_equal(79)
	assert_bool(results[0]["bounced"]).is_true()


func test_paramapadham_waits_on_the_pad_for_a_one() -> void:
	board.set_state(_at(S.PARAMAPADHAM, []))
	assert_object(board.token_pos(0, 0)).is_equal(board.wait_pos(0))
	board.roll_die(3)
	board.skip()
	assert_array(events).contains(["wait"])
	assert_str(results[0]["result"]).is_equal("wait")
	assert_int(board.state.pos[0]).is_equal(0)
	assert_int(board.state.turn).is_equal(1)
	board.roll_die(1)  # Green enters on square 1, from its pad.
	board._settle_roll()
	assert_object(board._anim_points[0]).is_equal(board.to_grid(board.wait_pos(1)))
	board.skip()
	assert_int(board.state.pos[1]).is_equal(1)


func test_finishing_shows_and_ends_the_game() -> void:
	board.set_state(_at(S.CLASSIC, [97, 10]))
	board.roll_die(3)
	board.skip()
	assert_array(events).contains(["finish", "end"])
	assert_bool(S.is_over(board.state)).is_true()
	assert_bool(board._pulsing()).is_false()


func test_pads_and_die_match_ludo_at_the_same_width() -> void:
	var ludo: LudoBoard = auto_free(LudoBoard.new())
	add_child(ludo)
	ludo.new_game()
	ludo.layout(Vector2(1000, 1400))
	ludo.names = ["You", "", "", ""]
	board.names = ["You", "", "", ""]
	assert_float(board.pad_size().y).is_equal_approx(1.6 * board.unit(), 0.01)
	assert_float(board.unit()).is_equal_approx(ludo.cell * board.frame.size.x / ludo.frame.size.x, 0.5)


func test_the_preview_is_just_the_board() -> void:
	var p := SnakesPreview.create(_at(S.PARAMAPADHAM, [12, 60]), 300)
	add_child(p)
	auto_free(p)
	p.size = Vector2(300, 300)
	await get_tree().process_frame
	assert_bool(p.board.compact).is_true()
	assert_bool(p.board.interactive).is_false()
	assert_float(p.board.frame.size.y).is_less_equal(300.0)
	var body := p.board.snake_points(131, 108)
	assert_object(body[0]).is_equal(p.board.grid_point(131))
	assert_object(body[-1]).is_equal(p.board.grid_point(108))
