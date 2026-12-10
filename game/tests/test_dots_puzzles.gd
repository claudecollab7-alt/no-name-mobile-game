extends GdUnitTestSuite
## Dots and Boxes puzzles (BUILD_PLAN.md G12.7): each board has its own list, easiest
## first; every puzzle has exactly one right first line and its target is the most the
## best defence allows (proven by the full search, and for the smaller 3 x 3 ones again by
## a plain search of every line); a beginner's line is wrong in each; the page card and the
## screen work through the list; a wrong line costs a try; and a puzzle is played out to
## the end against the toughest defence, with a turn of several lines on both sides.

const D := preload("res://games/dots/dots_rules.gd")
const PuzzleScreen := preload("res://shell/screens/dots_puzzle_screen.gd")
const GamePage := preload("res://shell/screens/dots_game_page.gd")

var app: Node
var _saved := {}


func before_test() -> void:
	for id in ["dots3", "dots5"]:
		_saved[id] = (Store.puzzles_solved(id) as Array).duplicate()
		Store.data["games"][id]["tutorial_offered"] = true
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	for id in _saved:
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


## The plain search on a 3 x 3 board: every line tried, nothing skipped. The most boxes
## the player to move wins by over the open boxes, from a bit-per-line board.
func _plain(mask: int, memo: Dictionary) -> int:
	if mask == (1 << 24) - 1:
		return 0
	if memo.has(mask):
		return memo[mask]
	var best := -100
	for l in 24:
		if mask & (1 << l) != 0:
			continue
		var child := mask | (1 << l)
		var c := 0
		for b in D.line_boxes(3, l):
			var full := true
			for x in D.box_lines(3, b):
				full = full and child & (1 << x) != 0
			if full:
				c += 1
		var v := c + _plain(child, memo) if c > 0 else -_plain(child, memo)
		best = maxi(best, v)
	memo[mask] = best
	return best


func test_each_board_has_its_puzzles_easiest_first() -> void:
	for pair: Array in [["dots3", DotsPuzzleData.THREE, 3], ["dots5", DotsPuzzleData.FIVE, 5]]:
		var list: Array = pair[1]
		assert_int(list.size()).override_failure_message(pair[0]).is_equal(30)
		assert_bool(Games.puzzles(pair[0]) == list).is_true()
		var last := 0
		var themes := {}
		for i in list.size():
			var p: Dictionary = list[i]
			assert_int(int(p["id"])).is_equal(i + 1)
			assert_int(int(p["size"])).is_equal(pair[2])
			assert_int(int(p["difficulty"])).is_greater_equal(last)
			last = int(p["difficulty"])
			themes[str(p["theme"])] = true
		assert_int(themes.size()).override_failure_message(str(themes)).is_greater_equal(3)
		assert_int(list.filter(func(p: Dictionary) -> bool: return int(p["turn"]) == 1).size()).is_greater(3)


func test_every_puzzle_has_exactly_one_answer_and_a_tempting_wrong_line() -> void:
	for p: Dictionary in DotsPuzzleData.THREE + DotsPuzzleData.FIVE:
		var s := DotsPuzzles.position(p)
		var label := "%dx%d puzzle %d" % [int(p["size"]), int(p["size"]), int(p["id"])]
		assert_int(D.result(s)).override_failure_message(label).is_equal(D.ONGOING)
		assert_int(s.turn).override_failure_message(label).is_equal(int(p["turn"]))
		assert_int(D.boxes_left(s)).override_failure_message(label).is_equal(int(p["left"]))
		var solver := DotsPuzzles.Solver.new(s.size)
		assert_array(Array(solver.good_lines(s))).override_failure_message(label).is_equal([int(p["answer"])])
		var v := solver.value(s)
		assert_int((int(p["left"]) + v) / 2).override_failure_message(label).is_equal(int(p["target"]))
		assert_int(int(p["target"])).override_failure_message(label).is_greater(0)
		assert_str(DotsPuzzles.theme_of(s, int(p["answer"]))).override_failure_message(label).is_equal(str(p["theme"]))
		var tempting := false
		for l in DotsPuzzles.natural_lines(s):
			tempting = tempting or l != int(p["answer"])
		assert_bool(tempting).override_failure_message(label).is_true()


func test_a_plain_search_agrees_on_the_smaller_puzzles() -> void:
	var checked := 0
	for p: Dictionary in DotsPuzzleData.THREE:
		var s := DotsPuzzles.position(p)
		if D.legal_moves(s).size() > 13:
			continue  # Every line of the larger ones is slow to search plainly.
		var mask := DotsOpponent.mask_of(s)
		var memo := {}
		var best := -100
		var good: Array = []
		for l in D.legal_moves(s):
			var a := D.after(s, l)
			var took := a.score[s.turn] - s.score[s.turn]
			var v := took + _plain(mask | (1 << l), memo) if a.turn == s.turn else took - _plain(mask | (1 << l), memo)
			if v > best:
				best = v
				good = [l]
			elif v == best:
				good.append(l)
		var label := "3x3 puzzle %d" % int(p["id"])
		assert_array(good).override_failure_message(label).is_equal([int(p["answer"])])
		assert_int((int(p["left"]) + best) / 2).override_failure_message(label).is_equal(int(p["target"]))
		checked += 1
	assert_int(checked).is_greater_equal(10)


func test_the_page_card_opens_the_first_unsolved_puzzle_of_its_board() -> void:
	Store.data["games"]["dots5"]["puzzles_solved"] = []
	app.push(GamePage.create("dots5"))
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("30 puzzles, easiest first  ·  0 solved")).is_true()
	page._open_puzzles()
	await _frames(2)
	var screen: Node = _top()
	assert_str(screen.get_script().resource_path).ends_with("dots_puzzle_screen.gd")
	assert_str(screen.game_id).is_equal("dots5")
	assert_int(int(screen.puzzle["id"])).is_equal(1)
	assert_int(screen.board.state.size).is_equal(5)
	assert_bool(_texts(screen).has("Dots puzzle 5 × 5 · 1")).is_true()
	assert_bool(_texts(screen).has(DotsPuzzles.goal_text(screen.puzzle))).is_true()


func test_a_wrong_line_costs_a_try_and_says_what_it_leaves() -> void:
	var p: Dictionary = DotsPuzzleData.THREE[0]
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	var start := D.key(screen.board.state)
	var wrong := -1
	for l in DotsPuzzles.natural_lines(screen.board.state):
		if l != int(p["answer"]):
			wrong = l
			break
	screen.board._tap(wrong)
	var stop := Time.get_ticks_msec() + 5000
	while not screen._feedback.text.begins_with("Not quite") and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
	assert_str(screen._feedback.text).starts_with("Not quite: after that line, their best play holds you to ")
	stop = Time.get_ticks_msec() + 5000
	while screen.tries == 1 and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
	assert_int(screen.tries).is_equal(2)
	assert_str(D.key(screen.board.state)).is_equal(start)
	assert_bool(screen.board.interactive).is_true()
	screen._reveal()
	assert_array(Array(screen.board.focus_lines)).is_equal([int(p["answer"])])


## Plays a puzzle out by tapping right lines (the answer, then any line the search
## approves) until it is solved.
func _solve_through(screen: Node) -> void:
	var p: Dictionary = screen.puzzle
	screen.board._tap(int(p["answer"]))
	var stop := Time.get_ticks_msec() + 60000
	while not screen._end_card.visible and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
		screen.board.skip()
		if screen.board.interactive and not screen._busy:
			var good: PackedInt32Array = screen._solver.good_lines(screen.board.state)
			screen.board._tap(good[0])


func test_puzzles_play_out_to_the_end_against_the_toughest_defence() -> void:
	# One of each theme on 3 x 3, and the first on 5 x 5.
	var picks: Array = []
	var themes := {}
	for p: Dictionary in DotsPuzzleData.THREE:
		if not themes.has(p["theme"]):
			themes[p["theme"]] = true
			picks.append(p)
	picks.append(DotsPuzzleData.FIVE[0])
	for p: Dictionary in picks:
		var id := "dots5" if int(p["size"]) == 5 else "dots3"
		Store.data["games"][id]["puzzles_solved"] = []
		app.push(PuzzleScreen.create(p))
		await _frames(2)
		var screen: Node = _top()
		await _solve_through(screen)
		var label := "%s puzzle %d" % [id, int(p["id"])]
		assert_bool(screen._end_card.visible).override_failure_message(label).is_true()
		assert_bool(D.is_over(screen.board.state)).override_failure_message(label).is_true()
		assert_int(screen._taken(screen.board.state)).override_failure_message(label).is_equal(int(p["target"]))
		assert_bool(_texts(screen).has("First try! " + DotsPuzzles.lesson(p))).override_failure_message(label).is_true()
		assert_array(Store.puzzles_solved(id)).contains([int(p["id"])])
		app.pop()
		await _frames(1)
