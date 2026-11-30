extends GdUnitTestSuite
## Dayakattam online through the real screens and the real server (BUILD_PLAN.md G9.5):
## the page's online card, a room you set up, a friend joining by code, the server's throw
## shown here and your token reaching it, the friend's throw shown here, chat, the friend
## leaving and the result with the record; and joining a friend's room as a guest.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const Race := preload("res://server/race_lobby.gd")
const GamePage := preload("res://shell/screens/dayakattam_game_page.gd")
const OnlinePage := preload("res://shell/screens/ludo_online_screen.gd")
const PORT := 9201

var server: NetServer
var app: Node
var friend: Node
var friend_inbox: Array = []
var _saved_online := {}
var _saved_games := {}
var _saved_stats := {}
var _saved_motion: Variant


func before_test() -> void:
	friend_inbox = []
	server = auto_free(NetServer.new())
	server.auto_start = false
	add_child(server)
	server.start(PORT)
	_saved_online = (Store.data["online"] as Dictionary).duplicate(true)
	_saved_games = (Store.data["games"] as Dictionary).duplicate(true)
	_saved_stats = (Store.data["stats"] as Dictionary).duplicate(true)
	_saved_motion = Store.setting("reduce_motion")
	Store.data["settings"]["reduce_motion"] = true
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
	Store.data["settings"]["reduce_motion"] = _saved_motion
	Store.save_data()
	Online.go_offline()
	friend.go_offline()


func _until(cond: Callable, frames := 600) -> bool:
	for i in frames:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func _top() -> Node:
	return app._stack[-1] if not app._stack.is_empty() else null


func _script_of(n: Node) -> String:
	return n.get_script().resource_path if n != null else ""


func _texts(root: Node) -> Array:
	var out: Array = []
	for l in root.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


func _last(t: String) -> Dictionary:
	for i in range(friend_inbox.size() - 1, -1, -1):
		if friend_inbox[i]["t"] == t:
			return friend_inbox[i]
	return {}


func _room(code: String) -> Dictionary:
	return server.lobby.rooms.get(code, {})


func _place(code: String, tokens: Array, turn: int) -> void:
	var room := _room(code)
	var s: D.State = room["state"]
	s.turn = turn
	s.phase = D.ROLL
	for c in D.COLOURS:
		for t in D.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else D.YARD
	Race._schedule(room, Time.get_ticks_msec())
	Online.send({"t": "move", "m": 9})


func _same_as_server(play: Node, code: String) -> bool:
	var s: D.State = _room(code)["state"]
	return not play.board.busy and play._queue.is_empty() and play.board.state.tokens == s.tokens and play.board.state.turn == s.turn and play.board.state.phase == s.phase


func _online_ready() -> bool:
	return await _until(func() -> bool: return Online.status == "online" and friend.status == "online")


func test_a_room_you_set_up_plays_through_the_screens() -> void:
	app.push(GamePage.create())
	await get_tree().process_frame
	assert_bool(_texts(_top()).has("Play online")).is_true()
	app.push(OnlinePage.create("dayakattam"))
	await get_tree().process_frame
	var online: Node = _top()
	var texts := _texts(online)
	assert_bool(texts.has("Dayakattam online")).is_true()
	assert_bool(texts.has("Quick") or texts.has("Paramapadham")).is_false()  # No variant chips.
	assert_bool(await _online_ready()).is_true()
	online.seats = ["you", "friend", "empty", "empty"]
	online._set_seat("computer", 2)
	assert_bool(online._level_row.visible).is_true()  # Dayakattam has levels.
	online._set_seat("empty", 2)
	online._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_room_screen.gd") and _top().room.has("code"))).is_true()
	var code: String = _top().room["code"]
	assert_str(_room(code)["game"]).is_equal("dayakattam")

	friend.send({"t": "join", "code": code})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("dayakattam_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_bool(play.online).is_true()
	assert_array(play.seats).is_equal(["you", "player", "empty", "empty"])

	# Your turn, with two tokens on the board: tap the sticks, then a token.
	_place(code, [[3, 12], [5]], 0)
	assert_bool(await _until(func() -> bool: return play.board.state.tokens[0][1] == 12 and play.board.interactive)).is_true()
	play.board._tap(play.board.die_pos(0))
	assert_bool(await _until(func() -> bool: return play.board.state.rolls.size() == 1 and not play.board.busy)).is_true()
	var s: D.State = play.board.state
	if s.phase == D.MOVE and s.turn == 0:
		var t: int = D.legal_moves(s)[0]
		play.board._tap(play.board.token_pos(0, t, s.tokens[0][t]))
		assert_bool(await _until(func() -> bool: return (_room(code)["state"] as D.State).moves_played == 1)).is_true()
	assert_bool(await _until(func() -> bool: return _same_as_server(play, code))).is_true()

	friend.send({"t": "chat", "id": 6})
	assert_bool(await _until(func() -> bool: return _texts(play).has("Hello!"))).is_true()

	var wins := Store.game_stat("dayakattam", "wins")
	friend.send({"t": "leave"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("dayakattam_result_screen.gd"), 900)).is_true()
	texts = _texts(_top())
	assert_bool(texts.has("You win!")).is_true()
	assert_bool(texts.has("DAYAKATTAM  ·  ONLINE")).is_true()
	assert_int(Store.game_stat("dayakattam", "wins")).is_equal(wins + 1)


func test_joining_a_friends_dayakattam_room_by_code() -> void:
	app.push(OnlinePage.create("dayakattam"))
	await get_tree().process_frame
	var page: Node = _top()
	assert_bool(await _online_ready()).is_true()
	friend.send({"t": "create", "game": "dayakattam", "seats": ["you", "friend", "computer", "empty"]})
	assert_bool(await _until(func() -> bool: return not _last("room").is_empty())).is_true()
	page._code.text = _last("room")["code"]
	page._join()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("dayakattam_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_int(play.me()).is_equal(1)
	assert_int(play.board.bottom_colour).is_equal(1)  # Green, your colour, at the bottom.
	assert_array(play.seats).is_equal(["player", "you", "computer", "empty"])
