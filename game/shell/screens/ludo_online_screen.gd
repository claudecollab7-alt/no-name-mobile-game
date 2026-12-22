extends AppScreen
## Online for the race games, Ludo, Snakes and Ladders and Dayakattam (DISCUSSION.md
## sections 34 to 36, D85, D91, D96): find players for a 2- or 4-player game, invite friends to a room whose
## seats you set (You, Friend, Computer or Empty for each colour), or join a friend's room
## with its code. The variant applies to both: Ludo's Classic or Quick, or the Snakes board
## (Classic or Paramapadham); Dayakattam has one way to play; Pachisi is Partners or Alone
## (D121), and in Partners a seat's fourth choice reads "Partner": that colour is played by
## whoever plays its partner. Ludo, Dayakattam and Pachisi have a computer level; in Snakes and Ladders the roll decides every move. Rooms and quick match are on the server (server/race_lobby.gd);
## the waiting happens on the room screen (ludo_room_screen.gd).

const L := preload("res://games/ludo/ludo_rules.gd")
const Board := preload("res://games/ludo/board/ludo_board_view.gd")
const PachisiBoard := preload("res://games/pachisi/board/pachisi_board_view.gd")
const P := preload("res://games/pachisi/pachisi_rules.gd")
const RoomScreen := preload("res://shell/screens/ludo_room_screen.gd")
const WaitingScreen := preload("res://shell/screens/waiting_screen.gd")

const KINDS := ["you", "friend", "computer", "empty"]
const KIND_NAMES := {"you": "You", "friend": "Friend", "computer": "Computer", "empty": "Empty"}
const DEFAULT_SEATS := ["you", "friend", "empty", "empty"]
## Per game: the variant chips, their row label, and the key the server reads it from.
const VARIANTS := {
	"ludo": {"label": "Game", "key": "length", "options": [["classic", "Classic"], ["quick", "Quick"]]},
	"snakes": {"label": "Board", "key": "board", "options": [["classic", "Classic"], ["paramapadham", "Paramapadham"]]},
	"dayakattam": {"label": "", "key": "", "options": []},
	"pachisi": {"label": "Game", "key": "mode", "options": [["partners", "Partners"], ["alone", "Alone"]]},
}

var game := "ludo"  ## "ludo", "snakes", "dayakattam" or "pachisi"
var players := 2  ## Quick match: 2 or 4.
var length := "classic"  ## The variant: Ludo's length, the Snakes board or Pachisi's mode.
var seats: Array = DEFAULT_SEATS.duplicate()  ## The room you would create.
var level := "medium"

var _status_icon: TextureRect
var _status: Label
var _retry: Button
var _code: LineEdit
var _error: Label
var _problem: Label
var _create_button: Button
var _level_row: Control
var _length_chips := {}
var _players_chips := {}
var _seat_chips := []
var _level_chips := {}
var _partners_note: Label


static func create(p_game := "ludo") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/ludo_online_screen.gd").new()
	s.game = p_game if VARIANTS.has(p_game) else "ludo"
	return s


static func seats_from(text: String) -> Array:
	var parts := Array(text.split(","))
	if parts.size() != L.COLOURS or parts.count("you") != 1 or parts.any(func(k: String) -> bool: return k not in KINDS):
		return DEFAULT_SEATS.duplicate()
	return parts


## Why a room with these seats can't be made, or "". `variant` is Pachisi's mode.
static func problem(p_seats: Array, p_game := "ludo", variant := "") -> String:
	if not p_seats.has("friend"):
		return TranslationServer.translate("Add at least one Friend seat. To play only computers, use Play on the %s page.") % TranslationServer.translate(Games.title(p_game))
	if p_game == "pachisi" and variant == "partners":
		for team in 2:
			if p_seats[team] == "empty" and p_seats[team + 2] == "empty":
				return TranslationServer.translate("Each team needs a player: choose who plays %s or %s.") % [TranslationServer.translate(P.COLOUR_NAMES[team]), TranslationServer.translate(P.COLOUR_NAMES[team + 2])]
	return ""


## A colour's disc: Pachisi's colours are red, yellow, green and black.
static func tones(p_game: String, colour: int) -> Array:
	return PachisiBoard.TONES[colour] if p_game == "pachisi" else Board.TONES[colour]


## The saved choices are kept per game: "ludo_players", "snakes_players"…
func _key(name: String) -> String:
	return "%s_%s" % [game, name]


## The rules card for this game (and, for Snakes and Ladders, the board chosen).
func _rules_id() -> String:
	if game == "snakes":
		return "paramapadham" if length == "paramapadham" else "snakes"
	return game


func _ready() -> void:
	var saved: Dictionary = Store.data["online"]
	players = 4 if int(saved.get(_key("players"), 2)) == 4 else 2
	var ids: Array = VARIANTS[game]["options"].map(func(o: Array) -> String: return o[0])
	length = str(saved.get(_key("variant") if game != "ludo" else "ludo_length", "classic"))
	if length not in ids:
		length = str(ids[0]) if not ids.is_empty() else "classic"
		if game == "pachisi":
			length = str(Store.last("pachisi_mode"))  # As last chosen on the game page.
	seats = seats_from(str(saved.get(_key("seats"), "")))
	level = str(saved.get(_key("level"), "medium"))
	if level not in ["easy", "medium", "hard"]:
		level = "medium"

	var col := page(true, 64, 40)
	col.add_child(top_bar(tr("%s online") % tr(Games.title(game)), Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, _rules_id()))))

	var status_row := Ui.hbox(14)
	_status_icon = Ui.icon("wifi-off", 44, Ui.MUTED)
	status_row.add_child(_status_icon)
	_status = Ui.label("", 28, Ui.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_row.add_child(_status)
	_retry = Ui.button("Retry", func() -> void: Online.go_online(), false, 84)
	_retry.custom_minimum_size.x = 180
	_retry.size_flags_horizontal = Control.SIZE_SHRINK_END
	status_row.add_child(_retry)
	col.add_child(status_row)

	var len_row := Ui.hbox(14)
	var gl := Ui.label(VARIANTS[game]["label"], 28, Ui.MUTED)
	gl.custom_minimum_size.x = 120
	len_row.add_child(gl)
	len_row.add_child(_chips(VARIANTS[game]["options"], _length_chips, _set_length))
	if not (VARIANTS[game]["options"] as Array).is_empty():  # Dayakattam has no variant.
		col.add_child(len_row)
	else:
		len_row.queue_free()

	# Find players.
	var quick := _card("search", "Find players", "Play people online right now.")
	quick.get_meta("body").add_child(_chips([[2, "2 players"], [4, "4 players"]], _players_chips, _set_players))
	_partners_note = Ui.muted("In Partners with 2 players, each of you plays a team's two colours.", 24)
	_partners_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quick.get_meta("body").add_child(_partners_note)
	quick.get_meta("body").add_child(Ui.button("Find players", _find, true, 108))
	col.add_child(quick)

	# Invite friends: a seat per colour.
	var invite := _card("users", "Invite friends", "Set the seats, get a code, and send it to your friends.")
	var body: VBoxContainer = invite.get_meta("body")
	for c in L.COLOURS:
		var row := Ui.hbox(10)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(48, 48)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var tone := tones(game, c)
		disc.add_theme_stylebox_override("panel", Ui.box(tone[0], tone[1], 24, 4, 0))
		row.add_child(disc)
		var chips := {}
		row.add_child(_chips(KINDS.map(func(k: String) -> Array: return [k, KIND_NAMES[k]]), chips, _set_seat.bind(c)))
		_seat_chips.append(chips)
		body.add_child(row)
	_level_row = Ui.hbox(14)
	var lv := Ui.label("Computer", 26, Ui.MUTED)
	lv.custom_minimum_size.x = 160
	_level_row.add_child(lv)
	_level_row.add_child(_chips([["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"]], _level_chips, _set_level))
	body.add_child(_level_row)
	_problem = Ui.label("", 26, Color("#B5501A"))
	_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_problem)
	_create_button = Ui.button("Create a room", _create, false, 108)
	body.add_child(_create_button)
	col.add_child(invite)

	# Join a friend.
	var join := _card("door-exit", "Join a friend", "Type the code your friend sent you.")
	var jrow := Ui.hbox(16)
	_code = LineEdit.new()
	_code.placeholder_text = "ABCDE"
	_code.max_length = 5
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code.custom_minimum_size.y = 108
	_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code.add_theme_font_override("font", Ui.font("display"))
	_code.add_theme_font_size_override("font_size", 46)
	_code.text_changed.connect(func(t: String) -> void:
		var caret := _code.caret_column
		_code.text = t.to_upper()
		_code.caret_column = caret)
	_code.text_submitted.connect(func(_t: String) -> void: _join())
	jrow.add_child(_code)
	var jb := Ui.button("Join", _join, false, 108)
	jb.custom_minimum_size.x = 200
	jb.size_flags_horizontal = Control.SIZE_SHRINK_END
	jrow.add_child(jb)
	join.get_meta("body").add_child(jrow)
	_error = Ui.label("", 26, Color("#B5501A"))
	_error.visible = false
	join.get_meta("body").add_child(_error)
	col.add_child(join)

	col.add_child(Ui.muted("The server rolls every die, so nobody can change their luck. If someone leaves a 3- or 4-player game, a computer plays on for them.", 24))
	Online.status_changed.connect(_on_status)
	_refresh()


func on_show() -> void:
	Online.go_online()
	_show_status()


func _card(icon_name: String, title: String, sub: String) -> PanelContainer:
	var c := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var v := Ui.vbox(18)
	var head := Ui.hbox(22)
	head.add_child(Ui.icon(icon_name, 60, Ui.ACCENT))
	var w := Ui.vbox(0)
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.add_child(Ui.heading(title, 38))
	var sub_label := Ui.muted(sub, 26)
	sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w.add_child(sub_label)
	head.add_child(w)
	v.add_child(head)
	c.add_child(v)
	c.set_meta("body", v)
	return c


func _chips(options: Array, store: Dictionary, action: Callable) -> HBoxContainer:
	var row := Ui.hbox(10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for o: Array in options:
		var chip := PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := Ui.label(o[1], 26, Ui.INK, "bold")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		chip.add_child(l)
		Ui.on_tap(chip, action.bind(o[0]))
		store[o[0]] = chip
		row.add_child(chip)
	return row


func _set_length(g: String) -> void:
	length = g
	_refresh()


func _set_players(n: int) -> void:
	players = n
	_refresh()


func _set_level(l: String) -> void:
	level = l
	_refresh()


## Only one seat can be You: choosing it for another colour makes the old one a Friend.
func _set_seat(kind: String, colour: int) -> void:
	if kind == "you":
		for c in L.COLOURS:
			if seats[c] == "you" and c != colour:
				seats[c] = "friend"
	elif seats[colour] == "you":
		return  # You have to sit somewhere: pick You on another colour instead.
	seats[colour] = kind
	_refresh()


func _refresh() -> void:
	_style_all(_length_chips, length)
	_style_all(_players_chips, players)
	_style_all(_level_chips, level)
	for c in L.COLOURS:
		_style_all(_seat_chips[c], seats[c])
	_level_row.visible = seats.has("computer") and game != "snakes"
	var partners := game == "pachisi" and length == "partners"
	_partners_note.visible = partners and players == 2
	for c in L.COLOURS:  # In Partners an empty seat is played by its partner's player.
		((_seat_chips[c]["empty"] as PanelContainer).get_child(0) as Label).text = tr("Partner") if partners else tr("Empty")
	var why := problem(seats, game, length)
	_problem.text = why
	_problem.visible = why != ""
	_create_button.disabled = why != ""


func _style_all(chips: Dictionary, chosen: Variant) -> void:
	for id: Variant in chips:
		var on: bool = id == chosen
		var chip: PanelContainer = chips[id]
		chip.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if on else Ui.WHITE, Ui.ACCENT if on else Ui.LINE, 24, 3, 12))
		(chip.get_child(0) as Label).add_theme_color_override("font_color", Color("#B5501A") if on else Ui.INK)


func _on_status(_s: String) -> void:
	_show_status()


func _show_status() -> void:
	if not is_inside_tree():
		return
	var s := Online.status
	var texts := {
		"online": "Connected",
		"connecting": "Connecting…",
		"unreachable": "Can't reach the game server. Check your connection, or the server address in Settings.",
		"offline": "Offline",
	}
	_status.text = texts.get(s, s)
	_status_icon.texture = Ui.icon_texture("wifi-off" if s != "online" else "check", 44, Ui.ACCENT if s == "online" else Ui.MUTED)
	_retry.visible = s == "unreachable"


func _ready_to_send() -> bool:
	if Online.status == "online":
		return true
	Modal.show(app, "Not connected", [Modal.text("The game server can't be reached right now. Check your internet connection and try again.")], [["OK", func() -> void: pass, true]])
	return false


func _save() -> void:
	var o: Dictionary = Store.data["online"]
	o[_key("players")] = players
	o["ludo_length" if game == "ludo" else _key("variant")] = length
	o[_key("seats")] = ",".join(seats)
	o[_key("level")] = level
	Store.save_data()


func _find() -> void:
	if not _ready_to_send():
		return
	_save()
	app.push(RoomScreen.create_request(_with_variant({"t": "search", "game": game, "players": players})))


func _create() -> void:
	if problem(seats, game, length) != "" or not _ready_to_send():
		return
	_save()
	app.push(RoomScreen.create_request(_with_variant({"t": "create", "game": game, "seats": seats.duplicate(), "level": level})))


## A request with the variant added under the key the server reads, if the game has one.
func _with_variant(msg: Dictionary) -> Dictionary:
	var key := str(VARIANTS[game]["key"])
	if key != "":
		msg[key] = length
	return msg


func _join() -> void:
	var code := _code.text.strip_edges().to_upper()
	if code.length() != 5:
		_error.text = tr("A room code has 5 letters and numbers.")
		_error.visible = true
		return
	if not _ready_to_send():
		return
	_error.visible = false
	app.push(WaitingScreen.create("join", code, game))
