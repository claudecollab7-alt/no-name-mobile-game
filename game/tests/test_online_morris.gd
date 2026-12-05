extends GdUnitTestSuite
## Nine Men's Morris online (BUILD_PLAN.md G11.5, DISCUSSION.md section 38): the lobby
## starts Morris rooms with first and second as the sides, checks every move (a mill must
## name the stone it takes), and ends a game with the rules' reason: "pieces", "blocked",
## "repeat" or "quiet". Through the real screens a room plays on the Morris board, and the
## result explains how it ended.

const N := preload("res://games/morris/morris_rules.gd")
const GamePage := preload("res://shell/screens/morris_game_page.gd")
const PORT := 9203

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


## Ana (peer 1) takes `side`.
func _start(side := "first") -> Array:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var code: String = _to(lobby.handle(1, {"t": "create", "side": side, "game": "morris"}, now), 1, "room")["code"]
	return lobby.handle(2, {"t": "join", "code": code}, now)


## A position from the points held by each player, all stones placed.
func _pos(zeros: Array, ones: Array, turn := 0) -> N.State:
	var text := ""
	for p in N.POINTS_COUNT:
		text += "0" if zeros.has(p) else ("1" if ones.has(p) else ".")
	return N.from_dict({"board": text, "in_hand": [0, 0], "turn": turn})


## Puts a hand-made position in the one room.
func _position(s: N.State) -> N.State:
	lobby.rooms.values()[0]["state"] = s
	return s


# ---------- The lobby ----------

func test_a_morris_room_starts_empty_with_nine_each_and_the_chosen_seats() -> void:
	var out := _start("second")
	var start := _to(out, 1, "start")
	assert_str(start["game"]).is_equal("morris")
	assert_str(start["you"]).is_equal("second")
	assert_str(_to(out, 2, "start")["you"]).is_equal("first")
	assert_str(start["state"]["board"]).is_equal(".".repeat(24))
	assert_array(start["state"]["in_hand"]).is_equal([9, 9])


func test_quick_match_pairs_morris_only_with_morris() -> void:
	_hello(1)
	_hello(2)
	_hello(3)
	lobby.handle(1, {"t": "search", "side": "any", "game": "reversi"}, now)
	assert_dict(_to(lobby.handle(2, {"t": "search", "side": "any", "game": "morris"}, now), 2, "searching")).is_not_empty()
	var out := lobby.handle(3, {"t": "search", "side": "any", "game": "morris"}, now)
	assert_str(_to(out, 2, "start")["game"]).is_equal("morris")


func test_the_server_checks_every_move_and_a_mill_must_name_its_take() -> void:
	_start()
	# Placing on a point that's taken, or out of turn, is refused with the position.
	assert_dict(_to(lobby.handle(2, {"t": "move", "m": N.encode(N.NONE, 4)}, now), 2, "sync")).is_not_empty()
	var moved := _to(lobby.handle(1, {"t": "move", "m": N.encode(N.NONE, 4)}, now), 2, "moved")
	assert_str(moved["by"]).is_equal("first")
	assert_dict(_to(lobby.handle(2, {"t": "move", "m": N.encode(N.NONE, 4)}, now), 2, "sync")).is_not_empty()
	# A move that makes a mill without taking a stone is refused; with one, it's played.
	var s := N.new_game()
	for p: int in [0, 9, 1, 10]:
		N.play(s, N.encode(N.NONE, p))
	_position(s)
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": N.encode(N.NONE, 2)}, now), 1, "sync")).is_not_empty()
	var took := _to(lobby.handle(1, {"t": "move", "m": N.encode(N.NONE, 2, 9)}, now), 2, "moved")
	assert_int(int(took["m"])).is_equal(N.encode(N.NONE, 2, 9))
	assert_str(took["state"]["board"]).is_equal("000" + ".".repeat(7) + "1" + ".".repeat(13))


func test_taking_the_third_to_last_stone_ends_with_reason_pieces() -> void:
	_start()
	# Ana flies 14 to 2 for the mill 0-1-2 and takes one of Ben's three.
	_position(_pos([0, 1, 14], [9, 16, 20]))
	var end := _to(lobby.handle(1, {"t": "move", "m": N.encode(14, 2, 9)}, now), 2, "end")
	assert_str(end["winner"]).is_equal("first")
	assert_str(end["reason"]).is_equal("pieces")


func test_leaving_the_opponent_no_move_ends_with_reason_blocked() -> void:
	_start()
	# Ben's four stones at 0, 1, 2 and 3 are walled in once Ana slides 13 to 14.
	_position(_pos([9, 4, 10, 13], [0, 1, 2, 3]))
	var end := _to(lobby.handle(1, {"t": "move", "m": N.encode(13, 14)}, now), 1, "end")
	assert_str(end["winner"]).is_equal("first")
	assert_str(end["reason"]).is_equal("blocked")


func test_a_third_repeat_is_a_draw() -> void:
	_start()
	var s := _pos([0, 4, 22, 13], [9, 16, 20, 7])
	var m := N.encode(13, 14)
	var a := N.after(s, m)
	var seen := a.history
	seen.append(N.key(a))  # The position after Ana's slide has come up twice already.
	s.history = seen
	_position(s)
	var end := _to(lobby.handle(1, {"t": "move", "m": m}, now), 2, "end")
	assert_str(end["winner"]).is_equal("draw")
	assert_str(end["reason"]).is_equal("repeat")


func test_a_time_out_plays_a_legal_move_for_the_player() -> void:
	_start()
	var out := lobby.tick(now + OnlineLobby.TURN_MS + 1)
	var moved := _to(out, 2, "moved")
	assert_str(moved["by"]).is_equal("first")
	assert_int(N.from_of(int(moved["m"]))).is_equal(N.NONE)  # A stone placed.
	assert_int(N.on_board(N.from_dict(moved["state"]), 0)).is_equal(1)


# ---------- Through the screens ----------

var server: NetServer
var app: Node
var friend: Node
var friend_inbox: Array = []
var _saved_online := {}
var _saved_game := {}


func _up() -> void:
	server = auto_free(NetServer.new())
	server.auto_start = false
	add_child(server)
	server.start(PORT)
	_saved_online = (Store.data["online"] as Dictionary).duplicate(true)
	_saved_game = (Store.data["games"]["morris"] as Dictionary).duplicate(true)
	Store.data["online"]["server"] = "127.0.0.1:%d" % PORT
	Online.go_offline()
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)
	friend = auto_free(load("res://shell/online.gd").new())
	friend.use_saved_token = false
	friend.url_override = "ws://127.0.0.1:%d" % PORT
	friend.message.connect(func(msg: Dictionary) -> void: friend_inbox.append(msg))
	add_child(friend)
	friend.go_online()


func _down() -> void:
	Store.data["online"] = _saved_online
	Store.data["games"]["morris"] = _saved_game
	Store.save_data()
	Online.go_offline()
	if friend != null:
		friend.go_offline()


func _until(cond: Callable, frames := 600) -> bool:
	for i in frames:
		if cond.call():
			return true
		await get_tree().process_frame
	return false


func _top() -> Node:
	return app._stack[-1] if not app._stack.is_empty() else null


func _script_of(n: Node) -> String:
	return n.get_script().resource_path if n != null else ""


func _last(t: String) -> Dictionary:
	for i in range(friend_inbox.size() - 1, -1, -1):
		if friend_inbox[i]["t"] == t:
			return friend_inbox[i]
	return {}


func _texts(root: Node) -> Array:
	var out: Array = []
	for l in root.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


func test_a_morris_room_plays_through_the_screens() -> void:
	await _up()
	app.push(GamePage.create("morris"))
	await get_tree().process_frame
	assert_bool(_texts(_top()).has("Play online")).is_true()
	app.push(load("res://shell/screens/online_screen.gd").create("morris"))
	assert_bool(_texts(_top()).has("Nine Men's Morris online")).is_true()
	assert_bool(_texts(_top()).has("I go second")).is_true()
	assert_bool(await _until(func() -> bool: return Online.status == "online" and friend.status == "online")).is_true()
	_top()._set_room_side("second")
	_top()._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("waiting_screen.gd") and _top()._code_box.visible)).is_true()
	var code: String = _top()._code_label.text

	friend.send({"t": "join", "code": code})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("morris_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_str(play.mode).is_equal("online")
	assert_int(play.me).is_equal(1)  # You chose to move second: dark.
	assert_int(play.board.bottom).is_equal(1)
	assert_bool(_texts(play).has("Dark · moves second")).is_true()
	assert_bool(play.board.interactive).is_false()  # Light's turn.

	# The friend places first; the stone comes over here.
	friend.send({"t": "move", "m": N.encode(N.NONE, 4)})
	assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 1 and not play.board.busy)).is_true()
	assert_int(play.board.state.board[4]).is_equal(0)
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).is_equal("Tap an empty point to place a stone.")

	# Then a tap here reaches the friend.
	friend_inbox.clear()
	play.board._tap(10)
	assert_bool(await _until(func() -> bool: return not _last("moved").is_empty())).is_true()
	assert_str(_last("moved")["by"]).is_equal("second")
	assert_int(int(_last("moved")["m"])).is_equal(N.encode(N.NONE, 10))

	# Resign: the result screen, and the loss goes on the record.
	var losses := Store.game_stat("morris", "losses")
	Online.send({"t": "resign"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("morris_result_screen.gd"))).is_true()
	assert_str(_top().reason).is_equal("resign")
	assert_bool(_texts(_top()).has("You resigned.")).is_true()
	assert_int(Store.game_stat("morris", "losses")).is_equal(losses + 1)

	# Rematch: both say yes, and this time you move first.
	friend.send({"t": "rematch"})
	_top()._ask_rematch()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("morris_play_screen.gd") and _top() != play)).is_true()
	assert_int(_top().me).is_equal(0)
	assert_int(_top().board.state.moves_played).is_equal(0)
	assert_bool(_top().board.interactive).is_true()
	_down()


func test_an_online_win_by_blocking_says_why() -> void:
	await _up()
	var start := _pos([9, 4, 10, 13], [0, 1, 2, 3])
	var play: Node = load("res://shell/screens/morris_play_screen.gd").create_online({
		"game": "morris", "you": "first", "opponent": {"name": "Ben"}, "state": N.to_dict(start), "turn_ms": 45000})
	app.push(play)
	await get_tree().process_frame
	assert_bool(play.board.interactive).is_true()
	var m := N.encode(13, 14)
	var done := N.after(start, m)
	play._on_online({"t": "moved", "m": m, "by": "first", "state": N.to_dict(done), "turn_ms": 45000})
	play._on_online({"t": "end", "winner": "first", "reason": "blocked", "state": N.to_dict(done)})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("morris_result_screen.gd"))).is_true()
	var texts := _texts(_top())
	assert_bool(texts.has("You win!")).is_true()
	assert_bool(texts.has("Ben has no move.")).override_failure_message(str(texts)).is_true()
	_top().set("_moving_on", true)  # Nothing to leave on the server.
	_down()
