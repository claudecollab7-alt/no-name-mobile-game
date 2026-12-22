extends GdUnitTestSuite
## Pachisi rules (BUILD_PLAN.md G15.1, DISCUSSION.md section 42, D120–D124): the cowrie
## throws and their odds, the 84-step route over the cross, the castles, the first piece
## out on the first throw, graces, capturing, passing, the exact throw home, Partners and
## Alone, saving, and random games that end.

const P := preload("res://games/pachisi/pachisi_rules.gd")


## A game whose pieces are set by hand: tokens[colour] = [positions...]; every colour has
## had its first throw unless `started` says otherwise.
func _pos(tokens: Array, turn := 0, partners := true, seats := [true, true, true, true], started := [true, true, true, true]) -> P.State:
	var s := P.new_game(partners, seats, turn)
	for c in P.COLOURS:
		for t in P.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else P.CHARKONI
	s.started = started.duplicate()
	return s


## Throws `value` and moves piece `i`.
func _play(s: P.State, value: int, i: int) -> Dictionary:
	assert_str(P.roll(s, value)).is_equal("move")
	assert_bool(P.legal_moves(s).has(i)).override_failure_message("piece %d with %d" % [i, value]).is_true()
	return P.move(s, i)


func test_a_new_game_starts_in_the_charkoni() -> void:
	var s := P.new_game()
	assert_bool(s.partners).is_true()
	assert_array(P.players(s)).is_equal([0, 1, 2, 3])
	for c in P.COLOURS:
		assert_array(s.tokens[c]).is_equal([-1, -1, -1, -1])
	assert_array(s.started).is_equal([false, false, false, false])
	var alone := P.new_game(false, [true, false, true, false], 2)
	assert_bool(alone.partners).is_false()
	assert_array(P.players(alone)).is_equal([0, 2])
	assert_int(alone.turn).is_equal(2)
	var forced := P.new_game(true, [true, false, true, false])
	assert_array(P.players(forced)).is_equal([0, 1, 2, 3])  # Partners always seats four.
	var short := P.new_game(true, [true, true, true, true], 0, 2)
	assert_array(short.tokens[0]).is_equal([-1, -1, P.HOME, P.HOME])


func test_six_cowries_throw_25_10_or_2_to_6_with_their_odds() -> void:
	assert_array([0, 1, 2, 3, 4, 5, 6].map(func(up: int) -> int: return P.shells_value(up))).is_equal([25, 10, 2, 3, 4, 5, 6])
	var total := 0
	for v: int in P.THROWS:
		total += P.ways(v)
	assert_int(total).is_equal(64)
	assert_int(P.ways(3)).is_equal(20)  # The most common throw.
	assert_int(P.ways(25)).is_equal(1)
	assert_int(P.ways(6)).is_equal(1)
	assert_int(P.ways(10)).is_equal(6)
	for v in [6, 10, 25]:
		assert_bool(P.is_grace(v)).is_true()
	for v in [2, 3, 4, 5]:
		assert_bool(P.is_grace(v)).is_false()


func test_the_route_goes_down_round_the_cross_and_back_up_in_84_steps() -> void:
	var route := P.route()
	assert_int(route.size()).is_equal(84)
	assert_object(route[0]).is_equal(Vector2i(9, 11))  # The first square beside the Charkoni.
	assert_object(route[P.TIP]).is_equal(Vector2i(9, 18))  # The end of the middle column...
	assert_object(route[P.BACK]).is_equal(Vector2i(9, 18))  # ...reached again after the loop.
	assert_object(route[8]).is_equal(Vector2i(10, 18))  # Anticlockwise: right, then up.
	assert_object(route[P.HOME]).is_equal(Vector2i(9, 9))
	for p in range(1, P.HOME):
		var a: Vector2i = route[p - 1]
		var b: Vector2i = route[p]
		var d := Vector2i(absi(a.x - b.x), absi(a.y - b.y))
		# One step along a column or row, or across a corner of the Charkoni.
		assert_bool(d == Vector2i(1, 0) or d == Vector2i(0, 1) or d == Vector2i(1, 1)).override_failure_message("step %d" % p).is_true()
	var loop := P.loop_cells()
	assert_int(loop.size()).is_equal(P.LOOP)
	var seen := {}
	for c: Vector2i in loop:
		seen[c] = true
		var in_arm := (c.x >= 8 and c.x <= 10) != (c.y >= 8 and c.y <= 10)
		assert_bool(in_arm).override_failure_message(str(c)).is_true()
		if c.x == 9 or c.y == 9:  # The middle columns only at their ends.
			assert_bool(c.x == 0 or c.x == 18 or c.y == 0 or c.y == 18).override_failure_message(str(c)).is_true()
	assert_int(seen.size()).is_equal(68)  # The outer columns and the four ends, once each.
	# Each colour starts in its own arm: red bottom, yellow left, green top, black right.
	assert_object(P.cell(0, 0)).is_equal(Vector2i(9, 11))
	assert_object(P.cell(1, 0)).is_equal(Vector2i(7, 9))
	assert_object(P.cell(2, 0)).is_equal(Vector2i(9, 7))
	assert_object(P.cell(3, 0)).is_equal(Vector2i(11, 9))
	assert_object(P.cell(0, -1)).is_equal(Vector2i(-1, -1))
	# Every colour goes round the same loop the same way.
	for c in P.COLOURS:
		for p in range(P.TIP, P.BACK + 1):
			assert_int(loop.find(P.cell(c, p))).is_equal(posmod(p - P.TIP - 17 * c, P.LOOP))


func test_twelve_castles_including_the_squares_25_from_the_charkoni() -> void:
	var castles := []
	for x in P.SIZE:
		for y in P.SIZE:
			if P.is_castle(Vector2i(x, y)):
				castles.append(Vector2i(x, y))
	assert_int(castles.size()).is_equal(12)
	for c in [Vector2i(9, 18), Vector2i(8, 15), Vector2i(10, 15), Vector2i(18, 9), Vector2i(0, 9), Vector2i(9, 0)]:
		assert_bool(castles.has(c)).override_failure_message(str(c)).is_true()
	# 25 steps out (the step out of the Charkoni counted) and 25 from home: castles.
	assert_bool(P.is_castle(P.cell(0, 24))).is_true()
	assert_bool(P.is_castle(P.cell(0, P.HOME - 25))).is_true()


func test_the_first_throw_brings_the_first_piece_out_then_only_graces() -> void:
	var s := P.new_game(true, [true, true, true, true], 0)
	assert_str(P.roll(s, 3)).is_equal("move")
	assert_array(Array(P.legal_moves(s))).is_equal([0])  # The waiting pieces count once.
	var r := P.move(s, 0)
	assert_int(int(r["to"])).is_equal(2)  # Three steps from the Charkoni.
	assert_bool(r["came_out"]).is_true()
	assert_bool(r["again"]).is_false()
	assert_int(s.turn).is_equal(3)  # To the right: black.
	# Red's next throw: a 4 can't bring another piece out.
	s.turn = 0
	assert_str(P.roll(s, 4)).is_equal("move")
	assert_array(Array(P.legal_moves(s))).is_equal([0])
	P.move(s, 0)
	s.turn = 0
	# A grace can: onto the first square, and red throws again.
	assert_str(P.roll(s, 10)).is_equal("move")
	assert_array(Array(P.legal_moves(s))).is_equal([0, 1])
	r = P.move(s, 1)
	assert_int(int(r["to"])).is_equal(0)
	assert_bool(r["again"]).is_true()
	assert_int(s.turn).is_equal(0)
	assert_str(s.phase).is_equal(P.ROLL)


func test_a_throw_no_piece_can_use_is_lost_but_a_grace_throws_again() -> void:
	var s := _pos([[80, P.HOME, P.HOME, P.HOME]], 0)
	assert_str(P.roll(s, 5)).is_equal("pass")  # Home needs exactly 3.
	assert_int(s.turn).is_equal(3)
	s.turn = 0
	assert_str(P.roll(s, 25)).is_equal("again")
	assert_int(s.turn).is_equal(0)
	var r := _play(s, 3, 0)
	assert_bool(r["home"]).is_true()
	assert_bool(r["finished"]).is_true()


func test_one_step_short_of_home_a_grace_takes_the_piece_home() -> void:
	# No throw is 1, so any grace finishes a piece on the last square.
	for v in [2, 3, 4, 5]:
		var s := _pos([[P.HOME - 1, P.HOME, P.HOME, P.HOME]], 0)
		assert_str(P.roll(s, v)).is_equal("pass")
	for v in [6, 10, 25]:
		var s := _pos([[P.HOME - 1, P.HOME, P.HOME, P.HOME]], 0)
		var r := _play(s, v, 0)
		assert_bool(r["finished"]).is_true()


func test_landing_on_rivals_sends_them_all_back_and_throws_again() -> void:
	# Yellow has two pieces on one square of the loop; red lands on it.
	var at := P.cell(0, 12)
	var yellow := P.route().size()  # Find yellow's position for that square.
	for p in range(P.TIP, P.BACK):
		if P.cell(1, p) == at:
			yellow = p
	var s := _pos([[9], [yellow, yellow, 30]], 0)
	var r := _play(s, 3, 0)
	assert_array(r["captured"]).is_equal([[1, 0], [1, 1]])
	assert_array(s.tokens[1]).is_equal([-1, -1, 30, -1])
	assert_bool(r["again"]).is_true()
	assert_int(s.turn).is_equal(0)
	# Partners share squares: landing on green's piece takes nothing.
	var green := 0
	for p in range(P.TIP, P.BACK):
		if P.cell(2, p) == P.cell(0, 16):
			green = p
	s = _pos([[12], [], [green]], 0)
	r = _play(s, 4, 0)
	assert_array(r["captured"]).is_empty()
	assert_int(int(s.tokens[2][0])).is_equal(green)
	# Alone, green is a rival like any other.
	s = _pos([[12], [], [green]], 0, false)
	r = _play(s, 4, 0)
	assert_array(r["captured"]).is_equal([[2, 0]])


func test_castles_are_safe_and_closed_to_rivals() -> void:
	# The end of the right arm, 24 steps along red's route.
	var castle := P.cell(0, 24)
	assert_bool(P.is_castle(castle)).is_true()
	var black := -1
	for p in range(P.TIP, P.BACK):
		if P.cell(3, p) == castle:
			black = p
	var s := _pos([[20, 21], [], [], [black]], 0)
	assert_str(P.roll(s, 4)).is_equal("move")
	assert_array(Array(P.legal_moves(s))).is_equal([1])  # Piece 0 can't stop on black's castle.
	# A partner's piece on a castle doesn't close it.
	var green := -1
	for p in range(P.TIP, P.BACK):
		if P.cell(2, p) == castle:
			green = p
	s = _pos([[20], [], [green]], 0)
	var r := _play(s, 4, 0)
	assert_array(r["captured"]).is_empty()
	# Two of one side's own pieces may share a castle, and passing over one is fine.
	s = _pos([[20, 24], [], [], [black + 1]], 0)
	assert_str(P.roll(s, 4)).is_equal("move")
	assert_bool(P.legal_moves(s).has(0)).is_true()


func test_passing_keeps_the_pieces_and_a_grace_still_throws_again() -> void:
	var s := _pos([[30, 40]], 0)
	assert_str(P.roll(s, 3)).is_equal("move")
	assert_bool(P.pass_throw(s)).is_false()
	assert_array(s.tokens[0]).is_equal([30, 40, -1, -1])
	assert_int(s.turn).is_equal(3)
	s.turn = 0
	assert_str(P.roll(s, 6)).is_equal("move")
	assert_bool(P.pass_throw(s)).is_true()
	assert_int(s.turn).is_equal(0)
	assert_str(s.phase).is_equal(P.ROLL)
	assert_bool(P.pass_throw(s)).is_false()  # Only after a throw.


func test_turns_go_to_the_right_and_skip_empty_and_finished_seats() -> void:
	var s := P.new_game()
	assert_array([P.next_colour(s, 0), P.next_colour(s, 3), P.next_colour(s, 2), P.next_colour(s, 1)]).is_equal([3, 2, 1, 0])
	var alone := P.new_game(false, [true, true, false, false])
	assert_int(P.next_colour(alone, 0)).is_equal(1)
	s.places = [3]
	assert_int(P.next_colour(s, 0)).is_equal(2)


func test_partners_win_together_and_a_finished_player_stops_throwing() -> void:
	var s := _pos([[81, P.HOME, P.HOME, P.HOME], [10], [81, P.HOME, P.HOME, P.HOME], [10]], 0)
	var r := _play(s, 2, 0)
	assert_bool(r["finished"]).is_true()
	assert_bool(P.is_over(s)).is_false()
	assert_int(s.turn).is_equal(3)
	assert_array(s.places).is_equal([0])
	# Black, green: red is skipped from now on.
	_play(s, 2, 0)
	assert_int(s.turn).is_equal(2)
	r = _play(s, 2, 0)
	assert_bool(P.is_over(s)).is_true()
	assert_int(s.team_won).is_equal(0)
	assert_int(P.winner(s)).is_equal(0)
	for c in P.COLOURS:
		assert_bool(P.has_won(s, c)).is_equal(c % 2 == 0)


func test_alone_the_others_play_on_for_the_places() -> void:
	var s := _pos([[81, P.HOME, P.HOME, P.HOME], [10], [81, P.HOME, P.HOME, P.HOME]], 0, false, [true, true, true, false])
	_play(s, 2, 0)
	assert_bool(P.is_over(s)).is_false()
	assert_int(s.turn).is_equal(2)  # Black's seat is empty.
	_play(s, 2, 0)
	assert_bool(P.is_over(s)).is_true()
	assert_array(s.places).is_equal([0, 2, 1])
	assert_bool(P.has_won(s, 0)).is_true()
	assert_bool(P.has_won(s, 2)).is_false()


func test_a_game_saves_and_loads() -> void:
	var s := _pos([[5, 30], [P.HOME, 70]], 1, true, [true, true, true, true], [true, true, false, true])
	P.roll(s, 10)
	var back := P.from_dict(JSON.parse_string(JSON.stringify(P.to_dict(s))))
	assert_dict(P.to_dict(back)).is_equal(P.to_dict(s))
	var alone := P.new_game(false, [true, false, true, false], 2, 2)
	back = P.from_dict(JSON.parse_string(JSON.stringify(P.to_dict(alone))))
	assert_dict(P.to_dict(back)).is_equal(P.to_dict(alone))


func test_random_games_end() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	for g in 40:
		var partners := g % 2 == 0
		var seats := [true, true, true, true] if partners or g % 4 == 1 else [true, false, true, false]
		var s := P.new_game(partners, seats, g % 4)
		var throws := 0
		while not P.is_over(s) and throws < 8000:
			throws += 1
			var up := 0
			for k in 6:
				up += rng.randi_range(0, 1)
			if P.roll(s, P.shells_value(up)) != "move":
				continue
			var moves := P.legal_moves(s)
			P.move(s, moves[rng.randi_range(0, moves.size() - 1)])
			for c in P.COLOURS:
				for t in P.TOKENS:
					var p: int = s.tokens[c][t]
					assert_bool(p >= P.CHARKONI and p <= P.HOME).is_true()
		assert_bool(P.is_over(s)).override_failure_message("game %d" % g).is_true()
		if partners:
			assert_bool(s.team_won == 0 or s.team_won == 1).is_true()
		else:
			assert_int(s.places.size()).is_equal(P.players(s).size())
