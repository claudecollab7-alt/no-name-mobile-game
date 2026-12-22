extends GdUnitTestSuite
## Hnefatafl in the app (BUILD_PLAN.md G14.4): home card, game page with the board and
## side choices (opening on the board last played), play against the computer or pass and
## play, what the other side took and the king's way to a corner told, the warning before
## a third repeat, undo, the result with why it ended, the record by board and side, the
## rules card and the profile.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const GamePage := preload("res://shell/screens/hnefatafl_game_page.gd")
const PlayScreen := preload("res://shell/screens/hnefatafl_play_screen.gd")
const ResultScreen := preload("res://shell/screens/hnefatafl_result_screen.gd")
const IDS := ["hnefatafl7", "hnefatafl11"]

var app: Node
var _saved := {}
var _saved_last := {}
var _saved_stats := {}


func before_test() -> void:
	for id: String in IDS:
		_saved[id] = (Store.data["games"][id] as Dictionary).duplicate(true)
		Store.data["games"][id]["tutorial_offered"] = true  # The lessons offer: test_hnefatafl_tutorial.gd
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


func _c(size: int, name: String) -> int:
	return Grid.cell(size, "abcdefghijk".find(name[0]), int(name.substr(1)) - 1)


## An empty board of `size` with pieces put on it: "x a4", "o d2", "k d4".
func _place(size: int, pieces: Array, turn := H.ATTACKERS) -> H.State:
	var s := H.new_game(size)
	s.board.fill(H.EMPTY)
	for p: String in pieces:
		s.board[_c(size, p.substr(2))] = {"x": H.ATTACKER, "o": H.DEFENDER, "k": H.KING}[p[0]]
	s.turn = turn
	s.moves_played = 10
	s.history = PackedStringArray([H.key(s)])
	return s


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
	while H.result(play.board.state) == H.ONGOING and Time.get_ticks_msec() < stop:
		play.board.skip()
		if play._human_turn() and not play._thinking and play.board.interactive and not play.board.busy:
			var moves := H.legal_moves(play.board.state)
			play.board.commit(moves[rng.randi_range(0, moves.size() - 1)])
		await get_tree().process_frame


func _wait_for_result(play: Node) -> Node:
	var stop := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < stop:
		await get_tree().process_frame
		if _top() != play:
			return _top()
	return null


func _open(id: String, mode: String, side: String, level := "easy") -> Node:
	Store.set_last("mode", mode)
	Store.set_last("tafl_side", side)
	Store.set_last("level", level)
	app.push(GamePage.create(id))
	await _frames(2)
	_top()._start()
	await _frames(3)
	return _top()


func test_the_home_card_opens_the_page_with_the_board_and_side_choices() -> void:
	Store.data["last"].erase("hnefatafl")  # Someone new: 7 x 7 first.
	var home: Node = app._tab_screens[0]
	assert_int(_texts(home).count("Hnefatafl")).is_equal(1)
	assert_bool(_texts(home).has("Viking chess: help the king escape")).is_true()
	home._open_hnefatafl()
	await _frames(2)
	var page: Node = _top()
	assert_str(page.get_script().resource_path).ends_with("hnefatafl_game_page.gd")
	assert_str(page.game_id).is_equal("hnefatafl7")
	var texts := _texts(page)
	for t in ["7 × 7", "11 × 11", "Against the computer", "Pass and play", "Play online", "Learn to play", "Attackers", "King's side", "Coin toss"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()
	for t in ["Puzzles"]:  # Not built yet.
		assert_bool(texts.has(t)).override_failure_message(t).is_false()
	assert_bool(page._about.text.contains("Brandubh")).is_true()
	page._set_board("hnefatafl11")
	assert_str(Store.last("hnefatafl")).is_equal("hnefatafl11")
	assert_bool(page._about.text.contains("Copenhagen")).is_true()
	page._set_mode("pass")
	assert_bool(page._side_row.visible).is_false()  # Pass and play: Player 1 attacks.
	page._set_mode("computer")
	assert_bool(page._side_row.visible).is_true()
	# Back later, the page opens on the board last played.
	assert_str(GamePage.create().game_id).is_equal("hnefatafl11")


func test_the_pictures_are_real_games_with_nothing_taken() -> void:
	for size: int in H.SIZES:
		var s := GamePage.sample_position(size)
		var start := H.new_game(size)
		assert_int(s.size).is_equal(size)
		assert_bool(H.is_over(s)).is_false()
		assert_int(s.moves_played).is_equal(10 if size == 11 else 6)
		for piece: int in [H.ATTACKER, H.DEFENDER, H.KING]:
			assert_int(H.count(s, piece)).is_equal(H.count(start, piece))
		assert_str(H.key(s)).is_not_equal(H.key(start))


func test_attacking_on_7x7_you_move_first_and_undo_takes_back_the_reply() -> void:
	var play: Node = await _open("hnefatafl7", "computer", "attackers")
	assert_str(play.get_script().resource_path).ends_with("hnefatafl_play_screen.gd")
	assert_int(play.me).is_equal(H.ATTACKERS)
	assert_int(play.board.size).is_equal(7)
	assert_bool(play.board.interactive).is_true()
	assert_bool(_texts(play).has("Attackers · move first")).is_true()
	assert_str(play._panels[0][2].text).is_equal("8")
	assert_str(play._panels[1][2].text).is_equal("5")
	assert_str(play._hint.text).is_equal("Trap the king. Tap a glowing piece, then where it slides.")
	play.board._tap(_c(7, "d7"))
	play.board._tap(_c(7, "b7"))
	await _your_turn(play)
	assert_int(play.board.state.moves_played).is_equal(2)  # The computer replied.
	play._undo()
	assert_int(play.board.state.moves_played).is_equal(0)
	assert_int(play.board.state.turn).is_equal(H.ATTACKERS)


func test_on_the_kings_side_the_computer_attacks_first() -> void:
	var play: Node = await _open("hnefatafl11", "computer", "kings")
	assert_int(play.me).is_equal(H.KINGS_SIDE)
	assert_int(play.board.size).is_equal(11)
	assert_bool(play.board.interactive).is_false()
	assert_str(play._hint.text).is_equal("The computer attacks and moves first.")
	assert_str(play._panels[0][2].text).is_equal("24")
	assert_str(play._panels[1][2].text).is_equal("13")
	await _your_turn(play)
	assert_int(play.board.state.turn).is_equal(H.KINGS_SIDE)
	assert_str(play._hint.text).is_equal("Get the king to a corner. Tap a glowing piece, then where it slides.")
	assert_int(Store.game_stat("hnefatafl11", "played")).is_equal(int(_saved["hnefatafl11"]["played"]))


func test_a_coin_toss_says_which_side_you_play() -> void:
	var play: Node = await _open("hnefatafl7", "computer", "toss")
	assert_bool(play.tossed).is_true()
	await _your_turn(play)
	var hint: String = play._hint.text
	var want := "Coin toss: you attack. " if play.me == H.ATTACKERS else "Coin toss: you play the king's side. "
	assert_bool(hint.begins_with(want)).override_failure_message(hint).is_true()


func test_pass_and_play_tells_what_was_taken_and_where_the_king_can_run() -> void:
	app.push(PlayScreen.create("hnefatafl7", "pass", ""))
	await _frames(1)
	var play: Node = _top()
	assert_bool(_texts(play).has("Player 1")).is_true()
	assert_bool(_buttons(play).has("Undo")).is_false()
	play.show_position(_place(7, ["x e4", "x c2", "o d4", "o f2", "k b6"]))
	assert_str(play._hint.text).is_equal("Player 1: Trap the king. Tap a glowing piece, then where it slides.")
	play.board._tap(_c(7, "c2"))
	play.board._tap(_c(7, "c4"))
	play.board.skip()
	await _frames(1)
	assert_int(H.count(play.board.state, H.DEFENDER)).is_equal(1)
	assert_str(play._panels[1][2].text).is_equal("2")
	assert_str(play._hint.text).is_equal("Player 1 took a piece. Player 2: Get the king to a corner. Tap a glowing piece, then where it slides.")
	# The king on an open edge: both sides are told.
	play.show_position(_place(7, ["x d2", "x f5", "o e4", "k a4"], H.KINGS_SIDE))
	assert_str(play._hint.text).is_equal("Player 2: The king has a clear way to a corner!")
	play.show_position(_place(7, ["x d2", "x f5", "o e4", "k a4"], H.ATTACKERS))
	assert_str(play._hint.text).is_equal("Player 1: The king can reach a corner next move. Block his way!")
	assert_int(PlayScreen.king_routes(play.board.state)).is_equal(2)


func test_a_move_that_repeats_a_third_time_is_asked_about_first() -> void:
	app.push(PlayScreen.create("hnefatafl7", "pass", ""))
	await _frames(1)
	var play: Node = _top()
	var s := _place(7, ["x b2", "x f6", "o d2", "k d4"], H.KINGS_SIDE)
	var m := H.encode(7, _c(7, "d2"), _c(7, "e2"))
	var k := H.key(H.after(s, m))
	s.history = PackedStringArray([k, H.key(s), k, H.key(s)])
	assert_bool(H.risks_repeat(s, m)).is_true()
	play.show_position(s)
	play.board._tap(_c(7, "d2"))
	play.board._tap(_c(7, "e2"))
	await _frames(1)
	assert_bool(_texts(app).has("Repeat the position?")).is_true()
	assert_int(play.board.state.moves_played).is_equal(10)  # Held.
	assert_int(play.board.picked()).is_equal(_c(7, "d2"))
	(_buttons(app)["Choose again"] as Button).pressed.emit()
	await _frames(1)
	assert_int(play.board.state.moves_played).is_equal(10)
	play.board._tap(_c(7, "e2"))
	await _frames(1)
	(_buttons(app)["Move anyway"] as Button).pressed.emit()
	play.board.skip()
	await _frames(1)
	assert_int(H.result(play.board.state)).is_equal(H.WIN_0)
	assert_str(play._hint.text).is_equal("The same position came up a third time, so the king's side loses.")
	# A move with no such risk, and every attackers' move, plays at once.
	var quiet := _place(7, ["x b2", "x f6", "o d2", "k d4"], H.KINGS_SIDE)
	play.show_position(quiet)
	play._finished = false
	play.board.interactive = true
	play.board._tap(_c(7, "d2"))
	play.board._tap(_c(7, "e2"))
	assert_int(play.board.state.moves_played).is_equal(11)


func test_the_king_escaping_wins_and_play_again_starts_afresh() -> void:
	var passed := Store.game_stat("hnefatafl7", "pass_games")
	app.push(PlayScreen.create("hnefatafl7", "pass", ""))
	await _frames(1)
	var play: Node = _top()
	play.show_position(_place(7, ["x d6", "x f3", "o e5", "k b1"], H.KINGS_SIDE))
	play.board._tap(_c(7, "b1"))
	play.board._tap(_c(7, "a1"))
	play.board.skip()
	assert_int(H.result(play.board.state)).is_equal(H.WIN_1)
	assert_str(play._hint.text).is_equal("The king reached a corner and escaped.")
	var result := await _wait_for_result(play)
	assert_object(result).is_not_null()
	if result == null:
		return
	assert_bool(_texts(result).has("Player 2 wins!")).is_true()
	assert_bool(_texts(result).has("The king reached a corner and escaped.")).is_true()
	assert_bool(_texts(result).has("HNEFATAFL 7 × 7  ·  PASS AND PLAY")).is_true()
	assert_int(Store.game_stat("hnefatafl7", "pass_games")).is_equal(passed + 1)
	(_buttons(result)["Play again"] as Button).pressed.emit()
	await _frames(2)
	assert_int(_top().board.state.moves_played).is_equal(0)
	assert_int(_top().board.size).is_equal(7)


func test_a_game_against_the_computer_ends_with_a_result_recorded_by_side() -> void:
	var played := Store.game_stat("hnefatafl7", "played")
	var attacking := Store.game_stat("hnefatafl7", "attack_wins") + Store.game_stat("hnefatafl7", "attack_losses")
	app.push(PlayScreen.create("hnefatafl7", "computer", "easy", true))
	await _frames(1)
	var play: Node = _top()
	await _play_out(play, 5)
	assert_int(H.result(play.board.state)).is_not_equal(H.ONGOING)
	var result := await _wait_for_result(play)
	assert_object(result).is_not_null()
	if result == null:
		return
	assert_str(result.get_script().resource_path).ends_with("hnefatafl_result_screen.gd")
	assert_int(Store.game_stat("hnefatafl7", "played")).is_equal(played + 1)
	if H.result(play.board.state) != H.DRAW:
		assert_int(Store.game_stat("hnefatafl7", "attack_wins") + Store.game_stat("hnefatafl7", "attack_losses")).is_equal(attacking + 1)
	assert_int(Store.game_stat("hnefatafl11", "played")).is_equal(int(_saved["hnefatafl11"]["played"]))
	var line := ResultScreen.end_line(play.board.state, ["You", "The computer"])
	assert_bool(_texts(result).has(line)).override_failure_message(line).is_true()
	var buttons := _buttons(result)
	assert_bool(buttons.has("Play the king")).is_true()
	(buttons["Play the king"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("hnefatafl_play_screen.gd")
	assert_int(_top().me).is_equal(H.KINGS_SIDE)
	assert_str(Store.last("tafl_side")).is_equal("kings")


func test_every_ending_has_its_line() -> void:
	var names := ["You", "The computer"]
	var s := H.new_game(11)
	var lines := {
		H.ESCAPED: "The king reached a corner and escaped.",
		H.FORT: "The king built a fort on the edge that no attacker can break.",
		H.KING_TAKEN: "The king was captured.",
		H.RING: "The attackers closed a ring round the king and all his defenders.",
		H.REPEAT: "The same position came up a third time, so the king's side loses.",
		H.QUIET: "50 moves each with nothing captured: a draw.",
	}
	for why: String in lines:
		s.reason = why
		assert_str(ResultScreen.end_line(s, names)).is_equal(lines[why])
	s.reason = H.BLOCKED
	s.outcome = H.WIN_0
	assert_str(ResultScreen.end_line(s, names)).is_equal("The computer has no move.")
	s.outcome = H.WIN_1
	assert_str(ResultScreen.end_line(s, names)).is_equal("You have no move.")


func test_the_rules_cards_and_the_profile() -> void:
	Games.how_to_play(app, "hnefatafl11")
	await _frames(1)
	var texts := _texts(app)
	assert_bool(texts.has("How to play Hnefatafl")).is_true()
	for t in ["Two sides", "Capture", "Special squares", "Shieldwall", "Exit fort", "Ring"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()
	assert_bool(_buttons(app).has("Try the tutorial")).is_true()
	Modal.close_top(app)
	await _frames(1)
	Games.how_to_play(app, "hnefatafl7")
	await _frames(1)
	texts = _texts(app)
	assert_bool(texts.has("Shieldwall")).is_false()
	assert_bool(texts.has("Capturing the king")).is_true()
	Modal.close_top(app)
	await _frames(1)
	Store.data["games"]["hnefatafl7"]["attack_wins"] = 3
	Store.data["games"]["hnefatafl7"]["attack_losses"] = 2
	Store.data["games"]["hnefatafl11"]["defend_wins"] = 7
	Store.data["games"]["hnefatafl11"]["defend_losses"] = 1
	app.push(load("res://shell/screens/profile_screen.gd").new())
	await _frames(2)
	texts = _texts(_top())
	for t in ["Hnefatafl", "7 × 7 attacking", "3 – 2", "11 × 11 king's side", "7 – 1"]:
		assert_bool(texts.has(t)).override_failure_message(t).is_true()
