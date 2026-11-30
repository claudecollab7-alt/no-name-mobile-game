extends GdUnitTestSuite
## Snakes and Ladders online (BUILD_PLAN.md G8.4, D91): rooms on the race-game rooms Ludo
## built (server/race_lobby.gd), each board its own game, the server's roll being the whole
## move, quick match kept apart by board and from Ludo, computers rolling on the server,
## time-outs, leaving, the computers' race played out, rematch, and a whole game. No
## networking.

const S := preload("res://games/snakes/snakes_rules.gd")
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


## Ana (1) hosts with these seats on `board`; Ben (2) joins. Returns the room code.
func _started(seats := ["you", "friend", "empty", "empty"], board := S.CLASSIC) -> String:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var code: String = _to(lobby.handle(1, {"t": "create", "game": "snakes", "board": board, "seats": seats}, now), 1, "room")["code"]
	lobby.handle(2, {"t": "join", "code": code}, now)
	return code


func _state(code: String) -> S.State:
	return lobby.rooms[code]["state"]


func _place(code: String, pos: Array, turn: int) -> void:
	var s := _state(code)
	s.turn = turn
	for c in S.COLOURS:
		s.pos[c] = pos[c] if c < pos.size() else 0
	Race._schedule(lobby.rooms[code], now)


func test_a_paramapadham_room_starts_on_its_own_board() -> void:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var out := lobby.handle(1, {"t": "create", "game": "snakes", "board": "paramapadham", "seats": ["you", "friend", "computer", "empty"]}, now)
	var room := _to(out, 1, "room")
	assert_str(room["game"]).is_equal("snakes")
	assert_str(room["board"]).is_equal("paramapadham")
	assert_bool(room.has("length")).is_false()
	out = lobby.handle(2, {"t": "join", "code": room["code"]}, now)
	var start := _to(out, 2, "start")
	assert_str(start["game"]).is_equal("snakes")
	assert_str(start["board"]).is_equal("paramapadham")
	assert_str(start["state"]["board"]).is_equal("paramapadham")
	assert_int(start["you"]).is_equal(1)
	assert_array(_kinds(start["seats"])).is_equal(["person", "person", "computer", "empty"])


func test_the_servers_roll_is_the_whole_move() -> void:
	var code := _started()
	_place(code, [1, 10], 0)
	assert_dict(_to(lobby.handle(2, {"t": "roll"}, now), 2, "sync")).is_not_empty()  # Not Ben's turn.
	var out := lobby.handle(1, {"t": "roll"}, now)
	var rolled := _to(out, 2, "rolled")
	var value := int(rolled["value"])
	assert_int(value).is_between(1, 6)
	assert_str(rolled["result"]).is_equal("move")
	var expect := S.jump(S.CLASSIC, 1 + value)
	assert_int(int(rolled["move"]["to"])).is_equal(expect)
	assert_int(_state(code).pos[0]).is_equal(expect)
	assert_array(rolled["state"]["pos"]).contains([expect])
	# There's nothing to choose: a "move" only gets the true position back.
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": 0}, now), 1, "sync")).is_not_empty()


func test_quick_match_keeps_boards_apart_and_apart_from_ludo() -> void:
	for p in [1, 2, 3, 4]:
		_hello(p)
	lobby.handle(1, {"t": "search", "game": "ludo", "players": 2}, now)
	var out := lobby.handle(2, {"t": "search", "game": "snakes", "players": 2, "board": "classic"}, now)
	assert_dict(_to(out, 2, "start")).is_empty()
	out = lobby.handle(3, {"t": "search", "game": "snakes", "players": 2, "board": "paramapadham"}, now)
	assert_dict(_to(out, 3, "start")).is_empty()
	out = lobby.handle(4, {"t": "search", "game": "snakes", "players": 2, "board": "classic"}, now)
	var start := _to(out, 2, "start")
	assert_str(start["game"]).is_equal("snakes")
	assert_str(start["board"]).is_equal("classic")
	assert_int(_to(out, 4, "start")["you"]).is_equal(2)
	assert_str(lobby.rooms[lobby.players[1]["room"]]["game"]).is_equal("ludo")  # Still waiting.


func test_computers_roll_on_the_server_at_a_steady_pace() -> void:
	var code := _started(["you", "friend", "computer", "empty"])
	_place(code, [5, 6, 20], 2)
	assert_int(int(lobby.rooms[code]["bot_at"])).is_equal(now + Race.BOT_MS)
	assert_array(lobby.tick(now + 100)).is_empty()
	now += Race.BOT_MS
	var rolled := _to(lobby.tick(now), 1, "rolled")
	assert_int(int(rolled["colour"])).is_equal(2)
	assert_bool(rolled.has("move")).is_true()


func test_a_time_out_rolls_for_you_and_the_second_loses_a_two_player_game() -> void:
	var code := _started()
	_place(code, [10, 12], 0)
	now += OnlineLobby.TURN_MS
	var out := lobby.tick(now)
	assert_int(int(_to(out, 2, "timeout")["colour"])).is_equal(0)
	assert_dict(_to(out, 2, "rolled")).is_not_empty()
	_place(code, [10, 12], 0)
	now += OnlineLobby.TURN_MS
	out = lobby.tick(now)
	var end := _to(out, 2, "end")
	assert_str(end["reason"]).is_equal("timeout")
	assert_int(int(end["winner"])).is_equal(1)


func test_leaving_a_bigger_game_hands_the_seat_to_a_computer() -> void:
	_hello(3, "Cy")
	var code := _started(["you", "friend", "friend", "empty"])
	lobby.handle(3, {"t": "join", "code": code}, now)
	assert_str(lobby.rooms[code]["status"]).is_equal("playing")
	var out := lobby.handle(2, {"t": "leave"}, now)
	assert_int(int(_to(out, 1, "taken_over")["colour"])).is_equal(1)
	assert_str(lobby.rooms[code]["seats"][1]).is_equal("computer")


func test_once_every_person_has_finished_the_computers_race_is_played_out() -> void:
	var code := _started(["you", "friend", "computer", "computer"])
	_place(code, [100, 40, 20, 30], 1)
	_state(code).places = [0]
	var out := lobby.handle(2, {"t": "leave"}, now)  # Ben goes: only computers race on.
	var end := _to(out, 1, "end")
	assert_str(end["reason"]).is_equal("finished")
	assert_int((end["places"] as Array).size()).is_equal(4)
	assert_int(int(end["winner"])).is_equal(0)


func test_rematch_and_a_whole_game_over_the_lobby() -> void:
	var code := _started(["you", "friend", "empty", "empty"], S.PARAMAPADHAM)
	var peers := {0: 1, 1: 2}
	var ended := {}
	for i in 5000:
		var s := _state(code)
		var out := lobby.handle(peers[s.turn], {"t": "roll"}, now)
		assert_dict(_to(out, peers[s.turn], "sync")).is_empty()
		ended = _to(out, 1, "end")
		if not ended.is_empty():
			break
	assert_dict(ended).is_not_empty()
	assert_array(ended["places"]).contains_exactly_in_any_order([0, 1])
	assert_int(_state(code).rolls.size()).is_greater(20)
	lobby.handle(1, {"t": "rematch"}, now)
	var start := _to(lobby.handle(2, {"t": "rematch"}, now), 1, "start")
	assert_str(start["board"]).is_equal("paramapadham")
	assert_array(start["state"]["pos"]).is_equal([0, 0, 0, 0])
