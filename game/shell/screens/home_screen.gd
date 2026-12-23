extends AppScreen
## Play tab (D46; reworked D125): what to play, at a glance. A new player is shown where to
## start; after that the last games opened are one tap away. Then the daily puzzle, and
## every game as the same kind of tile (picture, name, what you do, players and time),
## grouped by what you do in it, with a row of filters to show one group.

const R := preload("res://games/aadupuli/rules/aadupuli_rules.gd")
const F := preload("res://games/fourinrow/four_rules.gd")
const S := preload("res://games/sowing/sowing_rules.gd")
const GamePage := preload("res://shell/screens/game_page.gd")
const SowingGamePage := preload("res://shell/screens/sowing_game_page.gd")
const FourGamePage := preload("res://shell/screens/four_game_page.gd")
const ReversiGamePage := preload("res://shell/screens/reversi_game_page.gd")
const MorrisGamePage := preload("res://shell/screens/morris_game_page.gd")
const FanoronaGamePage := preload("res://shell/screens/fanorona_game_page.gd")
const DotsGamePage := preload("res://shell/screens/dots_game_page.gd")
const HnefataflGamePage := preload("res://shell/screens/hnefatafl_game_page.gd")
const CheckersGamePage := preload("res://shell/screens/checkers_game_page.gd")
const LudoGamePage := preload("res://shell/screens/ludo_game_page.gd")
const SnakesGamePage := preload("res://shell/screens/snakes_game_page.gd")
const DayakattamGamePage := preload("res://shell/screens/dayakattam_game_page.gd")
const PachisiGamePage := preload("res://shell/screens/pachisi_game_page.gd")

## Every game: what you do in it, how many play and how long it takes.
const GAMES := {
	"fourinrow": ["Drop discs, line up four", "2 players", "3 min"],
	"dots": ["Draw lines, close boxes", "2 players", "3–8 min"],
	"reversi": ["Trap discs to flip them", "2 players", "8 min"],
	"morris": ["Line up three, take a stone", "2 players", "8 min"],
	"ludo": ["Race your tokens home", "2–4 players", "15 min"],
	"snakes": ["Climb ladders, dodge snakes", "2–4 players", "6–8 min"],
	"pachisi": ["Race home with a partner", "2–4 players", "7–19 min"],
	"dayakattam": ["Throw the sticks and race", "2–4 players", "8–25 min"],
	"aadupuli": ["Tigers hunt, goats trap them", "2 players", "8 min"],
	"baghchal": ["Four tigers, twenty goats", "2 players", "10 min"],
	"hnefatafl": ["Help the Viking king escape", "2 players", "8–20 min"],
	"checkers": ["Jump over pieces to take them", "2 players", "8–10 min"],
	"fanorona": ["Take a whole row at once", "2 players", "10 min"],
	"kalah": ["Fill your store with seeds", "2 players", "5 min"],
	"pallanguzhi": ["Keep sowing, then capture", "2 players", "6 min"],
	"oware": ["Capture twos and threes", "2 players", "6 min"],
}
## Filter, heading, what the group is about, and its games. In a group of three the first
## has a row to itself.
const GROUPS := [
	["Quick", "Quick to learn", "Simple rules, short games", ["fourinrow", "dots", "reversi", "morris"]],
	["Dice", "Roll and race", "A bit of luck, for 2 to 4 players", ["ludo", "snakes", "pachisi", "dayakattam"]],
	["Hunt", "Hunt and escape", "Two sides, each with its own goal", ["aadupuli", "baghchal", "hnefatafl"]],
	["Capture", "Take the pieces", "Think ahead and clear the board", ["checkers", "fanorona"]],
	["Seeds", "Sow the seeds", "Drop seeds round the pits and collect the most", ["kalah", "pallanguzhi", "oware"]],
]
const WORDS := Color("#50664A")  ## Small text on tiles: darker than MUTED, to read easily.
const ART := 228.0
const GROUND := ["aadupuli", "baghchal", "fourinrow", "kalah", "pallanguzhi", "oware"]  ## Boards whose picture has its own ground, which fills the frame.

var filter := "All"
var _hello: Label
var _greet: Label
var _avatar_slot: Control
var _top: VBoxContainer  ## Start here, or Jump back in.
var _top_shows: Variant = null
var _daily_title: Label
var _daily_sub: Label
var _daily_slot: Control
var _chips := {}
var _groups := {}


func _ready() -> void:
	var col := page()
	var head := Ui.hbox(20)
	var words := Ui.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_greet = Ui.label("", 28, Ui.MUTED)
	words.add_child(_greet)
	_hello = Ui.heading("", 56)
	words.add_child(_hello)
	head.add_child(words)
	_avatar_slot = Ui.hbox(0)
	Ui.on_tap(_avatar_slot, func() -> void: app.show_tab(3))
	head.add_child(_avatar_slot)
	col.add_child(head)

	_top = Ui.vbox(14)
	col.add_child(_top)
	col.add_child(_daily_card())

	var all := Ui.vbox(18)
	var title := Ui.heading("All games", 44)
	all.add_child(_gap(20))
	all.add_child(title)
	var row := Ui.hbox(12)
	for name: String in ["All"] + GROUPS.map(func(g: Array) -> String: return g[0]):
		var chip := PanelContainer.new()
		chip.custom_minimum_size.y = 96
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := Ui.label(name, 28, Ui.INK, "bold")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_child(l)
		Ui.on_tap(chip, set_filter.bind(name))
		_chips[name] = chip
		row.add_child(chip)
	all.add_child(row)
	col.add_child(all)

	for g: Array in GROUPS:
		var group := _group(g)
		_groups[g[0]] = group
		col.add_child(group)
	set_filter("All")


func on_show() -> void:
	_greet.text = Ui.greeting()
	_hello.text = tr("Hi, %s") % Store.player_name()
	for c in _avatar_slot.get_children():
		c.queue_free()
	_avatar_slot.add_child(Ui.avatar(Store.avatar(), Store.avatar_colour(), 112))
	_fill_top()
	var day := Daily.day_number()
	var done := Daily.tries_on(day) > 0
	var streak := Daily.streak()
	_daily_title.text = tr("Daily puzzle #%d") % day
	if done:
		_daily_sub.text = tr("Solved. %d-day streak, back tomorrow.") % streak
	elif streak > 0:
		_daily_sub.text = tr("Keep your %d-day streak going.") % streak
	else:
		_daily_sub.text = "One small challenge a day"
	for c in _daily_slot.get_children():
		c.queue_free()
	_daily_slot.add_child(Ui.pill("Done", Ui.SOFT, Color("#3B6D11"), 26) if done else Ui.pill("Solve", Ui.ACCENT, Ui.WHITE, 26))


# ---------- Finding a game ----------

## Shows one group of games, or "All".
func set_filter(name: String) -> void:
	filter = name
	for n: String in _chips:
		var on := n == name
		var b := Ui.box(Ui.ACCENT if on else Ui.PANEL, Ui.ACCENT if on else Ui.LINE, 48, 3, 8)
		(_chips[n] as PanelContainer).add_theme_stylebox_override("panel", b)
		(_chips[n].get_child(0) as Label).add_theme_color_override("font_color", Ui.WHITE if on else Ui.INK)
	for n: String in _groups:
		(_groups[n] as Control).visible = name == "All" or n == name


## Opens a game's page, and remembers it for Jump back in.
func open_game(id: String) -> void:
	Store.note_opened(id)
	match id:
		"aadupuli": app.push(GamePage.new())
		"baghchal": app.push(GamePage.create("baghchal"))
		"kalah", "pallanguzhi", "oware": app.push(SowingGamePage.create(id))
		"fourinrow": app.push(FourGamePage.create(id))
		"reversi": app.push(ReversiGamePage.create(id))
		"morris": app.push(MorrisGamePage.create(id))
		"fanorona": app.push(FanoronaGamePage.create(id))
		"dots": app.push(DotsGamePage.create())
		"hnefatafl": app.push(HnefataflGamePage.create())
		"checkers": app.push(CheckersGamePage.create())
		"ludo": app.push(LudoGamePage.create())
		"snakes": app.push(SnakesGamePage.create())
		"dayakattam": app.push(DayakattamGamePage.create())
		"pachisi": app.push(PachisiGamePage.create())


static func title_of(id: String) -> String:
	return Games.title({"dots": "dots3", "hnefatafl": "hnefatafl7"}.get(id, id))


# ---------- Building ----------

## The top of the page: where to start for a new player, else the last games opened.
func _fill_top() -> void:
	var recent := Store.recent_games().filter(func(id: String) -> bool: return GAMES.has(id))
	if _top_shows is Array and _top_shows == recent:
		return
	_top_shows = recent
	for c in _top.get_children():
		c.queue_free()
	if recent.is_empty():
		_top.add_child(Ui.heading("Start here", 44))
		_top.add_child(_start_card())
		return
	_top.add_child(Ui.heading("Jump back in", 44))
	var row := Ui.hbox(18)
	for id: String in recent:
		row.add_child(_tile(id, 180.0 if recent.size() == 3 else ART, recent.size() < 3, recent.size() == 1))
	_top.add_child(row)


func _start_card() -> PanelContainer:
	var card := _tile("aadupuli", 330.0, true)
	var buttons := Ui.hbox(16)
	buttons.add_child(Ui.button("Learn to play", _learn, true, 108))
	buttons.add_child(Ui.button("Play", open_game.bind("aadupuli"), false, 108))
	var words: VBoxContainer = card.get_meta("words")
	words.add_child(_gap(14))
	words.add_child(buttons)
	return card


func _learn() -> void:
	Store.note_opened("aadupuli")
	app.push(load("res://shell/screens/tutorial_screen.gd").create("aadupuli"))


func _daily_card() -> PanelContainer:
	var daily := Ui.card(Ui.WARM, Ui.ACCENT_LINE, 26)
	var row := Ui.hbox(22)
	row.add_child(Ui.icon("flame", 64, Ui.ACCENT))
	var words := Ui.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_title = Ui.heading("Daily puzzle", 36)
	words.add_child(_daily_title)
	_daily_sub = Ui.muted("", 28)
	_daily_sub.add_theme_color_override("font_color", WORDS)
	words.add_child(_daily_sub)
	row.add_child(words)
	_daily_slot = Ui.hbox(0)
	row.add_child(_daily_slot)
	daily.add_child(row)
	Ui.on_tap(daily, func() -> void: app.show_tab(1))
	return daily


func _group(g: Array) -> VBoxContainer:
	var v := Ui.vbox(18)
	var words := Ui.vbox(0)
	words.add_child(_gap(16))
	words.add_child(Ui.heading(g[1], 38))
	var about := Ui.muted(g[2], 28)
	about.add_theme_color_override("font_color", WORDS)
	words.add_child(about)
	v.add_child(words)
	var ids: Array = (g[3] as Array).duplicate()
	if ids.size() % 2 == 1:
		v.add_child(_tile(ids.pop_front(), ART, true, true))
	for i in range(0, ids.size(), 2):
		var row := Ui.hbox(18)
		row.add_child(_tile(ids[i], ART, true))
		row.add_child(_tile(ids[i + 1], ART, true))
		v.add_child(row)
	return v


## One game: its board, its name and, with `about`, what you do, who plays and how long.
## `beside` puts the words next to the board, for a tile with a row to itself.
func _tile(id: String, height: float, about: bool, beside := false) -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.set_meta("game", id)
	var v: BoxContainer = Ui.hbox(0) if beside else Ui.vbox(0)
	card.add_child(v)
	var art := PanelContainer.new()
	var frame := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	frame.corner_radius_bottom_right = 0
	if beside:
		frame.corner_radius_top_right = 0
	else:
		frame.corner_radius_bottom_left = 0
	frame.content_margin_top = 0 if GROUND.has(id) and id != "fourinrow" else 14
	frame.content_margin_bottom = 0 if GROUND.has(id) else 14
	art.add_theme_stylebox_override("panel", frame)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var picture := _art(id, height + 28.0 - frame.content_margin_top - frame.content_margin_bottom)
	if frame.content_margin_top == 0:
		(picture.get_child(0) as StillView).round_corners(frame)
	art.add_child(picture)
	v.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 22)
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(info)
	var words := Ui.vbox(2)
	if beside:
		words.alignment = BoxContainer.ALIGNMENT_CENTER
	var name := Ui.heading(title_of(id), 36 if about else 32)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(name)
	if about:
		for t: String in [GAMES[id][0], "%s  ·  %s" % [tr(GAMES[id][1]), tr(GAMES[id][2])]]:
			var l := Ui.muted(t, 28)
			l.add_theme_color_override("font_color", WORDS)
			words.add_child(l)
	info.add_child(words)
	card.set_meta("words", words)
	Ui.on_tap(card, open_game.bind(id))
	return card


## A game's board with a few moves played.
func _art(id: String, height: float) -> Control:
	match id:
		"aadupuli", "baghchal":
			var tiger := id == "aadupuli"
			var s := R.new_game() if tiger else R.new_game({"board": id})
			for m: int in ([R.encode(R.NONE, 8, R.NONE), R.encode(3, 9, R.NONE), R.encode(R.NONE, 15, R.NONE)] if tiger
					else [R.encode(R.NONE, 12, R.NONE), R.encode(0, 6, R.NONE), R.encode(R.NONE, 2, R.NONE)]):
				s = R.apply(s, m)
			return BoardPreview.create(s, height)
		"kalah", "pallanguzhi", "oware":
			var s := S.new_game(Games.rules_for(id))
			for m: int in [2, 9, 4]:
				if S.legal_moves(s).has(m):
					s = S.after(s, m)
			return SowingPreview.create(s, height, true)
		"fourinrow":
			var s := F.new_game()
			for c: int in [3, 3, 2, 4, 4]:
				F.drop(s, c)
			return FourPreview.create(s, height, true)
		"reversi": return ReversiPreview.create(ReversiGamePage.sample_position(), height, true)
		"morris": return MorrisPreview.create(MorrisGamePage.sample_position(), height, true)
		"fanorona": return FanoronaPreview.create(FanoronaGamePage.sample_position(), height, true)
		"dots": return DotsPreview.create(DotsGamePage.sample_position(3), height, true)
		"hnefatafl": return HnefataflPreview.create(HnefataflGamePage.sample_position(11), height, true)
		"checkers": return CheckersPreview.create(CheckersGamePage.sample_position(), height, true)
		"ludo": return LudoPreview.create(LudoGamePage.sample_position(), height, true)
		"snakes": return SnakesPreview.create(SnakesGamePage.sample_position("classic"), height, true)
		"dayakattam": return DayakattamPreview.create(DayakattamGamePage.sample_position(), height, true)
	return PachisiPreview.create(PachisiGamePage.sample_position(), height, true)


static func _gap(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
