extends GdUnitTestSuite
## Dayakattam puzzles (BUILD_PLAN.md G9.7): the set (100, four goals, easiest first), every
## answer proven a second time by a plain check that plays each rival's every throw with
## the game rules, the reasons given for wrong tokens, and the screen: solving, a wrong
## token, a two-throw puzzle, Show answer, and the page's Puzzles card.

const L := preload("res://games/dayakattam/dayakattam_rules.gd")
const PuzzleScreen := preload("res://shell/screens/dayakattam_puzzle_screen.gd")
const GamePage := preload("res://shell/screens/dayakattam_game_page.gd")

var app: Node
var _saved := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"]["dayakattam"] as Dictionary).duplicate(true)
	_saved_motion = Store.setting("reduce_motion")
	Store.data["settings"]["reduce_motion"] = true
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["dayakattam"] = _saved
	Store.data["settings"]["reduce_motion"] = _saved_motion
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


func _first(goal: String) -> Dictionary:
	for p: Dictionary in DayakattamPuzzleData.PUZZLES:
		if p["goal"] == goal:
			return p
	return {}


# ---------- A plain second check ----------

## True if some rival could land on the token of `me` at `pos` with one throw, worked out by
## trying every rival token with every throw through the rules (not by walking routes here).
func _plain_exposed(s: L.State, me: int, pos: int) -> bool:
	if pos < 0 or pos >= L.HOME:
		return false
	var at := L.cell(me, pos)
	if L.is_safe(at):
		return false
	for r in L.COLOURS:
		if r == me or not s.seats[r] or s.places.has(r):
			continue
		for k in s.tokens_each:
			if s.tokens[r][k] == L.YARD:
				continue  # Coming in lands on a start square, which is safe.
			for v: int in L.THROWS:
				var to := L.target(s, r, k, v)
				if to >= 0 and to < L.HOME and L.cell(r, to) == at:
					return true
	return false


func _plain_all_safe(s: L.State, me: int) -> bool:
	for t in s.tokens_each:
		if _plain_exposed(s, me, s.tokens[me][t]):
			return false
	return true


func _plain_move(s: L.State, t: int) -> Array:
	var a := s.copy()
	var yard_before: int = 0
	for c in L.COLOURS:
		if c != s.turn:
			yard_before += (a.tokens[c] as Array).count(L.YARD)
	L.move(a, t)
	var yard_after: int = 0
	for c in L.COLOURS:
		if c != s.turn:
			yard_after += (a.tokens[c] as Array).count(L.YARD)
	return [a, yard_after > yard_before]


func _plain_meets(p: Dictionary, s: L.State, t: int) -> bool:
	var me := s.turn
	var res := _plain_move(s, t)
	var a: L.State = res[0]
	match str(p["goal"]):
		"capture":
			return res[1]
		"escape":
			return _plain_all_safe(a, me)
		"safe_capture":
			return res[1] and not _plain_exposed(a, me, a.tokens[me][t])
		"two":
			if a.phase != L.ROLL or a.turn != me or L.roll(a, int(p["rolls"][1])) != "move":
				return false
			for t2 in L.legal_moves(a):
				var res2 := _plain_move(a, t2)
				if (res[1] or res2[1]) and _plain_all_safe(res2[0], me):
					return true
	return false


# ---------- The set ----------

func test_a_hundred_puzzles_in_four_goals_easiest_first() -> void:
	var all: Array = DayakattamPuzzleData.PUZZLES
	assert_int(all.size()).is_equal(100)
	var by_goal := {}
	var last := 0
	for i in all.size():
		var p: Dictionary = all[i]
		assert_int(int(p["id"])).is_equal(i + 1)
		assert_int(int(p["difficulty"])).is_greater_equal(last)
		last = int(p["difficulty"])
		by_goal[p["goal"]] = int(by_goal.get(p["goal"], 0)) + 1
		var s := DayakattamPuzzles.rolled(p)
		assert_str(s.phase).override_failure_message("puzzle %d" % p["id"]).is_equal(L.MOVE)
		var legal := L.legal_moves(s)
		var squares := {}
		for t in legal:
			squares[s.tokens[s.turn][t]] = true
		assert_int(legal.size()).override_failure_message("puzzle %d" % p["id"]).is_greater_equal(3)
		assert_int(squares.size()).override_failure_message("puzzle %d" % p["id"]).is_equal(legal.size())
	assert_dict(by_goal).is_equal({"capture": 25, "escape": 25, "safe_capture": 25, "two": 25})
	assert_array(Games.puzzles("dayakattam")).is_equal(all)


func test_every_answer_is_the_only_one_checked_a_second_time_by_plain_play() -> void:
	for p: Dictionary in DayakattamPuzzleData.PUZZLES:
		var s := DayakattamPuzzles.rolled(p)
		var right := []
		for t in L.legal_moves(s):
			if _plain_meets(p, s, t):
				right.append(t)
		assert_array(right).override_failure_message("puzzle %d (%s): %s" % [p["id"], p["goal"], str(right)]).is_equal([int(p["answer"])])
		assert_array(Array(DayakattamPuzzles.answers(p, s))).is_equal([int(p["answer"])])
		if p["goal"] == "escape":  # There was danger to escape from.
			assert_bool(DayakattamPuzzles.exposed(DayakattamPuzzles.position(p), s.turn).is_empty()).is_false()


func test_every_wrong_token_says_why() -> void:
	for p: Dictionary in DayakattamPuzzleData.PUZZLES:
		var s := DayakattamPuzzles.rolled(p)
		for t in L.legal_moves(s):
			if t != int(p["answer"]):
				var why := DayakattamPuzzles.why_not(p, s, t)
				assert_str(why).override_failure_message("puzzle %d token %d" % [p["id"], t]).is_not_empty()
				assert_str(why).is_not_equal("That doesn't reach the goal.")


# ---------- The screen ----------

func test_tapping_the_answer_solves_the_puzzle_and_moves_on() -> void:
	Store.data["games"]["dayakattam"]["puzzles_solved"] = []
	var p := _first("capture")
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	var board: Node = scr.board
	assert_int(board.bottom_colour).is_equal(int(p["turn"]))
	assert_int(board.state.dice).is_equal(int(p["rolls"][0]))  # The die shows the roll.
	assert_bool(_texts(scr).has(DayakattamPuzzles.goal_text(p))).is_true()
	var me := int(p["turn"])
	var t := int(p["answer"])
	board._tap(board.token_pos(me, t, board.state.tokens[me][t]))
	assert_bool(scr._end_card.visible).is_true()
	assert_str(scr._end_title.text).is_equal("Solved!")
	assert_array(Store.puzzles_solved("dayakattam")).contains([int(p["id"])])
	assert_int(int(Store.next_puzzle("dayakattam", int(p["id"]))["id"])).is_equal(int(p["id"]) + 1)


func test_a_wrong_token_says_why_and_resets_for_another_try() -> void:
	var p := _first("safe_capture")
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	var board: Node = scr.board
	var me := int(p["turn"])
	var wrong := -1
	for t in L.legal_moves(board.state):
		if t != int(p["answer"]):
			wrong = t
	var why := DayakattamPuzzles.why_not(p, board.state, wrong)
	board._tap(board.token_pos(me, wrong, board.state.tokens[me][wrong]))
	assert_str(scr._feedback.text).is_equal("Not quite. " + why)
	assert_bool(board.interactive).is_false()
	var reset := false
	for i in 400:
		await get_tree().process_frame
		if scr.tries == 2:
			reset = true
			break
	assert_bool(reset).is_true()
	assert_str(scr._tries_label.text).is_equal("Try 2")
	assert_str(board.state.phase).is_equal(L.MOVE)
	assert_array(board.state.tokens).is_equal(DayakattamPuzzles.rolled(p).tokens)
	assert_bool(scr._end_card.visible).is_false()


func test_a_two_roll_puzzle_shows_the_second_roll_then_solves() -> void:
	var p := _first("two")
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	var board: Node = scr.board
	var me := int(p["turn"])
	assert_int(board.state.dice).is_equal(int(p["rolls"][0]))  # A throw that earns another.
	var t := int(p["answer"])
	board._tap(board.token_pos(me, t, board.state.tokens[me][t]))
	var second := false
	for i in 400:
		await get_tree().process_frame
		if scr._second and not board.busy:
			second = true
			break
	assert_bool(second).is_true()
	assert_int(board.state.dice).is_equal(int(p["rolls"][1]))
	var options := DayakattamPuzzles.second_answers(board.state, scr._took)
	assert_bool(options.is_empty()).is_false()
	board._tap(board.token_pos(me, options[0], board.state.tokens[me][options[0]]))
	assert_bool(scr._end_card.visible).is_true()


func test_show_answer_rings_the_token_and_the_page_has_a_puzzles_card() -> void:
	var p := _first("escape")
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	scr._reveal()
	var me := int(p["turn"])
	var t := int(p["answer"])
	var cell := L.cell(me, maxi(int(scr.board.state.tokens[me][t]), 0))
	assert_array(scr.board.focus_points).is_equal([cell])
	assert_bool(scr._answer_button.disabled).is_true()
	app.pop()
	await _frames(1)
	Store.data["games"]["dayakattam"]["puzzles_solved"] = [1, 2]
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	page.on_show()
	assert_bool(_texts(page).has("100 puzzles, easiest first  ·  2 solved")).is_true()
	page._open_puzzles()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("dayakattam_puzzle_screen.gd")
	assert_int(int(_top().puzzle["id"])).is_equal(3)
