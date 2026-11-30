extends AppScreen
## The page for Snakes and Ladders (DISCUSSION.md section 35): what it is, the rules card,
## and the game to set up. A board chip chooses Classic or Paramapadham (D91); each
## colour's seat is You, a Player (pass and play), the Computer or Empty, as in Ludo (one
## You, at least two seats filled, at least one person). There are no computer levels:
## the roll decides every move. The first player is drawn at random each game. A short
## walkthrough teaches the game (Learn to play), offered once the first time someone plays.

const S := preload("res://games/snakes/snakes_rules.gd")
const LudoBoard := preload("res://games/ludo/board/ludo_board_view.gd")
const LudoPage := preload("res://shell/screens/ludo_game_page.gd")
const PlayScreen := preload("res://shell/screens/snakes_play_screen.gd")

const KINDS := ["you", "player", "computer", "empty"]
const KIND_NAMES := {"you": "You", "player": "Player", "computer": "Computer", "empty": "Empty"}

var seats: Array = LudoPage.DEFAULT_SEATS.duplicate()
var board := S.CLASSIC
var _seat_chips := []  ## Per colour: {kind: chip}
var _board_chips := {}
var _board_line: Label
var _art: Control
var _problem: Label
var _play: Button


static func create() -> AppScreen:
	return load("res://shell/screens/snakes_game_page.gd").new()


## The records' game id for a board: "snakes" (classic) or "paramapadham".
static func game_id(p_board: String) -> String:
	return "paramapadham" if p_board == S.PARAMAPADHAM else "snakes"


## A game a little way in, so previews look played.
static func sample_position(p_board: String) -> S.State:
	var s := S.new_game(p_board, [true, true, true, true], 0)
	s.pos = [23, 47, 9, 66] if p_board == S.CLASSIC else [27, 64, 9, 88]
	return s


func _ready() -> void:
	seats = LudoPage.seats_from(Store.last("snakes_seats"))
	board = Store.last("snakes_board")
	if board not in [S.CLASSIC, S.PARAMAPADHAM]:
		board = S.CLASSIC
	var col := page(true, 64, 40)
	col.add_child(top_bar("Snakes and Ladders", Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, game_id(board)))))

	_art = Ui.card(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 0, 34)
	col.add_child(_art)
	col.add_child(Ui.muted(str(Games.info("snakes")["about"]), 28))
	var learn := Ui.card(Ui.WARM, Ui.ACCENT_LINE, 24)
	var lrow := Ui.hbox(20)
	lrow.add_child(Ui.icon("bulb", 56, Ui.ACCENT))
	var lw := Ui.vbox(0)
	lw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lw.add_child(Ui.heading("Learn to play", 34))
	lw.add_child(Ui.muted("A quick walkthrough on the real board, under a minute.", 26))
	lrow.add_child(lw)
	lrow.add_child(Ui.icon("chevron-right", 48, Ui.MUTED))
	learn.add_child(lrow)
	Ui.on_tap(learn, _learn)
	col.add_child(learn)

	var brow := Ui.hbox(14)
	var bl := Ui.label("Board", 28, Ui.MUTED)
	bl.custom_minimum_size.x = 140
	brow.add_child(bl)
	for b: Array in [[S.CLASSIC, "Classic"], [S.PARAMAPADHAM, "Paramapadham"]]:
		var chip := _chip(b[1])
		Ui.on_tap(chip, _set_board.bind(b[0]))
		_board_chips[b[0]] = chip
		brow.add_child(chip)
	col.add_child(brow)
	_board_line = Ui.muted("", 26)
	_board_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_board_line)

	col.add_child(section("Players"))
	for c in S.COLOURS:
		var row := Ui.hbox(12)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(56, 56)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(LudoBoard.TONES[c][0], LudoBoard.TONES[c][1], 28, 4, 0))
		row.add_child(disc)
		var colour_label := Ui.label(S.COLOUR_NAMES[c], 28, Ui.INK, "bold")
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

	_problem = Ui.label("", 28, Ui.ACCENT, "bold")
	_problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_problem)
	_play = Ui.button("Play", _start, true, 124)
	col.add_child(_play)
	col.add_child(_online_card())
	_refresh()


## Play online (D85, D91): find players, or invite friends with a code.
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
	Ui.on_tap(c, func() -> void: app.push(load("res://shell/screens/ludo_online_screen.gd").create("snakes")))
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
		for c in S.COLOURS:
			if seats[c] == "you" and c != colour:
				seats[c] = "player"
	seats[colour] = kind
	_refresh()


func _set_board(b: String) -> void:
	board = b
	_refresh()


func _refresh() -> void:
	for c in S.COLOURS:
		for kind: String in _seat_chips[c]:
			_style_chip(_seat_chips[c][kind], seats[c] == kind)
	for id: String in _board_chips:
		_style_chip(_board_chips[id], id == board)
	_board_line.text = str(Games.info(game_id(board))["line"])
	for child in _art.get_children():
		child.queue_free()
	_art.add_child(SnakesPreview.create(sample_position(board), 520))
	var why := LudoPage.problem(seats)
	_problem.text = why
	_problem.visible = why != ""
	_play.disabled = why != ""


func _style_chip(chip: PanelContainer, on: bool) -> void:
	chip.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if on else Ui.WHITE, Ui.ACCENT if on else Ui.LINE, 26, 3, 14))
	(chip.get_child(0) as Label).add_theme_color_override("font_color", Color("#B5501A") if on else Ui.INK)


func _learn() -> void:
	app.push(load("res://shell/screens/snakes_tutorial_screen.gd").create())


func _start() -> void:
	if LudoPage.problem(seats) != "":
		return
	Store.set_last("snakes_seats", ",".join(seats))
	Store.set_last("snakes_board", board)
	var g: Dictionary = Store.data["games"]["snakes"]
	# The first time someone plays, offer the walkthrough once.
	if not bool(g["tutorial_done"]) and not bool(g["tutorial_offered"]) and int(g["played"]) == 0 and Store.game_stat("paramapadham", "played") == 0:
		g["tutorial_offered"] = true
		Store.save_data()
		Modal.show(app, "New to Snakes and Ladders?", [Modal.text("A quick walkthrough on the real board shows how it works in under a minute.")], [
			["Just play", _play_game],
			["Learn first", _learn, true],
		])
		return
	_play_game()


func _play_game() -> void:
	app.push(PlayScreen.create(seats, board))
