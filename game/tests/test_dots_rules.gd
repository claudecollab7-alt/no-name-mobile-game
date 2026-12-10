extends GdUnitTestSuite
## Dots and Boxes rules (BUILD_PLAN.md G12.1, DISCUSSION.md section 39): both board sizes,
## how lines and boxes are numbered, one line a move, closing a box (or two) and going
## again, the end and the winner, saving, and random games that always end right.

const D := preload("res://games/dots/dots_rules.gd")


## A 3 × 3 game with `lines` drawn (by player 1, so nothing claimed yet), player 0 to move.
func _with(lines: Array, size := 3) -> D.State:
	var s := D.new_game(size)
	for l: int in lines:
		s.lines[l] = 1
	s.moves_played = lines.size()
	return s


func test_a_new_game_has_every_line_open_and_player_0_to_move() -> void:
	for t in [[3, 24, 9], [5, 60, 25]]:
		var s := D.new_game(t[0])
		assert_int(s.lines.size()).is_equal(t[1])
		assert_int(s.boxes.size()).is_equal(t[2])
		assert_int(D.legal_moves(s).size()).is_equal(t[1])
		assert_int(s.turn).is_equal(0)
		assert_array(Array(s.score)).is_equal([0, 0])
		assert_bool(D.is_over(s)).is_false()


func test_lines_and_boxes_are_numbered_as_the_picture_shows() -> void:
	# The 2 × 2 picture in the rules file.
	assert_array(D.line_dots(2, 0)).is_equal([Vector2i(0, 0), Vector2i(1, 0)])
	assert_array(D.line_dots(2, 5)).is_equal([Vector2i(1, 2), Vector2i(2, 2)])
	assert_array(D.line_dots(2, 7)).is_equal([Vector2i(1, 0), Vector2i(1, 1)])
	assert_array(D.line_dots(2, 11)).is_equal([Vector2i(2, 1), Vector2i(2, 2)])
	assert_array(Array(D.box_lines(2, 0))).is_equal([0, 2, 6, 7])
	assert_array(Array(D.box_lines(2, 3))).is_equal([3, 5, 10, 11])
	assert_array(Array(D.line_boxes(2, 7))).contains_exactly_in_any_order([0, 1])
	assert_array(Array(D.line_boxes(2, 6))).is_equal([0])


func test_every_line_joins_two_dots_next_to_each_other_and_back() -> void:
	for size in D.SIZES:
		var edge := 0
		for l in D.line_count(size):
			var ends := D.line_dots(size, l)
			assert_int(absi(ends[0].x - ends[1].x) + absi(ends[0].y - ends[1].y)).is_equal(1)
			assert_int(D.line_between(size, ends[0], ends[1])).is_equal(l)
			assert_int(D.line_between(size, ends[1], ends[0])).is_equal(l)
			var beside := D.line_boxes(size, l).size()
			assert_bool(beside == 1 or beside == 2).is_true()
			if beside == 1:
				edge += 1
		assert_int(edge).is_equal(4 * size)  # Only the lines round the outside have one box.
		for b in D.box_count(size):
			var four := D.box_lines(size, b)
			assert_int(four.size()).is_equal(4)
			for l in four:
				assert_bool(D.line_boxes(size, l).has(b)).is_true()
	assert_int(D.line_between(3, Vector2i(0, 0), Vector2i(1, 1))).is_equal(-1)  # Corner to corner.
	assert_int(D.line_between(3, Vector2i(3, 0), Vector2i(4, 0))).is_equal(-1)  # Off the board.


func test_a_line_that_closes_nothing_passes_the_turn() -> void:
	var s := D.new_game()
	var closed := D.play(s, 0)
	assert_int(closed.size()).is_equal(0)
	assert_int(s.lines[0]).is_equal(0)
	assert_int(s.turn).is_equal(1)
	assert_bool(D.is_legal(s, 0)).is_false()
	assert_bool(D.legal_moves(s).has(0)).is_false()
	assert_int(D.legal_moves(s).size()).is_equal(23)


func test_closing_a_box_claims_it_and_you_go_again() -> void:
	var four := D.box_lines(3, 0)
	var s := _with([four[0], four[1], four[2]])  # Three sides drawn by the other player.
	assert_int(D.closes(s, four[3])).is_equal(1)
	var closed := D.play(s, four[3])
	assert_array(Array(closed)).is_equal([0])
	assert_int(s.boxes[0]).is_equal(0)  # It goes to whoever drew the fourth side.
	assert_array(Array(s.score)).is_equal([1, 0])
	assert_int(s.turn).is_equal(0)


func test_one_line_can_close_two_boxes() -> void:
	# Boxes 0 and 1 share their middle line; draw everything else round them.
	var middle := D.box_lines(3, 0)[3]
	var others: Array = []
	for b in [0, 1]:
		for l in D.box_lines(3, b):
			if l != middle and not others.has(l):
				others.append(l)
	var s := _with(others)
	s.turn = 1
	assert_int(D.closes(s, middle)).is_equal(2)
	assert_array(Array(D.play(s, middle))).contains_exactly_in_any_order([0, 1])
	assert_array(Array(s.score)).is_equal([0, 2])
	assert_int(s.turn).is_equal(1)


func test_closes_and_gives_tell_a_line_apart() -> void:
	var four := D.box_lines(3, 4)  # The middle box.
	var s := _with([four[0], four[1]])
	assert_int(D.closes(s, four[2])).is_equal(0)
	assert_int(D.gives(s, four[2])).is_equal(1)  # Its third side: the next player takes it.
	assert_int(D.gives(s, D.across(3, 0, 0))).is_equal(0)  # A safe line far away.
	D.play(s, four[2])
	assert_int(D.closes(s, four[3])).is_equal(1)


func test_the_game_ends_when_every_line_is_drawn_and_most_boxes_wins() -> void:
	var s := D.new_game(1)  # One box, four lines.
	for l in 3:
		D.play(s, l)
	assert_bool(D.is_over(s)).is_false()
	assert_int(s.turn).is_equal(1)  # Lines 0, 1, 2 by players 0, 1, 0.
	D.play(s, 3)
	assert_bool(D.is_over(s)).is_true()
	assert_int(D.result(s)).is_equal(D.WIN_1)
	assert_int(D.legal_moves(s).size()).is_equal(0)
	assert_bool(D.is_legal(s, 3)).is_false()


func test_an_even_board_can_be_drawn() -> void:
	var s := D.new_game(2)
	s.score = PackedInt32Array([2, 1])
	for l in 11:
		s.lines[l] = 0
	s.boxes = PackedInt32Array([0, 0, 1, -1])
	s.moves_played = 11
	s.turn = 1
	D.play(s, 11)  # The last box goes to player 1: 2–2.
	assert_int(D.result(s)).is_equal(D.DRAW)


func test_a_game_saves_and_loads() -> void:
	var s := D.new_game(5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 37:
		var moves := D.legal_moves(s)
		D.play(s, moves[rng.randi_range(0, moves.size() - 1)])
	var back := D.from_dict(JSON.parse_string(JSON.stringify(D.to_dict(s))))
	assert_int(back.size).is_equal(5)
	assert_array(Array(back.lines)).is_equal(Array(s.lines))
	assert_array(Array(back.boxes)).is_equal(Array(s.boxes))
	assert_array(Array(back.score)).is_equal(Array(s.score))
	assert_int(back.turn).is_equal(s.turn)
	assert_int(back.moves_played).is_equal(37)
	assert_int(back.last_move).is_equal(s.last_move)
	assert_str(D.key(back)).is_equal(D.key(s))


func test_random_games_always_end_with_every_box_claimed_and_no_draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for size in D.SIZES:
		for g in 40:
			var s := D.new_game(size)
			var last_closed := 0
			while not D.is_over(s):
				var moves := D.legal_moves(s)
				var mover := s.turn
				var had := s.score[mover]
				var closed := D.play(s, moves[rng.randi_range(0, moves.size() - 1)])
				assert_int(s.score[mover] - had).is_equal(closed.size())
				assert_int(s.turn).is_equal(mover if closed.size() > 0 else 1 - mover)
				last_closed = closed.size()
			assert_int(s.moves_played).is_equal(D.line_count(size))
			assert_int(s.score[0] + s.score[1]).is_equal(D.box_count(size))
			assert_int(D.boxes_left(s)).is_equal(0)
			assert_int(last_closed).is_greater(0)  # The last line always closes a box.
			assert_int(D.result(s)).is_not_equal(D.DRAW)
			assert_int(D.result(s)).is_equal(D.WIN_0 if s.score[0] > s.score[1] else D.WIN_1)
