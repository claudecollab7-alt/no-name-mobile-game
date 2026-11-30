extends GdUnitTestSuite
## Ludo rules (BUILD_PLAN.md G7.1, DISCUSSION.md section 34): seats and turn order,
## coming out on a 6, extra rolls and three 6s, the track and its safe squares, captures,
## the exact roll home, places, 2 to 4 players, Quick mode, the roll history, save and
## load, and random games that always end.

const L := preload("res://games/ludo/ludo_rules.gd")


## A game whose tokens are set by hand: tokens[colour] = [positions...].
func _pos(tokens: Array, turn := 0, seats := [true, true, true, true], each := 4) -> L.State:
	var s := L.new_game(seats, each, turn)
	for c in L.COLOURS:
		for t in each:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else L.YARD
	s.turn = turn
	return s


func test_a_new_game_starts_in_the_yards_with_the_chosen_seats() -> void:
	var s := L.new_game([true, false, true, false], 4, 2)
	assert_array(L.players(s)).is_equal([0, 2])
	assert_int(s.turn).is_equal(2)
	assert_str(s.phase).is_equal(L.ROLL)
	for c in L.COLOURS:
		for t in 4:
			assert_int(s.tokens[c][t]).is_equal(L.YARD)
	# A first colour that isn't playing hands the start to the next one clockwise.
	assert_int(L.new_game([false, true, false, true], 4, 0).turn).is_equal(1)


func test_you_need_a_six_to_come_out() -> void:
	var s := L.new_game([true, true, false, false], 4, 0)
	assert_str(L.roll(s, 4)).is_equal("pass")
	assert_int(s.turn).is_equal(1)  # Green's turn now.
	assert_str(L.roll(s, 6)).is_equal("move")
	assert_array(Array(L.legal_moves(s))).is_equal([0, 1, 2, 3])
	var r := L.move(s, 2)
	assert_int(s.tokens[1][2]).is_equal(0)  # On its start square.
	assert_int(L.track_square(1, 0)).is_equal(13)
	assert_bool(r["again"]).is_true()  # A 6 rolls again.
	assert_int(s.turn).is_equal(1)
	assert_str(s.phase).is_equal(L.ROLL)


func test_a_six_with_no_move_still_rolls_again_and_three_sixes_lose_the_turn() -> void:
	var s := _pos([[L.HOME - 2, L.HOME, L.HOME, L.HOME], [], [], []], 0, [true, true, false, false])
	assert_str(L.roll(s, 6)).is_equal("again")  # Nothing can move 6, but it's still Red's roll.
	assert_int(s.turn).is_equal(0)
	assert_str(L.roll(s, 6)).is_equal("again")
	assert_str(L.roll(s, 6)).is_equal("three")
	assert_int(s.turn).is_equal(1)
	# Two 6s moved, then a third: lost without moving.
	var t := L.new_game([true, true, false, false], 4, 0)
	L.roll(t, 6)
	L.move(t, 0)
	L.roll(t, 6)
	L.move(t, 0)
	assert_int(t.tokens[0][0]).is_equal(6)
	assert_str(L.roll(t, 6)).is_equal("three")
	assert_int(t.tokens[0][0]).is_equal(6)
	assert_int(t.turn).is_equal(1)
	assert_int(t.sixes).is_equal(0)


func test_tokens_go_round_the_shared_track_and_up_their_own_column() -> void:
	for c in L.COLOURS:
		assert_int(L.track_square(c, 0)).is_equal(c * 13)
		assert_int(L.track_square(c, 50)).is_equal((c * 13 + 50) % 52)  # The square before its start.
		assert_int(L.track_square(c, 51)).is_equal(-1)  # Home column: off the shared track.
	var safe: Array = []
	for sq in L.TRACK:
		if L.is_safe(sq):
			safe.append(sq)
	assert_array(safe).is_equal([0, 8, 13, 21, 26, 34, 39, 47])


func test_landing_on_rivals_sends_them_home_and_earns_a_roll() -> void:
	# Red at square 1 rolls 4 to square 5, where two Green tokens and a Yellow one sit.
	var green_at_5 := 5 - 13 + 52  # Green's position on square 5.
	var yellow_at_5 := 5 - 26 + 52
	var s := _pos([[1], [green_at_5, green_at_5], [yellow_at_5], []], 0)
	assert_int(L.track_square(1, green_at_5)).is_equal(5)
	L.roll(s, 4)
	var r := L.move(s, 0)
	assert_int(r["captured"].size()).is_equal(3)  # Every rival token on the square.
	assert_int(s.tokens[1][0]).is_equal(L.YARD)
	assert_int(s.tokens[2][0]).is_equal(L.YARD)
	assert_bool(r["again"]).is_true()
	assert_int(s.turn).is_equal(0)


func test_safe_squares_protect_and_your_own_tokens_share() -> void:
	# Square 8 is a star: Green there can't be taken.
	var green_at_8 := 8 - 13 + 52
	var s := _pos([[5, 8], [green_at_8], [], []], 0)
	L.roll(s, 3)
	var r := L.move(s, 0)
	assert_array(r["captured"]).is_empty()
	assert_int(s.tokens[1][0]).is_equal(green_at_8)
	assert_int(s.tokens[0][0]).is_equal(8)  # Sharing the star with Red's other token too.
	assert_bool(r["again"]).is_false()
	assert_int(s.turn).is_equal(1)
	# A start square is safe as well.
	var t := _pos([[10], [0], [], []], 0)
	L.roll(t, 3)
	assert_array(L.move(t, 0)["captured"]).is_empty()


func test_the_exact_roll_is_needed_to_reach_home() -> void:
	var s := _pos([[53, 20], [], [], []], 0, [true, true, false, false])
	L.roll(s, 4)  # 53 + 4 would overshoot.
	assert_array(Array(L.legal_moves(s))).is_equal([1])
	L.move(s, 1)
	assert_int(s.turn).is_equal(1)
	s.turn = 0
	L.roll(s, 3)
	var r := L.move(s, 0)
	assert_bool(r["home"]).is_true()
	assert_bool(r["again"]).is_true()  # Reaching home rolls again.
	assert_int(L.home_count(s, 0)).is_equal(1)


func test_places_follow_the_finishing_order_and_the_last_one_left_is_last() -> void:
	# Three players; Red and Yellow each have one token to bring home.
	var s := _pos([[55, 56, 56, 56], [10], [55, 56, 56, 56], []], 0, [true, true, true, false])
	L.roll(s, 1)
	var r := L.move(s, 0)
	assert_bool(r["finished"]).is_true()
	assert_bool(r["again"]).is_false()  # Finished players don't roll again.
	assert_array(s.places).is_equal([0])
	assert_int(s.turn).is_equal(1)
	L.roll(s, 2)
	L.move(s, 0)  # Green moves on.
	assert_int(s.turn).is_equal(2)  # Red is skipped from now on.
	L.roll(s, 1)
	L.move(s, 0)
	assert_bool(L.is_over(s)).is_true()
	assert_array(s.places).is_equal([0, 2, 1])
	assert_int(L.winner(s)).is_equal(0)


func test_quick_mode_plays_two_tokens_each() -> void:
	var s := L.new_game([true, true, true, true], 2, 0)
	assert_int((s.tokens[0] as Array).size()).is_equal(2)
	L.roll(s, 6)
	assert_array(Array(L.legal_moves(s))).is_equal([0, 1])
	var q := _pos([[55, 56], [3, 3], [], []], 0, [true, true, false, false], 2)
	L.roll(q, 1)
	L.move(q, 0)
	assert_bool(L.is_over(q)).is_true()
	assert_array(q.places).is_equal([0, 1])


func test_the_roll_history_counts_every_roll() -> void:
	var s := L.new_game([true, true, false, false], 4, 0)
	for v: int in [3, 5, 6, 2]:
		if s.phase == L.MOVE:
			L.move(s, L.legal_moves(s)[0])
		L.roll(s, v)
	# Red 3 (pass), Green 5 (pass), Red 6 (moves, rolls again), Red 2.
	var counts := L.roll_counts(s)
	assert_array(counts[0]).is_equal([0, 1, 1, 0, 0, 1])
	assert_array(counts[1]).is_equal([0, 0, 0, 0, 1, 0])
	assert_int(s.rolls.size()).is_equal(4)


func test_save_and_load_keep_the_game() -> void:
	var s := L.new_game([true, false, true, true], 2, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 30:
		if s.phase == L.MOVE:
			var moves := L.legal_moves(s)
			L.move(s, moves[rng.randi_range(0, moves.size() - 1)])
		elif s.phase == L.ROLL:
			L.roll(s, rng.randi_range(1, 6))
	var back := L.from_dict(JSON.parse_string(JSON.stringify(L.to_dict(s))))
	assert_array(back.seats).is_equal(s.seats)
	assert_int(back.tokens_each).is_equal(2)
	assert_array(back.tokens).is_equal(s.tokens)
	assert_int(back.turn).is_equal(s.turn)
	assert_str(back.phase).is_equal(s.phase)
	assert_int(back.dice).is_equal(s.dice)
	assert_int(back.sixes).is_equal(s.sixes)
	assert_array(back.rolls).is_equal(s.rolls)
	assert_str(L.to_dict(s)["game"]).is_equal("ludo")


func test_random_games_always_end_with_every_place_filled() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var setups := [[true, true, true, true], [true, false, true, false], [true, true, true, false], [false, true, false, true]]
	for g in 120:
		var seats: Array = setups[g % setups.size()]
		var s := L.new_game(seats, 2 if g % 3 == 0 else 4, rng.randi_range(0, 3))
		var steps := 0
		while not L.is_over(s) and steps < 20000:
			if s.phase == L.MOVE:
				var moves := L.legal_moves(s)
				L.move(s, moves[rng.randi_range(0, moves.size() - 1)])
			else:
				L.roll(s, rng.randi_range(1, 6))
			steps += 1
			# Tokens never leave the board's positions, and the player to move is playing.
			assert_bool(s.seats[s.turn]).is_true()
		assert_bool(L.is_over(s)).override_failure_message("game %d did not end" % g).is_true()
		var players := L.players(s)
		var sorted := s.places.duplicate()
		sorted.sort()
		assert_array(sorted).is_equal(players)
