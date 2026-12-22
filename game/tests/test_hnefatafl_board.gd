extends GdUnitTestSuite
## The Hnefatafl board view (BUILD_PLAN.md G14.2): both sizes fit and map taps to squares,
## a tap near a dot counts, picking a piece and its squares (only the king's include the
## corners), putting it back, moves that aren't allowed, the move and its captures playing
## out, skipping, how the end is marked, lessons limiting the moves, and the preview.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const Board := preload("res://games/hnefatafl/board/hnefatafl_board_view.gd")

var board: Board
var events: Array = []
var moved: Array = []


func before_test() -> void:
	events = []
	moved = []
	board = auto_free(Board.new())
	add_child(board)
	board.layout(Vector2(1000, 1300))
	board.new_game(11)
	board.played.connect(func(kind: String) -> void: events.append(kind))
	board.human_moved.connect(func(m: int) -> void: moved.append(m))


func _settle() -> void:
	for i in 200:
		if not board.busy:
			return
		await get_tree().process_frame


func _c(name: String) -> int:
	return Grid.cell(board.size, "abcdefghijk".find(name[0]), int(name.substr(1)) - 1)


func _m(from: String, to: String) -> int:
	return H.encode(board.size, _c(from), _c(to))


## An empty board of `size` with pieces put on it: "x a4", "k d1" and so on.
func _place(size: int, pieces: Array, turn := H.ATTACKERS) -> H.State:
	var s := H.new_game(size)
	s.board.fill(H.EMPTY)
	for p: String in pieces:
		s.board[Grid.cell(size, "abcdefghijk".find(p[2]), int(p.substr(3)) - 1)] = {"x": H.ATTACKER, "o": H.DEFENDER, "k": H.KING}[p[0]]
	s.turn = turn
	s.history = PackedStringArray([H.key(s)])
	return s


func _sorted(cells: PackedInt32Array) -> Array:
	var out := Array(cells)
	out.sort()
	return out


func test_both_boards_fit_and_every_square_maps_back() -> void:
	for size: int in H.SIZES:
		board.new_game(size)
		assert_int(board.size).is_equal(size)
		assert_bool(Rect2(Vector2.ZERO, Vector2(1000, 1300)).encloses(board.frame)).is_true()
		for c in size * size:
			assert_int(board.square_at(board.square_pos(c))).is_equal(c)
		assert_float(board.square_pos(_c("a1")).y).is_greater(board.square_pos(_c("a2")).y)  # Row 1 at the bottom.
		assert_int(board.square_at(board.frame.position + Vector2(3, 3))).is_equal(-1)  # The border.
	# The big board's squares are smaller, but not too small for a finger on a phone.
	board.new_game(11)
	var big := board.cell
	board.new_game(7)
	assert_float(board.cell).is_greater(big * 1.4)
	board.layout(Vector2(540, 600))
	board.new_game(11)
	assert_float(board.cell).is_greater(42.0)


func test_picking_a_piece_shows_its_squares_and_a_tap_there_moves_it() -> void:
	assert_int(board.movable().size()).is_equal(20)  # The attackers move first; the four hemmed in on the edges can't.
	board._tap(_c("f10"))
	assert_int(board.picked()).is_equal(_c("f10"))
	assert_array(_sorted(board.targets())).is_equal(_sorted(PackedInt32Array([
		_c("a10"), _c("b10"), _c("c10"), _c("d10"), _c("e10"), _c("g10"), _c("h10"), _c("i10"), _c("j10"), _c("k10"),
		_c("f9")])))
	board._tap(_c("c10"))
	assert_array(moved).is_equal([_m("f10", "c10")])
	assert_bool(board.busy).is_true()
	assert_int(board.state.turn).is_equal(H.KINGS_SIDE)
	await _settle()
	assert_bool(board.busy).is_false()
	assert_array(events).is_equal(["pick", "move"])
	assert_int(board.picked()).is_equal(-1)


func test_only_the_king_has_the_corners_and_the_throne_among_his_squares() -> void:
	board.set_state(_place(7, ["k a3", "o b1", "x f5", "o c4"], H.KINGS_SIDE))
	board._tap(_c("b1"))
	assert_bool(board.targets().has(_c("a1"))).is_false()
	board._tap(_c("a3"))  # Another of your pieces: that one is picked instead.
	assert_int(board.picked()).is_equal(_c("a3"))
	assert_bool(board.targets().has(_c("a1"))).is_true()
	assert_bool(board.targets().has(_c("a7"))).is_true()
	board.set_state(_place(7, ["k d2", "x f5", "o a2"], H.KINGS_SIDE))
	board._tap(_c("d2"))
	assert_bool(board.targets().has(_c("d4"))).is_true()


func test_a_tap_near_a_dot_counts() -> void:
	board._tap(_c("f10"))
	var dot := board.square_pos(_c("i10"))
	# Just over the line into the empty square above: still i10.
	var near := dot + Vector2(0, -board.cell * 0.6)
	assert_int(board.square_at(near)).is_equal(_c("i11"))
	assert_int(board.square_for_tap(near)).is_equal(_c("i10"))
	# Too far away: the square itself, which isn't a dot.
	var far := dot + Vector2(0, -board.cell * 1.4)
	assert_int(board.square_for_tap(far)).is_equal(board.square_at(far))
	# A tap on another of your pieces picks that piece, even beside a dot.
	assert_int(board.square_for_tap(board.square_pos(_c("e11")))).is_equal(_c("e11"))
	# With nothing picked, a tap near a movable piece picks it.
	board._tap(_c("f10"))
	var by := board.square_pos(_c("a5")) + Vector2(board.cell * 0.6, 0)
	assert_int(board.square_at(by)).is_equal(_c("b5"))
	assert_int(board.square_for_tap(by)).is_equal(_c("a5"))


func test_put_back_wrong_squares_and_the_other_sides_pieces_are_refused() -> void:
	board._tap(_c("f6"))  # The king: not his turn.
	assert_array(events).is_equal(["nope"])
	board._tap(_c("e6"))  # A defender, not his turn either.
	board._tap(_c("f1"))  # Can't move: hemmed in.
	assert_int(events.count("nope")).is_equal(3)
	board._tap(_c("a4"))
	board._tap(_c("c6"))  # Not one of its squares.
	assert_int(board.picked()).is_equal(_c("a4"))
	assert_array(moved).is_empty()
	board._tap(_c("a4"))  # Put it back.
	assert_int(board.picked()).is_equal(-1)
	assert_bool(board.targets().is_empty()).is_true()
	# Not while it isn't interactive (the computer's turn), and not once the game is over.
	board.interactive = false
	board._unhandled_input(_click(board.square_pos(_c("a4"))))
	assert_int(board.picked()).is_equal(-1)


func _click(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	e.global_position = at
	return e


func test_a_real_tap_reaches_the_board() -> void:
	board._unhandled_input(_click(board.square_pos(_c("f10"))))
	assert_int(board.picked()).is_equal(_c("f10"))
	board._unhandled_input(_click(board.square_pos(_c("j10")) + Vector2(0, board.cell * 0.55)))  # Near the dot.
	assert_array(moved).is_equal([_m("f10", "j10")])


func test_captures_lift_away_once_the_piece_arrives() -> void:
	board.set_state(_place(7, ["x c3", "o d3", "o e4", "x e5", "x f3", "k a6"]))
	board._tap(_c("f3"))
	board._tap(_c("e3"))
	assert_array(events).is_equal(["pick", "move"])  # Not taken yet: the piece is still sliding.
	assert_int(board._anim_taken.size()).is_equal(2)
	assert_int(H.count(board.state, H.DEFENDER)).is_equal(0)  # The rules have already taken them.
	await _settle()
	assert_array(events).is_equal(["pick", "move", "capture"])
	assert_bool(board.busy).is_false()


func test_a_tap_while_a_move_plays_skips_to_its_end() -> void:
	board.set_state(_place(7, ["x c3", "o d3", "x f3", "k a6"]))
	board.play_move(_m("f3", "e3"))
	assert_bool(board.busy).is_true()
	board._tap(_c("a6"))
	assert_bool(board.busy).is_false()
	assert_array(events).is_equal(["move", "capture"])  # The capture is still told.
	assert_int(board.state.moves_played).is_equal(1)
	# A move that isn't legal is ignored.
	board.play_move(_m("a6", "b7"))
	assert_int(board.state.moves_played).is_equal(1)


func test_the_end_is_marked_by_how_it_ended() -> void:
	# The king reaches a corner: his square.
	board.set_state(_place(7, ["k a3", "x f5", "x f6"], H.KINGS_SIDE))
	board.play_move(_m("a3", "a1"))
	assert_bool(board.end_squares().is_empty()).is_false()  # Over in the rules at once...
	await _settle()
	assert_bool(events.has("end")).is_true()
	assert_array(Array(board.end_squares())).is_equal([_c("a1")])
	assert_bool(board.movable().is_empty()).is_true()
	board._tap(_c("a1"))
	assert_int(board.picked()).is_equal(-1)
	# The king taken on 11 x 11: him and the attackers round him.
	board.set_state(_place(11, ["k d4", "x c4", "x e4", "x d5", "x h3", "o j9"]))
	board.play_move(_m("h3", "d3"))
	await _settle()
	assert_str(board.state.reason).is_equal(H.KING_TAKEN)
	assert_array(_sorted(board.end_squares())).is_equal(_sorted(PackedInt32Array([_c("d4"), _c("c4"), _c("e4"), _c("d5"), _c("d3")])))
	# A fort: the king's square and his room inside it.
	var s := _place(11, ["o e3", "o e2", "o g2", "o e1", "k f1", "o g1", "x a9", "o f8"], H.KINGS_SIDE)
	board.set_state(s)
	board.play_move(_m("f8", "f3"))
	await _settle()
	assert_str(board.state.reason).is_equal(H.FORT)
	assert_array(_sorted(board.end_squares())).is_equal(_sorted(PackedInt32Array([_c("f1"), _c("f2")])))
	# A game shown already over (the result screen, a restored game) is marked too.
	var done := board.state
	board.set_state(H.new_game(7))
	assert_bool(board.end_squares().is_empty()).is_true()
	board.set_state(done)
	assert_int(board.end_squares().size()).is_equal(2)


func test_a_lesson_can_allow_only_some_moves_and_ring_squares() -> void:
	board.only_moves = PackedInt32Array([_m("f10", "f9")])
	assert_array(Array(board.movable())).is_equal([_c("f10")])
	board._tap(_c("f10"))
	assert_array(Array(board.targets())).is_equal([_c("f9")])
	board.focus_points = PackedInt32Array([_c("f9")])
	board._tap(_c("f9"))
	assert_array(moved).is_equal([_m("f10", "f9")])


func test_the_preview_shows_either_board_without_taking_taps() -> void:
	for size: int in H.SIZES:
		var p: HnefataflPreview = auto_free(HnefataflPreview.create(H.new_game(size), 300.0, true))
		add_child(p)
		p.size = Vector2(500, 300)
		await get_tree().process_frame
		assert_bool(p.board.interactive).is_false()
		assert_int(p.board.size).is_equal(size)
		assert_bool(Rect2(Vector2.ZERO, p.size).encloses(p.board.frame)).is_true()
