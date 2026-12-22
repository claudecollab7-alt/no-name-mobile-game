extends RefCounted
## Race-game rooms in the online lobby: Ludo (DISCUSSION.md section 34, D83, D85), Snakes
## and Ladders with Paramapadham (section 35, D91), Dayakattam (section 36, D96–D100) and
## Pachisi (section 42, D120–D124). Stateless: every function takes the
## lobby (OnlineLobby) and works on its players, rooms and outgoing messages, so the
## two-player games keep their own simpler code.
##
## A room plays one game ("ludo", "snakes" or "dayakattam") and one variant: Ludo's length
## ("classic" or "quick", sent as "length"), the Snakes board ("classic" or "paramapadham",
## sent as "board"); Dayakattam has none. Ludo and Dayakattam play alike (a throw, then a
## token to move); Dayakattam's throw is two stick dice, sent with the sticks' faces.
## Pachisi is played as Partners or Alone ("partners" or "alone", sent as "mode"), and quick
## match keeps the two apart. Its throw is six cowries, sent with how many fell mouth up, and
## a player may "pass" instead of moving. In Partners all four colours play: an "empty" seat
## (sent to the phones as "partner") is played by whoever plays its partner, so two people
## can each play a team, and each team needs a seat that isn't empty. A Partners quick match
## seats two people red and yellow, one on each team, or four in the order they come. If
## someone leaves Partners and nobody is left on their team, the other team wins; with a
## teammate still here, a computer plays on for them. Pachisi's colours are 0 red, 1 yellow,
## 2 green, 3 black. Every room has a seat per colour (0 red, 1 green, 2 yellow, 3 blue): "person" (a peer,
## or open while waiting), "computer" or "empty".
## - Private rooms: the host sets the seats when creating ({"seats": ["you", "friend",
##   "computer", "empty"]}) and may change any seat nobody sits in ("seat"). Friends join
##   with the code and take the open seats in colour order. The game starts when the last
##   open seat is taken, or when the host sends "begin" with no seat open.
## - Quick match ("search" with "players" 2 or 4, and the variant) gathers people in a
##   public room of the same game and variant: two players sit red and yellow, four sit in
##   the order they come. If a 4-player room doesn't fill, anyone in it may "fill" the open
##   seats with computers or leave them empty (D85).
##
## The server rolls every die (D83): "roll" from the player to move. In Ludo a "move" with a
## token follows, and a roll that leaves one choice (one token, or all of them on one
## square) is played at once; in Snakes and Ladders the roll is the whole move. Computers
## act on the server, one step every BOT_MS, so everyone can follow. Once every person still
## here has finished, the computers' race is played out at once. Leaving a 3- or 4-player
## game hands your seat to a computer; in a 2-player game the other player wins. Time-outs:
## the first plays the turn for you and warns, the second counts as leaving. A rematch
## starts when every person still in the room asks.

const L := preload("res://games/ludo/ludo_rules.gd")
const S := preload("res://games/snakes/snakes_rules.gd")
const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const P := preload("res://games/pachisi/pachisi_rules.gd")

const GAMES := ["ludo", "snakes", "dayakattam", "pachisi"]
const BOT_MS := 1200  ## Between a computer's steps (roll, move), so the dice can be followed.
const QUICK_MS := 300  ## Pachisi Partners once every person has finished: the computers race on.
const KINDS := ["you", "friend", "computer", "empty"]
const DEFAULT_SEATS := ["you", "empty", "friend", "empty"]
const OVER := "over"  ## The finished phase, the same in both games' rules.


static func is_race(room: Dictionary) -> bool:
	return str(room.get("game", "")) in GAMES


static func _snakes(room: Dictionary) -> bool:
	return str(room.get("game", "")) == "snakes"


static func _dayakattam(room: Dictionary) -> bool:
	return str(room.get("game", "")) == "dayakattam"


static func _pachisi(room: Dictionary) -> bool:
	return str(room.get("game", "")) == "pachisi"


static func _partners(room: Dictionary) -> bool:
	return _pachisi(room) and str(room.get("variant", "")) == "partners"


## The rules of a token game (Ludo, Dayakattam or Pachisi): all have roll, legal_moves and move.
static func _rules(room: Dictionary) -> Script:
	if _pachisi(room):
		return P
	return D if _dayakattam(room) else L


## The computer for a token game.
static func _ai(lb: Object, room: Dictionary) -> Object:
	if _pachisi(room):
		return lb.pachisi_ai
	return lb.dayakattam_ai if _dayakattam(room) else lb.ludo_ai


## Who plays colour `c`: its own seat, or in Pachisi Partners an empty seat's partner.
static func _kind(room: Dictionary, c: int) -> String:
	if _partners(room) and room["seats"][c] == "empty":
		return str(room["seats"][P.partner(c)])
	return str(room["seats"][c])


## The peer playing colour `c` (0 for none), with an empty Partners seat played by its partner's.
static func _peer(room: Dictionary, c: int) -> int:
	if _partners(room) and room["seats"][c] == "empty":
		return int(room["peers"][P.partner(c)])
	return int(room["peers"][c])


## Pachisi Partners: whether a team would have no seat that plays (both empty).
static func _team_missing(kinds: Array) -> bool:
	for team in 2:
		if str(kinds[team]) == "empty" and str(kinds[team + 2]) == "empty":
			return true
	return false


# ---------- Rooms ----------

static func create(lb: Object, peer: int, msg: Dictionary, now: int) -> void:
	lb._leave(peer, now)
	lb._cancel_search(peer)
	var wanted: Array = msg.get("seats") if msg.get("seats") is Array else []
	var room := _new_room(lb, true, msg)
	if wanted.size() != L.COLOURS or wanted.count("you") != 1 or wanted.any(func(k: Variant) -> bool: return str(k) not in KINDS) \
			or (_partners(room) and _team_missing(wanted)):
		wanted = ["you", "friend", "empty", "empty"] if _partners(room) else DEFAULT_SEATS
	for c in L.COLOURS:
		var k := str(wanted[c])
		room["seats"][c] = "person" if k == "you" or k == "friend" else k
	_sit(lb, room, peer, wanted.find("you"))
	room["host"] = peer
	_send_room(lb, room)


static func join(lb: Object, peer: int, room: Dictionary, now: int) -> void:
	if lb.players[peer]["room"] == room["code"]:
		_send_room(lb, room)
		return
	if not room["private"] or room["status"] != "waiting" or _open_seat(room) < 0:
		lb._send(peer, {"t": "error", "code": "room_full"})
		return
	lb._leave(peer, now)
	lb._cancel_search(peer)
	_sit(lb, room, peer, _open_seat(room))
	if _open_seat(room) < 0 and _filled(room) >= 2:
		_begin(lb, room, now)
	else:
		_send_room(lb, room)


## The host changes a seat nobody sits in: "friend", "computer" or "empty".
static func set_seat(lb: Object, peer: int, msg: Dictionary) -> void:
	var room: Dictionary = lb._room_of(peer)
	var c := int(msg.get("colour", -1))
	var kind := str(msg.get("kind", ""))
	if not is_race(room) or room["host"] != peer or room["status"] != "waiting" or c < 0 or c >= L.COLOURS \
			or kind not in ["friend", "computer", "empty"] or room["peers"][c] != 0:
		lb._send(peer, {"t": "error", "code": "no_seat"})
		return
	if _partners(room) and kind == "empty" and room["seats"][P.partner(c)] == "empty":
		lb._send(peer, {"t": "error", "code": "no_seat"})  # Each team needs a seat that plays.
		return
	room["seats"][c] = "person" if kind == "friend" else kind
	_send_room(lb, room)


## The host starts once no seat is open.
static func begin(lb: Object, peer: int, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	if not is_race(room) or room["host"] != peer or room["status"] != "waiting" or _open_seat(room) >= 0 or _filled(room) < 2:
		lb._send(peer, {"t": "error", "code": "cannot_begin"})
		return
	_begin(lb, room, now)


static func search(lb: Object, peer: int, msg: Dictionary, now: int) -> void:
	lb._leave(peer, now)
	lb._cancel_search(peer)
	var size := 4 if int(msg.get("players", 2)) == 4 else 2
	var game := _game_of(msg)
	var key := "%s:%d:%s" % [game, size, _variant_of(game, msg)]
	for code: String in lb.rooms:
		var room: Dictionary = lb.rooms[code]
		if is_race(room) and not room["private"] and room["status"] == "waiting" and room["match"] == key and _open_seat(room) >= 0:
			_sit(lb, room, peer, _open_seat(room))
			if _open_seat(room) < 0:
				_begin(lb, room, now)
			else:
				_send_room(lb, room)
			return
	var room := _new_room(lb, false, msg)
	room["match"] = key
	var two := [0, 1] if _partners(room) else [0, 2]  # Partners: one person on each team.
	for c: int in (two if size == 2 else [0, 1, 2, 3]):
		room["seats"][c] = "person"
	_sit(lb, room, peer, 0)
	_send_room(lb, room)


## A quick-match room that didn't fill: start now, the open seats given to computers or left empty.
static func fill(lb: Object, peer: int, with: String, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	if not is_race(room) or room["private"] or room["status"] != "waiting" or with not in ["computer", "empty"]:
		lb._send(peer, {"t": "error", "code": "cannot_fill"})
		return
	if with == "empty" and room["players"].size() < 2:
		lb._send(peer, {"t": "error", "code": "too_few"})
		return
	for c in L.COLOURS:
		if room["seats"][c] == "person" and room["peers"][c] == 0:
			room["seats"][c] = with
	_begin(lb, room, now)


static func leave(lb: Object, peer: int, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	if room.is_empty():
		return
	match str(room["status"]):
		"waiting":
			if room["private"] and room["host"] == peer:
				for p: int in room["players"]:
					lb.players[p]["room"] = ""
					if p != peer:
						lb._send(p, {"t": "room_closed"})
				lb.rooms.erase(room["code"])
				return
			_unseat(lb, room, peer)
			if room["players"].is_empty():
				lb.rooms.erase(room["code"])
			else:
				_send_room(lb, room)
		"playing":
			_drop(lb, room, room["peers"].find(peer), "left", now)
		_:
			var c: int = room["peers"].find(peer)
			_unseat(lb, room, peer)
			if room["players"].is_empty():
				lb.rooms.erase(room["code"])
				return
			_broadcast(lb, room, {"t": "opponent_left", "colour": c})
			_check_rematch(lb, room, now)


static func disconnected(lb: Object, peer: int, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	var c: int = room["peers"].find(peer)
	if room["status"] == "playing" and c >= 0:
		room["away"][peer] = now
		_broadcast(lb, room, {"t": "opponent_away", "colour": c, "seconds": OnlineLobby.RECONNECT_MS / 1000}, peer)
		return
	leave(lb, peer, now)
	lb._forget(peer)


## Same player, new connection (`old` was their peer): back into their seat.
static func reconnect(lb: Object, room: Dictionary, old: int, peer: int, now: int) -> void:
	var i: int = room["players"].find(old)
	if i >= 0:
		room["players"][i] = peer
	var c: int = room["peers"].find(old)
	if c >= 0:
		room["peers"][c] = peer
	if room["host"] == old:
		room["host"] = peer
	room["timeouts"][peer] = room["timeouts"].get(old, 0)
	room["timeouts"].erase(old)
	var was_away: bool = room["away"].erase(old)
	if room["rematch"].has(old):
		room["rematch"][room["rematch"].find(old)] = peer
	match str(room["status"]):
		"playing":
			lb._send(peer, _start_msg(lb, room, peer, now))
			if was_away:
				_broadcast(lb, room, {"t": "opponent_back", "colour": c}, peer)
		"waiting":
			_send_room(lb, room)


# ---------- Playing ----------

static func roll(lb: Object, peer: int, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	if _may_act(lb, room, peer, L.ROLL, now):
		_roll(lb, room, now)


## Pachisi only: decline the throw instead of moving.
static func pass_move(lb: Object, peer: int, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	if not _pachisi(room):
		lb._send(peer, {"t": "error", "code": "not_playing"})
		return
	if _may_act(lb, room, peer, L.MOVE, now):
		_pass(lb, room, now)


## Ludo and Dayakattam: the token to move with the throw.
static func move(lb: Object, peer: int, m: Variant, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	if _snakes(room):
		_sync(lb, room, peer, now)  # Nothing to choose: the roll was the move.
		return
	if not _may_act(lb, room, peer, L.MOVE, now):
		return
	if not (m is int or m is float) or not _rules(room).legal_moves(room["state"]).has(int(m)):
		_sync(lb, room, peer, now)
		return
	_move(lb, room, int(m), now)


static func resign(lb: Object, peer: int, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	if is_race(room) and room["status"] == "playing" and room["peers"].has(peer):
		_drop(lb, room, room["peers"].find(peer), "resign", now)


static func rematch(lb: Object, peer: int, now: int) -> void:
	var room: Dictionary = lb._room_of(peer)
	if not is_race(room) or room["status"] != "finished":
		lb._send(peer, {"t": "error", "code": "no_rematch"})
		return
	if not room["rematch"].has(peer):
		room["rematch"].append(peer)
	_broadcast(lb, room, {"t": "rematch_offer", "colour": room["peers"].find(peer)}, peer)
	_check_rematch(lb, room, now)


## Called about four times a second: computers' steps, time-outs, players who never came back.
static func tick(lb: Object, room: Dictionary, now: int) -> void:
	if room["status"] != "playing":
		return
	for peer: int in room["away"].keys():
		if now - int(room["away"][peer]) >= OnlineLobby.RECONNECT_MS:
			room["away"].erase(peer)
			_drop(lb, room, room["peers"].find(peer), "away", now)
			lb._forget(peer)
			return  # The room may be gone; the rest waits for the next tick.
	if int(room["bot_at"]) > 0 and now >= int(room["bot_at"]):
		_bot_step(lb, room, now)
	elif int(room["deadline"]) > 0 and now >= int(room["deadline"]):
		_timeout(lb, room, now)


static func _begin(lb: Object, room: Dictionary, now: int) -> void:
	var seats := []
	var playing := []
	for c in L.COLOURS:
		seats.append(room["seats"][c] != "empty" or _partners(room))  # Partners: all four play.
		if seats[c]:
			playing.append(c)
	var first: int = playing[lb._rng.randi() % playing.size()]  # Drawn at random each game.
	if _snakes(room):
		room["state"] = S.new_game(room["variant"], seats, first)
	elif _dayakattam(room):
		room["state"] = D.new_game(seats, first)
	elif _pachisi(room):
		room["state"] = P.new_game(_partners(room), seats, first)
	else:
		room["state"] = L.new_game(seats, 2 if room["variant"] == "quick" else 4, first)
	room["status"] = "playing"
	room["timeouts"] = {}
	for p: int in room["players"]:
		room["timeouts"][p] = 0
	room["away"] = {}
	room["rematch"] = []
	_schedule(room, now)
	for p: int in room["players"]:
		lb._send(p, _start_msg(lb, room, p, now))


static func _may_act(lb: Object, room: Dictionary, peer: int, phase: String, now: int) -> bool:
	if not is_race(room) or room["status"] != "playing":
		lb._send(peer, {"t": "error", "code": "not_playing"})
		return false
	var s: Variant = room["state"]
	if _peer(room, s.turn) != peer or s.phase != phase:
		_sync(lb, room, peer, now)
		return false
	return true


static func _roll(lb: Object, room: Dictionary, now: int) -> void:
	var s: Variant = room["state"]
	var colour: int = s.turn
	if _dayakattam(room):
		var a: int = lb._rng.randi_range(0, 3)
		var b: int = lb._rng.randi_range(0, 3)
		var throw := D.throw_value(a, b)
		_after(lb, room, {"t": "rolled", "colour": colour, "value": throw, "sticks": [a, b], "result": D.roll(s, throw)}, now)
		return
	if _pachisi(room):
		var up := 0
		for k in 6:
			up += lb._rng.randi_range(0, 1)
		var value := P.shells_value(up)
		_after(lb, room, {"t": "rolled", "colour": colour, "value": value, "up": up, "result": P.roll(s, value)}, now)
		return
	var value: int = lb._rng.randi_range(1, 6)
	if _snakes(room):
		var what := S.roll(s, value)
		_after(lb, room, {"t": "rolled", "colour": colour, "value": value, "result": what["result"], "move": what}, now)
	else:
		_after(lb, room, {"t": "rolled", "colour": colour, "value": value, "result": L.roll(s, value)}, now)


static func _move(lb: Object, room: Dictionary, token: int, now: int) -> void:
	var s: Variant = room["state"]
	var colour: int = s.turn
	var what: Dictionary = _rules(room).move(s, token)
	_after(lb, room, {"t": "moved", "colour": colour, "m": token, "captured": what["captured"], "home": what["home"]}, now)


## Pachisi: the player to move declines the throw (a grace still throws again).
static func _pass(lb: Object, room: Dictionary, now: int) -> void:
	var s: P.State = room["state"]
	var colour := s.turn
	var again := P.pass_throw(s)
	_after(lb, room, {"t": "passed", "colour": colour, "again": again}, now)


## After a roll or a move: tell everyone, then end the game, play out the computers' race,
## or (Ludo) play a move that is the only choice.
static func _after(lb: Object, room: Dictionary, msg: Dictionary, now: int) -> void:
	var s: Variant = room["state"]
	_schedule(room, now)
	msg["state"] = _dict(room)
	msg["turn_ms"] = _turn_ms(room, now)
	_broadcast(lb, room, msg)
	if s.phase == OVER:
		_end(lb, room, "finished")
	elif _people_done(room) and not _partners(room):  # Partners: the team's result is still to come.
		_play_out(lb, room)
		_end(lb, room, "finished")
	elif not _snakes(room) and s.phase == L.MOVE and _kind(room, s.turn) == "person" and _single_choice(room):
		_move(lb, room, _rules(room).legal_moves(s)[0], now)


static func _schedule(room: Dictionary, now: int) -> void:
	var s: Variant = room["state"]
	room["deadline"] = 0
	room["bot_at"] = 0
	if s.phase == OVER:
		return
	if _kind(room, s.turn) == "person":
		room["deadline"] = now + OnlineLobby.TURN_MS
	else:
		room["bot_at"] = now + (QUICK_MS if _partners(room) and _people_done(room) else BOT_MS)


static func _bot_step(lb: Object, room: Dictionary, now: int) -> void:
	var s: Variant = room["state"]
	if s.phase == L.ROLL:
		_roll(lb, room, now)
		return
	var t: int = _ai(lb, room).choose_token(s, room["level"])
	if _pachisi(room) and t == PachisiOpponent.PASS:
		_pass(lb, room, now)
	else:
		_move(lb, room, t, now)


## The first time-out plays the turn for them and warns; the second counts as leaving.
static func _timeout(lb: Object, room: Dictionary, now: int) -> void:
	var s: Variant = room["state"]
	var colour: int = s.turn
	var peer: int = _peer(room, colour)
	room["timeouts"][peer] = int(room["timeouts"].get(peer, 0)) + 1
	if room["timeouts"][peer] >= 2:
		_drop(lb, room, room["peers"].find(peer), "timeout", now)
		return
	_broadcast(lb, room, {"t": "timeout", "colour": colour})
	if s.phase == L.ROLL:
		_roll(lb, room, now)
	if not _snakes(room) and room["status"] == "playing" and room["state"] == s and s.turn == colour and s.phase == L.MOVE:
		var moves: PackedInt32Array = _rules(room).legal_moves(s)
		_move(lb, room, moves[lb._rng.randi_range(0, moves.size() - 1)], now)


## A person stops playing (left, lost connection and stayed "away", timed out twice,
## resigned). In a 2-player game the other
## wins; otherwise a computer takes over their seat. Someone who left is out of the room;
## someone who timed out or resigned stays in a finished 2-player room for a rematch.
static func _drop(lb: Object, room: Dictionary, colour: int, reason: String, now: int) -> void:
	if colour < 0:
		return
	var s: Variant = room["state"]
	var peer: int = room["peers"][colour]
	var players := _players(room)
	var gone := reason in ["left", "away"]
	var unheard: bool = reason == "away" or room["away"].has(peer)  # They can't be told now.
	if _partners(room) and not _teammate_here(room, colour):  # Nobody left on the team: the other team wins.
		if gone:
			_unseat(lb, room, peer)
		s.team_won = 1 - P.team(colour)
		s.phase = OVER
		var ended := _end(lb, room, reason, colour)
		if reason == "away":
			lb._remember(peer, ended)
		if room["players"].is_empty():
			lb.rooms.erase(room["code"])
		return
	if s.places.has(colour):  # Already finished: nothing to hand over.
		_unseat(lb, room, peer)
		_broadcast(lb, room, {"t": "opponent_left", "colour": colour})
	elif players.size() == 2:
		if gone:
			_unseat(lb, room, peer)
		var other: int = players[0] if players[0] != colour else players[1]
		s.places = [other, colour]
		s.phase = OVER
		var over := _end(lb, room, reason)
		if reason == "away":
			lb._remember(peer, over)
		if room["players"].is_empty():
			lb.rooms.erase(room["code"])
		return
	else:
		room["seats"][colour] = "computer"
		if not room["left"].has(colour):
			room["left"].append(colour)
		_unseat(lb, room, peer)
		var out := {"t": "out", "colour": colour, "reason": reason}
		if unheard:
			lb._remember(peer, out)
		elif reason != "left" and lb.players.has(peer):
			lb._send(peer, out)
		_broadcast(lb, room, {"t": "taken_over", "colour": colour, "reason": reason})
	if room["players"].is_empty():
		lb.rooms.erase(room["code"])
	elif _people_done(room):
		_play_out(lb, room)
		_end(lb, room, "finished")
	elif _kind(room, s.turn) != "person" or s.turn == colour:
		_schedule(room, now)  # A computer plays this turn now.


## Pachisi Partners: another person still plays on `colour`'s team.
static func _teammate_here(room: Dictionary, colour: int) -> bool:
	var other := P.partner(colour)
	return room["seats"][other] == "person" and int(room["peers"][other]) != 0 and room["peers"][other] != room["peers"][colour]


## `gone`: in Pachisi Partners, the colour whose player left and lost the game for their team.
static func _end(lb: Object, room: Dictionary, reason: String, gone := -1) -> Dictionary:
	var s: Variant = room["state"]
	room["status"] = "finished"
	room["deadline"] = 0
	room["bot_at"] = 0
	var winner: int = s.places[0] if not s.places.is_empty() else -1
	var msg := {"t": "end", "reason": reason, "winner": winner, "places": s.places.duplicate(), "state": _dict(room)}
	if _pachisi(room):
		msg["winner"] = P.winner(s)
		msg["team_won"] = s.team_won
		if gone >= 0:
			msg["gone"] = gone
	for p: int in room["away"]:
		lb._remember(p, msg)
	room["away"] = {}
	_broadcast(lb, room, msg)
	return msg


static func _check_rematch(lb: Object, room: Dictionary, now: int) -> void:
	if room["rematch"].is_empty() or room["rematch"].size() < room["players"].size():
		return
	for c in L.COLOURS:  # A computer plays for anyone who has gone.
		if room["seats"][c] == "person" and room["peers"][c] == 0:
			room["seats"][c] = "computer"
			if not room["left"].has(c):
				room["left"].append(c)
	_begin(lb, room, now)


## The race is down to computers: every person still here has finished (and there is one).
static func _people_done(room: Dictionary) -> bool:
	var s: Variant = room["state"]
	var any := false
	for c in L.COLOURS:
		if s.seats[c] and _kind(room, c) == "person" and _peer(room, c) != 0:
			any = true
			if not s.places.has(c):
				return false
	return any


static func _play_out(lb: Object, room: Dictionary) -> void:
	var s: Variant = room["state"]
	var guard := 0
	while s.phase != OVER and guard < 20000:
		guard += 1
		if _snakes(room):
			S.roll(s, lb._rng.randi_range(1, 6))
		elif s.phase == L.ROLL:
			var value: int = lb._rng.randi_range(1, 6)
			if _dayakattam(room):
				value = D.throw_value(lb._rng.randi_range(0, 3), lb._rng.randi_range(0, 3))
			elif _pachisi(room):
				var up := 0
				for k in 6:
					up += lb._rng.randi_range(0, 1)
				value = P.shells_value(up)
			_rules(room).roll(s, value)
		else:
			_rules(room).move(s, _ai(lb, room).choose_token(s, "easy"))


static func _single_choice(room: Dictionary) -> bool:
	var s: Variant = room["state"]
	var moves: PackedInt32Array = _rules(room).legal_moves(s)
	if moves.is_empty():
		return false
	for t in moves:
		if s.tokens[s.turn][t] != s.tokens[s.turn][moves[0]]:
			return false
	if _pachisi(room):  # Not from a castle on the loop, where the player might rather wait.
		var pos: int = s.tokens[s.turn][moves[0]]
		if pos >= P.TIP and pos <= P.BACK and P.is_castle(P.cell(s.turn, pos)):
			return false
	return true


# ---------- Per game ----------

static func _game_of(msg: Dictionary) -> String:
	var g := str(msg.get("game", "ludo"))
	return g if g in GAMES else "ludo"


## Ludo's length ("classic" or "quick") or the Snakes board ("classic" or "paramapadham").
static func _variant_of(game: String, msg: Dictionary) -> String:
	if game == "pachisi":
		return "alone" if str(msg.get("mode", "")) == "alone" else "partners"
	if game == "dayakattam":
		return "classic"  # One way to play.
	if game == "snakes":
		return S.PARAMAPADHAM if str(msg.get("board", "")) == S.PARAMAPADHAM else S.CLASSIC
	return "quick" if str(msg.get("length", "")) == "quick" else "classic"


## The variant as the phones read it: {"length": …} for Ludo, {"board": …} for Snakes.
static func _variant_fields(room: Dictionary) -> Dictionary:
	if _pachisi(room):
		return {"mode": room["variant"]}
	if _dayakattam(room):
		return {}
	return {"board": room["variant"]} if _snakes(room) else {"length": room["variant"]}


static func _players(room: Dictionary) -> Array:
	var out := []
	for c in L.COLOURS:
		if room["state"].seats[c]:
			out.append(c)
	return out


static func _dict(room: Dictionary) -> Dictionary:
	if _pachisi(room):
		return P.to_dict(room["state"])
	if _dayakattam(room):
		return D.to_dict(room["state"])
	return S.to_dict(room["state"]) if _snakes(room) else L.to_dict(room["state"])


# ---------- Helpers ----------

static func _new_room(lb: Object, private: bool, msg: Dictionary) -> Dictionary:
	var code: String = lb._new_code()
	var level := str(msg.get("level", "medium"))
	var game := _game_of(msg)
	var room := {
		"code": code, "game": game, "private": private, "status": "waiting", "host": 0,
		"seats": ["empty", "empty", "empty", "empty"], "peers": [0, 0, 0, 0], "players": [],
		"variant": _variant_of(game, msg), "level": level if level in ["easy", "medium", "hard"] else "medium",
		"match": "", "state": null, "deadline": 0, "bot_at": 0,
		"timeouts": {}, "away": {}, "rematch": [], "left": [],
	}
	lb.rooms[code] = room
	return room


static func _sit(lb: Object, room: Dictionary, peer: int, colour: int) -> void:
	room["seats"][colour] = "person"
	room["peers"][colour] = peer
	room["players"].append(peer)
	lb.players[peer]["room"] = room["code"]


static func _unseat(lb: Object, room: Dictionary, peer: int) -> void:
	if peer == 0:
		return
	var c: int = room["peers"].find(peer)
	if c >= 0:
		room["peers"][c] = 0
	room["players"].erase(peer)
	room["rematch"].erase(peer)
	room["away"].erase(peer)
	room["timeouts"].erase(peer)
	if lb.players.has(peer):
		lb.players[peer]["room"] = ""


static func _open_seat(room: Dictionary) -> int:
	for c in L.COLOURS:
		if room["seats"][c] == "person" and room["peers"][c] == 0:
			return c
	return -1


static func _filled(room: Dictionary) -> int:
	return (room["seats"] as Array).filter(func(k: String) -> bool: return k != "empty").size()


static func _turn_ms(room: Dictionary, now: int) -> int:
	return maxi(0, int(room["deadline"]) - now) if int(room["deadline"]) > 0 else 0


## Each seat as the phones show it: a person (name, avatar, colour), open, a computer
## (`took_over` when it plays for someone who left), empty, or gone (finished and left).
static func _seat_list(lb: Object, room: Dictionary) -> Array:
	var out := []
	for c in L.COLOURS:
		match str(room["seats"][c]):
			"person":
				var peer: int = room["peers"][c]
				if peer != 0 and lb.players.has(peer):
					var info: Dictionary = lb._public(peer)
					info["kind"] = "person"
					out.append(info)
				else:
					out.append({"kind": "open" if room["status"] == "waiting" else "gone"})
			"computer":
				out.append({"kind": "computer", "took_over": room["left"].has(c)})
			_:
				out.append({"kind": "partner" if _partners(room) else "empty"})
	return out


static func _send_room(lb: Object, room: Dictionary) -> void:
	for p: int in room["players"]:
		var msg := {
			"t": "room", "code": room["code"], "game": room["game"], "status": room["status"], "private": room["private"],
			"host": room["peers"].find(room["host"]), "you": room["peers"].find(p), "seats": _seat_list(lb, room),
			"level": room["level"], "match": room["match"],
		}
		msg.merge(_variant_fields(room))
		lb._send(p, msg)


static func _start_msg(lb: Object, room: Dictionary, peer: int, now: int) -> Dictionary:
	var msg := {
		"t": "start", "code": room["code"], "game": room["game"], "private": room["private"], "you": room["peers"].find(peer),
		"seats": _seat_list(lb, room), "level": room["level"], "state": _dict(room), "turn_ms": _turn_ms(room, now),
	}
	msg.merge(_variant_fields(room))
	return msg


static func _sync(lb: Object, room: Dictionary, peer: int, now: int) -> void:
	lb._send(peer, {"t": "sync", "state": _dict(room), "turn_ms": _turn_ms(room, now)})


## To everyone in the room (but `except`).
static func _broadcast(lb: Object, room: Dictionary, msg: Dictionary, except := 0) -> void:
	for p: int in room["players"]:
		if p != except and lb.players.has(p):
			lb._send(p, msg)
