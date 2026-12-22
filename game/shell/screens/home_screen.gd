extends AppScreen
## Play tab: greeting, daily puzzle card, and the game shelf (D46, D48).

const R := preload("res://games/aadupuli/rules/aadupuli_rules.gd")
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
const F := preload("res://games/fourinrow/four_rules.gd")
const S := preload("res://games/sowing/sowing_rules.gd")

var _hello: Label
var _greet: Label
var _avatar_slot: Control
var _daily_title: Label
var _daily_sub: Label
var _daily_slot: Control


func _ready() -> void:
	var col := page()

	var head := Ui.hbox(20)
	var words := Ui.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_greet = Ui.label("", 28, Ui.MUTED)
	words.add_child(_greet)
	_hello = Ui.heading("", 62)
	words.add_child(_hello)
	head.add_child(words)
	_avatar_slot = Ui.hbox(0)
	Ui.on_tap(_avatar_slot, func() -> void: app.show_tab(3))
	head.add_child(_avatar_slot)
	col.add_child(head)

	# Daily puzzle card.
	var daily := Ui.card(Ui.WARM, Ui.ACCENT_LINE, 26)
	var drow := Ui.hbox(22)
	drow.add_child(Ui.icon("flame", 64, Ui.ACCENT))
	var dw := Ui.vbox(0)
	dw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_title = Ui.heading("Daily puzzle", 36)
	dw.add_child(_daily_title)
	_daily_sub = Ui.muted("A new challenge every day. Build your streak.", 26)
	dw.add_child(_daily_sub)
	drow.add_child(dw)
	_daily_slot = Ui.hbox(0)
	drow.add_child(_daily_slot)
	daily.add_child(drow)
	Ui.on_tap(daily, func() -> void: app.show_tab(1))
	col.add_child(daily)

	col.add_child(Ui.heading("Games", 40))

	# Tiger & Goat: the featured game card.
	var game := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var gcol := Ui.vbox(0)
	game.add_child(gcol)
	var art := PanelContainer.new()
	art.add_theme_stylebox_override("panel", _top_rounded(Ui.MEADOW_DEEP))
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	var preview_state := R.new_game()
	for m: int in [R.encode(R.NONE, 8, R.NONE), R.encode(3, 9, R.NONE), R.encode(R.NONE, 15, R.NONE)]:
		preview_state = R.apply(preview_state, m)
	art.add_child(BoardPreview.create(preview_state, 400))
	gcol.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	gcol.add_child(info)
	var irow := Ui.hbox(20)
	info.add_child(irow)
	var iw := Ui.vbox(0)
	iw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iw.add_child(Ui.heading("Tiger & Goat", 44))
	iw.add_child(Ui.muted("Hunt or trap  ·  2 players  ·  about 8 min", 26))
	irow.add_child(iw)
	var play := Ui.button("Play", _open_game, true, 96)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_END
	irow.add_child(play)
	Ui.on_tap(game, _open_game)
	col.add_child(game)
	col.add_child(_bagh_card())

	# The seed games, side by side.
	var seeds := Ui.hbox(18)
	for id: String in ["kalah", "pallanguzhi", "oware"]:
		seeds.add_child(_seed_card(id))
	col.add_child(seeds)
	col.add_child(_four_card())
	col.add_child(_reversi_card())
	col.add_child(_checkers_card())
	col.add_child(_morris_card())
	col.add_child(_fanorona_card())
	col.add_child(_dots_card())
	col.add_child(_hnefatafl_card())
	col.add_child(_ludo_card())
	col.add_child(_snakes_card())
	col.add_child(_dayakattam_card())
	col.add_child(_pachisi_card())

	# More games, coming soon (D48).
	var more := Ui.hbox(18)
	for g: Array in [["More", "plus"]]:
		var c := Ui.card(Ui.PANEL, Ui.LINE, 20, 30)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.modulate = Color(1, 1, 1, 0.8)
		var v := Ui.vbox(6)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var ic := Ui.icon(g[1], 56, Ui.MUTED)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var name := Ui.heading(g[0], 30)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(name)
		var soon := Ui.soon_pill()
		soon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(soon)
		c.add_child(v)
		more.add_child(c)
	col.add_child(more)


func on_show() -> void:
	_greet.text = Ui.greeting()
	_hello.text = tr("Hi, %s") % Store.player_name()
	for c in _avatar_slot.get_children():
		c.queue_free()
	_avatar_slot.add_child(Ui.avatar(Store.avatar(), Store.avatar_colour(), 120))
	var day := Daily.day_number()
	var done := Daily.tries_on(day) > 0
	var streak := Daily.streak()
	_daily_title.text = tr("Daily puzzle #%d") % day
	if done:
		_daily_sub.text = tr("Solved. %d-day streak, back tomorrow.") % streak
	elif streak > 0:
		_daily_sub.text = tr("Keep your %d-day streak going.") % streak
	else:
		_daily_sub.text = "A new challenge every day. Build your streak."
	for c in _daily_slot.get_children():
		c.queue_free()
	_daily_slot.add_child(Ui.pill("Done", Ui.SOFT, Color("#3B6D11"), 24) if done else Ui.pill("Solve", Ui.ACCENT, Ui.WHITE, 24))


func _open_game() -> void:
	app.push(GamePage.new())


## Bagh-Chal (D65): its own card, the square board beside the words.
func _bagh_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	var s := R.new_game({"board": "baghchal"})
	for m: int in [R.encode(R.NONE, 12, R.NONE), R.encode(0, 6, R.NONE), R.encode(R.NONE, 2, R.NONE)]:
		s = R.apply(s, m)
	art.add_child(BoardPreview.create(s, 330))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var bagh := Games.tiger_info("baghchal")
	words.add_child(Ui.heading(str(bagh["title"]), 44))
	words.add_child(Ui.muted(str(bagh["short"]), 26))
	var play := Ui.button("Play", _open_bagh, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_bagh)
	return card


## Four in a Row (D68): the wooden stand beside the name, like Bagh-Chal's card.
func _four_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	var s := F.new_game()
	for c: int in [3, 3, 2, 4, 4]:  # A few discs in, so the frame looks played.
		F.drop(s, c)
	art.add_child(FourPreview.create(s, 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Ui.heading(Games.title("fourinrow"), 44))
	words.add_child(Ui.muted(str(Games.info("fourinrow")["short"]), 26))
	var play := Ui.button("Play", _open_four, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_four)
	return card


func _open_four() -> void:
	app.push(FourGamePage.create("fourinrow"))


## Reversi (D72): the wooden tray beside the name, like Four in a Row's card.
func _reversi_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(ReversiPreview.create(ReversiGamePage.sample_position(), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Ui.heading(Games.title("reversi"), 44))
	words.add_child(Ui.muted(str(Games.info("reversi")["short"]), 26))
	var play := Ui.button("Play", _open_reversi, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_reversi)
	return card


func _open_reversi() -> void:
	app.push(ReversiGamePage.create("reversi"))


## Nine Men's Morris (D105): the wooden board a few stones in, beside the name.
func _morris_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(MorrisPreview.create(MorrisGamePage.sample_position(), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var ttl := Ui.heading(Games.title("morris"), 44)
	ttl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(ttl)
	words.add_child(Ui.muted(str(Games.info("morris")["short"]), 26))
	var play := Ui.button("Play", _open_morris, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_morris)
	return card


func _open_morris() -> void:
	app.push(MorrisGamePage.create("morris"))


## Fanorona (D113): the carved board a few exchanges in, beside the name.
func _fanorona_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	box.set_content_margin_all(12)  # The board is wide, so it would touch the card's edges.
	art.add_child(FanoronaPreview.create(FanoronaGamePage.sample_position(), 276, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var ttl := Ui.heading(Games.title("fanorona"), 44)
	ttl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(ttl)
	words.add_child(Ui.muted(str(Games.info("fanorona")["short"]), 26))
	var play := Ui.button("Play", _open_fanorona, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_fanorona)
	return card


func _open_fanorona() -> void:
	app.push(FanoronaGamePage.create("fanorona"))


## Dots and Boxes (D109, D110): one card for both boards, a 3 x 3 game a few lines in.
func _dots_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(DotsPreview.create(DotsGamePage.sample_position(3), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var ttl := Ui.heading(Games.title("dots3"), 44)
	ttl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(ttl)
	words.add_child(Ui.muted(str(Games.info("dots3")["short"]), 26))
	var play := Ui.button("Play", _open_dots, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_dots)
	return card


func _open_dots() -> void:
	app.push(DotsGamePage.create())


## Hnefatafl (D117, D118): one card for both boards, the big board a few moves in, and
## "Viking chess" under the name.
func _hnefatafl_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(HnefataflPreview.create(HnefataflGamePage.sample_position(11), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var ttl := Ui.heading(Games.title("hnefatafl11"), 44)
	ttl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(ttl)
	words.add_child(Ui.muted(str(Games.info("hnefatafl11")["short"]), 26))
	var play := Ui.button("Play", _open_hnefatafl, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_hnefatafl)
	return card


func _open_hnefatafl() -> void:
	app.push(HnefataflGamePage.create())


## Checkers (D76, D80): one card for both rule sets, the board a few moves in.
func _checkers_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(CheckersPreview.create(CheckersGamePage.sample_position(), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Ui.heading("Checkers", 44))
	words.add_child(Ui.muted("English or International", 26))
	var play := Ui.button("Play", _open_checkers, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_checkers)
	return card


func _open_checkers() -> void:
	app.push(CheckersGamePage.create())


## Ludo (D82): the board a little way in, with every colour playing.
func _ludo_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(LudoPreview.create(LudoGamePage.sample_position(), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Ui.heading("Ludo", 44))
	words.add_child(Ui.muted("2 to 4 players, roll and race", 26))
	var play := Ui.button("Play", _open_ludo, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_ludo)
	return card


func _open_ludo() -> void:
	app.push(LudoGamePage.create())


## Snakes and Ladders (D91): the classic board a little way in.
func _snakes_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(SnakesPreview.create(SnakesGamePage.sample_position("classic"), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := Ui.heading("Snakes and Ladders", 40)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(title)
	words.add_child(Ui.muted("Classic or Paramapadham", 26))
	var play := Ui.button("Play", _open_snakes, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_snakes)
	return card


func _open_snakes() -> void:
	app.push(SnakesGamePage.create())


## Dayakattam (D96): the board a little way in.
func _dayakattam_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(DayakattamPreview.create(DayakattamGamePage.sample_position(), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Ui.heading("Dayakattam", 44))
	words.add_child(Ui.muted("Throw the sticks, race and capture", 26))
	var play := Ui.button("Play", _open_dayakattam, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_dayakattam)
	return card


func _open_dayakattam() -> void:
	app.push(DayakattamGamePage.create())


## Pachisi (D120): a Partners game a little way in.
func _pachisi_card() -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	var row := Ui.hbox(0)
	card.add_child(row)
	var art := PanelContainer.new()
	var box := Ui.box(Ui.MEADOW_DEEP, Color(0, 0, 0, 0), 34, 0, 0)
	box.corner_radius_top_right = 0
	box.corner_radius_bottom_right = 0
	art.add_theme_stylebox_override("panel", box)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.custom_minimum_size.x = 330
	art.add_child(PachisiPreview.create(PachisiGamePage.sample_position(), 300, true))
	row.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 26)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Ui.heading("Pachisi", 44))
	words.add_child(Ui.muted(str(Games.info("pachisi")["short"]), 26))
	var play := Ui.button("Play", _open_pachisi, true, 88)
	play.custom_minimum_size.x = 200
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(play)
	info.add_child(words)
	row.add_child(info)
	Ui.on_tap(card, _open_pachisi)
	return card


func _open_pachisi() -> void:
	app.push(PachisiGamePage.create())


func _open_bagh() -> void:
	app.push(GamePage.create("baghchal"))


## A half-width card: the board mid-game, the name and a few words.
func _seed_card(id: String) -> PanelContainer:
	var card := Ui.card(Ui.PANEL, Ui.LINE, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Ui.vbox(0)
	card.add_child(v)
	var art := PanelContainer.new()
	art.add_theme_stylebox_override("panel", _top_rounded(Ui.MEADOW_DEEP))
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	var s := S.new_game(Games.rules_for(id))
	for m: int in [2, 9, 4]:  # A few seeds on the move, so the board looks played.
		if S.legal_moves(s).has(m):
			s = S.after(s, m)
	art.add_child(SowingPreview.create(s, 220, true))
	v.add_child(art)
	var info := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info.add_theme_constant_override("margin_" + side, 22)
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	var words := Ui.vbox(0)
	words.add_child(Ui.heading(Games.title(id), 36))
	words.add_child(Ui.muted(str(Games.info(id)["short"]), 24))
	info.add_child(words)
	v.add_child(info)
	Ui.on_tap(card, func() -> void: app.push(SowingGamePage.create(id)))
	return card


func _top_rounded(fill: Color) -> StyleBoxFlat:
	var b := Ui.box(fill, Color(0, 0, 0, 0), 34, 0, 0)
	b.corner_radius_bottom_left = 0
	b.corner_radius_bottom_right = 0
	return b
