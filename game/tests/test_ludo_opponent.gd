extends GdUnitTestSuite
## The Ludo computer (BUILD_PLAN.md G7.3): a legal token at every level, captures taken,
## tokens moved out of danger, the danger guess itself, and quick enough to play.

const L := preload("res://games/ludo/ludo_rules.gd")


## A game whose tokens are set by hand (tokens[colour] = [positions...]), with `roll`
## rolled for the player to move.
func _pos(tokens: Array, roll: int, turn := 0, seats := [true, true, true, true]) -> L.State:
	var s := L.new_game(seats, 4, turn)
	for c in L.COLOURS:
		for t in 4:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else L.YARD
	L.roll(s, roll)
	return s


## Green's position for a token on shared-track square `sq`.
func _green(sq: int) -> int:
	return posmod(sq - 13, L.TRACK)


func test_every_level_moves_a_legal_token_in_random_games() -> void:
	var ai := LudoOpponent.new(3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var levels := ["easy", "medium", "hard"]
	for g in 12:
		var s := L.new_game([true, true, g % 2 == 0, true], 2 if g % 3 == 0 else 4, g % 4)
		while not L.is_over(s):
			if s.phase == L.ROLL:
				L.roll(s, rng.randi_range(1, 6))
				continue
			var t := ai.choose_token(s, levels[s.turn % 3])
			assert_bool(L.legal_moves(s).has(t)).is_true()
			L.move(s, t)
	# Nothing to move: -1. One token can move: that one.
	var stuck := L.new_game()
	stuck.phase = L.MOVE
	stuck.dice = 3
	assert_int(ai.choose_token(stuck, "hard")).is_equal(-1)
	assert_int(ai.choose_token(_pos([[L.YARD, 10]], 3), "hard")).is_equal(1)


func test_medium_and_hard_take_a_free_capture() -> void:
	for level: String in ["medium", "hard"]:
		var ai := LudoOpponent.new(5)
		var s := _pos([[1, 30], [_green(5)]], 4)  # Red 1 + 4 lands on Green at square 5.
		assert_int(ai.choose_token(s, level)).override_failure_message(level).is_equal(0)


func test_easy_usually_takes_a_capture_too() -> void:
	var takes := 0
	for i in 40:
		var ai := LudoOpponent.new(100 + i)
		if ai.choose_token(_pos([[1, 30, 40], [_green(5)]], 4), "easy") == 0:
			takes += 1
	assert_int(takes).is_greater(20)
	assert_int(takes).is_less(40)  # But not always: it slips.


func test_a_threatened_token_runs_to_safety() -> void:
	for level: String in ["medium", "hard"]:
		var ai := LudoOpponent.new(7)
		# Green sits 2 squares behind Red's token on square 5; a 3 takes it to the star on 8.
		var s := _pos([[5, 20], [_green(3)]], 3)
		assert_int(ai.choose_token(s, level)).override_failure_message(level).is_equal(0)


func test_the_danger_guess() -> void:
	var s := _pos([[10], [_green(7), _green(2)]], 1)
	# Green 3 behind (one roll in six) and 8 behind (a 6 then a 2: one in 36).
	assert_float(LudoOpponent.danger(s, 0, 10)).is_equal_approx(1.0 - (5.0 / 6.0) * (35.0 / 36.0), 0.0001)
	# A token about to turn off into its own column can't reach squares past the turn.
	var t := _pos([[20], [49]], 1)  # Green at position 49, on square 10; its column starts after 50.
	assert_int(L.track_square(1, 49)).is_equal(10)
	assert_float(LudoOpponent.danger(t, 0, 11)).is_greater(0.0)  # Position 50: still on the track.
	assert_float(LudoOpponent.danger(t, 0, 12)).is_equal(0.0)  # Would be position 51: in its column.
	# Finished players and empty seats are no danger.
	var u := _pos([[10], [_green(7)]], 1, 0, [true, false, true, false])
	assert_float(LudoOpponent.danger(u, 0, 10)).is_equal(0.0)


func test_hard_is_quick_enough_to_play() -> void:
	var ai := LudoOpponent.new(11)
	var s := _pos([[3, 17, 30, 45], [5, 19, 33, 50], [2, 22, 40, 52], [8, 26, 38, 49]], 6)
	var started := Time.get_ticks_usec()
	for i in 10:
		ai.choose_token(s, "hard")
	assert_int((Time.get_ticks_usec() - started) / 10).is_less(100000)  # Well under 0.1 s a move.
