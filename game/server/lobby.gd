class_name OnlineLobby
extends RefCounted
## All online-play logic, with no networking: players, private rooms, quick match,
## moves checked against the rules, chat relay, turn timer, rematch, disconnects.
## Every handler returns the messages to send as [[peer_id, message], ...], which keeps
## this class testable without sockets (tests/test_online_lobby.gd).
##
## Decisions: server checks every move (D17); chat is preset phrases and emotes only,
## sent as ids (D29); 45-second turns, first time-out plays a random move and warns,
## second forfeits (D51); names filtered (D50); empty quick match is handled on the
## phone by offering the computer after 20 seconds (D5).
##
## Several games share the lobby: each room plays one game ("aadupuli", "baghchal",
## "kalah", "pallanguzhi", "oware", "fourinrow", "reversi", "checkers" (English rules),
## "checkers_intl" (International), "morris" (Nine Men's Morris), "fanorona", "dots3" or
## "dots5" (Dots and Boxes on 3 x 3 or 5 x 5 boxes); old clients send none and get Tiger & Goat).
## Sides are "tigers" and "goats" in the tiger games (Tiger & Goat, Bagh-Chal), "first"
## and "second" in the others (who moves first; a rematch swaps them, so the start
## alternates). Quick match pairs the same game only. In Reversi a player with no legal
## move passes at once: the server plays the pass for them (a "moved" with m = PASS).
## A Checkers move is its path, a list of squares ([from, landing, landing...]); every
## other game's move is a number. Each Checkers rule set is its own game here, so quick
## match never pairs English with International. An Oware game that ends on a repeated
## position, or with no move that can feed an empty row, ends with reason "repeat" or
## "stuck" (each side keeps its own seeds) instead of "seeds". A Nine Men's Morris move
## is one number holding the stone's start, its point and the stone taken (MorrisRules
## encode); the game ends with the rules' reason: "pieces", "blocked", "repeat", "quiet".
## A Dots and Boxes move is a line's number (DotsRules); closing a box keeps the turn, so
## the same side can send several moves in a row, each with a fresh 45 seconds. Each board
## size is its own game, so quick match never pairs 3 x 3 with 5 x 5. The game ends when
## the last line is drawn, with reason "boxes".
## A Fanorona move is one step (FanoronaRules encode), or STOP to end a chain of captures:
## the turn stays with a side while its stone can capture again, each step with a fresh 45
## seconds. Running out of time in the middle of a chain ends the turn where it stands
## ("timeout" then has "chain": true) instead of playing a random step. The game ends with
## the rules' reason: "pieces", "blocked", "repeat", "quiet".
## Hnefatafl is played on two boards, "hnefatafl7" and "hnefatafl11", matched apart like
## Dots and Boxes. "first" is the attackers, who always move first, and "second" the king's
## side; a rematch swaps them. A move is one number (HnefataflRules encode). A move played
## for a side whose time ran out never repeats a position a third time if it can help it,
## as that loses for the king's side. The game ends with the rules' reason: "escaped",
## "fort", "king", "ring", "blocked", "repeat", "quiet".
##
## The race games, Ludo ("ludo"), Snakes and Ladders ("snakes", with Paramapadham as its
## second board), Dayakattam ("dayakattam") and Pachisi ("pachisi"), seat two to four with dice rolled here: their rooms live in
## server/race_lobby.gd, which the entry points below hand them to.
##
## A player who loses connection has a minute to come back with their token: "welcome" then
## says "resumed": true and what they need follows ("start" with the game as it is now).
## Not back in time, the game ends with reason "away". An "end" (or a race game's "out")
## that went out while they were gone is kept for them and sent on their next "hello".
## "resumed": false means nothing is left of what they were doing. "hello" with "leave":
## true gives up the old seat: they left the game while they had no connection.

const R := preload("res://games/aadupuli/rules/aadupuli_rules.gd")
const S := preload("res://games/sowing/sowing_rules.gd")
const F := preload("res://games/fourinrow/four_rules.gd")
const V := preload("res://games/reversi/reversi_rules.gd")
const K := preload("res://games/checkers/checkers_rules.gd")
const N := preload("res://games/morris/morris_rules.gd")
const D := preload("res://games/dots/dots_rules.gd")
const Fan := preload("res://games/fanorona/fanorona_rules.gd")
const Taf := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const Race := preload("res://server/race_lobby.gd")
const GAMES := ["aadupuli", "baghchal", "kalah", "pallanguzhi", "oware", "fourinrow", "reversi", "checkers", "checkers_intl", "morris", "fanorona", "dots3", "dots5", "hnefatafl7", "hnefatafl11", "ludo", "snakes", "dayakattam", "pachisi"]
const CHECKERS_GAMES := ["checkers", "checkers_intl"]
const DOTS_GAMES := ["dots3", "dots5"]  ## Dots and Boxes, one game per board size.
const TAFL_GAMES := ["hnefatafl7", "hnefatafl11"]  ## Hnefatafl, one game per board size.
const TIGER_GAMES := ["aadupuli", "baghchal"]  ## Played on the tiger rules, each on its own board.

const PROTOCOL := 1
const TURN_MS := 45000
const RECONNECT_MS := 60000
const MISSED_MS := 3600000  ## How long a missed result is kept for a player who may come back.
const CODE_LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # No 0/O or 1/I to misread.
const CHAT_IDS := 14  ## Phrases and emotes are numbered 0..13 on the phone (shell/online_chat.gd).

var players := {}  ## peer -> {name, avatar, colour, token, room, chat_at}
var rooms := {}  ## code -> room Dictionary
var queue: Array = []  ## [{peer, side, game}] waiting for quick match
var tokens := {}  ## token -> peer, for reconnecting
var missed := {}  ## token -> {msg, at}: how a game ended while that player had no connection
var ludo_ai: LudoOpponent  ## Plays the computer seats in Ludo rooms.
var dayakattam_ai: DayakattamOpponent  ## And in Dayakattam rooms.
var pachisi_ai: PachisiOpponent  ## And in Pachisi rooms.
var _rng := RandomNumberGenerator.new()
var _out: Array = []
var _now := 0


func _init(seed_value := 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	ludo_ai = LudoOpponent.new(seed_value)
	dayakattam_ai = DayakattamOpponent.new(seed_value)
	pachisi_ai = PachisiOpponent.new(seed_value)


# ---------- Entry points ----------

func handle(peer: int, msg: Dictionary, now: int) -> Array:
	_out = []
	_now = now
	var t := str(msg.get("t", ""))
	if t == "ping":  # The phone checking that the line is alive.
		_send(peer, {"t": "pong"})
		return _out
	if t != "hello" and not players.has(peer):
		_send(peer, {"t": "error", "code": "no_hello"})
		return _out
	match t:
		"hello": _hello(peer, msg, now)
		"create":
			if _game_of(msg) in Race.GAMES:
				Race.create(self, peer, msg, now)
			else:
				_create(peer, str(msg.get("side", "random")), _game_of(msg))
		"join": _join(peer, str(msg.get("code", "")).to_upper().strip_edges(), now)
		"search":
			if _game_of(msg) in Race.GAMES:
				Race.search(self, peer, msg, now)
			else:
				_search(peer, str(msg.get("side", "any")), _game_of(msg), now)
		"cancel": _cancel(peer, now)
		"leave": _leave(peer, now)
		"move":
			if Race.is_race(_room_of(peer)):
				Race.move(self, peer, msg.get("m", -1), now)
			else:
				_move(peer, msg.get("m", -1), now)
		"roll": Race.roll(self, peer, now)
		"pass": Race.pass_move(self, peer, now)
		"seat": Race.set_seat(self, peer, msg)
		"begin": Race.begin(self, peer, now)
		"fill": Race.fill(self, peer, str(msg.get("with", "")), now)
		"chat": _chat(peer, int(msg.get("id", -1)), now)
		"resign":
			if Race.is_race(_room_of(peer)):
				Race.resign(self, peer, now)
			else:
				_resign(peer)
		"rematch":
			if Race.is_race(_room_of(peer)):
				Race.rematch(self, peer, now)
			else:
				_rematch(peer, now)
		_: _send(peer, {"t": "error", "code": "unknown"})
	return _out


func disconnected(peer: int, now: int) -> Array:
	_out = []
	_now = now
	_cancel_search(peer)
	var room := _room_of(peer)
	if room.is_empty():
		_forget(peer)
		return _out
	if Race.is_race(room):
		Race.disconnected(self, peer, now)
		return _out
	if room["status"] == "playing":
		room["away"][peer] = now
		_send(_opponent(room, peer), {"t": "opponent_away", "seconds": RECONNECT_MS / 1000})
	else:
		_leave(peer, now)
		_forget(peer)
	return _out


## Called a few times a second: turn time-outs, players who never came back, and the
## computers in the race-game rooms (Ludo, Snakes and Ladders).
func tick(now: int) -> Array:
	_out = []
	_now = now
	for token: String in missed.keys():
		if now - int(missed[token]["at"]) >= MISSED_MS:
			missed.erase(token)
	for code: String in rooms.keys():
		if not rooms.has(code):
			continue  # Closed while this tick ran.
		var room: Dictionary = rooms[code]
		if Race.is_race(room):
			Race.tick(self, room, now)
			continue
		if room["status"] != "playing":
			continue
		for peer: int in room["away"].keys():
			if now - int(room["away"][peer]) >= RECONNECT_MS:
				_end(room, _side_of(room, _opponent(room, peer)), "away")
				_leave(peer, now)
				_forget(peer)
				break
		if room["status"] == "playing" and now >= int(room["deadline"]):
			_timeout(room, now)
	return _out


# ---------- Players ----------

func _hello(peer: int, msg: Dictionary, now: int) -> void:
	if int(msg.get("v", 0)) != PROTOCOL:
		_send(peer, {"t": "error", "code": "update_needed"})
		return
	var token := str(msg.get("token", ""))
	var gave_up := bool(msg.get("leave", false))
	if token != "" and tokens.has(token) and tokens[token] != peer:
		var old := int(tokens[token])
		if not gave_up:
			_reconnect(peer, old, token, now)
			return
		_cancel_search(old)
		_leave(old, now)
		_forget(old)
	if token == "":
		token = "%08x%08x" % [_rng.randi(), _rng.randi()]
	players[peer] = {
		"name": NameFilter.clean(str(msg.get("name", ""))),
		"avatar": "tiger" if str(msg.get("avatar", "")) == "tiger" else "goat",
		"colour": clampi(int(msg.get("colour", 0)), 0, 5),
		"token": token, "room": "", "chat_at": -100000,
	}
	tokens[token] = peer
	var late := _take_missed(token)
	if gave_up:
		late = {}
	_send(peer, {"t": "welcome", "token": token, "name": players[peer]["name"], "resumed": not late.is_empty()})
	if not late.is_empty():
		_send(peer, late)


## Keeps the message that ended a game for a player who isn't connected to hear it.
func _remember(peer: int, msg: Dictionary) -> void:
	if players.has(peer):
		missed[players[peer]["token"]] = {"msg": msg, "at": _now}


func _take_missed(token: String) -> Dictionary:
	var kept: Dictionary = missed.get(token, {})
	missed.erase(token)
	return kept.get("msg", {})


## Same player, new connection: move them into their old seat.
func _reconnect(peer: int, old: int, token: String, now: int) -> void:
	var p: Dictionary = players.get(old, {})
	players.erase(old)
	players[peer] = p
	tokens[token] = peer
	var searching := false
	for q: Dictionary in queue:
		if q["peer"] == old:  # The old line wasn't seen to drop yet: still looking for a game.
			q["peer"] = peer
			searching = true
	var room := _room_of(peer)
	var late := _take_missed(token)
	_send(peer, {"t": "welcome", "token": token, "name": p.get("name", NameFilter.FALLBACK),
		"resumed": searching or not room.is_empty() or not late.is_empty()})
	if Race.is_race(room):
		Race.reconnect(self, room, old, peer, now)
	elif not room.is_empty():
		_reseat(room, old, peer, now)
	if not late.is_empty():
		_send(peer, late)


## Puts a player who is back (`old` was their peer) into their seat of a two-player room.
func _reseat(room: Dictionary, old: int, peer: int, now: int) -> void:
	room["players"][room["players"].find(old)] = peer
	for key: String in ["sides", "timeouts"]:  # Empty while the room waits for a second player.
		if room[key].has(old):
			room[key][peer] = room[key][old]
			room[key].erase(old)
	if room["rematch"].has(old):
		room["rematch"][room["rematch"].find(old)] = peer
	var was_away: bool = room["away"].erase(old)
	if room["status"] == "playing":
		_send(peer, _start_msg(room, peer, now))
		if was_away:
			_send(_opponent(room, peer), {"t": "opponent_back"})


func _forget(peer: int) -> void:
	if players.has(peer):
		tokens.erase(players[peer]["token"])
		players.erase(peer)


func _public(peer: int) -> Dictionary:
	var p: Dictionary = players[peer]
	return {"name": p["name"], "avatar": p["avatar"], "colour": p["colour"]}


# ---------- Rooms ----------

func _create(peer: int, side: String, game: String) -> void:
	_leave(peer, 0)
	var code := _new_code()
	rooms[code] = {
		"code": code, "game": game, "players": [peer], "host_side": side if side in sides_of(game) else "random",
		"sides": {}, "status": "waiting", "state": null, "deadline": 0, "timeouts": {},
		"away": {}, "rematch": [], "private": true,
	}
	players[peer]["room"] = code
	_send(peer, {"t": "room", "code": code, "status": "waiting", "game": game})


func _join(peer: int, code: String, now: int) -> void:
	if not rooms.has(code):
		_send(peer, {"t": "error", "code": "no_room"})
		return
	var room: Dictionary = rooms[code]
	if Race.is_race(room):
		Race.join(self, peer, room, now)
		return
	if room["players"].size() >= 2 or room["status"] != "waiting":
		_send(peer, {"t": "error", "code": "room_full"})
		return
	_leave(peer, now)
	room["players"].append(peer)
	players[peer]["room"] = code
	_begin(room, now)


func _search(peer: int, side: String, game: String, now: int) -> void:
	_leave(peer, now)
	_cancel_search(peer)
	var want := side if side in sides_of(game) else "any"
	for i in queue.size():
		var other: Dictionary = queue[i]
		if other["game"] != game:
			continue
		var their: String = other["side"]
		if their == "any" or want == "any" or their != want:
			queue.remove_at(i)
			var code := _new_code()
			var host_side := their if their != "any" else ("random" if want == "any" else _other_side(game, want))
			rooms[code] = {
				"code": code, "game": game, "players": [other["peer"], peer], "host_side": host_side,
				"sides": {}, "status": "waiting", "state": null, "deadline": 0, "timeouts": {},
				"away": {}, "rematch": [], "private": false,
			}
			players[other["peer"]]["room"] = code
			players[peer]["room"] = code
			_begin(rooms[code], now)
			return
	queue.append({"peer": peer, "side": want, "game": game})
	_send(peer, {"t": "searching"})


## Stop looking for a game: out of the queue, or out of a race-game quick-match room still filling.
func _cancel(peer: int, now: int) -> void:
	_cancel_search(peer)
	var room := _room_of(peer)
	if Race.is_race(room) and not room["private"] and room["status"] == "waiting":
		_leave(peer, now)


func _cancel_search(peer: int) -> void:
	for i in range(queue.size() - 1, -1, -1):
		if queue[i]["peer"] == peer:
			queue.remove_at(i)


func _leave(peer: int, now: int) -> void:
	var room := _room_of(peer)
	if room.is_empty():
		return
	if Race.is_race(room):
		Race.leave(self, peer, now)
		return
	if room["status"] == "playing":
		_end(room, _side_of(room, _opponent(room, peer)), "left")
	var other := _opponent(room, peer)
	room["players"].erase(peer)
	players[peer]["room"] = ""
	if other != 0:
		_send(other, {"t": "opponent_left"})
		players[other]["room"] = ""
	rooms.erase(room["code"])


func _new_code() -> String:
	while true:
		var code := ""
		for i in 5:
			code += CODE_LETTERS[_rng.randi_range(0, CODE_LETTERS.length() - 1)]
		if not rooms.has(code):
			return code
	return ""


# ---------- Playing ----------

func _begin(room: Dictionary, now: int) -> void:
	var host: int = room["players"][0]
	var guest: int = room["players"][1]
	var game: String = room["game"]
	var host_side: String = room["host_side"]
	if host_side == "random":
		host_side = sides_of(game)[_rng.randi() % 2]
	room["sides"] = {host: host_side, guest: _other_side(game, host_side)}
	room["state"] = _new_state(game)
	room["status"] = "playing"
	room["timeouts"] = {host: 0, guest: 0}
	room["rematch"] = []
	room["deadline"] = now + TURN_MS
	for peer: int in room["players"]:
		_send(peer, _start_msg(room, peer, now))


func _start_msg(room: Dictionary, peer: int, now: int) -> Dictionary:
	var opp := _opponent(room, peer)
	return {
		"t": "start", "code": room["code"], "game": room["game"], "private": room["private"], "you": room["sides"][peer],
		"opponent": _public(opp) if opp != 0 else {}, "state": _dict(room),
		"turn_ms": maxi(0, int(room["deadline"]) - now),
	}


func _move(peer: int, m: Variant, now: int) -> void:
	var room := _room_of(peer)
	if room.is_empty() or room["status"] != "playing":
		_send(peer, {"t": "error", "code": "not_playing"})
		return
	if _turn_side(room) != room["sides"][peer] or not _is_legal(room, m):
		_send(peer, {"t": "sync", "state": _dict(room), "turn_ms": maxi(0, int(room["deadline"]) - now)})
		return
	_apply(room, m, peer, now)


## True if `m` is a legal move now: a number, or for Checkers a path of squares.
func _is_legal(room: Dictionary, m: Variant) -> bool:
	if room["game"] in CHECKERS_GAMES:
		return m is Array and K.find_move(room["state"], _path(m)) != null
	if not (m is int or m is float):
		return false
	return _legal(room).has(int(m))


static func _path(m: Variant) -> PackedInt32Array:
	var out := PackedInt32Array()
	if m is Array:
		for sq: Variant in m:
			out.append(int(sq))
	return out


func _apply(room: Dictionary, m: Variant, by: int, now: int) -> void:
	if room["game"] not in CHECKERS_GAMES:
		m = int(m)  # Numbers arrive from JSON as decimals.
	if room["game"] in CHECKERS_GAMES:
		var path := _path(m)
		K.play(room["state"], K.find_move(room["state"], path))
		m = Array(path)  # Sent back as a plain list of squares.
	elif room["game"] in TIGER_GAMES:
		room["state"] = R.apply(room["state"], m)
	elif room["game"] == "fourinrow":
		room["state"] = F.after(room["state"], m)
	elif room["game"] == "reversi":
		room["state"] = V.after(room["state"], m)
	elif room["game"] == "morris":
		room["state"] = N.after(room["state"], m)
	elif room["game"] == "fanorona":
		room["state"] = Fan.after(room["state"], m)
	elif room["game"] in DOTS_GAMES:
		room["state"] = D.after(room["state"], m)
	elif room["game"] in TAFL_GAMES:
		room["state"] = Taf.after(room["state"], m)
	else:
		var played: Array = S.apply(room["state"], m, false)
		room["state"] = played[0]
		room["ending"] = _oware_ending(played[1]) if room["game"] == "oware" else ""
	room["deadline"] = now + TURN_MS
	for p: int in room["players"]:
		_send(p, {"t": "moved", "m": m, "by": room["sides"][by], "turn_ms": TURN_MS, "state": _dict(room)})
	var outcome := _outcome(room)
	if not outcome.is_empty():
		_end(room, outcome[0], outcome[1])
	elif room["game"] == "reversi" and _legal(room)[0] == V.PASS:
		_apply(room, V.PASS, _peer_with_side(room, _turn_side(room)), now)  # No move: pass at once.


func _timeout(room: Dictionary, now: int) -> void:
	var side := _turn_side(room)
	var peer := _peer_with_side(room, side)
	room["timeouts"][peer] = int(room["timeouts"].get(peer, 0)) + 1
	if room["timeouts"][peer] >= 2:
		_end(room, _other_side(room["game"], side), "timeout")
		return
	var mid_chain: bool = room["game"] == "fanorona" and (room["state"] as Fan.State).chain >= 0
	var note := {"t": "timeout", "side": side}
	if mid_chain:
		note["chain"] = true
	for p: int in room["players"]:
		_send(p, note)
	if mid_chain:
		_apply(room, Fan.STOP, peer, now)
		return
	if room["game"] in CHECKERS_GAMES:
		var options := K.legal_moves(room["state"])
		_apply(room, Array((options[_rng.randi_range(0, options.size() - 1)] as K.Move).path), peer, now)
		return
	var moves := _legal(room)
	if room["game"] in TAFL_GAMES:  # Not a move that repeats a position a third time.
		var safe := PackedInt32Array()
		for m in moves:
			if Taf.after(room["state"], m).reason != Taf.REPEAT:
				safe.append(m)
		if not safe.is_empty():
			moves = safe
	_apply(room, moves[_rng.randi_range(0, moves.size() - 1)], peer, now)


func _resign(peer: int) -> void:
	var room := _room_of(peer)
	if not room.is_empty() and room["status"] == "playing":
		_end(room, _side_of(room, _opponent(room, peer)), "resign")


func _end(room: Dictionary, winner: String, reason: String) -> void:
	room["status"] = "finished"
	var msg := {"t": "end", "winner": winner, "reason": reason, "state": _dict(room)}
	for p: int in room["players"]:
		if room["away"].has(p):
			_remember(p, msg)
		elif players.has(p):
			_send(p, msg)
	room["away"] = {}


func _rematch(peer: int, now: int) -> void:
	var room := _room_of(peer)
	if room.is_empty() or room["status"] != "finished" or room["players"].size() < 2:
		_send(peer, {"t": "error", "code": "no_rematch"})
		return
	if not room["rematch"].has(peer):
		room["rematch"].append(peer)
	if room["rematch"].size() < 2:
		_send(_opponent(room, peer), {"t": "rematch_offer"})
		return
	# Swap sides for the rematch.
	var host: int = room["players"][0]
	room["host_side"] = _other_side(room["game"], room["sides"][host])
	_begin(room, now)


func _chat(peer: int, id: int, now: int) -> void:
	var room := _room_of(peer)
	if room.is_empty() or id < 0 or id >= CHAT_IDS:
		return
	if now - int(players[peer]["chat_at"]) < 1500:  # At most one message every 1.5 s.
		return
	players[peer]["chat_at"] = now
	if Race.is_race(room):  # To everyone else in the room, with who said it.
		Race._broadcast(self, room, {"t": "chat", "id": id, "colour": room["peers"].find(peer)}, peer)
		return
	var other := _opponent(room, peer)
	if other != 0:
		_send(other, {"t": "chat", "id": id})


# ---------- Helpers ----------

func _send(peer: int, msg: Dictionary) -> void:
	_out.append([peer, msg])


func _room_of(peer: int) -> Dictionary:
	if not players.has(peer):
		return {}
	return rooms.get(players[peer]["room"], {})


func _opponent(room: Dictionary, peer: int) -> int:
	for p: int in room["players"]:
		if p != peer:
			return p
	return 0


func _side_of(room: Dictionary, peer: int) -> String:
	return str(room["sides"].get(peer, ""))


func _peer_with_side(room: Dictionary, side: String) -> int:
	for p: int in room["sides"]:
		if room["sides"][p] == side:
			return p
	return 0


# ---------- Per-game rules ----------

static func sides_of(game: String) -> Array:
	return ["tigers", "goats"] if game in TIGER_GAMES else ["first", "second"]


func _other_side(game: String, side: String) -> String:
	var both := sides_of(game)
	return both[1] if side == both[0] else both[0]


func _game_of(msg: Dictionary) -> String:
	var g := str(msg.get("game", "aadupuli"))
	return g if g in GAMES else "aadupuli"


func _new_state(game: String) -> Variant:
	if game in TIGER_GAMES:
		return R.new_game({"board": game})
	if game == "fourinrow":
		return F.new_game()
	if game == "reversi":
		return V.new_game()
	if game == "morris":
		return N.new_game()
	if game == "fanorona":
		return Fan.new_game()
	if game in DOTS_GAMES:
		return D.new_game(5 if game == "dots5" else 3)
	if game in TAFL_GAMES:
		return Taf.new_game(11 if game == "hnefatafl11" else 7)
	if game in CHECKERS_GAMES:
		return K.new_game(K.INTERNATIONAL if game == "checkers_intl" else K.ENGLISH)
	return S.new_game(S.config_for(game), 0)


func _turn_side(room: Dictionary) -> String:
	if room["game"] in TIGER_GAMES:
		return "tigers" if (room["state"] as R.State).turn == R.TIGER else "goats"
	if room["game"] == "fourinrow":
		return "first" if (room["state"] as F.State).turn == 0 else "second"
	if room["game"] == "reversi":
		return "first" if (room["state"] as V.State).turn == 0 else "second"
	if room["game"] == "morris":
		return "first" if (room["state"] as N.State).turn == 0 else "second"
	if room["game"] == "fanorona":
		return "first" if (room["state"] as Fan.State).turn == 0 else "second"
	if room["game"] in DOTS_GAMES:
		return "first" if (room["state"] as D.State).turn == 0 else "second"
	if room["game"] in TAFL_GAMES:
		return "first" if (room["state"] as Taf.State).turn == Taf.ATTACKERS else "second"
	if room["game"] in CHECKERS_GAMES:
		return "first" if (room["state"] as K.State).turn == 0 else "second"
	return "first" if (room["state"] as S.State).turn == 0 else "second"


func _legal(room: Dictionary) -> PackedInt32Array:
	if room["game"] in TIGER_GAMES:
		return R.legal_moves(room["state"])
	if room["game"] == "fourinrow":
		return F.legal_moves(room["state"])
	if room["game"] == "reversi":
		return V.legal_moves(room["state"])
	if room["game"] == "morris":
		return N.legal_moves(room["state"])
	if room["game"] == "fanorona":
		return Fan.legal_moves(room["state"])
	if room["game"] in DOTS_GAMES:
		return D.legal_moves(room["state"])
	if room["game"] in TAFL_GAMES:
		return Taf.legal_moves(room["state"])
	return S.legal_moves(room["state"])


func _dict(room: Dictionary) -> Dictionary:
	if room["game"] in TIGER_GAMES:
		return R.to_dict(room["state"])
	if room["game"] == "fourinrow":
		return F.to_dict(room["state"])
	if room["game"] == "reversi":
		return V.to_dict(room["state"])
	if room["game"] == "morris":
		return N.to_dict(room["state"])
	if room["game"] == "fanorona":
		return Fan.to_dict(room["state"])
	if room["game"] in DOTS_GAMES:
		return D.to_dict(room["state"])
	if room["game"] in TAFL_GAMES:
		return Taf.to_dict(room["state"])
	if room["game"] in CHECKERS_GAMES:
		return K.to_dict(room["state"])
	return S.to_dict(room["state"])


## [winner side or "draw", reason] once the game is over, else [].
func _outcome(room: Dictionary) -> Array:
	if room["game"] in TIGER_GAMES:
		var s: R.State = room["state"]
		var res := R.result(s)
		if res == R.ONGOING:
			return []
		var reason := "captured" if res == R.TIGERS_WIN and s.captured >= s.capture_target else (
			"held" if res == R.GOATS_WIN and R.held(s) else ("trapped" if res == R.GOATS_WIN else "stuck"))
		return ["tigers" if res == R.TIGERS_WIN else "goats", reason]
	if room["game"] == "fourinrow":
		match F.result(room["state"]):
			F.WIN_0:
				return ["first", "four"]
			F.WIN_1:
				return ["second", "four"]
			F.DRAW:
				return ["draw", "full"]
		return []
	if room["game"] in CHECKERS_GAMES:
		var res := K.result(room["state"])
		if res == K.ONGOING:
			return []
		var why := K.reason(room["state"])
		return ["draw" if res == K.DRAW else ("first" if res == K.WIN_0 else "second"), why]
	if room["game"] == "morris":
		var ms: N.State = room["state"]
		match N.result(ms):
			N.WIN_0:
				return ["first", ms.reason]
			N.WIN_1:
				return ["second", ms.reason]
			N.DRAW:
				return ["draw", ms.reason]
		return []
	if room["game"] == "fanorona":
		var fs: Fan.State = room["state"]
		match Fan.result(fs):
			Fan.WIN_0:
				return ["first", fs.reason]
			Fan.WIN_1:
				return ["second", fs.reason]
			Fan.DRAW:
				return ["draw", fs.reason]
		return []
	if room["game"] in TAFL_GAMES:
		var ts: Taf.State = room["state"]
		match Taf.result(ts):
			Taf.WIN_0:
				return ["first", ts.reason]
			Taf.WIN_1:
				return ["second", ts.reason]
			Taf.DRAW:
				return ["draw", ts.reason]
		return []
	if room["game"] in DOTS_GAMES:
		match D.result(room["state"]):
			D.WIN_0:
				return ["first", "boxes"]
			D.WIN_1:
				return ["second", "boxes"]
			D.DRAW:
				return ["draw", "boxes"]
		return []
	if room["game"] == "reversi":
		match V.result(room["state"]):
			V.WIN_0:
				return ["first", "discs"]
			V.WIN_1:
				return ["second", "discs"]
			V.DRAW:
				return ["draw", "discs"]
		return []
	var why := str(room.get("ending", ""))
	if why == "":
		why = "seeds"
	match S.result(room["state"]):
		S.WIN_0:
			return ["first", why]
		S.WIN_1:
			return ["second", why]
		S.DRAW:
			return ["draw", why]
	return []


## How an Oware move ended the game when not by captures: "repeat" when it brought back
## an earlier position, "stuck" when no move could then feed the empty row (the only
## other time Oware sends each side's seeds home), else "".
func _oware_ending(steps: Array) -> String:
	var swept := false
	for st: Array in steps:
		if str(st[0]) == S.REPEAT:
			return "repeat"
		swept = swept or str(st[0]) == S.SWEEP
	return "stuck" if swept else ""
