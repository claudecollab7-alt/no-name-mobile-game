extends GdUnitTestSuite
## Fanorona rules (BUILD_PLAN.md G13.1, DISCUSSION.md section 40): the board and its
## diagonals, the start, approach and withdrawal along straight and diagonal lines, a row
## stopped by a gap, a step that could capture either way, compulsory capture, chains and
## their two limits, the end, the draws, and saving.

const F := preload("res://games/fanorona/fanorona_rules.gd")


## A position from a picture, top row (row 5) first: "o" light, "x" dark, "." empty.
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


## The point named like "e3".
func _p(name: String) -> int:
	return F.point("abcdefghi".find(name[0]), int(name[1]) - 1)


## The move from one named point in the direction of another next to it.
func _m(from: String, to: String, kind: int) -> int:
	var a := _p(from)
	var b := _p(to)
	for d in 8:
		if F.step(a, d) == b:
			return F.encode(a, d, kind)
	return -1


func _names(points: PackedInt32Array) -> Array:
	var out: Array = []
	for p in points:
		out.append(F.name_of(p))
	return out


func test_the_board_has_diagonals_only_at_strong_points() -> void:
	assert_bool(F.is_strong(_p("a1"))).is_true()
	assert_bool(F.is_strong(_p("e3"))).is_true()
	assert_bool(F.is_strong(_p("b1"))).is_false()
	var lines := 0
	for p in F.POINTS_COUNT:
		for d in 8:
			var q := F.step(p, d)
			if q < 0:
				continue
			lines += 1
			var diagonal := d % 2 == 1
			if diagonal:
				assert_bool(F.is_strong(p) and F.is_strong(q)).is_true()
			assert_int(F.step(q, (d + 4) % 8)).is_equal(p)  # Every line goes both ways.
	# Lines: 8 across in each of 5 rows, 4 down in each of 9 columns, and one diagonal in
	# each of the 32 small squares; each is counted from both ends.
	var across := 5 * 8
	var down := 9 * 4
	var diagonals := 32
	assert_int(lines).is_equal(2 * (across + down + diagonals))
	assert_int(F.step(_p("b1"), 1)).is_equal(-1)  # A weak point has no diagonal.
	assert_str(F.name_of(_p("i5"))).is_equal("i5")


func test_the_start_has_twenty_two_each_and_the_centre_empty() -> void:
	var s := F.new_game()
	assert_int(F.count(s, 0)).is_equal(22)
	assert_int(F.count(s, 1)).is_equal(22)
	assert_int(s.board[F.CENTRE]).is_equal(-1)
	assert_str(F.name_of(F.CENTRE)).is_equal("e3")
	var middle := ""
	for c in 9:
		var v := s.board[F.point(c, 2)]
		middle += "." if v < 0 else ("o" if v == 0 else "x")
	assert_str(middle).is_equal("xoxo.xoxo")
	for c in 9:
		assert_int(s.board[F.point(c, 0)]).is_equal(0)
		assert_int(s.board[F.point(c, 4)]).is_equal(1)
	assert_int(s.turn).is_equal(0)


func test_the_five_opening_moves_all_capture_into_the_centre() -> void:
	var s := F.new_game()
	var moves := F.legal_moves(s)
	assert_int(moves.size()).is_equal(5)
	for m in moves:
		assert_int(F.to_of(m)).is_equal(F.CENTRE)
		assert_bool(F.is_capture(m)).is_true()
	# Up the middle takes e4 and e5; the diagonals take two each; d3 can take either way.
	assert_array(_names(F.captured(s, _m("e2", "e3", F.APPROACH)))).is_equal(["e4", "e5"])
	assert_array(_names(F.captured(s, _m("f2", "e3", F.APPROACH)))).is_equal(["d4", "c5"])
	assert_array(_names(F.captured(s, _m("d2", "e3", F.APPROACH)))).is_equal(["f4", "g5"])
	assert_array(_names(F.captured(s, _m("d3", "e3", F.APPROACH)))).is_equal(["f3"])
	assert_array(_names(F.captured(s, _m("d3", "e3", F.WITHDRAWAL)))).is_equal(["c3"])
	assert_bool(moves.has(_m("d3", "e3", F.WITHDRAWAL))).is_true()


func test_approach_and_withdrawal_take_the_unbroken_row() -> void:
	var s := _pos([
		".........",
		".........",
		"o.xxx.x..",
		".........",
		".........",
	])
	# a3 steps to b3: the row c3 d3 e3 goes, and g3 stays, beyond the gap at f3.
	var m := _m("a3", "b3", F.APPROACH)
	assert_bool(F.legal_moves(s).has(m)).is_true()
	var taken := F.play(s, m)
	assert_array(_names(taken)).is_equal(["c3", "d3", "e3"])
	assert_int(s.board[_p("g3")]).is_equal(1)
	assert_int(s.turn).is_equal(1)  # Nothing more to take: the turn passes.
	# Withdrawal on a diagonal: c3 steps away from d4 to b2; d4 and e5 go.
	s = _pos([
		"....x....",
		"...x.....",
		"..o......",
		".........",
		"........x",
	])
	m = _m("c3", "b2", F.WITHDRAWAL)
	assert_bool(F.legal_moves(s).has(m)).is_true()
	assert_array(_names(F.play(s, m))).is_equal(["d4", "e5"])


func test_capturing_is_compulsory() -> void:
	var s := _pos([
		".........",
		".........",
		"..ox.....",
		".........",
		"o........",
	])
	# c3 can take d3 by withdrawing to b3; the piece on a1 may not just step.
	var moves := F.legal_moves(s)
	assert_bool(F.must_capture(s)).is_true()
	for m in moves:
		assert_bool(F.is_capture(m)).is_true()
	assert_bool(moves.has(_m("a1", "b1", F.PLAIN))).is_false()
	# With no capture anywhere, plain steps are the moves.
	s = _pos([
		"x........",
		".........",
		".........",
		".........",
		"o........",
	])
	assert_bool(F.must_capture(s)).is_false()
	assert_array(Array(F.legal_moves(s))).contains([_m("a1", "b1", F.PLAIN), _m("a1", "a2", F.PLAIN), _m("a1", "b2", F.PLAIN)])


## Light c2, dark b2 behind it and f2 and d4 ahead, with gaps: c2 stepping right to d2
## withdraws from b2, and from d2 the chain can go on.
const CHAIN := [
	".........",
	"...x.....",
	".........",
	".xo..x...",
	".........",
]


func test_a_chain_goes_on_with_the_same_piece_but_never_the_same_way_twice() -> void:
	var s := _pos(CHAIN)
	assert_array(_names(F.play(s, _m("c2", "d2", F.WITHDRAWAL)))).is_equal(["b2"])
	assert_int(s.turn).is_equal(0)  # The chain can go on.
	assert_int(s.chain).is_equal(_p("d2"))
	var moves := F.legal_moves(s)
	# d2 on to e2 would approach f2, but it is right again, the way it just went.
	assert_bool(moves.has(_m("d2", "e2", F.APPROACH))).is_false()
	assert_bool(moves.has(_m("d2", "d3", F.APPROACH))).is_true()
	assert_bool(moves.has(F.STOP)).is_true()
	for m in moves:
		if m != F.STOP:
			assert_int(F.from_of(m)).is_equal(_p("d2"))  # Only the chain's piece.
	# The same capture is fine at the start of a turn, with no chain going on.
	var fresh := _pos([
		".........",
		".........",
		".........",
		"...o.x...",
		".........",
	])
	assert_bool(F.legal_moves(fresh).has(_m("d2", "e2", F.APPROACH))).is_true()
	# Going on: d2 up to d3 takes d4. From d3 nothing more: the turn passes.
	assert_array(_names(F.play(s, _m("d2", "d3", F.APPROACH)))).is_equal(["d4"])
	assert_int(s.turn).is_equal(1)
	assert_int(s.chain).is_equal(-1)
	assert_int(s.board[_p("f2")]).is_equal(1)


func test_stop_ends_a_chain_early() -> void:
	var s := _pos(CHAIN)
	F.play(s, _m("c2", "d2", F.WITHDRAWAL))
	F.play(s, F.STOP)
	assert_int(s.turn).is_equal(1)
	assert_int(s.board[_p("d4")]).is_equal(1)  # Not taken.
	assert_int(s.chain).is_equal(-1)
	assert_int(s.quiet).is_equal(0)  # Something was captured this turn.


func test_a_chain_never_lands_where_it_has_been() -> void:
	# c2 can take either way going right to d2: e2 by approach or b2 by withdrawal.
	var s := _pos([
		".........",
		".........",
		".........",
		".xo.x....",
		".........",
	])
	var moves := F.legal_moves(s)
	assert_bool(moves.has(_m("c2", "d2", F.APPROACH))).is_true()
	assert_bool(moves.has(_m("c2", "d2", F.WITHDRAWAL))).is_true()
	F.play(s, _m("c2", "d2", F.WITHDRAWAL))
	assert_int(s.board[_p("e2")]).is_equal(1)  # Only the chosen row goes.
	# Back left to c2 would withdraw from e2, but c2 is where the piece started: barred,
	# and nothing else captures, so the turn passes.
	assert_int(s.turn).is_equal(1)
	assert_int(s.chain).is_equal(-1)


func test_taking_the_last_piece_wins() -> void:
	var s := _pos([
		".........",
		".........",
		".........",
		"..o.x....",
		".........",
	])
	F.play(s, _m("c2", "d2", F.APPROACH))
	assert_int(F.result(s)).is_equal(F.WIN_0)
	assert_str(s.reason).is_equal(F.PIECES_LEFT)
	assert_array(Array(F.legal_moves(s))).is_empty()


func test_no_move_on_your_turn_loses() -> void:
	# Dark's only piece, a5, has b5, a4 and b4 next to it, all light, so it can't step.
	# c3 is filled too, so light has no capture (b4 can't withdraw from a5 to c3).
	var s := _pos([
		"xoo......",
		"oo.......",
		"o.o......",
		".........",
		"........o",
	])
	# Light plays a plain step far away (i1 to h1); then dark has no move.
	assert_bool(F.must_capture(s)).is_false()
	F.play(s, _m("i1", "h1", F.PLAIN))
	assert_int(F.result(s)).is_equal(F.WIN_0)
	assert_str(s.reason).is_equal(F.BLOCKED)


func test_a_third_repeat_and_fifty_quiet_turns_each_are_draws() -> void:
	var s := _pos([
		"x........",
		".........",
		".........",
		".........",
		"........o",
	])
	# The two pieces step out and back: the start position comes round again every four
	# turns; the third time is a draw.
	var shuttle := [_m("i1", "h1", F.PLAIN), _m("a5", "b5", F.PLAIN), _m("h1", "i1", F.PLAIN), _m("b5", "a5", F.PLAIN)]
	var n := 0
	while not F.is_over(s):
		F.play(s, shuttle[n % 4])
		n += 1
	assert_int(F.result(s)).is_equal(F.DRAW)
	assert_str(s.reason).is_equal(F.REPEAT)
	assert_int(n).is_equal(8)
	# Quiet: 100 turns with nothing taken.
	s = _pos([
		"x........",
		".........",
		".........",
		".........",
		"........o",
	])
	s.quiet = F.QUIET_LIMIT - 1
	F.play(s, _m("i1", "h1", F.PLAIN))
	assert_int(F.result(s)).is_equal(F.DRAW)
	assert_str(s.reason).is_equal(F.QUIET)


func test_saving_keeps_a_chain_in_progress() -> void:
	var s := _pos(CHAIN)
	F.play(s, _m("c2", "d2", F.WITHDRAWAL))
	var back := F.from_dict(JSON.parse_string(JSON.stringify(F.to_dict(s))))
	assert_str(F.key(back)).is_equal(F.key(s))
	assert_int(back.chain).is_equal(s.chain)
	assert_array(Array(back.visited)).is_equal(Array(s.visited))
	assert_int(back.last_dir).is_equal(s.last_dir)
	assert_bool(back.took).is_true()
	assert_array(Array(F.legal_moves(back))).is_equal(Array(F.legal_moves(s)))


func test_random_games_always_end_and_never_add_pieces() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var ends := {}
	for g in 40:
		var s := F.new_game()
		var pieces := 44
		var steps := 0
		while not F.is_over(s) and steps < 5000:
			var moves := F.legal_moves(s)
			assert_bool(moves.is_empty()).is_false()
			var m := moves[rng.randi_range(0, moves.size() - 1)]
			var mover := s.turn
			var taken := F.play(s, m)
			for p in taken:
				assert_int(s.board[p]).is_equal(-1)
			var now := F.count(s, 0) + F.count(s, 1)
			assert_int(now).is_equal(pieces - taken.size())
			pieces = now
			if s.chain >= 0:
				assert_int(s.turn).is_equal(mover)  # A chain keeps the turn.
			steps += 1
		assert_bool(F.is_over(s)).override_failure_message("game %d did not end" % g).is_true()
		ends[s.reason] = int(ends.get(s.reason, 0)) + 1
	assert_bool(ends.has(F.PIECES_LEFT)).override_failure_message(str(ends)).is_true()
