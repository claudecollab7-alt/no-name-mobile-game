extends GdUnitTestSuite
## Coming back after a lost connection, in every online game. The phone reconnects by
## itself with its saved token, the server puts it back in its seat and sends the game
## again, and the play screen shows what was missed while away.

const K := preload("res://games/checkers/checkers_rules.gd")
const PORT := 9206
const TWO_PLAYER := ["aadupuli", "baghchal", "kalah", "pallanguzhi", "oware", "fourinrow", "reversi", "checkers", "checkers_intl", "morris", "fanorona", "dots3", "dots5"]
const RACE := ["ludo", "snakes", "dayakattam"]

var server: NetServer
var app: Node
var friend: Node
var friend_inbox: Array = []
var _saved_online := {}
var _saved_games := {}
var _saved_stats := {}


func before_test() -> void:
	friend_inbox = []
	server = auto_free(NetServer.new())
	server.auto_start = false
	add_child(server)
	server.start(PORT)
	_saved_online = (Store.data["online"] as Dictionary).duplicate(true)
	_saved_games = (Store.data["games"] as Dictionary).duplicate(true)
	_saved_stats = (Store.data["stats"] as Dictionary).duplicate(true)
	Store.data["online"]["server"] = "127.0.0.1:%d" % PORT
	Online.go_offline()
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)
	friend = auto_free(load("res://shell/online.gd").new())
	friend.use_saved_token = false
	friend.url_override = "ws://127.0.0.1:%d" % PORT
	friend.message.connect(func(m: Dictionary) -> void: friend_inbox.append(m))
	add_child(friend)
	friend.go_online()


func after_test() -> void:
	Store.data["online"] = _saved_online
	Store.data["games"] = _saved_games
	Store.data["stats"] = _saved_stats
	Store.save_data()
	Online.go_offline()
	friend.go_offline()


func _until(cond: Callable, ms := 8000) -> bool:
	var stop := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < stop:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func _top() -> Node:
	return app._stack[-1] if not app._stack.is_empty() else null


func _heard(t: String) -> bool:
	return friend_inbox.any(func(m: Dictionary) -> bool: return m["t"] == t)


## A position as text, the way it arrives over the network, so two can be compared.
func _text(d: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)))


func test_the_phone_reconnects_by_itself() -> void:
	Online.go_online()
	assert_bool(await _until(func() -> bool: return Online.status == "online")).is_true()
	var token: String = Online.token
	Online._ws.close()
	assert_bool(await _until(func() -> bool: return Online.status == "connecting")).is_true()
	assert_bool(await _until(func() -> bool: return Online.status == "online")).is_true()
	assert_str(Online.token).is_equal(token)


func test_with_no_server_it_says_so_and_keeps_trying() -> void:
	Store.data["online"]["server"] = "127.0.0.1:%d" % (PORT + 90)  # Nothing listens there.
	Online.go_online()
	Online._fail()  # As when the attempt gives up, which takes the system half a minute.
	assert_str(Online.status).is_equal("connecting")
	Online._fail()
	assert_str(Online.status).is_equal("unreachable")
	Online._retry_at = 0
	assert_bool(await _until(func() -> bool: return Online._ws != null)).is_true()
	assert_str(Online.status).is_equal("unreachable")  # Trying again, without flickering.
	# The server is back: the next try gets through.
	Store.data["online"]["server"] = "127.0.0.1:%d" % PORT
	Online._fail()
	Online._retry_at = 0
	assert_bool(await _until(func() -> bool: return Online.status == "online")).is_true()


func test_every_two_player_game_shows_the_move_missed_while_away() -> void:
	assert_bool(await _until(func() -> bool: return friend.status == "online")).is_true()
	for game: String in TWO_PLAYER:
		friend_inbox.clear()
		# You take the side that moves second, so the friend's move is the one missed.
		var side: String = "tigers" if Games.is_tiger(game) else "second"
		app.push(load("res://shell/screens/waiting_screen.gd").create("room", side, game))
		assert_bool(await _until(func() -> bool: return _top().get("_code_box") != null and _top()._code_box.visible)).override_failure_message(game).is_true()
		friend.send({"t": "join", "code": _top()._code_label.text})
		assert_bool(await _until(func() -> bool: return _top().get("board") != null)).override_failure_message(game).is_true()
		var play: Node = _top()
		var room: Dictionary = server.lobby.rooms.values()[0]

		Online._ws.close()
		assert_bool(await _until(func() -> bool: return _heard("opponent_away"))).override_failure_message(game).is_true()
		var m: Variant
		if game in OnlineLobby.CHECKERS_GAMES:
			m = Array((K.legal_moves(room["state"])[0] as K.Move).path)
		else:
			m = server.lobby._legal(room)[0]
		friend.send({"t": "move", "m": m})
		assert_bool(await _until(func() -> bool: return _heard("moved"))).override_failure_message(game).is_true()
		assert_str(_text(server.lobby._dict({"game": game, "state": play.board.state}))).override_failure_message(game + ": nothing was missed").is_not_equal(_text(server.lobby._dict(room)))

		Online._retry_at = 0  # No need to sit out the three seconds before trying again.
		assert_bool(await _until(func() -> bool: return _heard("opponent_back"))).override_failure_message(game).is_true()
		var caught_up := await _until(func() -> bool:
			return _text(server.lobby._dict({"game": game, "state": play.board.state})) == _text(server.lobby._dict(room)))
		assert_bool(caught_up).override_failure_message(game + ": the board is not the server's").is_true()
		assert_object(_top()).is_same(play)

		friend.send({"t": "leave"})
		assert_bool(await _until(func() -> bool: return _top() != play)).override_failure_message(game).is_true()
		app.home()
		for i in 20:  # The result screen's own "leave" reaches the server before the next room.
			await get_tree().process_frame
		assert_bool(server.lobby.rooms.is_empty()).override_failure_message(game).is_true()


func test_every_race_game_shows_the_roll_missed_while_away() -> void:
	for game: String in RACE:
		var lobby := OnlineLobby.new(7)
		for peer in [1, 2]:
			lobby.handle(peer, {"t": "hello", "v": OnlineLobby.PROTOCOL, "name": "P%d" % peer}, 0)
		lobby.handle(1, {"t": "search", "game": game, "players": 2}, 0)
		var starts := {}
		for pair: Array in lobby.handle(2, {"t": "search", "game": game, "players": 2}, 0):
			if pair[1]["t"] == "start":
				starts[pair[0]] = pair[1]
		# Whoever doesn't start is the one who drops out.
		var mover := 1 if int(starts[1]["you"]) == int(starts[1]["state"]["turn"]) else 2
		var me := 3 - mover
		var start: Dictionary = starts[me]
		var play: Node = load("res://shell/screens/%s_play_screen.gd" % game).create_online(JSON.parse_string(JSON.stringify(start)))
		app.push(play)
		await get_tree().process_frame
		var token: String = lobby.players[me]["token"]
		lobby.disconnected(me, 10)
		lobby.handle(mover, {"t": "roll"}, 20)
		var back := {}
		for pair: Array in lobby.handle(3, {"t": "hello", "v": OnlineLobby.PROTOCOL, "token": token}, 30):
			if pair[0] == 3 and pair[1]["t"] == "start":
				back = JSON.parse_string(JSON.stringify(pair[1]))
		assert_dict(back).override_failure_message(game).is_not_empty()
		var rules: Dictionary = {"ludo": LudoRules, "snakes": SnakesRules, "dayakattam": DayakattamRules}
		var now_text := _text(back["state"])
		assert_str(_text(rules[game].to_dict(play.board.state))).override_failure_message(game).is_not_equal(now_text)
		play._on_online(back)
		assert_bool(await _until(func() -> bool: return _text(rules[game].to_dict(play.board.state)) == now_text)).override_failure_message(game).is_true()
		play.set("_finished", true)
		app.home()
		await get_tree().process_frame
