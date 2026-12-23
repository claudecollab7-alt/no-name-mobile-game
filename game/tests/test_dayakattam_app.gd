extends GdUnitTestSuite
## Dayakattam in the app (BUILD_PLAN.md G9.4): the home card and saved seats, the seat
## setup, your colour at the bottom and throwing the sticks, the computer throwing and
## moving by itself, a move played for you, the first-capture note and the reminder to
## capture, winning with the computers' race played out and the place recorded, the throw
## history, the rules card and the profile.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const GamePage := preload("res://shell/screens/dayakattam_game_page.gd")
const PlayScreen := preload("res://shell/screens/dayakattam_play_screen.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"]["dayakattam"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_stats = (Store.data["stats"] as Dictionary).duplicate(true)
	_saved_motion = Store.setting("reduce_motion")
	Store.data["settings"]["reduce_motion"] = true
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)


func after_test() -> void:
	Engine.time_scale = 1.0
	Store.data["games"]["dayakattam"] = _saved
	Store.data["last"] = _saved_last
	Store.data["stats"] = _saved_stats
	Store.data["settings"]["reduce_motion"] = _saved_motion
	Store.save_data()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _top() -> Node:
	return app._stack[-1] if not app._stack.is_empty() else null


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


func _pos(tokens: Array, turn: int, seats: Array, cut := [false, false, false, false]) -> D.State:
	var s := D.new_game(seats, turn)
	for c in D.COLOURS:
		for t in D.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else D.YARD
	s.cut = cut.duplicate()
	return s


func _wait_for(cond: Callable, ms := 8000) -> bool:
	var stop := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < stop:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func test_the_home_card_opens_the_page_with_the_saved_seats() -> void:
	Store.set_last("dayakattam_seats", "computer,you,empty,player")
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Dayakattam")).is_greater_equal(1)
	home.open_game("dayakattam")
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("dayakattam_game_page.gd")
	assert_array(page.seats).is_equal(["computer", "you", "empty", "player"])
	var texts := _texts(page)
	for t in ["Red", "Green", "Yellow", "Blue", "You", "Player", "Computer", "Empty", "Easy", "Hard"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()


func test_the_seat_setup_starts_the_game_and_is_remembered() -> void:
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	page.seats = ["you", "empty", "computer", "empty"]
	page._set_seat(0, "empty")
	page._set_seat(2, "empty")
	assert_bool(page._play.disabled).is_true()
	page._set_seat(1, "player")
	page._set_seat(3, "player")
	assert_bool(page._play.disabled).is_false()
	assert_bool(page._level_row.visible).is_false()
	Store.data["games"]["dayakattam"]["tutorial_offered"] = true  # No lesson offer in the way.
	page._start()
	await _frames(3)
	var play: Node = _top()
	assert_str(play.get_script().resource_path).ends_with("dayakattam_play_screen.gd")
	assert_str(play.mode()).is_equal("pass")
	assert_array(play.board.state.seats).is_equal([false, true, false, true])
	assert_str(Store.last("dayakattam_seats")).is_equal("empty,player,empty,player")


func test_you_sit_at_the_bottom_and_tap_the_sticks_to_throw() -> void:
	app.push(PlayScreen.create(["computer", "empty", "you", "empty"], "easy"))
	await _frames(2)
	var play: Node = _top()
	assert_int(play.board.bottom_colour).is_equal(2)
	play.board.set_state(_pos([], 2, [true, false, true, false]))
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).contains("Tap the sticks to throw.")
	play.board._tap(play.board.die_pos(2))
	play.board.skip()
	assert_int(play.board.state.rolls.size()).is_greater_equal(1)
	assert_int(int(play.board.state.rolls[0][0])).is_equal(2)
	assert_bool(D.THROWS.has(int(play.board.state.rolls[0][1]))).is_true()


func test_the_computer_throws_and_moves_by_itself() -> void:
	Engine.time_scale = 6.0
	app.push(PlayScreen.create(["you", "empty", "computer", "empty"], "medium"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[10], [], [5, 12]], 2, [true, false, true, false]))
	var moved := await _wait_for(func() -> bool: return play.board.state.turn == 0 and not play.board.busy)
	assert_bool(moved).is_true()
	assert_int(int(play.board.state.rolls[0][0])).is_equal(2)
	assert_bool(play.board.interactive).is_true()


func test_a_move_that_is_the_only_choice_is_played_for_you() -> void:
	app.push(PlayScreen.create(["you", "empty", "computer", "empty"], "medium"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[10]], 0, [true, false, true, false]))
	play.board.roll_die(3)
	play.board.skip()
	var done := await _wait_for(func() -> bool: return play.board.state.tokens[0][0] == 13 and not play.board.busy, 3000)
	assert_bool(done).is_true()


func test_a_first_capture_opens_the_way_in_and_the_hint_says_so() -> void:
	app.push(PlayScreen.create(["you", "player", "empty", "empty"], "medium"))
	await _frames(2)
	var play: Node = _top()
	# Red (you) at 18, near the turn, hasn't captured: a reminder.
	play.board.set_state(_pos([[18, 7], [16]], 0, [true, true, false, false]))
	assert_str(play._hint.text).contains("Capture a token first, or you'll go round again.")
	# A 3 takes the token at 7 onto Green's at its 16 (Red's 10).
	play.board.roll_die(3)
	play.board.skip()
	play.board._tap(play.board.token_pos(0, 1, 7))
	play.board.skip()
	assert_bool(play.board.state.cut[0]).is_true()
	assert_str(play._hint.text).contains("You captured: your tokens can now go in.")
	assert_bool(play._hint.text.contains("Capture a token first")).is_false()


func test_winning_plays_out_the_rest_and_counts_your_place() -> void:
	var wins := Store.game_stat("dayakattam", "wins")
	var firsts := int(Store.data["games"]["dayakattam"]["places"][0])
	app.push(PlayScreen.create(["you", "computer", "computer", "empty"], "easy"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[47, 48, 48, 48], [3], [9]], 0, [true, true, true, false], [true, false, false, false]))
	play.board.roll_die(1)
	play.board.skip()
	var ended := await _wait_for(func() -> bool: return _top() != play, 8000)
	assert_bool(ended).is_true()
	var result: Node = _top()
	assert_str(result.get_script().resource_path).ends_with("dayakattam_result_screen.gd")
	assert_int(play.board.state.places.size()).is_equal(3)
	assert_int(Store.game_stat("dayakattam", "wins")).is_equal(wins + 1)
	assert_int(int(Store.data["games"]["dayakattam"]["places"][0])).is_equal(firsts + 1)
	assert_bool(_texts(result).has("You win!")).is_true()
	(_buttons(result)["Play again"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("dayakattam_play_screen.gd")


func test_the_throw_history_counts_each_value_including_twelve() -> void:
	app.push(PlayScreen.create(["you", "empty", "player", "empty"], "medium"))
	await _frames(2)
	var play: Node = _top()
	var s := _pos([], 0, [true, false, true, false])
	s.rolls = [[0, 12], [0, 3], [2, 12], [2, 1]]
	play.board.set_state(s)
	play._show_rolls()
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("Throw history")).is_true()
	assert_bool(texts.has("12")).is_true()
	Modal.close_top(app)


func test_the_rules_card_and_the_profile() -> void:
	Games.how_to_play(app, "dayakattam")
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("How to play Dayakattam")).is_true()
	assert_bool(texts.has("Round, then in")).is_true()
	Modal.close_top(app)
	Store.data["games"]["dayakattam"]["places"] = [1, 2, 0, 0]
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(2)
	texts = _texts(_top())
	assert_bool(texts.has("Dayakattam")).is_true()
	assert_bool(texts.has("1st 1  ·  2nd 2  ·  3rd 0  ·  4th 0")).is_true()
