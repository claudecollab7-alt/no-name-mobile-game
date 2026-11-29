extends AppScreen
## The page for Checkers (DISCUSSION.md section 33): what it is, the rules card, and the
## play options. The rules chip picks English or International (D80); each keeps its own
## record, so the page's `game_id` is "checkers" or "checkers_intl". Against the computer
## you choose who moves first (D79): Play first, Play second or Coin toss; online, you
## pick first, second or either, matched only with players on the same rules. Five
## lessons for the chosen rules are offered once, the first time you press Play. Each rule
## set has its own puzzles, worked through easiest first.

const C := preload("res://games/checkers/checkers_rules.gd")
const PlayScreen := preload("res://shell/screens/checkers_play_screen.gd")
const IDS := ["checkers", "checkers_intl"]

var game_id := "checkers"
var mode := ""
var level := ""
var seat := "first"  ## "first", "second" or "toss"
var _mode_cards := {}
var _level_chips := {}
var _seat_chips := {}
var _rules_chips := {}
var _seat_row: Control
var _about: Label
var _learn_line: Label
var _puzzle_line: Label


static func create(id := "") -> AppScreen:
	var p: AppScreen = load("res://shell/screens/checkers_game_page.gd").new()
	p.game_id = id if id in IDS else Store.last("checkers")
	if p.game_id not in IDS:
		p.game_id = "checkers"
	return p


static func variant_of(id: String) -> String:
	return C.INTERNATIONAL if id == "checkers_intl" else C.ENGLISH


## A position a few moves in, so previews look played.
static func sample_position(variant := C.ENGLISH) -> C.State:
	var s := C.new_game(variant)
	for k: int in [2, 4, 1, 3]:
		var moves := C.legal_moves(s)
		C.play(s, moves[mini(k, moves.size() - 1)])
	return s


func _ready() -> void:
	mode = Store.last("mode")
	if mode not in ["computer", "pass"]:
		mode = "computer"
	level = Store.last("level")
	seat = Store.last("seat")
	if seat not in ["first", "second", "toss"]:
		seat = "first"
	var col := page(true, 64, 40)
	col.add_child(top_bar("Checkers", Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, game_id))))

	var art := Ui.card(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 0, 34)
	art.add_child(CheckersPreview.create(sample_position(), 520))
	col.add_child(art)

	var rules_row := Ui.hbox(14)
	var rules_label := Ui.label("Rules", 28, Ui.MUTED)
	rules_label.custom_minimum_size.x = 100
	rules_row.add_child(rules_label)
	for id: String in IDS:
		var chip := _chip(str(Games.info(id)["rules_name"]))
		Ui.on_tap(chip, _set_rules.bind(id))
		_rules_chips[id] = chip
		rules_row.add_child(chip)
	col.add_child(rules_row)
	_about = Ui.muted("", 28)
	col.add_child(_about)
	var learn := Ui.card(Ui.WARM, Ui.ACCENT_LINE, 24)
	var lrow := Ui.hbox(20)
	lrow.add_child(Ui.icon("bulb", 56, Ui.ACCENT))
	var lw := Ui.vbox(0)
	lw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lw.add_child(Ui.heading("Learn to play", 34))
	_learn_line = Ui.muted("", 26)
	lw.add_child(_learn_line)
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

	col.add_child(section("Play"))
	var cpu := _mode_card("computer", "robot", "Against the computer", "")
	var chips := Ui.hbox(14)
	for l: Array in [["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"]]:
		var chip := _chip(l[1])
		Ui.on_tap(chip, _set_level.bind(l[0]))
		_level_chips[l[0]] = chip
		chips.add_child(chip)
	(cpu.get_meta("words") as VBoxContainer).add_child(chips)
	col.add_child(cpu)
	col.add_child(_mode_card("pass", "users", "Pass and play", "Two people, one phone. Player 1 is Black and moves first."))
	var online := _mode_card("online", "world", "Play online", "Find a player, or invite a friend with a code")
	(online.get_meta("row") as HBoxContainer).add_child(Ui.icon("chevron-right", 48, Ui.MUTED))
	col.add_child(online)

	_seat_row = Ui.hbox(14)
	var as_label := Ui.label("Play", 28, Ui.MUTED)
	as_label.custom_minimum_size.x = 100
	_seat_row.add_child(as_label)
	for s: Array in [["first", "First"], ["second", "Second"], ["toss", "Coin toss"]]:
		var chip := _chip(s[1])
		Ui.on_tap(chip, _set_seat.bind(s[0]))
		_seat_chips[s[0]] = chip
		_seat_row.add_child(chip)
	col.add_child(_seat_row)
	col.add_child(Ui.muted("Black moves first. Choose who starts.", 26))

	col.add_child(Ui.button("Play", _start, true, 124))
	_refresh()


func _mode_card(id: String, icon_name: String, title: String, sub: String) -> PanelContainer:
	var c := Ui.card(Ui.PANEL, Ui.LINE, 26)
	var row := Ui.hbox(24)
	row.add_child(Ui.icon(icon_name, 60, Ui.ACCENT if id == "computer" else Ui.MUTED))
	var words := Ui.vbox(12)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.heading(title, 36))
	if sub != "":
		words.add_child(Ui.muted(sub, 26))
	row.add_child(words)
	c.add_child(row)
	c.set_meta("words", words)
	c.set_meta("row", row)
	if id == "online":
		Ui.on_tap(c, func() -> void: app.push(load("res://shell/screens/online_screen.gd").create(game_id)))
	else:
		Ui.on_tap(c, _set_mode.bind(id))
		_mode_cards[id] = c
	return c


func _chip(text: String) -> PanelContainer:
	var c := PanelContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Ui.label(text, 28, Ui.INK, "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(l)
	return c


func _set_rules(id: String) -> void:
	game_id = id
	Store.set_last("checkers", id)
	_refresh()


func _set_mode(m: String) -> void:
	mode = m
	_refresh()


func _set_level(l: String) -> void:
	mode = "computer"
	level = l
	_refresh()


func _set_seat(s: String) -> void:
	seat = s
	_refresh()


func _refresh() -> void:
	_about.text = str(Games.info(game_id)["about"])
	_learn_line.text = tr("Five tiny lessons on %s rules, about two minutes.") % tr(str(Games.info(game_id)["rules_name"]))
	_puzzle_line.text = tr("%d %s puzzles, easiest first  ·  %d solved") % [
		Games.puzzles(game_id).size(), tr(str(Games.info(game_id)["rules_name"])), Store.puzzles_solved(game_id).size()]
	for id: String in _rules_chips:
		_style_chip(_rules_chips[id], id == game_id)
	for id: String in _mode_cards:
		var on := id == mode
		_mode_cards[id].add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.ACCENT if on else Ui.LINE, 36, 5 if on else 3, 26))
	for id: String in _level_chips:
		_style_chip(_level_chips[id], id == level and mode == "computer")
	for id: String in _seat_chips:
		_style_chip(_seat_chips[id], id == seat)
	_seat_row.visible = mode == "computer"


func _style_chip(chip: PanelContainer, on: bool) -> void:
	chip.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if on else Ui.WHITE, Ui.ACCENT if on else Ui.LINE, 26, 3, 16))
	(chip.get_child(0) as Label).add_theme_color_override("font_color", Color("#B5501A") if on else Ui.INK)


func on_show() -> void:
	if _puzzle_line != null:
		_refresh()


func _open_puzzles() -> void:
	app.push(load("res://shell/screens/checkers_puzzle_screen.gd").create(Store.next_puzzle(game_id)))


func _learn() -> void:
	app.push(load("res://shell/screens/checkers_tutorial_screen.gd").create(game_id))


func _start() -> void:
	Store.set_last("mode", mode)
	Store.set_last("level", level)
	Store.set_last("seat", seat)
	Store.set_last("checkers", game_id)
	var g: Dictionary = Store.data["games"][game_id]
	# The first time someone plays these rules, offer the lessons once.
	if not bool(g["tutorial_done"]) and not bool(g["tutorial_offered"]) and int(g["played"]) == 0:
		g["tutorial_offered"] = true
		Store.save_data()
		Modal.show(app, tr("New to %s?") % tr(Games.title(game_id)), [Modal.text("Five tiny lessons on the real board teach it in about two minutes.")], [
			["Just play", _play],
			["Learn first", _learn, true],
		])
		return
	_play()


func _play() -> void:
	var first := seat != "second"
	if mode == "computer" and seat == "toss":
		first = randi() % 2 == 0
	app.push(PlayScreen.create(game_id, mode, level, first, mode == "computer" and seat == "toss"))
