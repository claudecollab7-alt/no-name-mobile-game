extends AppScreen
## The page for Ludo (DISCUSSION.md section 34): what it is, the rules card, and the game
## to set up. Each colour's seat is chosen (D84): You, a Player (pass and play), the
## Computer, or Empty; at least two seats must be filled, with at least one person. Only
## one seat can be You: choosing it for another colour makes the old one a Player.
## Classic plays four tokens each, Quick two (D87). The computer's level applies to every
## computer seat. The first player is drawn at random each game. Five lessons teach the
## game (Learn to play), offered once the first time someone plays. Puzzles (D88–D90):
## which token reaches the goal with the roll shown, easiest first.

const L := preload("res://games/ludo/ludo_rules.gd")
const Board := preload("res://games/ludo/board/ludo_board_view.gd")
const PlayScreen := preload("res://shell/screens/ludo_play_screen.gd")

const KINDS := ["you", "player", "computer", "empty"]
const KIND_NAMES := {"you": "You", "player": "Player", "computer": "Computer", "empty": "Empty"}
const DEFAULT_SEATS := ["you", "empty", "computer", "empty"]

var seats: Array = DEFAULT_SEATS.duplicate()
var length := "classic"  ## "classic" or "quick"
var level := "medium"
var _seat_chips := []  ## Per colour: {kind: chip}
var _level_chips := {}
var _length_chips := {}
var _level_row: Control
var _length_line: Label
var _problem: Label
var _play: Button
var _puzzle_line: Label


static func create() -> AppScreen:
	return load("res://shell/screens/ludo_game_page.gd").new()


## Seats as saved: "you,empty,computer,empty". Anything odd gives the default.
static func seats_from(text: String) -> Array:
	var parts := Array(text.split(","))
	if parts.size() != L.COLOURS or parts.any(func(k: String) -> bool: return k not in KINDS):
		return DEFAULT_SEATS.duplicate()
	return parts


## Why these seats can't start a game, or "" if they can.
static func problem(p_seats: Array) -> String:
	var filled := p_seats.filter(func(k: String) -> bool: return k != "empty").size()
	var people := p_seats.filter(func(k: String) -> bool: return k == "you" or k == "player").size()
	if filled < 2:
		return "Choose at least two players."
	if people == 0:
		return "At least one seat needs a person: You or a Player."
	return ""


## A game a little way in, so previews look played.
static func sample_position() -> L.State:
	return L.from_dict({
		"seats": [true, true, true, true], "tokens_each": 4, "turn": 0, "phase": "roll", "dice": 6,
		"tokens": [[-1, 4, 22, 53], [-1, -1, 9, 31], [2, -1, 40, -1], [14, -1, -1, 27]],
	})


func _ready() -> void:
	seats = seats_from(Store.last("ludo_seats"))
	length = Store.last("ludo_length")
	if length not in ["classic", "quick"]:
		length = "classic"
	level = Store.last("level")
	if level not in ["easy", "medium", "hard"]:
		level = "medium"
	var col := page(true, 64, 40)
	col.add_child(top_bar("Ludo", Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, "ludo"))))

	var art := Ui.card(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 0, 34)
	art.add_child(LudoPreview.create(sample_position(), 520))
	col.add_child(art)
	col.add_child(Ui.muted(str(Games.info("ludo")["about"]), 28))
	var learn := Ui.card(Ui.WARM, Ui.ACCENT_LINE, 24)
	var lrow := Ui.hbox(20)
	lrow.add_child(Ui.icon("bulb", 56, Ui.ACCENT))
	var lw := Ui.vbox(0)
	lw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lw.add_child(Ui.heading("Learn to play", 34))
	lw.add_child(Ui.muted("Five tiny lessons on the real board, about two minutes.", 26))
	lrow.add_child(lw)
	lrow.add_child(Ui.icon("chevron-right", 48, Ui.MUTED))
	learn.add_child(lrow)
	Ui.on_tap(learn, _learn)
	col.add_child(learn)
	var pz := Ui.card(Ui.PANEL, Ui.LINE, 24)
	var prow := Ui.hbox(20)
	prow.add_child(Ui.icon("star", 56, Ui.ACCENT))
	var pw := Ui.vbox(0)
	pw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pw.add_child(Ui.heading("Puzzles", 34))
	_puzzle_line = Ui.muted("", 26)
	pw.add_child(_puzzle_line)
	prow.add_child(pw)
	prow.add_child(Ui.icon("chevron-right", 48, Ui.MUTED))
	pz.add_child(prow)
	Ui.on_tap(pz, _open_puzzles)
	col.add_child(pz)

	col.add_child(section("Players"))
	for c in L.COLOURS:
		var row := Ui.hbox(12)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(56, 56)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(Board.TONES[c][0], Board.TONES[c][1], 28, 4, 0))
		row.add_child(disc)
		var colour_label := Ui.label(L.COLOUR_NAMES[c], 28, Ui.INK, "bold")
		colour_label.custom_minimum_size.x = 110
		row.add_child(colour_label)
		var chips := {}
		for kind: String in KINDS:
			var chip := _chip(KIND_NAMES[kind])
			Ui.on_tap(chip, _set_seat.bind(c, kind))
			chips[kind] = chip
			row.add_child(chip)
		_seat_chips.append(chips)
		col.add_child(row)

	_level_row = Ui.hbox(14)
	var lv := Ui.label("Computer", 28, Ui.MUTED)
	lv.custom_minimum_size.x = 178
	_level_row.add_child(lv)
	for l: Array in [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"]]:
		var chip := _chip(l[1])
		Ui.on_tap(chip, _set_level.bind(l[0]))
		_level_chips[l[0]] = chip
		_level_row.add_child(chip)
	col.add_child(_level_row)

	var len_row := Ui.hbox(14)
	var gl := Ui.label("Game", 28, Ui.MUTED)
	gl.custom_minimum_size.x = 178
	len_row.add_child(gl)
	for g: Array in [["classic", "Classic"], ["quick", "Quick"]]:
		var chip := _chip(g[1])
		Ui.on_tap(chip, _set_length.bind(g[0]))
		_length_chips[g[0]] = chip
		len_row.add_child(chip)
	col.add_child(len_row)
	_length_line = Ui.muted("", 26)
	col.add_child(_length_line)

	_problem = Ui.label("", 28, Ui.ACCENT, "bold")
	_problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_problem)
	_play = Ui.button("Play", _start, true, 124)
	col.add_child(_play)
	col.add_child(_online_card())
	_refresh()


## Play online (D85): find players, or invite friends to a room with a code.
func _online_card() -> PanelContainer:
	var c := Ui.card(Ui.PANEL, Ui.LINE, 26)
	var row := Ui.hbox(24)
	row.add_child(Ui.icon("world", 60, Ui.MUTED))
	var words := Ui.vbox(12)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.heading("Play online", 36))
	words.add_child(Ui.muted("Find players, or invite friends with a code", 26))
	row.add_child(words)
	row.add_child(Ui.icon("chevron-right", 48, Ui.MUTED))
	c.add_child(row)
	Ui.on_tap(c, func() -> void: app.push(load("res://shell/screens/ludo_online_screen.gd").create()))
	return c


func _chip(text: String) -> PanelContainer:
	var c := PanelContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Ui.label(text, 26, Ui.INK, "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	c.add_child(l)
	return c


func _set_seat(colour: int, kind: String) -> void:
	if kind == "you":
		for c in L.COLOURS:
			if seats[c] == "you" and c != colour:
				seats[c] = "player"
	seats[colour] = kind
	_refresh()


func _set_level(l: String) -> void:
	level = l
	_refresh()


func _set_length(g: String) -> void:
	length = g
	_refresh()


func _refresh() -> void:
	for c in L.COLOURS:
		for kind: String in _seat_chips[c]:
			_style_chip(_seat_chips[c][kind], seats[c] == kind)
	for id: String in _level_chips:
		_style_chip(_level_chips[id], id == level)
	for id: String in _length_chips:
		_style_chip(_length_chips[id], id == length)
	_level_row.visible = seats.has("computer")
	var n := seats.filter(func(k: String) -> bool: return k != "empty").size()
	if length == "quick":
		_length_line.text = tr("Two tokens each: about %d minutes.") % (5 if n <= 2 else 10)
	else:
		_length_line.text = tr("All four tokens home: about %d minutes.") % (10 if n <= 2 else 25)
	var why := problem(seats)
	_problem.text = why
	_problem.visible = why != ""
	_play.disabled = why != ""


func _style_chip(chip: PanelContainer, on: bool) -> void:
	chip.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if on else Ui.WHITE, Ui.ACCENT if on else Ui.LINE, 26, 3, 14))
	(chip.get_child(0) as Label).add_theme_color_override("font_color", Color("#B5501A") if on else Ui.INK)


func on_show() -> void:
	if _puzzle_line != null:
		_puzzle_line.text = tr("%d puzzles, easiest first  ·  %d solved") % [Games.puzzles("ludo").size(), Store.puzzles_solved("ludo").size()]


func _open_puzzles() -> void:
	app.push(load("res://shell/screens/ludo_puzzle_screen.gd").create(Store.next_puzzle("ludo")))


func _learn() -> void:
	app.push(load("res://shell/screens/ludo_tutorial_screen.gd").create())


func _start() -> void:
	if problem(seats) != "":
		return
	Store.set_last("ludo_seats", ",".join(seats))
	Store.set_last("ludo_length", length)
	Store.set_last("level", level)
	var g: Dictionary = Store.data["games"]["ludo"]
	# The first time someone plays, offer the lessons once.
	if not bool(g["tutorial_done"]) and not bool(g["tutorial_offered"]) and int(g["played"]) == 0:
		g["tutorial_offered"] = true
		Store.save_data()
		Modal.show(app, "New to Ludo?", [Modal.text("Five tiny lessons on the real board teach it in about two minutes.")], [
			["Just play", _play_game],
			["Learn first", _learn, true],
		])
		return
	_play_game()


func _play_game() -> void:
	app.push(PlayScreen.create(seats, length, level))
