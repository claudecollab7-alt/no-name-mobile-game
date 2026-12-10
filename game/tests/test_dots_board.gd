extends GdUnitTestSuite
## The Dots and Boxes board (BUILD_PLAN.md G12.2, DISCUSSION.md section 39): where the
## dots sit on both sizes, which line a tap means (D111), drawing a line and passing the
## turn, closing a box and going again, saying no to a drawn line, moves from elsewhere,
## skipping a move that still reports its box, lessons limiting the lines, and the end.

const D := preload("res://games/dots/dots_rules.gd")
const Board := preload("res://games/dots/board/dots_board_view.gd")


func _board(size := 3) -> Board:
	var b: Board = Board.new()
	add_child(auto_free(b))
	b.set_state(D.new_game(size))
	b.layout(Vector2(1000, 1300))
	return b


func _settle(b: Board) -> void:
	var guard := 0
	while b.busy and guard < 600:
		b._process(1.0 / 60.0)
		guard += 1


func _sounds(b: Board) -> Array:
	var out: Array = []
	b.played.connect(func(k: String) -> void: out.append(k))
	return out


## Draws every line of `box` but the last (as the other player), returning that last one.
func _three_sides(b: Board, box: int) -> int:
	var four := D.box_lines(b.state.size, box)
	for i in 3:
		b.state.lines[four[i]] = 1
	b.state.moves_played += 3
	return four[3]


func test_the_dots_sit_square_inside_the_board_on_both_sizes() -> void:
	for size in D.SIZES:
		var b := _board(size)
		assert_bool(Rect2(Vector2.ZERO, Vector2(1000, 1300)).encloses(b.frame)).is_true()
		assert_float(b.frame.size.x).is_equal_approx(b.frame.size.y, 0.01)
		var first := b.dot_pos(Vector2i(0, 0))
		var last := b.dot_pos(Vector2i(size, size))
		assert_bool(b.frame.has_point(first) and b.frame.has_point(last)).is_true()
		assert_float(last.x - first.x).is_equal_approx(b.cell * size, 0.01)
		assert_float(b.cell).is_greater(50.0)  # Big enough to tap on a phone-sized area.


func test_a_tap_means_the_nearest_open_line() -> void:
	var b := _board()
	var l := D.across(3, 1, 1)
	assert_int(b.line_at(b.line_mid(l))).is_equal(l)  # On the gap itself.
	var box := b.box_rect(4)  # The middle box: a tap near its left side means that side.
	assert_int(b.line_at(box.position + Vector2(b.cell * 0.15, b.cell * 0.5))).is_equal(D.down(3, 1, 1))
	assert_int(b.line_at(box.position + Vector2(b.cell * 0.5, b.cell * 0.85))).is_equal(D.across(3, 1, 2))
	assert_int(b.line_at(b.frame.position + Vector2(4, 4))).is_equal(-1)  # The frame's corner, out of reach.
	# With the left side drawn, a tap a little inside the box goes to the nearest open side.
	b.state.lines[D.down(3, 1, 1)] = 0
	assert_int(b.line_at(box.position + Vector2(b.cell * 0.3, b.cell * 0.4))).is_equal(D.across(3, 1, 1))
	# Right on the drawn line, it means the drawn line (so the board can say no).
	assert_int(b.line_at(b.line_mid(D.down(3, 1, 1)))).is_equal(D.down(3, 1, 1))


func test_drawing_a_line_passes_the_turn() -> void:
	var b := _board()
	var heard := _sounds(b)
	var sent: Array = []
	var undo: Array = []
	b.human_moved.connect(func(m: int) -> void: sent.append(m))
	b.before_move.connect(func(s) -> void: undo.append(s))
	b._tap(b.line_at(b.line_mid(5)))
	assert_bool(b.busy).is_true()
	assert_int(b.state.lines[5]).is_equal(0)
	assert_int(b.state.turn).is_equal(1)
	assert_array(sent).is_equal([5])
	assert_int(undo.size()).is_equal(1)
	assert_int((undo[0] as D.State).lines[5]).is_equal(-1)  # The position before the line.
	_settle(b)
	assert_bool(b.busy).is_false()
	assert_array(heard).is_equal(["line"])


func test_closing_a_box_fills_it_and_you_go_again() -> void:
	var b := _board()
	var last := _three_sides(b, 4)
	var heard := _sounds(b)
	b._tap(last)
	assert_int(b.state.boxes[4]).is_equal(0)
	assert_int(b.state.turn).is_equal(0)
	assert_array(heard).is_equal(["line"])  # The box lands once the line is drawn.
	_settle(b)
	assert_array(heard).is_equal(["line", "box"])
	assert_array(Array(b.state.score)).is_equal([1, 0])


func test_a_drawn_line_says_no() -> void:
	var b := _board()
	b._tap(0)
	_settle(b)
	var heard := _sounds(b)
	b._tap(0)
	assert_array(heard).is_equal(["nope"])
	assert_bool(b.busy).is_false()
	assert_int(b.state.turn).is_equal(1)  # Nothing changed.


func test_a_tap_outside_or_while_not_your_turn_does_nothing() -> void:
	var b := _board()
	var heard := _sounds(b)
	b._tap(-1)
	assert_array(heard).is_empty()
	b.interactive = false
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = b.line_mid(3)
	b._unhandled_input(ev)
	assert_int(b.state.lines[3]).is_equal(-1)


func test_a_move_from_elsewhere_plays_out_and_a_skip_still_reports_its_box() -> void:
	var b := _board()
	var last := _three_sides(b, 0)
	var heard := _sounds(b)
	var sent: Array = []
	b.human_moved.connect(func(m: int) -> void: sent.append(m))
	b.play_move(last)
	assert_bool(b.busy).is_true()
	b.skip()
	assert_bool(b.busy).is_false()
	assert_array(heard).is_equal(["line", "box"])
	assert_array(sent).is_empty()  # Not the player's own move.
	b.play_move(last)  # Already drawn: ignored.
	assert_bool(b.busy).is_false()


func test_a_lesson_allows_only_its_lines() -> void:
	var b := _board()
	b.only_moves = PackedInt32Array([7])
	var heard := _sounds(b)
	b._tap(2)
	assert_array(heard).is_equal(["nope"])
	assert_int(b.state.lines[2]).is_equal(-1)
	b._tap(7)
	assert_int(b.state.lines[7]).is_equal(0)


func test_the_pointer_shows_an_open_line_in_pencil() -> void:
	var b := _board()
	var ev := InputEventMouseMotion.new()
	ev.position = b.line_mid(D.down(3, 2, 0))
	b._unhandled_input(ev)
	assert_int(b.hover).is_equal(D.down(3, 2, 0))
	b._tap(D.down(3, 2, 0))
	assert_int(b.hover).is_equal(-1)  # Drawn now.
	_settle(b)
	b._unhandled_input(ev)
	assert_int(b.hover).is_equal(-1)  # A drawn line isn't shown in pencil.


func test_the_last_line_ends_the_game() -> void:
	var b := _board()
	b.set_state(D.new_game(1))
	b.layout(Vector2(1000, 1300))
	var heard := _sounds(b)
	for l in 4:
		b._tap(l)
		_settle(b)
	assert_bool(D.is_over(b.state)).is_true()
	assert_str(heard.back()).is_equal("end")
	assert_int(heard.count("box")).is_equal(1)
	var count := heard.size()
	b._tap(0)
	assert_int(heard.size()).is_equal(count)  # Nothing more once it's over.
