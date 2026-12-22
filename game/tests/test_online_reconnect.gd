extends GdUnitTestSuite
## Coming back after a lost connection, in every online game. The phone reconnects by
## itself with its saved token, the server puts it back in its seat and sends the game
## again, and the play screen shows what was missed while away. A strip says the
## connection is lost and then that you're back; a game that ended meanwhile (away for
## over a minute, or the other player gave up) ends with its result, and one the server
## no longer has says so. Waiting screens carry on looking, or make the room again.

const K := preload("res://games/checkers/checkers_rules.gd")
const PORT := 9206
const TWO_PLAYER := ["aadupuli", "baghchal", "kalah", "pallanguzhi", "oware", "fourinrow", "reversi", "checkers", "checkers_intl", "morris", "fanorona", "dots3", "dots5", "hnefatafl7", "hnefatafl11"]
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


func _texts(root: Node) -> Array:
	var out: Array = []
	for l in root.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			out.append((l as Label).text)
	return out


func _link(play: Node) -> OnlineLink:
	for c in play.get_children():
		if c is OnlineLink:
			return c
	return null


func _room() -> Dictionary:
	return server.lobby.rooms.values()[0]


## Drops your line and keeps the phone from trying again until _come_back().
func _drop() -> void:
	Online._ws.close()
	assert_bool(await _until(func() -> bool: return Online.status == "connecting")).is_true()
	Online._retry_at = Time.get_ticks_msec() + 600000


func _come_back() -> void:
	Online._retry_at = 0


## A game of `game` with the friend, you moving second (or the tigers).
func _open(game: String) -> Node:
	friend_inbox.clear()
	assert_bool(await _until(func() -> bool: return friend.status == "online")).is_true()
	var side: String = "tigers" if Games.is_tiger(game) else "second"
	app.push(load("res://shell/screens/waiting_screen.gd").create("room", side, game))
	assert_bool(await _until(func() -> bool: return _top().get("_code_box") != null and _top()._code_box.visible)).override_failure_message(game).is_true()
	friend.send({"t": "join", "code": _top()._code_label.text})
	assert_bool(await _until(func() -> bool: return _top().get("board") != null)).override_failure_message(game).is_true()
	return _top()


func _close() -> void:
	friend.send({"t": "leave"})
	app.home()
	for i in 20:  # The screen's own "leave" reaches the server before the next room.
		await get_tree().process_frame
	assert_bool(server.lobby.rooms.is_empty()).is_true()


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


func test_a_line_gone_silent_counts_as_dropped() -> void:
	Online.go_online()
	assert_bool(await _until(func() -> bool: return Online.status == "online")).is_true()
	Online._ping_in = 0.0
	Online._silent = 5.0
	assert_bool(await _until(func() -> bool: return Online._silent < 1.0)).is_true()  # The server answered the ping.
	server.set_process(false)  # The server says nothing more.
	for i in 5:
		await get_tree().process_frame
	Online._silent = Online.SILENT_LIMIT + 1.0
	assert_bool(await _until(func() -> bool: return Online.status == "connecting")).is_true()
	server.set_process(true)
	assert_bool(await _until(func() -> bool: return Online.status == "online")).is_true()


func test_every_two_player_game_shows_the_move_missed_while_away() -> void:
	for game: String in TWO_PLAYER:
		var play := await _open(game)
		var room := _room()
		var link := _link(play)
		assert_object(link).override_failure_message(game).is_not_null()
		assert_bool(link.visible).is_false()
		await _drop()
		assert_bool(await _until(func() -> bool: return _heard("opponent_away"))).override_failure_message(game).is_true()
		assert_bool(_texts(link).has("Connection lost")).override_failure_message(game).is_true()
		assert_bool(_texts(link).any(func(s: String) -> bool: return s.ends_with("s left to come back."))).override_failure_message(str(_texts(link))).is_true()
		var m: Variant
		if game in OnlineLobby.CHECKERS_GAMES:
			m = Array((K.legal_moves(room["state"])[0] as K.Move).path)
		else:
			m = server.lobby._legal(room)[0]
		friend.send({"t": "move", "m": m})
		assert_bool(await _until(func() -> bool: return _heard("moved"))).override_failure_message(game).is_true()
		assert_str(_text(server.lobby._dict({"game": game, "state": play.board.state}))).override_failure_message(game + ": nothing was missed").is_not_equal(_text(server.lobby._dict(room)))

		_come_back()
		assert_bool(await _until(func() -> bool: return _heard("opponent_back"))).override_failure_message(game).is_true()
		var caught_up := await _until(func() -> bool:
			return _text(server.lobby._dict({"game": game, "state": play.board.state})) == _text(server.lobby._dict(room)))
		assert_bool(caught_up).override_failure_message(game + ": the board is not the server's").is_true()
		assert_object(_top()).is_same(play)
		assert_array(_texts(link)).override_failure_message(game).is_equal(["You're back"])
		assert_bool(await _until(func() -> bool: return play.board.interactive)).override_failure_message(game + ": no taps").is_true()
		await _close()


func test_no_taps_while_the_connection_is_lost() -> void:
	var play := await _open("fourinrow")
	friend.send({"t": "move", "m": 3})
	assert_bool(await _until(func() -> bool: return play.board.interactive)).is_true()
	await _drop()
	await get_tree().process_frame
	assert_bool(play.board.interactive).is_false()
	play._on_changed()  # As when a notice runs out.
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(play.board.interactive).is_false()
	_link(play)._left = -1.0
	await get_tree().process_frame
	assert_bool(_texts(_link(play)).has("Still trying. The game may be over by now.")).is_true()
	_come_back()
	assert_bool(await _until(func() -> bool: return play.board.interactive)).is_true()
	await _close()


func test_away_for_over_a_minute_ends_every_game_with_its_result() -> void:
	for game: String in TWO_PLAYER:
		var play := await _open(game)
		var losses := Store.game_stat(game, "losses") if not Games.is_tiger(game) else 0
		await _drop()
		assert_bool(await _until(func() -> bool: return _heard("opponent_away"))).override_failure_message(game).is_true()
		var away: Dictionary = _room()["away"]
		away[away.keys()[0]] = -OnlineLobby.RECONNECT_MS  # The minute has gone by.
		assert_bool(await _until(func() -> bool: return _heard("end"))).override_failure_message(game).is_true()
		assert_str(friend_inbox.filter(func(x: Dictionary) -> bool: return x["t"] == "end")[0]["reason"]).is_equal("away")
		_come_back()
		assert_bool(await _until(func() -> bool: return _top() != play)).override_failure_message(game).is_true()
		var texts := _texts(_top())
		assert_bool(texts.has("You lost connection and didn't come back.")).override_failure_message(game + str(texts)).is_true()
		assert_bool(_top()._rematch_button.disabled).override_failure_message(game).is_true()
		assert_bool(_link(play).visible).override_failure_message(game).is_false()
		if not Games.is_tiger(game):
			assert_int(Store.game_stat(game, "losses")).override_failure_message(game).is_equal(losses + 1)
		await _close()


func test_the_other_player_giving_up_while_you_are_away_is_your_win() -> void:
	var play := await _open("morris")
	var wins := Store.game_stat("morris", "wins")
	await _drop()
	assert_bool(await _until(func() -> bool: return _heard("opponent_away"))).is_true()
	friend.send({"t": "resign"})
	assert_bool(await _until(func() -> bool: return _heard("end"))).is_true()
	_come_back()
	assert_bool(await _until(func() -> bool: return _top() != play)).is_true()
	assert_bool(_texts(_top()).has("You win!")).is_true()
	assert_int(Store.game_stat("morris", "wins")).is_equal(wins + 1)
	# Both are still here, so a rematch works.
	friend.send({"t": "rematch"})
	_top()._ask_rematch()
	assert_bool(await _until(func() -> bool: return _top().get("board") != null and _top() != play)).is_true()
	# Dropping with a result on screen instead closes the room: no rematch.
	Online.send({"t": "resign"})
	assert_bool(await _until(func() -> bool: return _top().get("_rematch_button") != null)).is_true()
	await _drop()
	assert_bool(await _until(func() -> bool: return _heard("opponent_left"))).is_true()
	_come_back()
	assert_bool(await _until(func() -> bool: return _top()._rematch_button.disabled)).is_true()
	assert_bool(_texts(_top()).has("Your connection dropped, so a rematch isn't possible.")).is_true()
	await _close()


func test_a_game_the_server_no_longer_has_says_so() -> void:
	var play := await _open("fanorona")
	var played := Store.game_stat("fanorona", "played")
	await _drop()
	server.lobby = OnlineLobby.new(3)  # The server was restarted.
	_come_back()
	assert_bool(await _until(func() -> bool: return _texts(app).has("The game is gone"))).is_true()
	assert_bool(play.board.interactive).is_false()
	assert_bool(_link(play).visible).is_false()
	assert_int(Store.game_stat("fanorona", "played")).is_equal(played)
	Modal.close_top(app)


func test_leaving_with_no_connection_is_told_to_the_server_later() -> void:
	var play := await _open("reversi")
	await _drop()
	play._confirm_leave()
	for b in app.find_children("*", "Button", true, false):
		if (b as Button).text == "Leave":
			(b as Button).pressed.emit()
	assert_bool(await _until(func() -> bool: return _top() != play)).is_true()
	var heard: Array = []
	var listen := func(m: Dictionary) -> void: heard.append(m["t"])
	Online.message.connect(listen)
	_come_back()
	assert_bool(await _until(func() -> bool: return _heard("end"))).is_true()
	assert_str(friend_inbox.filter(func(x: Dictionary) -> bool: return x["t"] == "end")[0]["reason"]).is_equal("left")
	assert_bool(await _until(func() -> bool: return Online.status == "online" and heard.has("welcome"))).is_true()
	assert_bool(heard.has("start") or heard.has("end")).is_false()  # Not pulled back into it.
	Online.message.disconnect(listen)
	assert_bool(server.lobby.missed.is_empty()).is_true()
	await _close()


func test_waiting_carries_on_after_a_lost_connection() -> void:
	# Looking for a player: it looks again.
	app.push(load("res://shell/screens/waiting_screen.gd").create("search", "any", "morris"))
	assert_bool(await _until(func() -> bool: return server.lobby.queue.size() == 1)).is_true()
	await _drop()
	await get_tree().process_frame
	assert_bool(_texts(_top()).has("Connection lost")).is_true()
	assert_bool(await _until(func() -> bool: return server.lobby.queue.is_empty())).is_true()
	_come_back()
	assert_bool(await _until(func() -> bool: return server.lobby.queue.size() == 1)).is_true()
	assert_bool(_texts(_top()).has("Looking for a player")).is_true()
	app.pop()
	assert_bool(await _until(func() -> bool: return server.lobby.queue.is_empty())).is_true()
	# A room for a friend: made again, and the new code is pointed out.
	app.push(load("res://shell/screens/waiting_screen.gd").create("room", "first", "morris"))
	assert_bool(await _until(func() -> bool: return _top()._code_box.visible)).is_true()
	await _drop()
	assert_bool(await _until(func() -> bool: return server.lobby.rooms.is_empty())).is_true()
	_come_back()
	assert_bool(await _until(func() -> bool: return server.lobby.rooms.size() == 1 and _top()._code_box.visible)).is_true()
	assert_bool(await _until(func() -> bool: return _top()._code_label.text == server.lobby.rooms.keys()[0])).is_true()
	assert_bool(_texts(_top()).has("Your connection dropped, so the code is new. Send it to them again.")).is_true()
	_top()._cancel()
	assert_bool(await _until(func() -> bool: return server.lobby.rooms.is_empty())).is_true()


func test_a_race_room_is_made_again_or_joined_again() -> void:
	app.push(load("res://shell/screens/ludo_room_screen.gd").create_request({"t": "create", "game": "ludo", "seats": ["you", "friend", "empty", "empty"]}))
	assert_bool(await _until(func() -> bool: return not _top().room.is_empty())).is_true()
	await _drop()
	assert_str(_top()._title.text).is_equal("Connection lost")
	assert_bool(await _until(func() -> bool: return server.lobby.rooms.is_empty())).is_true()
	_come_back()
	assert_bool(await _until(func() -> bool: return server.lobby.rooms.size() == 1 and not _top().room.is_empty())).is_true()
	assert_str(_top()._sub.text).is_equal("Your connection dropped, so the code is new. Send it to them again.")
	_top()._cancel()
	assert_bool(await _until(func() -> bool: return server.lobby.rooms.is_empty())).is_true()
	# A guest sits down again in the friend's room.
	friend_inbox.clear()
	friend.send({"t": "create", "game": "ludo", "seats": ["you", "friend", "friend", "empty"]})
	assert_bool(await _until(func() -> bool: return _heard("room"))).is_true()
	var code: String = server.lobby.rooms.keys()[0]
	app.push(load("res://shell/screens/waiting_screen.gd").create("join", code, "ludo"))
	assert_bool(await _until(func() -> bool: return _top().get("room") != null and not _top().room.is_empty())).is_true()
	await _drop()
	assert_bool(await _until(func() -> bool: return _room()["players"].size() == 1)).is_true()
	_come_back()
	assert_bool(await _until(func() -> bool: return _room()["players"].size() == 2)).is_true()
	assert_bool(await _until(func() -> bool: return _top()._title.text == "Waiting for the host")).is_true()
	await _close()


# ---------- The lobby ----------

func _say(lobby: OnlineLobby, peer: int, msg: Dictionary, now := 0) -> Array:
	return lobby.handle(peer, msg, now)


func _to(out: Array, peer: int, t: String) -> Dictionary:
	for pair: Array in out:
		if pair[0] == peer and pair[1]["t"] == t:
			return pair[1]
	return {}


func _hello(lobby: OnlineLobby, peer: int, token := "", now := 0) -> Array:
	return lobby.handle(peer, {"t": "hello", "v": OnlineLobby.PROTOCOL, "name": "P%d" % peer, "token": token}, now)


func test_back_before_the_server_saw_the_drop_keeps_the_room_and_the_search() -> void:
	var lobby := OnlineLobby.new(5)
	_hello(lobby, 1)
	var token: String = lobby.players[1]["token"]
	var code: String = _to(_say(lobby, 1, {"t": "create", "game": "morris", "side": "first"}), 1, "room")["code"]
	assert_bool(_to(_hello(lobby, 2, token), 2, "welcome")["resumed"]).is_true()
	lobby.disconnected(1, 0)
	assert_bool(lobby.rooms.has(code)).is_true()
	_hello(lobby, 3)
	assert_str(_to(_say(lobby, 3, {"t": "join", "code": code}), 2, "start")["you"]).is_equal("first")
	_say(lobby, 2, {"t": "leave"})
	_say(lobby, 2, {"t": "search", "game": "morris"})
	assert_bool(_to(_hello(lobby, 4, token), 4, "welcome")["resumed"]).is_true()
	assert_dict(_to(_say(lobby, 3, {"t": "search", "game": "morris"}), 4, "start")).is_not_empty()
	assert_dict(_to(_say(lobby, 9, {"t": "ping"}), 9, "pong")).is_not_empty()


func test_a_missed_result_is_given_once_and_not_kept_for_ever() -> void:
	var lobby := OnlineLobby.new(5)
	for again in 2:
		_hello(lobby, 1)
		_hello(lobby, 2)
		var token: String = lobby.players[1]["token"]
		var code: String = _to(_say(lobby, 1, {"t": "create", "game": "morris"}), 1, "room")["code"]
		_say(lobby, 2, {"t": "join", "code": code})
		lobby.disconnected(1, 100)
		var over := lobby.tick(100 + OnlineLobby.RECONNECT_MS)
		assert_str(_to(over, 2, "end")["reason"]).is_equal("away")
		if again == 0:
			var back := _hello(lobby, 3, token, 200000)
			assert_bool(_to(back, 3, "welcome")["resumed"]).is_true()
			assert_str(_to(back, 3, "end")["reason"]).is_equal("away")
			assert_dict(_to(_hello(lobby, 4, token, 200001), 4, "end")).is_empty()
		else:
			lobby.tick(100 + OnlineLobby.RECONNECT_MS + OnlineLobby.MISSED_MS)
			assert_bool(_to(_hello(lobby, 3, token, 9000000), 3, "welcome")["resumed"]).is_false()


func test_a_race_game_keeps_its_ending_for_you_too() -> void:
	for game: String in RACE:
		for people in [2, 3]:
			var lobby := OnlineLobby.new(7)
			for peer in people:
				_hello(lobby, peer + 1)
			var seats := ["you", "friend", "friend" if people == 3 else "empty", "empty"]
			var code: String = _to(_say(lobby, 1, {"t": "create", "game": game, "seats": seats}), 1, "room")["code"]
			var out: Array = []
			for peer in range(2, people + 1):
				out = _say(lobby, peer, {"t": "join", "code": code})
			var start := _to(out, 2, "start")
			var token: String = lobby.players[2]["token"]
			lobby.disconnected(2, 100)
			lobby.rooms[code]["deadline"] = 1000000
			out = lobby.tick(100 + OnlineLobby.RECONNECT_MS)
			assert_str(_to(out, 1, "end" if people == 2 else "taken_over")["reason"]).override_failure_message(game).is_equal("away")
			var late := _to(_hello(lobby, 9, token, 100000), 9, "end" if people == 2 else "out")
			assert_str(late["reason"]).override_failure_message(game).is_equal("away")
			var play: Node = load("res://shell/screens/%s_play_screen.gd" % game).create_online(JSON.parse_string(JSON.stringify(start)))
			app.push(play)
			await get_tree().process_frame
			play._on_online(JSON.parse_string(JSON.stringify(late)))
			if people == 2:
				assert_bool(await _until(func() -> bool: return _top() != play)).override_failure_message(game).is_true()
				assert_bool(_texts(_top()).has("You lost connection and didn't come back.")).override_failure_message(game + str(_texts(_top()))).is_true()
				_top().set("_moving_on", true)
			else:
				assert_bool(_texts(app).has("You were away")).override_failure_message(game).is_true()
				Modal.close_top(app)
			app.home()
			await get_tree().process_frame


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
