extends GdUnitTestSuite
## Hnefatafl lessons (BUILD_PLAN.md G14.6): each lesson on each board is a live position
## whose moves teach what it says; they play through by tapping, the other side answering
## where a lesson says so, on both boards, and lead into a game; moves that don't teach
## the point are refused; the first play offers the lessons once for both boards; the rules
## card opens them.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const TutorialScreen := preload("res://shell/screens/hnefatafl_tutorial_screen.gd")
const GamePage := preload("res://shell/screens/hnefatafl_game_page.gd")
const IDS := ["hnefatafl7", "hnefatafl11"]

var app: Node
var _saved := {}
var _saved_last := {}


func before_test() -> void:
	for id: String in IDS:
		_saved[id] = (Store.data["games"][id] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	for id: String in IDS:
		Store.data["games"][id] = _saved[id]
	Store.data["last"] = _saved_last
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


func _buttons(root: Node) -> Dictionary:
	var out := {}
	for b in root.find_children("*", "Button", true, false):
		out[(b as Button).text] = b
	return out


## Plays the open lesson to its end by tapping.
func _play_lesson(tut: Node) -> void:
	var board: Node = tut.board
	var size: int = tut.board_size
	for stage: Dictionary in tut._steps[tut.step_index]["stages"]:
		var stop := Time.get_ticks_msec() + 5000
		while not board.interactive and Time.get_ticks_msec() < stop:  # The other side answering.
			board.skip()
			await get_tree().process_frame
		assert_str(tut._text.text).is_equal(stage["text"])
		assert_bool(board.interactive).is_true()
		var m: int = board.only_moves[0]
		board._tap(H.from_of(size, m))
		board._tap(H.to_of(size, m))
		assert_bool(tut._done_card.visible).is_false()
		stop = Time.get_ticks_msec() + 5000
		while (board.busy or tut._waiting) and Time.get_ticks_msec() < stop:
			await get_tree().process_frame
	var stop := Time.get_ticks_msec() + 5000
	while not tut._done_card.visible and Time.get_ticks_msec() < stop:
		await get_tree().process_frame
	assert_bool(tut._done_card.visible).override_failure_message("lesson %d not completed" % (tut.step_index + 1)).is_true()
	assert_bool(board.interactive).is_false()


func test_every_lesson_is_a_live_position_for_its_side() -> void:
	for size: int in H.SIZES:
		var steps := HnefataflTutorial.steps(size)
		assert_int(steps.size()).is_equal(7 if size == 11 else 5)
		for step: Dictionary in steps:
			var name_of: String = "%s on %d" % [step["title"], size]
			var s := HnefataflTutorial.position(step, size)
			assert_int(s.size).is_equal(size)
			assert_int(s.turn).is_equal(int(step["side"]))
			assert_int(H.result(s)).override_failure_message(name_of).is_equal(H.ONGOING)
			assert_int(H.count(s, H.KING)).override_failure_message(name_of).is_equal(1)
			for p: String in step.get("pieces", []):
				var c := HnefataflTutorial.cell(size, p.substr(2))
				assert_bool(H.is_special(size, c) and p[0] != "k").override_failure_message(name_of + " " + p).is_false()
			# The hint isn't cut short: two lines on the card.
			for stage: Dictionary in step["stages"]:
				assert_int(str(stage["text"]).length()).override_failure_message(name_of).is_less_equal(100)


func test_each_lesson_move_teaches_its_point() -> void:
	for size: int in H.SIZES:
		for step: Dictionary in HnefataflTutorial.steps(size):
			var name_of: String = "%s on %d" % [step["title"], size]
			var s := HnefataflTutorial.position(step, size)
			var start := s.copy()
			var stages: Array = step["stages"]
			for i in stages.size():
				var ms := HnefataflTutorial.accepted(stages[i], s)
				assert_bool(ms.is_empty()).override_failure_message(name_of).is_false()
				if not stages[i]["moves"].has(HnefataflTutorial.ANY):
					assert_int(ms.size()).override_failure_message(name_of).is_equal((stages[i]["moves"] as Array).size())
				for m in ms:
					var a := H.after(s, m)
					var last := i == stages.size() - 1
					assert_bool(H.is_over(a)).override_failure_message(name_of).is_equal(last and step["check"] in ["escape", "king", "fort"])
				s = H.after(s, ms[0])
				var answer := HnefataflTutorial.reply(stages[i], size)
				if answer >= 0:
					assert_bool(H.is_legal(s, answer)).override_failure_message(name_of).is_true()
					s = H.after(s, answer)
					assert_bool(H.is_over(s)).is_false()
			var taken := H.count(start, H.DEFENDER) - H.count(s, H.DEFENDER)
			match str(step["check"]):
				"slide":
					assert_int(H.count(s, H.DEFENDER)).is_equal(H.count(start, H.DEFENDER))
					assert_int(HnefataflTutorial.accepted(stages[0], start).size()).is_greater(10)
				"capture":
					assert_int(taken).override_failure_message(name_of).is_equal(1)
				"corner":
					assert_int(taken).override_failure_message(name_of).is_equal(1)
					assert_int(s.board[HnefataflTutorial.cell(size, "a2")]).is_equal(H.EMPTY)
				"escape":
					assert_int(H.result(s)).override_failure_message(name_of).is_equal(H.WIN_1)
					assert_str(s.reason).is_equal(H.ESCAPED)
					# A fork: before the reply the king had two corners open.
					var fork := H.after(start, HnefataflTutorial.accepted(stages[0], start)[0])
					assert_int(load("res://shell/screens/hnefatafl_play_screen.gd").king_routes(fork)).override_failure_message(name_of).is_equal(2)
				"king":
					assert_int(H.result(s)).override_failure_message(name_of).is_equal(H.WIN_0)
					assert_str(s.reason).is_equal(H.KING_TAKEN)
				"shieldwall":
					assert_int(taken).override_failure_message(name_of).is_equal(2)
				"fort":
					assert_int(H.result(s)).override_failure_message(name_of).is_equal(H.WIN_1)
					assert_str(s.reason).is_equal(H.FORT)
					assert_bool(H.is_fort(start)).is_false()
				_:
					fail("unknown check in " + name_of)


func test_the_lessons_play_through_by_tapping_on_both_boards_and_lead_into_a_game() -> void:
	for id: String in IDS:
		for i2: String in IDS:
			Store.data["games"][i2]["tutorial_done"] = false
		app.push(TutorialScreen.create(id))
		await _frames(3)
		var tut: Node = _top()
		var name := "7 × 7" if id == "hnefatafl7" else "11 × 11"
		assert_bool(_texts(tut).has("Learn Hnefatafl " + name)).is_true()
		var count := HnefataflTutorial.steps(tut.board_size).size()
		var cell: float = tut.board.cell
		for i in count:
			assert_str(tut._counter.text).is_equal("%d / %d" % [i + 1, count])
			await _play_lesson(tut)
			await _frames(2)
			assert_float(tut.board.cell).override_failure_message("the board changed size in lesson %d" % (i + 1)).is_equal(cell)
			if i < count - 1:
				(_buttons(tut)["Next"] as Button).pressed.emit()
				await _frames(2)
		for i2: String in IDS:  # The lessons count for both boards.
			assert_bool(bool(Store.data["games"][i2]["tutorial_done"])).is_true()
		(_buttons(tut)["Play the computer"] as Button).pressed.emit()
		await _frames(1)
		var play: Node = _top()
		assert_str(play.get_script().resource_path).ends_with("hnefatafl_play_screen.gd")
		assert_str(play.game_id).is_equal(id)
		assert_int(play.me).is_equal(H.KINGS_SIDE)
		assert_str(play.level).is_equal("easy")
		app.home()
		await _frames(3)


func test_the_other_side_answers_before_the_lesson_goes_on() -> void:
	app.push(TutorialScreen.create("hnefatafl11"))
	await _frames(2)
	var tut: Node = _top()
	tut.step_index = 3  # The king's escape.
	tut._show_step()
	var c := func(n: String) -> int: return HnefataflTutorial.cell(11, n)
	tut.board._tap(c.call("c4"))
	tut.board._tap(c.call("c1"))
	tut.board.skip()
	await _frames(1)
	assert_str(tut._text.text).is_equal("Now the attackers answer…")
	assert_bool(tut.board.interactive).is_false()
	var stop := Time.get_ticks_msec() + 3000
	while tut.stage_index == 0 and Time.get_ticks_msec() < stop:
		tut.board.skip()
		await get_tree().process_frame
	assert_int(tut.board.state.board[c.call("e1")]).is_equal(H.ATTACKER)
	assert_int(tut.board.state.turn).is_equal(H.KINGS_SIDE)
	assert_str(tut._text.text).is_equal("The attackers can only block one way. Slide the king into the other corner.")
	assert_bool(tut.board.interactive).is_true()
	assert_array(Array(tut.board.only_moves)).is_equal([H.encode(11, c.call("c1"), c.call("a1"))])


func test_a_lesson_refuses_moves_that_do_not_teach_it() -> void:
	app.push(TutorialScreen.create("hnefatafl7"))
	await _frames(2)
	var tut: Node = _top()
	tut.step_index = 1  # "Capture": only g5 to d5.
	tut._show_step()
	var c := func(n: String) -> int: return HnefataflTutorial.cell(7, n)
	var start := H.key(tut.board.state)
	tut.board._tap(c.call("b5"))
	assert_int(tut.board.picked()).is_equal(-1)
	tut.board._tap(c.call("g5"))
	tut.board._tap(c.call("e5"))  # Not far enough to capture.
	assert_str(H.key(tut.board.state)).is_equal(start)
	assert_bool(tut._done_card.visible).is_false()
	tut.board._tap(c.call("d5"))
	assert_str(H.key(tut.board.state)).is_not_equal(start)


func test_the_first_play_offers_the_lessons_once_for_both_boards() -> void:
	for id: String in IDS:
		var g: Dictionary = Store.data["games"][id]
		g["tutorial_done"] = false
		g["tutorial_offered"] = false
		g["played"] = 0
	Store.set_last("mode", "pass")
	app.push(GamePage.create("hnefatafl11"))
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("Learn to play")).is_true()
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to Hnefatafl?")).is_true()
	(_buttons(app)["Learn first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("hnefatafl_tutorial_screen.gd")
	assert_int(_top().board_size).is_equal(11)
	app.pop()
	await _frames(2)
	page._set_board("hnefatafl7")
	page._start()  # Asked once only, on either board.
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("hnefatafl_play_screen.gd")


func test_the_rules_card_opens_the_lessons_for_its_board() -> void:
	Games.how_to_play(app, "hnefatafl11")
	await _frames(1)
	(_buttons(app)["Try the tutorial"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("hnefatafl_tutorial_screen.gd")
	assert_int(_top().board_size).is_equal(11)
