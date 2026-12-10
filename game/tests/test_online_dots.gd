extends GdUnitTestSuite
## Dots and Boxes online (BUILD_PLAN.md G12.5, DISCUSSION.md section 39): the lobby starts
## "dots3" and "dots5" rooms on their own board size with first and second as the sides,
## never matches one size with the other, checks every line, keeps the turn with whoever
## closes a box, and ends when the last line is drawn with reason "boxes". Through the real
## screens a room plays on the Dots board, the other player's lines (several in a row
## after a box) are drawn here, and the result says how many boxes each side took.

const D := preload("res://games/dots/dots_rules.gd")
const GamePage := preload("res://shell/screens/dots_game_page.gd")
const PORT := 9204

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


## Ana (peer 1) takes `side` in a room of `game`.
func _start(side := "first", game := "dots3") -> Array:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var code: String = _to(lobby.handle(1, {"t": "create", "side": side, "game": game}, now), 1, "room")["code"]
	return lobby.handle(2, {"t": "join", "code": code}, now)


## Puts a hand-made position in the one room.
func _position(s: D.State) -> D.State:
	lobby.rooms.values()[0]["state"] = s
	return s


## A 3 x 3 game with every line drawn but `open`, red to move, the score as given.
func _nearly_done(open: Array, score: Array, turn := 0) -> D.State:
	var s := D.new_game(3)
	for l in D.line_count(3):
		if not open.has(l):
			s.lines[l] = 0
	for b in D.box_count(3):
		var closed := true
		for l in D.box_lines(3, b):
			closed = closed and not open.has(l)
		if closed:
			s.boxes[b] = 0 if b < score[0] else 1
	s.score = PackedInt32Array(score)
	s.turn = turn
	s.moves_played = D.line_count(3) - open.size()
	return s


# ---------- The lobby ----------

func test_each_size_starts_its_own_empty_board_with_the_chosen_seats() -> void:
	var out := _start("second", "dots5")
	var start := _to(out, 1, "start")
	assert_str(start["game"]).is_equal("dots5")
	assert_str(start["you"]).is_equal("second")
	assert_str(_to(out, 2, "start")["you"]).is_equal("first")
	var s := D.from_dict(start["state"])
	assert_int(s.size).is_equal(5)
	assert_int(D.legal_moves(s).size()).is_equal(60)
	before_test()
	assert_int(D.from_dict(_to(_start("first", "dots3"), 1, "start")["state"]).size).is_equal(3)


func test_quick_match_never_pairs_three_by_three_with_five_by_five() -> void:
	_hello(1)
	_hello(2)
	_hello(3)
	lobby.handle(1, {"t": "search", "side": "any", "game": "dots5"}, now)
	assert_dict(_to(lobby.handle(2, {"t": "search", "side": "any", "game": "dots3"}, now), 2, "searching")).is_not_empty()
	var out := lobby.handle(3, {"t": "search", "side": "any", "game": "dots5"}, now)
	assert_str(_to(out, 3, "start")["game"]).is_equal("dots5")
	assert_str(_to(out, 1, "start")["game"]).is_equal("dots5")


func test_the_server_checks_every_line_and_a_box_keeps_the_turn() -> void:
	_start()
	# Out of turn, or a line already drawn, is refused with the position.
	assert_dict(_to(lobby.handle(2, {"t": "move", "m": 0}, now), 2, "sync")).is_not_empty()
	var moved := _to(lobby.handle(1, {"t": "move", "m": 0}, now), 2, "moved")
	assert_str(moved["by"]).is_equal("first")
	assert_dict(_to(lobby.handle(2, {"t": "move", "m": 0}, now), 2, "sync")).is_not_empty()
	assert_dict(_to(lobby.handle(2, {"t": "move", "m": 99}, now), 2, "sync")).is_not_empty()
	# Box 4 has three sides; Ben closes it and moves again.
	var s := D.new_game(3)
	var four := D.box_lines(3, 4)
	for i in 3:
		s.lines[four[i]] = 0
	s.turn = 1
	s.moves_played = 3
	_position(s)
	var took := _to(lobby.handle(2, {"t": "move", "m": four[3]}, now), 1, "moved")
	assert_str(took["by"]).is_equal("second")
	var after := D.from_dict(took["state"])
	assert_int(after.score[1]).is_equal(1)
	assert_int(after.turn).is_equal(1)
	assert_dict(_to(lobby.handle(2, {"t": "move", "m": 0}, now), 1, "moved")).is_not_empty()
	assert_int(D.from_dict(_to(lobby.handle(1, {"t": "move", "m": 1}, now), 1, "moved")["state"]).turn).is_equal(1)


func test_the_last_line_ends_the_game_with_reason_boxes() -> void:
	_start()
	# One line left: it closes the last box, and red wins 5-4.
	var last := D.box_lines(3, 8)[3]
	_position(_nearly_done([last], [4, 4]))
	var end := _to(lobby.handle(1, {"t": "move", "m": last}, now), 2, "end")
	assert_str(end["winner"]).is_equal("first")
	assert_str(end["reason"]).is_equal("boxes")
	assert_array(Array(D.from_dict(end["state"]).score)).is_equal([5, 4])


func test_a_time_out_draws_a_legal_line_for_the_player() -> void:
	_start()
	var out := lobby.tick(now + OnlineLobby.TURN_MS + 1)
	var moved := _to(out, 2, "moved")
	assert_str(moved["by"]).is_equal("first")
	assert_int(D.from_dict(moved["state"]).moves_played).is_equal(1)
	assert_int(D.from_dict(moved["state"]).lines[int(moved["m"])]).is_equal(0)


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
	_saved_game = (Store.data["games"]["dots3"] as Dictionary).duplicate(true)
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
	Store.data["games"]["dots3"] = _saved_game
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


## Draws `line` here and waits until the server has passed it on to the friend.
func _tap_and_wait(play: Node, line: int) -> void:
	play.board._tap(line)
	assert_bool(await _until(func() -> bool: return friend_inbox.any(func(m: Dictionary) -> bool:
		return m["t"] == "moved" and m["by"] == "second" and int(m["m"]) == line))).is_true()


func test_a_dots_room_plays_through_the_screens() -> void:
	await _up()
	Store.set_last("dots", "dots3")
	app.push(GamePage.create("dots3"))
	await get_tree().process_frame
	assert_bool(_texts(_top()).has("Play online")).is_true()
	app.push(load("res://shell/screens/online_screen.gd").create("dots3"))
	assert_bool(_texts(_top()).has("Dots and Boxes 3 × 3 online")).is_true()
	assert_bool(_texts(_top()).has("I go second")).is_true()
	assert_bool(await _until(func() -> bool: return Online.status == "online" and friend.status == "online")).is_true()
	_top()._set_room_side("second")
	_top()._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("waiting_screen.gd") and _top()._code_box.visible)).is_true()
	var code: String = _top()._code_label.text

	friend.send({"t": "join", "code": code})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("dots_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_str(play.mode).is_equal("online")
	assert_int(play.me).is_equal(1)  # You chose to move second: blue.
	assert_int(play.board.state.size).is_equal(3)
	assert_bool(_texts(play).has("Blue · moves second")).is_true()
	assert_bool(play.board.interactive).is_false()  # Red's turn.
	assert_str(play._hint.text).starts_with("Waiting for ")

	# The friend draws three sides of box 0, giving it away; the lines come over here.
	var zero := D.box_lines(3, 0)
	friend.send({"t": "move", "m": zero[0]})
	assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 1 and not play.board.busy and play.board.interactive)).is_true()
	await _tap_and_wait(play, D.across(3, 2, 3))  # A line far away.
	friend.send({"t": "move", "m": zero[1]})
	assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 3 and not play.board.busy and play.board.interactive)).is_true()
	await _tap_and_wait(play, D.across(3, 1, 3))
	friend.send({"t": "move", "m": zero[2]})
	assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 5 and not play.board.busy and play.board.interactive)).is_true()

	# You close it and go again, then draw a line that passes the turn.
	play.board._tap(zero[3])
	play.board.skip()
	assert_bool(await _until(func() -> bool: return play.board.state.score[1] == 1 and play.board.interactive)).is_true()
	assert_str(play._hint.text).is_equal("A box! Draw another line.")
	friend_inbox.clear()
	play.board._tap(D.across(3, 0, 3))
	assert_bool(await _until(func() -> bool: return friend_inbox.filter(func(m: Dictionary) -> bool: return m["t"] == "moved").size() == 2)).is_true()
	assert_int(D.from_dict(_last("moved")["state"]).turn).is_equal(0)
	# Both your lines come back from the server, and nothing is left to confirm.
	assert_bool(await _until(func() -> bool: return play._unconfirmed == 0 and play._incoming.is_empty() and not play.board.busy)).is_true()
	assert_bool(play.board.interactive).is_false()  # Red's turn again.
	assert_int(D.to_dict(play.board.state).hash()).is_equal(D.to_dict(D.from_dict(_last("moved")["state"])).hash())

	# Resign: the result screen, and the loss goes on the record.
	var losses := Store.game_stat("dots3", "losses")
	Online.send({"t": "resign"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("dots_result_screen.gd"))).is_true()
	assert_str(_top().reason).is_equal("resign")
	assert_bool(_texts(_top()).has("You resigned.")).is_true()
	assert_int(Store.game_stat("dots3", "losses")).is_equal(losses + 1)

	# Rematch: both say yes, and this time you move first.
	friend.send({"t": "rematch"})
	_top()._ask_rematch()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("dots_play_screen.gd") and _top() != play)).is_true()
	assert_int(_top().me).is_equal(0)
	assert_int(_top().board.state.moves_played).is_equal(0)
	assert_bool(_top().board.interactive).is_true()
	_down()


func test_their_lines_in_a_row_are_drawn_one_by_one_and_told() -> void:
	await _up()
	# Ben (red) has boxes 0 and 1 on offer, takes both, then draws a line elsewhere.
	var s := D.new_game(3)
	for l: int in [D.across(3, 0, 0), D.down(3, 0, 0), D.across(3, 0, 1), D.across(3, 1, 0), D.across(3, 1, 1), D.down(3, 2, 0)]:
		s.lines[l] = 1
	s.moves_played = 6
	s.turn = 0
	var play: Node = load("res://shell/screens/dots_play_screen.gd").create_online({
		"game": "dots3", "you": "second", "opponent": {"name": "Ben"}, "state": D.to_dict(s), "turn_ms": 45000})
	app.push(play)
	await get_tree().process_frame
	assert_bool(play.board.interactive).is_false()
	var lines := [D.down(3, 1, 0), D.across(3, 2, 3)]  # Closes boxes 0 and 1 at once, then a far line.
	var states: Array = []
	var at := s
	for l: int in lines:
		at = D.after(at, l)
		states.append(at)
	for i in lines.size():
		play._on_online({"t": "moved", "m": lines[i], "by": "first", "state": D.to_dict(states[i]), "turn_ms": 45000})
	assert_bool(play.board.interactive).is_false()  # Still drawing their lines.
	assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 8 and not play.board.busy and play._incoming.is_empty())).is_true()
	assert_array(Array(play.board.state.score)).is_equal([2, 0])
	assert_bool(play.board.interactive).is_true()
	assert_str(play._hint.text).is_equal("Ben closed 2 boxes. Tap between two dots to draw a line.")
	assert_str(play._panels[0][2].text).is_equal("2")
	play.set("_finished", true)  # Nothing to leave on the server.
	_down()


func test_an_online_win_says_the_boxes_each_side_took() -> void:
	await _up()
	var last := D.box_lines(3, 8)[3]
	var start := _nearly_done([last], [4, 4])
	var play: Node = load("res://shell/screens/dots_play_screen.gd").create_online({
		"game": "dots3", "you": "first", "opponent": {"name": "Ben"}, "state": D.to_dict(start), "turn_ms": 45000})
	app.push(play)
	await get_tree().process_frame
	assert_bool(play.board.interactive).is_true()
	var done := D.after(start, last)
	play._on_online({"t": "moved", "m": last, "by": "first", "state": D.to_dict(done), "turn_ms": 45000})
	play._on_online({"t": "end", "winner": "first", "reason": "boxes", "state": D.to_dict(done)})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("dots_result_screen.gd"))).is_true()
	var texts := _texts(_top())
	assert_bool(texts.has("You win!")).is_true()
	assert_bool(texts.has("You took 5 boxes to 4.")).override_failure_message(str(texts)).is_true()
	assert_bool(texts.has("DOTS AND BOXES  ·  3 × 3  ·  ONLINE")).is_true()
	_top().set("_moving_on", true)  # Nothing to leave on the server.
	_down()
