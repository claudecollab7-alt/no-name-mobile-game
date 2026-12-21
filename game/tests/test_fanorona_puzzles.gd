extends GdUnitTestSuite
## Fanorona puzzles (BUILD_PLAN.md G13.7): every one has one right first turn (proven by
## the quick search, and again on the plain game rules: all the "take" puzzles and the
## smaller wins), the page card and puzzle screen work through the list in order, a turn is
## judged once it is over, a wrong one costs a try, the answer is shown a step at a time,
## and a win is played out against the toughest defence.

const F := preload("res://games/fanorona/fanorona_rules.gd")
const PuzzleScreen := preload("res://shell/screens/fanorona_puzzle_screen.gd")
const GamePage := preload("res://shell/screens/fanorona_game_page.gd")
const LEVELS := {1: 25, 2: 25, 3: 20, 4: 20, 5: 10}

var app: Node
var _saved := []


func before_test() -> void:
	_saved = (Store.puzzles_solved("fanorona") as Array).duplicate()
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["fanorona"]["puzzles_solved"] = _saved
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


## Plays a whole turn by tapping, as a player would, letting each step play out.
func _tap_turn(screen: Node, steps: PackedInt32Array) -> void:
	var board: Node = screen.board
	for m in steps:
		if m == F.STOP:
			(_buttons(screen)["Done"] as Button).pressed.emit()
			continue
		if board.state.chain < 0:
			board._tap(F.from_of(m))
		board._tap(F.to_of(m))
		if board.pending >= 0:
			board._tap(F.captured(board.state, m)[0])
		board.skip()


func _buttons(root: Node) -> Dictionary:
	var out := {}
	for b in root.find_children("*", "Button", true, false):
		out[(b as Button).text] = b
	return out


func _first(kind: String, n: int) -> Dictionary:
	for p: Dictionary in FanoronaPuzzleData.PUZZLES:
		if str(p["goal"]) == kind and int(p["n"]) == n:
			return p
	return {}


## On the plain game rules: every way to play out the turn from `s`, as
## [steps, position after], the pieces taken read off the position.
func _plain_turns(s: F.State) -> Array:
	var out: Array = []
	for m in F.legal_moves(s):
		var a := F.after(s, m)
		if a.turn == s.turn and not F.is_over(a):
			for rest: Array in _plain_turns(a):
				out.append([[m] + rest[0], rest[1]])
		else:
			out.append([[m], a])
	return out


## On the plain rules: with `me` having just moved, is the game won within n more turns?
func _plain_holds(s: F.State, me: int, n: int) -> bool:
	if F.is_over(s):
		return FanoronaPuzzles.has_won(s, me)
	if n == 0:
		return false
	for reply: Array in _plain_turns(s):
		var a: F.State = reply[1]
		if F.is_over(a):
			return false
		var answered := false
		for t: Array in _plain_turns(a):
			if _plain_holds(t[1], me, n - 1):
				answered = true
				break
		if not answered:
			return false
	return true


func test_the_puzzles_go_easiest_first() -> void:
	var list: Array = FanoronaPuzzleData.PUZZLES
	assert_int(list.size()).is_equal(100)
	var by_level := {}
	var boards := {}
	var last := 0
	for i in list.size():
		var p: Dictionary = list[i]
		assert_int(int(p["id"])).is_equal(i + 1)
		assert_int(int(p["difficulty"])).is_greater_equal(last)
		last = int(p["difficulty"])
		by_level[last] = int(by_level.get(last, 0)) + 1
		boards[p["board"]] = true
	assert_dict(by_level).is_equal(LEVELS)
	assert_int(boards.size()).is_equal(100)
	assert_int(list.filter(func(p: Dictionary) -> bool: return int(p["turn"]) == 1).size()).is_greater(20)
	assert_bool(Games.puzzles("fanorona") == list).is_true()


func test_every_puzzle_has_one_right_first_turn() -> void:
	for p: Dictionary in FanoronaPuzzleData.PUZZLES:
		var s := FanoronaPuzzles.position(p)
		var n := int(p["n"])
		var label := "puzzle %d" % int(p["id"])
		assert_int(F.result(s)).override_failure_message(label).is_equal(F.ONGOING)
		assert_int(F.legal_moves(s).size()).override_failure_message(label).is_greater_equal(2)
		var search := FanoronaPuzzles.Search.new()
		var good := FanoronaPuzzles.good_turns(p, s, n, search)
		assert_bool(good.has(FanoronaPuzzles.answer(p))).override_failure_message(label).is_true()
		# Nothing wins at once, or sooner than the puzzle says.
		assert_bool(search.wins(maxi(n - 1, 1))).override_failure_message(label).is_false()
		if str(p["goal"]) == "take":
			assert_int(good.size()).override_failure_message(label).is_equal(1)
		else:
			var ends := {}
			for t: PackedInt32Array in good:
				ends[F.key(FanoronaPuzzles.after_turn(s, t))] = true
			assert_int(ends.size()).override_failure_message(label).is_equal(1)


func test_plain_rules_agree_on_every_take_puzzle() -> void:
	for p: Dictionary in FanoronaPuzzleData.PUZZLES:
		if str(p["goal"]) != "take":
			continue
		var s := FanoronaPuzzles.position(p)
		var label := "puzzle %d" % int(p["id"])
		var theirs := F.count(s, 1 - s.turn)
		var most := 0
		var ways: Array = []
		for t: Array in _plain_turns(s):
			var took := theirs - F.count(t[1], 1 - s.turn)
			if took > most:
				most = took
				ways = []
			if took == most:
				ways.append(t[0])
		assert_int(most).override_failure_message(label).is_equal(int(p["target"]))
		assert_array(ways).override_failure_message(label).is_equal([Array(FanoronaPuzzles.answer(p))])


func test_plain_rules_agree_on_the_smaller_wins() -> void:
	var checked := 0
	for p: Dictionary in FanoronaPuzzleData.PUZZLES:
		if str(p["goal"]) != "win" or int(p["n"]) != 2 or checked >= 8:
			continue
		var s := FanoronaPuzzles.position(p)
		if F.count(s, 0) + F.count(s, 1) > 6:
			continue  # A plain search of every line is slow: the smaller ones only.
		var right := F.key(FanoronaPuzzles.after_turn(s, FanoronaPuzzles.answer(p)))
		for t: Array in _plain_turns(s):
			assert_bool(_plain_holds(t[1], s.turn, 1)).override_failure_message("puzzle %d %s" % [int(p["id"]), t[0]]).is_equal(F.key(t[1]) == right)
		checked += 1
	assert_int(checked).is_greater_equal(5)


func test_the_page_card_opens_the_first_unsolved_puzzle_and_solving_moves_on() -> void:
	Store.data["games"]["fanorona"]["puzzles_solved"] = []
	app.push(GamePage.create("fanorona"))
	await _frames(2)
	assert_bool(_texts(_top()).has("100 puzzles, easiest first  ·  0 solved")).is_true()
	_top()._open_puzzles()
	await _frames(3)
	var screen: Node = _top()
	assert_str(screen.get_script().resource_path).ends_with("fanorona_puzzle_screen.gd")
	assert_int(int(screen.puzzle["id"])).is_equal(1)
	assert_bool(_texts(screen).has("Fanorona puzzle 1")).is_true()
	assert_int(screen.board.bottom).is_equal(int(screen.puzzle["turn"]))
	var cell: float = screen.board.cell
	var answer := FanoronaPuzzles.answer(screen.puzzle)
	_tap_turn(screen, answer.slice(0, 1))
	assert_bool(screen._done.disabled).is_false()  # A chain can stop here.
	assert_str(screen._feedback.text).contains("taken so far. Capture again, or tap Done")
	_tap_turn(screen, answer.slice(1))
	assert_bool(await _until(func() -> bool: return screen._end_card.visible)).is_true()
	await _frames(2)
	assert_float(screen.board.cell).is_equal(cell)  # The board didn't shrink for the card.
	assert_bool(_texts(screen).has("First try!")).is_true()
	assert_array(Store.puzzles_solved("fanorona")).contains([1])
	assert_int(int(Store.next_puzzle("fanorona", 1)["id"])).is_equal(2)


func test_stopping_short_says_how_many_there_were_and_costs_a_try() -> void:
	var p: Dictionary = FanoronaPuzzleData.PUZZLES[0]
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	var start := F.key(screen.board.state)
	var first := FanoronaPuzzles.answer(p).slice(0, 1)
	var took := F.captured(screen.board.state, first[0]).size()
	first.append(F.STOP)
	_tap_turn(screen, first)
	assert_bool(await _until(func() -> bool: return screen._feedback.text.begins_with("Not quite"))).is_true()
	assert_str(screen._feedback.text).is_equal("Not quite: that takes %d. There are %d to take." % [took, int(p["target"])])
	assert_bool(await _until(func() -> bool: return screen.tries == 2, 5000)).is_true()
	assert_str(F.key(screen.board.state)).is_equal(start)
	assert_bool(screen.board.interactive).is_true()
	assert_bool(screen._done.disabled).is_true()


func test_show_answer_rings_the_turn_a_step_at_a_time() -> void:
	# A puzzle whose answer has a step that could take either row.
	for p: Dictionary in FanoronaPuzzleData.PUZZLES:
		if str(p["goal"]) != "take":
			continue
		var s := FanoronaPuzzles.position(p)
		var choice := false
		for m in FanoronaPuzzles.answer(p):
			var other := F.encode(F.from_of(m), F.dir_of(m), 3 - F.kind_of(m))
			choice = choice or F.is_legal(s, other)
			F.play(s, m)
		if not choice:
			continue
		app.push(PuzzleScreen.create(p))
		await _frames(2)
		var screen: Node = _top()
		screen._reveal()
		assert_str(screen._feedback.text).is_equal("Your turn. Follow the rings.")
		# Only what is ringed is tapped, up to the end of the turn.
		for tap in 40:
			if screen._busy:
				break
			var rings: PackedInt32Array = screen.board.focus_points
			assert_bool(rings.is_empty()).is_false()
			if rings.size() == 2 and screen.board.state.chain < 0 and screen.board.picked < 0:
				screen.board._tap(rings[0])
			else:
				screen.board._tap(rings[rings.size() - 1])
			screen.board.skip()
		assert_bool(await _until(func() -> bool: return screen._end_card.visible)).is_true()
		assert_bool(_texts(screen).has("Solved with a hint")).is_true()
		return
	fail("no puzzle with a choice of row")


func test_a_win_is_played_out_against_the_toughest_defence() -> void:
	for n in [2, 3]:
		var p := _first("win", n)
		app.push(PuzzleScreen.create(p))
		await _frames(2)
		var screen: Node = _top()
		var steps := FanoronaPuzzles.answer(p)
		for left in range(n - 1, -1, -1):
			_tap_turn(screen, steps)
			assert_bool(await _until(func() -> bool: return screen._end_card.visible or not screen._busy, 20000)).is_true()
			if screen._end_card.visible:
				break
			assert_int(screen._turns_left).is_equal(left)
			assert_str(screen._feedback.text).is_equal("Your turn · last one" if left == 1 else "Your turn · %d left" % left)
			steps = FanoronaPuzzles.good_turns(p, screen.board.state, left)[0]
		assert_bool(screen._end_card.visible).is_true()
		assert_bool(FanoronaPuzzles.has_won(screen.board.state, int(p["turn"]))).is_true()
		app.pop()
		await _frames(2)


func test_a_turn_that_lets_them_hold_out_is_refused() -> void:
	var p := _first("win", 2)
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	var right := F.key(FanoronaPuzzles.after_turn(screen.board.state, FanoronaPuzzles.answer(p)))
	for t: Array in _plain_turns(screen.board.state):
		if F.key(t[1]) != right:
			_tap_turn(screen, PackedInt32Array(t[0]))
			break
	assert_bool(await _until(func() -> bool: return screen._feedback.text == "Not quite: with that, they can hold out.")).is_true()
	assert_bool(await _until(func() -> bool: return screen.tries == 2, 5000)).is_true()


func test_leaving_while_the_computer_looks_for_its_reply_is_safe() -> void:
	var p := _first("win", 3)
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	_tap_turn(screen, FanoronaPuzzles.answer(p))
	assert_bool(await _until(func() -> bool: return not screen._threads.is_empty())).is_true()
	app.pop()
	await _frames(10)
	assert_object(_top()).is_null()
