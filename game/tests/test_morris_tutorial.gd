extends GdUnitTestSuite
## Nine Men's Morris lessons (BUILD_PLAN.md G11.6): each lesson's position and moves teach
## what it says, playing them through by tapping (a mill asks for its take), the
## first-play offer, and the ways in (game page, rules card).

const M := preload("res://games/morris/morris_rules.gd")
const TutorialScreen := preload("res://shell/screens/morris_tutorial_screen.gd")
const GamePage := preload("res://shell/screens/morris_game_page.gd")

var app: Node
var _saved := {}
var _saved_last := {}


func before_test() -> void:
	_saved = (Store.data["games"]["morris"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["morris"] = _saved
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


func test_every_lesson_is_a_live_position_with_light_to_move() -> void:
	var steps := MorrisTutorial.steps()
	assert_int(steps.size()).is_equal(5)
	for step: Dictionary in steps:
		var s := MorrisTutorial.position(step)
		var name_of: String = step["title"]
		assert_int(s.turn).is_equal(0)
		assert_int(M.result(s)).override_failure_message(name_of).is_equal(M.ONGOING)
		assert_bool(MorrisTutorial.accepted(step).is_empty()).override_failure_message(name_of).is_false()
		# Each player has no more than nine stones, and light has placed at least as many.
		for p in 2:
			assert_int(M.pieces_left(s, p)).override_failure_message(name_of).is_less_equal(M.PIECES)
		assert_int(M.PIECES - s.in_hand[0]).override_failure_message(name_of).is_greater_equal(M.PIECES - s.in_hand[1])
		for p in MorrisTutorial.focus_points(step):
			var used := false
			for m in MorrisTutorial.accepted(step):
				used = used or M.from_of(m) == p or M.to_of(m) == p
			assert_bool(used).override_failure_message(name_of).is_true()
	# The first lesson is the real starting position.
	assert_str(M.key(MorrisTutorial.position(steps[0]))).is_equal(M.key(M.new_game()))


func test_each_lesson_move_teaches_its_point() -> void:
	for step: Dictionary in MorrisTutorial.steps():
		var s := MorrisTutorial.position(step)
		var name_of: String = step["title"]
		for m in MorrisTutorial.accepted(step):
			var from := M.from_of(m)
			var to := M.to_of(m)
			var take := M.take_of(m)
			var a := M.after(s, m)
			match str(step["check"]):
				"place":
					assert_int(from).override_failure_message(name_of).is_equal(M.NONE)
					assert_int(take).override_failure_message(name_of).is_equal(M.NONE)
				"mill":
					assert_int(take).override_failure_message(name_of).is_not_equal(M.NONE)
					assert_bool(M.in_mill(a.board, to)).override_failure_message(name_of).is_true()
				"safe":
					# Dark has a mill, and the stone taken is the one outside it.
					assert_int(take).override_failure_message(name_of).is_not_equal(M.NONE)
					assert_bool(M.in_mill(s.board, take)).override_failure_message(name_of).is_false()
					var guarded := 0
					for p in M.POINTS_COUNT:
						if s.board[p] == 1 and M.in_mill(s.board, p):
							guarded += 1
					assert_int(guarded).override_failure_message(name_of).is_greater_equal(3)
				"move":
					assert_bool(M.neighbours(from).has(to)).override_failure_message(name_of).is_true()
					assert_bool(M.can_fly(s, 0)).override_failure_message(name_of).is_false()
					assert_int(take).override_failure_message(name_of).is_not_equal(M.NONE)
				"fly":
					assert_bool(M.can_fly(s, 0)).override_failure_message(name_of).is_true()
					assert_bool(M.neighbours(from).has(to)).override_failure_message(name_of).is_false()
					assert_int(take).override_failure_message(name_of).is_not_equal(M.NONE)
				_:
					fail("unknown check in " + name_of)
			assert_int(M.result(a)).override_failure_message(name_of).is_equal(M.ONGOING)


## Plays the lesson's first accepted move by tapping, as a player would.
func _tap_through(board: Node, m: int) -> void:
	var from := M.from_of(m)
	if from != M.NONE:
		board._tap(from)
	board._tap(M.to_of(m))
	if M.take_of(m) != M.NONE:
		board._tap(M.take_of(m))


func test_the_lessons_play_through_by_tapping_and_lead_into_a_game() -> void:
	Store.data["games"]["morris"]["tutorial_done"] = false
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	assert_bool(_texts(tut).has("Learn Nine Men's Morris")).is_true()
	var count := MorrisTutorial.steps().size()
	for i in count:
		var board: Node = tut.board
		var m: int = board.only_moves[0]
		if M.take_of(m) != M.NONE:
			# The mill asks for its take before the lesson is done.
			if M.from_of(m) != M.NONE:
				board._tap(M.from_of(m))
			board._tap(M.to_of(m))
			assert_int(board.pending).is_equal(M.to_of(m))
			assert_str(tut._text.text).starts_with("A mill!")
			assert_bool(tut._done_card.visible).is_false()
			board._tap(M.take_of(m))
		else:
			_tap_through(board, m)
		for k in 200:
			await get_tree().process_frame
			if tut._done_card.visible:
				break
		assert_bool(tut._done_card.visible).override_failure_message("lesson %d not completed" % (i + 1)).is_true()
		assert_int(board.state.last_move).is_equal(m)
		if i < count - 1:
			tut._next()
			await _frames(1)
	assert_bool(bool(Store.data["games"]["morris"]["tutorial_done"])).is_true()
	tut._first_game()
	await _frames(1)
	assert_str(_top().get_script().resource_path).ends_with("morris_play_screen.gd")
	assert_int(_top().me).is_equal(0)
	assert_str(_top().level).is_equal("easy")


func test_a_lesson_refuses_moves_that_do_not_teach_it() -> void:
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	tut.step_index = 1  # "Make a mill": only the end of the top line.
	tut._show_step()
	var before := M.key(tut.board.state)
	tut.board._tap(5)
	assert_str(M.key(tut.board.state)).is_equal(before)
	assert_int(tut.board.pending).is_equal(-1)
	assert_bool(tut._done_card.visible).is_false()
	# In the safe-stones lesson only the loose stone may be taken.
	tut.step_index = 2
	tut._show_step()
	tut.board._tap(23)
	assert_int(tut.board.pending).is_equal(23)
	tut.board._tap(0)  # In dark's mill: refused.
	assert_int(tut.board.pending).is_equal(23)
	assert_int(tut.board.state.board[0]).is_equal(1)


func test_the_first_play_offers_the_lessons_once() -> void:
	var g: Dictionary = Store.data["games"]["morris"]
	g["tutorial_done"] = false
	g["tutorial_offered"] = false
	g["played"] = 0
	Store.set_last("mode", "pass")
	app.push(GamePage.create("morris"))
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("Learn to play")).is_true()
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to Nine Men's Morris?")).is_true()
	(_buttons(app)["Learn first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("morris_tutorial_screen.gd")
	app.pop()
	await _frames(2)
	page._start()  # Asked once only.
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("morris_play_screen.gd")


func test_the_rules_card_opens_the_lessons() -> void:
	Games.how_to_play(app, "morris")
	await _frames(1)
	(_buttons(app)["Try the tutorial"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("morris_tutorial_screen.gd")
