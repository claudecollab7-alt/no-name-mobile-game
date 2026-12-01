extends AppScreen
## The page for Dayakattam (DISCUSSION.md section 36): what it is, the rules card, and the
## game to set up. Each colour's seat is You, a Player (pass and play), the Computer or
## Empty, as in Ludo (one You, at least two seats filled, at least one person). The
## computer's level applies to every computer seat. The first player is drawn at random.
## Five lessons teach the game (Learn to play), offered once the first time someone plays.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const LudoBoard := preload("res://games/ludo/board/ludo_board_view.gd")
const LudoPage := preload("res://shell/screens/ludo_game_page.gd")
const PlayScreen := preload("res://shell/screens/dayakattam_play_screen.gd")

const KINDS := ["you", "player", "computer", "empty"]
const KIND_NAMES := {"you": "You", "player": "Player", "computer": "Computer", "empty": "Empty"}

var seats: Array = LudoPage.DEFAULT_SEATS.duplicate()
var level := "medium"
var _seat_chips := []
var _level_chips := {}
var _level_row: Control
var _length_line: Label
var _problem: Label
var _play: Button
var _puzzle_line: Label


static func create() -> AppScreen:
	return load("res://shell/screens/dayakattam_game_page.gd").new()


## A game a little way in, so previews look played.
static func sample_position() -> D.State:
	return D.from_dict({
		"seats": [true, true, true, true], "turn": 0, "phase": "roll", "dice": 3, "cut": [true, false, true, false],
		"tokens": [[-1, 9, 30, 48], [4, -1, -1, 15], [3, 41, -1, -1], [0, 12, 20, -1]],
	})


func _ready() -> void:
	seats = LudoPage.seats_from(Store.last("dayakattam_seats"))
	level = Store.last("level")
	if level not in ["easy", "medium", "hard"]:
		level = "medium"
	var col := page(true, 64, 40)
	col.add_child(top_bar("Dayakattam", Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, "dayakattam"))))

	var art := Ui.card(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 0, 34)
	art.add_child(DayakattamPreview.create(sample_position(), 520))
	col.add_child(art)
	col.add_child(Ui.muted(str(Games.info("dayakattam")["about"]), 28))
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
	for c in D.COLOURS:
		var row := Ui.hbox(12)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(56, 56)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(LudoBoard.TONES[c][0], LudoBoard.TONES[c][1], 28, 4, 0))
		row.add_child(disc)
		var colour_label := Ui.label(D.COLOUR_NAMES[c], 28, Ui.INK, "bold")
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
	_length_line = Ui.muted("", 26)
	col.add_child(_length_line)

	_problem = Ui.label("", 28, Ui.ACCENT, "bold")
	_problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_problem)
	_play = Ui.button("Play", _start, true, 124)
	col.add_child(_play)
	col.add_child(_online_card())
	_refresh()


## Play online: find players, or invite friends with a code.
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
	Ui.on_tap(c, func() -> void: app.push(load("res://shell/screens/ludo_online_screen.gd").create("dayakattam")))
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
		for c in D.COLOURS:
			if seats[c] == "you" and c != colour:
				seats[c] = "player"
	seats[colour] = kind
	_refresh()


func _set_level(l: String) -> void:
	level = l
	_refresh()


func _refresh() -> void:
	for c in D.COLOURS:
		for kind: String in _seat_chips[c]:
			_style_chip(_seat_chips[c][kind], seats[c] == kind)
	for id: String in _level_chips:
		_style_chip(_level_chips[id], id == level)
	_level_row.visible = seats.has("computer")
	var n := seats.filter(func(k: String) -> bool: return k != "empty").size()
	_length_line.text = tr("About %d minutes.") % (8 if n <= 2 else (15 if n == 3 else 25))
	var why := LudoPage.problem(seats)
	_problem.text = why
	_problem.visible = why != ""
	_play.disabled = why != ""


func _style_chip(chip: PanelContainer, on: bool) -> void:
	chip.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if on else Ui.WHITE, Ui.ACCENT if on else Ui.LINE, 26, 3, 14))
	(chip.get_child(0) as Label).add_theme_color_override("font_color", Color("#B5501A") if on else Ui.INK)


func on_show() -> void:
	if _puzzle_line != null:
		_puzzle_line.text = tr("%d puzzles, easiest first  ·  %d solved") % [Games.puzzles("dayakattam").size(), Store.puzzles_solved("dayakattam").size()]


func _open_puzzles() -> void:
	app.push(load("res://shell/screens/dayakattam_puzzle_screen.gd").create(Store.next_puzzle("dayakattam")))


func _learn() -> void:
	app.push(load("res://shell/screens/dayakattam_tutorial_screen.gd").create())


func _start() -> void:
	if LudoPage.problem(seats) != "":
		return
	Store.set_last("dayakattam_seats", ",".join(seats))
	Store.set_last("level", level)
	var g: Dictionary = Store.data["games"]["dayakattam"]
	# The first time someone plays, offer the lessons once.
	if not bool(g["tutorial_done"]) and not bool(g["tutorial_offered"]) and int(g["played"]) == 0:
		g["tutorial_offered"] = true
		Store.save_data()
		Modal.show(app, "New to Dayakattam?", [Modal.text("Five tiny lessons on the real board teach it in about two minutes.")], [
			["Just play", _play_game],
			["Learn first", _learn, true],
		])
		return
	_play_game()


func _play_game() -> void:
	app.push(PlayScreen.create(seats, level))
