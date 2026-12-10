extends GdUnitTestSuite
## The Dots and Boxes computer (BUILD_PLAN.md G12.3, DISCUSSION.md section 39): legal
## lines at every level, taking boxes on offer, Medium's safe lines, Hard keeping control
## with a double-deal, taking the last chain whole, opening the cheapest chain, giving back a
## ring of four, the values of chains and loops, and Hard beating Medium within its time.

const D := preload("res://games/dots/dots_rules.gd")


## Every line across drawn: each row of boxes is a chain from one edge to the other.
func _corridors(size: int) -> D.State:
	var s := D.new_game(size)
	for l in D.across_count(size):
		s.lines[l] = 0
	s.moves_played = D.across_count(size)
	return s


func _draw(s: D.State, line: int) -> void:
	s.lines[line] = 0
	s.moves_played += 1


func test_every_level_draws_a_legal_line_on_both_sizes() -> void:
	var ai := DotsOpponent.new(3)
	for size in D.SIZES:
		for level in ["easy", "medium", "hard"]:
			var s := D.new_game(size)
			var rng := RandomNumberGenerator.new()
			rng.seed = 8
			for i in D.line_count(size) / 2:
				var moves := D.legal_moves(s)
				D.play(s, moves[rng.randi_range(0, moves.size() - 1)])
			var l := ai.choose_move(s, level)
			assert_bool(D.is_legal(s, l)).is_true()
	var over := D.new_game(1)
	for l in 4:
		D.play(over, l)
	assert_int(ai.choose_move(over, "hard")).is_equal(-1)


func test_every_level_takes_a_box_on_offer() -> void:
	var ai := DotsOpponent.new(5)
	var four := D.box_lines(3, 0)  # The corner box, three sides drawn; nothing else.
	for level in ["easy", "medium", "hard"]:
		for i in 5:
			var s := D.new_game(3)
			for k in 3:
				_draw(s, four[k])
			assert_int(ai.choose_move(s, level)).is_equal(four[3])


func test_medium_never_gives_a_box_while_a_safe_line_is_left() -> void:
	var ai := DotsOpponent.new(9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var checked := 0
	for size in D.SIZES:
		for g in 6:
			var s := D.new_game(size)
			while not D.is_over(s):
				var moves := D.legal_moves(s)
				if s.turn == 1:
					D.play(s, moves[rng.randi_range(0, moves.size() - 1)])
					continue
				var takes := Array(moves).filter(func(l: int) -> bool: return D.closes(s, l) > 0)
				var safe := Array(moves).filter(func(l: int) -> bool: return D.gives(s, l) == 0 and D.closes(s, l) == 0)
				var l := ai.choose_move(s, "medium")
				if not takes.is_empty():
					assert_bool(takes.has(l)).is_true()  # A box on offer is always taken.
				elif not safe.is_empty():
					assert_bool(safe.has(l)).is_true()
					checked += 1
				D.play(s, l)
	assert_int(checked).is_greater(100)


func test_hard_gives_back_the_last_two_boxes_to_keep_control() -> void:
	# Five rows of five, each a chain; the other player has opened the top one. Taking
	# it all would leave Hard to open the next chain, so it takes three and gives two.
	for seed_n in [1, 2, 3]:
		var ai := DotsOpponent.new(seed_n)
		var s := _corridors(5)
		_draw(s, D.down(5, 0, 0))
		s.turn = 1
		var last := -1
		var guard := 0
		while s.turn == 1 and guard < 10:
			last = ai.choose_move(s, "hard")
			D.play(s, last)
			guard += 1
		assert_int(s.score[1]).is_equal(3)
		assert_int(last).is_equal(D.down(5, 5, 0))  # The far end, leaving two boxes as a pair.
		assert_int(s.boxes[3]).is_equal(-1)
		assert_int(s.boxes[4]).is_equal(-1)
		assert_int(D.closes(s, D.down(5, 4, 0))).is_equal(2)  # One line takes both.


func test_hard_takes_the_last_chain_whole() -> void:
	var ai := DotsOpponent.new(4)
	var s := _corridors(3)
	for r in [1, 2]:  # The bottom two rows are already taken.
		for c in 4:
			_draw(s, D.down(3, c, r))
		for c in 3:
			s.boxes[r * 3 + c] = r - 1
	s.score = PackedInt32Array([3, 3])
	_draw(s, D.down(3, 0, 0))  # The top row opened at its left end.
	s.turn = 1
	while not D.is_over(s):
		D.play(s, ai.choose_move(s, "hard"))
	assert_array(Array(s.score)).is_equal([3, 6])


## On 5 x 5: a ring of four boxes in the top left corner (0, 1, 5, 6), the rest of the
## top two rows taken, and the bottom three rows each a chain of five.
func _ring_and_three_fives() -> D.State:
	var s := D.new_game(5)
	for l in D.line_count(5):
		var ring_inside := l in [D.down(5, 1, 0), D.down(5, 1, 1), D.across(5, 0, 1), D.across(5, 1, 1)]
		var low_down := not D.is_across(5, l) and D.line_dots(5, l)[0].y >= 2
		if not ring_inside and not low_down:
			_draw(s, l)
	for b in [2, 3, 4, 7, 8, 9]:
		s.boxes[b] = b % 2
	s.score = PackedInt32Array([3, 3])
	return s


func test_hard_gives_back_a_ring_of_four_to_keep_control() -> void:
	# The other player opens the ring. Taking all four would leave Hard to open one of the
	# three chains of five (4 - 7 = -3); giving the four back makes them open it (+3).
	for exact in [22, 0]:
		var ai := DotsOpponent.new(6)
		ai.tuning = {"exact": exact}
		var s := _ring_and_three_fives()
		_draw(s, D.down(5, 1, 0))
		s.turn = 1
		var l := ai.choose_move(s, "hard")
		assert_int(l).is_equal(D.down(5, 1, 1))  # Across the middle: two pairs to give.
		D.play(s, l)
		assert_int(s.score[1]).is_equal(3)
		assert_int(s.turn).is_equal(0)


## Rows 0 and 1 are chains of three; in row 2 the right box is taken and boxes 6 and 7
## make a chain of two, whose middle line is down(1, 2).
func _two_and_two_threes() -> D.State:
	var s := D.new_game(3)
	for l in D.across(3, 0, 3):  # Every line across in rows 0 to 2.
		_draw(s, l)
	for l in [D.across(3, 2, 3), D.down(3, 2, 2), D.down(3, 3, 2), D.down(3, 0, 2)]:
		_draw(s, l)
	s.boxes[8] = 1
	s.score = PackedInt32Array([0, 1])
	return s


func test_hard_opens_the_cheapest_chain_and_splits_a_chain_of_two() -> void:
	var middle := D.down(3, 1, 2)
	var two := [middle, D.across(3, 0, 3), D.across(3, 1, 3)]
	for seed_n in [1, 2, 3, 4]:
		var ai := DotsOpponent.new(seed_n)
		var s := _two_and_two_threes()
		assert_bool(two.has(ai.choose_move(s, "hard"))).is_true()  # Never a chain of three.
		ai.tuning = {"exact": 0}  # Without the full search: by the chains alone.
		assert_int(ai.choose_move(s, "hard")).is_equal(middle)


func test_chains_and_loops_are_worth_what_the_theory_says() -> void:
	var ai := DotsOpponent.new(1)
	assert_int(ai._v([])).is_equal(0)
	assert_int(ai._v([1])).is_equal(-1)
	assert_int(ai._v([3])).is_equal(-3)
	assert_int(ai._v([3, 3])).is_equal(-2)
	assert_int(ai._v([3, 3, 3])).is_equal(-1)
	assert_int(ai._v([5, 5, 5, 5])).is_equal(-8)  # Whoever must open loses by eight.
	assert_int(ai._v([-4])).is_equal(-4)  # A loop of four.
	assert_int(ai._v([-4, 3])).is_equal(-1)  # Open the loop first.
	assert_int(ai._v([2, 3, 3])).is_equal(0)


func test_hard_beats_medium_within_its_time() -> void:
	var hard := DotsOpponent.new(11)
	var medium := DotsOpponent.new(12)
	var wins := 0
	var worst := 0
	var games := 0
	for size in [5, 5, 5, 5, 3, 3]:
		var s := D.new_game(size)
		var hard_seat := games % 2
		while not D.is_over(s):
			if s.turn == hard_seat:
				var t := Time.get_ticks_msec()
				D.play(s, hard.choose_move(s, "hard", 700))
				worst = maxi(worst, Time.get_ticks_msec() - t)
			else:
				D.play(s, medium.choose_move(s, "medium"))
		if s.score[hard_seat] > s.score[1 - hard_seat]:
			wins += 1
		games += 1
	assert_int(wins).is_greater_equal(5)  # 39-1 and 40-0 over 40 games in the ladder.
	assert_int(worst).is_less(1500)
