extends GdUnitTestSuite
## Snakes and Ladders in the app (BUILD_PLAN.md G8.3): the home card, the page with the
## board chip (D91) and the seats, tapping the die, hints that say what a roll did (with
## Paramapadham's virtue names), a computer rolling by itself, winning with the computers'
## race played out and the place kept on the right board's record, pass and play, the
## rules card and the profile.

const S := preload("res://games/snakes/snakes_rules.gd")
const GamePage := preload("res://shell/screens/snakes_game_page.gd")
const PlayScreen := preload("res://shell/screens/snakes_play_screen.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"] as Dictionary).duplicate(true)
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
	Store.data["games"] = _saved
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


func _at(board: String, pos: Array, turn: int, seats: Array) -> S.State:
	var s := S.new_game(board, seats, turn)
	for c in S.COLOURS:
		s.pos[c] = pos[c] if c < pos.size() else 0
	return s


func _wait_for(cond: Callable, ms := 8000) -> bool:
	var stop := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < stop:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func test_the_home_card_opens_the_page_with_the_saved_seats_and_board() -> void:
	Store.set_last("snakes_seats", "computer,you,empty,player")
	Store.set_last("snakes_board", "paramapadham")
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Snakes and Ladders")).is_greater_equal(1)
	home.open_game("snakes")
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("snakes_game_page.gd")
	assert_array(page.seats).is_equal(["computer", "you", "empty", "player"])
	assert_str(page.board).is_equal(S.PARAMAPADHAM)
	var texts := _texts(page)
	for t in ["Classic", "Paramapadham", "Red", "Blue", "You", "Player", "Computer", "Empty", "132 squares to Vaikuntha  ·  2 to 4 players  ·  about 8 min"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()
	assert_bool(texts.has("Easy")).is_false()  # No computer levels: the roll decides.


func test_the_board_chip_and_seats_start_the_right_game() -> void:
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	page.seats = ["you", "empty", "computer", "empty"]
	page._set_board(S.CLASSIC)
	page._set_seat(0, "empty")
	page._set_seat(2, "empty")
	assert_bool(page._play.disabled).is_true()
	page._set_seat(1, "you")
	page._set_seat(3, "player")
	page._set_board(S.PARAMAPADHAM)
	assert_bool(page._play.disabled).is_false()
	Store.data["games"]["snakes"]["tutorial_offered"] = true  # No lesson offer in the way.
	page._start()
	await _frames(3)
	var play: Node = _top()
	assert_str(play.get_script().resource_path).ends_with("snakes_play_screen.gd")
	assert_str(play.board.state.board).is_equal(S.PARAMAPADHAM)
	assert_str(play.game()).is_equal("paramapadham")
	assert_str(play.mode()).is_equal("pass")
	assert_array(play.board.state.seats).is_equal([false, true, false, true])
	assert_str(Store.last("snakes_board")).is_equal("paramapadham")
	assert_str(Store.last("snakes_seats")).is_equal("empty,you,empty,player")


func test_tapping_the_die_rolls_and_the_hint_says_what_happened() -> void:
	app.push(PlayScreen.create(["you", "empty", "computer", "empty"], S.CLASSIC))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_at(S.CLASSIC, [1, 0, 10], 0, [true, false, true, false]))
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).contains("Tap the die to roll.")
	play.dice.seed = 1
	play.board._tap(play.board.die_pos(0))
	play.board.skip()
	assert_int(play.board.state.rolls.size()).is_equal(1)
	# A roll of 2 from square 1 climbs the ladder at 3.
	play.board.set_state(_at(S.CLASSIC, [1, 0, 10], 0, [true, false, true, false]))
	play.board.roll_die(2)
	play.board.skip()
	assert_str(play._hint.text).contains("You climbed to 22.")
	assert_str(play._hint.text).contains("Computer")  # Yellow (Computer) is rolling next.


func test_paramapadham_names_the_virtue_and_waits_for_a_one() -> void:
	app.push(PlayScreen.create(["you", "empty", "player", "empty"], S.PARAMAPADHAM))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_at(S.PARAMAPADHAM, [0, 0, 1], 0, [true, false, true, false]))
	assert_str(play._hint.text).contains("A 1 brings you onto the board.")
	play.board.roll_die(3)
	play.board.skip()
	assert_str(play._hint.text).contains("You rolled a 3: a 1 is needed to begin.")
	play.board.roll_die(4)  # Yellow on 1: 5 is Kindness, up to 27.
	play.board.skip()
	assert_str(play._hint.text).contains("Kindness! Yellow climbed to 27.")


func test_the_computer_rolls_by_itself() -> void:
	Engine.time_scale = 6.0
	app.push(PlayScreen.create(["you", "empty", "computer", "empty"], S.CLASSIC))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_at(S.CLASSIC, [10, 0, 40], 2, [true, false, true, false]))
	var rolled := await _wait_for(func() -> bool: return play.board.state.turn == 0 and not play.board.busy)
	assert_bool(rolled).is_true()
	assert_int(int(play.board.state.rolls[0][0])).is_equal(2)
	assert_bool(play.board.interactive).is_true()


func test_winning_plays_out_the_rest_and_counts_on_the_right_board() -> void:
	var wins := Store.game_stat("paramapadham", "wins")
	var classic := Store.game_stat("snakes", "played")
	var firsts := int(Store.data["games"]["paramapadham"]["places"][0])
	app.push(PlayScreen.create(["you", "computer", "computer", "empty"], S.PARAMAPADHAM))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_at(S.PARAMAPADHAM, [130, 5, 9], 0, [true, true, true, false]))
	play.board.roll_die(2)
	play.board.skip()
	var ended := await _wait_for(func() -> bool: return _top() != play, 6000)
	assert_bool(ended).is_true()
	var result: Node = _top()
	assert_str(result.get_script().resource_path).ends_with("snakes_result_screen.gd")
	assert_int(play.board.state.places.size()).is_equal(3)  # The computers' race played out.
	assert_int(Store.game_stat("paramapadham", "wins")).is_equal(wins + 1)
	assert_int(int(Store.data["games"]["paramapadham"]["places"][0])).is_equal(firsts + 1)
	assert_int(Store.game_stat("snakes", "played")).is_equal(classic)  # The classic record is apart.
	var texts := _texts(result)
	assert_bool(texts.has("You win!")).is_true()
	assert_bool(texts.has("PARAMAPADHAM")).is_true()
	assert_bool(texts.has("You  ·  Red")).is_true()
	(_buttons(result)["Play again"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("snakes_play_screen.gd")
	assert_str(_top().board.state.board).is_equal(S.PARAMAPADHAM)


func test_pass_and_play_names_the_winning_colour() -> void:
	var passed := Store.game_stat("snakes", "pass_games")
	app.push(PlayScreen.create(["player", "player", "empty", "empty"], S.CLASSIC))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_at(S.CLASSIC, [10, 99], 1, [true, true, false, false]))
	assert_str(play._hint.text).contains("Green: tap the die to roll.")
	play.board.roll_die(1)
	play.board.skip()
	var ended := await _wait_for(func() -> bool: return _top() != play, 6000)
	assert_bool(ended).is_true()
	var texts := _texts(_top())
	assert_bool(texts.has("Green wins!")).is_true()
	assert_bool(texts.has("Player 2  ·  Green")).is_true()
	assert_int(Store.game_stat("snakes", "pass_games")).is_equal(passed + 1)


func test_the_rules_cards_and_the_profile() -> void:
	Games.how_to_play(app, "paramapadham")
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("How to play Paramapadham")).is_true()
	assert_bool(texts.has("Begin with a 1")).is_true()
	Modal.close_top(app)
	Games.how_to_play(app, "snakes")
	await _frames(1)
	assert_bool(_texts(app).has("Ladders and snakes")).is_true()
	Modal.close_top(app)
	Store.data["games"]["paramapadham"]["places"] = [3, 0, 1, 0]
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(2)
	texts = _texts(_top())
	assert_bool(texts.has("Snakes and Ladders")).is_true()
	assert_bool(texts.has("1st 3  ·  2nd 0  ·  3rd 1  ·  4th 0")).is_true()
