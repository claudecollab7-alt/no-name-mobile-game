extends GdUnitTestSuite
## Pachisi online through the real screens and the real server (BUILD_PLAN.md G15.5): the
## page's online card, Partners and Alone on the online page with the Partner seat, a room
## you set up with a Partner seat shown, a friend joining by code, your turn with your
## partner's colour, the server's throw shown here, Pass reaching the server, the friend
## leaving and the team result with the record; and joining a friend's Alone room.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Race := preload("res://server/race_lobby.gd")
const GamePage := preload("res://shell/screens/pachisi_game_page.gd")
const OnlinePage := preload("res://shell/screens/ludo_online_screen.gd")
const PORT := 9208

var server: NetServer
var app: Node
var friend: Node
var friend_inbox: Array = []
var _saved_online := {}
var _saved_games := {}
var _saved_stats := {}
var _saved_last := {}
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
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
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
	Store.data["last"] = _saved_last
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


## Pieces on the server (missing ones wait in the Charkoni), whose throw it is, and a throw
## already made if `thrown` > 0; an illegal move then brings the position to this phone.
func _place(code: String, tokens: Array, turn: int, thrown := 0) -> void:
	var room := _room(code)
	var s: P.State = room["state"]
	s.turn = turn
	s.phase = P.ROLL
	for c in P.COLOURS:
		s.started[c] = true
		for t in P.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else P.CHARKONI
	if thrown > 0:
		P.roll(s, thrown)
	Race._schedule(room, Time.get_ticks_msec())
	Online.send({"t": "move", "m": 9})


func _same_as_server(play: Node, code: String) -> bool:
	var s: P.State = _room(code)["state"]
	return not play.board.busy and play._queue.is_empty() and play.board.state.tokens == s.tokens and play.board.state.turn == s.turn and play.board.state.phase == s.phase


func _online_ready() -> bool:
	return await _until(func() -> bool: return Online.status == "online" and friend.status == "online")


func test_a_partners_room_you_set_up_plays_through_the_screens() -> void:
	app.push(GamePage.create())
	await get_tree().process_frame
	assert_bool(_texts(_top()).has("Play online")).is_true()
	Store.data["last"]["pachisi_mode"] = "partners"
	app.push(OnlinePage.create("pachisi"))
	await get_tree().process_frame
	var online: Node = _top()
	var texts := _texts(online)
	assert_bool(texts.has("Pachisi online")).is_true()
	assert_bool(texts.has("Partners") and texts.has("Alone")).is_true()
	assert_str(online.length).is_equal("partners")
	assert_bool(texts.has("Partner")).is_true()  # The empty seat's chip.
	assert_bool(await _online_ready()).is_true()
	online.seats = ["you", "empty", "friend", "empty"]
	online._refresh()
	assert_str(online._problem.text).contains("Each team needs a player")
	assert_bool(online._create_button.disabled).is_true()
	online._set_length("alone")  # Alone, the same seats are fine.
	assert_str(online._problem.text).is_equal("")
	assert_bool(_texts(online).has("Empty")).is_true()
	online._set_length("partners")
	online.seats = ["you", "friend", "empty", "empty"]
	online._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("ludo_room_screen.gd") and _top().room.has("code"))).is_true()
	var code: String = _top().room["code"]
	assert_str(_room(code)["game"]).is_equal("pachisi")
	assert_str(_room(code)["variant"]).is_equal("partners")
	assert_bool(_texts(_top()).has("Same player as Red")).is_true()  # Green, played by you.

	friend.send({"t": "join", "code": code})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("pachisi_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_bool(play.online).is_true()
	assert_bool(play.partners).is_true()
	assert_array(play.seats).is_equal(["you", "player", "empty", "empty"])
	assert_array(play.played).is_equal(["you", "player", "you", "player"])

	# Your partner's colour, Green: your turn with it, and the server throws.
	_place(code, [[5, 30], [40], [12], [50]], 2)
	assert_bool(await _until(func() -> bool: return play.board.state.turn == 2 and play.board.interactive)).is_true()
	assert_str(play._hint.text).contains("Your turn with Green")
	play.board._tap(play.board.pad_rect(2).get_center())
	assert_bool(await _until(func() -> bool: return (_room(code)["state"] as P.State).rolls.size() == 1)).is_true()
	assert_bool(await _until(func() -> bool: return _same_as_server(play, code))).is_true()

	# Thrown a 3 with Red: Pass goes to the server.
	_place(code, [[5, 30], [40], [12], [50]], 0, 3)
	assert_bool(await _until(func() -> bool: return play.board.state.phase == P.MOVE and not play._pass_button.disabled)).is_true()
	play._pass()
	assert_bool(await _until(func() -> bool: return (_room(code)["state"] as P.State).turn != 0)).is_true()
	assert_bool(await _until(func() -> bool: return _same_as_server(play, code))).is_true()
	assert_int(play.board.state.tokens[0][0]).is_equal(5)
	assert_str(play._hint.text).contains("You passed.")

	var wins := Store.game_stat("pachisi", "wins")
	friend.send({"t": "leave"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("pachisi_result_screen.gd"), 900)).is_true()
	texts = _texts(_top())
	assert_bool(texts.has("Your team wins!")).is_true()
	assert_bool(texts.has("PACHISI  ·  PARTNERS  ·  ONLINE")).is_true()
	assert_bool(texts.any(func(t: String) -> bool: return t.ends_with("left the game."))).is_true()
	assert_int(Store.game_stat("pachisi", "wins")).is_equal(wins + 1)


func test_joining_a_friends_alone_room_by_code() -> void:
	app.push(OnlinePage.create("pachisi"))
	await get_tree().process_frame
	var page: Node = _top()
	assert_bool(await _online_ready()).is_true()
	friend.send({"t": "create", "game": "pachisi", "mode": "alone", "seats": ["you", "friend", "computer", "empty"]})
	assert_bool(await _until(func() -> bool: return not _last("room").is_empty())).is_true()
	page._code.text = _last("room")["code"]
	page._join()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("pachisi_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_bool(play.partners).is_false()
	assert_int(play.me()).is_equal(1)
	assert_int(play.board.bottom_colour).is_equal(1)  # Yellow, your colour, at the bottom.
	assert_array(play.seats).is_equal(["player", "you", "computer", "empty"])
	assert_array(play.board.state.seats).is_equal([true, true, true, false])
