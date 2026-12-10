extends GdUnitTestSuite
## The Fanorona board (BUILD_PLAN.md G13.2, DISCUSSION.md section 40): upright in a tall
## space and flat in a wide one, picking and stepping by tapping, the capture lifting away,
## choosing the row when a step can take either way, putting a stone back, a chain going
## on and stopping, moves from elsewhere, skipping, lessons limiting the moves, and the end.

const F := preload("res://games/fanorona/fanorona_rules.gd")
const Board := preload("res://games/fanorona/board/fanorona_board_view.gd")


func _board(rows: Array = [], turn := 0, area := Vector2(1000, 1600)) -> Board:
	var b: Board = Board.new()
	add_child(auto_free(b))
	b.layout(area)
	var s := F.new_game()
	if not rows.is_empty():
		for i in 5:
			var line: String = rows[i]
			for c in 9:
				var ch := line[c]
				s.board[F.point(c, 4 - i)] = 0 if ch == "o" else (1 if ch == "x" else -1)
		s.turn = turn
		s.history = PackedStringArray([F.key(s)])
	b.set_state(s)
	return b


func _p(name: String) -> int:
	return F.point("abcdefghi".find(name[0]), int(name[1]) - 1)


func _settle(b: Board) -> void:
	var guard := 0
	while b.busy and guard < 600:
		b._process(1.0 / 60.0)
		guard += 1


func _sounds(b: Board) -> Array:
	var out: Array = []
	b.played.connect(func(k: String) -> void: out.append(k))
	return out


func test_upright_in_a_tall_space_and_flat_in_a_wide_one() -> void:
	var b := _board()
	assert_bool(b.upright).is_true()
	assert_bool(Rect2(Vector2.ZERO, Vector2(1000, 1600)).encloses(b.frame)).is_true()
	assert_float(b.frame.size.y).is_greater(b.frame.size.x)
	for p in F.POINTS_COUNT:
		assert_bool(b.frame.has_point(b.point_pos(p))).is_true()
		assert_int(b.point_at(b.point_pos(p))).is_equal(p)
	# Upright: a to i runs up the board, and light's side (rows 1 and 2) is on the left.
	assert_float(b.point_pos(_p("a1")).y).is_greater(b.point_pos(_p("i1")).y)
	assert_float(b.point_pos(_p("a1")).x).is_less(b.point_pos(_p("a5")).x)
	assert_float(b.point_pos(_p("e2")).distance_to(b.point_pos(_p("e3")))).is_equal_approx(b.cell, 0.01)
	b.bottom = 1  # Dark on the left.
	assert_float(b.point_pos(_p("a5")).x).is_less(b.point_pos(_p("a1")).x)
	# Flat: rows 1 to 5 run up the board, light along the bottom.
	b.bottom = 0
	b.layout(Vector2(1600, 900))
	assert_bool(b.upright).is_false()
	assert_float(b.frame.size.x).is_greater(b.frame.size.y)
	assert_float(b.point_pos(_p("a1")).y).is_greater(b.point_pos(_p("a5")).y)
	assert_float(b.point_pos(_p("a1")).x).is_less(b.point_pos(_p("i1")).x)
	b.shape = "upright"
	b.layout(Vector2(1600, 900))
	assert_bool(b.upright).is_true()


func test_only_stones_that_can_capture_may_move_and_a_step_takes_its_row() -> void:
	var b := _board()
	var sounds := _sounds(b)
	var sent: Array = []
	b.human_moved.connect(func(m: int) -> void: sent.append(m))
	assert_array(Array(b.movable())).contains_exactly_in_any_order([_p("d3"), _p("e2"), _p("d2"), _p("f2")])
	b._tap(_p("a1"))  # Can't capture.
	assert_array(sounds).is_equal(["nope"])
	b._tap(_p("e2"))
	assert_int(b.picked).is_equal(_p("e2"))
	assert_array(Array(b.targets_from(_p("e2")))).is_equal([F.CENTRE])
	b._tap(F.CENTRE)
	assert_bool(b.busy).is_true()
	assert_array(sent).is_equal([F.encode(_p("e2"), 2, F.APPROACH)])
	_settle(b)
	assert_array(sounds).is_equal(["nope", "pick", "move", "capture"])
	assert_int(b.state.board[_p("e4")]).is_equal(-1)
	assert_int(b.state.board[_p("e5")]).is_equal(-1)
	assert_int(b.state.turn).is_equal(1)  # Nothing more to take from e3.


func test_a_step_that_can_take_either_way_waits_for_the_row() -> void:
	var b := _board()
	var sounds := _sounds(b)
	b._tap(_p("d3"))
	b._tap(F.CENTRE)
	assert_bool(b.busy).is_false()
	assert_int(b.pending).is_equal(F.CENTRE)
	assert_str(sounds[-1]).is_equal("choose")
	assert_int(b.state.board[_p("d3")]).is_equal(0)  # Not played yet.
	b._tap(_p("a1"))  # Not in either row.
	assert_str(sounds[-1]).is_equal("nope")
	b._tap(_p("c3"))  # The row behind: withdrawal.
	assert_bool(b.busy).is_true()
	_settle(b)
	assert_int(sounds.count("move")).is_equal(0)  # The stone was already there.
	assert_int(sounds.count("capture")).is_equal(1)
	assert_int(b.state.board[_p("c3")]).is_equal(-1)
	assert_int(b.state.board[_p("f3")]).is_equal(1)  # The other row stays.
	assert_int(b.state.board[F.CENTRE]).is_equal(0)


func test_tapping_the_waiting_stone_puts_it_back() -> void:
	var b := _board()
	b._tap(_p("d3"))
	b._tap(F.CENTRE)
	assert_int(b.pending).is_equal(F.CENTRE)
	b._tap(F.CENTRE)
	assert_int(b.pending).is_equal(-1)
	assert_int(b.state.board[_p("d3")]).is_equal(0)
	assert_int(b.state.moves_played).is_equal(0)
	b._tap(_p("e2"))  # Another stone instead.
	assert_int(b.picked).is_equal(_p("e2"))


func test_a_picked_stone_goes_back_or_gives_way_to_another() -> void:
	var b := _board()
	b._tap(_p("e2"))
	b._tap(_p("e2"))
	assert_int(b.picked).is_equal(-1)
	b._tap(_p("e2"))
	b._tap(_p("f2"))
	assert_int(b.picked).is_equal(_p("f2"))


const CHAIN := [
	".........",
	"...x.....",
	".........",
	".xo..x...",
	".........",
]


func test_a_chain_keeps_the_stone_picked_and_can_go_on() -> void:
	var b := _board(CHAIN)
	var sounds := _sounds(b)
	b._tap(_p("c2"))
	b._tap(_p("d2"))
	_settle(b)
	assert_int(b.state.turn).is_equal(0)
	assert_int(b.active()).is_equal(_p("d2"))
	assert_bool(b.can_stop()).is_true()
	assert_array(Array(b.targets_from(_p("d2")))).is_equal([_p("d3")])
	b._tap(_p("e2"))  # The same way again: not allowed.
	assert_str(sounds[-1]).is_equal("nope")
	b._tap(_p("d3"))
	_settle(b)
	assert_int(b.state.board[_p("d4")]).is_equal(-1)
	assert_int(b.state.turn).is_equal(1)
	assert_bool(b.can_stop()).is_false()
	assert_array(Array(b._trail)).is_equal([_p("c2"), _p("d2"), _p("d3")])


func test_tapping_the_chain_stone_or_stop_ends_the_turn() -> void:
	var b := _board(CHAIN)
	var sounds := _sounds(b)
	b._tap(_p("c2"))
	b._tap(_p("d2"))
	_settle(b)
	b._tap(_p("d2"))
	assert_str(sounds[-1]).is_equal("stop")
	assert_int(b.state.turn).is_equal(1)
	assert_int(b.state.board[_p("d4")]).is_equal(1)
	# The Done button does the same.
	b = _board(CHAIN)
	var sent: Array = []
	b.human_moved.connect(func(m: int) -> void: sent.append(m))
	b._tap(_p("c2"))
	b._tap(_p("d2"))
	_settle(b)
	b.stop()
	assert_int(b.state.turn).is_equal(1)
	assert_int(sent[-1]).is_equal(F.STOP)


func test_moves_from_elsewhere_animate_and_a_skip_still_reports_the_capture() -> void:
	var b := _board()
	b.interactive = false
	var sounds := _sounds(b)
	var changes := [0]
	b.changed.connect(func() -> void: changes[0] += 1)
	b.play_move(F.encode(_p("f2"), 3, F.APPROACH))
	assert_bool(b.busy).is_true()
	b.skip()
	assert_bool(b.busy).is_false()
	assert_array(sounds).is_equal(["move", "capture"])
	assert_int(changes[0]).is_equal(1)
	assert_int(b.state.board[_p("d4")]).is_equal(-1)
	assert_int(b.state.board[_p("c5")]).is_equal(-1)
	b.play_move(F.encode(_p("a1"), 0, F.PLAIN))  # Not legal: ignored.
	assert_bool(b.busy).is_false()


func test_a_lesson_can_limit_the_moves() -> void:
	var b := _board()
	b.only_moves = PackedInt32Array([F.encode(_p("d3"), 0, F.APPROACH)])
	assert_array(Array(b.movable())).is_equal([_p("d3")])
	var sounds := _sounds(b)
	b._tap(_p("e2"))
	assert_array(sounds).is_equal(["nope"])
	b._tap(_p("d3"))
	b._tap(F.CENTRE)  # Only the approach is allowed, so no choice to make.
	assert_bool(b.busy).is_true()
	_settle(b)
	assert_int(b.state.board[_p("f3")]).is_equal(-1)
	assert_int(b.state.board[_p("c3")]).is_equal(1)


func test_taking_the_last_stone_ends_the_game() -> void:
	var b := _board([
		".........",
		".........",
		".........",
		"..o.x....",
		".........",
	])
	var sounds := _sounds(b)
	b._tap(_p("c2"))
	b._tap(_p("d2"))
	_settle(b)
	assert_str(sounds[-1]).is_equal("end")
	assert_int(F.result(b.state)).is_equal(F.WIN_0)
	b._tap(_p("d2"))
	assert_str(sounds[-1]).is_equal("end")  # Nothing more happens.


func test_the_preview_shows_a_position() -> void:
	var p := FanoronaPreview.create(F.new_game(), 200, true)
	add_child(auto_free(p))
	p.size = Vector2(500, 200)
	assert_bool(p.board.upright).is_false()
	assert_bool(p.board.interactive).is_false()
