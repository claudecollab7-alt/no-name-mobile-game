extends GdUnitTestSuite
## Pachisi in the app (BUILD_PLAN.md G15.4): the home card and the saved seats and mode,
## Partners and Alone on the page (a Partner seat, a team with no player), You playing both
## your team's colours, your arm at the bottom and tapping your pad to throw, the computer
## throwing and moving by itself and passing to wait on a castle, a move played for you but
## not from a castle, Pass, a team win and an alone win recorded, the throw history, the
## rules card and the profile.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const GamePage := preload("res://shell/screens/pachisi_game_page.gd")
const PlayScreen := preload("res://shell/screens/pachisi_play_screen.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}
var _saved_motion: Variant


func before_test() -> void:
	_saved = (Store.data["games"]["pachisi"] as Dictionary).duplicate(true)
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
	Store.data["games"]["pachisi"] = _saved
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


## Every playing colour started; missing pieces wait in the Charkoni.
func _pos(tokens: Array, turn: int, partners: bool, seats := [true, true, true, true]) -> P.State:
	var s := P.new_game(partners, seats, turn)
	s.started = [true, true, true, true]
	for c in P.COLOURS:
		for t in P.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else P.CHARKONI
	return s


func _wait_for(cond: Callable, ms := 8000) -> bool:
	var stop := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < stop:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func test_the_home_card_opens_the_page_with_the_saved_seats_and_mode() -> void:
	Store.set_last("pachisi_seats", "computer,you,empty,player")
	Store.set_last("pachisi_mode", "alone")
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Pachisi")).is_greater_equal(1)
	home.open_game("pachisi")
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("pachisi_game_page.gd")
	assert_array(page.seats).is_equal(["computer", "you", "empty", "player"])
	assert_bool(page.partners).is_false()
	var texts := _texts(page)
	for t in ["Red", "Yellow", "Green", "Black", "Partners", "Alone", "You", "Player", "Computer", "Empty", "Easy", "Hard"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()


func test_partners_and_alone_on_the_page() -> void:
	app.push(GamePage.create())
	await _frames(2)
	var page: Node = _top()
	page.seats = ["you", "computer", "computer", "computer"]
	page._set_mode(true)
	assert_bool(_texts(page).has("Partner")).is_true()  # The fourth choice in Partners.
	assert_bool(_texts(page).has("Empty")).is_false()
	page._set_seat(1, "empty")
	page._set_seat(3, "empty")  # Yellow and Black both left to each other: no player.
	assert_bool(page._play.disabled).is_true()
	assert_str(page._problem.text).contains("Each team needs a player")
	page._set_seat(1, "player")
	assert_bool(page._play.disabled).is_false()
	page._set_mode(false)  # Alone, the same seats are three players.
	assert_bool(_texts(page).has("Empty")).is_true()
	assert_bool(page._play.disabled).is_false()
	assert_str(page._length_line.text).contains("13")
	page._set_seat(1, "empty")
	page._set_seat(2, "empty")
	page._set_seat(3, "empty")
	assert_bool(page._play.disabled).is_true()  # One player alone.
	page._set_seat(2, "computer")
	Store.data["games"]["pachisi"]["tutorial_offered"] = true  # No lesson offer in the way.
	page._start()
	await _frames(3)
	var play: Node = _top()
	assert_str(play.get_script().resource_path).ends_with("pachisi_play_screen.gd")
	assert_bool(play.board.state.partners).is_false()
	assert_array(play.board.state.seats).is_equal([true, false, true, false])
	assert_str(Store.last("pachisi_mode")).is_equal("alone")
	assert_str(Store.last("pachisi_seats")).is_equal("you,empty,computer,empty")


func test_you_can_play_both_of_your_team_s_colours() -> void:
	app.push(PlayScreen.create(["you", "computer", "empty", "computer"], true, "easy"))
	await _frames(2)
	var play: Node = _top()
	assert_array(play.played).is_equal(["you", "computer", "you", "computer"])
	assert_str(play.mode()).is_equal("computer")
	assert_str(play.names()[2]).is_equal("You")
	assert_array(play.board.state.seats).is_equal([true, true, true, true])
	play.board.set_state(_pos([[10], [], [20], []], 2, true))
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).contains("Your turn with Green")


func test_your_arm_is_at_the_bottom_and_your_pad_throws() -> void:
	app.push(PlayScreen.create(["computer", "empty", "you", "empty"], false, "easy"))
	await _frames(2)
	var play: Node = _top()
	assert_int(play.board.bottom_colour).is_equal(2)
	play.board.set_state(_pos([[10], [], [12]], 2, false, [true, false, true, false]))
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).contains("Tap your pad to throw the shells.")
	play.board._tap(play.board.die_pos(2))
	play.board.skip()
	assert_int(play.board.state.rolls.size()).is_greater_equal(1)
	assert_int(int(play.board.state.rolls[0][0])).is_equal(2)
	assert_bool(P.THROWS.has(int(play.board.state.rolls[0][1]))).is_true()


func test_the_computer_throws_and_moves_by_itself() -> void:
	Engine.time_scale = 6.0
	app.push(PlayScreen.create(["you", "empty", "computer", "empty"], false, "medium"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[10], [], [5, 12]], 2, false, [true, false, true, false]))
	var moved := await _wait_for(func() -> bool: return play.board.state.turn == 0 and not play.board.busy)
	assert_bool(moved).is_true()
	assert_int(int(play.board.state.rolls[0][0])).is_equal(2)
	assert_bool(play.board.interactive).is_true()


func test_the_computer_passes_to_wait_on_a_castle() -> void:
	# Red's last piece waits on the castle at 24 with Green's pieces close behind 26.
	app.push(PlayScreen.create(["computer", "empty", "you", "empty"], false, "hard"))
	await _frames(2)
	var play: Node = _top()
	var s := _pos([[24, P.HOME, P.HOME, P.HOME], [], [55, 56, 57]], 0, false, [true, false, true, false])
	P.roll(s, 2)
	play.board.set_state(s)
	var passed := await _wait_for(func() -> bool: return play.board.state.turn == 2, 3000)
	assert_bool(passed).is_true()
	assert_int(play.board.state.tokens[0][0]).is_equal(24)
	assert_str(play._hint.text).contains("Red (Computer) passed.")


func test_a_single_choice_is_played_for_you_but_not_from_a_castle() -> void:
	app.push(PlayScreen.create(["you", "empty", "computer", "empty"], false, "medium"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[10, P.HOME, P.HOME, P.HOME]], 0, false, [true, false, true, false]))
	play.board.roll_die(3)
	play.board.skip()
	var done := await _wait_for(func() -> bool: return play.board.state.tokens[0][0] == 13 and not play.board.busy, 3000)
	assert_bool(done).is_true()
	# On the castle at 24 it waits for you: move, or Pass.
	play.board.set_state(_pos([[24, P.HOME, P.HOME, P.HOME]], 0, false, [true, false, true, false]))
	play.board.roll_die(3)
	play.board.skip()
	await get_tree().create_timer(PlayScreen.AUTO_PAUSE + 0.2).timeout
	assert_int(play.board.state.tokens[0][0]).is_equal(24)
	assert_str(play.board.state.phase).is_equal(P.MOVE)
	assert_bool(play._pass_button.disabled).is_false()
	assert_str(play._hint.text).contains("or Pass")
	play._pass_button.pressed.emit()
	assert_int(play.board.state.turn).is_equal(2)
	assert_int(play.board.state.tokens[0][0]).is_equal(24)
	assert_str(play._hint.text).contains("You passed.")
	assert_bool(play._pass_button.disabled).is_true()


func test_a_team_win_is_recorded() -> void:
	var wins := Store.game_stat("pachisi", "partners_wins")
	var played := Store.game_stat("pachisi", "played")
	app.push(PlayScreen.create(["you", "computer", "computer", "computer"], true, "easy"))
	await _frames(2)
	var play: Node = _top()
	var s := _pos([[P.HOME - 1, P.HOME, P.HOME, P.HOME], [3], [P.HOME, P.HOME, P.HOME, P.HOME], [9]], 0, true)
	s.places = [2]
	play.board.set_state(s)
	play.board.roll_die(10)  # A grace takes the last piece home from one short.
	play.board.skip()
	var ended := await _wait_for(func() -> bool: return _top() != play, 6000)
	assert_bool(ended).is_true()
	var result: Node = _top()
	assert_str(result.get_script().resource_path).ends_with("pachisi_result_screen.gd")
	assert_int(play.board.state.team_won).is_equal(0)
	assert_int(Store.game_stat("pachisi", "partners_wins")).is_equal(wins + 1)
	assert_int(Store.game_stat("pachisi", "played")).is_equal(played + 1)
	var texts := _texts(result)
	assert_bool(texts.has("Your team wins!")).is_true()
	assert_bool(texts.has("Won")).is_true()
	assert_bool(texts.has("Lost")).is_true()
	assert_bool(texts.has("Partner  ·  Green")).is_true()  # Your computer partner.
	(_buttons(result)["Play again"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("pachisi_play_screen.gd")
	assert_bool(_top().partners).is_true()


func test_winning_alone_plays_out_the_rest_and_counts_your_place() -> void:
	var wins := Store.game_stat("pachisi", "alone_wins")
	var firsts := int(Store.data["games"]["pachisi"]["places"][0])
	app.push(PlayScreen.create(["you", "computer", "computer", "empty"], false, "easy"))
	await _frames(2)
	var play: Node = _top()
	play.board.set_state(_pos([[78, P.HOME, P.HOME, P.HOME], [3], [9]], 0, false, [true, true, true, false]))
	play.board.roll_die(5)
	play.board.skip()
	var ended := await _wait_for(func() -> bool: return _top() != play, 8000)
	assert_bool(ended).is_true()
	var result: Node = _top()
	assert_int(play.board.state.places.size()).is_equal(3)
	assert_int(Store.game_stat("pachisi", "alone_wins")).is_equal(wins + 1)
	assert_int(int(Store.data["games"]["pachisi"]["places"][0])).is_equal(firsts + 1)
	assert_bool(_texts(result).has("You win!")).is_true()


func test_the_throw_history_counts_each_value() -> void:
	app.push(PlayScreen.create(["you", "empty", "player", "empty"], false, "medium"))
	await _frames(2)
	var play: Node = _top()
	var s := _pos([], 0, false, [true, false, true, false])
	s.rolls = [[0, 25], [0, 3], [2, 10], [2, 2]]
	play.board.set_state(s)
	play._show_rolls()
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("Throw history")).is_true()
	assert_bool(texts.has("25")).is_true()
	Modal.close_top(app)


func test_the_rules_card_and_the_profile() -> void:
	Games.how_to_play(app, "pachisi")
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("How to play Pachisi")).is_true()
	assert_bool(texts.has("Graces")).is_true()
	assert_bool(app.find_children("*", "Button", true, false).any(func(b: Node) -> bool: return (b as Button).text == "Try the tutorial")).is_true()
	Modal.close_top(app)
	Store.data["games"]["pachisi"]["partners_wins"] = 3
	Store.data["games"]["pachisi"]["partners_losses"] = 1
	Store.data["games"]["pachisi"]["places"] = [1, 2, 0, 0]
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(2)
	texts = _texts(_top())
	assert_bool(texts.has("Pachisi")).is_true()
	assert_bool(texts.has("3 – 1")).is_true()
	assert_bool(texts.has("1st 1  ·  2nd 2  ·  3rd 0  ·  4th 0")).is_true()
