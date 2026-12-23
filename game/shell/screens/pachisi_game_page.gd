extends AppScreen
## The page for Pachisi (DISCUSSION.md section 42): what it is, the rules card, and the
## game to set up. Partners or Alone is chosen here (D121). Each colour's seat is You, a
## Player (pass and play), the Computer or Empty, as in Ludo. In Partners all four colours
## play, so the fourth choice reads "Partner": that colour is played by whoever plays its
## partner, so two people can each play a team's two colours, and You alone can play both
## of yours. The computer's level applies to every computer seat. The first player is drawn
## at random. Play online opens the race-game online page for Pachisi, where Partners or
## Alone is chosen again. Six lessons teach the game (Learn to play), offered once the first
## time someone plays, and the Puzzles card opens the next unsolved puzzle.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Board := preload("res://games/pachisi/board/pachisi_board_view.gd")
const LudoPage := preload("res://shell/screens/ludo_game_page.gd")
const PlayScreen := preload("res://shell/screens/pachisi_play_screen.gd")

const KINDS := ["you", "player", "computer", "empty"]
const KIND_NAMES := {"you": "You", "player": "Player", "computer": "Computer", "empty": "Empty"}
const DEFAULT_SEATS := ["you", "computer", "computer", "computer"]

var seats: Array = DEFAULT_SEATS.duplicate()
var partners := true
var level := "medium"
var _seat_chips := []
var _mode_chips := {}
var _level_chips := {}
var _level_row: Control
var _team_line: Label
var _length_line: Label
var _problem: Label
var _play: Button
var _puzzle_line: Label


static func create() -> AppScreen:
	return load("res://shell/screens/pachisi_game_page.gd").new()


static func seats_from(text: String) -> Array:
	var parts := Array(text.split(","))
	if parts.size() != P.COLOURS or parts.any(func(k: String) -> bool: return k not in KINDS):
		return DEFAULT_SEATS.duplicate()
	return parts


## Why these seats can't start a game, or "" if they can.
static func problem(p_seats: Array, p_partners: bool) -> String:
	if not p_partners:
		return LudoPage.problem(p_seats)
	for team in 2:
		if p_seats[team] == "empty" and p_seats[team + 2] == "empty":
			var names := [TranslationServer.translate(P.COLOUR_NAMES[team]), TranslationServer.translate(P.COLOUR_NAMES[team + 2])]
			return TranslationServer.translate("Each team needs a player: choose who plays %s or %s.") % names
	if not p_seats.has("you") and not p_seats.has("player"):
		return "At least one seat needs a person: You or a Player."
	return ""


## A Partners game a little way in, so previews look played.
static func sample_position() -> P.State:
	return P.from_dict({
		"game": "pachisi", "partners": true, "seats": [true, true, true, true], "tokens_each": 4,
		"turn": 0, "phase": "roll", "dice": 10, "started": [true, true, true, true],
		"tokens": [[-1, 6, 30, 83], [-1, 11, 33, 33], [5, 40, 40, -1], [-1, -1, -1, 70]],
	})


func _ready() -> void:
	seats = seats_from(Store.last("pachisi_seats"))
	partners = Store.last("pachisi_mode") != "alone"
	level = Store.last("level")
	if level not in ["easy", "medium", "hard"]:
		level = "medium"
	var col := page(true, 64, 40)
	col.add_child(top_bar("Pachisi", Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, "pachisi"))))

	var art := Ui.card(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 0, 34)
	art.add_child(PachisiPreview.create(sample_position(), 560))
	col.add_child(art)
	col.add_child(Ui.muted(str(Games.info("pachisi")["about"]), 28))
	var learn := Ui.card(Ui.WARM, Ui.ACCENT_LINE, 24)
	var lrow := Ui.hbox(20)
	lrow.add_child(Ui.icon("bulb", 56, Ui.ACCENT))
	var lw := Ui.vbox(0)
	lw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lw.add_child(Ui.heading("Learn to play", 34))
	lw.add_child(Ui.muted("Six tiny lessons on the real cloth, about three minutes.", 26))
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

	col.add_child(section("Game"))
	var mode_row := Ui.hbox(14)
	for m: Array in [["partners", "Partners"], ["alone", "Alone"]]:
		var chip := _chip(m[1])
		Ui.on_tap(chip, _set_mode.bind(m[0] == "partners"))
		_mode_chips[m[0]] = chip
		mode_row.add_child(chip)
	col.add_child(mode_row)
	_team_line = Ui.muted("", 26)
	_team_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_team_line)

	col.add_child(section("Players"))
	for c in P.COLOURS:
		var row := Ui.hbox(12)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(56, 56)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(Board.TONES[c][0], Board.TONES[c][1], 28, 4, 0))
		row.add_child(disc)
		var colour_label := Ui.label(P.COLOUR_NAMES[c], 28, Ui.INK, "bold")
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
	_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	Ui.on_tap(c, func() -> void: app.push(load("res://shell/screens/ludo_online_screen.gd").create("pachisi")))
	return c


func _chip(text: String) -> PanelContainer:
	var c := PanelContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Ui.label(text, 26, Ui.INK, "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	c.add_child(l)
	return c


func _set_mode(p_partners: bool) -> void:
	partners = p_partners
	_refresh()


func _set_seat(colour: int, kind: String) -> void:
	if kind == "you":
		for c in P.COLOURS:
			if seats[c] == "you" and c != colour:
				seats[c] = "player"
	seats[colour] = kind
	_refresh()


func _set_level(l: String) -> void:
	level = l
	_refresh()


func _refresh() -> void:
	_style_chip(_mode_chips["partners"], partners)
	_style_chip(_mode_chips["alone"], not partners)
	for c in P.COLOURS:
		for kind: String in _seat_chips[c]:
			_style_chip(_seat_chips[c][kind], seats[c] == kind)
		var empty_label := _seat_chips[c]["empty"].get_child(0) as Label
		empty_label.text = tr("Partner") if partners else tr("Empty")
	for id: String in _level_chips:
		_style_chip(_level_chips[id], id == level)
	var played := PlayScreen.resolve(seats, partners)
	_level_row.visible = played.has("computer")
	if partners:
		_team_line.text = tr("Red and Green play against Yellow and Black, partners sitting opposite. Choose Partner to play a colour with its partner's player.")
		_length_line.text = tr("About %d minutes.") % 17
	else:
		_team_line.text = tr("Each for themselves, 2 to 4 players. The others play on for the places.")
		var n := seats.filter(func(k: String) -> bool: return k != "empty").size()
		_length_line.text = tr("About %d minutes.") % (7 if n <= 2 else (13 if n == 3 else 19))
	var why := problem(seats, partners)
	_problem.text = why
	_problem.visible = why != ""
	_play.disabled = why != ""


func _style_chip(chip: PanelContainer, on: bool) -> void:
	chip.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if on else Ui.WHITE, Ui.ACCENT if on else Ui.LINE, 26, 3, 14))
	(chip.get_child(0) as Label).add_theme_color_override("font_color", Color("#B5501A") if on else Ui.INK)


func _start() -> void:
	if problem(seats, partners) != "":
		return
	Store.set_last("pachisi_seats", ",".join(seats))
	Store.set_last("pachisi_mode", "partners" if partners else "alone")
	Store.set_last("level", level)
	var g: Dictionary = Store.data["games"]["pachisi"]
	# The first time someone plays, offer the lessons once.
	if not bool(g["tutorial_done"]) and not bool(g["tutorial_offered"]) and int(g["played"]) == 0:
		g["tutorial_offered"] = true
		Store.save_data()
		Modal.show(app, "New to Pachisi?", [Modal.text("Six tiny lessons on the real cloth teach it in about three minutes.")], [
			["Just play", _play_game],
			["Learn first", _learn, true],
		])
		return
	_play_game()


func _play_game() -> void:
	app.push(PlayScreen.create(seats, partners, level))


func on_show() -> void:
	if _puzzle_line != null:
		_puzzle_line.text = tr("%d puzzles, easiest first  ·  %d solved") % [Games.puzzles("pachisi").size(), Store.puzzles_solved("pachisi").size()]


func _open_puzzles() -> void:
	app.push(load("res://shell/screens/pachisi_puzzle_screen.gd").create(Store.next_puzzle("pachisi")))


func _learn() -> void:
	app.push(load("res://shell/screens/pachisi_tutorial_screen.gd").create())
