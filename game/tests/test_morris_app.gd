extends GdUnitTestSuite
## Nine Men's Morris in the app (BUILD_PLAN.md G11.4): home card, game page with the
## first/second choice, play against the computer or pass and play, making a mill and
## taking a stone, the result with why it ended, the record by seat and the profile.

const M := preload("res://games/morris/morris_rules.gd")
const GamePage := preload("res://shell/screens/morris_game_page.gd")
const PlayScreen := preload("res://shell/screens/morris_play_screen.gd")
const ResultScreen := preload("res://shell/screens/morris_result_screen.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}


func before_test() -> void:
	_saved = (Store.data["games"]["morris"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_stats = (Store.data["stats"] as Dictionary).duplicate(true)
	Store.data["games"]["morris"]["tutorial_offered"] = true  # The lessons offer: test_morris_tutorial.gd
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["morris"] = _saved
	Store.data["last"] = _saved_last
	Store.data["stats"] = _saved_stats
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


## A position from the points held by each player (all stones placed unless given).
func _pos(zeros: Array, ones: Array, turn := 0, hand0 := 0, hand1 := 0) -> M.State:
	var text := ""
	for p in M.POINTS_COUNT:
		text += "0" if zeros.has(p) else ("1" if ones.has(p) else ".")
	return M.from_dict({"board": text, "in_hand": [hand0, hand1], "turn": turn})


## Plays random legal moves for the human side until the game ends (up to 90 s).
func _play_out(play: Node, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stop := Time.get_ticks_msec() + 90000
	while M.result(play.board.state) == M.ONGOING and Time.get_ticks_msec() < stop:
		play.board.skip()
		if play._human_turn() and not play._thinking and play.board.interactive and not play.board.busy:
			var moves := M.legal_moves(play.board.state)
			play.board._complete(moves[rng.randi_range(0, moves.size() - 1)], false)
		await get_tree().process_frame


func _wait_for_result(play: Node) -> Node:
	var stop := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < stop:
		await get_tree().process_frame
		if _top() != play:
			return _top()
	return null


func _settle(play: Node, moves: int) -> void:
	var stop := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < stop and not (play.board.state.moves_played == moves and not play.board.busy):
		await get_tree().process_frame


func test_the_home_card_opens_the_page_with_the_first_or_second_choice() -> void:
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Nine Men's Morris")).is_equal(1)
	home._open_morris()
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("morris_game_page.gd")
	var texts := _texts(page)
	assert_bool(texts.has("Against the computer")).is_true()
	assert_bool(texts.has("Pass and play")).is_true()
	for chip in ["First", "Second", "Coin toss"]:
		assert_bool(texts.has(chip)).override_failure_message(chip).is_true()
	assert_bool(texts.has("Play online")).is_true()
	assert_bool(texts.has("Learn to play")).is_true()
	assert_bool(texts.has("Puzzles")).is_false()  # Until G11.7.
	page._set_mode("pass")
	assert_bool(page._seat_row.visible).is_false()  # Pass and play: Player 1 moves first.


func test_moving_first_you_are_light_with_nine_stones_and_it_is_your_turn() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("seat", "first")
	Store.set_last("level", "easy")
	app.push(GamePage.create("morris"))
	await _frames(2)
	_top()._start()
	await _frames(3)
	var play: Node = _top()
	assert_str(play.get_script().resource_path).ends_with("morris_play_screen.gd")
	assert_int(play.me).is_equal(0)
	assert_int(play.board.bottom).is_equal(0)
	assert_bool(play.board.interactive).is_true()
	assert_bool(_texts(play).has("Light · moves first")).is_true()
	assert_str(play._panels[0][2].text).is_equal("9")
	assert_str(play._hint.text).is_equal("Tap an empty point to place a stone.")
	# A stone placed, then undo takes back yours and the computer's reply.
	play.board._tap(4)
	await _settle(play, 2)
	assert_int(play.board.state.moves_played).is_equal(2)
	assert_int(play.board.state.board[4]).is_equal(0)
	play._undo()
	assert_int(play.board.state.moves_played).is_equal(0)
	assert_int(play.board.state.board[4]).is_equal(-1)


func test_moving_second_the_computer_starts_and_your_stones_are_at_the_bottom() -> void:
	app.push(PlayScreen.create("morris", "computer", "easy", false))
	await _frames(2)
	var play: Node = _top()
	assert_int(play.me).is_equal(1)
	assert_int(play.board.bottom).is_equal(1)
	await _settle(play, 1)
	assert_int(play.board.state.turn).is_equal(1)
	assert_bool(play.board.interactive).is_true()
	assert_int(M.on_board(play.board.state, 0)).is_equal(1)


func test_a_coin_toss_says_who_moves_first() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("seat", "toss")
	app.push(GamePage.create("morris"))
	await _frames(2)
	_top()._start()
	await _frames(2)
	var play: Node = _top()
	assert_bool(play.tossed).is_true()
	var hint: String = play._hint.text
	assert_bool(hint.begins_with("Coin toss:")).override_failure_message(hint).is_true()


func test_a_mill_asks_for_a_stone_and_taking_the_third_to_last_wins() -> void:
	var passed := Store.game_stat("morris", "pass_games")
	app.push(PlayScreen.create("morris", "pass", ""))
	await _frames(1)
	var play: Node = _top()
	assert_bool(_texts(play).has("Player 1")).is_true()
	assert_bool(_texts(play).has("Player 2")).is_true()
	# Player 1 has three stones, so flies; 14 to 2 makes the mill 0-1-2.
	play.board.set_state(_pos([0, 1, 14], [9, 16, 20]))
	assert_str(play._hint.text).contains("Player 1: Three stones left, so you can fly")
	play.board._tap(14)
	play.board._tap(2)
	assert_int(play.board.pending).is_equal(2)
	assert_str(play._hint.text).is_equal("A mill! Tap one of Player 2's stones to take it.")
	play.board._tap(2)  # Put it back: the stone is in your hand again...
	assert_int(play.board.pending).is_equal(-1)
	assert_int(play.board.picked).is_equal(14)
	assert_bool(play._hint.text.begins_with("Player 1:")).is_true()
	play.board._tap(2)  # ...and make the mill again.
	play.board._tap(9)
	play.board.skip()
	assert_int(M.result(play.board.state)).is_equal(M.WIN_0)
	assert_str(play._hint.text).is_equal("Player 2 is down to two stones.")
	var result := await _wait_for_result(play)
	assert_object(result).is_not_null()
	if result == null:
		return
	assert_bool(_texts(result).has("Player 1 wins!")).is_true()
	assert_bool(_texts(result).has("Player 2 is down to two stones.")).is_true()
	assert_int(Store.game_stat("morris", "pass_games")).is_equal(passed + 1)
	(_buttons(result)["Play again"] as Button).pressed.emit()
	await _frames(2)
	assert_int(_top().board.state.moves_played).is_equal(0)


func test_the_computer_taking_a_stone_is_told() -> void:
	app.push(PlayScreen.create("morris", "computer", "easy", true))
	await _frames(1)
	var play: Node = _top()
	# The computer (dark) has just slid 14 to 23, made the mill 21-22-23 and taken 3.
	var s := _pos([3, 5, 10, 13], [21, 22, 14, 18], 1)
	M.play(s, M.encode(14, 23, 3))
	play.board.set_state(s)
	await _frames(1)
	assert_str(play._hint.text).is_equal("The computer made a mill and took a stone. Three stones left, so you can fly: tap a stone, then any empty point.")
	assert_str(play._panels[0][2].text).is_equal("3")


func test_a_game_against_the_computer_ends_with_a_result_recorded_by_seat() -> void:
	var played := Store.game_stat("morris", "played")
	var second := Store.game_stat("morris", "second_wins") + Store.game_stat("morris", "second_losses")
	app.push(PlayScreen.create("morris", "computer", "easy", false))
	await _frames(1)
	var play: Node = _top()
	await _play_out(play, 3)
	assert_int(M.result(play.board.state)).is_not_equal(M.ONGOING)
	var result := await _wait_for_result(play)
	assert_object(result).is_not_null()
	if result == null:
		return
	assert_str(result.get_script().resource_path).ends_with("morris_result_screen.gd")
	assert_int(Store.game_stat("morris", "played")).is_equal(played + 1)
	if M.result(play.board.state) != M.DRAW:
		assert_int(Store.game_stat("morris", "second_wins") + Store.game_stat("morris", "second_losses")).is_equal(second + 1)
	var line := ResultScreen.end_line(play.board.state, ["The computer", "You"])
	assert_bool(_texts(result).has(line)).override_failure_message(line).is_true()
	var buttons := _buttons(result)
	assert_bool(buttons.has("Move first")).is_true()
	(buttons["Move first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("morris_play_screen.gd")
	assert_int(_top().me).is_equal(0)


func test_every_ending_has_its_line() -> void:
	var names := ["You", "The computer"]
	var s := M.new_game()
	s.outcome = M.WIN_0
	s.reason = M.PIECES_LEFT
	assert_str(ResultScreen.end_line(s, names)).is_equal("The computer is down to two stones.")
	s.reason = M.BLOCKED
	assert_str(ResultScreen.end_line(s, names)).is_equal("The computer has no move.")
	s.outcome = M.WIN_1
	assert_str(ResultScreen.end_line(s, names)).is_equal("You have no move.")
	s.reason = M.PIECES_LEFT
	assert_str(ResultScreen.end_line(s, names)).is_equal("You're down to two stones.")
	s.outcome = M.DRAW
	s.reason = M.REPEAT
	assert_str(ResultScreen.end_line(s, names)).is_equal("The same position came up a third time: a draw.")
	s.reason = M.QUIET
	assert_str(ResultScreen.end_line(s, names)).is_equal("50 moves each with no stone taken: a draw.")


func test_the_rules_card_and_the_profile() -> void:
	Games.how_to_play(app, "morris")
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("How to play Nine Men's Morris")).is_true()
	assert_bool(texts.has("Make a mill")).is_true()
	assert_bool(texts.has("Fly")).is_true()
	assert_bool(_buttons(app).has("Try the tutorial")).is_true()
	Modal.close_top(app)
	await _frames(1)
	Store.data["games"]["morris"]["first_wins"] = 4
	Store.data["games"]["morris"]["first_losses"] = 1
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(2)
	texts = _texts(_top())
	assert_bool(texts.has("Nine Men's Morris")).is_true()
	assert_bool(texts.has("4 – 1")).is_true()
