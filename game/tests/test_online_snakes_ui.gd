extends GdUnitTestSuite
## Snakes and Ladders online through the real screens and the real server (BUILD_PLAN.md
## G8.5): the page's online card, a Paramapadham room you set up, a friend joining by code,
## your roll and the friend's shown here as the server rolled them, chat, the friend
## leaving and the result with the record; a 4-player quick match on the classic board
## started with computers; and joining a friend's room as a guest.

const S := preload("res://games/snakes/snakes_rules.gd")
const Race := preload("res://server/race_lobby.gd")
const GamePage := preload("res://shell/screens/snakes_game_page.gd")
const OnlinePage := preload("res://shell/screens/ludo_online_screen.gd")
const PORT := 9199

var server: NetServer
var app: Node
var friend: Node
var friend_inbox: Array = []
var _saved_online := {}
var _saved_games := {}
var _saved_stats := {}
var _saved_motion: Variant


func before_test() -> void:
	friend_inbox = []  # The suite object lives on between tests.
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


## Puts a position on the server, then has this phone ask for it (a move gets the true
## position back).
func _place(code: String, pos: Array, turn: int) -> void:
	var room := _room(code)
	var s: S.State = room["state"]
	s.turn = turn
	for c in S.COLOURS:
		s.pos[c] = pos[c] if c < pos.size() else 0
	Race._schedule(room, Time.get_ticks_msec())
	Online.send({"t": "move", "m": 0})


func _same_as_server(play: Node, code: String) -> bool:
	var s: S.State = _room(code)["state"]
	return not play.board.busy and play._queue.is_empty() and play.board.state.pos == s.pos and play.board.state.turn == s.turn


func _online_ready() -> bool:
	return await _until(func() -> bool: return Online.status == "online" and friend.status == "online")


func test_a_paramapadham_room_plays_through_the_screens() -> void:
	app.push(GamePage.create())
	await get_tree().process_frame
	var page: Node = _top()
	assert_bool(_texts(page).has("Play online")).is_true()
	app.push(OnlinePage.create("snakes"))
	await get_tree().process_frame
	var online: Node = _top()
	var texts := _texts(online)
	assert_bool(texts.has("Snakes and Ladders online")).is_true()
	assert_bool(texts.has("Paramapadham")).is_true()
	assert_bool(texts.has("Quick")).is_false()
	assert_bool(await _online_ready()).is_true()
	online.seats = ["you", "friend", "empty", "empty"]
	online._set_length("paramapadham")
	online._set_seat("computer", 2)
	assert_bool(online._level_row.visible).is_false()  # No levels in Snakes and Ladders.
	online._set_seat("empty", 2)
	online._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_room_screen.gd") and _top().room.has("code"))).is_true()
	var code: String = _top().room["code"]
	assert_str(_room(code)["game"]).is_equal("snakes")
	assert_str(_room(code)["variant"]).is_equal("paramapadham")
	assert_str(Store.data["online"]["snakes_variant"]).is_equal("paramapadham")

	friend.send({"t": "join", "code": code})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("snakes_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_bool(play.online).is_true()
	assert_str(play.board_id).is_equal(S.PARAMAPADHAM)
	assert_array(play.seats).is_equal(["you", "player", "empty", "empty"])
	assert_str(play.board.names[0]).is_equal("You")

	# Your turn: tap the die; the server rolls and the move plays out here.
	_place(code, [1, 9], 0)
	assert_bool(await _until(func() -> bool: return play.board.state.pos[0] == 1 and play.board.interactive)).is_true()
	play.board._tap(play.board.die_pos(0))
	assert_bool(await _until(func() -> bool: return (_room(code)["state"] as S.State).rolls.size() == 1)).is_true()
	assert_bool(await _until(func() -> bool: return play.board.state.rolls.size() == 1 and _same_as_server(play, code))).is_true()

	# The friend's roll plays out here too.
	_place(code, [1, 9], 1)
	assert_bool(await _until(func() -> bool: return play.board.state.turn == 1 and play.board.state.pos[1] == 9)).is_true()
	assert_str(play._hint.text).contains("Waiting for")
	friend.send({"t": "roll"})
	# Your roll is in the history too, so the friend's is the second.
	assert_bool(await _until(func() -> bool: return (_room(code)["state"] as S.State).rolls.size() == 2 and play.board.state.rolls.size() == 2 and _same_as_server(play, code))).is_true()

	friend.send({"t": "chat", "id": 7})
	assert_bool(await _until(func() -> bool: return _texts(play).has("Good move!"))).is_true()

	# The friend leaves a 2-player game: you win.
	var wins := Store.game_stat("paramapadham", "wins")
	friend.send({"t": "leave"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("snakes_result_screen.gd"), 900)).is_true()
	var result: Node = _top()
	texts = _texts(result)
	assert_bool(texts.has("You win!")).is_true()
	assert_bool(texts.has("PARAMAPADHAM  ·  ONLINE")).is_true()
	assert_bool(texts.any(func(x: String) -> bool: return x.ends_with("left the game."))).is_true()
	assert_bool(result._rematch_button.disabled).is_true()
	assert_int(Store.game_stat("paramapadham", "wins")).is_equal(wins + 1)


func test_a_four_player_quick_match_on_the_classic_board_starts_with_computers() -> void:
	app.push(OnlinePage.create("snakes"))
	await get_tree().process_frame
	var page: Node = _top()
	assert_bool(await _online_ready()).is_true()
	page._set_players(4)
	page._set_length("classic")
	page._find()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_room_screen.gd") and not _top().room.is_empty())).is_true()
	var waiting: Node = _top()
	assert_bool(_texts(waiting).has("Found 1 of 4 players")).is_true()
	friend.send({"t": "search", "game": "snakes", "players": 4, "board": "classic"})
	assert_bool(await _until(func() -> bool: return _texts(waiting).has("Found 2 of 4 players"))).is_true()
	waiting._elapsed = 31.0
	await get_tree().process_frame
	assert_bool(waiting._fill.visible).is_true()
	Online.send({"t": "fill", "with": "computer"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("snakes_play_screen.gd"))).is_true()
	assert_array(_top().seats).is_equal(["you", "player", "computer", "computer"])
	assert_str(_top().board_id).is_equal(S.CLASSIC)


func test_joining_a_friends_snakes_room_by_code() -> void:
	app.push(OnlinePage.create("snakes"))
	await get_tree().process_frame
	var page: Node = _top()
	assert_bool(await _online_ready()).is_true()
	friend.send({"t": "create", "game": "snakes", "board": "classic", "seats": ["you", "friend", "friend", "empty"]})
	assert_bool(await _until(func() -> bool: return not _last("room").is_empty())).is_true()
	var code: String = _last("room")["code"]
	page._code.text = code
	page._join()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_room_screen.gd") and not _top().room.is_empty())).is_true()
	var waiting: Node = _top()
	assert_str(waiting.game()).is_equal("snakes")
	assert_bool(_texts(waiting).has("Waiting for the host")).is_true()
	friend.send({"t": "seat", "colour": 2, "kind": "computer"})
	assert_bool(await _until(func() -> bool: return _texts(waiting).has("Computer"))).is_true()
	friend.send({"t": "begin"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("snakes_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_int(play.me()).is_equal(1)
	assert_array(play.seats).is_equal(["player", "you", "computer", "empty"])
