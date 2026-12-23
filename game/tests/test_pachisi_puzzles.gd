extends GdUnitTestSuite
## Pachisi puzzles (BUILD_PLAN.md G15.7): the set (100, four goals, easiest first, some
## Escape puzzles answered by Pass), every answer proven a second time by a plain check
## that plays each rival's every throw with the game rules, the reasons given for wrong
## choices, and the screen: solving, a wrong piece, Pass as the answer, a two-throw puzzle,
## Show answer, and the page's Puzzles card.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Z := preload("res://games/pachisi/puzzles/pachisi_puzzles.gd")
const PuzzleScreen := preload("res://shell/screens/pachisi_puzzle_screen.gd")
const GamePage := preload("res://shell/screens/pachisi_game_page.gd")

var app: Node
var _saved := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"]["pachisi"] as Dictionary).duplicate(true)
	_saved_motion = Store.setting("reduce_motion")
	Store.data["settings"]["reduce_motion"] = true
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["pachisi"] = _saved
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


func _first(goal: String, pass_answer := false) -> Dictionary:
	for p: Dictionary in PachisiPuzzleData.PUZZLES:
		if p["goal"] == goal and (int(p["answer"]) == Z.PASS) == pass_answer:
			return p
	return {}


## Taps your piece `t` where it stands.
func _tap_piece(board: Node, me: int, t: int) -> void:
	board._tap(board.token_pos(me, t, board.state.tokens[me][t]))


# ---------- A plain second check ----------

## True if some rival could land on the piece of `me` at `pos` with one throw, worked out by
## playing every rival piece with every throw through the rules (P.roll and P.move on a
## copy whose turn is the rival's), not by the puzzle code.
func _plain_exposed(s: P.State, me: int, pos: int) -> bool:
	if pos < 0 or pos >= P.HOME:
		return false
	for r in P.COLOURS:
		if r == me or not s.seats[r] or s.places.has(r) or not P.rivals(s, me, r):
			continue
		for v: int in P.THROWS:
			var a := s.copy()
			a.turn = r
			a.phase = P.ROLL
			if P.roll(a, v) != "move":
				continue
			for k in a.tokens_each:  # Every piece, even waiting ones the rules list once.
				if P.target(a, r, k, v) < 0:
					continue
				var b := a.copy()
				P.move(b, k)
				for t in s.tokens_each:
					if s.tokens[me][t] == pos and b.tokens[me][t] == P.CHARKONI:
						return true
	return false


func _plain_all_safe(s: P.State, me: int) -> bool:
	for t in s.tokens_each:
		if _plain_exposed(s, me, s.tokens[me][t]):
			return false
	return true


func _waiting(s: P.State, me: int) -> int:
	var n := 0
	for c in P.COLOURS:
		if c != me and s.seats[c]:
			n += (s.tokens[c] as Array).count(P.CHARKONI)
	return n


func _plain_play(s: P.State, t: int) -> Array:
	var a := s.copy()
	if t == Z.PASS:
		P.pass_throw(a)
		return [a, false]
	var before := _waiting(a, s.turn)
	P.move(a, t)
	return [a, _waiting(a, s.turn) > before]


func _options(s: P.State) -> Array:
	var out := Array(P.legal_moves(s))
	out.append(Z.PASS)
	return out


func _plain_meets(p: Dictionary, s: P.State, t: int) -> bool:
	var me := s.turn
	var res := _plain_play(s, t)
	var a: P.State = res[0]
	match str(p["goal"]):
		"capture":
			return res[1]
		"escape":
			return _plain_all_safe(a, me)
		"safe_capture":
			return res[1] and not _plain_exposed(a, me, a.tokens[me][t])
		"two":
			if a.phase != P.ROLL or a.turn != me or P.roll(a, int(p["rolls"][1])) != "move":
				return false
			for t2: int in _options(a):
				var res2 := _plain_play(a, t2)
				if (res[1] or res2[1]) and _plain_all_safe(res2[0], me):
					return true
	return false


# ---------- The set ----------

func test_a_hundred_puzzles_in_four_goals_easiest_first() -> void:
	var all: Array = PachisiPuzzleData.PUZZLES
	assert_int(all.size()).is_equal(100)
	var by_goal := {}
	var last := 0
	var passes := 0
	var partners := 0
	for i in all.size():
		var p: Dictionary = all[i]
		assert_int(int(p["id"])).is_equal(i + 1)
		assert_int(int(p["difficulty"])).is_greater_equal(last)
		last = int(p["difficulty"])
		by_goal[p["goal"]] = int(by_goal.get(p["goal"], 0)) + 1
		if int(p["answer"]) == Z.PASS:
			passes += 1
		if bool(p["partners"]):
			partners += 1
		var s := PachisiPuzzles.rolled(p)
		assert_str(s.phase).override_failure_message("puzzle %d" % p["id"]).is_equal(P.MOVE)
		var legal := P.legal_moves(s)
		var squares := {}
		for t in legal:
			squares[s.tokens[s.turn][t]] = true
		assert_int(legal.size()).override_failure_message("puzzle %d" % p["id"]).is_greater_equal(3)
		assert_int(squares.size()).override_failure_message("puzzle %d" % p["id"]).is_equal(legal.size())
		if p["goal"] == "two":
			assert_bool(P.is_grace(int(p["rolls"][0]))).is_true()
	assert_dict(by_goal).is_equal({"capture": 25, "escape": 25, "safe_capture": 25, "two": 25})
	assert_int(passes).is_between(3, 8)  # Some Escape puzzles are answered by Pass.
	assert_int(partners).is_between(20, 80)  # Both ways of playing.
	assert_array(Games.puzzles("pachisi")).is_equal(all)


func test_every_answer_is_the_only_one_checked_a_second_time_by_plain_play() -> void:
	for p: Dictionary in PachisiPuzzleData.PUZZLES:
		var s := PachisiPuzzles.rolled(p)
		var right := []
		for t: int in _options(s):
			if _plain_meets(p, s, t):
				right.append(t)
		assert_array(right).override_failure_message("puzzle %d (%s): %s" % [p["id"], p["goal"], str(right)]).is_equal([int(p["answer"])])
		assert_array(PachisiPuzzles.answers(p, s)).is_equal([int(p["answer"])])
		if p["goal"] == "escape":  # Either there was danger to escape, or passing is the way to stay safe.
			var danger := not PachisiPuzzles.exposed(PachisiPuzzles.position(p), s.turn).is_empty()
			assert_bool(danger or int(p["answer"]) == Z.PASS).override_failure_message("puzzle %d" % p["id"]).is_true()


func test_every_wrong_choice_says_why() -> void:
	for p: Dictionary in PachisiPuzzleData.PUZZLES:
		var s := PachisiPuzzles.rolled(p)
		for t: int in _options(s):
			if t != int(p["answer"]):
				var why := PachisiPuzzles.why_not(p, s, t)
				assert_str(why).override_failure_message("puzzle %d choice %d" % [p["id"], t]).is_not_empty()
				assert_str(why).override_failure_message("puzzle %d choice %d" % [p["id"], t]).is_not_equal("That doesn't reach the goal.")


# ---------- The screen ----------

func test_tapping_the_answer_solves_the_puzzle_and_moves_on() -> void:
	Store.data["games"]["pachisi"]["puzzles_solved"] = []
	var p := _first("capture")
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	var board: Node = scr.board
	assert_int(board.bottom_colour).is_equal(int(p["turn"]))
	assert_int(board.state.dice).is_equal(int(p["rolls"][0]))  # The shells show the throw.
	assert_bool(_texts(scr).has(PachisiPuzzles.goal_text(p))).is_true()
	_tap_piece(board, int(p["turn"]), int(p["answer"]))
	assert_bool(scr._end_card.visible).is_true()
	assert_str(scr._end_title.text).is_equal("Solved!")
	assert_array(Store.puzzles_solved("pachisi")).contains([int(p["id"])])
	assert_int(int(Store.next_puzzle("pachisi", int(p["id"]))["id"])).is_equal(int(p["id"]) + 1)


func test_a_wrong_piece_says_why_and_resets_for_another_try() -> void:
	var p := _first("safe_capture")
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	var board: Node = scr.board
	var me := int(p["turn"])
	var wrong := -1
	for t in P.legal_moves(board.state):
		if t != int(p["answer"]):
			wrong = t
	var why := PachisiPuzzles.why_not(p, board.state, wrong)
	_tap_piece(board, me, wrong)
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
	assert_str(board.state.phase).is_equal(P.MOVE)
	assert_array(board.state.tokens).is_equal(PachisiPuzzles.rolled(p).tokens)
	assert_bool(scr._end_card.visible).is_false()


func test_pass_can_be_the_answer_and_a_wrong_pass_says_why() -> void:
	var p := _first("escape", true)
	assert_dict(p).is_not_empty()
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	scr._pass()
	assert_bool(scr._end_card.visible).is_true()
	app.pop()
	await _frames(1)
	var q := _first("capture")
	app.push(PuzzleScreen.create(q))
	await _frames(2)
	scr = _top()
	scr._pass()
	assert_str(scr._feedback.text).is_equal("Not quite. Passing captures nothing.")


func test_a_two_throw_puzzle_shows_the_second_throw_then_solves() -> void:
	var p := {}
	for c: Dictionary in PachisiPuzzleData.PUZZLES:
		if c["goal"] == "two" and int(c["answer"]) != Z.PASS:
			p = c
			break
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	var board: Node = scr.board
	var me := int(p["turn"])
	assert_int(board.state.dice).is_equal(int(p["rolls"][0]))  # A grace.
	_tap_piece(board, me, int(p["answer"]))
	var second := false
	for i in 400:
		await get_tree().process_frame
		if scr._second and not board.busy:
			second = true
			break
	assert_bool(second).is_true()
	assert_int(board.state.dice).is_equal(int(p["rolls"][1]))
	var options := PachisiPuzzles.second_answers(board.state, scr._took)
	assert_bool(options.is_empty()).is_false()
	if int(options[0]) == Z.PASS:
		scr._pass()
	else:
		_tap_piece(board, me, int(options[0]))
	assert_bool(scr._end_card.visible).is_true()


func test_show_answer_rings_the_piece_and_the_page_has_a_puzzles_card() -> void:
	var p := _first("escape")
	app.push(PuzzleScreen.create(p))
	await _frames(2)
	var scr: Node = _top()
	scr._reveal()
	var me := int(p["turn"])
	var t := int(p["answer"])
	var s: P.State = scr.board.state
	var pos: int = s.tokens[me][t]
	assert_array(scr.board.focus_points).is_equal([P.cell(me, pos if pos >= 0 else P.target(s, me, t, s.dice))])
	assert_bool(scr._answer_button.disabled).is_true()
	app.pop()
	await _frames(1)
	var q := _first("escape", true)
	app.push(PuzzleScreen.create(q))
	await _frames(2)
	_top()._reveal()
	assert_str(_top()._feedback.text).is_equal("The answer is to pass.")
	app.pop()
	await _frames(1)
	Store.data["games"]["pachisi"]["puzzles_solved"] = [1, 2]
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	page.on_show()
	assert_bool(_texts(page).has("100 puzzles, easiest first  ·  2 solved")).is_true()
	page._open_puzzles()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("pachisi_puzzle_screen.gd")
	assert_int(int(_top().puzzle["id"])).is_equal(3)
