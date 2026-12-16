extends GdUnitTestSuite
## The Fanorona computer (BUILD_PLAN.md G13.3): its own turn finder agrees with the rules,
## from the start of a turn and in the middle of a chain; turns are taken back exactly;
## it finishes a won game, takes the bigger capture when both cost the same, and keeps
## away from a capture that gives more back; and every level answers with a whole legal
## turn, in time.

const F := preload("res://games/fanorona/fanorona_rules.gd")


func _pos(rows: Array, turn := 0) -> F.State:
	var s := F.new_game()
	for i in 5:
		var line: String = rows[i]
		for c in 9:
			var ch := line[c]
			s.board[F.point(c, 4 - i)] = 0 if ch == "o" else (1 if ch == "x" else -1)
	s.turn = turn
	s.history = PackedStringArray([F.key(s)])
	return s


func _p(name: String) -> int:
	return F.point("abcdefghi".find(name[0]), int(name[1]) - 1)


## Positions from random games, some of them in the middle of a chain.
func _positions(n: int, seed_value := 23) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array = []
	while out.size() < n:
		var s := F.new_game()
		while not F.is_over(s) and out.size() < n:
			if rng.randf() < 0.12:
				out.append(s.copy())
			var moves := F.legal_moves(s)
			F.play(s, moves[rng.randi_range(0, moves.size() - 1)])
	return out


## Every way to play out the turn from `s`, by the rules, as text.
func _rules_turns(s: F.State) -> Array:
	var out: Array = []
	_walk(s, PackedInt32Array(), out)
	return out


func _walk(s: F.State, steps: PackedInt32Array, out: Array) -> void:
	for m in F.legal_moves(s):
		var a := F.after(s, m)
		var s2 := steps.duplicate()
		s2.append(m)
		if a.turn != s.turn or F.is_over(a):
			out.append(str(Array(s2)))
		else:
			_walk(a, s2, out)


func test_the_turn_finder_agrees_with_the_rules() -> void:
	var ai := FanoronaOpponent.new(3)
	var chains := 0
	var plain := 0
	for s: F.State in _positions(160):
		ai._load(s)
		var turns: Array = ai._chain_turns(s) if s.chain >= 0 else ai._turns(s.turn)
		var mine: Array = turns.map(func(t: Array) -> String: return str(Array(t[0])))
		var rules := _rules_turns(s)
		mine.sort()
		rules.sort()
		assert_array(mine).is_equal(rules)
		if s.chain >= 0:
			chains += 1
		elif not F.must_capture(s):
			plain += 1
	assert_int(chains).is_greater(0)  # Positions in the middle of a chain were checked too.
	assert_int(plain).is_greater(0)


func test_turns_are_taken_back_exactly() -> void:
	var ai := FanoronaOpponent.new(3)
	for s: F.State in _positions(50, 41):
		if s.chain >= 0:
			continue
		ai._load(s)
		var key: int = ai._key
		var board: PackedInt32Array = ai._b.duplicate()
		for t: Array in ai._turns(s.turn):
			ai._make(s.turn, t)
			assert_int(ai._key).is_equal(ai._hash())
			var played := s.copy()
			for m in t[0]:
				F.play(played, m)
			assert_array(Array(ai._b)).is_equal(Array(played.board))
			ai._unmake(s.turn, t)
		assert_int(ai._key).is_equal(key)
		assert_array(Array(ai._b)).is_equal(Array(board))


func test_every_level_finishes_a_won_game() -> void:
	# c2 to d2 takes e2, dark's last stone.
	var s := _pos([
		".........",
		".........",
		".........",
		"..o.x....",
		"o........",
	])
	for level: String in ["easy", "medium", "hard"]:
		for i in 4:
			var steps := FanoronaOpponent.new(i + 1).choose_turn(s, level)
			var played := s.copy()
			for m in steps:
				F.play(played, m)
			assert_int(F.result(played)).override_failure_message(level).is_equal(F.WIN_0)


func test_it_takes_the_bigger_capture_when_both_cost_the_same() -> void:
	# a1 to b1 takes three; i5 to h5 takes one. Either way dark then takes one back.
	var s := _pos([
		"......x.o",
		".........",
		".........",
		".........",
		"o.xxx....",
	])
	for level: String in ["medium", "hard"]:
		var steps := FanoronaOpponent.new(5).choose_turn(s, level)
		assert_int(F.from_of(steps[0])).override_failure_message(level).is_equal(_p("a1"))


func test_it_keeps_away_from_a_capture_that_gives_more_back() -> void:
	# The biggest capture, g4 to g3 taking g2 and g1, leaves e3, f3 and g3 in a row next
	# to dark's h3, which steps away to i3 and takes all three; light's stone on g3 can't
	# strike back, as f3 behind it is its own. Taking h3 at once (f3 to g3) is better.
	var s := _pos([
		".........",
		"......o..",
		"....oo.x.",
		"......x..",
		"o.x...x..",
	])
	var ai := FanoronaOpponent.new(5)
	ai._load(s)
	var most := 0
	for t: Array in ai._turns(0):
		most = maxi(most, (t[3] as PackedInt32Array).size())
		if F.name_of(t[1]) == "g4":
			assert_int((t[3] as PackedInt32Array).size()).is_equal(2)
	assert_int(most).is_equal(2)  # The greedy capture is g4's.
	for level: String in ["medium", "hard"]:
		var steps := FanoronaOpponent.new(5).choose_turn(s, level)
		assert_str(F.name_of(F.from_of(steps[0]))).override_failure_message(level).is_not_equal("g4")


func test_a_turn_can_be_chosen_in_the_middle_of_a_chain() -> void:
	var s := _pos([
		".........",
		"...x.....",
		".........",
		".xo..x...",
		".........",
	])
	F.play(s, F.encode(_p("c2"), 0, F.WITHDRAWAL))
	assert_int(s.chain).is_equal(_p("d2"))
	for level: String in ["easy", "medium", "hard"]:
		var steps := FanoronaOpponent.new(2).choose_turn(s, level)
		var played := s.copy()
		for m in steps:
			assert_bool(F.legal_moves(played).has(m)).override_failure_message(level).is_true()
			F.play(played, m)
		assert_int(played.turn).override_failure_message(level).is_equal(1)
	# Going on takes d4 for nothing back, so Hard doesn't stop.
	assert_array(Array(FanoronaOpponent.new(2).choose_turn(s, "hard"))).is_equal([F.encode(_p("d2"), 2, F.APPROACH)])


func test_every_level_answers_with_a_whole_legal_turn_in_time() -> void:
	var positions := _positions(10, 77).filter(func(s: F.State) -> bool: return s.chain < 0)
	positions.push_front(F.new_game())
	for level: String in ["easy", "medium", "hard"]:
		var ai := FanoronaOpponent.new(9)
		for s: F.State in positions if level != "hard" else positions.slice(0, 4):  # Hard thinks 1.2 s.
			if F.is_over(s):
				continue
			var t0 := Time.get_ticks_msec()
			var steps := ai.choose_turn(s, level)
			var took := Time.get_ticks_msec() - t0
			assert_int(took).override_failure_message(level).is_less(1600)
			var played := s.copy()
			for m in steps:
				assert_bool(F.legal_moves(played).has(m)).override_failure_message("%s: %d" % [level, m]).is_true()
				F.play(played, m)
			assert_bool(played.turn != s.turn or F.is_over(played)).override_failure_message(level).is_true()
	var over := _pos([".........", ".........", ".........", "..o.x....", "........."])
	F.play(over, F.encode(_p("c2"), 0, F.APPROACH))
	assert_array(Array(FanoronaOpponent.new(1).choose_turn(over, "hard"))).is_empty()
