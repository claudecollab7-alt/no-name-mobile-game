extends GdUnitTestSuite
## Ludo in the app (BUILD_PLAN.md G7.4): home card, game page with the seat setup (D84)
## and Classic / Quick (D87), the computer rolling and moving by itself, a move played
## for you when it's the only choice, pass and play, the roll history (D83), the race
## played out once only computers are left, places on the result card, and records.

const L := preload("res://games/ludo/ludo_rules.gd")
const GamePage := preload("res://shell/screens/ludo_game_page.gd")
const PlayScreen := preload("res://shell/screens/ludo_play_screen.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"]["ludo"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_stats = (Store.data["stats"] as Dictionary).duplicate(true)
	_saved_motion = Store.setting("reduce_motion")
	Store.data["settings"]["reduce_motion"] = true  # Quick animations for the tests.
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)


func after_test() -> void:
	Engine.time_scale = 1.0
	Store.data["games"]["ludo"] = _saved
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


## A position set by hand (tokens[colour] = [positions...]) with `turn` to roll.
func _pos(tokens: Array, turn: int, seats: Array, each := 4) -> L.State:
	var s := L.new_game(seats, each, turn)
	for c in L.COLOURS:
		for t in each:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else L.YARD
	return s


func _wait_for(cond: Callable, ms := 8000) -> bool:
	var stop := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < stop:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func test_the_home_card_opens_the_page_with_the_saved_seats() -> void:
	Store.set_last("ludo_seats", "computer,you,empty,player")
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Ludo")).is_greater_equal(1)
	home.open_game("ludo")
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("ludo_game_page.gd")
	assert_array(page.seats).is_equal(["computer", "you", "empty", "player"])
	var texts := _texts(page)
	for t in ["Red", "Green", "Yellow", "Blue", "You", "Player", "Computer", "Empty", "Classic", "Quick", "Easy", "Hard"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()


func test_the_seat_setup_keeps_one_you_and_needs_two_players_with_a_person() -> void:
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	page.seats = ["you", "empty", "computer", "empty"]
	page._set_seat(1, "you")  # Only one seat can be You: Red becomes a Player.
	assert_array(page.seats).is_equal(["player", "you", "computer", "empty"])
	page._set_seat(0, "empty")
	page._set_seat(2, "empty")
	assert_bool(page._play.disabled).is_true()
	assert_str(page._problem.text).is_equal("Choose at least two players.")
	page._set_seat(1, "computer")
	page._set_seat(3, "computer")
	assert_str(page._problem.text).is_equal("At least one seat needs a person: You or a Player.")
	assert_bool(page._level_row.visible).is_true()
	page._set_seat(1, "player")
	page._set_seat(3, "player")
	assert_bool(page._play.disabled).is_false()
	assert_bool(page._level_row.visible).is_false()  # No computer: no level to pick.
	page._set_length("quick")
	Store.data["games"]["ludo"]["tutorial_offered"] = true  # No lesson offer in the way.
	page._start()
	await _frames(3)
	var play: Node = _top()
	assert_str(play.get_script().resource_path).ends_with("ludo_play_screen.gd")
	assert_str(play.mode()).is_equal("pass")
	assert_int(play.board.state.tokens_each).is_equal(2)
	assert_array(play.board.state.seats).is_equal([false, true, false, true])
	assert_str(Store.last("ludo_seats")).is_equal("empty,player,empty,player")
	assert_str(Store.last("ludo_length")).is_equal("quick")
	assert_array(play.board.names).is_equal(["", "Player 1", "", "Player 2"])


func test_you_sit_bottom_left_and_tap_the_die_to_roll() -> void:
	app.push(PlayScreen.create(["computer", "empty", "you", "empty"], "classic", "easy"))
	await _frames(2)
	var play: Node = _top()
	assert_int(play.board.bottom_colour).is_equal(2)  # Yellow, your colour, turned to the bottom left.
	assert_str(play.mode()).is_equal("computer")
	play.board.set_state(_pos([], 2, [true, false, true, false]))
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).contains("Tap the die to roll.")
	play.dice.seed = 1
	play.board._tap(play.board.die_pos(2))
	play.board.skip()
	assert_int(play.board.state.rolls.size()).is_equal(1)
	assert_int(int(play.board.state.rolls[0][0])).is_equal(2)


func test_the_computer_rolls_and_moves_by_itself() -> void:
	Engine.time_scale = 6.0
	app.push(PlayScreen.create(["you", "empty", "computer", "empty"], "classic", "medium"))
	await _frames(2)
	var play: Node = _top()
	# Yellow (the computer) to roll, with a token out and one waiting in the yard.
	play.board.set_state(_pos([[10], [], [20]], 2, [true, false, true, false]))
	var moved := await _wait_for(func() -> bool: return play.board.state.turn == 0 and not play.board.busy)
	assert_bool(moved).is_true()
	assert_bool(play.board.state.rolls.size() >= 1).is_true()
	assert_int(int(play.board.state.rolls[0][0])).is_equal(2)
	assert_bool(play.board.interactive).is_true()


func test_a_move_that_is_the_only_choice_is_played_for_you() -> void:
	app.push(PlayScreen.create(["you", "empty", "computer", "empty"], "classic", "medium"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[10]], 0, [true, false, true, false]))
	play.board.roll_die(3)
	play.board.skip()
	var done := await _wait_for(func() -> bool: return play.board.state.tokens[0][0] == 13 and not play.board.busy, 3000)
	assert_bool(done).is_true()
	# Two tokens apart: you choose.
	play.board.set_state(_pos([[10, 20]], 0, [true, false, true, false]))
	play.board.roll_die(3)
	play.board.skip()
	await _frames(40)
	assert_str(play.board.state.phase).is_equal(L.MOVE)
	assert_str(play._hint.text).contains("You rolled a 3.")


func test_winning_against_the_computer_plays_out_the_rest_and_counts_your_place() -> void:
	var wins := Store.game_stat("ludo", "wins")
	var firsts := int(Store.data["games"]["ludo"]["places"][0])
	app.push(PlayScreen.create(["you", "computer", "computer", "empty"], "quick", "easy"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[55, 56], [3, -1], [9, -1]], 0, [true, true, true, false], 2))
	play.board.roll_die(1)
	play.board.skip()
	var ended := await _wait_for(func() -> bool: return _top() != play, 6000)
	assert_bool(ended).is_true()
	var result: Node = _top()
	assert_str(result.get_script().resource_path).ends_with("ludo_result_screen.gd")
	assert_int(play.board.state.places.size()).is_equal(3)  # The computers' race played out.
	assert_int(play.board.state.places[0]).is_equal(0)
	assert_int(Store.game_stat("ludo", "wins")).is_equal(wins + 1)
	assert_int(int(Store.data["games"]["ludo"]["places"][0])).is_equal(firsts + 1)
	var texts := _texts(result)
	assert_bool(texts.has("You win!")).is_true()
	assert_bool(texts.has("1st")).is_true()
	assert_bool(texts.has("You  ·  Red")).is_true()
	(_buttons(result)["Play again"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("ludo_play_screen.gd")
	assert_int(_top().board.state.tokens_each).is_equal(2)


func test_pass_and_play_names_the_winning_colour() -> void:
	var passed := Store.game_stat("ludo", "pass_games")
	app.push(PlayScreen.create(["player", "player", "empty", "empty"], "classic", "medium"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[10], [55, 56, 56, 56]], 1, [true, true, false, false]))
	assert_str(play._hint.text).contains("Green: tap the die to roll.")
	play.board.roll_die(1)
	play.board.skip()
	var ended := await _wait_for(func() -> bool: return _top() != play, 6000)
	assert_bool(ended).is_true()
	var texts := _texts(_top())
	assert_bool(texts.has("Green wins!")).is_true()
	assert_bool(texts.has("Player 2  ·  Green")).is_true()
	assert_int(Store.game_stat("ludo", "pass_games")).is_equal(passed + 1)


func test_the_roll_history_counts_each_players_rolls() -> void:
	app.push(PlayScreen.create(["you", "empty", "player", "empty"], "classic", "medium"))
	await _frames(2)
	var play: Node = _top()
	var s := _pos([], 0, [true, false, true, false])
	s.rolls = [[0, 6], [0, 3], [2, 6], [2, 6], [0, 1]]
	play.board.set_state(s)
	play._show_rolls()
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("Roll history")).is_true()
	assert_bool(texts.has("Every roll is random. Here is how the die has fallen for each player this game.")).is_true()
	assert_int(texts.count("3")).is_greater_equal(1)  # Red's three rolls in all.
	Modal.close_top(app)


func test_the_rules_card_and_the_profile() -> void:
	Games.how_to_play(app, "ludo")
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("How to play Ludo")).is_true()
	assert_bool(texts.has("Come out on a 6")).is_true()
	assert_bool(_buttons(app).has("Try the tutorial")).is_true()
	Modal.close_top(app)
	Store.data["games"]["ludo"]["places"] = [2, 1, 0, 3]
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(2)
	assert_bool(_texts(_top()).has("1st 2  ·  2nd 1  ·  3rd 0  ·  4th 3")).is_true()
