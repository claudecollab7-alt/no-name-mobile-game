extends GdUnitTestSuite
## The Snakes and Ladders walkthrough (BUILD_PLAN.md G8.6): each step's roll does what it
## teaches, playing it through by tapping the die into a first game, the first-play offer,
## and the ways in (page card, both rules cards).

const S := preload("res://games/snakes/snakes_rules.gd")
const TutorialScreen := preload("res://shell/screens/snakes_tutorial_screen.gd")
const GamePage := preload("res://shell/screens/snakes_game_page.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_motion = Store.setting("reduce_motion")
	Store.data["settings"]["reduce_motion"] = true
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"] = _saved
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


func test_each_step_s_roll_does_what_it_teaches() -> void:
	var steps := SnakesTutorial.steps()
	assert_int(steps.size()).is_equal(4)
	for step: Dictionary in steps:
		var s := SnakesTutorial.position(step)
		assert_int(s.turn).is_equal(0)
		assert_bool(S.jump(S.CLASSIC, int(step["yellow"])) == int(step["yellow"])).override_failure_message(str(step["title"])).is_true()
		var r := S.roll(s, int(step["roll"]))
		assert_bool(SnakesTutorial.did(step, r)).override_failure_message(str(step["title"])).is_true()
		assert_int((step["text"] as String).length()).is_less(110)


func test_the_walkthrough_plays_through_by_tapping_and_leads_into_a_game() -> void:
	for id: String in ["snakes", "paramapadham"]:
		Store.data["games"][id]["tutorial_done"] = false
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	assert_bool(_texts(tut).has("Learn Snakes and Ladders")).is_true()
	var count := SnakesTutorial.steps().size()
	for i in count:
		var board: Node = tut.board
		board._tap(board.die_pos(0))
		for k in 200:
			await get_tree().process_frame
			if tut._done_card.visible:
				break
		assert_bool(tut._done_card.visible).override_failure_message("step %d not completed" % (i + 1)).is_true()
		assert_int(board.state.dice).is_equal(int(SnakesTutorial.steps()[i]["roll"]))
		if i < count - 1:
			tut._next()
			await _frames(1)
	assert_bool(S.is_over(tut.board.state)).is_true()  # The last step wins the game.
	assert_bool(bool(Store.data["games"]["snakes"]["tutorial_done"])).is_true()
	assert_bool(bool(Store.data["games"]["paramapadham"]["tutorial_done"])).is_true()
	tut._first_game()
	await _frames(1)
	assert_str(_top().get_script().resource_path).ends_with("snakes_play_screen.gd")
	assert_array(_top().seats).is_equal(["you", "empty", "computer", "empty"])
	assert_str(_top().board_id).is_equal(S.CLASSIC)


func test_a_second_tap_doesn_t_roll_again() -> void:
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	var board: Node = tut.board
	board._tap(board.die_pos(0))
	board.skip()
	board._tap(board.die_pos(2))  # Yellow's turn now: the lesson doesn't roll for it.
	await _frames(2)
	assert_int(board.state.rolls.size()).is_equal(1)


func test_the_first_play_offers_the_walkthrough_once() -> void:
	for id: String in ["snakes", "paramapadham"]:
		var g: Dictionary = Store.data["games"][id]
		g["tutorial_done"] = false
		g["tutorial_offered"] = false
		g["played"] = 0
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("Learn to play")).is_true()
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to Snakes and Ladders?")).is_true()
	(_buttons(app)["Learn first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("snakes_tutorial_screen.gd")
	app.pop()
	await _frames(2)
	page._start()  # Asked once only.
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("snakes_play_screen.gd")


func test_both_rules_cards_open_the_walkthrough() -> void:
	for id: String in ["snakes", "paramapadham"]:
		Games.how_to_play(app, id)
		await _frames(1)
		(_buttons(app)["Try the tutorial"] as Button).pressed.emit()
		await _frames(2)
		assert_str(_top().get_script().resource_path).ends_with("snakes_tutorial_screen.gd")
		app.pop()
		await _frames(2)
