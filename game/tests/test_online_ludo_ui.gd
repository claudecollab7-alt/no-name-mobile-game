extends GdUnitTestSuite
## Ludo online through the real screens and the real server (BUILD_PLAN.md G7.6): the
## page's online card, a room whose seats you set, a friend joining by code, the server's
## dice shown here, your moves reaching it, the friend's moves shown here, chat, a computer
## taking over when the friend leaves, the result and record, rematch; quick match for 4
## started with computers; and joining a friend's room as a guest.

const L := preload("res://games/ludo/ludo_rules.gd")
const Ludo := preload("res://server/ludo_lobby.gd")
const GamePage := preload("res://shell/screens/ludo_game_page.gd")
const OnlinePage := preload("res://shell/screens/ludo_online_screen.gd")
const PORT := 9198

var server: NetServer
var app: Node
var friend: Node
var friend_inbox: Array = []
var _saved_online := {}
var _saved_game := {}
var _saved_stats := {}
var _saved_motion: Variant


func before_test() -> void:
	friend_inbox = []  # The suite object lives on between tests.
	server = auto_free(NetServer.new())
	server.auto_start = false
	add_child(server)
	server.start(PORT)
	_saved_online = (Store.data["online"] as Dictionary).duplicate(true)
	_saved_game = (Store.data["games"]["ludo"] as Dictionary).duplicate(true)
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
	Store.data["games"]["ludo"] = _saved_game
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


## Puts a position on the server, then has this phone ask for it (a move out of turn
## gets the true position back).
func _place(code: String, tokens: Array, turn: int, phase := L.ROLL, dice := 0) -> void:
	var room := _room(code)
	var old: L.State = room["state"]
	var s := L.new_game(old.seats, old.tokens_each, turn)
	for c in L.COLOURS:
		for t in s.tokens_each:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else L.YARD
	s.phase = phase
	s.dice = dice
	room["state"] = s
	Ludo._schedule(room, Time.get_ticks_msec())
	Online.send({"t": "move", "m": 9})


func _same_as_server(play: Node, code: String) -> bool:
	var s: L.State = _room(code)["state"]
	return not play.board.busy and play._queue.is_empty() and play.board.state.tokens == s.tokens \
		and play.board.state.turn == s.turn and play.board.state.phase == s.phase


func _online_ready() -> bool:
	return await _until(func() -> bool: return Online.status == "online" and friend.status == "online")


func test_a_room_you_set_up_plays_through_the_screens() -> void:
	app.push(GamePage.create())
	await get_tree().process_frame
	assert_bool(_texts(_top()).has("Play online")).is_true()
	app.push(OnlinePage.create())
	await get_tree().process_frame
	var page: Node = _top()
	assert_bool(_texts(page).has("Ludo online")).is_true()
	assert_bool(_texts(page).has("Invite friends")).is_true()
	assert_bool(await _online_ready()).is_true()
	page.seats = ["you", "friend", "computer", "empty"]
	page._set_length("quick")
	assert_bool(page._create_button.disabled).is_false()
	page._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_room_screen.gd") and _top().room.has("code"))).is_true()
	var waiting: Node = _top()
	var code: String = waiting.room["code"]
	assert_bool(waiting._code_box.visible).is_true()
	assert_bool(_texts(waiting).has("Waiting for your friends")).is_true()
	assert_bool(_texts(waiting).has("Waiting for a friend…")).is_true()
	assert_str(Store.data["online"]["ludo_seats"]).is_equal("you,friend,computer,empty")

	# The friend joins the last open seat: the game starts on both phones.
	friend.send({"t": "join", "code": code})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_bool(play.online).is_true()
	assert_int(play.me()).is_equal(0)
	assert_int(play.board.bottom_colour).is_equal(0)
	assert_array(play.seats).is_equal(["you", "player", "computer", "empty"])
	assert_str(play.board.names[0]).is_equal("You")
	assert_str(play.board.names[2]).is_equal("Computer")
	assert_int(play.board.state.tokens_each).is_equal(2)

	# Your turn: tap the die, the server rolls, then your token's move reaches it.
	_place(code, [[10, 20], [5]], 0)
	assert_bool(await _until(func() -> bool: return play.board.state.turn == 0 and play.board.state.tokens[0][0] == 10 and play.board.interactive)).is_true()
	play.board._tap(play.board.die_pos(0))
	assert_bool(await _until(func() -> bool: return play.board.state.phase == L.MOVE and not play.board.busy and play.board.interactive)).is_true()
	assert_int(play.board.state.rolls.size()).is_equal(1)  # The server's roll, shown here.
	var value: int = play.board.state.dice
	play.board._tap(play.board.token_pos(0, 1, 20))
	assert_bool(await _until(func() -> bool: return (_room(code)["state"] as L.State).tokens[0][1] == 20 + value)).is_true()
	assert_bool(await _until(func() -> bool: return _same_as_server(play, code))).is_true()

	# The friend's roll and move play out here.
	_place(code, [[10, 20], [5, 30]], 1)
	assert_bool(await _until(func() -> bool: return play.board.state.turn == 1 and play.board.state.tokens[1][1] == 30)).is_true()
	assert_str(play._hint.text).contains("Waiting for")
	friend.send({"t": "roll"})
	assert_bool(await _until(func() -> bool: return (_room(code)["state"] as L.State).phase == L.MOVE)).is_true()
	friend.send({"t": "move", "m": 1})
	assert_bool(await _until(func() -> bool: return (_room(code)["state"] as L.State).moves_played == 1)).is_true()
	assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 1 and _same_as_server(play, code))).is_true()

	# Chat shows by the friend's pad.
	friend.send({"t": "chat", "id": 6})
	assert_bool(await _until(func() -> bool: return _texts(play).has("Hello!"))).is_true()

	# The friend leaves: a computer plays Green now.
	friend.send({"t": "leave"})
	assert_bool(await _until(func() -> bool: return play.seats[1] == "computer")).is_true()
	assert_str(play.board.names[1]).is_equal("Computer")
	assert_str(play._hint.text).contains("left. A computer plays Green now.")

	# You bring your last token home: the computers' race is played out and you win.
	var wins := Store.stat("online_wins")
	_place(code, [[55, 56], [5], [9]], 0, L.MOVE, 1)
	assert_bool(await _until(func() -> bool: return play.board.state.phase == L.MOVE and play.board.state.tokens[0][0] == 55)).is_true()
	play.board._tap(play.board.token_pos(0, 0, 55))
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_result_screen.gd"), 900)).is_true()
	var result: Node = _top()
	assert_bool(_texts(result).has("You win!")).is_true()
	assert_bool(_texts(result).has("LUDO  ·  QUICK  ·  ONLINE")).is_true()
	assert_int(Store.stat("online_wins")).is_equal(wins + 1)

	# Rematch: you're the only person left, so it starts at once, with Green a computer.
	result._ask_rematch()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_play_screen.gd") and _top() != play)).is_true()
	assert_array(_top().seats).is_equal(["you", "computer", "computer", "empty"])


func test_a_four_player_quick_match_can_start_with_computers() -> void:
	app.push(OnlinePage.create())
	await get_tree().process_frame
	var page: Node = _top()
	assert_bool(await _online_ready()).is_true()
	page._set_players(4)
	page._set_length("classic")
	page._find()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_room_screen.gd") and not _top().room.is_empty())).is_true()
	var waiting: Node = _top()
	assert_bool(_texts(waiting).has("Found 1 of 4 players")).is_true()
	assert_bool(waiting._code_box.visible).is_false()
	friend.send({"t": "search", "game": "ludo", "players": 4, "length": "classic"})
	assert_bool(await _until(func() -> bool: return _texts(waiting).has("Found 2 of 4 players"))).is_true()
	waiting._elapsed = 31.0
	await get_tree().process_frame
	assert_bool(waiting._fill.visible).is_true()
	assert_bool(waiting._offer.visible).is_false()
	Online.send({"t": "fill", "with": "computer"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_play_screen.gd"))).is_true()
	assert_array(_top().seats).is_equal(["you", "player", "computer", "computer"])
	assert_int(_top().board.state.tokens_each).is_equal(4)


func test_joining_a_friends_room_by_code_waits_for_the_host() -> void:
	app.push(OnlinePage.create())
	await get_tree().process_frame
	var page: Node = _top()
	assert_bool(await _online_ready()).is_true()
	friend.send({"t": "create", "game": "ludo", "seats": ["you", "friend", "friend", "empty"], "length": "classic"})
	assert_bool(await _until(func() -> bool: return not _last("room").is_empty())).is_true()
	var code: String = _last("room")["code"]
	page._code.text = code
	page._join()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_room_screen.gd") and not _top().room.is_empty())).is_true()
	var waiting: Node = _top()
	if not _script_of(waiting).ends_with("ludo_room_screen.gd"):
		return  # Already reported above.
	assert_bool(waiting.is_host()).is_false()
	assert_int(int(waiting.room["you"])).is_equal(1)
	assert_bool(_texts(waiting).has("Waiting for the host")).is_true()
	assert_bool(waiting._start.visible).is_false()
	# The host makes the open seat a computer, then starts.
	friend.send({"t": "seat", "colour": 2, "kind": "computer"})
	assert_bool(await _until(func() -> bool: return _texts(waiting).has("Computer"))).is_true()
	friend.send({"t": "begin"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_int(play.me()).is_equal(1)
	assert_int(play.board.bottom_colour).is_equal(1)  # Green, your colour, at the bottom left.
	assert_array(play.seats).is_equal(["player", "you", "computer", "empty"])
