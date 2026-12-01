extends GdUnitTestSuite
## Oware on the pits-and-seeds board (BUILD_PLAN.md G10.2, DISCUSSION.md section 37): six
## pits a side with the captured piles beside the tray, the skipped pit and chain captures
## animated to the end, the grand slam glowing on the pits it would have taken, feeding
## enforced on taps, and a repeated position pausing before the seeds go home.

const S := preload("res://games/sowing/sowing_rules.gd")
const Board := preload("res://games/sowing/board/sowing_board_view.gd")


func _board(pits: Array = [], turn := 0, stores := [0, 0]) -> Board:
	var b: Board = Board.new()
	add_child(auto_free(b))
	b.layout(Vector2(1000, 1200))
	var s := S.new_game(S.OWARE, turn)
	if not pits.is_empty():
		s.pits = PackedInt32Array(pits)
		s.stores = PackedInt32Array(stores)
		s.history = PackedInt64Array()
	b.set_state(s)
	return b


func _settle(b: Board) -> void:
	var guard := 0
	while b.busy and guard < 3000:
		b._advance(1.0 / 60.0)
		guard += 1


func _sounds(b: Board) -> Array:
	var out: Array = []
	b.played.connect(func(k: String) -> void: out.append(k))
	return out


func test_six_pits_a_side_with_the_piles_beside_the_tray() -> void:
	var b := _board()
	assert_int(b.pits_per_side()).is_equal(6)
	assert_bool(b._has_stores()).is_false()
	for i in 6:
		var opp := S.opposite(b.state, i)
		assert_float(b.pit_pos(opp).x).is_equal_approx(b.pit_pos(i).x, 0.01)
		assert_float(b.pit_pos(opp).y).is_less(b.pit_pos(i).y)
	assert_float(b.store_pos(0).y).is_greater(b.tray.end.y)  # My pile below the tray...
	assert_float(b.store_pos(1).y).is_less(b.tray.position.y)  # ...theirs above it.
	assert_bool(Rect2(Vector2.ZERO, Vector2(1000, 1200)).encloses(b.tray)).is_true()


func test_a_full_lap_settles_with_the_starting_pit_still_empty() -> void:
	var b := _board([12, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1])
	var sounds := _sounds(b)
	b._tap(0)
	_settle(b)
	assert_int(sounds.count("seed")).is_equal(12)
	assert_int(b.shown[0]).is_equal(0)
	assert_array(Array(b.shown)).is_equal(Array(b.state.pits))


func test_a_chain_capture_flies_each_pit_to_the_pile() -> void:
	var b := _board([0, 0, 0, 4, 0, 0, 2, 1, 2, 5, 5, 5])
	var sounds := _sounds(b)
	b._tap(3)
	assert_int(b.shown_stores[0]).is_equal(0)  # Not until the seeds land.
	_settle(b)
	assert_int(sounds.count("capture")).is_equal(2)
	assert_int(b.shown_stores[0]).is_equal(5)
	assert_array(Array(b.shown_stores)).is_equal(Array(b.state.stores))


func test_a_grand_slam_glows_on_the_pits_it_would_take_and_takes_nothing() -> void:
	var b := _board([0, 0, 0, 0, 2, 2, 1, 2, 0, 0, 0, 0], 0, [20, 21])
	var sounds := _sounds(b)
	b._tap(5)
	var guard := 0
	while b.busy and (b._step.is_empty() or str(b._step[0]) != S.GRAND) and guard < 500:
		b._advance(1.0 / 60.0)
		guard += 1
	assert_str(str(b._step[0])).is_equal(S.GRAND)
	assert_array(Array(b.grand_chain(int(b._step[1]), int(b._step[2])))).is_equal([7, 6])
	_settle(b)
	assert_bool(sounds.has("grand")).is_true()
	assert_bool(sounds.has("capture")).is_false()
	assert_array(Array(b.shown_stores)).is_equal([20, 21])


func test_a_pit_that_cannot_feed_an_empty_row_is_refused() -> void:
	var b := _board([1, 0, 4, 0, 1, 0, 0, 0, 0, 0, 0, 0], 0, [20, 22])
	var sounds := _sounds(b)
	b._tap(0)  # One seed can't reach their row.
	assert_bool(b.busy).is_false()
	assert_array(sounds).is_equal(["nope"])
	b._tap(2)
	assert_bool(b.busy).is_true()


func test_a_repeated_position_pauses_then_sends_each_side_home() -> void:
	var b := _board([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1], 0, [23, 23])
	var start := b.state.copy()
	start.history = S.after(start, 5).history  # The position after the move was seen before.
	b.set_state(start)
	var sounds := _sounds(b)
	b._tap(5)
	_settle(b)
	assert_bool(sounds.has("repeat")).is_true()
	assert_bool(b.state.over).is_true()
	assert_int(b.shown_stores[0] + b.shown_stores[1]).is_equal(48)
	assert_array(Array(b.shown)).is_equal([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])


func test_skipping_a_move_still_reports_its_grand_slam() -> void:
	var b := _board([0, 0, 0, 0, 2, 2, 1, 2, 0, 0, 0, 0], 0, [20, 21])
	var sounds := _sounds(b)
	b._tap(5)
	b.skip()  # Before the grand slam step has begun.
	assert_bool(sounds.has("grand")).is_true()
