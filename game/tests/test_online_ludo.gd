extends GdUnitTestSuite
## Ludo online (BUILD_PLAN.md G7.5, D83, D85): rooms the host sets up, quick match for 2
## or 4 with the choice to fill, dice rolled by the server, computers playing on the
## server, time-outs, leaving (a computer takes over, or the other player wins),
## reconnecting, the computers' race played out, rematch and chat. No networking.

const L := preload("res://games/ludo/ludo_rules.gd")
const Ludo := preload("res://server/race_lobby.gd")

var lobby: OnlineLobby
var now := 1000


func before_test() -> void:
	lobby = OnlineLobby.new(42)
	now = 1000


func _hello(peer: int, name := "Ana", token := "") -> Array:
	return lobby.handle(peer, {"t": "hello", "v": OnlineLobby.PROTOCOL, "name": name, "avatar": "goat", "colour": 1, "token": token}, now)


func _to(out: Array, peer: int, t: String) -> Dictionary:
	for pair: Array in out:
		if pair[0] == peer and pair[1]["t"] == t:
			return pair[1]
	return {}


func _all(out: Array, peer: int, t: String) -> Array:
	return out.filter(func(pair: Array) -> bool: return pair[0] == peer and pair[1]["t"] == t).map(func(pair: Array) -> Dictionary: return pair[1])


func _kinds(seats: Array) -> Array:
	return seats.map(func(s: Dictionary) -> String: return s["kind"])


## Host 1 makes a room with these seats; returns its code.
func _create(seats: Array, length := "classic") -> String:
	_hello(1, "Ana")
	var out := lobby.handle(1, {"t": "create", "game": "ludo", "seats": seats, "length": length, "level": "easy"}, now)
	return _to(out, 1, "room")["code"]


## A started room: Ana (1) red, Ben (2) green, plus whatever else the seats say.
func _started(seats := ["you", "friend", "empty", "empty"], length := "classic") -> String:
	var code := _create(seats, length)
	_hello(2, "Ben")
	lobby.handle(2, {"t": "join", "code": code}, now)
	return code


func _state(code: String) -> L.State:
	return lobby.rooms[code]["state"]


## Replaces the room's game with a position set by hand (tokens[colour] = [positions]).
func _place(code: String, tokens: Array, turn: int, phase := L.ROLL, dice := 0) -> L.State:
	var old := _state(code)
	var s := L.new_game(old.seats, old.tokens_each, turn)
	for c in L.COLOURS:
		for t in s.tokens_each:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else L.YARD
	s.phase = phase
	s.dice = dice
	lobby.rooms[code]["state"] = s
	Ludo._schedule(lobby.rooms[code], now)
	return s


func test_a_private_room_starts_when_the_last_friend_joins() -> void:
	var code := _create(["you", "friend", "computer", "empty"])
	var room: Dictionary = lobby.rooms[code]
	assert_str(room["game"]).is_equal("ludo")
	_hello(2, "Ben")
	var out := lobby.handle(2, {"t": "join", "code": code}, now)
	var ana := _to(out, 1, "start")
	var ben := _to(out, 2, "start")
	assert_int(ana["you"]).is_equal(0)
	assert_int(ben["you"]).is_equal(1)
	assert_array(_kinds(ben["seats"])).is_equal(["person", "person", "computer", "empty"])
	assert_str(ben["seats"][0]["name"]).is_equal("Ana")
	assert_bool(ben["private"]).is_true()
	assert_array(ben["state"]["seats"]).is_equal([true, true, true, false])
	assert_int(int(ben["state"]["tokens_each"])).is_equal(4)
	# A full room turns others away.
	_hello(3, "Cy")
	assert_str(_to(lobby.handle(3, {"t": "join", "code": code}, now), 3, "error")["code"]).is_equal("room_full")


func test_the_host_sets_the_open_seats_and_begins() -> void:
	var code := _create(["friend", "you", "friend", "empty"], "quick")
	_hello(2, "Ben")
	var out := lobby.handle(2, {"t": "join", "code": code}, now)
	var room_msg := _to(out, 1, "room")
	assert_int(room_msg["you"]).is_equal(1)
	assert_int(room_msg["host"]).is_equal(1)
	assert_array(_kinds(room_msg["seats"])).is_equal(["person", "person", "open", "empty"])
	# Not with a seat open, not by a guest, not the seats people sit in.
	assert_str(_to(lobby.handle(1, {"t": "begin"}, now), 1, "error")["code"]).is_equal("cannot_begin")
	assert_str(_to(lobby.handle(2, {"t": "seat", "colour": 2, "kind": "computer"}, now), 2, "error")["code"]).is_equal("no_seat")
	assert_str(_to(lobby.handle(1, {"t": "seat", "colour": 0, "kind": "empty"}, now), 1, "error")["code"]).is_equal("no_seat")
	assert_str(_to(lobby.handle(1, {"t": "seat", "colour": 1, "kind": "computer"}, now), 1, "error")["code"]).is_equal("no_seat")
	out = lobby.handle(1, {"t": "seat", "colour": 2, "kind": "computer"}, now)
	assert_array(_kinds(_to(out, 2, "room")["seats"])).is_equal(["person", "person", "computer", "empty"])
	assert_dict(_to(out, 1, "start")).is_empty()  # Changing seats never starts the game.
	out = lobby.handle(1, {"t": "begin"}, now)
	assert_int(_to(out, 2, "start")["you"]).is_equal(0)
	assert_int(int(_to(out, 2, "start")["state"]["tokens_each"])).is_equal(2)


func test_the_host_leaving_a_waiting_room_closes_it_and_a_friend_leaving_frees_the_seat() -> void:
	var code := _create(["you", "friend", "friend", "empty"])
	_hello(2, "Ben")
	_hello(3, "Cy")
	lobby.handle(2, {"t": "join", "code": code}, now)
	var out := lobby.handle(2, {"t": "leave"}, now)
	assert_array(_kinds(_to(out, 1, "room")["seats"])).is_equal(["person", "open", "open", "empty"])
	lobby.handle(3, {"t": "join", "code": code}, now)
	assert_int(lobby.rooms[code]["peers"].find(3)).is_equal(1)
	out = lobby.handle(1, {"t": "leave"}, now)
	assert_dict(_to(out, 3, "room_closed")).is_not_empty()
	assert_bool(lobby.rooms.has(code)).is_false()
	assert_str(lobby.players[3]["room"]).is_equal("")


func test_quick_match_for_two_seats_red_and_yellow_and_keeps_lengths_apart() -> void:
	_hello(1)
	_hello(2)
	_hello(3)
	var out := lobby.handle(1, {"t": "search", "game": "ludo", "players": 2, "length": "classic"}, now)
	assert_array(_kinds(_to(out, 1, "room")["seats"])).is_equal(["person", "empty", "open", "empty"])
	out = lobby.handle(2, {"t": "search", "game": "ludo", "players": 2, "length": "quick"}, now)
	assert_dict(_to(out, 2, "start")).is_empty()
	out = lobby.handle(3, {"t": "search", "game": "ludo", "players": 2, "length": "classic"}, now)
	assert_int(_to(out, 1, "start")["you"]).is_equal(0)
	assert_int(_to(out, 3, "start")["you"]).is_equal(2)
	assert_bool(_to(out, 3, "start")["private"]).is_false()
	# Cancelling takes Ben out of the room still filling.
	out = lobby.handle(2, {"t": "cancel"}, now)
	assert_str(lobby.players[2]["room"]).is_equal("")


func test_four_player_quick_match_can_fill_with_computers_or_empty_seats() -> void:
	for p in [1, 2, 3]:
		_hello(p)
		lobby.handle(p, {"t": "search", "game": "ludo", "players": 4}, now)
	var code: String = lobby.players[1]["room"]
	assert_array(lobby.rooms[code]["peers"]).is_equal([1, 2, 3, 0])
	var out := lobby.handle(2, {"t": "fill", "with": "computer"}, now)
	assert_array(_kinds(_to(out, 1, "start")["seats"])).is_equal(["person", "person", "person", "computer"])
	# Alone, empty seats won't do; computers will.
	_hello(4)
	lobby.handle(4, {"t": "search", "game": "ludo", "players": 4}, now)
	assert_str(_to(lobby.handle(4, {"t": "fill", "with": "empty"}, now), 4, "error")["code"]).is_equal("too_few")
	out = lobby.handle(4, {"t": "fill", "with": "computer"}, now)
	assert_array(_kinds(_to(out, 4, "start")["seats"])).is_equal(["person", "computer", "computer", "computer"])
	# Two people and empty seats.
	_hello(5)
	_hello(6)
	lobby.handle(5, {"t": "search", "game": "ludo", "players": 4}, now)
	lobby.handle(6, {"t": "search", "game": "ludo", "players": 4}, now)
	out = lobby.handle(5, {"t": "fill", "with": "empty"}, now)
	assert_array(_to(out, 6, "start")["state"]["seats"]).is_equal([true, true, false, false])


func test_the_server_rolls_the_die_and_checks_whose_turn_it_is() -> void:
	var code := _started()
	_place(code, [[10, 20, 56, 56], [5]], 0)  # Two tokens home: any roll leaves tokens 0 and 1.
	assert_str(_to(lobby.handle(2, {"t": "roll"}, now), 2, "sync")["state"]["phase"]).is_equal(L.ROLL)  # Not Ben's turn.
	var out := lobby.handle(1, {"t": "roll"}, now)
	var rolled := _to(out, 2, "rolled")
	assert_int(int(rolled["colour"])).is_equal(0)
	assert_int(int(rolled["value"])).is_between(1, 6)
	assert_str(rolled["result"]).is_equal("move")
	assert_int(int(rolled["turn_ms"])).is_equal(OnlineLobby.TURN_MS)
	assert_array(_state(code).rolls).is_equal([[0, int(rolled["value"])]])
	# Rolling twice, or moving a token that can't go, is refused.
	assert_dict(_to(lobby.handle(1, {"t": "roll"}, now), 1, "sync")).is_not_empty()
	assert_dict(_to(lobby.handle(1, {"t": "move", "m": 3}, now), 1, "sync")).is_not_empty()
	out = lobby.handle(1, {"t": "move", "m": 1}, now)
	var moved := _to(out, 2, "moved")
	assert_int(int(moved["m"])).is_equal(1)
	assert_int(_state(code).tokens[0][1]).is_equal(20 + int(rolled["value"]))


func test_a_roll_with_one_choice_is_played_at_once() -> void:
	var code := _started()
	_place(code, [[10], [5]], 0)  # One token out, three in the yard.
	lobby._rng.seed = 7
	var out: Array = []
	while true:  # Until a roll that isn't a 6 (a 6 could bring a token out too).
		out = lobby.handle(1, {"t": "roll"}, now)
		if int(_to(out, 1, "rolled")["value"]) != 6:
			break
		_place(code, [[10], [5]], 0)
	assert_dict(_to(out, 2, "moved")).is_not_empty()
	assert_int(_state(code).tokens[0][0]).is_equal(10 + int(_to(out, 1, "rolled")["value"]))


func test_computers_roll_and_move_on_the_server_at_a_steady_pace() -> void:
	var code := _started(["you", "friend", "computer", "empty"])
	_place(code, [[], [], [20, 30]], 2)
	assert_int(int(lobby.rooms[code]["bot_at"])).is_equal(now + Ludo.BOT_MS)
	assert_array(lobby.tick(now + 100)).is_empty()  # Not yet.
	now += Ludo.BOT_MS
	var out := lobby.tick(now)
	var rolled := _to(out, 1, "rolled")
	assert_int(int(rolled["colour"])).is_equal(2)
	assert_int(int(rolled["turn_ms"])).is_equal(0)
	now += Ludo.BOT_MS
	out = lobby.tick(now)
	assert_int(int(_to(out, 2, "moved")["colour"])).is_equal(2)


func test_the_first_time_out_plays_the_turn_and_the_second_hands_it_to_a_computer() -> void:
	var code := _started(["you", "friend", "computer", "empty"])
	_place(code, [[10, 20], [5, 40], [30]], 0)
	now += OnlineLobby.TURN_MS
	var out := lobby.tick(now)
	assert_int(int(_to(out, 2, "timeout")["colour"])).is_equal(0)
	assert_dict(_to(out, 2, "rolled")).is_not_empty()
	assert_dict(_to(out, 2, "moved")).is_not_empty()
	_place(code, [[10, 20], [5, 40], [30]], 0)
	now += OnlineLobby.TURN_MS
	out = lobby.tick(now)
	assert_str(_to(out, 1, "out")["reason"]).is_equal("timeout")
	assert_int(int(_to(out, 2, "taken_over")["colour"])).is_equal(0)
	assert_str(lobby.rooms[code]["seats"][0]).is_equal("computer")
	assert_str(lobby.players[1]["room"]).is_equal("")
	assert_int(int(lobby.rooms[code]["bot_at"])).is_equal(now + Ludo.BOT_MS)  # Red's turn, now a computer's.


func test_leaving_a_two_player_game_loses_it() -> void:
	_started()
	var out := lobby.handle(2, {"t": "leave"}, now)
	var end := _to(out, 1, "end")
	assert_str(end["reason"]).is_equal("left")
	assert_int(int(end["winner"])).is_equal(0)
	assert_array(end["places"]).is_equal([0, 1])
	assert_dict(_to(out, 2, "end")).is_empty()


func test_leaving_a_bigger_game_hands_the_tokens_to_a_computer() -> void:
	var code := _create(["you", "friend", "friend", "empty"])
	_hello(2, "Ben")
	_hello(3, "Cy")
	lobby.handle(2, {"t": "join", "code": code}, now)
	lobby.handle(3, {"t": "join", "code": code}, now)
	var out := lobby.handle(2, {"t": "leave"}, now)
	assert_str(_to(out, 1, "taken_over")["reason"]).is_equal("left")
	assert_str(lobby.rooms[code]["status"]).is_equal("playing")
	assert_dict(_to(lobby.handle(1, {"t": "chat", "id": 3}, now), 3, "chat")).is_not_empty()
	var seats: Array = Ludo._seat_list(lobby, lobby.rooms[code])
	assert_str(seats[1]["kind"]).is_equal("computer")
	assert_bool(seats[1]["took_over"]).is_true()


func test_a_player_can_reconnect_and_one_who_never_returns_is_taken_over() -> void:
	var code := _create(["you", "friend", "friend", "empty"])
	var token: String = _to(_hello(2, "Ben"), 2, "welcome")["token"]
	_hello(3, "Cy")
	lobby.handle(2, {"t": "join", "code": code}, now)
	lobby.handle(3, {"t": "join", "code": code}, now)
	var out := lobby.disconnected(2, now)
	assert_int(int(_to(out, 1, "opponent_away")["colour"])).is_equal(1)
	out = _hello(7, "Ben", token)
	assert_int(_to(out, 7, "start")["you"]).is_equal(1)
	assert_int(int(_to(out, 1, "opponent_back")["colour"])).is_equal(1)
	assert_array(lobby.rooms[code]["peers"]).is_equal([1, 7, 3, 0])
	# Cy goes and never comes back.
	_place(code, [[10], [12], [14]], 0)
	lobby.disconnected(3, now)
	now += OnlineLobby.RECONNECT_MS
	out = lobby.tick(now)
	assert_int(int(_to(out, 1, "taken_over")["colour"])).is_equal(2)
	assert_bool(lobby.players.has(3)).is_false()


func test_once_every_person_has_finished_the_computers_race_is_played_out() -> void:
	var code := _started(["you", "friend", "computer", "computer"], "quick")
	_place(code, [[56, 56], [55, 56], [3], [9]], 1, L.MOVE, 1)  # Ana is home; Ben needs a 1 and has it.
	_state(code).places = [0]
	var out := lobby.handle(2, {"t": "move", "m": 0}, now)
	var end := _to(out, 1, "end")
	assert_str(end["reason"]).is_equal("finished")
	assert_int(int(end["winner"])).is_equal(0)
	assert_int((end["places"] as Array).size()).is_equal(4)
	assert_array((end["places"] as Array).slice(0, 2)).is_equal([0, 1])
	assert_str(lobby.rooms[code]["status"]).is_equal("finished")


func test_rematch_starts_when_everyone_asks_with_a_computer_for_anyone_gone() -> void:
	var code := _create(["you", "friend", "friend", "empty"])
	_hello(2, "Ben")
	_hello(3, "Cy")
	lobby.handle(2, {"t": "join", "code": code}, now)
	lobby.handle(3, {"t": "join", "code": code}, now)
	var room: Dictionary = lobby.rooms[code]
	room["status"] = "finished"
	assert_int(int(_to(lobby.handle(1, {"t": "rematch"}, now), 2, "rematch_offer")["colour"])).is_equal(0)
	lobby.handle(3, {"t": "leave"}, now)
	var out := lobby.handle(2, {"t": "rematch"}, now)
	var start := _to(out, 1, "start")
	assert_array(_kinds(start["seats"])).is_equal(["person", "person", "computer", "empty"])
	assert_str(room["status"]).is_equal("playing")


func test_a_whole_quick_game_over_the_lobby() -> void:
	var code := _started(["you", "friend", "empty", "empty"], "quick")
	var peers := {0: 1, 1: 2}
	var ended := {}
	for i in 3000:
		var s := _state(code)
		var peer: int = peers[s.turn]
		var out: Array
		if s.phase == L.ROLL:
			out = lobby.handle(peer, {"t": "roll"}, now)
		else:
			out = lobby.handle(peer, {"t": "move", "m": L.legal_moves(s)[0]}, now)
		assert_dict(_to(out, peer, "sync")).is_empty()
		ended = _to(out, 1, "end")
		if not ended.is_empty():
			break
	assert_dict(ended).is_not_empty()
	assert_array(ended["places"]).contains_exactly_in_any_order([0, 1])
	var rolls := _state(code).rolls.size()
	assert_int(rolls).is_greater(10)
