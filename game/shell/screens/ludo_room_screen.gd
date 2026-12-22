extends AppScreen
## A race-game room filling up, Ludo, Snakes and Ladders, Dayakattam or Pachisi (D85, D91,
## D121): the code to share
## in a private room, every colour's seat
## (who sits there, open, a computer or empty; in Pachisi Partners an empty seat is played
## by its partner's player), and what happens next.
## - The host of a private room can change any seat nobody sits in (Friend, Computer or
##   Empty) and starts once no seat is open. Friends wait for the host.
## - Quick match: "Found 2 of 4". A 2-player search offers the computer after 20 seconds,
##   as every game does (D5); a 4-player room that hasn't filled after 30 seconds can start
##   now, with computers in the open seats or with them empty.
## The game itself (ludo_play_screen.gd or snakes_play_screen.gd) opens when the server
## sends "start".

const L := preload("res://games/ludo/ludo_rules.gd")
const Board := preload("res://games/ludo/board/ludo_board_view.gd")
const PlayScreen := preload("res://shell/screens/ludo_play_screen.gd")
const SnakesPlay := preload("res://shell/screens/snakes_play_screen.gd")
const DayakattamPlay := preload("res://shell/screens/dayakattam_play_screen.gd")
const PachisiPlay := preload("res://shell/screens/pachisi_play_screen.gd")
const P := preload("res://games/pachisi/pachisi_rules.gd")
const OnlineScreen := preload("res://shell/screens/ludo_online_screen.gd")
const GAMES := ["ludo", "snakes", "dayakattam", "pachisi"]

const OFFER_AFTER := 20.0  ## 2-player quick match: offer the computer (D5).
const FILL_AFTER := 30.0  ## 4-player quick match: offer to start with the seats filled.
const SEAT_KINDS := [["friend", "Friend"], ["computer", "Computer"], ["empty", "Empty"]]

var request := {}  ## The message to send once connected ("search" or "create"), or {} once in a room.
var room := {}  ## The last "room" message from the server.
var _sent := false
var _started := false
var _dropped := false  ## The connection was lost while waiting.
var _renewed := false  ## The room had to be made again, with a new code.
var _elapsed := 0.0
var _title: Label
var _sub: Label
var _code_box: Control
var _code_label: Label
var _seats_box: VBoxContainer
var _offer: Control
var _fill: Control
var _fill_empty: Button
var _start: Button


## Before the room exists: the screen sends `msg` (search or create) when online.
static func create_request(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/ludo_room_screen.gd").new()
	s.request = msg
	return s


## Already in a room (joined with a code): its "room" message.
static func create_room(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/ludo_room_screen.gd").new()
	s.room = msg
	s._sent = true
	return s


## "ludo", "snakes", "dayakattam" or "pachisi": the game asked for, or the room's own.
func game() -> String:
	return str(room.get("game", request.get("game", "ludo")))


## Pachisi played as Partners.
func is_partners() -> bool:
	return game() == "pachisi" and str(room.get("mode", request.get("mode", "partners"))) == "partners"


func is_search() -> bool:
	return str(request.get("t", "")) == "search" or (not room.is_empty() and not bool(room.get("private", true)))


func is_host() -> bool:
	return not room.is_empty() and int(room.get("host", -1)) == int(room.get("you", -2))


func size_wanted() -> int:
	return int(request.get("players", str(room.get("match", "ludo:2:")).get_slice(":", 1)))  # match is "game:players:variant".


func _ready() -> void:
	var col := page(true, 64, 40)
	var heading := "Find players" if is_search() else ("Invite friends" if str(request.get("t", "")) == "create" else tr("%s room") % tr(Games.title(game())))
	col.add_child(top_bar(heading))

	_title = Ui.heading("", 46)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_title)
	_sub = Ui.muted("", 28)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_sub)

	_code_box = Ui.card(Ui.WARM, Ui.ACCENT_LINE, 30)
	var cv := Ui.vbox(14)
	var cap := Ui.label("ROOM CODE", 24, Ui.MUTED, "bold")
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(cap)
	_code_label = Ui.heading("·····", 100)
	_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_label.add_theme_constant_override("outline_size", 0)
	cv.add_child(_code_label)
	cv.add_child(Ui.button("Copy invite", _copy_invite, true, 100))
	_code_box.add_child(cv)
	_code_box.visible = false
	col.add_child(_code_box)

	var seats_card := Ui.card(Ui.PANEL, Ui.LINE, 26)
	_seats_box = Ui.vbox(16)
	seats_card.add_child(_seats_box)
	col.add_child(seats_card)

	# 2 players: the honest offer to play the computer meanwhile (D5).
	_offer = _offer_card("Quiet right now", "Few players are online. Play the computer while you wait? It's clearly the computer, never a pretend person.")
	(_offer.get_meta("body") as VBoxContainer).add_child(Ui.button("Play the computer", _play_computer, false, 100))
	col.add_child(_offer)
	# 4 players: start with what's here.
	_fill = _offer_card("Start now?", "Not everyone has turned up yet. Start with computers in the open seats, or leave them empty.")
	var frow := Ui.hbox(16)
	frow.add_child(Ui.button("With computers", func() -> void: Online.send({"t": "fill", "with": "computer"}), true, 100))
	_fill_empty = Ui.button("Empty seats", func() -> void: Online.send({"t": "fill", "with": "empty"}), false, 100)
	frow.add_child(_fill_empty)
	(_fill.get_meta("body") as VBoxContainer).add_child(frow)
	col.add_child(_fill)

	_start = Ui.button("Start", func() -> void: Online.send({"t": "begin"}), true, 116)
	col.add_child(_start)
	col.add_child(Ui.spacer())
	col.add_child(Ui.button("Cancel" if is_search() else "Leave room", _cancel, false, 108))
	Online.message.connect(_on_message)
	Online.status_changed.connect(_on_status)
	_refresh()


func on_show() -> void:
	if Online.status == "online":
		_send_request()
	else:
		Online.go_online()


func _on_status(s: String) -> void:
	if s == "online" and not _sent and not _dropped:
		_send_request()
	elif s != "online" and not room.is_empty() and not _started:
		_dropped = true
		_refresh()


func _send_request() -> void:
	if _sent or request.is_empty():
		return
	_sent = true
	Online.send(request)


func _offer_card(title: String, text: String) -> PanelContainer:
	var c := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var v := Ui.vbox(14)
	var row := Ui.hbox(20)
	row.add_child(Ui.icon("robot", 60, Ui.ACCENT))
	var w := Ui.vbox(0)
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.add_child(Ui.heading(title, 36))
	var t := Ui.muted(text, 26)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w.add_child(t)
	row.add_child(w)
	v.add_child(row)
	c.add_child(v)
	c.set_meta("body", v)
	c.visible = false
	return c


func _process(delta: float) -> void:
	_elapsed += delta
	if not is_search():
		return
	_offer.visible = size_wanted() != 4 and _elapsed >= OFFER_AFTER
	_fill.visible = size_wanted() == 4 and _elapsed >= FILL_AFTER and not room.is_empty()
	_fill_empty.disabled = _people() < 2


func _seats() -> Array:
	return room.get("seats", []) as Array


func _people() -> int:
	return _seats().filter(func(s: Dictionary) -> bool: return s.get("kind") == "person").size()


func _open() -> int:
	return _seats().filter(func(s: Dictionary) -> bool: return s.get("kind") == "open").size()


func _refresh() -> void:
	if not is_inside_tree():
		return
	var private := not is_search()
	_code_box.visible = private and room.has("code")
	if room.has("code"):
		_code_label.text = str(room["code"])
	var filled := _seats().filter(func(s: Dictionary) -> bool: return s.get("kind") != "empty").size()
	if _dropped:
		_title.text = "Connection lost"
		_sub.text = "Trying to connect again…"
	elif room.is_empty():
		_title.text = "Looking for players" if is_search() else "Making your room…"
		_sub.text = ""
	elif is_search():
		_title.text = tr("Found %d of %d players") % [_people(), size_wanted()]
		_sub.text = "The game starts as soon as everyone is here."
	elif is_host():
		_title.text = "Waiting for your friends" if _open() > 0 else "Everyone's here"
		_sub.text = "Send them the code. The game starts when the last friend joins, or when you tap Start." if _open() > 0 else "Tap Start to begin."
		if _renewed:
			_sub.text = "Your connection dropped, so the code is new. Send it to them again."
	else:
		_title.text = "Waiting for the host"
		_sub.text = "The host starts the game once everyone is here."
	_start.visible = private and is_host()
	_start.disabled = _open() > 0 or filled < 2 or _dropped

	for child in _seats_box.get_children():
		child.queue_free()
	var me := int(room.get("you", -1))
	for c in _seats().size():
		_seats_box.add_child(_seat_row(c, _seats()[c], c == me))


func _seat_row(c: int, seat: Dictionary, mine: bool) -> Control:
	var v := Ui.vbox(10)
	var row := Ui.hbox(16)
	var disc := PanelContainer.new()
	disc.custom_minimum_size = Vector2(52, 52)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tone := OnlineScreen.tones(game(), c)
	disc.add_theme_stylebox_override("panel", Ui.box(tone[0], tone[1], 26, 4, 0))
	row.add_child(disc)
	var colour := Ui.label(P.COLOUR_NAMES[c] if game() == "pachisi" else L.COLOUR_NAMES[c], 28, Ui.INK, "bold")
	colour.custom_minimum_size.x = 110
	row.add_child(colour)
	var kind := str(seat.get("kind", "empty"))
	var who := ""
	match kind:
		"person":
			who = tr("You") if mine else str(seat.get("name", "Player"))
		"open":
			who = tr("Waiting for a friend…") if not is_search() else tr("Waiting for a player…")
		"computer":
			who = tr("Computer")
		"partner":
			who = tr("Same player as %s") % tr(P.COLOUR_NAMES[P.partner(c)])
		_:
			who = tr("Empty")
	var w := Ui.label(who, 28, Ui.INK if kind == "person" else Ui.MUTED, "bold" if mine else "body")
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.clip_text = true
	row.add_child(w)
	v.add_child(row)
	# The host may change any seat nobody sits in.
	if is_host() and not is_search() and kind != "person":
		var chips := Ui.hbox(10)
		for k: Array in SEAT_KINDS:
			var on: bool = (k[0] == "friend" and kind == "open") or k[0] == kind or (k[0] == "empty" and kind == "partner")
			var chip := PanelContainer.new()
			chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chip.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if on else Ui.WHITE, Ui.ACCENT if on else Ui.LINE, 22, 3, 10))
			var label: String = "Partner" if k[0] == "empty" and is_partners() else k[1]
			var l := Ui.label(label, 24, Color("#B5501A") if on else Ui.INK, "bold")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chip.add_child(l)
			Ui.on_tap(chip, func() -> void: Online.send({"t": "seat", "colour": c, "kind": k[0]}))
			chips.add_child(chip)
		v.add_child(chips)
	return v


func _on_message(msg: Dictionary) -> void:
	if not is_inside_tree() or _started:
		return
	match str(msg.get("t", "")):
		"welcome":
			if _dropped:
				_dropped = false
				if not bool(msg.get("resumed", false)):
					_come_back()
				_refresh()
		"room":
			if str(msg.get("game", "")) in GAMES:
				room = msg
				_refresh()
		"start":
			if str(msg.get("game", "")) in GAMES:
				_started = true
				var screens := {"snakes": SnakesPlay, "dayakattam": DayakattamPlay, "pachisi": PachisiPlay}
				app.replace((screens.get(msg["game"], PlayScreen) as Script).create_online(msg))
		"room_closed":
			_started = true  # Nothing to leave any more.
			Modal.show(app, "Room closed", [Modal.text("The host closed the room.")], [["OK", func() -> void: app.pop(), true]])
		"error":
			var texts := {"too_few": "Empty seats need at least two people here. Start with computers instead, or wait a little longer.",
				"no_seat": "Each team needs a player, so both of its colours can't be Partner."}
			if msg.get("code") in ["no_room", "room_full"]:  # Coming back to a friend's room.
				_started = true
				Modal.show(app, "Room closed", [Modal.text("Your connection dropped, and the room has closed or filled up since.")], [["OK", func() -> void: app.pop(), true]])
			elif texts.has(msg.get("code")):
				Modal.show(app, "Can't start yet", [Modal.text(texts[msg.get("code")])], [["OK", func() -> void: pass, true]])


## After a lost connection the server has let go of your seat: search again, make the room
## again (it closed with you, so the code is new), or sit down again in the friend's room.
func _come_back() -> void:
	var host := is_host()
	var code := str(room.get("code", ""))
	if is_search() or (host and not request.is_empty()):
		_renewed = host and not is_search()
		room = {}
		_sent = false
		_send_request()
	else:
		Online.send({"t": "join", "code": code})


func _copy_invite() -> void:
	var title := tr(Games.title(game()))
	DisplayServer.clipboard_set(tr("Play %s with me! Open the app, tap %s, then Play online, Join a friend, and enter code %s") % [title, title, _code_label.text])
	Modal.show(app, "Copied", [Modal.text("The invite is copied. Paste it into WhatsApp or any message to your friends.")], [["OK", func() -> void: pass, true]])


func _cancel() -> void:
	_leave()
	app.pop()


func _leave() -> void:
	if _started or not _sent:
		return
	_started = true
	Online.send({"t": "cancel" if is_search() else "leave"})


## While waiting for a 2-player match: a game against the computer instead.
func _play_computer() -> void:
	_leave()
	if game() == "snakes":
		app.replace(SnakesPlay.create(["you", "empty", "computer", "empty"], str(request.get("board", "classic"))))
		return
	if game() == "dayakattam":
		app.replace(DayakattamPlay.create(["you", "empty", "computer", "empty"], Store.last("level")))
		return
	if game() == "pachisi":
		var four := ["you", "computer", "computer", "computer"] if is_partners() else ["you", "empty", "computer", "empty"]
		app.replace(PachisiPlay.create(four, is_partners(), Store.last("level")))
		return
	var length := str(request.get("length", "classic"))
	app.replace(PlayScreen.create(["you", "empty", "computer", "empty"], length, Store.last("level")))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(Online):
		_leave()
