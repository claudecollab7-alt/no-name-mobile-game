extends GdUnitTestSuite
## Fanorona in the app (BUILD_PLAN.md G13.4): home card, game page with the first/second
## choice, play against the computer or pass and play, choosing a row, a chain and its
## Done button, what the computer took told, undo a step at a time, the result with why it
## ended, the record by seat and the profile.

const F := preload("res://games/fanorona/fanorona_rules.gd")
const GamePage := preload("res://shell/screens/fanorona_game_page.gd")
const PlayScreen := preload("res://shell/screens/fanorona_play_screen.gd")
const ResultScreen := preload("res://shell/screens/fanorona_result_screen.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}


func before_test() -> void:
	_saved = (Store.data["games"]["fanorona"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_stats = (Store.data["stats"] as Dictionary).duplicate(true)
	Store.data["games"]["fanorona"]["tutorial_offered"] = true  # The lessons offer: test_fanorona_tutorial.gd
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["fanorona"] = _saved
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


## A position drawn as in the board's tests: row 5 first, "o" light, "x" dark.
func _pos(rows: Array, turn := 0) -> F.State:
	var s := F.new_game()
	for i in 5:
		var line: String = rows[i]
		for c in 9:
			s.board[F.point(c, 4 - i)] = {"o": 0, "x": 1}.get(line[c], -1)
	s.turn = turn
	s.moves_played = 20
	s.history = PackedStringArray([F.key(s)])
	return s


func _p(name: String) -> int:
	return F.point("abcdefghi".find(name[0]), int(name[1]) - 1)


## Waits until it is a person's turn with nothing moving (up to 10 s).
func _your_turn(play: Node) -> void:
	var stop := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < stop:
		if not play.board.busy and play.board.interactive and not play._thinking:
			return
		play.board.skip()
		await get_tree().process_frame


## Plays random legal moves for the human side until the game ends (up to 90 s).
func _play_out(play: Node, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stop := Time.get_ticks_msec() + 90000
	while F.result(play.board.state) == F.ONGOING and Time.get_ticks_msec() < stop:
		play.board.skip()
		if play._human_turn() and not play._thinking and play.board.interactive and not play.board.busy:
			var moves := F.legal_moves(play.board.state)
			play.board._complete(moves[rng.randi_range(0, moves.size() - 1)], false)
		await get_tree().process_frame


func _wait_for_result(play: Node) -> Node:
	var stop := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < stop:
		await get_tree().process_frame
		if _top() != play:
			return _top()
	return null


func test_the_home_card_opens_the_page_with_the_first_or_second_choice() -> void:
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Fanorona")).is_equal(1)
	home._open_fanorona()
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("fanorona_game_page.gd")
	var texts := _texts(page)
	for t in ["Against the computer", "Pass and play", "Play online", "First", "Second", "Coin toss"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()
	for t in ["Learn to play", "Puzzles"]:  # Built in the next steps.
		assert_bool(texts.has(t)).override_failure_message(t).is_false()
	page._set_mode("pass")
	assert_bool(page._seat_row.visible).is_false()  # Pass and play: Player 1 moves first.


func test_the_picture_on_the_card_is_a_real_game() -> void:
	var s := F.new_game()
	for m: int in GamePage.SAMPLE:
		assert_bool(F.is_legal(s, m)).is_true()
		F.play(s, m)
	assert_int(s.turn).is_equal(0)
	assert_int(s.chain).is_equal(-1)
	assert_str(F.key(GamePage.sample_position())).is_equal(F.key(s))


func test_moving_first_you_are_light_and_must_capture() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("seat", "first")
	Store.set_last("level", "easy")
	app.push(GamePage.create("fanorona"))
	await _frames(2)
	_top()._start()
	await _frames(3)
	var play: Node = _top()
	assert_str(play.get_script().resource_path).ends_with("fanorona_play_screen.gd")
	assert_int(play.me).is_equal(0)
	assert_int(play.board.bottom).is_equal(0)
	assert_bool(play.board.interactive).is_true()
	assert_bool(_texts(play).has("Light · moves first")).is_true()
	assert_str(play._panels[0][2].text).is_equal("22")
	assert_str(play._hint.text).is_equal("You must capture: tap a gold stone, then where it steps.")
	assert_bool(play._done.disabled).is_true()
	# d3 to e3 can take either row: the hint says so, and putting the stone back undoes it.
	play.board._tap(_p("d3"))
	play.board._tap(_p("e3"))
	assert_str(play._hint.text).is_equal("This step can take either row. Tap a stone in the row you want.")
	play.board._tap(_p("e3"))
	assert_str(play._hint.text).is_equal("You must capture: tap a gold stone, then where it steps.")
	play.board._tap(_p("e3"))
	play.board._tap(_p("f3"))  # By approach.
	await _your_turn(play)
	assert_bool(play.board.state.moves_played >= 2).is_true()  # The computer replied.
	assert_int(play.board.state.turn).is_equal(0)
	assert_bool(play._hint.text.begins_with("The computer took ")).override_failure_message(play._hint.text).is_true()
	play._undo()
	assert_int(play.board.state.moves_played).is_equal(0)
	assert_str(play._panels[1][2].text).is_equal("22")


func test_moving_second_the_computer_starts_and_your_stones_are_on_the_left() -> void:
	app.push(PlayScreen.create("fanorona", "computer", "easy", false))
	await _frames(2)
	var play: Node = _top()
	assert_int(play.me).is_equal(1)
	assert_int(play.board.bottom).is_equal(1)
	assert_bool(play.board.interactive).is_false()
	assert_str(play._hint.text).is_equal("The computer moves first.")
	await _your_turn(play)
	assert_int(play.board.state.turn).is_equal(1)
	assert_bool(F.count(play.board.state, 1) < 22).is_true()  # The first move always captures.


func test_a_coin_toss_says_who_moves_first() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("seat", "toss")
	app.push(GamePage.create("fanorona"))
	await _frames(2)
	_top()._start()
	await _frames(2)
	var play: Node = _top()
	assert_bool(play.tossed).is_true()
	var hint: String = play._hint.text
	assert_bool(hint.begins_with("Coin toss:")).override_failure_message(hint).is_true()
	await _your_turn(play)
	hint = play._hint.text
	assert_bool(hint.begins_with("Coin toss: you move")).override_failure_message(hint).is_true()


const CHAIN := [
	"........x",
	"...x.....",
	".........",
	".xo..x...",
	"o........",
]


func test_a_chain_can_go_on_or_end_with_done_and_undo_goes_back_a_step() -> void:
	app.push(PlayScreen.create("fanorona", "computer", "easy", true))
	await _frames(2)
	var play: Node = _top()
	play.show_position(_pos(CHAIN))
	play.board._tap(_p("c2"))
	play.board._tap(_p("d2"))
	assert_bool(play._done.disabled).is_true()  # The step is still playing out.
	play.board.skip()
	await _frames(1)
	assert_int(play.board.state.turn).is_equal(0)
	assert_str(play._hint.text).is_equal("Capture again, or tap Done to end your turn.")
	assert_bool(play._done.disabled).is_false()
	assert_str(play._panels[1][2].text).is_equal("3")
	play.board._tap(_p("d3"))
	play.board.skip()
	assert_int(F.count(play.board.state, 1)).is_equal(2)
	assert_bool(play._done.disabled).is_true()  # Nothing more to capture: the turn is over.
	await _your_turn(play)
	play._undo()  # The computer's turn and your second capture.
	assert_int(play.board.state.chain).is_equal(_p("d2"))
	assert_bool(play._done.disabled).is_false()
	play._undo()  # The first capture too.
	assert_int(play.board.state.chain).is_equal(-1)
	assert_int(F.count(play.board.state, 1)).is_equal(4)


func test_done_ends_the_turn_in_pass_and_play_and_names_who_took_what() -> void:
	app.push(PlayScreen.create("fanorona", "pass", ""))
	await _frames(1)
	var play: Node = _top()
	assert_bool(_texts(play).has("Player 1")).is_true()
	assert_bool(_buttons(play).has("Undo")).is_false()
	play.show_position(_pos(CHAIN))
	play.board._tap(_p("c2"))
	play.board._tap(_p("d2"))
	play.board.skip()
	assert_str(play._hint.text).is_equal("Player 1: Capture again, or tap Done to end your turn.")
	(_buttons(play)["Done"] as Button).pressed.emit()
	await _frames(1)
	assert_int(play.board.state.turn).is_equal(1)
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).is_equal("Player 1 took a stone. Player 2: You must capture: tap a gold stone, then where it steps.")


func test_the_computer_plays_its_chain_step_by_step_and_it_is_told() -> void:
	app.push(PlayScreen.create("fanorona", "computer", "hard", true))
	await _frames(1)
	var play: Node = _top()
	var sounds: Array = []
	play.board.played.connect(func(k: String) -> void: sounds.append(k))
	# The computer (dark) steps c2 to d2, away from b2, then up to d3, taking d4.
	play.show_position(_pos([
		"........o",
		"...o.....",
		".........",
		".ox......",
		".........",
	], 1))
	assert_bool(play.board.interactive).is_false()
	await _your_turn(play)
	assert_int(sounds.count("capture")).is_equal(2)
	assert_int(F.count(play.board.state, 0)).is_equal(1)
	assert_bool(play._hint.text.begins_with("The computer took 2 stones. ")).override_failure_message(play._hint.text).is_true()
	assert_str(play._panels[0][2].text).is_equal("1")


func test_restarting_while_the_computer_thinks_starts_a_clean_game() -> void:
	app.push(PlayScreen.create("fanorona", "computer", "easy", false))
	await _frames(2)
	var play: Node = _top()
	assert_bool(play._thinking).is_true()
	play._restart()
	await _your_turn(play)
	assert_int(play.board.state.turn).is_equal(1)
	assert_int(F.count(play.board.state, 0)).is_equal(22)
	assert_bool(play._steps.is_empty()).is_true()


func test_taking_the_last_stone_wins_and_play_again_starts_afresh() -> void:
	var passed := Store.game_stat("fanorona", "pass_games")
	app.push(PlayScreen.create("fanorona", "pass", ""))
	await _frames(1)
	var play: Node = _top()
	play.show_position(_pos([".........", ".........", ".........", "..o.x....", "........."]))
	play.board._tap(_p("c2"))
	play.board._tap(_p("d2"))
	play.board.skip()
	assert_int(F.result(play.board.state)).is_equal(F.WIN_0)
	assert_str(play._hint.text).is_equal("Player 2 has no stones left.")
	var result := await _wait_for_result(play)
	assert_object(result).is_not_null()
	if result == null:
		return
	assert_bool(_texts(result).has("Player 1 wins!")).is_true()
	assert_bool(_texts(result).has("Player 2 has no stones left.")).is_true()
	assert_int(Store.game_stat("fanorona", "pass_games")).is_equal(passed + 1)
	(_buttons(result)["Play again"] as Button).pressed.emit()
	await _frames(2)
	assert_int(_top().board.state.moves_played).is_equal(0)


func test_a_game_against_the_computer_ends_with_a_result_recorded_by_seat() -> void:
	var played := Store.game_stat("fanorona", "played")
	var second := Store.game_stat("fanorona", "second_wins") + Store.game_stat("fanorona", "second_losses")
	app.push(PlayScreen.create("fanorona", "computer", "easy", false))
	await _frames(1)
	var play: Node = _top()
	await _play_out(play, 3)
	assert_int(F.result(play.board.state)).is_not_equal(F.ONGOING)
	var result := await _wait_for_result(play)
	assert_object(result).is_not_null()
	if result == null:
		return
	assert_str(result.get_script().resource_path).ends_with("fanorona_result_screen.gd")
	assert_int(Store.game_stat("fanorona", "played")).is_equal(played + 1)
	if F.result(play.board.state) != F.DRAW:
		assert_int(Store.game_stat("fanorona", "second_wins") + Store.game_stat("fanorona", "second_losses")).is_equal(second + 1)
	var line := ResultScreen.end_line(play.board.state, ["The computer", "You"])
	assert_bool(_texts(result).has(line)).override_failure_message(line).is_true()
	var buttons := _buttons(result)
	assert_bool(buttons.has("Move first")).is_true()
	(buttons["Move first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("fanorona_play_screen.gd")
	assert_int(_top().me).is_equal(0)


func test_every_ending_has_its_line() -> void:
	var names := ["You", "The computer"]
	var s := F.new_game()
	s.outcome = F.WIN_0
	s.reason = F.PIECES_LEFT
	assert_str(ResultScreen.end_line(s, names)).is_equal("The computer has no stones left.")
	s.reason = F.BLOCKED
	assert_str(ResultScreen.end_line(s, names)).is_equal("The computer has no move.")
	s.outcome = F.WIN_1
	assert_str(ResultScreen.end_line(s, names)).is_equal("You have no move.")
	s.reason = F.PIECES_LEFT
	assert_str(ResultScreen.end_line(s, names)).is_equal("You have no stones left.")
	s.outcome = F.DRAW
	s.reason = F.REPEAT
	assert_str(ResultScreen.end_line(s, names)).is_equal("The same position came up a third time: a draw.")
	s.reason = F.QUIET
	assert_str(ResultScreen.end_line(s, names)).is_equal("50 moves each with no stone taken: a draw.")


func test_the_rules_card_and_the_profile() -> void:
	Games.how_to_play(app, "fanorona")
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("How to play Fanorona")).is_true()
	assert_bool(texts.has("Capture by withdrawal")).is_true()
	assert_bool(texts.has("You must capture")).is_true()
	assert_bool(_buttons(app).has("Try the tutorial")).is_false()  # Lessons come in G13.6.
	Modal.close_top(app)
	await _frames(1)
	Store.data["games"]["fanorona"]["first_wins"] = 4
	Store.data["games"]["fanorona"]["first_losses"] = 1
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(2)
	texts = _texts(_top())
	assert_bool(texts.has("Fanorona")).is_true()
	assert_bool(texts.has("4 – 1")).is_true()
