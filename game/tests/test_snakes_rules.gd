extends GdUnitTestSuite
## Snakes and Ladders and Paramapadham rules (BUILD_PLAN.md G8.1, DISCUSSION.md section 35):
## seats and turns, moving, ladders and snakes, a 6 rolling again and three 6s, the exact
## roll with bounce back (D92), Paramapadham's 1 to begin (D94), places, the two layouts
## (our own, no chains, Paramapadham's names), square positions, saving, random games that
## end, and game length kept in range.

const S := preload("res://games/snakes/snakes_rules.gd")


func _at(board: String, pos: Array, turn := 0, seats := [true, true, true, true]) -> S.State:
	var s := S.new_game(board, seats, turn)
	for c in S.COLOURS:
		s.pos[c] = pos[c] if c < pos.size() else 0
	return s


func test_a_new_game_starts_off_the_board_with_the_chosen_seats() -> void:
	var s := S.new_game(S.CLASSIC, [true, false, true, false], 2)
	assert_array(S.players(s)).is_equal([0, 2])
	assert_int(s.turn).is_equal(2)
	assert_array(s.pos).is_equal([0, 0, 0, 0])
	assert_int(S.new_game(S.CLASSIC, [false, true, false, true], 0).turn).is_equal(1)
	assert_int(S.last_square(s)).is_equal(100)
	assert_int(S.last_square(S.new_game(S.PARAMAPADHAM))).is_equal(132)


func test_a_roll_moves_the_token_and_passes_the_turn() -> void:
	var s := _at(S.CLASSIC, [10, 0, 0, 0], 0, [true, true, false, false])
	var r := S.roll(s, 4)
	assert_str(r["result"]).is_equal("move")
	assert_int(s.pos[0]).is_equal(14)
	assert_str(r["jump"]).is_equal("")
	assert_int(s.turn).is_equal(1)
	assert_array(s.rolls).is_equal([[0, 4]])
	# The classic board starts straight away: off the board, a 2 lands on square 2.
	S.roll(s, 2)
	assert_int(s.pos[1]).is_equal(2)


func test_ladders_lift_and_snakes_slide() -> void:
	var s := _at(S.CLASSIC, [1, 10], 0, [true, true, false, false])
	var r := S.roll(s, 2)  # 1 + 2 = 3, the foot of the ladder to 22.
	assert_int(r["reached"]).is_equal(3)
	assert_int(r["to"]).is_equal(22)
	assert_str(r["jump"]).is_equal("ladder")
	r = S.roll(s, 6)  # Green: 10 + 6 = 16, no jump, and a 6 rolls again.
	assert_int(s.pos[1]).is_equal(16)
	r = S.roll(s, 1)  # Green again after the 6: 17 is a snake's head, down to 6.
	assert_str(r["jump"]).is_equal("snake")
	assert_int(s.pos[1]).is_equal(6)
	assert_array(s.last_move).is_equal([1, 16, 17, 6])


func test_a_six_rolls_again_and_three_sixes_lose_the_turn() -> void:
	var s := _at(S.CLASSIC, [10], 0, [true, true, false, false])
	var r := S.roll(s, 6)
	assert_bool(r["again"]).is_true()
	assert_int(s.turn).is_equal(0)
	assert_int(s.pos[0]).is_equal(16)
	S.roll(s, 6)
	assert_int(s.pos[0]).is_equal(22)
	r = S.roll(s, 6)
	assert_str(r["result"]).is_equal("three")
	assert_int(s.pos[0]).is_equal(22)  # The third 6 isn't played.
	assert_int(s.turn).is_equal(1)
	assert_int(s.sixes).is_equal(0)


func test_the_last_square_needs_the_exact_roll_and_bounces_back() -> void:
	var s := _at(S.CLASSIC, [97, 97, 0, 0], 0, [true, true, true, false])
	var r := S.roll(s, 3)
	assert_bool(r["finished"]).is_true()
	assert_array(s.places).is_equal([0])
	# Green on 97 rolls a 5: to 100 and back 2 to 98, a snake's head, down to 79.
	r = S.roll(s, 5)
	assert_bool(r["bounced"]).is_true()
	assert_int(r["reached"]).is_equal(98)
	assert_str(r["jump"]).is_equal("snake")
	assert_int(s.pos[1]).is_equal(79)
	assert_bool(r["finished"]).is_false()
	assert_int(S.step_to(S.CLASSIC, 96, 6)).is_equal(98)
	assert_int(S.step_to(S.PARAMAPADHAM, 130, 4)).is_equal(130)


func test_paramapadham_waits_for_a_one_to_begin() -> void:
	var s := S.new_game(S.PARAMAPADHAM, [true, true, false, false], 0)
	var r := S.roll(s, 4)
	assert_str(r["result"]).is_equal("wait")
	assert_int(s.pos[0]).is_equal(0)
	assert_int(s.turn).is_equal(1)
	r = S.roll(s, 6)  # Still waiting, but a 6 rolls again.
	assert_str(r["result"]).is_equal("wait")
	assert_bool(r["again"]).is_true()
	assert_int(s.turn).is_equal(1)
	r = S.roll(s, 1)
	assert_str(r["result"]).is_equal("move")
	assert_int(s.pos[1]).is_equal(1)
	r = S.roll(s, 4)  # Red is still off the board: a 4 waits.
	assert_str(r["result"]).is_equal("wait")
	assert_int(s.pos[0]).is_equal(0)
	s.pos[1] = 1
	s.turn = 1
	r = S.roll(s, 4)  # Green on 1: 5 is Kindness, up to 27.
	assert_int(s.pos[1]).is_equal(27)
	assert_str(S.jump_name(S.PARAMAPADHAM, 5)).is_equal("Kindness")
	assert_str(S.jump_name(S.PARAMAPADHAM, 131)).is_equal("Pride")


func test_the_others_play_on_for_places_and_the_last_takes_last_place() -> void:
	var s := _at(S.CLASSIC, [99, 99, 50, 0], 0, [true, true, true, false])
	S.roll(s, 1)
	assert_array(s.places).is_equal([0])
	assert_int(s.turn).is_equal(1)
	assert_bool(S.is_over(s)).is_false()
	S.roll(s, 1)
	assert_array(s.places).is_equal([0, 1, 2])
	assert_bool(S.is_over(s)).is_true()
	assert_int(S.winner(s)).is_equal(0)


func test_both_layouts_are_our_own_and_have_no_chains() -> void:
	for board: String in [S.CLASSIC, S.PARAMAPADHAM]:
		var info := S.info(board)
		var last := int(info["squares"])
		var jumps: Dictionary = info["jumps"]
		var names := {}
		var ladders := 0
		for from: int in jumps:
			var to := S.jump(board, from)
			assert_bool(from > 1 and from < last).override_failure_message("%s %d" % [board, from]).is_true()
			assert_bool(to >= 1 and to < last).override_failure_message("%s %d" % [board, from]).is_true()
			assert_bool(jumps.has(to)).override_failure_message("%s: %d leads onto another jump" % [board, from]).is_false()
			assert_int(to).is_not_equal(from)
			if to > from:
				ladders += 1
			var n := S.jump_name(board, from)
			if board == S.PARAMAPADHAM:
				assert_str(n).is_not_empty()
				assert_bool(names.has(n)).override_failure_message(n).is_false()
				names[n] = true
			else:
				assert_str(n).is_empty()
		assert_int(ladders).is_greater_equal(8)
		assert_int(jumps.size() - ladders).is_greater_equal(8)
	assert_int(int(S.info(S.PARAMAPADHAM)["cols"]) * int(S.info(S.PARAMAPADHAM)["rows"])).is_equal(132)


func test_squares_wind_back_and_forth_up_the_board() -> void:
	assert_object(S.cell_of(S.CLASSIC, 1)).is_equal(Vector2i(0, 0))
	assert_object(S.cell_of(S.CLASSIC, 10)).is_equal(Vector2i(9, 0))
	assert_object(S.cell_of(S.CLASSIC, 11)).is_equal(Vector2i(9, 1))
	assert_object(S.cell_of(S.CLASSIC, 20)).is_equal(Vector2i(0, 1))
	assert_object(S.cell_of(S.CLASSIC, 100)).is_equal(Vector2i(0, 9))
	assert_object(S.cell_of(S.PARAMAPADHAM, 12)).is_equal(Vector2i(11, 0))
	assert_object(S.cell_of(S.PARAMAPADHAM, 13)).is_equal(Vector2i(11, 1))
	assert_object(S.cell_of(S.PARAMAPADHAM, 132)).is_equal(Vector2i(11, 10))


func test_saving_and_loading_keeps_the_game() -> void:
	var s := _at(S.PARAMAPADHAM, [5, 40, 0, 12], 1, [true, true, false, true])
	S.roll(s, 6)
	S.roll(s, 3)
	var back := S.from_dict(JSON.parse_string(JSON.stringify(S.to_dict(s))))
	assert_dict(S.to_dict(back)).is_equal(S.to_dict(s))
	assert_str(back.board).is_equal(S.PARAMAPADHAM)


func test_random_games_always_end_with_every_place() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for g in 120:
		var board: String = [S.CLASSIC, S.PARAMAPADHAM][g % 2]
		var seats: Array = [[true, false, true, false], [true, true, true, false], [true, true, true, true]][g % 3]
		var s := S.new_game(board, seats, S.players(S.new_game(board, seats))[0])
		var guard := 0
		while not S.is_over(s) and guard < 20000:
			guard += 1
			S.roll(s, rng.randi_range(1, 6))
		assert_bool(S.is_over(s)).is_true()
		assert_int(s.places.size()).is_equal(S.players(s).size())
		var finished := 0
		for c: int in s.places:
			if s.pos[c] == S.last_square(s):
				finished += 1
		assert_int(finished).is_equal(s.places.size() - 1)  # All but the last player left.


## Keeps the layouts balanced if they are ever changed (tools/snakes_sim.gd has the detail):
## one token alone takes about 40 turns on the classic board and about 50 on Paramapadham.
func test_game_length_stays_in_range() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for case: Array in [[S.CLASSIC, 32.0, 48.0], [S.PARAMAPADHAM, 42.0, 62.0]]:
		var total := 0
		for g in 1500:
			var s := S.new_game(case[0], [true, false, true, false], 0)
			var turns := 0
			while not s.places.has(0) and turns < 3000:
				turns += 1
				while true:
					var r := S.roll(s, rng.randi_range(1, 6))
					if not r["again"] or s.places.has(0):
						break
				s.turn = 0
				s.phase = S.ROLL
			total += turns
		var mean := total / 1500.0
		assert_float(mean).override_failure_message("%s: %.1f turns" % [case[0], mean]).is_between(case[1], case[2])
