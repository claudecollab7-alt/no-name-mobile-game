extends GdUnitTestSuite
## Checkers online through the real screens and the real server (BUILD_PLAN.md G6.5):
## the page's online card on International rules, a room where you choose to move second,
## a friend joins by code, moves both ways (sent as paths), the board turned round for
## Red, resign, result, record, and a rematch where you move first.

const K := preload("res://games/checkers/checkers_rules.gd")
const GamePage := preload("res://shell/screens/checkers_game_page.gd")
const PORT := 9197

var server: NetServer
var app: Node
var friend: Node
var friend_inbox: Array = []
var _saved_server := ""
var _saved_online := {}
var _saved_game := {}


func before_test() -> void:
	server = auto_free(NetServer.new())
	server.auto_start = false
	add_child(server)
	server.start(PORT)
	_saved_online = (Store.data["online"] as Dictionary).duplicate(true)
	_saved_game = (Store.data["games"]["checkers_intl"] as Dictionary).duplicate(true)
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
	Store.data["games"]["checkers_intl"] = _saved_game
	Store.save_data()
	Online.go_offline()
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


func test_an_international_checkers_room_plays_through_the_screens() -> void:
	app.push(GamePage.create("checkers_intl"))
	await get_tree().process_frame
	assert_bool(_texts(_top()).has("Play online")).is_true()
	app.push(load("res://shell/screens/online_screen.gd").create("checkers_intl"))
	assert_bool(_texts(_top()).has("International Checkers online")).is_true()
	assert_bool(_texts(_top()).has("I go second")).is_true()
	assert_bool(await _until(func() -> bool: return Online.status == "online" and friend.status == "online")).is_true()
	_top()._set_room_side("second")
	_top()._create()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("waiting_screen.gd") and _top()._code_box.visible)).is_true()
	var code: String = _top()._code_label.text

	friend.send({"t": "join", "code": code})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("checkers_play_screen.gd"))).is_true()
	var play: Node = _top()
	assert_str(play.mode).is_equal("online")
	assert_str(play.game_id).is_equal("checkers_intl")
	assert_int(play.me).is_equal(1)  # You chose to move second: Red.
	assert_bool(play.board.flipped).is_true()
	assert_str(play.board.state.variant).is_equal(K.INTERNATIONAL)
	assert_bool(_texts(play).has("Red · moves second")).is_true()
	assert_bool(play.board.interactive).is_false()  # Black's turn.

	# The friend moves first; the piece slides here.
	friend.send({"t": "move", "m": [K.square(2, 2), K.square(3, 3)]})
	assert_bool(await _until(func() -> bool: return play.board.state.moves_played == 1 and not play.board.busy)).is_true()
	assert_int(play.board.state.board[K.square(3, 3)]).is_equal(K.BLACK_MAN)
	assert_bool(play.board.interactive).is_true()

	# Then a move tapped here reaches the friend as a path.
	friend_inbox.clear()
	var mine := PackedInt32Array([K.square(1, 5), K.square(0, 4)])
	for sq in mine:
		play.board._tap(sq)
	assert_bool(await _until(func() -> bool: return not _last("moved").is_empty())).is_true()
	assert_str(_last("moved")["by"]).is_equal("second")
	var sent: Array = _last("moved")["m"]
	assert_array(sent.map(func(v: Variant) -> int: return int(v))).is_equal(Array(mine))

	# Resign: the result screen, and the loss goes on International's record only.
	var losses := Store.game_stat("checkers_intl", "losses")
	var english := Store.game_stat("checkers", "losses")
	Online.send({"t": "resign"})
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("checkers_result_screen.gd"))).is_true()
	assert_str(_top().reason).is_equal("resign")
	assert_int(Store.game_stat("checkers_intl", "losses")).is_equal(losses + 1)
	assert_int(Store.game_stat("checkers", "losses")).is_equal(english)

	# Rematch: both say yes, and this time you move first, as Black.
	friend.send({"t": "rematch"})
	_top()._ask_rematch()
	assert_bool(await _until(func() -> bool: return _script_of(_top()).ends_with("checkers_play_screen.gd") and _top() != play)).is_true()
	assert_int(_top().me).is_equal(0)
	assert_bool(_top().board.flipped).is_false()
	assert_int(_top().board.state.moves_played).is_equal(0)
	assert_bool(_top().board.interactive).is_true()
