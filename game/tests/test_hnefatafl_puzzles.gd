extends GdUnitTestSuite
## Hnefatafl puzzles (BUILD_PLAN.md G14.7): every one has exactly one right first move and
## no quicker win (proven by the puzzle search, and again on the plain game rules for the
## one-move puzzles and some two-move ones), each board has its own list, easiest first,
## the page card and puzzle screen work through it in order, a wrong move costs a try, the
## answer is ringed, and a longer win is played out against the toughest defence.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const PuzzleScreen := preload("res://shell/screens/hnefatafl_puzzle_screen.gd")
const GamePage := preload("res://shell/screens/hnefatafl_game_page.gd")
const IDS := ["hnefatafl7", "hnefatafl11"]

var app: Node
var _saved := {}


func before_test() -> void:
	for id: String in IDS:
		_saved[id] = (Store.puzzles_solved(id) as Array).duplicate()
		Store.data["games"][id]["tutorial_offered"] = true
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	for id: String in IDS:
		Store.data["games"][id]["puzzles_solved"] = _saved[id]
	Store.save_data()


func _top() -> Node:
	return app._stack[-1] if not app._stack.is_empty() else null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _texts(root: Node) -> Array:
	var out: Array = []
	for l in root.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


## Waits until `done` is true (up to `ms`).
func _until(done: Callable, ms := 15000) -> bool:
	var stop := Time.get_ticks_msec() + ms
	while not done.call() and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
	return done.call()


## Plays a move by tapping the piece and then its square, as a player would.
func _tap_move(screen: Node, m: int) -> void:
	var board: Node = screen.board
	var size: int = board.state.size
	board._tap(H.from_of(size, m))
	board._tap(H.to_of(size, m))
	board.skip()


func _first(list: Array, turn: int, n: int) -> Dictionary:
	for p: Dictionary in list:
		if int(p["turn"]) == turn and int(p["n"]) == n:
			return p
	return {}


## On the plain rules: does the side to move in `s` win with one move?
func _plain_wins_now(s: H.State) -> bool:
	for m in H.legal_moves(s):
		if HnefataflPuzzles.has_won(H.after(s, m), s.turn):
			return true
	return false


## On the plain rules: with `me` having just moved, is every reply met by a win at once?
func _plain_holds(s: H.State, me: int) -> bool:
	if H.is_over(s):
		return HnefataflPuzzles.has_won(s, me)
	for r in H.legal_moves(s):
		var a := H.after(s, r)
		if H.is_over(a) or not _plain_wins_now(a):
			return false
	return true


func test_each_board_has_its_own_list_easiest_first() -> void:
	var sizes := {7: 42, 11: 30}
	for id: String in IDS:
		var size := 11 if id == "hnefatafl11" else 7
		var list: Array = Games.puzzles(id)
		assert_int(list.size()).is_equal(sizes[size])
		var last := 0
		var boards := {}
		var sides := {}
		for i in list.size():
			var p: Dictionary = list[i]
			assert_int(int(p["id"])).is_equal(i + 1)
			assert_int(int(p["size"])).is_equal(size)
			assert_int(int(p["difficulty"])).is_greater_equal(last)
			last = int(p["difficulty"])
			boards[str(p["board"]) + str(p["turn"])] = true
			sides[int(p["turn"])] = int(sides.get(int(p["turn"]), 0)) + 1
		assert_int(boards.size()).is_equal(list.size())
		assert_int(int(sides.get(H.ATTACKERS, 0))).is_greater_equal(8)  # Captures as well as escapes.
		assert_int(int(sides.get(H.KINGS_SIDE, 0))).is_greater_equal(16)
	assert_int(int(HnefataflPuzzleData.SEVEN.back()["n"])).is_equal(3)


func _check_proofs(list: Array) -> void:
	for p: Dictionary in list:
		var s := HnefataflPuzzles.position(p)
		var n := int(p["n"])
		var label := "%d x %d puzzle %d" % [int(p["size"]), int(p["size"]), int(p["id"])]
		assert_bool(H.is_over(s)).override_failure_message(label).is_false()
		assert_int(s.turn).override_failure_message(label).is_equal(int(p["turn"]))
		var search := HnefataflPuzzles.Search.new()
		var good := HnefataflPuzzles.good_moves(s, n, search)
		assert_array(Array(good)).override_failure_message(label).is_equal([HnefataflPuzzles.answer(p)])
		if n > 1:  # Nothing wins sooner.
			assert_bool(HnefataflPuzzles.good_moves(s, n - 1, search).is_empty()).override_failure_message(label).is_true()


func test_every_7x7_puzzle_has_one_right_first_move() -> void:
	_check_proofs(HnefataflPuzzleData.SEVEN)


func test_every_11x11_puzzle_has_one_right_first_move() -> void:
	_check_proofs(HnefataflPuzzleData.ELEVEN)


func test_plain_rules_agree_on_every_one_move_puzzle() -> void:
	var checked := 0
	for p: Dictionary in HnefataflPuzzleData.SEVEN + HnefataflPuzzleData.ELEVEN:
		if int(p["n"]) != 1:
			continue
		var s := HnefataflPuzzles.position(p)
		var ways: Array = []
		for m in H.legal_moves(s):
			if HnefataflPuzzles.has_won(H.after(s, m), s.turn):
				ways.append(m)
		assert_array(ways).override_failure_message("%d x %d puzzle %d" % [s.size, s.size, int(p["id"])]).is_equal([HnefataflPuzzles.answer(p)])
		checked += 1
	assert_int(checked).is_equal(30)


func test_plain_rules_agree_on_the_two_move_answers() -> void:
	# The answer wins against every reply, on the plain rules, in every two-move puzzle on
	# 7 x 7; and in two of them no other first move does.
	var full := 0
	for p: Dictionary in HnefataflPuzzleData.SEVEN:
		if int(p["n"]) != 2:
			continue
		var s := HnefataflPuzzles.position(p)
		var label := "puzzle %d" % int(p["id"])
		assert_bool(_plain_holds(H.after(s, HnefataflPuzzles.answer(p)), s.turn)).override_failure_message(label).is_true()
		if full < 2 and int(p["turn"]) == (H.KINGS_SIDE if full == 0 else H.ATTACKERS):
			for m in H.legal_moves(s):
				if m != HnefataflPuzzles.answer(p):
					assert_bool(_plain_holds(H.after(s, m), s.turn)).override_failure_message("%s move %d" % [label, m]).is_false()
			full += 1
	assert_int(full).is_equal(2)


func test_the_page_card_opens_the_board_s_first_unsolved_puzzle_and_solving_moves_on() -> void:
	Store.data["games"]["hnefatafl7"]["puzzles_solved"] = []
	Store.data["games"]["hnefatafl11"]["puzzles_solved"] = [1, 2]
	Store.data["last"]["hnefatafl"] = "hnefatafl7"
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("42 puzzles, easiest first  ·  0 solved")).is_true()
	page._set_board("hnefatafl11")
	await _frames(1)
	assert_bool(_texts(page).has("30 puzzles, easiest first  ·  2 solved")).is_true()
	page._open_puzzles()
	await _frames(3)
	var screen: Node = _top()
	assert_str(screen.get_script().resource_path).ends_with("hnefatafl_puzzle_screen.gd")
	assert_str(screen.game_id).is_equal("hnefatafl11")
	assert_int(int(screen.puzzle["id"])).is_equal(3)
	assert_bool(_texts(screen).has("Hnefatafl puzzle 11 × 11 · 3")).is_true()
	assert_int(screen.board.state.size).is_equal(11)
	_tap_move(screen, HnefataflPuzzles.answer(screen.puzzle))
	assert_bool(await _until(func() -> bool: return screen._end_card.visible)).is_true()
	assert_bool(_texts(screen).has("First try!")).is_true()
	assert_array(Store.puzzles_solved("hnefatafl11")).contains([3])
	assert_array(Store.puzzles_solved("hnefatafl7")).is_empty()  # Each board keeps its own.
	assert_int(int(Store.next_puzzle("hnefatafl11", 3)["id"])).is_equal(4)


func test_a_wrong_move_is_explained_and_costs_a_try() -> void:
	for turn: int in [H.KINGS_SIDE, H.ATTACKERS]:
		var p := _first(HnefataflPuzzleData.SEVEN, turn, 1)
		app.push(PuzzleScreen.create(p))
		await _frames(2)
		var screen: Node = _top()
		assert_bool(_texts(screen).has("You play the king's side" if turn == H.KINGS_SIDE else "You play the attackers")).is_true()
		assert_bool(_texts(screen).has("Get the king out in one move." if turn == H.KINGS_SIDE else "Capture the king in one move.")).is_true()
		var start := H.key(screen.board.state)
		var wrong := -1
		for m in H.legal_moves(screen.board.state):
			if m != HnefataflPuzzles.answer(p):
				wrong = m
				break
		_tap_move(screen, wrong)
		var line := "Not quite: the king isn't out yet." if turn == H.KINGS_SIDE else "Not quite: that doesn't take the king."
		assert_bool(await _until(func() -> bool: return screen._feedback.text == line)).override_failure_message(screen._feedback.text).is_true()
		assert_bool(await _until(func() -> bool: return screen.tries == 2, 5000)).is_true()
		assert_str(H.key(screen.board.state)).is_equal(start)
		assert_bool(screen.board.interactive).is_true()
		assert_str(screen._tries_label.text).is_equal("Try 2")
		app.pop()
		await _frames(2)


func test_show_answer_rings_each_right_move() -> void:
	var p := _first(HnefataflPuzzleData.SEVEN, H.KINGS_SIDE, 2)
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	assert_bool(screen.board.focus_points.is_empty()).is_true()
	screen._reveal()
	assert_str(screen._feedback.text).is_equal("Your move. Follow the rings.")
	for i in 2:
		assert_bool(await _until(func() -> bool: return screen.board.interactive and not screen._busy, 20000)).is_true()
		var rings: PackedInt32Array = screen.board.focus_points
		assert_int(rings.size()).is_equal(2)
		screen.board._tap(rings[0])
		screen.board._tap(rings[1])
		screen.board.skip()
		if i == 0:
			assert_bool(await _until(func() -> bool: return screen._feedback.text == "Your move · last one", 20000)).is_true()
	assert_bool(await _until(func() -> bool: return screen._end_card.visible)).is_true()
	assert_bool(_texts(screen).has("Solved with a hint")).is_true()


func test_longer_wins_are_played_out_against_the_toughest_defence() -> void:
	for p: Dictionary in [_first(HnefataflPuzzleData.SEVEN, H.KINGS_SIDE, 3), _first(HnefataflPuzzleData.SEVEN, H.ATTACKERS, 2), _first(HnefataflPuzzleData.ELEVEN, H.KINGS_SIDE, 2)]:
		var n := int(p["n"])
		app.push(PuzzleScreen.create(p))
		await _frames(2)
		var screen: Node = _top()
		var m := HnefataflPuzzles.answer(p)
		for left in range(n - 1, -1, -1):
			_tap_move(screen, m)
			assert_bool(await _until(func() -> bool: return screen._end_card.visible or not screen._busy, 20000)).is_true()
			if screen._end_card.visible:
				break
			assert_int(screen._moves_left).is_equal(left)
			assert_str(screen._feedback.text).is_equal("Your move · last one" if left == 1 else "Your move · %d left" % left)
			m = HnefataflPuzzles.good_moves(screen.board.state, left)[0]
		assert_bool(screen._end_card.visible).override_failure_message("puzzle %d" % int(p["id"])).is_true()
		assert_bool(HnefataflPuzzles.has_won(screen.board.state, int(p["turn"]))).is_true()
		app.pop()
		await _frames(2)


func test_a_later_move_that_lets_them_off_is_refused() -> void:
	var p := _first(HnefataflPuzzleData.SEVEN, H.KINGS_SIDE, 3)
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	_tap_move(screen, HnefataflPuzzles.answer(p))
	assert_bool(await _until(func() -> bool: return not screen._busy, 20000)).is_true()
	var good := HnefataflPuzzles.good_moves(screen.board.state, 2)
	var wrong := -1
	for m in H.legal_moves(screen.board.state):
		if not good.has(m):
			wrong = m
			break
	_tap_move(screen, wrong)
	assert_bool(await _until(func() -> bool: return screen._feedback.text == "Not quite: with that, they can hold out.")).is_true()
	assert_bool(await _until(func() -> bool: return screen.tries == 2, 5000)).is_true()
	assert_int(screen._moves_left).is_equal(3)


func test_leaving_while_the_computer_looks_for_its_reply_is_safe() -> void:
	var p := _first(HnefataflPuzzleData.SEVEN, H.KINGS_SIDE, 3)
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	_tap_move(screen, HnefataflPuzzles.answer(p))
	assert_bool(await _until(func() -> bool: return not screen._threads.is_empty())).is_true()
	app.pop()
	await _frames(10)
	assert_object(_top()).is_null()


## A position from square names: attackers, defenders, the king, side to move.
func _board(size: int, attackers: Array, defenders: Array, king: String, turn: int) -> H.State:
	var s := H.new_game(size)
	for c in s.board.size():
		s.board[c] = H.EMPTY
	for n: String in attackers:
		s.board[HnefataflTutorial.cell(size, n)] = H.ATTACKER
	for n: String in defenders:
		s.board[HnefataflTutorial.cell(size, n)] = H.DEFENDER
	s.board[HnefataflTutorial.cell(size, king)] = H.KING
	s.turn = turn
	s.history = PackedStringArray([H.key(s)])
	return s


func test_the_quick_search_sees_a_ring_closed_away_from_the_king() -> void:
	# The king's side is walled in but for f4; the attacker on g4 closes it.
	var s := _board(7, ["b4", "c3", "d3", "e3", "c5", "d5", "e5", "g4"], ["c4", "e4"], "d4", H.ATTACKERS)
	var close := H.encode(7, HnefataflTutorial.cell(7, "g4"), HnefataflTutorial.cell(7, "f4"))
	assert_str(H.after(s, close).reason).is_equal(H.RING)
	var plain: Array = []
	for m in H.legal_moves(s):
		if HnefataflPuzzles.has_won(H.after(s, m), H.ATTACKERS):
			plain.append(m)
	assert_array(plain).contains([close])
	assert_array(Array(HnefataflPuzzles.good_moves(s, 1))).is_equal(plain)


func test_the_quick_search_sees_an_exit_fort() -> void:
	var steps := HnefataflTutorial.steps(11)
	var step: Dictionary = steps.filter(func(t: Dictionary) -> bool: return t["title"] == "The exit fort")[0]
	var s := HnefataflTutorial.position(step, 11)
	assert_int(s.turn).is_equal(H.KINGS_SIDE)
	var wall := H.encode(11, HnefataflTutorial.cell(11, "f5"), HnefataflTutorial.cell(11, "f3"))
	assert_str(H.after(s, wall).reason).is_equal(H.FORT)
	assert_array(Array(HnefataflPuzzles.good_moves(s, 1))).contains([wall])
