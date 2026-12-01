extends GdUnitTestSuite
## Oware online (BUILD_PLAN.md G10.5, DISCUSSION.md section 37): the lobby starts Oware
## rooms on Oware's rules, checks feeding, and ends a game that repeats or can't feed
## with reason "repeat" or "stuck"; through the real screens a room plays on the Oware
## board and the result explains such an ending.

const S := preload("res://games/sowing/sowing_rules.gd")
const PORT := 9202

var lobby: OnlineLobby
var now := 1000


func before_test() -> void:
	lobby = OnlineLobby.new(42)
	now = 1000


func _hello(peer: int, name := "Ana") -> Array:
	return lobby.handle(peer, {"t": "hello", "v": OnlineLobby.PROTOCOL, "name": name, "avatar": "goat", "colour": 1}, now)


func _to(out: Array, peer: int, t: String) -> Dictionary:
	for pair: Array in out:
		if pair[0] == peer and pair[1]["t"] == t:
			return pair[1]
	return {}


## Ana (peer 1) moves first.
func _start() -> Array:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var code: String = _to(lobby.handle(1, {"t": "create", "side": "first", "game": "oware"}, now), 1, "room")["code"]
	return lobby.handle(2, {"t": "join", "code": code}, now)


## Puts a hand-made position in the one room, Ana to move.
func _position(pits: Array, stores: Array) -> S.State:
	var s := S.new_game(S.OWARE, 0)
	s.pits = PackedInt32Array(pits)
	s.stores = PackedInt32Array(stores)
	s.history = PackedInt64Array()
	lobby.rooms.values()[0]["state"] = s
	return s


func test_an_oware_room_starts_with_four_seeds_in_twelve_pits() -> void:
	var start := _to(_start(), 2, "start")
	assert_str(start["game"]).is_equal("oware")
	assert_array(start["state"]["pits"]).is_equal([4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4])
	assert_int((start["state"]["history"] as Array).size()).is_equal(1)  # Sent as text.


func test_quick_match_pairs_oware_only_with_oware() -> void:
	_hello(1)
	_hello(2)
	_hello(3)
	lobby.handle(1, {"t": "search", "side": "any", "game": "kalah"}, now)
	assert_dict(_to(lobby.handle(2, {"t": "search", "side": "any", "game": "oware"}, now), 2, "searching")).is_not_empty()
	var out := lobby.handle(3, {"t": "search", "side": "any", "game": "oware"}, now)
	assert_str(_to(out, 2, "start")["game"]).is_equal("oware")


func test_the_server_refuses_a_pit_that_cannot_feed_an_empty_row() -> void:
	_start()
	_position([1, 0, 4, 0, 1, 0, 0, 0, 0, 0, 0, 0], [20, 22])
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": 0}, now), 1, "sync")).is_not_empty()
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": 2}, now), 2, "moved")).is_not_empty()


func test_a_repeated_position_ends_with_reason_repeat() -> void:
	_start()
	var s := _position([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1], [23, 23])
	s.history = S.after(s, 5).history  # The position after Ana's move was seen before.
	var end := _to(lobby.handle(1, {"t": "move", "m": 5}, now), 2, "end")
	assert_str(end["reason"]).is_equal("repeat")
	assert_str(end["winner"]).is_equal("second")  # Each keeps their own: 23 to 25.


func test_no_move_to_feed_an_empty_row_ends_with_reason_stuck() -> void:
	_start()
	_position([0, 0, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0], [23, 23])
	var end := _to(lobby.handle(1, {"t": "move", "m": 5}, now), 2, "end")  # Ana's row is empty and Ben can't reach it.
	assert_str(end["reason"]).is_equal("stuck")
	assert_str(end["winner"]).is_equal("second")


func test_a_game_won_by_captures_ends_with_reason_seeds() -> void:
	_start()
	_position([0, 0, 0, 0, 0, 1, 1, 5, 0, 0, 0, 1], [23, 17])
	var end := _to(lobby.handle(1, {"t": "move", "m": 5}, now), 2, "end")  # Takes 2 for 25.
	assert_str(end["reason"]).is_equal("seeds")
	assert_str(end["winner"]).is_equal("first")


func test_random_oware_games_over_the_lobby_all_end() -> void:
	for game_seed in [3, 8, 21]:
		before_test()
		_start()
		var rng := RandomNumberGenerator.new()
		rng.seed = game_seed
		var ended := {}
		for i in 600:
			var s: S.State = lobby.rooms.values()[0]["state"]
			var moves := S.legal_moves(s)
			ended = _to(lobby.handle(1 if s.turn == 0 else 2, {"t": "move", "m": moves[rng.randi_range(0, moves.size() - 1)]}, now), 2, "end")
			if not ended.is_empty():
				break
		assert_bool(str(ended.get("winner", "")) in ["first", "second", "draw"]).is_true()
		assert_bool(str(ended.get("reason", "")) in ["seeds", "repeat", "stuck"]).is_true()


# ---------- Through the screens ----------

func _until(cond: Callable, frames := 600) -> bool:
	for i in frames:
		if cond.call():
			return true
		await get_tree().process_frame
	return false


func _script_of(n: Node) -> String:
	return n.get_script().resource_path if n != null else ""


func test_an_oware_room_plays_through_the_screens_and_explains_a_stuck_end() -> void:
	var server: NetServer = auto_free(NetServer.new())
	server.auto_start = false
	add_child(server)
	server.start(PORT)
	var saved := str(Store.data["online"]["server"])
	Store.data["online"]["server"] = "127.0.0.1:%d" % PORT
	Online.go_offline()
	var app: Node = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)
	var friend: Node = auto_free(load("res://shell/online.gd").new())
	friend.use_saved_token = false
	friend.url_override = "ws://127.0.0.1:%d" % PORT
	var inbox: Array = []
	friend.message.connect(func(m: Dictionary) -> void: inbox.append(m))
	add_child(friend)
	friend.go_online()
	var top := func() -> Node: return app._stack[-1] if not app._stack.is_empty() else null

	app.push(load("res://shell/screens/sowing_game_page.gd").create("oware"))
	await get_tree().process_frame
	var texts: Array = top.call().find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_bool(texts.has("Play online")).is_true()
	app.push(load("res://shell/screens/online_screen.gd").create("oware"))
	assert_bool(await _until(func() -> bool: return Online.status == "online" and friend.status == "online")).is_true()
	top.call()._create()
	assert_bool(await _until(func() -> bool: return _script_of(top.call()).ends_with("waiting_screen.gd") and top.call()._code_box.visible)).is_true()
	friend.send({"t": "join", "code": top.call()._code_label.text})
	assert_bool(await _until(func() -> bool: return _script_of(top.call()).ends_with("sowing_play_screen.gd"))).is_true()
	var play: Node = top.call()
	assert_str(play.game_id).is_equal("oware")
	assert_int(play.board.pits_per_side()).is_equal(6)

	# A move each way on the real board.
	var s: S.State = play.board.state
	if s.turn == play.me:
		play.board._tap(S.legal_moves(s)[0])
		assert_bool(await _until(func() -> bool: return inbox.any(func(m: Dictionary) -> bool: return m["t"] == "moved"))).is_true()
	else:
		friend.send({"t": "move", "m": S.legal_moves(s)[0]})
		assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 1)).is_true()
	play.board.skip()

	# The server ends a game that can't feed: the result says why and it counts.
	var losses := Store.game_stat("oware", "losses")
	var final := S.new_game(S.OWARE, 0)
	final.pits = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	final.stores = PackedInt32Array([23, 25] if play.me == 0 else [25, 23])
	final.over = true
	play._on_online({"t": "end", "winner": "second" if play.me == 0 else "first", "reason": "stuck", "state": S.to_dict(final)})
	assert_bool(await _until(func() -> bool: return _script_of(top.call()).ends_with("sowing_result_screen.gd"))).is_true()
	var result: Node = top.call()
	assert_str(result.ending).is_equal("stuck")
	assert_str(result.reason).is_equal("seeds")
	var shown: Array = result.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_bool(shown.any(func(t: String) -> bool: return t.contains("No move could give the empty row seeds"))).is_true()
	assert_int(Store.game_stat("oware", "losses")).is_equal(losses + 1)

	Store.data["online"]["server"] = saved
	Online.go_offline()
	friend.go_offline()
