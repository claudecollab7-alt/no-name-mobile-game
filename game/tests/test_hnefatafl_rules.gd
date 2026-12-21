extends GdUnitTestSuite
## Hnefatafl rules on both boards (BUILD_PLAN.md G14.1, DISCUSSION.md section 41): the
## starts, sliding and the special squares, sandwiches, both ways of taking the king, the
## shieldwall, the ring, the exit fort (the diagrams in the Copenhagen rules among them,
## and forts attacked at random), no move, repeating, draws, saving and random games.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")


## A position drawn top row first: "x" attackers, "o" defenders, "k" the king.
func _pos(rows: Array, turn := H.ATTACKERS) -> H.State:
	var size := rows.size()
	var s := H.new_game(size)
	for i in size:
		var line: String = rows[i]
		assert_int(line.length()).is_equal(size)
		for col in size:
			s.board[Grid.cell(size, col, size - 1 - i)] = {"x": H.ATTACKER, "o": H.DEFENDER, "k": H.KING}.get(line[col], H.EMPTY)
	return _ready_to_play(s, turn)


## An empty board of `size` with pieces put on it: "x a4", "k d1" and so on.
func _place(size: int, pieces: Array, turn := H.ATTACKERS) -> H.State:
	var s := H.new_game(size)
	s.board.fill(H.EMPTY)
	for p: String in pieces:
		s.board[_c(size, p.substr(2))] = {"x": H.ATTACKER, "o": H.DEFENDER, "k": H.KING}[p[0]]
	return _ready_to_play(s, turn)


func _ready_to_play(s: H.State, turn: int) -> H.State:
	s.turn = turn
	s.moves_played = 20
	s.history = PackedStringArray([H.key(s)])
	return s


func _c(size: int, name: String) -> int:
	return Grid.cell(size, "abcdefghijk".find(name[0]), int(name.substr(1)) - 1)


func _m(size: int, from: String, to: String) -> int:
	return H.encode(size, _c(size, from), _c(size, to))


## Plays a move, checking it is legal, and gives the names of the pieces taken, sorted.
func _play(s: H.State, from: String, to: String) -> Array:
	var m := _m(s.size, from, to)
	assert_bool(H.is_legal(s, m)).override_failure_message("%s-%s is not legal" % [from, to]).is_true()
	assert_bool(H.legal_moves(s).has(m)).is_true()
	return _names(s.size, H.play(s, m))


func _names(size: int, cells: PackedInt32Array) -> Array:
	var out: Array = []
	for c in cells:
		out.append(H.name_of(size, c))
	out.sort()
	return out


# ---------- The boards ----------

func test_the_starts_match_the_rule_sheets() -> void:
	for want: Array in [[11, 24, 12], [7, 8, 4]]:
		var s := H.new_game(want[0])
		assert_int(H.count(s, H.ATTACKER)).is_equal(want[1])
		assert_int(H.count(s, H.DEFENDER)).is_equal(want[2])
		assert_int(H.count(s, H.KING)).is_equal(1)
		assert_int(H.king_cell(s)).is_equal(H.throne(s.size))
		assert_int(s.turn).is_equal(H.ATTACKERS)
		assert_bool(H.is_ringed(s) or H.is_fort(s)).is_false()
		# The same from all four sides.
		for c in s.board.size():
			var turned := Grid.cell(s.size, s.size - 1 - c / s.size, c % s.size)
			assert_int(s.board[turned]).is_equal(s.board[c])
	assert_str(H.name_of(11, H.throne(11))).is_equal("f6")
	assert_str(H.name_of(7, H.throne(7))).is_equal("d4")
	assert_int(H.legal_moves(H.new_game(11)).size()).is_equal(116)
	assert_int(H.legal_moves(H.new_game(7)).size()).is_equal(40)


func test_pieces_slide_like_rooks_and_only_the_king_stops_on_special_squares() -> void:
	var s := _place(7, ["x a4", "o b1", "k g6"])
	# Along the row, over the empty throne but not on to it; up the column, not into the corner.
	assert_array(_names(7, H.targets_from(s, _c(7, "a4")))).is_equal(["a2", "a3", "a5", "a6", "b4", "c4", "e4", "f4", "g4"])
	# A defender can't enter a corner either; the king can.
	assert_array(_names(7, H.targets_from(s, _c(7, "b1")))).is_equal(["b2", "b3", "b4", "b5", "b6", "b7", "c1", "d1", "e1", "f1"])
	assert_bool(_names(7, H.targets_from(s, _c(7, "g6"))).has("g7")).is_true()
	# He can go back to the throne too.
	s = _place(7, ["x a6", "k d1"])
	assert_bool(_names(7, H.targets_from(s, _c(7, "d1"))).has("d4")).is_true()
	# Nothing jumps, and nobody crosses the throne while the king is on it.
	s = _place(7, ["x a4", "k d4", "o d6"])
	assert_array(_names(7, H.targets_from(s, _c(7, "a4")))).is_equal(["a2", "a3", "a5", "a6", "b4", "c4"])
	assert_array(_names(7, H.targets_from(s, _c(7, "d6")))).is_equal(["a6", "b6", "c6", "d5", "d7", "e6", "f6", "g6"])
	# Only the side to move may move, and only a piece.
	assert_bool(H.is_legal(s, _m(7, "d6", "d7"))).is_false()
	assert_bool(H.is_legal(s, _m(7, "b2", "b3"))).is_false()
	assert_bool(H.is_legal(s, _m(7, "a4", "b5"))).is_false()


# ---------- Sandwiches ----------

func test_one_move_can_take_three_pieces() -> void:
	for size: int in H.SIZES:
		var s := _place(size, ["x a3", "o b3", "o c4", "o d3", "x c5", "x e3", "x c1", "k f6"])
		assert_array(_play(s, "c1", "c3")).is_equal(["b3", "c4", "d3"])
		assert_int(H.count(s, H.DEFENDER)).is_equal(0)
		# Two in a row are not taken.
		s = _place(size, ["x a3", "o b3", "o c3", "x d1", "k f6"])
		assert_array(_play(s, "d1", "d3")).is_equal([])


func test_moving_in_between_is_safe_and_so_is_a_diagonal() -> void:
	for size: int in H.SIZES:
		var s := _place(size, ["o b3", "o d3", "x c1", "k f6"])
		assert_array(_play(s, "c1", "c3")).is_equal([])
		assert_int(s.board[_c(size, "c3")]).is_equal(H.ATTACKER)
		# It stays safe when the other side plays elsewhere.
		assert_array(_play(s, "f6", "f5")).is_equal([])
		s = _place(size, ["x b4", "o c3", "x d1", "k f6"])
		assert_array(_play(s, "d1", "d2")).is_equal([])


func test_the_king_helps_to_capture() -> void:
	for size: int in H.SIZES:
		var s := _place(size, ["k b6", "x b2", "o b1", "x f5"], H.KINGS_SIDE)
		assert_array(_play(s, "b6", "b3")).is_equal(["b2"])
		s = _place(size, ["k b3", "x b2", "o e1", "x f5"], H.KINGS_SIDE)
		assert_array(_play(s, "e1", "b1")).is_equal(["b2"])


func test_a_corner_and_the_throne_stand_in_for_an_enemy() -> void:
	# A corner, against either side.
	var s := _place(11, ["o b1", "x c5", "k h8"])
	assert_array(_play(s, "c5", "c1")).is_equal(["b1"])
	s = _place(11, ["x a10", "o c9", "k h8", "x j3"], H.KINGS_SIDE)
	assert_array(_play(s, "c9", "a9")).is_equal(["a10"])
	# The edge doesn't.
	s = _place(11, ["o a5", "x c4", "k h8"])
	assert_array(_play(s, "c4", "c5")).is_equal([])
	assert_array(_play(s, "h8", "h7")).is_equal([])
	assert_array(_play(s, "c5", "b5")).is_equal([])
	# The empty throne, against either side.
	s = _place(11, ["o f5", "x a4", "k h8"])
	assert_array(_play(s, "a4", "f4")).is_equal(["f5"])
	s = _place(11, ["x f5", "o a4", "k h8", "x j3"], H.KINGS_SIDE)
	assert_array(_play(s, "a4", "f4")).is_equal(["f5"])
	# With the king on it: against attackers (he is an enemy), not against defenders.
	s = _place(11, ["x f5", "o a4", "k f6", "x j3"], H.KINGS_SIDE)
	assert_array(_play(s, "a4", "f4")).is_equal(["f5"])
	s = _place(11, ["o f5", "x a4", "k f6"])
	assert_array(_play(s, "a4", "f4")).is_equal([])
	# The same on the small board.
	s = _place(7, ["o d3", "x a2", "k f6"])
	assert_array(_play(s, "a2", "d2")).is_equal(["d3"])
	s = _place(7, ["o d3", "x a2", "k d4"])
	assert_array(_play(s, "a2", "d2")).is_equal([])


# ---------- Taking the king ----------

func test_on_eleven_the_king_is_taken_from_four_sides() -> void:
	# Out in the open: three are not enough, four are.
	var s := _place(11, ["k d4", "x c4", "x e4", "x d9", "x h3", "o j9"])
	_play(s, "d9", "d5")
	assert_int(H.result(s)).is_equal(H.ONGOING)
	_play(s, "j9", "j8")
	_play(s, "h3", "d3")
	assert_int(H.result(s)).is_equal(H.WIN_0)
	assert_str(s.reason).is_equal(H.KING_TAKEN)
	assert_int(s.board[_c(11, "d4")]).is_equal(H.KING)  # He stays for the last picture.
	# On the throne: four.
	s = _place(11, ["k f6", "x e6", "x g6", "x f7", "x a5", "o j9"])
	_play(s, "a5", "f5")
	assert_str(s.reason).is_equal(H.KING_TAKEN)
	# Beside the throne: the three other sides.
	s = _place(11, ["k f5", "x e5", "x g5", "x a4", "o j9"])
	_play(s, "a4", "f4")
	assert_str(s.reason).is_equal(H.KING_TAKEN)
	# With a defender on one side: not taken.
	s = _place(11, ["k d4", "x c4", "x e4", "o d5", "x h3", "o j9"])
	_play(s, "h3", "d3")
	assert_int(H.result(s)).is_equal(H.ONGOING)


func test_on_eleven_the_king_is_never_taken_on_the_edge() -> void:
	var s := _place(11, ["k e1", "x d1", "x f1", "x e7", "o h4"])
	_play(s, "e7", "e2")
	assert_int(H.result(s)).is_equal(H.ONGOING)
	s = _place(11, ["k b1", "x c1", "x b7", "o h4"])  # Beside a corner.
	_play(s, "b7", "b2")
	assert_int(H.result(s)).is_equal(H.ONGOING)


func test_the_king_can_step_into_a_trap_without_being_taken() -> void:
	# Off the throne, between three attackers: they didn't close it.
	var s := _place(11, ["k f6", "x e5", "x g5", "x f4", "x a9", "o j9"], H.KINGS_SIDE)
	_play(s, "f6", "f5")
	assert_int(H.result(s)).is_equal(H.ONGOING)
	_play(s, "a9", "a8")  # A move elsewhere doesn't take him either.
	assert_int(H.result(s)).is_equal(H.ONGOING)
	s = _place(7, ["x b3", "x d3", "k c6", "x g2", "o f6"], H.KINGS_SIDE)
	_play(s, "c6", "c3")
	assert_int(H.result(s)).is_equal(H.ONGOING)


func test_on_seven_the_king_is_taken_like_any_piece_except_on_the_throne() -> void:
	# Between two attackers.
	var s := _place(7, ["k c3", "x b3", "x d7", "o f6"])
	_play(s, "d7", "d3")
	assert_str(s.reason).is_equal(H.KING_TAKEN)
	# On the edge too, and against a corner.
	s = _place(7, ["k c1", "x b1", "x d3", "o f6"])
	_play(s, "d3", "d1")
	assert_str(s.reason).is_equal(H.KING_TAKEN)
	s = _place(7, ["k b1", "x c3", "o f6"])
	_play(s, "c3", "c1")
	assert_str(s.reason).is_equal(H.KING_TAKEN)
	# Beside the throne two will do, but the throne itself is no help to them.
	s = _place(7, ["k d3", "x c3", "x e7", "o f6"])
	_play(s, "e7", "e3")
	assert_str(s.reason).is_equal(H.KING_TAKEN)
	s = _place(7, ["k d3", "x a2", "o f6"])
	_play(s, "a2", "d2")
	assert_int(H.result(s)).is_equal(H.ONGOING)
	# On the throne it takes four.
	s = _place(7, ["k d4", "x c4", "x e4", "x a5", "x a3", "o f6"])
	_play(s, "a5", "d5")
	assert_int(H.result(s)).is_equal(H.ONGOING)
	_play(s, "f6", "f5")
	_play(s, "a3", "d3")
	assert_str(s.reason).is_equal(H.KING_TAKEN)


# ---------- The shieldwall ----------

func test_a_shieldwall_takes_a_row_on_the_edge() -> void:
	# The two diagrams in the rules: closed by a piece, and by a corner.
	var s := _place(11, ["x d1", "x e1", "x f1", "o d2", "o e2", "o f2", "o g1", "o c3", "k h8", "x a5"], H.KINGS_SIDE)
	assert_array(_play(s, "c3", "c1")).is_equal(["d1", "e1", "f1"])
	s = _place(11, ["o i1", "o j1", "x i2", "x j2", "x f1", "k h8"])
	assert_array(_play(s, "f1", "h1")).is_equal(["i1", "j1"])
	# Up the side of the board, and along the top.
	s = _place(11, ["o a4", "o a5", "x b4", "x b5", "x a3", "x d6", "k h8"])
	assert_array(_play(s, "d6", "a6")).is_equal(["a4", "a5"])
	s = _place(11, ["o d11", "o e11", "x d10", "x e10", "x c11", "x f7", "k h8"])
	assert_array(_play(s, "f7", "f11")).is_equal(["d11", "e11"])


func test_a_shieldwall_needs_every_front_and_a_move_that_closes_an_end() -> void:
	# A gap in the wall.
	var s := _place(11, ["o d1", "o e1", "o f1", "x d2", "x f2", "x g1", "x c3", "k h8"])
	assert_array(_play(s, "c3", "c1")).is_equal([])
	# The far end open.
	s = _place(11, ["o d1", "o e1", "x d2", "x e2", "x c3", "k h8"])
	assert_array(_play(s, "c3", "c1")).is_equal([])
	# The wall completed last: that isn't closing an end.
	s = _place(11, ["o d1", "o e1", "x d2", "x c1", "x f1", "x e5", "k h8"])
	assert_array(_play(s, "e5", "e2")).is_equal([])
	# Not off the edge, and not on the small board.
	s = _place(11, ["o d2", "o e2", "x d3", "x e3", "x f2", "x c5", "k h8"])
	assert_array(_play(s, "c5", "c2")).is_equal([])
	s = _place(7, ["o c1", "o d1", "x c2", "x d2", "x e1", "x b4", "k f6"])
	assert_array(_play(s, "b4", "b1")).is_equal([])


func test_a_shieldwall_takes_the_defenders_beside_the_king_but_not_him() -> void:
	var s := _place(11, ["o d1", "k e1", "o f1", "x d2", "x e2", "x f2", "x g1", "x c5", "o h8"])
	assert_array(_play(s, "c5", "c1")).is_equal(["d1", "f1"])
	assert_int(H.result(s)).is_equal(H.ONGOING)
	# The king can hold the wall, or close the end himself.
	s = _place(11, ["x d1", "x e1", "k d2", "o e2", "o f1", "o c4", "x a8"], H.KINGS_SIDE)
	assert_array(_play(s, "c4", "c1")).is_equal(["d1", "e1"])
	s = _place(11, ["x d1", "x e1", "o d2", "o e2", "o f1", "k c4", "x a8"], H.KINGS_SIDE)
	assert_array(_play(s, "c4", "c1")).is_equal(["d1", "e1"])


# ---------- Winning ----------

func test_the_king_wins_in_a_corner_but_not_on_the_edge() -> void:
	for size: int in H.SIZES:
		var s := _place(size, ["k c3", "x f5", "x e7"], H.KINGS_SIDE)
		_play(s, "c3", "c1")
		assert_int(H.result(s)).is_equal(H.ONGOING)
		_play(s, "f5", "e5")
		_play(s, "c1", "a1")
		assert_int(H.result(s)).is_equal(H.WIN_1)
		assert_str(s.reason).is_equal(H.ESCAPED)
		assert_bool(H.legal_moves(s).is_empty()).is_true()


## The ring in the Copenhagen rules.
const RING := [
	"...........",
	"...xxx.....",
	"..x.o.xx...",
	".x.o.o..x..",
	"x..o..o.x..",
	"x..o...ox..",
	".x..ok...x.",
	".x.o..o..x.",
	"..x..o..x..",
	"...xxx.x...",
	"......x....",
]


func test_a_ring_round_the_king_and_every_defender_wins() -> void:
	var s := _pos(RING)
	assert_bool(H.is_ringed(s)).is_true()
	# Open it at the bottom, then close it again.
	s.board[_c(11, "g1")] = H.EMPTY
	s.board[_c(11, "b1")] = H.ATTACKER
	assert_bool(H.is_ringed(s)).is_false()
	_play(s, "b1", "g1")
	assert_int(H.result(s)).is_equal(H.WIN_0)
	assert_str(s.reason).is_equal(H.RING)
	# One defender left outside, and it isn't a ring.
	s = _pos(RING)
	s.board[_c(11, "j10")] = H.DEFENDER
	assert_bool(H.is_ringed(s)).is_false()
	# The one in the Brandubh sheet, closed from the left.
	s = _pos([
		".......",
		"...xx..",
		"x..o.x.",
		"..xkox.",
		"...xx..",
		".......",
		".......",
	])
	assert_bool(H.is_ringed(s)).is_false()
	_play(s, "a5", "c5")
	assert_str(s.reason).is_equal(H.RING)


func test_the_edge_is_no_part_of_a_ring() -> void:
	# Shut in against the edge: not a ring, and the game goes on.
	var s := _pos([
		".......",
		".......",
		".......",
		".......",
		"..xx...",
		"x.o.x..",
		"..k.x..",
	])
	_play(s, "a2", "b2")
	assert_bool(H.is_ringed(s)).is_false()
	assert_int(H.result(s)).is_equal(H.ONGOING)


# ---------- The exit fort ----------

## A position on 11 x 11 with these five rows at the bottom (row 5 first) and one
## attacker far away at the top.
func _fort(rows: Array) -> H.State:
	var top: Array = ["........x..", "...........", "...........", "...........", "...........", "..........."]
	return _pos(top + rows)


func test_the_forts_in_the_rules_are_forts() -> void:
	for rows: Array in [
		["...........", "...........", "...........", "....oo.....", "...ok.o...."],
		["...........", "...........", "....oo.....", "....o.o....", "....oko...."],
		# Two more: a wide one, and one in the corner.
		["...........", "...........", "....ooo....", "...o...o...", "...ok..o..."],
		["...........", "...........", "o..........", "ooo........", ".k.o......."],
	]:
		assert_bool(H.is_fort(_fort(rows))).override_failure_message(str(rows)).is_true()
	# Reached by a move, it wins.
	var s := _fort(["...........", "...........", "...........", "....o......", "...ok.o...."])
	s.board[_c(11, "f8")] = H.DEFENDER
	s.turn = H.KINGS_SIDE
	assert_bool(H.is_fort(s)).is_false()
	_play(s, "f8", "f2")
	assert_int(H.result(s)).is_equal(H.WIN_1)
	assert_str(s.reason).is_equal(H.FORT)


func test_what_is_not_a_fort() -> void:
	var nots := {
		"the king can't move": ["...........", "...........", "...........", "....o......", "...oko....."],
		"the king is off the edge": ["...........", "....oo.....", "...ok.o....", "....oo.....", "..........."],
		"a gap in the wall": ["...........", "...........", "...........", "....o......", "...ok.o...."],
		"an attacker inside": ["...........", "...........", "....ooo....", "...o..xo...", "...ok..o..."],
		# The second fort without its extra piece: f3 can be taken from e3 and g3.
		"a wall piece can be taken": ["...........", "...........", ".....o.....", "....o.o....", "....oko...."],
		# The corner fort without its extra piece: a2 can be taken from a3 against the corner.
		"a corner inside is still hostile": ["...........", "...........", "...........", "ooo........", ".k.o......."],
	}
	for why: String in nots:
		assert_bool(H.is_fort(_fort(nots[why]))).override_failure_message(why).is_false()
	# No forts on the small board: the game goes on.
	var s := _place(7, ["o b1", "k c1", "o c2", "o d5", "o e1", "x g5"], H.KINGS_SIDE)
	_play(s, "d5", "d2")
	assert_int(H.result(s)).is_equal(H.ONGOING)


## No fort the rules accept may ever fall. The attackers get more pieces than a game has
## and move every turn, taking what they can, while the king's side does nothing; the
## king's room must stay exactly as it was.
func test_accepted_forts_never_fall() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1914
	var forts := 0
	var tries := 0
	var taken := 0
	while forts < 40 and tries < 40000:
		tries += 1
		var s := H.new_game(11)
		s.board.fill(H.EMPTY)
		var king := rng.randi_range(1, 9)
		s.board[king] = H.KING
		for i in rng.randi_range(4, 10):
			var c := Grid.cell(11, clampi(king + rng.randi_range(-3, 3), 0, 10), rng.randi_range(0, 2))
			if s.board[c] == H.EMPTY and not H.is_corner(11, c):
				s.board[c] = H.DEFENDER
		if not H.is_fort(s):
			continue
		forts += 1
		var picture := H.key(s)
		var room := _room(s)
		for i in 45:
			var c := Grid.cell(11, rng.randi_range(0, 10), rng.randi_range(0, 7))
			if s.board[c] == H.EMPTY and not room.has(c) and not H.is_special(11, c):
				s.board[c] = H.ATTACKER
		for turn in 60:
			s.turn = H.ATTACKERS
			s.outcome = H.ONGOING
			s.history.clear()
			s.quiet = 0
			var moves := H.legal_moves(s)
			if moves.is_empty():
				break
			var m := moves[rng.randi_range(0, moves.size() - 1)]
			for look in 5:
				var other := moves[rng.randi_range(0, moves.size() - 1)]
				if not H.play(s.copy(), other).is_empty():
					m = other
			taken += H.play(s, m).size()
			assert_str(s.reason).is_not_equal(H.KING_TAKEN)
			if _room(s) != room:
				fail("the fort fell: " + picture)
				return
	assert_int(forts).is_equal(40)
	assert_int(taken).is_greater(0)  # The attack was a real one: loose pieces outside fell.


## The squares the king could walk to, his own included, sorted.
func _room(s: H.State) -> Array:
	var next := H.neighbours(s.size)
	var out: Array = [H.king_cell(s)]
	var i := 0
	while i < out.size():
		for d in 4:
			var n: int = next[int(out[i]) * 4 + d]
			if n >= 0 and s.board[n] == H.EMPTY and not out.has(n):
				out.append(n)
		i += 1
	out.sort()
	return out


# ---------- No move, repeating, draws ----------

func test_a_player_with_no_move_loses() -> void:
	# The attackers' last piece is shut in beside the corner.
	var s := _place(7, ["x a2", "o a3", "k e5", "o b6"], H.KINGS_SIDE)
	assert_array(_play(s, "b6", "b2")).is_equal([])
	assert_int(H.result(s)).is_equal(H.WIN_1)
	assert_str(s.reason).is_equal(H.BLOCKED)
	# The king alone on the edge, shut in on 11 x 11, where he can't be taken.
	s = _place(11, ["k e1", "x d1", "x f1", "x e7"])
	_play(s, "e7", "e2")
	assert_int(H.result(s)).is_equal(H.WIN_0)
	assert_str(s.reason).is_equal(H.BLOCKED)


func test_the_third_time_a_position_comes_up_the_kings_side_loses_and_is_warned() -> void:
	var attack := [["e5", "e6"], ["e6", "e5"]]
	var defend := [["c3", "c4"], ["c4", "c3"]]
	for size: int in H.SIZES:
		for first in 2:  # The attackers or the king's side start the to and fro.
			var s := _place(size, ["k c3", "x e5", "o f2"], first)
			var last := 7
			for i in last + 1:
				var pair: Array = attack if s.turn == H.ATTACKERS else defend
				var mv: Array = pair[(i / 2) % 2]
				# Whoever makes the last move, the king's side is warned on its own move before.
				var warned := H.risks_repeat(s, _m(size, mv[0], mv[1]))
				if s.turn == H.KINGS_SIDE:
					assert_bool(warned).override_failure_message("first %d, move %d" % [first, i]).is_equal(i >= last - 1)
				_play(s, mv[0], mv[1])
				if i < last:
					assert_int(H.result(s)).is_equal(H.ONGOING)
			assert_int(H.result(s)).is_equal(H.WIN_0)
			assert_str(s.reason).is_equal(H.REPEAT)


func test_fifty_turns_each_with_nothing_taken_is_a_draw() -> void:
	var s := _place(11, ["k c3", "x h5", "o b1", "x e3"])
	s.quiet = H.QUIET_LIMIT - 1
	_play(s, "h5", "h6")
	assert_int(H.result(s)).is_equal(H.DRAW)
	assert_str(s.reason).is_equal(H.QUIET)
	# A capture starts the count again.
	s = _place(11, ["k h8", "o b3", "x c5", "x a3"])
	s.quiet = H.QUIET_LIMIT - 1
	assert_array(_play(s, "c5", "c3")).is_equal(["b3"])
	assert_int(s.quiet).is_equal(0)
	assert_int(H.result(s)).is_equal(H.ONGOING)


# ---------- Saving, and whole games ----------

func test_saving_and_loading_keeps_everything() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for size: int in H.SIZES:
		var s := H.new_game(size)
		for i in 9:
			var moves := H.legal_moves(s)
			H.play(s, moves[rng.randi_range(0, moves.size() - 1)])
		var back := H.from_dict(JSON.parse_string(JSON.stringify(H.to_dict(s))))
		assert_dict(H.to_dict(back)).is_equal(H.to_dict(s))
		assert_array(Array(H.legal_moves(back))).is_equal(Array(H.legal_moves(s)))
	assert_int(H.from_dict({}).size).is_equal(11)  # Nothing saved: a new game.
	assert_int(H.from_dict({"size": 9, "board": "x"}).board.size()).is_equal(121)


func test_random_games_always_end_and_keep_the_rules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for size: int in H.SIZES:
		var ends := {}
		for g in 60 if size == 7 else 20:
			var s := H.new_game(size)
			var pieces := s.board.size() - H.count(s, H.EMPTY)
			while not H.is_over(s) and s.moves_played < 4000:
				var moves := H.legal_moves(s)
				assert_bool(moves.is_empty()).is_false()
				var mover := s.turn
				var taken := H.play(s, moves[rng.randi_range(0, moves.size() - 1)])
				var now := s.board.size() - H.count(s, H.EMPTY)
				assert_int(now).is_equal(pieces - taken.size())
				pieces = now
				assert_int(s.turn).is_equal(1 - mover)
				assert_int(H.count(s, H.KING)).is_equal(1)
				for c: int in [0, size - 1, size * (size - 1), size * size - 1, H.throne(size)]:
					assert_bool(s.board[c] in [H.EMPTY, H.KING]).is_true()
			assert_bool(H.is_over(s)).is_true()
			ends[s.reason] = int(ends.get(s.reason, 0)) + 1
		print("random games on %d x %d: %s" % [size, size, ends])
		assert_bool(ends.has(H.ESCAPED)).override_failure_message(str(ends)).is_true()
