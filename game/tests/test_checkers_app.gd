extends GdUnitTestSuite
## Checkers in the app (BUILD_PLAN.md G6.4): home card, game page with the rules chip
## (D80) and the first/second choice (D79), play against the computer or pass and play,
## the board turned round for Red, result, and records kept per rule set.

const C := preload("res://games/checkers/checkers_rules.gd")
const GamePage := preload("res://shell/screens/checkers_game_page.gd")
const PlayScreen := preload("res://shell/screens/checkers_play_screen.gd")
const IDS := ["checkers", "checkers_intl"]

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}


func before_test() -> void:
	for id: String in IDS:
		_saved[id] = (Store.data["games"][id] as Dictionary).duplicate(true)
		Store.data["games"][id]["tutorial_offered"] = true  # The lessons offer: test_checkers_tutorial.gd
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_stats = (Store.data["stats"] as Dictionary).duplicate(true)
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)


func after_test() -> void:
	for id: String in IDS:
		Store.data["games"][id] = _saved[id]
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


func _pos(variant: String, pieces: Dictionary, turn := 0) -> C.State:
	var cells: Array = []
	cells.resize(C.SQUARES)
	cells.fill(".")
	for at: Vector2i in pieces:
		cells[C.square(at.x, at.y)] = pieces[at]
	return C.from_dict({"variant": variant, "board": "".join(cells), "turn": turn})


## Taps a whole move on the board, square by square, as a player would.
func _tap_move(play: Node, path: PackedInt32Array) -> void:
	for sq in path:
		play.board._tap(sq)


## Plays random legal moves for the human side until the game ends (up to 90 s).
func _play_out(play: Node, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stop := Time.get_ticks_msec() + 90000
	while C.result(play.board.state) == C.ONGOING and Time.get_ticks_msec() < stop:
		play.board.skip()
		if play._human_turn() and not play._thinking and play.board.interactive:
			var moves := C.legal_moves(play.board.state)
			_tap_move(play, (moves[rng.randi_range(0, moves.size() - 1)] as C.Move).path)
		await get_tree().process_frame


func _wait_for_result(play: Node) -> Node:
	var stop := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < stop:
		await get_tree().process_frame
		if _top() != play:
			return _top()
	return null


func test_the_home_card_opens_the_page_and_the_rules_chip_is_remembered() -> void:
	Store.set_last("checkers", "checkers")
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Checkers")).is_greater_equal(1)
	home.open_game("checkers")
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("checkers_game_page.gd")
	var texts := _texts(page)
	for t in ["English", "International", "Against the computer", "Pass and play", "First", "Second", "Coin toss"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()
	assert_str(page.game_id).is_equal("checkers")
	page._set_rules("checkers_intl")
	assert_str(page._about.text).is_equal(str(Games.info("checkers_intl")["about"]))
	app.pop()
	await _frames(2)
	home.open_game("checkers")  # Comes back on International.
	await _frames(2)
	assert_str(_top().game_id).is_equal("checkers_intl")


func test_moving_first_you_are_black_at_the_bottom_with_twelve_pieces() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("seat", "first")
	app.push(GamePage.create("checkers"))
	await _frames(2)
	_top()._start()
	await _frames(3)
	var play: Node = _top()
	assert_str(play.get_script().resource_path).ends_with("checkers_play_screen.gd")
	assert_int(play.me).is_equal(0)
	assert_bool(play.board.flipped).is_false()
	assert_bool(play.board.interactive).is_true()
	assert_bool(_texts(play).has("Black · moves first")).is_true()
	assert_bool(_texts(play).has("English rules")).is_true()
	assert_str(play._panels[0][2].text).is_equal("12")
	# A move, then undo takes back yours and the computer's reply.
	_tap_move(play, PackedInt32Array([C.square(2, 2), C.square(3, 3)]))
	var stop := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < stop and not (play.board.state.moves_played == 2 and not play.board.busy):
		await get_tree().process_frame
	assert_int(play.board.state.moves_played).is_equal(2)
	play._undo()
	assert_int(play.board.state.moves_played).is_equal(0)


func test_moving_second_you_play_red_with_the_board_turned_round() -> void:
	app.push(PlayScreen.create("checkers_intl", "computer", "easy", false))
	await _frames(2)
	var play: Node = _top()
	assert_int(play.me).is_equal(1)
	assert_bool(play.board.flipped).is_true()
	assert_str(play.board.state.variant).is_equal(C.INTERNATIONAL)
	var stop := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < stop and not (play.board.state.moves_played == 1 and not play.board.busy):
		await get_tree().process_frame
	assert_int(play.board.state.turn).is_equal(1)
	assert_bool(play.board.interactive).is_true()


func test_a_coin_toss_says_who_moves_first() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("seat", "toss")
	app.push(GamePage.create("checkers"))
	await _frames(2)
	_top()._start()
	await _frames(2)
	var play: Node = _top()
	assert_bool(play.tossed).is_true()
	var hint: String = play._hint.text
	assert_bool(hint.begins_with("Coin toss:")).override_failure_message(hint).is_true()


func test_a_game_against_the_computer_ends_with_a_result_recorded_per_rule_set() -> void:
	var played := Store.game_stat("checkers_intl", "played")
	var english := Store.game_stat("checkers", "played")
	app.push(PlayScreen.create("checkers_intl", "computer", "easy", false))
	await _frames(1)
	var play: Node = _top()
	await _play_out(play, 3)
	assert_int(C.result(play.board.state)).is_not_equal(C.ONGOING)
	var result := await _wait_for_result(play)
	assert_object(result).is_not_null()
	assert_str(result.get_script().resource_path).ends_with("checkers_result_screen.gd")
	assert_int(Store.game_stat("checkers_intl", "played")).is_equal(played + 1)
	assert_int(Store.game_stat("checkers", "played")).is_equal(english)  # Kept apart.
	assert_bool(_texts(result).has(PlayScreen.end_line(play.board.state))).is_true()
	var buttons := _buttons(result)
	assert_bool(buttons.has("Move first")).is_true()
	(buttons["Move first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("checkers_play_screen.gd")
	assert_int(_top().me).is_equal(0)
	assert_str(_top().game_id).is_equal("checkers_intl")


func test_pass_and_play_names_the_winning_player() -> void:
	var passed := Store.game_stat("checkers", "pass_games")
	app.push(PlayScreen.create("checkers", "pass", ""))
	await _frames(1)
	var play: Node = _top()
	assert_bool(_texts(play).has("Player 1")).is_true()
	assert_bool(_texts(play).has("Player 2")).is_true()
	# Black takes Red's last piece.
	play.board.set_state(_pos(C.ENGLISH, {Vector2i(2, 2): "b", Vector2i(3, 3): "r"}))
	_tap_move(play, PackedInt32Array([C.square(2, 2), C.square(4, 4)]))
	play.board.skip()
	var result := await _wait_for_result(play)
	assert_object(result).is_not_null()
	assert_bool(_texts(result).has("Player 1 wins!")).is_true()
	assert_bool(_texts(result).has("Every red piece has been taken.")).is_true()
	assert_int(Store.game_stat("checkers", "pass_games")).is_equal(passed + 1)
	(_buttons(result)["Play again"] as Button).pressed.emit()
	await _frames(2)
	assert_int(_top().board.state.moves_played).is_equal(0)


func test_each_rule_set_has_its_own_rules_card() -> void:
	Games.how_to_play(app, "checkers_intl")
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("How to play International Checkers")).is_true()
	assert_bool(texts.has("Flying kings")).is_true()
	Modal.close_top(app)
	await _frames(1)
	Games.how_to_play(app, "checkers")
	await _frames(1)
	assert_bool(_texts(app).has("How to play Checkers")).is_true()
	Modal.close_top(app)


func test_the_profile_shows_both_rule_sets() -> void:
	Store.data["games"]["checkers"]["wins"] = 3
	Store.data["games"]["checkers_intl"]["losses"] = 2
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(2)
	var texts := _texts(_top())
	assert_bool(texts.has("English")).is_true()
	assert_bool(texts.has("International")).is_true()
	assert_bool(texts.has("3 – %d" % Store.game_stat("checkers", "losses"))).is_true()
