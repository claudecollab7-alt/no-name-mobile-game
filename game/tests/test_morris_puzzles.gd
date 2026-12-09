extends GdUnitTestSuite
## Nine Men's Morris puzzles (BUILD_PLAN.md G11.7): every one has exactly one right first
## move (proven by the quick search, and again for the shorter ones by a plain search on
## the game rules), the page card and puzzle screen work through the list in order, a
## wrong move costs a try, and a win is played out against the toughest defence.

const M := preload("res://games/morris/morris_rules.gd")
const PuzzleScreen := preload("res://shell/screens/morris_puzzle_screen.gd")
const GamePage := preload("res://shell/screens/morris_game_page.gd")
const LEVELS := {1: 25, 2: 25, 3: 15, 4: 15, 5: 10}

var app: Node
var _saved := []


func before_test() -> void:
	_saved = (Store.puzzles_solved("morris") as Array).duplicate()
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["morris"]["puzzles_solved"] = _saved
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


func _tap_move(screen: Node, m: int) -> void:
	for p in PuzzleScreen.points_of(m):
		screen.board._tap(p)


func _stones(s: M.State, me: int) -> int:
	return M.pieces_left(s, me) - M.pieces_left(s, 1 - me)


## The plain version on the game rules: after `me`'s move gives `s`, is the goal reached
## within n of me's moves, whatever they do?
func _plain_move(s: M.State, me: int, n: int, goal: String, target: int, base: int) -> bool:
	if M.result(s) == (M.WIN_0 if me == 0 else M.WIN_1):
		return true
	if goal == "win" and n <= 1:
		return false
	for r in M.legal_moves(s):
		var a := M.after(s, r)
		var holds: bool
		if M.is_over(a):
			holds = false
		elif n <= 1:
			holds = _stones(a, me) - base >= target
		else:
			holds = false
			for m in M.legal_moves(a):
				if _plain_move(M.after(a, m), me, n - 1, goal, target, base):
					holds = true
					break
		if not holds:
			return false
	return true


func test_the_puzzles_go_easiest_first() -> void:
	var list: Array = MorrisPuzzleData.PUZZLES
	assert_int(list.size()).is_equal(90)
	var by_level := {}
	var last := 0
	for i in list.size():
		var p: Dictionary = list[i]
		assert_int(int(p["id"])).is_equal(i + 1)
		assert_int(int(p["difficulty"])).is_greater_equal(last)
		last = int(p["difficulty"])
		by_level[last] = int(by_level.get(last, 0)) + 1
	assert_dict(by_level).is_equal(LEVELS)
	assert_int(list.filter(func(p: Dictionary) -> bool: return int(p["turn"]) == 1).size()).is_greater(10)
	assert_bool(Games.puzzles("morris") == list).is_true()


func test_every_puzzle_has_exactly_one_answer() -> void:
	for p: Dictionary in MorrisPuzzleData.PUZZLES:
		var s := MorrisPuzzles.position(p)
		var label := "puzzle %d" % int(p["id"])
		assert_int(M.result(s)).override_failure_message(label).is_equal(M.ONGOING)
		assert_int(M.legal_moves(s).size()).override_failure_message(label).is_greater_equal(3)
		var good := MorrisPuzzles.good_moves(p, s, int(p["n"]), MorrisPuzzles.lead(s, s.turn))
		assert_array(Array(good)).override_failure_message(label).is_equal([int(p["answer"])])
		# Nothing wins at once: there is something to find.
		assert_bool(MorrisPuzzles.good_moves({"goal": "win"}, s, 1, 0).is_empty()).override_failure_message(label).is_true()


func test_plain_rules_agree_with_the_shorter_answers() -> void:
	var checked := 0
	var longer := {"gain2": 0, "win2": 0}
	for p: Dictionary in MorrisPuzzleData.PUZZLES:
		var n := int(p["n"])
		var kind := "%s%d" % [p["goal"], n]
		if n > 1:
			if not longer.has(kind) or int(longer[kind]) >= 2:
				continue  # A plain search of every line is slow: a sample of the longer ones.
			longer[kind] = int(longer[kind]) + 1
		var s := MorrisPuzzles.position(p)
		var me := s.turn
		var base := _stones(s, me)
		for m in M.legal_moves(s):
			var works := _plain_move(M.after(s, m), me, n, str(p["goal"]), int(p["target"]), base)
			assert_bool(works).override_failure_message("puzzle %d, move %d" % [int(p["id"]), m]).is_equal(m == int(p["answer"]))
		checked += 1
	assert_int(checked).is_greater_equal(29)


func test_the_page_card_opens_the_first_unsolved_puzzle_and_solving_moves_on() -> void:
	Store.data["games"]["morris"]["puzzles_solved"] = []
	app.push(GamePage.create("morris"))
	await _frames(2)
	var page: Node = _top()
	var total := MorrisPuzzleData.PUZZLES.size()
	assert_bool(_texts(page).has("%d puzzles, easiest first  ·  0 solved" % total)).is_true()
	page._open_puzzles()
	await _frames(2)
	var screen: Node = _top()
	assert_str(screen.get_script().resource_path).ends_with("morris_puzzle_screen.gd")
	assert_int(int(screen.puzzle["id"])).is_equal(1)
	assert_bool(_texts(screen).has("Morris puzzle 1")).is_true()
	assert_int(screen.board.bottom).is_equal(int(screen.puzzle["turn"]))
	_tap_move(screen, int(screen.puzzle["answer"]))  # Puzzle 1: win a stone in one move.
	var stop := Time.get_ticks_msec() + 15000
	while not screen._end_card.visible and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
	assert_bool(screen._end_card.visible).is_true()
	assert_bool(_texts(screen).has("First try!")).is_true()
	assert_array(Store.puzzles_solved("morris")).contains([1])
	assert_int(int(Store.next_puzzle("morris", 1)["id"])).is_equal(2)


func test_a_wrong_move_costs_a_try_and_resets() -> void:
	var p: Dictionary = MorrisPuzzleData.PUZZLES[0]
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	var start := M.key(screen.board.state)
	var wrong := -1
	for m in M.legal_moves(screen.board.state):
		if m != int(p["answer"]):
			wrong = m
			break
	_tap_move(screen, wrong)
	await _frames(2)
	assert_str(screen._feedback.text).starts_with("Not quite")
	var stop := Time.get_ticks_msec() + 5000
	while screen.tries == 1 and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
	assert_int(screen.tries).is_equal(2)
	assert_str(M.key(screen.board.state)).is_equal(start)
	assert_bool(screen.board.interactive).is_true()
	screen._reveal()
	assert_array(Array(screen.board.focus_points)).is_equal(Array(PuzzleScreen.points_of(int(p["answer"]))))


func test_a_win_is_played_out_against_the_toughest_defence() -> void:
	var p: Dictionary = {}
	for q: Dictionary in MorrisPuzzleData.PUZZLES:
		if str(q["goal"]) == "win" and int(q["n"]) == 2:
			p = q
			break
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	_tap_move(screen, int(p["answer"]))
	var stop := Time.get_ticks_msec() + 30000
	while (screen._busy or screen.board.busy) and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
	assert_bool(screen._end_card.visible).is_false()
	assert_str(screen._feedback.text).is_equal("Your move · last one")
	var next := MorrisPuzzles.good_moves(p, screen.board.state, 1, screen._base)
	assert_int(next.size()).is_greater(0)
	_tap_move(screen, next[0])
	stop = Time.get_ticks_msec() + 15000
	while not screen._end_card.visible and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
	assert_bool(screen._end_card.visible).is_true()
	assert_bool(M.is_over(screen.board.state)).is_true()
