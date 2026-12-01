extends GdUnitTestSuite
## Oware in the app (BUILD_PLAN.md G10.4, DISCUSSION.md section 37): the home card, the
## game page (no lessons or online until they're built), pass and play to the result,
## the hints for a grand slam and for feeding, and a repeated position explained on the
## result and counted in the record.

const S := preload("res://games/sowing/sowing_rules.gd")
const SowingGamePage := preload("res://shell/screens/sowing_game_page.gd")

var app: Node


func before_test() -> void:
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _top() -> Node:
	return app._stack[-1] if not app._stack.is_empty() else null


func _texts(n: Node) -> Array:
	var out: Array = []
	for l in n.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


func _open_play(mode: String, level := "easy") -> Node:
	Store.set_last("mode", mode)
	Store.set_last("level", level)
	app.push(SowingGamePage.create("oware"))
	await _frames(2)
	_top()._start()
	await _frames(3)
	return _top()


## Puts a hand-made position on the board, you (player 0) to move.
func _position(play: Node, pits: Array, stores: Array) -> S.State:
	var s := S.new_game(S.OWARE, 0)
	s.pits = PackedInt32Array(pits)
	s.stores = PackedInt32Array(stores)
	s.history = PackedInt64Array()
	play._history.clear()
	play.board.set_state(s)
	return s


func test_the_home_screen_has_an_oware_card_beside_the_other_seed_games() -> void:
	var texts := _texts(app._tab_screens[0])
	for title: String in ["Mancala", "Pallanguzhi", "Oware"]:
		assert_bool(texts.has(title)).override_failure_message(title).is_true()


func test_the_page_leaves_out_lessons_and_online_until_they_are_built() -> void:
	app.push(SowingGamePage.create("oware"))
	await _frames(2)
	var texts := _texts(_top())
	assert_bool(texts.has("Oware")).is_true()
	assert_bool(texts.has("Pass and play")).is_true()
	assert_bool(texts.has("Learn to play")).is_false()
	assert_bool(texts.has("Play online")).is_false()
	app.pop()
	app.push(SowingGamePage.create("kalah"))  # Mancala keeps both.
	await _frames(2)
	texts = _texts(_top())
	assert_bool(texts.has("Learn to play") and texts.has("Play online")).is_true()


func test_the_rules_card_has_oware_rules_and_no_tutorial_button_yet() -> void:
	Games.how_to_play(app, "oware")
	await _frames(2)
	var modal: Node = app.get_child(app.get_child_count() - 1)
	var texts := _texts(modal)
	assert_bool(texts.has("Grand slam")).is_true()
	assert_bool(texts.has("Feed")).is_true()
	var buttons: Array = []
	for b in modal.find_children("*", "Button", true, false):
		buttons.append((b as Button).text)
	assert_bool(buttons.has("Try the tutorial")).is_false()
	Modal.close_top(app)


func test_pass_and_play_reaches_the_result_and_counts_the_game() -> void:
	var before := Store.game_stat("oware", "pass_games")
	var play: Node = await _open_play("pass")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var guard := 0
	while not play.board.state.over and guard < 600:
		var moves := S.legal_moves(play.board.state)
		play.board.play_move(moves[rng.randi_range(0, moves.size() - 1)])
		play.board.skip()
		await _frames(1)
		guard += 1
	assert_bool(play.board.state.over).is_true()
	await get_tree().create_timer(0.5).timeout
	assert_str(_top().get_script().resource_path).is_equal("res://shell/screens/sowing_result_screen.gd")
	assert_int(Store.game_stat("oware", "pass_games")).is_equal(before + 1)


func test_a_grand_slam_is_explained_even_when_the_move_is_skipped() -> void:
	var play: Node = await _open_play("computer")
	_position(play, [0, 3, 0, 0, 2, 2, 1, 2, 0, 0, 0, 0], [18, 20])
	await _frames(1)
	play.board._tap(5)
	play.board.skip()
	await _frames(1)
	assert_str(play._hint.text).contains("Grand slam")
	assert_int(play.board.state.stores[0]).is_equal(18)


func test_an_empty_row_tells_you_to_feed_it() -> void:
	var play: Node = await _open_play("computer")
	_position(play, [1, 0, 4, 0, 1, 0, 0, 0, 0, 0, 0, 0], [20, 22])
	await _frames(1)
	assert_str(play._hint.text).contains("must sow seeds into it")
	var sounds: Array = []
	play.board.played.connect(func(k: String) -> void: sounds.append(k))
	play.board._tap(0)  # Can't reach their row.
	assert_array(sounds).is_equal(["nope"])


func test_a_repeated_position_ends_the_game_and_the_result_says_why() -> void:
	var losses := Store.game_stat("oware", "losses")
	var play: Node = await _open_play("computer")
	var s := _position(play, [0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1], [23, 23])
	s.history = S.after(s, 5).history  # The position after your move was seen before.
	await _frames(1)
	play.board._tap(5)
	play.board.skip()
	await get_tree().create_timer(0.5).timeout
	var result := _top()
	assert_str(result.get_script().resource_path).is_equal("res://shell/screens/sowing_result_screen.gd")
	assert_str(result.ending).is_equal("repeat")
	assert_bool(_texts(result).any(func(t: String) -> bool: return t.contains("came round again"))).is_true()
	assert_int(Store.game_stat("oware", "losses")).is_equal(losses + 1)  # 23 to 25.
