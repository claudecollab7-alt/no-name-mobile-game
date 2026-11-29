extends GdUnitTestSuite
## Checkers puzzles (BUILD_PLAN.md G6.7), both rule sets: every one has exactly one right
## first move (proven by the quick search, and again for the shorter ones by a plain search
## on the game rules), the page card and puzzle screen work through each rule set's list
## in order, and a win is played out against the toughest defence.

const C := preload("res://games/checkers/checkers_rules.gd")
const PuzzleScreen := preload("res://shell/screens/checkers_puzzle_screen.gd")
const GamePage := preload("res://shell/screens/checkers_game_page.gd")
const IDS := ["checkers", "checkers_intl"]
const LEVELS := {1: 20, 2: 20, 3: 15, 4: 15, 5: 10}

var app: Node
var _saved := {}


func before_test() -> void:
	for id: String in IDS:
		_saved[id] = (Store.puzzles_solved(id) as Array).duplicate()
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


func _path(p: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for sq: Variant in p["answer"]:
		out.append(int(sq))
	return out


func _tap_path(screen: Node, path: PackedInt32Array) -> void:
	for sq in path:
		screen.board._tap(sq)


## The plain version: does `me`, to move in `s`, reach the goal within n moves?
func _plain_reaches(s: C.State, me: int, n: int, goal: String, target: int, base: int) -> bool:
	for m: C.Move in C.legal_moves(s):
		if _plain_move(C.after(s, m), me, n, goal, target, base):
			return true
	return false


func _plain_move(s: C.State, me: int, n: int, goal: String, target: int, base: int) -> bool:
	var replies := C.legal_moves(s)
	if replies.is_empty():
		return true
	if goal == "win" and n <= 1:
		return false
	for r: C.Move in replies:
		var a := C.after(s, r)
		var holds := (C.count(a, me) - C.count(a, 1 - me) - base >= target) if n <= 1 else _plain_reaches(a, me, n - 1, goal, target, base)
		if not holds:
			return false
	return true


func test_each_rule_set_has_its_puzzles_easiest_first() -> void:
	for list: Array in [CheckersPuzzleData.ENGLISH, CheckersPuzzleData.INTERNATIONAL]:
		assert_int(list.size()).is_equal(80)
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
	for p: Dictionary in CheckersPuzzleData.ENGLISH:
		assert_str(p["variant"]).is_equal(C.ENGLISH)
	for p: Dictionary in CheckersPuzzleData.INTERNATIONAL:
		assert_str(p["variant"]).is_equal(C.INTERNATIONAL)


func test_every_puzzle_has_exactly_one_answer() -> void:
	for list: Array in [CheckersPuzzleData.ENGLISH, CheckersPuzzleData.INTERNATIONAL]:
		for p: Dictionary in list:
			var s := CheckersPuzzles.position(p)
			var label := "%s puzzle %d" % [p["variant"], int(p["id"])]
			assert_int(C.result(s)).override_failure_message(label).is_equal(C.ONGOING)
			assert_int(C.legal_moves(s).size()).override_failure_message(label).is_greater_equal(3)
			var good := CheckersPuzzles.good_moves(p, s, int(p["n"]), CheckersPuzzles.lead(s, s.turn))
			assert_array(good).override_failure_message(label).is_equal([_path(p)])


func test_plain_rules_agree_with_the_shorter_answers() -> void:
	var checked := 0
	for list: Array in [CheckersPuzzleData.ENGLISH, CheckersPuzzleData.INTERNATIONAL]:
		var longer := {"gain2": 0, "win2": 0}
		for p: Dictionary in list:
			var n := int(p["n"])
			var kind := "%s%d" % [p["goal"], n]
			if n > 1:
				if not longer.has(kind) or int(longer[kind]) >= 3:
					continue  # A plain search of every line is slow: a sample of the longer ones.
				longer[kind] = int(longer[kind]) + 1
			var s := CheckersPuzzles.position(p)
			var me := s.turn
			var base := C.count(s, me) - C.count(s, 1 - me)
			for m: C.Move in C.legal_moves(s):
				var works := _plain_move(C.after(s, m), me, n, str(p["goal"]), int(p["target"]), base)
				assert_bool(works).override_failure_message("%s puzzle %d" % [p["variant"], int(p["id"])]).is_equal(m.path == _path(p))
			checked += 1
	assert_int(checked).is_greater_equal(50)


func test_the_page_card_opens_the_first_unsolved_puzzle_for_the_chosen_rules() -> void:
	for id: String in IDS:
		Store.data["games"][id]["puzzles_solved"] = []
	app.push(GamePage.create("checkers_intl"))
	await _frames(2)
	var page: Node = _top()
	var total := CheckersPuzzleData.INTERNATIONAL.size()
	assert_bool(_texts(page).has("%d International puzzles, easiest first  ·  0 solved" % total)).is_true()
	page._open_puzzles()
	await _frames(2)
	var screen: Node = _top()
	assert_str(screen.get_script().resource_path).ends_with("checkers_puzzle_screen.gd")
	assert_str(screen.game_id).is_equal("checkers_intl")
	assert_int(int(screen.puzzle["id"])).is_equal(1)
	assert_bool(_texts(screen).has("International Checkers puzzle 1")).is_true()
	_tap_path(screen, _path(screen.puzzle))  # Puzzle 1: win a piece in one move.
	var stop := Time.get_ticks_msec() + 8000
	while not screen._end_card.visible and Time.get_ticks_msec() < stop:
		screen.board.skip()
		await get_tree().process_frame
	assert_bool(screen._end_card.visible).is_true()
	assert_array(Store.puzzles_solved("checkers_intl")).contains([1])
	assert_array(Store.puzzles_solved("checkers")).is_empty()  # Kept apart.
	app.pop()
	await _frames(2)
	assert_bool(_texts(page).has("%d International puzzles, easiest first  ·  1 solved" % total)).is_true()


func test_a_wrong_move_is_explained_and_counts_a_try() -> void:
	var p: Dictionary = CheckersPuzzleData.ENGLISH[0]
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	var wrong: C.Move = null
	for m: C.Move in C.legal_moves(screen.board.state):
		if m.path != _path(p):
			wrong = m
			break
	_tap_path(screen, wrong.path)
	assert_str(screen._feedback.text).is_equal("Not quite: with their best replies, you don't come out ahead.")
	await get_tree().create_timer(2.8).timeout
	assert_int(screen.tries).is_equal(2)
	assert_array(Array(screen.board.state.board)).is_equal(Array(CheckersPuzzles.position(p).board))  # Reset.


func test_a_win_is_played_out_against_the_toughest_defence() -> void:
	var p: Dictionary = CheckersPuzzleData.ENGLISH.filter(func(x: Dictionary) -> bool: return x["goal"] == "win")[0]
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var screen: Node = _top()
	assert_bool(screen.board.flipped).is_equal(int(p["turn"]) == 1)
	_tap_path(screen, _path(p))
	var stop := Time.get_ticks_msec() + 30000
	while not screen._end_card.visible and Time.get_ticks_msec() < stop:
		screen.board.skip()
		if screen.board.interactive and not screen._busy:
			var good := CheckersPuzzles.good_moves(p, screen.board.state, screen._moves_left, screen._base)
			assert_bool(good.is_empty()).is_false()
			_tap_path(screen, good[0])
		await get_tree().process_frame
	assert_bool(screen._end_card.visible).is_true()
	var mover := int(p["turn"])
	assert_int(C.result(screen.board.state)).is_equal(C.WIN_0 if mover == 0 else C.WIN_1)
