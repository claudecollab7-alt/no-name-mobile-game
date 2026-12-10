extends GdUnitTestSuite
## Dayakattam computer (BUILD_PLAN.md G9.3): a legal token at every level, a free capture
## taken, Easy usually (not always) capturing, the danger guess following each rival's
## route (a rival still circling can't reach the inner rings), the throw odds, and Hard's
## speed.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")


func _pos(tokens: Array, turn := 0, seats := [true, true, false, false], cut := [false, false, false, false]) -> D.State:
	var s := D.new_game(seats, turn)
	for c in D.COLOURS:
		for t in D.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else D.YARD
	s.cut = cut.duplicate()
	return s


func test_every_level_picks_a_legal_token_in_random_games() -> void:
	var ai := DayakattamOpponent.new(5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for g in 6:
		var s := D.new_game([true, true, true, true], g % 4)
		var level: String = ["easy", "medium", "hard"][g % 3]
		var guard := 0
		while not D.is_over(s) and guard < 500:
			guard += 1
			if s.phase == D.ROLL:
				D.roll(s, D.throw_value(rng.randi_range(0, 3), rng.randi_range(0, 3)))
				continue
			var t := ai.choose_token(s, level)
			assert_bool(D.legal_moves(s).has(t)).override_failure_message("%s chose %d" % [level, t]).is_true()
			D.move(s, t)


func test_a_free_capture_is_taken() -> void:
	# Red at 7 can throw 3 onto Green's token at its 16 (Red's 10); Red's other token at 2 just moves.
	assert_object(D.cell(1, 16)).is_equal(D.cell(0, 10))
	var ai := DayakattamOpponent.new(3)
	for level: String in ["medium", "hard"]:
		var hits := 0
		for i in 20:
			var s := _pos([[7, 2], [16]], 0)
			D.roll(s, 3)
			if ai.choose_token(s, level) == 0:
				hits += 1
		assert_int(hits).override_failure_message(level).is_greater_equal(12)  # Medium still slips 30% of the time.
	var hard := 0
	for i in 20:
		var s := _pos([[7, 2], [16]], 0)
		D.roll(s, 3)
		if ai.choose_token(s, "hard") == 0:
			hard += 1
	assert_int(hard).is_equal(20)


func test_easy_usually_but_not_always_captures() -> void:
	var ai := DayakattamOpponent.new(9)
	var hits := 0
	for i in 200:
		var s := _pos([[7, 2, 14], [16]], 0)
		D.roll(s, 3)
		if ai.choose_token(s, "easy") == 0:
			hits += 1
	assert_int(hits).is_between(120, 199)


func test_the_danger_guess_follows_each_rival_s_route() -> void:
	# Green 3 squares behind Red's token on the outer ring.
	var s := _pos([[13], [16]], 0)
	assert_object(D.cell(1, 19)).is_equal(D.cell(0, 13))
	var d := DayakattamOpponent.danger(s, 0, D.cell(0, 13))
	assert_float(d).is_equal_approx(DayakattamOpponent.hit_chance(3), 0.0001)
	assert_float(DayakattamOpponent.hit_chance(3)).is_equal_approx(4.0 / 16.0 + 2.0 / 16.0 * 3.0 / 16.0, 0.0001)
	# A Red token in the middle ring can't be reached by a Green token still circling outside...
	s = _pos([[27], [22]], 0, [true, true, false, false], [true, false, false, false])
	assert_float(DayakattamOpponent.danger(s, 0, D.cell(0, 27))).is_equal(0.0)
	# ...but can once Green has captured.
	var green_in := false
	for k in range(1, 19):
		var p := 22 + k
		if p <= D.HOME and D.cell(1, p) == D.cell(0, 27):
			green_in = true
	if green_in:
		s.cut[1] = true
		assert_float(DayakattamOpponent.danger(s, 0, D.cell(0, 27))).is_greater(0.0)


func test_hard_is_quick() -> void:
	var ai := DayakattamOpponent.new(4)
	var s := _pos([[3, 12, 30, -1], [6, 18, 40, -1], [9, 1], [20]], 0, [true, true, true, true], [true, true, false, false])
	for i in 600:  # A long game's throw history.
		s.rolls.append([i % 4, 3])
	D.roll(s, 4)
	var start := Time.get_ticks_usec()
	for i in 10:
		ai.choose_token(s, "hard")
	# Milliseconds a move: about 57 here, with room for a busy machine (a full test run
	# once measured 65 against a limit of 60).
	assert_int((Time.get_ticks_usec() - start) / 10000).is_less(120)
