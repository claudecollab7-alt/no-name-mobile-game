extends GdUnitTestSuite
## Pachisi lessons (BUILD_PLAN.md G15.6): each lesson's position, throw and pieces teach
## what it says, playing them through by tapping the pad and a piece (and Pass in the
## passing lesson), a lesson refusing the piece that doesn't teach it, the first-play offer,
## and the ways in (page, rules card).

const P := preload("res://games/pachisi/pachisi_rules.gd")
const TutorialScreen := preload("res://shell/screens/pachisi_tutorial_screen.gd")
const GamePage := preload("res://shell/screens/pachisi_game_page.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"]["pachisi"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_motion = Store.setting("reduce_motion")
	Store.data["settings"]["reduce_motion"] = true
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["pachisi"] = _saved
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


func test_every_lesson_is_a_live_partners_position_with_red_to_throw() -> void:
	var steps := PachisiTutorial.steps()
	assert_int(steps.size()).is_equal(6)
	for step: Dictionary in steps:
		var s := PachisiTutorial.position(step)
		var name_of: String = step["title"]
		assert_bool(s.partners).override_failure_message(name_of).is_true()
		assert_int(s.turn).override_failure_message(name_of).is_equal(0)
		assert_str(s.phase).override_failure_message(name_of).is_equal(P.ROLL)
		assert_bool(P.THROWS.has(int(step["throw"]))).override_failure_message(name_of).is_true()
		assert_bool(PachisiTutorial.accepted(step).is_empty()).override_failure_message(name_of).is_false()
		assert_int((step["text"] as String).length()).override_failure_message(name_of).is_less(160)
		if bool(step.get("pass", false)):
			continue
		# The ringed squares are where the accepted pieces land.
		var rolled := PachisiTutorial.position(step)
		P.roll(rolled, int(step["throw"]))
		for pos: int in step["focus"]:
			var lands := false
			for t in PachisiTutorial.accepted(step):
				lands = lands or P.target(rolled, 0, t, rolled.dice) == pos
			assert_bool(lands).override_failure_message(name_of).is_true()


func test_each_lesson_teaches_its_point() -> void:
	for step: Dictionary in PachisiTutorial.steps():
		var name_of: String = step["title"]
		var rolled := PachisiTutorial.position(step)
		assert_str(P.roll(rolled, int(step["throw"]))).override_failure_message(name_of).is_equal("move")
		if bool(step.get("pass", false)):
			var after := rolled.copy()
			P.pass_throw(after)
			assert_bool(PachisiTutorial.did(step, rolled, after)).override_failure_message(name_of).is_true()
			continue
		for t in PachisiTutorial.accepted(step):
			var moved := rolled.copy()
			P.move(moved, t)
			assert_bool(PachisiTutorial.did(step, rolled, moved)).override_failure_message("%s, piece %d" % [name_of, t]).is_true()
	# The capture is on Yellow's piece, on a square that isn't a castle; the safe square is one.
	assert_object(P.cell(1, 32)).is_equal(P.cell(0, 15))
	assert_bool(P.is_castle(P.cell(0, 15))).is_false()
	assert_bool(P.is_castle(P.cell(0, 20))).is_true()
	assert_bool(P.is_castle(P.cell(0, 24))).is_true()
	# Black is close behind in the castle and passing lessons.
	assert_object(P.cell(3, 65)).is_equal(P.cell(0, 14))
	assert_object(P.cell(3, 72)).is_equal(P.cell(0, 21))


func test_the_lessons_play_through_by_tapping_and_lead_into_a_game() -> void:
	Store.data["games"]["pachisi"]["tutorial_done"] = false
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	assert_bool(_texts(tut).has("Learn Pachisi")).is_true()
	var count := PachisiTutorial.steps().size()
	for i in count:
		var board: Node = tut.board
		var step: Dictionary = PachisiTutorial.steps()[i]
		assert_bool(tut._pass_button.visible).override_failure_message(str(step["title"])).is_equal(bool(step.get("pass", false)))
		board._tap(board.pad_rect(0).get_center())
		board.skip()
		assert_int(board.state.dice).override_failure_message(str(step["title"])).is_equal(int(step["throw"]))
		if bool(step.get("pass", false)):
			assert_bool(board.interactive).is_false()  # Nothing to move: Pass is the lesson.
			assert_bool(tut._pass_button.disabled).is_false()
			tut._pass()
		else:
			var t: int = board.movable()[0]
			board._tap(board.token_pos(0, t, board.state.tokens[0][t]))
		for k in 200:
			await get_tree().process_frame
			if tut._done_card.visible:
				break
		assert_bool(tut._done_card.visible).override_failure_message("lesson %d not completed" % (i + 1)).is_true()
		assert_str(tut._done_text.text).contains(str(step["done"]))
		assert_bool(PachisiTutorial.did(step, tut.before, board.state)).override_failure_message(str(step["title"])).is_true()
		if i < count - 1:
			tut._next()
			await _frames(1)
	assert_bool(P.is_over(tut.board.state)).is_true()  # The last lesson wins the game for the team.
	assert_int(tut.board.state.team_won).is_equal(0)
	assert_bool(bool(Store.data["games"]["pachisi"]["tutorial_done"])).is_true()
	tut._first_game()
	await _frames(1)
	assert_str(_top().get_script().resource_path).ends_with("pachisi_play_screen.gd")
	assert_array(_top().seats).is_equal(["you", "computer", "computer", "computer"])
	assert_bool(_top().partners).is_true()
	assert_str(_top().level).is_equal("easy")


func test_a_lesson_refuses_the_piece_that_does_not_teach_it() -> void:
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	tut.step_index = 2  # "Capture": only the piece that captures.
	tut._show_step()
	var board: Node = tut.board
	board._tap(board.pad_rect(0).get_center())
	board.skip()
	assert_array(Array(board.movable())).is_equal([0])
	assert_bool(P.legal_moves(board.state).has(1)).is_true()  # Piece 1 could move in a game...
	board._tap(board.token_pos(0, 1, 0))  # ...but not here.
	await _frames(2)
	assert_int(board.state.tokens[0][1]).is_equal(0)
	assert_bool(tut._done_card.visible).is_false()


func test_the_first_play_offers_the_lessons_once() -> void:
	var g: Dictionary = Store.data["games"]["pachisi"]
	g["tutorial_done"] = false
	g["tutorial_offered"] = false
	g["played"] = 0
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("Learn to play")).is_true()
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to Pachisi?")).is_true()
	(_buttons(app)["Learn first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("pachisi_tutorial_screen.gd")
	app.pop()
	await _frames(2)
	page._start()  # Asked once only.
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("pachisi_play_screen.gd")


func test_the_rules_card_opens_the_lessons() -> void:
	Games.how_to_play(app, "pachisi")
	await _frames(1)
	(_buttons(app)["Try the tutorial"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("pachisi_tutorial_screen.gd")
