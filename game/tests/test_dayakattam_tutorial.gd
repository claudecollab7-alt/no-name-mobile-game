extends GdUnitTestSuite
## Dayakattam lessons (BUILD_PLAN.md G9.6): each lesson's position, throw and tokens teach
## what it says, playing them through by tapping the sticks and a token, a lesson refusing
## the token that doesn't teach it, the first-play offer, and the ways in (page, rules card).

const L := preload("res://games/dayakattam/dayakattam_rules.gd")
const TutorialScreen := preload("res://shell/screens/dayakattam_tutorial_screen.gd")
const GamePage := preload("res://shell/screens/dayakattam_game_page.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"]["dayakattam"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_motion = Store.setting("reduce_motion")
	Store.data["settings"]["reduce_motion"] = true
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["dayakattam"] = _saved
	Store.data["last"] = _saved_last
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


func _buttons(root: Node) -> Dictionary:
	var out := {}
	for b in root.find_children("*", "Button", true, false):
		out[(b as Button).text] = b
	return out


func test_every_lesson_is_a_live_position_with_red_to_roll() -> void:
	var steps := DayakattamTutorial.steps()
	assert_int(steps.size()).is_equal(5)
	for step: Dictionary in steps:
		var s := DayakattamTutorial.position(step)
		var name_of: String = step["title"]
		assert_int(s.turn).override_failure_message(name_of).is_equal(0)
		assert_str(s.phase).override_failure_message(name_of).is_equal(L.ROLL)
		assert_bool(L.THROWS.has(int(step["throw"]))).override_failure_message(name_of).is_true()
		assert_bool(DayakattamTutorial.accepted(step).is_empty()).override_failure_message(name_of).is_false()
		assert_int((step["text"] as String).length()).override_failure_message(name_of).is_less(130)
		# The ringed squares are where the accepted tokens land.
		var rolled := DayakattamTutorial.position(step)
		L.roll(rolled, int(step["throw"]))
		for pos: int in step["focus"]:
			var lands := false
			for t in DayakattamTutorial.accepted(step):
				lands = lands or L.target(rolled, 0, t, rolled.dice) == pos
			assert_bool(lands).override_failure_message(name_of).is_true()


func test_each_lesson_move_teaches_its_point() -> void:
	for step: Dictionary in DayakattamTutorial.steps():
		var name_of: String = step["title"]
		for t in DayakattamTutorial.accepted(step):
			var rolled := DayakattamTutorial.position(step)
			assert_str(L.roll(rolled, int(step["throw"]))).override_failure_message(name_of).is_equal("move")
			var moved := rolled.copy()
			L.move(moved, t)
			assert_bool(DayakattamTutorial.did(step, rolled, moved)).override_failure_message("%s, token %d" % [name_of, t]).is_true()
	# The capture lands on a square that isn't safe, on the Yellow token.
	assert_bool(L.is_safe(L.cell(0, 10))).is_false()
	assert_object(L.cell(2, 22)).is_equal(L.cell(0, 10))


func test_the_lessons_play_through_by_tapping_and_lead_into_a_game() -> void:
	Store.data["games"]["dayakattam"]["tutorial_done"] = false
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	assert_bool(_texts(tut).has("Learn Dayakattam")).is_true()
	var count := DayakattamTutorial.steps().size()
	for i in count:
		var board: Node = tut.board
		var step: Dictionary = DayakattamTutorial.steps()[i]
		board._tap(board.die_pos(0))
		board.skip()
		assert_int(board.state.dice).override_failure_message(str(step["title"])).is_equal(int(step["throw"]))
		var t: int = board.movable()[0]
		board._tap(board.token_pos(0, t, board.state.tokens[0][t]))
		for k in 200:
			await get_tree().process_frame
			if tut._done_card.visible:
				break
		assert_bool(tut._done_card.visible).override_failure_message("lesson %d not completed" % (i + 1)).is_true()
		assert_str(tut._done_text.text).contains(str(step["done"]))
		if i < count - 1:
			tut._next()
			await _frames(1)
	assert_bool(L.is_over(tut.board.state)).is_true()  # The last lesson wins the game.
	assert_bool(bool(Store.data["games"]["dayakattam"]["tutorial_done"])).is_true()
	tut._first_game()
	await _frames(1)
	assert_str(_top().get_script().resource_path).ends_with("dayakattam_play_screen.gd")
	assert_array(_top().seats).is_equal(["you", "empty", "computer", "empty"])
	assert_str(_top().level).is_equal("easy")


func test_a_lesson_refuses_the_token_that_does_not_teach_it() -> void:
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	tut.step_index = 1  # "Capture": only the token that captures.
	tut._show_step()
	var board: Node = tut.board
	board._tap(board.die_pos(0))
	board.skip()
	assert_array(Array(board.movable())).is_equal([0])
	assert_bool(L.legal_moves(board.state).has(1)).is_true()  # Token 1 could move in a game...
	board._tap(board.token_pos(0, 1, 2))  # ...but not here.
	await _frames(2)
	assert_int(board.state.tokens[0][1]).is_equal(2)
	assert_bool(tut._done_card.visible).is_false()


func test_the_first_play_offers_the_lessons_once() -> void:
	var g: Dictionary = Store.data["games"]["dayakattam"]
	g["tutorial_done"] = false
	g["tutorial_offered"] = false
	g["played"] = 0
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("Learn to play")).is_true()
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to Dayakattam?")).is_true()
	(_buttons(app)["Learn first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("dayakattam_tutorial_screen.gd")
	app.pop()
	await _frames(2)
	page._start()  # Asked once only.
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("dayakattam_play_screen.gd")


func test_the_rules_card_opens_the_lessons() -> void:
	Games.how_to_play(app, "dayakattam")
	await _frames(1)
	(_buttons(app)["Try the tutorial"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("dayakattam_tutorial_screen.gd")
