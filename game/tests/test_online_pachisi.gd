extends GdUnitTestSuite
## Pachisi online (BUILD_PLAN.md G15.5): rooms on the race-game rooms (server/race_lobby.gd)
## in Partners and Alone, matched apart; a Partner seat played by its partner's player; the
## server throwing the six cowries; passing; computers on the server, passing too; a team
## that loses when its only person leaves, and a computer playing on when a teammate stays;
## and whole games over the lobby. No networking.

const P := preload("res://games/pachisi/pachisi_rules.gd")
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


## Ana (peer 1) makes a room; Ben (peer 2) joins it.
func _started(seats := ["you", "friend", "empty", "empty"], mode := "partners", level := "easy") -> String:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var code: String = _to(lobby.handle(1, {"t": "create", "game": "pachisi", "mode": mode, "seats": seats, "level": level}, now), 1, "room")["code"]
	lobby.handle(2, {"t": "join", "code": code}, now)
	return code


func _state(code: String) -> P.State:
	return lobby.rooms[code]["state"]


## Every colour's pieces (missing ones wait in the Charkoni), and whose throw it is.
func _place(code: String, tokens: Array, turn: int) -> P.State:
	var s := _state(code)
	s.turn = turn
	s.phase = P.ROLL
	for c in P.COLOURS:
		s.started[c] = true
		for t in P.TOKENS:
			s.tokens[c][t] = tokens[c][t] if c < tokens.size() and t < (tokens[c] as Array).size() else P.CHARKONI
	Race._schedule(lobby.rooms[code], now)
	return s


func test_a_partners_room_has_partner_seats_and_starts_with_all_four_playing() -> void:
	_hello(1, "Ana")
	_hello(2, "Ben")
	var out := lobby.handle(1, {"t": "create", "game": "pachisi", "mode": "partners", "seats": ["you", "friend", "empty", "empty"]}, now)
	var room := _to(out, 1, "room")
	assert_str(room["game"]).is_equal("pachisi")
	assert_str(room["mode"]).is_equal("partners")
	assert_array(_kinds(room["seats"])).is_equal(["person", "open", "partner", "partner"])
	out = lobby.handle(2, {"t": "join", "code": room["code"]}, now)
	var start := _to(out, 2, "start")
	assert_str(start["mode"]).is_equal("partners")
	assert_int(start["you"]).is_equal(1)
	assert_array(_kinds(start["seats"])).is_equal(["person", "person", "partner", "partner"])
	assert_bool(start["state"]["partners"]).is_true()
	assert_array(start["state"]["seats"]).is_equal([true, true, true, true])
	# A team with no seat that plays is not a room: the default seats are used instead.
	_hello(3, "Cy")
	room = _to(lobby.handle(3, {"t": "create", "game": "pachisi", "mode": "partners", "seats": ["you", "empty", "friend", "empty"]}, now), 3, "room")
	assert_array(_kinds(room["seats"])).is_equal(["person", "open", "partner", "partner"])


func test_alone_plays_only_the_seats_taken() -> void:
	var code := _started(["you", "empty", "friend", "empty"], "alone")
	var s := _state(code)
	assert_bool(s.partners).is_false()
	assert_array(s.seats).is_equal([true, false, true, false])
	assert_array(_kinds(Race._seat_list(lobby, lobby.rooms[code]))).is_equal(["person", "empty", "person", "empty"])


func test_quick_match_keeps_partners_and_alone_apart() -> void:
	for p in [1, 2, 3, 4]:
		_hello(p)
	lobby.handle(1, {"t": "search", "game": "pachisi", "mode": "partners", "players": 2}, now)
	var out := lobby.handle(2, {"t": "search", "game": "pachisi", "mode": "alone", "players": 2}, now)
	assert_dict(_to(out, 2, "start")).is_empty()
	out = lobby.handle(3, {"t": "search", "game": "dayakattam", "players": 2}, now)
	assert_dict(_to(out, 3, "start")).is_empty()
	out = lobby.handle(4, {"t": "search", "game": "pachisi", "mode": "partners", "players": 2}, now)
	var start := _to(out, 4, "start")
	assert_str(start["mode"]).is_equal("partners")
	assert_int(start["you"]).is_equal(1)  # Yellow: one person on each team.
	assert_array(_kinds(start["seats"])).is_equal(["person", "person", "partner", "partner"])


func test_one_person_plays_both_of_their_team_s_colours() -> void:
	var code := _started()
	_place(code, [[5], [5], [5], [5]], 2)  # Green, played by Ana with Red.
	assert_dict(_to(lobby.handle(2, {"t": "roll"}, now), 2, "sync")).is_not_empty()
	var out := lobby.handle(1, {"t": "roll"}, now)
	assert_int(int(_to(out, 2, "rolled")["colour"])).is_equal(2)
	assert_int(lobby.rooms[code]["deadline"]).is_greater(0)  # A person's turn, timed.


func test_the_server_throws_six_cowries_and_checks_the_move() -> void:
	var code := _started()
	_place(code, [[5, 30], [40], [], []], 0)
	var out := lobby.handle(1, {"t": "roll"}, now)
	var rolled := _to(out, 2, "rolled")
	assert_int(int(rolled["value"])).is_equal(P.shells_value(int(rolled["up"])))
	assert_bool(P.THROWS.has(int(rolled["value"]))).is_true()
	var s := _state(code)
	if s.phase == P.MOVE and s.turn == 0:
		assert_dict(_to(lobby.handle(1, {"t": "move", "m": 3}, now), 1, "sync")).is_not_empty()  # A waiting piece that isn't listed.
		var t: int = P.legal_moves(s)[0]
		var expect := P.target(s, 0, t, s.dice)
		out = lobby.handle(1, {"t": "move", "m": t}, now)
		assert_int(int(_to(out, 2, "moved")["m"])).is_equal(t)
		assert_int(_state(code).tokens[0][t]).is_equal(expect)


func test_a_player_may_pass_instead_of_moving() -> void:
	var code := _started()
	var s := _place(code, [[5, 30], [40], [], []], 0)
	assert_dict(_to(lobby.handle(1, {"t": "pass"}, now), 1, "sync")).is_not_empty()  # Nothing thrown yet.
	P.roll(s, 3)
	Race._schedule(lobby.rooms[code], now)
	assert_dict(_to(lobby.handle(2, {"t": "pass"}, now), 2, "sync")).is_not_empty()  # Not Ben's turn.
	var out := lobby.handle(1, {"t": "pass"}, now)
	var passed := _to(out, 2, "passed")
	assert_int(int(passed["colour"])).is_equal(0)
	assert_bool(passed["again"]).is_false()
	assert_int(_state(code).tokens[0][0]).is_equal(5)
	assert_int(_state(code).turn).is_equal(P.next_colour(_state(code), 0))
	# A grace still throws again after passing.
	s = _place(code, [[5, 30], [40], [], []], 0)
	P.roll(s, 6)
	out = lobby.handle(1, {"t": "pass"}, now)
	assert_bool(_to(out, 2, "passed")["again"]).is_true()
	assert_int(_state(code).turn).is_equal(0)
	assert_str(_state(code).phase).is_equal(P.ROLL)
	# No passing in other games.
	_hello(3, "Cy")
	lobby.handle(3, {"t": "create", "game": "ludo", "seats": ["you", "friend", "empty", "empty"]}, now)
	assert_str(_to(lobby.handle(3, {"t": "pass"}, now), 3, "error")["code"]).is_equal("not_playing")


func test_computers_throw_move_and_pass_on_the_server() -> void:
	# Alone: Red is a Hard computer whose last piece waits on the castle at 24, with Green's
	# pieces close behind; a 2 would take it off the castle in front of them.
	_hello(1, "Ana")
	var code: String = _to(lobby.handle(1, {"t": "create", "game": "pachisi", "mode": "alone", "seats": ["computer", "empty", "you", "empty"], "level": "hard"}, now), 1, "room")["code"]
	lobby.handle(1, {"t": "begin"}, now)
	var s := _place(code, [[24, P.HOME, P.HOME, P.HOME], [], [55, 56, 57]], 0)
	P.roll(s, 2)
	Race._schedule(lobby.rooms[code], now)
	now += Race.BOT_MS
	var out := lobby.tick(now)
	assert_int(int(_to(out, 1, "passed")["colour"])).is_equal(0)
	assert_int(_state(code).tokens[0][0]).is_equal(24)
	assert_int(_state(code).turn).is_equal(2)
	# And a computer throws by itself.
	var code2 := _started(["you", "friend", "computer", "empty"])
	_place(code2, [[5], [5], [5], [5]], 2)
	now += Race.BOT_MS
	out = lobby.tick(now)
	assert_int(int(_to(out, 1, "rolled")["colour"])).is_equal(2)


func test_leaving_with_nobody_on_your_team_loses_it() -> void:
	var code := _started()
	var out := lobby.handle(2, {"t": "leave"}, now)
	var ended := _to(out, 1, "end")
	assert_str(ended["reason"]).is_equal("left")
	assert_int(int(ended["team_won"])).is_equal(0)
	assert_int(int(ended["gone"])).is_equal(1)
	assert_str(lobby.rooms[code]["status"]).is_equal("finished")


func test_leaving_with_a_teammate_hands_your_colour_to_a_computer() -> void:
	for p in [1, 2, 3, 4]:
		_hello(p, ["Ana", "Ben", "Cy", "Di"][p - 1])
	var out: Array
	for p in [1, 2, 3, 4]:
		out = lobby.handle(p, {"t": "search", "game": "pachisi", "mode": "partners", "players": 4}, now)
	var start := _to(out, 3, "start")
	assert_int(start["you"]).is_equal(2)
	var code: String = start["code"]
	out = lobby.handle(3, {"t": "leave"}, now)  # Cy, Green: Ana still plays Red.
	assert_int(int(_to(out, 1, "taken_over")["colour"])).is_equal(2)
	assert_str(lobby.rooms[code]["seats"][2]).is_equal("computer")
	assert_str(lobby.rooms[code]["status"]).is_equal("playing")


func test_the_host_can_t_leave_a_team_without_a_seat_that_plays() -> void:
	_hello(1, "Ana")
	var room := _to(lobby.handle(1, {"t": "create", "game": "pachisi", "mode": "partners", "seats": ["you", "computer", "friend", "empty"]}, now), 1, "room")
	assert_str(_to(lobby.handle(1, {"t": "seat", "colour": 1, "kind": "empty"}, now), 1, "error")["code"]).is_equal("no_seat")
	room = _to(lobby.handle(1, {"t": "seat", "colour": 2, "kind": "empty"}, now), 1, "room")  # Ana plays Green too.
	assert_array(_kinds(room["seats"])).is_equal(["person", "computer", "partner", "partner"])


func test_whole_games_over_the_lobby_in_both_modes() -> void:
	for mode: String in ["partners", "alone"]:
		before_test()
		var seats := ["you", "friend", "empty", "empty"] if mode == "partners" else ["you", "empty", "friend", "empty"]
		var code := _started(seats, mode)
		var room: Dictionary = lobby.rooms[code]
		var ended := {}
		for i in 20000:
			var s := _state(code)
			var peer: int = Race._peer(room, s.turn)
			var out: Array
			if s.phase == P.ROLL:
				out = lobby.handle(peer, {"t": "roll"}, now)
			elif i % 7 == 0:
				out = lobby.handle(peer, {"t": "pass"}, now)
			else:
				out = lobby.handle(peer, {"t": "move", "m": P.legal_moves(s)[0]}, now)
			assert_dict(_to(out, peer, "sync")).is_empty()
			ended = _to(out, 1, "end")
			if not ended.is_empty():
				break
		assert_dict(ended).is_not_empty()
		if mode == "partners":
			assert_int(int(ended["team_won"])).is_between(0, 1)
			assert_int(P.team(int(ended["winner"]))).is_equal(int(ended["team_won"]))
		else:
			assert_array(ended["places"]).contains_exactly_in_any_order([0, 2])
