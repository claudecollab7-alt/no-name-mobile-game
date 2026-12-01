extends GdUnitTestSuite
## Oware rules (BUILD_PLAN.md G10.1, DISCUSSION.md section 37, D101–D104): the start,
## sowing anticlockwise, skipping the starting pit on a full lap, capturing 2s and 3s in a
## chain (only in the opponent's row), the grand slam capturing nothing, feeding, an
## opponent who can't be fed, winning and drawing, a repeated position ending the game,
## saving, and random games that end with every seed accounted for.

const S := preload("res://games/sowing/sowing_rules.gd")


## A position set by hand: pits listed 0..11 (bottom row left to right, then the top
## row right to left), with `turn` to move.
func _at(pits: Array, turn := 0, stores := [0, 0]) -> S.State:
	var s := S.new_game(S.OWARE, turn)
	s.pits = PackedInt32Array(pits)
	s.stores = PackedInt32Array(stores)
	s.history = PackedInt64Array()
	return s


func test_a_new_game_has_four_seeds_in_each_of_twelve_pits() -> void:
	var s := S.new_game(S.config_for("oware"), 1)
	assert_int(s.pits.size()).is_equal(12)
	assert_int(S.total_seeds(s)).is_equal(48)
	assert_int(s.turn).is_equal(1)
	assert_int(s.history.size()).is_equal(1)
	assert_array(Array(S.legal_moves(s))).is_equal([6, 7, 8, 9, 10, 11])


func test_seeds_are_sown_anticlockwise_one_by_one() -> void:
	var s := S.after(S.new_game(S.OWARE, 0), 2)
	assert_array(Array(s.pits)).is_equal([4, 4, 0, 5, 5, 5, 5, 4, 4, 4, 4, 4])
	assert_int(s.turn).is_equal(1)


func test_a_full_lap_skips_the_starting_pit() -> void:
	var s := _at([12, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1])
	var r := S.apply(s, 0)
	var after: S.State = r[0]
	assert_int(after.pits[0]).is_equal(0)  # Skipped.
	assert_int(after.pits[1]).is_equal(2)  # The 12th seed goes on to the next pit.
	assert_int(S.total_seeds(after)).is_equal(18)


func test_a_last_seed_making_two_or_three_captures_a_chain() -> void:
	# Bottom pit 3 with 4 seeds ends in pit 7; pits 7 and 6 become 2 and 3, pit 8 is apart.
	var s := _at([0, 0, 0, 4, 0, 0, 2, 1, 2, 5, 5, 5])
	var r := S.apply(s, 3)
	var after: S.State = r[0]
	assert_int(after.stores[0]).is_equal(5)  # Pit 7 (2) and pit 6 (3).
	assert_int(after.pits[6]).is_equal(0)
	assert_int(after.pits[7]).is_equal(0)
	assert_int(after.pits[8]).is_equal(2)  # After the last pit: not in the chain.
	var captured := (r[1] as Array).filter(func(st: Array) -> bool: return st[0] == S.CAPTURE)
	assert_int(captured.size()).is_equal(2)


func test_the_chain_stops_at_a_pit_that_is_not_two_or_three_and_never_enters_your_row() -> void:
	var s := _at([0, 0, 0, 0, 3, 1, 1, 1, 5, 5, 5, 5])
	# Pit 4's 3 seeds end in pit 7 (2); pit 6 becomes 2, then pit 5 is mine: the chain stops.
	var after := S.after(s, 4)
	assert_int(after.stores[0]).is_equal(4)
	assert_int(after.pits[5]).is_equal(2)  # My own pit, untouched.
	s = _at([0, 0, 0, 0, 3, 0, 3, 1, 5, 5, 5, 5])
	after = S.after(s, 4)  # Pit 6 makes 4, pit 7 makes 2: only pit 7 is taken.
	assert_int(after.stores[0]).is_equal(2)
	assert_int(after.pits[6]).is_equal(4)


func test_no_capture_in_your_own_row_or_on_other_counts() -> void:
	var after := S.after(_at([0, 2, 1, 0, 0, 0, 4, 4, 4, 4, 4, 4]), 1)  # Ends in my pit 3.
	assert_int(after.stores[0]).is_equal(0)
	after = S.after(_at([0, 0, 0, 0, 0, 2, 3, 4, 4, 4, 4, 4]), 5)  # Pit 7 makes 5.
	assert_int(after.stores[0]).is_equal(0)


func test_a_grand_slam_captures_nothing() -> void:
	# The opponent has only pits 6 and 7, which the move would take entirely.
	var s := _at([0, 0, 0, 0, 2, 2, 1, 2, 0, 0, 0, 0], 0, [20, 21])
	var r := S.apply(s, 5)
	var after: S.State = r[0]
	assert_int(after.stores[0]).is_equal(20)
	assert_array(Array(after.pits)).is_equal([0, 0, 0, 0, 2, 0, 2, 3, 0, 0, 0, 0])
	assert_bool((r[1] as Array).any(func(st: Array) -> bool: return st[0] == S.GRAND)).is_true()


func test_an_opponent_with_no_seeds_must_be_fed() -> void:
	var s := _at([1, 0, 4, 0, 1, 0, 0, 0, 0, 0, 0, 0], 0, [20, 22])
	assert_array(Array(S.legal_moves(s))).is_equal([2])  # Only pit 2 (4 seeds) reaches their row.
	var after := S.after(s, 2)
	assert_int(S.side_total(after, 1)).is_equal(1)


func test_no_move_can_feed_so_the_mover_takes_their_side() -> void:
	# Red (0) to move with seeds only in pit 0 (1 seed): it can't reach the top row.
	var s := _at([0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1], 1, [22, 24])
	var after := S.after(s, 11)  # Top's last seed goes into bottom pit 0; top now has none.
	assert_int(after.turn).is_equal(0)
	assert_bool(after.over).is_true()  # Bottom can't feed: it takes its side.
	assert_int(after.stores[0]).is_equal(24)
	assert_int(S.result(after)).is_equal(S.DRAW)


func test_more_than_half_wins_and_half_each_is_a_draw() -> void:
	var after := S.after(_at([0, 0, 0, 0, 0, 1, 1, 4, 4, 4, 4, 4], 0, [24, 2]), 5)  # 6 becomes 2: 26.
	assert_bool(after.over).is_true()
	assert_int(S.result(after)).is_equal(S.WIN_0)


func test_a_position_coming_round_again_ends_the_game() -> void:
	var s := _at([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1], 0, [23, 23])
	var once := S.after(s, 5)
	assert_bool(once.over).is_false()
	s.history = once.history  # The position after this move has been seen before.
	var r := S.apply(s, 5)
	var again: S.State = r[0]
	assert_bool(again.over).is_true()
	assert_bool((r[1] as Array).any(func(st: Array) -> bool: return st[0] == S.REPEAT)).is_true()
	assert_int(again.stores[0] + again.stores[1]).is_equal(48)  # Each took their own side.


func test_a_capture_clears_the_history() -> void:
	var s := _at([0, 0, 0, 4, 0, 0, 2, 1, 2, 5, 5, 5])
	s.history = PackedInt64Array([1, 2, 3])
	var after := S.after(s, 3)
	assert_int(after.history.size()).is_equal(1)  # Only the position after the capture.


func test_saving_and_loading_keeps_the_game_and_its_history() -> void:
	var s := S.after(S.after(S.new_game(S.OWARE, 0), 2), 8)
	var back := S.from_dict(JSON.parse_string(JSON.stringify(S.to_dict(s))))
	assert_str(str(back.game["id"])).is_equal("oware")
	assert_array(Array(back.pits)).is_equal(Array(s.pits))
	assert_array(Array(back.history)).is_equal(Array(s.history))


func test_random_games_end_with_every_seed_accounted_for() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for g in 200:
		var s := S.new_game(S.OWARE, g % 2)
		var guard := 0
		while not s.over and guard < 3000:
			guard += 1
			var moves := S.legal_moves(s)
			s = S.after(s, moves[rng.randi_range(0, moves.size() - 1)])
			assert_int(S.total_seeds(s)).is_equal(48)
		assert_bool(s.over).override_failure_message("game %d" % g).is_true()
		assert_int(S.result(s)).is_not_equal(S.ONGOING)
