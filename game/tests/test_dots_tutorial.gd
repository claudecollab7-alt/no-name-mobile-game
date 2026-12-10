extends GdUnitTestSuite
## Dots and Boxes lessons (BUILD_PLAN.md G12.6): each lesson's position and lines teach
## what it says (a box goes again, only safe lines, a whole chain, giving two away wins),
## playing them through by tapping with a turn of several lines, the first-play offer
## once for both boards, and the ways in (game page, rules card).

const D := preload("res://games/dots/dots_rules.gd")
const AI := preload("res://games/dots/ai/dots_opponent.gd")
const TutorialScreen := preload("res://shell/screens/dots_tutorial_screen.gd")
const GamePage := preload("res://shell/screens/dots_game_page.gd")

var app: Node
var _saved := {}
var _saved_last := {}


func before_test() -> void:
	for id in ["dots3", "dots5"]:
		_saved[id] = (Store.data["games"][id] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	for id in _saved:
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


## Plays a lesson's own lines from its position (the first accepted each time) until
## red's turn is over. Returns [the state, the lines drawn].
func _lesson_path(step: Dictionary) -> Array:
	var s := DotsTutorial.position(step)
	var drawn: Array = []
	while not D.is_over(s) and s.turn == 0:
		var ok := DotsTutorial.accepted(step, s, drawn.size())
		assert_bool(ok.is_empty()).override_failure_message("%s: nothing accepted for line %d" % [step["title"], drawn.size() + 1]).is_false()
		if ok.is_empty():
			break
		drawn.append(ok[0])
		D.play(s, ok[0])
	return [s, drawn]


## Both sides play perfectly to the end (Hard searches 3 x 3 to the end); red's score
## minus blue's.
func _perfect_margin(s: D.State) -> int:
	var ai := AI.new(7)
	var t := s.copy()
	while not D.is_over(t):
		D.play(t, ai.choose_move(t, "hard"))
	return t.score[0] - t.score[1]


func test_every_lesson_is_a_live_three_by_three_position_with_red_to_move() -> void:
	var steps := DotsTutorial.steps()
	assert_int(steps.size()).is_equal(5)
	for step: Dictionary in steps:
		var s := DotsTutorial.position(step)
		var name_of: String = step["title"]
		assert_int(s.size).is_equal(3)
		assert_int(s.turn).is_equal(0)
		assert_int(D.result(s)).override_failure_message(name_of).is_equal(D.ONGOING)
		assert_bool(DotsTutorial.accepted(step, s, 0).is_empty()).override_failure_message(name_of).is_false()
		# Each closed box has all four sides, each open box fewer, and the score agrees.
		var owned := [0, 0]
		for b in D.box_count(3):
			if s.boxes[b] >= 0:
				owned[s.boxes[b]] += 1
				assert_int(D.sides_drawn(s, b)).override_failure_message(name_of).is_equal(4)
			else:
				assert_int(D.sides_drawn(s, b)).override_failure_message(name_of).is_less(4)
		assert_array(Array(s.score)).override_failure_message(name_of).is_equal(owned)
		if s.last_move >= 0:
			assert_int(s.lines[s.last_move]).override_failure_message(name_of).is_equal(1)  # Blue drew it.
	# The first lesson is the real starting position.
	assert_str(D.key(DotsTutorial.position(steps[0]))).is_equal(D.key(D.new_game(3)))


func test_each_lesson_teaches_its_point() -> void:
	for step: Dictionary in DotsTutorial.steps():
		var start := DotsTutorial.position(step)
		var name_of: String = step["title"]
		var path := _lesson_path(step)
		var s: D.State = path[0]
		var drawn: Array = path[1]
		assert_int(drawn.size()).override_failure_message(name_of).is_equal((step["moves"] as Array).size())
		match str(step["check"]):
			"line":
				assert_int(D.closes(start, drawn[0])).is_equal(0)
				assert_int(s.turn).is_equal(1)
			"again":
				assert_int(D.closes(start, drawn[0])).override_failure_message(name_of).is_equal(1)
				var mid := D.after(start, drawn[0])
				assert_int(mid.turn).is_equal(0)  # Go again.
				for l in DotsTutorial.accepted(step, mid, 1):
					assert_int(D.closes(mid, l) + D.gives(mid, l)).override_failure_message(name_of).is_equal(0)
				assert_int(s.turn).is_equal(1)
			"safe":
				var ok := DotsTutorial.accepted(step, start, 0)
				var unsafe := 0
				for l in D.legal_moves(start):
					if not ok.has(l):
						unsafe += 1
						assert_int(D.gives(start, l)).override_failure_message(name_of).is_greater(0)
					else:
						assert_int(D.closes(start, l) + D.gives(start, l)).override_failure_message(name_of).is_equal(0)
				assert_int(ok.size()).override_failure_message(name_of).is_less_equal(3)
				assert_int(unsafe).override_failure_message(name_of).is_greater_equal(8)
			"chain":
				var at := start
				for l: int in drawn:
					assert_int(D.closes(at, l)).override_failure_message(name_of).is_equal(1)
					at = D.after(at, l)
				assert_int(D.result(s)).override_failure_message(name_of).is_equal(D.WIN_0)
			"control":
				# Take one, hand back two: blue then has to open the chain of four.
				assert_int(D.closes(start, drawn[0])).override_failure_message(name_of).is_equal(1)
				assert_int(D.closes(D.after(start, drawn[0]), drawn[1])).override_failure_message(name_of).is_equal(0)
				assert_int(s.turn).is_equal(1)
				assert_int(_perfect_margin(s)).override_failure_message(name_of).is_equal(3)  # 6 to 3.
				# Taking all three instead leaves red to open the four: 4 to 5.
				var greedy := start.copy()
				while true:
					var take := -1
					for l in D.legal_moves(greedy):
						if D.closes(greedy, l) > 0:
							take = l
					if take < 0:
						break
					D.play(greedy, take)
				assert_int(greedy.score[0]).is_equal(4)
				assert_int(_perfect_margin(greedy)).override_failure_message(name_of).is_equal(-1)
			_:
				fail("unknown check in " + name_of)


func test_the_lessons_play_through_by_tapping_and_lead_into_a_game() -> void:
	for id in ["dots3", "dots5"]:
		Store.data["games"][id]["tutorial_done"] = false
	app.push(TutorialScreen.create("dots5"))
	await _frames(2)
	var tut: Node = _top()
	assert_bool(_texts(tut).has("Learn Dots and Boxes")).is_true()
	var count := DotsTutorial.steps().size()
	for i in count:
		var step: Dictionary = DotsTutorial.steps()[i]
		var board: Node = tut.board
		for n in (step["moves"] as Array).size():
			assert_bool(tut._done_card.visible).override_failure_message("lesson %d ended early" % (i + 1)).is_false()
			assert_str(tut._text.text).is_equal(DotsTutorial.text_for(step, n))
			assert_bool(board.interactive).is_true()
			board._tap(board.only_moves[0])
			for k in 200:
				await get_tree().process_frame
				if not board.busy and not tut._waiting:
					break
		assert_bool(tut._done_card.visible).override_failure_message("lesson %d not completed" % (i + 1)).is_true()
		if i < count - 1:
			tut._next()
			await _frames(1)
	for id in ["dots3", "dots5"]:
		assert_bool(bool(Store.data["games"][id]["tutorial_done"])).is_true()
	tut._first_game()
	await _frames(1)
	assert_str(_top().get_script().resource_path).ends_with("dots_play_screen.gd")
	assert_str(_top().game_id).is_equal("dots5")
	assert_int(_top().me).is_equal(0)
	assert_str(_top().level).is_equal("easy")


func test_a_lesson_refuses_lines_that_do_not_teach_it() -> void:
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	tut.step_index = 2  # "Never the third side": a line giving a box its third side.
	tut._show_step()
	var key := D.key(tut.board.state)
	var bad := -1
	for l in D.legal_moves(tut.board.state):
		if not tut.board.only_moves.has(l):
			bad = l
			break
	assert_int(D.gives(tut.board.state, bad)).is_greater(0)
	tut.board._tap(bad)
	assert_str(D.key(tut.board.state)).is_equal(key)
	assert_bool(tut._done_card.visible).is_false()
	# In "Give two away", after the first box, taking the second is refused.
	tut.step_index = 4
	tut._show_step()
	tut.board._tap(D.down(3, 1, 0))
	tut.board.skip()
	await _frames(1)
	assert_int(tut.lines_drawn).is_equal(1)
	assert_str(tut._text.text).starts_with("Now don't take the next box.")
	key = D.key(tut.board.state)
	tut.board._tap(D.down(3, 2, 0))  # Would close the second box.
	assert_str(D.key(tut.board.state)).is_equal(key)
	assert_bool(tut._done_card.visible).is_false()


func test_the_first_play_offers_the_lessons_once_for_both_boards() -> void:
	for id in ["dots3", "dots5"]:
		var g: Dictionary = Store.data["games"][id]
		g["tutorial_done"] = false
		g["tutorial_offered"] = false
		g["played"] = 0
	Store.set_last("mode", "pass")
	app.push(GamePage.create("dots3"))
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("Learn to play")).is_true()
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to Dots and Boxes?")).is_true()
	(_buttons(app)["Learn first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("dots_tutorial_screen.gd")
	app.pop()
	await _frames(2)
	page._set_board("dots5")
	page._start()  # Asked once only, on either board.
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("dots_play_screen.gd")
	assert_str(_top().game_id).is_equal("dots5")


func test_the_rules_card_opens_the_lessons() -> void:
	Games.how_to_play(app, "dots3")
	await _frames(1)
	(_buttons(app)["Try the tutorial"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("dots_tutorial_screen.gd")
