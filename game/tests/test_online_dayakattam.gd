extends GdUnitTestSuite
## Dayakattam online (BUILD_PLAN.md G9.5): rooms on the race-game rooms (server/race_lobby.gd),
## the server throwing the two sticks, moves checked, quick match kept apart from Ludo,
## computers on the server, a computer taking over, and a whole game over the lobby.
## No networking.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const Race := preload("res://server/race_lobby.gd")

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


func _kinds(seats: Array) -> Array:
	return seats.map(func(s: Dictionary) -> String: return s["kind"])


func _started(seats := ["you", "friend", "empty", "empty"]) -> String:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var code: String = _to(lobby.handle(1, {"t": "create", "game": "dayakattam", "seats": seats, "level": "easy"}, now), 1, "room")["code"]
	lobby.handle(2, {"t": "join", "code": code}, now)
	return code


func _state(code: String) -> D.State:
	return lobby.rooms[code]["state"]


func _place(code: String, tokens: Array, turn: int, cut := [false, false, false, false]) -> void:
	var s := _state(code)
	s.turn = turn
	s.phase = D.ROLL
	for c in D.COLOURS:
		for t in D.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else D.YARD
	s.cut = cut.duplicate()
	Race._schedule(lobby.rooms[code], now)


func test_a_dayakattam_room_starts_with_the_chosen_seats() -> void:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var out := lobby.handle(1, {"t": "create", "game": "dayakattam", "seats": ["you", "friend", "computer", "empty"]}, now)
	var room := _to(out, 1, "room")
	assert_str(room["game"]).is_equal("dayakattam")
	assert_bool(room.has("length") or room.has("board")).is_false()  # No variant.
	out = lobby.handle(2, {"t": "join", "code": room["code"]}, now)
	var start := _to(out, 2, "start")
	assert_str(start["game"]).is_equal("dayakattam")
	assert_int(start["you"]).is_equal(1)
	assert_array(_kinds(start["seats"])).is_equal(["person", "person", "computer", "empty"])
	assert_array(start["state"]["cut"]).is_equal([false, false, false, false])


func test_the_server_throws_the_sticks_and_checks_the_move() -> void:
	var code := _started()
	_place(code, [[3, 12], [5]], 0)
	assert_dict(_to(lobby.handle(2, {"t": "roll"}, now), 2, "sync")).is_not_empty()  # Not Ben's turn.
	var out := lobby.handle(1, {"t": "roll"}, now)
	var rolled := _to(out, 2, "rolled")
	var sticks: Array = rolled["sticks"]
	assert_int(int(rolled["value"])).is_equal(D.throw_value(int(sticks[0]), int(sticks[1])))
	assert_bool(D.THROWS.has(int(rolled["value"]))).is_true()
	var s := _state(code)
	if s.phase == D.MOVE:
		assert_dict(_to(lobby.handle(1, {"t": "move", "m": 3}, now), 1, "sync")).is_not_empty()  # Off the board: can't move.
		var t: int = D.legal_moves(s)[0]
		var expect := D.target(s, 0, t, s.dice)
		out = lobby.handle(1, {"t": "move", "m": t}, now)
		assert_int(int(_to(out, 2, "moved")["m"])).is_equal(t)
		assert_int(_state(code).tokens[0][t]).is_equal(expect)


func test_quick_match_keeps_dayakattam_apart_from_ludo() -> void:
	for p in [1, 2, 3]:
		_hello(p)
	lobby.handle(1, {"t": "search", "game": "ludo", "players": 2}, now)
	var out := lobby.handle(2, {"t": "search", "game": "dayakattam", "players": 2}, now)
	assert_dict(_to(out, 2, "start")).is_empty()
	out = lobby.handle(3, {"t": "search", "game": "dayakattam", "players": 2}, now)
	assert_str(_to(out, 2, "start")["game"]).is_equal("dayakattam")
	assert_int(_to(out, 3, "start")["you"]).is_equal(2)


func test_computers_throw_and_move_on_the_server() -> void:
	var code := _started(["you", "friend", "computer", "empty"])
	_place(code, [[3], [5], [4, 9]], 2)
	now += Race.BOT_MS
	var out := lobby.tick(now)
	var rolled := _to(out, 1, "rolled")
	assert_int(int(rolled["colour"])).is_equal(2)
	if _state(code).phase == D.MOVE and _state(code).turn == 2:
		now += Race.BOT_MS
		out = lobby.tick(now)
		assert_int(int(_to(out, 1, "moved")["colour"])).is_equal(2)


func test_leaving_a_bigger_game_hands_the_tokens_to_a_computer() -> void:
	_hello(3, "Cy")
	var code := _started(["you", "friend", "friend", "empty"])
	lobby.handle(3, {"t": "join", "code": code}, now)
	var out := lobby.handle(2, {"t": "leave"}, now)
	assert_int(int(_to(out, 1, "taken_over")["colour"])).is_equal(1)
	assert_str(lobby.rooms[code]["seats"][1]).is_equal("computer")


func test_a_whole_game_over_the_lobby() -> void:
	var code := _started()
	var peers := {0: 1, 1: 2}
	var ended := {}
	for i in 8000:
		var s := _state(code)
		var peer: int = peers[s.turn]
		var out: Array
		if s.phase == D.ROLL:
			out = lobby.handle(peer, {"t": "roll"}, now)
		else:
			out = lobby.handle(peer, {"t": "move", "m": D.legal_moves(s)[0]}, now)
		assert_dict(_to(out, peer, "sync")).is_empty()
		ended = _to(out, 1, "end")
		if not ended.is_empty():
			break
	assert_dict(ended).is_not_empty()
	assert_array(ended["places"]).contains_exactly_in_any_order([0, 1])
