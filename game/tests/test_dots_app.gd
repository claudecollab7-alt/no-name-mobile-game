extends GdUnitTestSuite
## Dots and Boxes in the app (BUILD_PLAN.md G12.4): home card, game page with the board
## size and the first/second choice, play against the computer or pass and play, closing
## a box and going again, the computer's boxes told, the result with the boxes each side
## took, the record by board and seat, the rules card and the profile.

const D := preload("res://games/dots/dots_rules.gd")
const GamePage := preload("res://shell/screens/dots_game_page.gd")
const PlayScreen := preload("res://shell/screens/dots_play_screen.gd")
const ResultScreen := preload("res://shell/screens/dots_result_screen.gd")

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}


func before_test() -> void:
	for id in ["dots3", "dots5"]:
		_saved[id] = (Store.data["games"][id] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	_saved_stats = (Store.data["stats"] as Dictionary).duplicate(true)
	for id in ["dots3", "dots5"]:
		Store.data["games"][id]["tutorial_offered"] = true  # The lessons offer: test_dots_tutorial.gd
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)


func after_test() -> void:
	for id in _saved:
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


## Waits until it is a person's turn with nothing moving (up to 8 s).
func _your_turn(play: Node) -> void:
	var stop := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < stop:
		if not play.board.busy and play.board.interactive and not play._thinking:
			return
		play.board.skip()
		await get_tree().process_frame


## Draws random lines for the person until the game ends (up to 60 s).
func _play_out(play: Node, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stop := Time.get_ticks_msec() + 60000
	while D.result(play.board.state) == D.ONGOING and Time.get_ticks_msec() < stop:
		play.board.skip()
		if play._human_turn() and not play._thinking and play.board.interactive and not play.board.busy:
			var moves := D.legal_moves(play.board.state)
			play.board._tap(moves[rng.randi_range(0, moves.size() - 1)])
		await get_tree().process_frame


func _wait_for_result(play: Node) -> Node:
	var stop := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < stop:
		await get_tree().process_frame
		if _top() != play:
			return _top()
	return null


func test_the_home_card_opens_the_page_with_both_boards() -> void:
	Store.set_last("dots", "dots3")
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Dots and Boxes")).is_equal(1)
	home._open_dots()
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("dots_game_page.gd")
	var texts := _texts(page)
	for t in ["3 × 3 boxes", "5 × 5 boxes", "Against the computer", "Pass and play", "Play online", "Learn to play", "First", "Second", "Coin toss"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()
	for t in ["Puzzles"]:  # Not built yet.
		assert_bool(texts.has(t)).override_failure_message(t).is_false()
	assert_str(page.game_id).is_equal("dots3")
	page._set_board("dots5")
	assert_str(Store.last("dots")).is_equal("dots5")
	await _frames(2)
	var preview: DotsPreview = page._art.get_child(page._art.get_child_count() - 1)
	assert_int(preview.board.state.size).is_equal(5)
	assert_str(auto_free(GamePage.create()).get("game_id")).is_equal("dots5")  # Opens on the last board.
	page._set_mode("pass")
	assert_bool(page._seat_row.visible).is_false()


func test_moving_first_you_are_red_and_undo_takes_back_your_line_and_the_reply() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("seat", "first")
	Store.set_last("level", "easy")
	app.push(GamePage.create("dots3"))
	await _frames(2)
	_top()._start()
	await _frames(3)
	var play: Node = _top()
	assert_str(play.get_script().resource_path).ends_with("dots_play_screen.gd")
	assert_int(play.me).is_equal(0)
	assert_int(play.board.state.size).is_equal(3)
	assert_bool(play.board.interactive).is_true()
	assert_bool(_texts(play).has("Red · moves first")).is_true()
	assert_str(play._panels[0][2].text).is_equal("0")
	assert_str(play._hint.text).is_equal("Tap between two dots to draw a line.")
	play.board._tap(0)
	await _your_turn(play)
	assert_int(play.board.state.lines[0]).is_equal(0)
	assert_bool(play.board.state.moves_played >= 2).is_true()  # The computer replied.
	play._undo()
	assert_int(play.board.state.moves_played).is_equal(0)
	assert_int(play.board.state.lines[0]).is_equal(-1)


func test_moving_second_on_five_by_five_the_computer_starts() -> void:
	app.push(PlayScreen.create("dots5", "computer", "easy", false))
	await _frames(2)
	var play: Node = _top()
	assert_int(play.me).is_equal(1)
	assert_int(play.board.state.size).is_equal(5)
	assert_bool(play.board.interactive).is_false()
	assert_str(play._hint.text).is_equal("The computer moves first.")
	await _your_turn(play)
	assert_int(play.board.state.moves_played).is_equal(1)
	assert_bool(play.board.interactive).is_true()


func test_closing_a_box_counts_and_you_go_again() -> void:
	app.push(PlayScreen.create("dots3", "computer", "easy", true))
	await _frames(2)
	var play: Node = _top()
	var s := D.new_game(3)
	var four := D.box_lines(3, 4)
	for i in 3:
		s.lines[four[i]] = 1
	s.moves_played = 3
	play.board.set_state(s)
	await _frames(1)
	assert_str(play._hint.text).is_equal("A box has three sides: draw the fourth to close it.")
	play.board._tap(four[3])
	play.board.skip()
	await _frames(1)
	assert_int(play.board.state.boxes[4]).is_equal(0)
	assert_str(play._panels[0][2].text).is_equal("1")
	assert_int(play.board.state.turn).is_equal(0)
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).is_equal("A box! Draw another line.")


func test_the_computer_closing_boxes_is_told() -> void:
	app.push(PlayScreen.create("dots3", "computer", "easy", true))
	await _frames(2)
	var play: Node = _top()
	var s := D.new_game(3)
	# Box 0 and box 8 each have three sides; the computer is to move and takes both.
	for l in [0, 3, 12, D.across(3, 2, 2), D.down(3, 2, 2), D.down(3, 3, 2)]:
		s.lines[l] = 0
	s.moves_played = 6
	s.turn = 1
	play.board.set_state(s)
	await _your_turn(play)
	assert_int(play.board.state.score[1]).is_equal(2)
	assert_str(play._hint.text).starts_with("The computer closed 2 boxes. ")
	assert_str(play._panels[1][2].text).is_equal("2")


func test_pass_and_play_names_the_player_to_move() -> void:
	app.push(PlayScreen.create("dots3", "pass", "", true))
	await _frames(2)
	var play: Node = _top()
	assert_str(play._hint.text).is_equal("Player 1: Tap between two dots to draw a line.")
	play.board._tap(0)
	play.board.skip()
	await _frames(1)
	assert_str(play._hint.text).is_equal("Player 2: Tap between two dots to draw a line.")
	assert_bool(play.board.interactive).is_true()


func test_a_game_against_the_computer_ends_with_a_result_recorded_by_board_and_seat() -> void:
	var had := int(Store.data["games"]["dots3"]["first_wins"]) + int(Store.data["games"]["dots3"]["first_losses"])
	var other := int(Store.data["games"]["dots5"]["played"])
	app.push(PlayScreen.create("dots3", "computer", "easy", true))
	await _frames(2)
	var play: Node = _top()
	await _play_out(play, 3)
	assert_int(D.result(play.board.state)).is_not_equal(D.ONGOING)
	var result: Node = await _wait_for_result(play)
	assert_object(result).is_not_null()
	assert_str(result.get_script().resource_path).ends_with("dots_result_screen.gd")
	var texts := _texts(result)
	assert_bool(texts.has("You win!") or texts.has("The computer wins")).is_true()
	var s: D.State = play.board.state
	var winner := "You" if s.score[0] > s.score[1] else "The computer"
	assert_bool(texts.has("%s took %d boxes to %d." % [winner, maxi(s.score[0], s.score[1]), mini(s.score[0], s.score[1])])).is_true()
	assert_int(int(Store.data["games"]["dots3"]["first_wins"]) + int(Store.data["games"]["dots3"]["first_losses"])).is_equal(had + 1)
	assert_int(int(Store.data["games"]["dots5"]["played"])).is_equal(other)  # Each board keeps its own.


func test_every_ending_has_its_line() -> void:
	var s := D.new_game(1)
	s.score = PackedInt32Array([0, 1])
	s.outcome = D.WIN_1
	assert_str(ResultScreen.end_line(s, ["You", "The computer"])).is_equal("The computer took 1 box to 0.")
	s = D.new_game(3)
	s.score = PackedInt32Array([6, 3])
	s.outcome = D.WIN_0
	assert_str(ResultScreen.end_line(s, ["You", "The computer"])).is_equal("You took 6 boxes to 3.")
	assert_str(ResultScreen.end_line(s, ["Player 1", "Player 2"])).is_equal("Player 1 took 6 boxes to 3.")
	s.score = PackedInt32Array([2, 2])
	s.outcome = D.DRAW
	assert_str(ResultScreen.end_line(s, ["You", "The computer"])).is_equal("2 boxes each: a draw.")


func test_the_rules_card_and_the_profile() -> void:
	Games.how_to_play(app, "dots5")
	await _frames(2)
	var texts := _texts(app)
	assert_bool(texts.has("How to play Dots and Boxes")).is_true()
	assert_bool(texts.has("Go again")).is_true()
	Modal.close_top(app)
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(3)
	var profile: Node = _top()
	var ptexts := _texts(profile)
	assert_bool(ptexts.has("Dots and Boxes")).is_true()
	assert_bool(ptexts.has("3 × 3") and ptexts.has("5 × 5")).is_true()
