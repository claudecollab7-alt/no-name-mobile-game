extends GdUnitTestSuite
## Fanorona online (BUILD_PLAN.md G13.5, DISCUSSION.md section 40): the lobby starts
## "fanorona" rooms with first (light) and second (dark), checks every step, keeps the
## turn with a side while its chain goes on, takes STOP to end it, ends the turn when time
## runs out in a chain, and ends the game with the rules' reason. Through the real screens
## a room plays on the Fanorona board, the other player's steps are played out one by one,
## Done ends your chain, and a lost connection comes back to the right position.

const F := preload("res://games/fanorona/fanorona_rules.gd")
const GamePage := preload("res://shell/screens/fanorona_game_page.gd")
const PORT := 9205

## Dark steps c2 to d2, away from b2, and may go on to d3, taking d4.
const DARK_CHAIN := [
	"........o",
	"...o.....",
	".........",
	".ox......",
	".........",
]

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


## Ana (peer 1) takes `side` in a Fanorona room.
func _start(side := "first") -> Array:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var code: String = _to(lobby.handle(1, {"t": "create", "side": side, "game": "fanorona"}, now), 1, "room")["code"]
	return lobby.handle(2, {"t": "join", "code": code}, now)


## Puts a hand-made position in the one room.
func _position(s: F.State) -> void:
	lobby.rooms.values()[0]["state"] = s


## A position drawn row 5 first, "o" light, "x" dark.
func _pos(rows: Array, turn := 0) -> F.State:
	var s := F.new_game()
	for i in 5:
		var line: String = rows[i]
		for c in 9:
			s.board[F.point(c, 4 - i)] = {"o": 0, "x": 1}.get(line[c], -1)
	s.turn = turn
	s.moves_played = 20
	s.history = PackedStringArray([F.key(s)])
	return s


func _p(name: String) -> int:
	return F.point("abcdefghi".find(name[0]), int(name[1]) - 1)


func _m(from: String, to: String, kind: int) -> int:
	for d in 8:
		if F.step(_p(from), d) == _p(to):
			return F.encode(_p(from), d, kind)
	return -1


# ---------- The lobby ----------

func test_a_fanorona_room_starts_full_with_the_chosen_seats() -> void:
	var out := _start("second")
	var start := _to(out, 1, "start")
	assert_str(start["game"]).is_equal("fanorona")
	assert_str(start["you"]).is_equal("second")
	assert_str(_to(out, 2, "start")["you"]).is_equal("first")
	var s := F.from_dict(start["state"])
	assert_int(F.count(s, 0)).is_equal(22)
	assert_int(F.count(s, 1)).is_equal(22)
	assert_int(s.turn).is_equal(0)


func test_quick_match_pairs_fanorona_only_with_fanorona() -> void:
	_hello(1)
	_hello(2)
	_hello(3)
	lobby.handle(1, {"t": "search", "side": "any", "game": "morris"}, now)
	assert_dict(_to(lobby.handle(2, {"t": "search", "side": "any", "game": "fanorona"}, now), 2, "searching")).is_not_empty()
	var out := lobby.handle(3, {"t": "search", "side": "any", "game": "fanorona"}, now)
	assert_str(_to(out, 2, "start")["game"]).is_equal("fanorona")
	assert_str(_to(out, 3, "start")["game"]).is_equal("fanorona")


func test_the_server_checks_every_step_and_a_capture_is_compulsory() -> void:
	_start()
	var open := _m("d3", "e3", F.APPROACH)
	# Out of turn, STOP with no chain, or off the board: refused with the position.
	assert_dict(_to(lobby.handle(2, {"t": "move", "m": open}, now), 2, "sync")).is_not_empty()
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": F.STOP}, now), 1, "sync")).is_not_empty()
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": 99999}, now), 1, "sync")).is_not_empty()
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": -1}, now), 1, "sync")).is_not_empty()
	# The same step without its capture is refused too.
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": _m("d3", "e3", F.PLAIN)}, now), 1, "sync")).is_not_empty()
	var moved := _to(lobby.handle(1, {"t": "move", "m": open}, now), 2, "moved")
	assert_str(moved["by"]).is_equal("first")
	assert_int(F.count(F.from_dict(moved["state"]), 1)).is_equal(21)


func test_a_chain_keeps_the_turn_until_stop_or_its_end() -> void:
	_start()
	_position(_pos(DARK_CHAIN, 1))
	var first := _to(lobby.handle(2, {"t": "move", "m": _m("c2", "d2", F.WITHDRAWAL)}, now), 1, "moved")
	var s := F.from_dict(first["state"])
	assert_int(s.turn).is_equal(1)
	assert_int(s.chain).is_equal(_p("d2"))
	assert_int(int(first["turn_ms"])).is_equal(OnlineLobby.TURN_MS)  # A fresh 45 seconds.
	# Light can't move yet; dark stops, and then it is light's turn.
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": _m("i5", "h5", F.PLAIN)}, now), 1, "sync")).is_not_empty()
	var stopped := _to(lobby.handle(2, {"t": "move", "m": F.STOP}, now), 1, "moved")
	assert_int(int(stopped["m"])).is_equal(F.STOP)
	assert_int(F.from_dict(stopped["state"]).turn).is_equal(0)
	# Going on instead takes the second stone, and with nothing more to take the turn passes.
	_position(_pos(DARK_CHAIN, 1))
	lobby.handle(2, {"t": "move", "m": _m("c2", "d2", F.WITHDRAWAL)}, now)
	s = F.from_dict(_to(lobby.handle(2, {"t": "move", "m": _m("d2", "d3", F.APPROACH)}, now), 1, "moved")["state"])
	assert_int(F.count(s, 0)).is_equal(1)
	assert_int(s.turn).is_equal(0)


func test_time_running_out_plays_a_step_or_ends_a_chain() -> void:
	_start()
	var out := lobby.tick(now + OnlineLobby.TURN_MS + 1)
	assert_bool(_to(out, 1, "timeout").has("chain")).is_false()
	assert_int(F.from_dict(_to(out, 2, "moved")["state"]).moves_played).is_equal(1)
	_position(_pos(DARK_CHAIN, 1))
	lobby.handle(2, {"t": "move", "m": _m("c2", "d2", F.WITHDRAWAL)}, now)
	out = lobby.tick(now + OnlineLobby.TURN_MS + 1)
	assert_bool(_to(out, 1, "timeout")["chain"]).is_true()
	assert_str(_to(out, 1, "timeout")["side"]).is_equal("second")
	assert_int(int(_to(out, 1, "moved")["m"])).is_equal(F.STOP)
	assert_int(F.from_dict(_to(out, 1, "moved")["state"]).turn).is_equal(0)


func test_the_game_ends_with_the_rules_reason() -> void:
	_start()
	_position(_pos([".........", ".........", ".........", "..o.x....", "........."]))
	var end := _to(lobby.handle(1, {"t": "move", "m": _m("c2", "d2", F.APPROACH)}, now), 2, "end")
	assert_str(end["winner"]).is_equal("first")
	assert_str(end["reason"]).is_equal(F.PIECES_LEFT)
	before_test()
	_start()
	var s := _pos(["x........", ".........", ".........", ".........", "........o"])
	s.quiet = F.QUIET_LIMIT - 1
	_position(s)
	end = _to(lobby.handle(1, {"t": "move", "m": _m("i1", "h1", F.PLAIN)}, now), 2, "end")
	assert_str(end["winner"]).is_equal("draw")
	assert_str(end["reason"]).is_equal(F.QUIET)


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
	_saved_game = (Store.data["games"]["fanorona"] as Dictionary).duplicate(true)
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
	Store.data["games"]["fanorona"] = _saved_game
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


## Puts `s` on the server and on this phone, as after a sync.
func _both_at(play: Node, s: F.State) -> void:
	server.lobby.rooms.values()[0]["state"] = s.copy()
	play._on_online({"t": "sync", "state": JSON.parse_string(JSON.stringify(F.to_dict(s))), "turn_ms": 45000})


func _same(a: F.State, b: F.State) -> bool:
	return JSON.stringify(F.to_dict(a)) == JSON.stringify(F.to_dict(b))


func _server_state() -> F.State:
	return server.lobby.rooms.values()[0]["state"]


## Opens a room where you move second, with the friend in it.
func _open_room() -> Node:
	app.push(load("res://shell/screens/online_screen.gd").create("fanorona"))
	assert_bool(_texts(_top()).has("Fanorona online")).is_true()
	assert_bool(_texts(_top()).has("I go second")).is_true()
	assert_bool(await _until(func() -> bool: return Online.status == "online" and friend.status == "online")).is_true()
	_top()._set_room_side("second")
	_top()._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("waiting_screen.gd") and _top()._code_box.visible)).is_true()
	friend.send({"t": "join", "code": _top()._code_label.text})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("fanorona_play_screen.gd"))).is_true()
	return _top()


func test_a_fanorona_room_plays_through_the_screens() -> void:
	await _up()
	app.push(GamePage.create("fanorona"))
	await get_tree().process_frame
	assert_bool(_texts(_top()).has("Play online")).is_true()
	var play := await _open_room()
	assert_str(play.mode).is_equal("online")
	assert_int(play.me).is_equal(1)  # You chose to move second: dark, on the left.
	assert_int(play.board.bottom).is_equal(1)
	assert_bool(_texts(play).has("Dark · moves second")).is_true()
	assert_bool(play.board.interactive).is_false()
	assert_str(play._hint.text).starts_with("Waiting for ")

	# The friend opens; the step comes over and plays out here.
	friend.send({"t": "move", "m": _m("d3", "e3", F.APPROACH)})
	if _server_state().turn == 0:
		friend.send({"t": "move", "m": F.STOP})
	assert_bool(await _until(func() -> bool: return F.count(play.board.state, 1) == 21 and not play.board.busy)).is_true()
	assert_str(play._panels[1][2].text).is_equal("21")

	# A chain of yours: the turn stays with you, and Done ends it.
	_both_at(play, _pos(DARK_CHAIN, 1))
	assert_bool(play.board.interactive).is_true()
	friend_inbox.clear()
	play.board._tap(_p("c2"))
	play.board._tap(_p("d2"))
	assert_bool(await _until(func() -> bool: return not play._done.disabled)).is_true()
	assert_int(play.board.state.turn).is_equal(1)
	assert_str(play._hint.text).is_equal("Capture again, or tap Done to end your turn.")
	(play._done as Button).pressed.emit()
	assert_bool(play._done.disabled).is_true()
	assert_bool(await _until(func() -> bool: return friend_inbox.filter(func(m: Dictionary) -> bool: return m["t"] == "moved").size() == 2)).is_true()
	assert_int(int(_last("moved")["m"])).is_equal(F.STOP)
	assert_bool(await _until(func() -> bool: return play._unconfirmed == 0 and play._incoming.is_empty() and not play.board.busy)).is_true()
	assert_bool(_same(play.board.state, _server_state())).is_true()
	assert_int(play.board.state.turn).is_equal(0)
	assert_bool(play.board.interactive).is_false()

	# Both steps of a chain tapped quickly: nothing is lost or taken back.
	_both_at(play, _pos(DARK_CHAIN, 1))
	for to: String in ["c2", "d2"]:
		play.board._tap(_p(to))
	play.board.skip()
	play.board._tap(_p("d3"))
	play.board.skip()
	assert_int(play._unconfirmed).is_equal(2)
	assert_bool(await _until(func() -> bool: return play._unconfirmed == 0 and play._incoming.is_empty())).is_true()
	assert_int(F.count(play.board.state, 0)).is_equal(1)
	assert_bool(_same(play.board.state, _server_state())).is_true()

	# Resign: the result screen, and the loss goes on the record.
	var losses := Store.game_stat("fanorona", "losses")
	Online.send({"t": "resign"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("fanorona_result_screen.gd"))).is_true()
	assert_bool(_texts(_top()).has("You resigned.")).is_true()
	assert_int(Store.game_stat("fanorona", "losses")).is_equal(losses + 1)

	# Rematch: both say yes, and this time you move first.
	friend.send({"t": "rematch"})
	_top()._ask_rematch()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("fanorona_play_screen.gd") and _top() != play)).is_true()
	assert_int(_top().me).is_equal(0)
	assert_int(_top().board.state.moves_played).is_equal(0)
	assert_bool(_top().board.interactive).is_true()
	_down()


func test_coming_back_after_a_lost_connection_shows_what_was_missed() -> void:
	await _up()
	var play := await _open_room()
	Online._ws.close()
	assert_bool(await _until(func() -> bool: return friend_inbox.any(func(m: Dictionary) -> bool: return m["t"] == "opponent_away"))).is_true()
	# The friend moves while you are away.
	var open := _m("d3", "e3", F.APPROACH)
	friend.send({"t": "move", "m": open})
	assert_bool(await _until(func() -> bool: return _server_state().moves_played == 1)).is_true()
	if _server_state().turn == 0:
		friend.send({"t": "move", "m": F.STOP})
		assert_bool(await _until(func() -> bool: return _server_state().turn == 1)).is_true()
	assert_int(play.board.state.moves_played).is_equal(0)
	var stop := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < stop and play.board.state.moves_played == 0:
		await get_tree().process_frame
	assert_bool(_same(play.board.state, _server_state())).is_true()
	assert_bool(play.board.interactive).is_true()
	assert_object(_top()).is_same(play)
	_down()


func test_a_whole_game_plays_to_its_end_over_the_server() -> void:
	await _up()
	var play := await _open_room()
	play.board.reduce_motion = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var room: Dictionary = server.lobby.rooms.values()[0]
	var chains := [0, 0]
	var asked := -1  # The position the friend has already answered.
	var stop := Time.get_ticks_msec() + 120000
	while room["status"] == "playing" and Time.get_ticks_msec() < stop:
		play.board.skip()
		var s: F.State = room["state"]
		if s.turn == 0 and s.outcome == F.ONGOING and asked != s.moves_played:
			asked = s.moves_played
			chains[0] += 1 if s.chain >= 0 else 0
			friend.send({"t": "move", "m": Array(F.legal_moves(s))[rng.randi_range(0, F.legal_moves(s).size() - 1)]})
		elif play.board.interactive and not play.board.busy and play.board.state.turn == 1 and F.result(play.board.state) == F.ONGOING:
			chains[1] += 1 if play.board.state.chain >= 0 else 0
			var moves := F.legal_moves(play.board.state)
			play.board._complete(moves[rng.randi_range(0, moves.size() - 1)], false)
		await get_tree().process_frame
	assert_str(room["status"]).is_equal("finished")
	assert_bool(chains[0] > 0 and chains[1] > 0).override_failure_message(str(chains)).is_true()
	assert_bool(friend_inbox.any(func(m: Dictionary) -> bool: return m["t"] == "sync")).is_false()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("fanorona_result_screen.gd"), 3000)).is_true()
	assert_bool(_same(play.board.state, room["state"])).is_true()
	assert_str(_top().reason).is_equal(room["state"].reason)
	_down()


func _online_game(you: String, s: F.State) -> Node:
	var play: Node = load("res://shell/screens/fanorona_play_screen.gd").create_online({
		"game": "fanorona", "you": you, "opponent": {"name": "Ben"}, "state": F.to_dict(s), "turn_ms": 45000})
	app.push(play)
	await get_tree().process_frame
	return play


func test_their_chain_is_played_out_step_by_step_and_told() -> void:
	await _up()
	var s := _pos(DARK_CHAIN, 1)
	var play := await _online_game("first", s)
	var seen: Array = []
	play.board.played.connect(func(k: String) -> void: seen.append(k))
	var one := F.after(s, _m("c2", "d2", F.WITHDRAWAL))
	play._on_online({"t": "moved", "m": one.last_move, "by": "second", "state": F.to_dict(one), "turn_ms": 45000})
	assert_bool(await _until(func() -> bool: return play.board.state.chain >= 0 and not play.board.busy and play._incoming.is_empty())).is_true()
	assert_str(play._hint.text).is_equal("Ben is capturing…")
	assert_bool(play.board.interactive).is_false()
	assert_bool(play._done.disabled).is_true()  # Their chain, not yours.
	var two := F.after(one, _m("d2", "d3", F.APPROACH))
	play._on_online({"t": "moved", "m": two.last_move, "by": "second", "state": F.to_dict(two), "turn_ms": 45000})
	assert_bool(await _until(func() -> bool: return play.board.interactive)).is_true()
	assert_int(seen.count("capture")).is_equal(2)
	assert_str(play._hint.text).starts_with("Ben took 2 stones. ")
	assert_str(play._panels[0][2].text).is_equal("1")
	play.set("_finished", true)  # Nothing to leave on the server.
	_down()


func test_the_choice_of_row_survives_news_and_time_running_out_is_told() -> void:
	await _up()
	var play := await _online_game("first", F.new_game())
	play.board._tap(_p("d3"))
	play.board._tap(_p("e3"))
	play._on_changed()  # As when a notice goes away.
	assert_str(play._hint.text).is_equal("This step can take either row. Tap a stone in the row you want.")
	assert_int(play._unconfirmed).is_equal(0)  # Not sent until the row is chosen.
	# Time runs out: the server moved another stone, and the held one goes back.
	var m := _m("d2", "e3", F.APPROACH)
	var s := F.after(F.new_game(), m)
	assert_bool(F.is_legal(F.new_game(), m)).is_true()
	play._on_online({"t": "timeout", "side": "first"})
	assert_str(play._hint.text).starts_with("Time ran out, so a stone was moved for you.")
	play._on_online({"t": "moved", "m": m, "by": "first", "state": F.to_dict(s), "turn_ms": 45000})
	assert_bool(await _until(func() -> bool: return play._incoming.is_empty() and not play.board.busy)).is_true()
	assert_int(play.board.pending).is_equal(-1)
	assert_bool(_same(play.board.state, s)).is_true()
	play._on_online({"t": "timeout", "side": "first", "chain": true})
	assert_str(play._hint.text).starts_with("Time ran out, so your turn was ended.")
	play.set("_finished", true)
	_down()


func test_an_online_win_says_why() -> void:
	await _up()
	var s := _pos([".........", ".........", ".........", "..o.x....", "........."])
	var play := await _online_game("first", s)
	var done := F.after(s, _m("c2", "d2", F.APPROACH))
	play._on_online({"t": "moved", "m": done.last_move, "by": "first", "state": F.to_dict(done), "turn_ms": 45000})
	play._on_online({"t": "end", "winner": "first", "reason": F.PIECES_LEFT, "state": F.to_dict(done)})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("fanorona_result_screen.gd"))).is_true()
	var texts := _texts(_top())
	assert_bool(texts.has("You win!")).is_true()
	assert_bool(texts.has("Ben has no stones left.")).override_failure_message(str(texts)).is_true()
	assert_bool(texts.has("FANORONA  ·  ONLINE")).is_true()
	_top().set("_moving_on", true)  # Nothing to leave on the server.
	_down()
