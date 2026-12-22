extends GdUnitTestSuite
## Hnefatafl online (BUILD_PLAN.md G14.5, DISCUSSION.md section 41): the lobby starts
## "hnefatafl7" and "hnefatafl11" rooms with first (the attackers) and second (the king's
## side), matches each board apart, checks every move, plays a move for a side whose time
## ran out (never a third repeat if it can help it), and ends the game with the rules'
## reason. Through the real screens a room plays on the right board, the other player's
## moves and captures are told, the repeat warning holds a move back from the server until
## you say so, and the result says why the game ended.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const GamePage := preload("res://shell/screens/hnefatafl_game_page.gd")
const PORT := 9207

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


## Ana (peer 1) takes `side` in a Hnefatafl room on `game`'s board.
func _start(side := "first", game := "hnefatafl7") -> Array:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var code: String = _to(lobby.handle(1, {"t": "create", "side": side, "game": game}, now), 1, "room")["code"]
	return lobby.handle(2, {"t": "join", "code": code}, now)


## Puts a hand-made position in the one room.
func _position(s: H.State) -> void:
	lobby.rooms.values()[0]["state"] = s


func _c(size: int, name: String) -> int:
	return Grid.cell(size, "abcdefghijk".find(name[0]), int(name.substr(1)) - 1)


func _m(size: int, from: String, to: String) -> int:
	return H.encode(size, _c(size, from), _c(size, to))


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


# ---------- The lobby ----------

func test_rooms_start_on_their_own_board_with_the_attackers_first() -> void:
	for game: String in ["hnefatafl7", "hnefatafl11"]:
		before_test()
		var out := _start("second", game)
		var start := _to(out, 1, "start")
		assert_str(start["game"]).is_equal(game)
		assert_str(start["you"]).is_equal("second")
		assert_str(_to(out, 2, "start")["you"]).is_equal("first")
		var s := H.from_dict(start["state"])
		assert_int(s.size).is_equal(11 if game == "hnefatafl11" else 7)
		assert_int(s.turn).is_equal(H.ATTACKERS)
		assert_int(H.count(s, H.ATTACKER)).is_equal(24 if game == "hnefatafl11" else 8)


func test_quick_match_never_pairs_the_two_boards() -> void:
	_hello(1)
	_hello(2)
	_hello(3)
	lobby.handle(1, {"t": "search", "side": "any", "game": "hnefatafl11"}, now)
	assert_dict(_to(lobby.handle(2, {"t": "search", "side": "any", "game": "hnefatafl7"}, now), 2, "searching")).is_not_empty()
	var out := lobby.handle(3, {"t": "search", "side": "any", "game": "hnefatafl7"}, now)
	assert_str(_to(out, 2, "start")["game"]).is_equal("hnefatafl7")
	assert_str(_to(out, 3, "start")["game"]).is_equal("hnefatafl7")


func test_the_server_checks_every_move_and_takes_what_it_captures() -> void:
	_start()
	var open := _m(7, "d7", "b7")
	assert_dict(_to(lobby.handle(2, {"t": "move", "m": open}, now), 2, "sync")).is_not_empty()  # Out of turn.
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": _m(7, "d7", "d5")}, now), 1, "sync")).is_not_empty()  # Blocked.
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": 99999}, now), 1, "sync")).is_not_empty()
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": "d7"}, now), 1, "sync")).is_not_empty()
	var moved := _to(lobby.handle(1, {"t": "move", "m": open}, now), 2, "moved")
	assert_str(moved["by"]).is_equal("first")
	assert_int(H.from_dict(moved["state"]).turn).is_equal(H.KINGS_SIDE)
	# A sandwich is taken on the server too.
	_position(_place(7, ["x e4", "x c2", "o d4", "o f2", "k b6"]))
	moved = _to(lobby.handle(1, {"t": "move", "m": _m(7, "c2", "c4")}, now), 2, "moved")
	assert_int(H.count(H.from_dict(moved["state"]), H.DEFENDER)).is_equal(1)


func test_time_running_out_plays_a_move_but_not_a_third_repeat() -> void:
	_start()
	var out := lobby.tick(now + OnlineLobby.TURN_MS + 1)
	assert_str(_to(out, 1, "timeout")["side"]).is_equal("first")
	assert_int(H.from_dict(_to(out, 2, "moved")["state"]).moves_played).is_equal(1)
	# The king's side runs out of time where every quiet move but one repeats a third time.
	for seed_value in 6:
		lobby = OnlineLobby.new(seed_value)
		_start()
		var s := H.new_game(7)
		s.turn = H.KINGS_SIDE
		var moves := H.legal_moves(s)
		var keep := -1
		var seen := PackedStringArray()
		for m in moves:
			var a := H.after(s, m)
			if H.count(a, H.ATTACKER) < 8:
				continue  # A capture clears the history: it can't repeat.
			if keep < 0:
				keep = m
				continue
			seen.append(H.key(a))
			seen.append(H.key(a))
		seen.append(H.key(s))
		s.history = seen
		_position(s)
		out = lobby.tick(now + OnlineLobby.TURN_MS + 1)
		assert_str(_to(out, 1, "timeout")["side"]).is_equal("second")
		var played := H.from_dict(_to(out, 1, "moved")["state"])
		assert_str(played.reason).override_failure_message(str(seed_value)).is_not_equal(H.REPEAT)
		assert_dict(_to(out, 1, "end")).is_empty()


func test_the_game_ends_with_the_rules_reason() -> void:
	_start()
	_position(_place(7, ["x d6", "x f3", "o e5", "k b1"], H.KINGS_SIDE))
	var end := _to(lobby.handle(2, {"t": "move", "m": _m(7, "b1", "a1")}, now), 1, "end")
	assert_str(end["winner"]).is_equal("second")
	assert_str(end["reason"]).is_equal(H.ESCAPED)
	before_test()
	_start()
	_position(_place(7, ["x b3", "x e3", "o f6", "k c3"]))
	end = _to(lobby.handle(1, {"t": "move", "m": _m(7, "e3", "d3")}, now), 2, "end")
	assert_str(end["winner"]).is_equal("first")
	assert_str(end["reason"]).is_equal(H.KING_TAKEN)


# ---------- Through the screens ----------

var server: NetServer
var app: Node
var friend: Node
var friend_inbox: Array = []
var _saved_online := {}
var _saved_games := {}


func _up() -> void:
	server = auto_free(NetServer.new())
	server.auto_start = false
	add_child(server)
	server.start(PORT)
	_saved_online = (Store.data["online"] as Dictionary).duplicate(true)
	for id: String in ["hnefatafl7", "hnefatafl11"]:
		_saved_games[id] = (Store.data["games"][id] as Dictionary).duplicate(true)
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
	for id: String in _saved_games:
		Store.data["games"][id] = _saved_games[id]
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


func _moved_count() -> int:
	return friend_inbox.filter(func(m: Dictionary) -> bool: return m["t"] == "moved").size()


func _same(a: H.State, b: H.State) -> bool:
	return JSON.stringify(H.to_dict(a)) == JSON.stringify(H.to_dict(b))


func _server_state() -> H.State:
	return server.lobby.rooms.values()[0]["state"]


## Puts `s` on the server and on this phone, as after a sync.
func _both_at(play: Node, s: H.State) -> void:
	server.lobby.rooms.values()[0]["state"] = s.copy()
	play._on_online({"t": "sync", "state": JSON.parse_string(JSON.stringify(H.to_dict(s))), "turn_ms": 45000})


## Opens a 7 x 7 room from its game page where you play the king's side, with the friend in it.
func _open_room() -> Node:
	var page: Node = GamePage.create("hnefatafl7")
	app.push(page)
	await get_tree().process_frame
	assert_bool(_texts(page).has("Play online")).is_true()
	app.push(load("res://shell/screens/online_screen.gd").create(page.game_id))
	assert_bool(_texts(_top()).has("Hnefatafl 7 × 7 online")).override_failure_message(str(_texts(_top()))).is_true()
	for t in ["Attackers", "King's side", "I attack", "I'm the king"]:
		assert_bool(_texts(_top()).has(t)).override_failure_message(t).is_true()
	assert_bool(await _until(func() -> bool: return Online.status == "online" and friend.status == "online")).is_true()
	_top()._set_room_side("second")
	_top()._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("waiting_screen.gd") and _top()._code_box.visible)).is_true()
	friend.send({"t": "join", "code": _top()._code_label.text})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("hnefatafl_play_screen.gd"))).is_true()
	return _top()


func test_a_room_plays_through_the_screens_with_resign_and_rematch() -> void:
	await _up()
	var play := await _open_room()
	assert_str(play.mode).is_equal("online")
	assert_int(play.me).is_equal(H.KINGS_SIDE)
	assert_int(play.board.size).is_equal(7)
	assert_bool(play.board.interactive).is_false()
	assert_str(play._hint.text).starts_with("Waiting for ")
	assert_bool(_buttons(play).has("Resign")).is_true()
	assert_bool(_buttons(play).has("Undo")).is_false()

	# The friend attacks; the move comes over and it is your turn.
	friend.send({"t": "move", "m": _m(7, "d7", "b7")})
	assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 1 and not play.board.busy and play.board.interactive)).is_true()
	assert_str(play._hint.text).is_equal("Get the king to a corner. Tap a glowing piece, then where it slides.")
	friend_inbox.clear()
	play.board._tap(_c(7, "d5"))
	play.board._tap(_c(7, "e5"))
	assert_bool(await _until(func() -> bool: return _moved_count() == 1)).is_true()
	assert_bool(_same(play.board.state, _server_state())).is_true()
	assert_bool(await _until(func() -> bool: return not play.board.busy)).is_true()
	assert_bool(play.board.interactive).is_false()

	# Resign: the result screen, and the loss goes on the 7 x 7 record.
	var losses := Store.game_stat("hnefatafl7", "losses")
	Online.send({"t": "resign"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("hnefatafl_result_screen.gd"))).is_true()
	assert_bool(_texts(_top()).has("You resigned.")).is_true()
	assert_bool(_texts(_top()).has("HNEFATAFL 7 × 7  ·  ONLINE")).is_true()
	assert_int(Store.game_stat("hnefatafl7", "losses")).is_equal(losses + 1)
	assert_int(Store.game_stat("hnefatafl7", "defend_losses")).is_equal(int(_saved_games["hnefatafl7"]["defend_losses"]))

	# Rematch: both say yes, and the sides swap: this time you attack.
	friend.send({"t": "rematch"})
	_top()._ask_rematch()
	assert_bool(_texts(_top()).any(func(t: String) -> bool: return t.ends_with("You swap sides in the next game."))).is_true()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("hnefatafl_play_screen.gd") and _top() != play)).is_true()
	assert_int(_top().me).is_equal(H.ATTACKERS)
	assert_int(_top().board.state.moves_played).is_equal(0)
	assert_bool(_top().board.interactive).is_true()
	_down()


func test_a_whole_game_plays_to_its_end_over_the_server() -> void:
	await _up()
	var play := await _open_room()
	play.board.reduce_motion = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var room: Dictionary = server.lobby.rooms.values()[0]
	var asked := -1  # The position the friend has already answered.
	var stop := Time.get_ticks_msec() + 90000
	while room["status"] == "playing" and Time.get_ticks_msec() < stop:
		play.board.skip()
		var s: H.State = room["state"]
		if s.turn == H.ATTACKERS and s.outcome == H.ONGOING and asked != s.moves_played:
			asked = s.moves_played
			var theirs := H.legal_moves(s)
			friend.send({"t": "move", "m": theirs[rng.randi_range(0, theirs.size() - 1)]})
		elif play.board.interactive and not play.board.busy and play.board.state.turn == H.KINGS_SIDE and H.result(play.board.state) == H.ONGOING:
			var moves := H.legal_moves(play.board.state)
			play.board.commit(moves[rng.randi_range(0, moves.size() - 1)])
		await get_tree().process_frame
	assert_str(room["status"]).is_equal("finished")
	assert_bool(friend_inbox.any(func(m: Dictionary) -> bool: return m["t"] == "sync")).is_false()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("hnefatafl_result_screen.gd"), 3000)).is_true()
	assert_bool(_same(play.board.state, room["state"])).is_true()
	assert_str(_top().reason).is_equal(room["state"].reason)
	_down()


func test_the_repeat_warning_holds_the_move_back_from_the_server() -> void:
	await _up()
	var play := await _open_room()
	var s := _place(7, ["x b2", "x f6", "o d2", "k d4"], H.KINGS_SIDE)
	var m := _m(7, "d2", "e2")
	var k := H.key(H.after(s, m))
	s.history = PackedStringArray([k, H.key(s), k, H.key(s)])
	_both_at(play, s)
	assert_bool(play.board.interactive).is_true()
	friend_inbox.clear()
	play.board._tap(_c(7, "d2"))
	play.board._tap(_c(7, "e2"))
	await get_tree().process_frame
	assert_bool(_texts(app).has("Repeat the position?")).is_true()
	for i in 20:
		await get_tree().process_frame
	assert_int(_moved_count()).is_equal(0)  # Nothing sent yet.
	(_buttons(app)["Move anyway"] as Button).pressed.emit()
	assert_bool(await _until(func() -> bool: return friend_inbox.any(func(x: Dictionary) -> bool: return x["t"] == "end"))).is_true()
	var end: Dictionary = friend_inbox.filter(func(x: Dictionary) -> bool: return x["t"] == "end")[0]
	assert_str(end["winner"]).is_equal("first")
	assert_str(end["reason"]).is_equal(H.REPEAT)
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("hnefatafl_result_screen.gd"))).is_true()
	assert_bool(_texts(_top()).has("The same position came up a third time, so the king's side loses.")).is_true()
	_down()


func _online_game(you: String, s: H.State, game := "hnefatafl7") -> Node:
	var play: Node = load("res://shell/screens/hnefatafl_play_screen.gd").create_online({
		"game": game, "you": you, "opponent": {"name": "Ben"}, "state": H.to_dict(s), "turn_ms": 45000})
	app.push(play)
	await get_tree().process_frame
	return play


func test_their_capture_and_time_running_out_are_told() -> void:
	await _up()
	var s := _place(7, ["x e4", "x c2", "o d4", "o f2", "k b6"])
	var play := await _online_game("second", s)
	assert_str(play._hint.text).is_equal("Waiting for Ben…")
	var seen: Array = []
	play.board.played.connect(func(kind: String) -> void: seen.append(kind))
	var a := H.after(s, _m(7, "c2", "c4"))
	play._on_online({"t": "moved", "m": a.last_move, "by": "first", "state": H.to_dict(a), "turn_ms": 45000})
	assert_bool(await _until(func() -> bool: return play.board.interactive)).is_true()
	assert_bool(seen.has("capture")).is_true()
	assert_str(play._hint.text).starts_with("Ben took a piece. ")
	assert_str(play._panels[1][2].text).is_equal("2")
	play._on_online({"t": "timeout", "side": "second"})
	assert_str(play._hint.text).is_equal("Time ran out, so a move was played for you. Next time the game is lost.")
	play._on_online({"t": "timeout", "side": "first"})
	assert_str(play._hint.text).is_equal("Ben ran out of time. A move was played for them.")
	play.set("_finished", true)  # Nothing to leave on the server.
	_down()


func test_an_online_win_on_11x11_says_why() -> void:
	await _up()
	var s := _place(11, ["x a2", "x c1", "x b3", "x e4", "x h8", "o f6", "o g5", "k b1"], H.KINGS_SIDE)
	var play := await _online_game("second", s, "hnefatafl11")
	assert_int(play.board.size).is_equal(11)
	var done := H.after(s, _m(11, "b1", "a1"))
	play._on_online({"t": "moved", "m": done.last_move, "by": "second", "state": H.to_dict(done), "turn_ms": 45000})
	play._on_online({"t": "end", "winner": "second", "reason": H.ESCAPED, "state": H.to_dict(done)})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("hnefatafl_result_screen.gd"))).is_true()
	var texts := _texts(_top())
	assert_bool(texts.has("You win!")).is_true()
	assert_bool(texts.has("The king reached a corner and escaped.")).override_failure_message(str(texts)).is_true()
	assert_bool(texts.has("HNEFATAFL 11 × 11  ·  ONLINE")).is_true()
	assert_int(Store.game_stat("hnefatafl11", "wins")).is_equal(int(_saved_games["hnefatafl11"]["wins"]) + 1)
	_top().set("_moving_on", true)  # Nothing to leave on the server.
	_down()
