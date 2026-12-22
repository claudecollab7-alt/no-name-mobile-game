extends AppScreen
## The page for Hnefatafl (DISCUSSION.md section 41): what it is, the rules card, and the
## play options. The board chip picks 7 × 7 or 11 × 11 (D118); each keeps its own record,
## so the page's `game_id` is "hnefatafl7" or "hnefatafl11". Someone new starts on 7 × 7,
## and afterwards the page opens on the board last played. The sides aren't equal, so
## against the computer you choose a side, as with the tigers and goats: Attackers, King's
## side or Coin toss. In pass and play Player 1 attacks (the attackers move first).
## Below come the lessons and the puzzles, each board's own puzzle list.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const PlayScreen := preload("res://shell/screens/hnefatafl_play_screen.gd")
const IDS := ["hnefatafl7", "hnefatafl11"]

var game_id := "hnefatafl7"
var mode := ""
var level := ""
var side := "kings"  ## "attackers", "kings" or "toss"
var _mode_cards := {}
var _level_chips := {}
var _side_chips := {}
var _size_chips := {}
var _side_row: Control
var _art: PanelContainer
var _about: Label
var _puzzle_line: Label


static func create(id := "") -> AppScreen:
	var p: AppScreen = load("res://shell/screens/hnefatafl_game_page.gd").new()
	p.game_id = id if id in IDS else Store.last("hnefatafl")
	if p.game_id not in IDS:
		p.game_id = "hnefatafl7"
	return p


static func size_of(id: String) -> int:
	return 11 if id == "hnefatafl11" else 7


static func id_of(size: int) -> String:
	return "hnefatafl11" if size == 11 else "hnefatafl7"


## A game some way in, so previews look played: quiet moves only, nothing taken.
static func sample_position(size := 11) -> H.State:
	var s := H.new_game(size)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12 if size == 11 else 6
	for i in (10 if size == 11 else 6):
		var moves := H.legal_moves(s)
		var quiet := Array(moves).filter(func(m: int) -> bool:
			var a := H.after(s, m)
			return not H.is_over(a) and H.count(a, H.ATTACKER) + H.count(a, H.DEFENDER) == H.count(s, H.ATTACKER) + H.count(s, H.DEFENDER))
		H.play(s, quiet[rng.randi_range(0, quiet.size() - 1)])
	s.last_move = -1
	return s


func _has_lessons() -> bool:
	return bool(Games.info(game_id).get("lessons", true))


func _has_puzzles() -> bool:
	return not Games.puzzles(game_id).is_empty()


func _ready() -> void:
	mode = Store.last("mode")
	if mode not in ["computer", "pass"]:
		mode = "computer"
	level = Store.last("level")
	side = Store.last("tafl_side")
	if side not in ["attackers", "kings", "toss"]:
		side = "kings"
	var col := page(true, 64, 40)
	col.add_child(top_bar(Games.title(game_id), Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, game_id))))

	_art = Ui.card(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 0, 34)
	col.add_child(_art)

	var size_row := Ui.hbox(14)
	var size_label := Ui.label("Board", 28, Ui.MUTED)
	size_label.custom_minimum_size.x = 100
	size_row.add_child(size_label)
	for id: String in IDS:
		var chip := _chip(str(Games.info(id)["rules_name"]))
		Ui.on_tap(chip, _set_board.bind(id))
		_size_chips[id] = chip
		size_row.add_child(chip)
	col.add_child(size_row)
	_about = Ui.muted("", 28)
	col.add_child(_about)

	if _has_lessons():
		var learn := Ui.card(Ui.WARM, Ui.ACCENT_LINE, 24)
		var lrow := Ui.hbox(20)
		lrow.add_child(Ui.icon("bulb", 56, Ui.ACCENT))
		var lw := Ui.vbox(0)
		lw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lw.add_child(Ui.heading("Learn to play", 34))
		lw.add_child(Ui.muted("Short lessons on the real board, about two minutes.", 26))
		lrow.add_child(lw)
		lrow.add_child(Ui.icon("chevron-right", 48, Ui.MUTED))
		learn.add_child(lrow)
		Ui.on_tap(learn, _learn)
		col.add_child(learn)

	if _has_puzzles():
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
	col.add_child(_mode_card("pass", "users", "Pass and play", "Two people, one phone. Player 1 attacks and moves first."))
	if bool(Games.info(game_id).get("online", true)):
		var online := _mode_card("online", "world", "Play online", "Find a player, or invite a friend with a code")
		(online.get_meta("row") as HBoxContainer).add_child(Ui.icon("chevron-right", 48, Ui.MUTED))
		col.add_child(online)

	_side_row = Ui.hbox(14)
	var as_label := Ui.label("Play as", 28, Ui.MUTED)
	as_label.custom_minimum_size.x = 140
	_side_row.add_child(as_label)
	for s: Array in [["attackers", "Attackers"], ["kings", "King's side"], ["toss", "Coin toss"]]:
		var chip := _chip(s[1])
		Ui.on_tap(chip, _set_side.bind(s[0]))
		_side_chips[s[0]] = chip
		_side_row.add_child(chip)
	col.add_child(_side_row)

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


func _set_board(id: String) -> void:
	game_id = id
	Store.set_last("hnefatafl", id)
	_refresh()


func _set_mode(m: String) -> void:
	mode = m
	_refresh()


func _set_level(l: String) -> void:
	mode = "computer"
	level = l
	_refresh()


func _set_side(s: String) -> void:
	side = s
	_refresh()


func _refresh() -> void:
	_about.text = str(Games.info(game_id)["about"])
	for c in _art.get_children():
		_art.remove_child(c)
		c.queue_free()
	_art.add_child(HnefataflPreview.create(sample_position(size_of(game_id)), 560))
	if _puzzle_line != null:
		_puzzle_line.text = tr("%d puzzles, easiest first  ·  %d solved") % [Games.puzzles(game_id).size(), Store.puzzles_solved(game_id).size()]
	for id: String in _size_chips:
		_style_chip(_size_chips[id], id == game_id)
	for id: String in _mode_cards:
		var on := id == mode
		_mode_cards[id].add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.ACCENT if on else Ui.LINE, 36, 5 if on else 3, 26))
	for id: String in _level_chips:
		_style_chip(_level_chips[id], id == level and mode == "computer")
	for id: String in _side_chips:
		_style_chip(_side_chips[id], id == side)
	_side_row.visible = mode == "computer"


func _style_chip(chip: PanelContainer, on: bool) -> void:
	chip.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if on else Ui.WHITE, Ui.ACCENT if on else Ui.LINE, 26, 3, 16))
	(chip.get_child(0) as Label).add_theme_color_override("font_color", Color("#B5501A") if on else Ui.INK)


func on_show() -> void:
	if _about != null:
		_refresh()


func _open_puzzles() -> void:
	app.push(load("res://shell/screens/hnefatafl_puzzle_screen.gd").create(Store.next_puzzle(game_id)))


func _learn() -> void:
	app.push(load(str(Games.info(game_id)["tutorial"])).create(game_id))


func _start() -> void:
	Store.set_last("mode", mode)
	Store.set_last("level", level)
	Store.set_last("tafl_side", side)
	Store.set_last("hnefatafl", game_id)
	var g: Dictionary = Store.data["games"][game_id]
	# The first time someone plays, offer the lessons once.
	if _has_lessons() and not bool(g["tutorial_done"]) and not bool(g["tutorial_offered"]) and int(g["played"]) == 0:
		for id: String in IDS:  # The lessons count for both boards, so ask once.
			Store.data["games"][id]["tutorial_offered"] = true
		Store.save_data()
		Modal.show(app, tr("New to %s?") % tr(Games.title(game_id)), [Modal.text("Short lessons on the real board teach it in about two minutes.")], [
			["Just play", _play],
			["Learn first", _learn, true],
		])
		return
	_play()


func _play() -> void:
	var attacking := side == "attackers"
	if mode == "computer" and side == "toss":
		attacking = randi() % 2 == 0
	app.push(PlayScreen.create(game_id, mode, level, attacking, mode == "computer" and side == "toss"))
