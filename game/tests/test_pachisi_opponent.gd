extends GdUnitTestSuite
## Pachisi computer (BUILD_PLAN.md G15.3): a legal piece (or a pass) at every level in
## both modes, a free capture taken, Easy usually (not always) capturing, staying on a
## castle rather than stepping in front of rivals, the partner's pieces counting as its own
## in Partners, the danger guess (graces and then a throw, pieces still in the Charkoni,
## partners no danger), and Hard's speed.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const AI := preload("res://games/pachisi/ai/pachisi_opponent.gd")


## Every colour started; missing pieces wait in the Charkoni.
func _pos(tokens: Array, turn := 0, partners := true, seats := [true, true, true, true]) -> P.State:
	var s := P.new_game(partners, seats, turn)
	s.started = [true, true, true, true]
	for c in P.COLOURS:
		for t in P.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else P.CHARKONI
	return s


func _shells(rng: RandomNumberGenerator) -> int:
	var up := 0
	for k in 6:
		up += rng.randi_range(0, 1)
	return P.shells_value(up)


func test_every_level_picks_a_legal_piece_or_passes_in_random_games() -> void:
	var ai := PachisiOpponent.new(5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for g in 6:
		var s := P.new_game(g % 2 == 0, [true, true, true, true], g % 4)
		var level: String = ["easy", "medium", "hard"][g % 3]
		var guard := 0
		while not P.is_over(s) and guard < 150:
			guard += 1
			if s.phase == P.ROLL:
				P.roll(s, _shells(rng))
				continue
			var t := ai.choose_token(s, level)
			if t == AI.PASS:
				assert_str(level).is_not_equal("easy")
				P.pass_throw(s)
				continue
			assert_bool(P.legal_moves(s).has(t)).override_failure_message("%s chose %d" % [level, t]).is_true()
			P.move(s, t)


func test_a_free_capture_is_taken() -> void:
	# Red at 6 can throw a 10 onto Yellow's two pieces at its 33 (Red's 16).
	assert_object(P.cell(1, 33)).is_equal(P.cell(0, 16))
	var ai := PachisiOpponent.new(3)
	var hits := {"medium": 0, "hard": 0}
	for level: String in hits:
		for i in 20:
			var s := _pos([[6, 30, P.HOME, P.HOME], [33, 33]], 0)
			P.roll(s, 10)
			if ai.choose_token(s, level) == 0:
				hits[level] += 1
	assert_int(hits["medium"]).is_greater_equal(12)  # Medium still slips a quarter of the time.
	assert_int(hits["hard"]).is_equal(20)


func test_easy_usually_but_not_always_captures() -> void:
	var ai := PachisiOpponent.new(9)
	var hits := 0
	for i in 200:
		var s := _pos([[6, 30, 40, P.HOME], [33]], 0)
		P.roll(s, 10)
		if ai.choose_token(s, "easy") == 0:
			hits += 1
	assert_int(hits).is_between(100, 199)


func test_it_stays_on_a_castle_rather_than_step_in_front_of_rivals() -> void:
	# Red's last piece waits on the castle at 24; Green's pieces sit 3 to 5 squares behind
	# where a 2 would take it (Red's 26 is Green's 60).
	assert_bool(P.is_castle(P.cell(0, 24))).is_true()
	assert_object(P.cell(2, 60)).is_equal(P.cell(0, 26))
	var ai := PachisiOpponent.new(4)
	for i in 5:
		var s := _pos([[24, P.HOME, P.HOME, P.HOME], [P.HOME, P.HOME, P.HOME, P.HOME], [55, 56, 57]], 0, false, [true, false, true, false])
		P.roll(s, 2)
		assert_int(ai.choose_token(s, "hard")).is_equal(AI.PASS)
	# With nobody near, it moves on.
	var s := _pos([[24, P.HOME, P.HOME, P.HOME], [P.HOME, P.HOME, P.HOME, P.HOME], [10, 11]], 0, false, [true, false, true, false])
	P.roll(s, 2)
	assert_int(ai.choose_token(s, "hard")).is_equal(0)


func test_in_partners_its_partner_s_pieces_count_as_its_own() -> void:
	var ai := PachisiOpponent.new(2)
	ai._w = AI.WEIGHTS
	var s := _pos([[20], [20], [20], [20]], 0)
	var base := ai.evaluate(s, 0)
	s.tokens[2][0] = 30  # Green, Red's partner, gets on.
	assert_float(ai.evaluate(s, 0)).is_greater(base)
	s.tokens[2][0] = 20
	s.tokens[1][0] = 30  # Yellow, a rival, gets on.
	assert_float(ai.evaluate(s, 0)).is_less(base)
	var alone := _pos([[20], [20], [20], [20]], 0, false)
	var alone_base := ai.evaluate(alone, 0)
	alone.tokens[2][0] = 30  # Alone, Green is a rival too.
	assert_float(ai.evaluate(alone, 0)).is_less(alone_base)
	s = _pos([[P.HOME, P.HOME, P.HOME, P.HOME], [], [P.HOME, P.HOME, P.HOME, P.HOME]], 0)
	s.places = [0, 2]
	s.team_won = 0
	s.phase = P.OVER
	assert_float(ai.evaluate(s, 2)).is_greater(1000.0)  # The team won.
	assert_float(ai.evaluate(s, 1)).is_less(-1000.0)


func test_the_danger_guess() -> void:
	# Yellow 3 squares behind a square on Red's route: only a 3 reaches it.
	var s := _pos([[30], [50]], 0)
	assert_object(P.cell(1, 53)).is_equal(P.cell(0, 36))
	assert_float(AI.danger(s, 0, P.cell(0, 36))).is_equal_approx(AI.hit_chance(3), 0.0001)
	assert_float(AI.hit_chance(3)).is_equal_approx(20.0 / 64.0, 0.0001)
	# 16 squares: a 6 then a 10, or a 10 then a 6.
	assert_float(AI.hit_chance(16)).is_equal_approx(2.0 * 1.0 / 64.0 * 6.0 / 64.0, 0.0001)
	# 6 squares: only a 6 (a grace and then a throw goes further).
	assert_float(AI.hit_chance(6)).is_equal_approx(1.0 / 64.0, 0.0001)
	# Partners are no danger; alone, they are.
	var green := _pos([[30], [], [P.HOME, P.HOME, P.HOME, 0]], 0)
	var at := P.cell(0, 30)
	var g := -1
	for q in range(P.TIP, P.BACK):
		if P.cell(2, q) == at:
			g = q
	green.tokens[2][3] = g - 3
	assert_float(AI.danger(green, 0, at)).is_equal(0.0)
	green.partners = false
	assert_float(AI.danger(green, 0, at)).is_greater(0.3)
	# A rival still in the Charkoni needs a grace first: out onto its first square, then on.
	var waiting := _pos([[], [P.HOME, P.HOME, P.HOME]], 0, false)
	var yellow_10 := P.cell(1, 10)
	assert_float(AI.danger(waiting, 0, yellow_10)).is_equal_approx(8.0 / 64.0 * 6.0 / 64.0, 0.0001)
	waiting.started[1] = false  # Before its first throw, any throw brings it out that far.
	assert_float(AI.danger(waiting, 0, P.cell(1, 9))).is_equal_approx(6.0 / 64.0, 0.0001)


func test_hard_is_quick() -> void:
	var ai := PachisiOpponent.new(4)
	var s := _pos([[3, 20, 40, -1], [8, 30, 52, -1], [12, 33, 33, 70], [25, 47, -1, -1]], 0)
	for i in 600:  # A long game's throw history.
		s.rolls.append([i % 4, 3])
	P.roll(s, 10)
	var start := Time.get_ticks_usec()
	for i in 5:
		ai.choose_token(s, "hard")
	# Milliseconds a move, with room for a busy machine.
	assert_int((Time.get_ticks_usec() - start) / 5000).is_less(250)
