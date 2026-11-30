extends GdUnitTestSuite
## Dayakattam rules (BUILD_PLAN.md G9.1, DISCUSSION.md section 36, D96–D100): the stick
## dice and their odds, the route over the 7 by 7 board, entering on a 1, circling until a
## capture, capturing, safe squares, throwing again, the exact throw home, places, saving,
## and random games that end.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")


## A game whose tokens are set by hand: tokens[colour] = [positions...].
func _pos(tokens: Array, turn := 0, seats := [true, true, true, true], cut := [false, false, false, false]) -> D.State:
	var s := D.new_game(seats, turn)
	for c in D.COLOURS:
		for t in D.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else D.YARD
	s.cut = cut.duplicate()
	return s


func test_a_new_game_starts_off_the_board_with_the_chosen_seats() -> void:
	var s := D.new_game([true, false, true, false], 2)
	assert_array(D.players(s)).is_equal([0, 2])
	assert_int(s.turn).is_equal(2)
	for c in D.COLOURS:
		assert_array(s.tokens[c]).is_equal([-1, -1, -1, -1])
	assert_array(s.cut).is_equal([false, false, false, false])


func test_two_sticks_throw_one_to_six_or_twelve_with_the_real_odds() -> void:
	assert_int(D.throw_value(0, 0)).is_equal(12)
	assert_int(D.throw_value(0, 1)).is_equal(1)
	assert_int(D.throw_value(3, 3)).is_equal(6)
	var ways := {}
	for a in 4:
		for b in 4:
			var v := D.throw_value(a, b)
			ways[v] = int(ways.get(v, 0)) + 1
	assert_dict(ways).is_equal({1: 2, 2: 3, 3: 4, 4: 3, 5: 2, 6: 1, 12: 1})  # Out of 16.


func test_the_route_winds_from_the_start_round_the_rings_to_the_centre() -> void:
	var seen := {}
	for p in range(0, D.HOME + 1):
		seen[D.cell(0, p)] = true
		if p > 0 and p < D.HOME:
			var a := D.cell(0, p - 1)
			var b := D.cell(0, p)
			assert_int(absi(a.x - b.x) + absi(a.y - b.y)).override_failure_message("step %d" % p).is_equal(1)
	assert_int(seen.size()).is_equal(49)  # Every square of the board, once.
	assert_object(D.cell(0, 0)).is_equal(Vector2i(3, 6))  # Red: the middle of the bottom side.
	assert_object(D.cell(1, 0)).is_equal(Vector2i(0, 3))  # Green: the left side.
	assert_object(D.cell(2, 0)).is_equal(Vector2i(3, 0))  # Yellow: the top.
	assert_object(D.cell(3, 0)).is_equal(Vector2i(6, 3))  # Blue: the right side.
	assert_object(D.cell(0, 1)).is_equal(Vector2i(4, 6))  # Anticlockwise round the outside...
	assert_object(D.cell(0, 24)).is_equal(Vector2i(2, 5))  # ...in from the square before the start...
	assert_object(D.cell(0, 25)).is_equal(Vector2i(1, 5))  # ...then clockwise.
	assert_object(D.cell(2, D.HOME)).is_equal(Vector2i(3, 3))
	for c in D.SAFE:
		assert_bool(D.is_safe(c)).is_true()
	assert_int(D.SAFE.size()).is_equal(8)


func test_a_one_brings_a_token_in_and_throws_again() -> void:
	var s := D.new_game([true, true, false, false], 0)
	assert_str(D.roll(s, 3)).is_equal("pass")
	assert_int(s.turn).is_equal(1)
	assert_str(D.roll(s, 1)).is_equal("move")
	assert_array(Array(D.legal_moves(s))).is_equal([0, 1, 2, 3])
	var r := D.move(s, 2)
	assert_int(s.tokens[1][2]).is_equal(0)
	assert_bool(r["again"]).is_true()
	assert_int(s.turn).is_equal(1)
	# Each token needs its own 1: a 4 moves only the one already in.
	D.roll(s, 4)
	assert_array(Array(D.legal_moves(s))).is_equal([2])


func test_without_a_capture_tokens_keep_circling_the_outside() -> void:
	var s := _pos([[22]], 0)
	D.roll(s, 4)
	D.move(s, 0)
	assert_int(s.tokens[0][0]).is_equal(2)  # Round again, not in.
	s = _pos([[22]], 0, [true, true, true, true], [true, false, false, false])
	D.roll(s, 4)
	var r := D.move(s, 0)
	assert_int(s.tokens[0][0]).is_equal(26)  # Captured before: into the middle ring.
	assert_bool(r["went_in"]).is_true()


func test_a_capture_sends_every_rival_there_home_and_opens_the_way_in() -> void:
	# Green's tokens at its position 4 sit on Red's position 22 (the cell (1, 6)).
	assert_object(D.cell(1, 4)).is_equal(D.cell(0, 22))
	var s := _pos([[19], [4, 4]], 0)
	D.roll(s, 3)
	var r := D.move(s, 0)
	assert_array(r["captured"]).is_equal([[1, 0], [1, 1]])
	assert_array(s.tokens[1]).is_equal([-1, -1, -1, -1])
	assert_bool(s.cut[0]).is_true()
	assert_bool(r["again"]).is_true()  # A capture throws again (a 3 doesn't).
	assert_int(s.turn).is_equal(0)


func test_safe_squares_protect_and_may_be_shared() -> void:
	# Green's start (0, 3) is Red's position 18: safe.
	assert_object(D.cell(0, 18)).is_equal(Vector2i(0, 3))
	var s := _pos([[16], [0]], 0)
	D.roll(s, 2)
	var r := D.move(s, 0)
	assert_array(r["captured"]).is_empty()
	assert_int(s.tokens[1][0]).is_equal(0)
	assert_int(s.turn).is_equal(1)  # No capture, a 2: the turn passes.


func test_one_five_six_and_twelve_throw_again() -> void:
	for v: int in [1, 5, 6, 12, 2, 3, 4]:
		var s := _pos([[2]], 0, [true, true, false, false])
		D.roll(s, v)
		var r := D.move(s, 0)
		assert_bool(r["again"]).override_failure_message(str(v)).is_equal(D.AGAIN.has(v))


func test_the_centre_needs_the_exact_throw() -> void:
	var s := _pos([[46, 48, 48, 48]], 0, [true, true, false, false], [true, false, false, false])
	assert_str(D.roll(s, 3)).is_equal("pass")  # 49 is past the centre.
	s.turn = 0
	assert_str(D.roll(s, 2)).is_equal("move")
	var r := D.move(s, 0)
	assert_bool(r["home"]).is_true()
	assert_bool(r["finished"]).is_true()
	assert_array(s.places).is_equal([0, 1])  # Two players: the other takes 2nd.
	assert_bool(D.is_over(s)).is_true()


func test_a_throw_that_earns_another_still_throws_again_with_no_move() -> void:
	var s := D.new_game([true, true, false, false], 0)
	assert_str(D.roll(s, 12)).is_equal("again")
	assert_int(s.turn).is_equal(0)
	assert_str(D.roll(s, 2)).is_equal("pass")
	assert_int(s.turn).is_equal(1)


func test_saving_and_loading_keeps_the_game() -> void:
	var s := _pos([[3, 30], [10], [-1], [47]], 2, [true, true, true, true], [true, false, false, true])
	D.roll(s, 5)
	var back := D.from_dict(JSON.parse_string(JSON.stringify(D.to_dict(s))))
	assert_dict(D.to_dict(back)).is_equal(D.to_dict(s))


func test_random_games_always_end_with_every_place() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for g in 60:
		var seats: Array = [[true, false, true, false], [true, true, true, false], [true, true, true, true]][g % 3]
		var s := D.new_game(seats, D.players(D.new_game(seats))[0])
		var guard := 0
		while not D.is_over(s) and guard < 8000:
			guard += 1
			if s.phase == D.ROLL:
				D.roll(s, D.throw_value(rng.randi_range(0, 3), rng.randi_range(0, 3)))
			else:
				var moves := D.legal_moves(s)
				D.move(s, moves[rng.randi_range(0, moves.size() - 1)])
		assert_bool(D.is_over(s)).override_failure_message("game %d" % g).is_true()
		assert_int(s.places.size()).is_equal(D.players(s).size())
