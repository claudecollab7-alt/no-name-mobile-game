extends AppScreen
## "Learn by playing" for Snakes and Ladders: one short walkthrough on the real board, run
## from games/snakes/tutorial/snakes_tutorial.gd. Tap the die and it rolls the number the
## step needs; once the token has moved, a card says what happened. The last step leads into
## a first game against the computer.

const S := preload("res://games/snakes/snakes_rules.gd")
const Board := preload("res://games/snakes/board/snakes_board_view.gd")
const LudoBoard := preload("res://games/ludo/board/ludo_board_view.gd")
const PlayScreen := preload("res://shell/screens/snakes_play_screen.gd")

var board: Board
var step_index := 0
var _steps: Array = []
var _counter: Label
var _dots: HBoxContainer
var _title: Label
var _text: Label
var _done_card: PanelContainer
var _done_text: Label
var _next_row: HBoxContainer
var _rolled := false  ## This step's roll has been asked for.


static func create(_id := "snakes") -> AppScreen:
	return load("res://shell/screens/snakes_tutorial_screen.gd").new()


func _ready() -> void:
	_steps = SnakesTutorial.steps()
	var col := page(false, 64, 40)
	_counter = Ui.label("", 28, Ui.MUTED, "bold")
	col.add_child(top_bar("Learn Snakes and Ladders", _counter))

	_dots = Ui.hbox(10)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_dots)

	var card := Ui.card(Ui.CARD, Ui.LINE, 28)
	var row := Ui.hbox(22)
	var disc := PanelContainer.new()  # You play Red throughout.
	disc.custom_minimum_size = Vector2(64, 64)
	disc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	disc.add_theme_stylebox_override("panel", Ui.box(LudoBoard.TONES[0][0], LudoBoard.TONES[0][1], 32, 5, 0))
	row.add_child(disc)
	var words := Ui.vbox(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = Ui.heading("", 42)
	words.add_child(_title)
	_text = Ui.muted("", 30)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_text)
	row.add_child(words)
	card.add_child(row)
	col.add_child(card)

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 760
	col.add_child(area)
	board = Board.new()
	board.reduce_motion = Store.setting("reduce_motion")
	board.names = ["You", "", "Yellow", ""]
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(_on_played)
	board.roll_tapped.connect(_on_roll_tapped)
	board.rolled.connect(_on_rolled)

	_done_card = Ui.card(Ui.WARM, Ui.ACCENT_LINE, 28)
	var dv := Ui.vbox(18)
	_done_text = Ui.label("", 32, Ui.INK, "bold")
	_done_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_done_text)
	_next_row = Ui.hbox(16)
	dv.add_child(_next_row)
	_done_card.add_child(dv)
	_done_card.visible = false
	col.add_child(_done_card)
	_show_step()


func _on_played(kind: String) -> void:
	match kind:
		"roll": Sfx.play("select")
		"step": Sfx.play("move")
		"ladder": Sfx.play("place")
		"snake": Sfx.play("capture")
		"finish": Sfx.play("solved")


func _show_step() -> void:
	var step: Dictionary = _steps[step_index]
	_counter.text = "%d / %d" % [step_index + 1, _steps.size()]
	for c in _dots.get_children():
		c.queue_free()
	for i in _steps.size():
		var d := PanelContainer.new()
		d.custom_minimum_size = Vector2(56 if i == step_index else 22, 22)
		d.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT if i <= step_index else Ui.SOFT, Color(0, 0, 0, 0), 11, 0, 0))
		_dots.add_child(d)
	_title.text = step["title"]
	_text.text = step["text"]
	_done_card.visible = false
	_rolled = false
	board.interactive = true
	board.set_state(SnakesTutorial.position(step))


func _on_roll_tapped() -> void:
	if _rolled:
		return
	_rolled = true
	board.interactive = false
	board.roll_die(int(_steps[step_index]["roll"]))


## The move has played out: say what the step showed.
func _on_rolled(_r: Dictionary) -> void:
	if not _rolled:
		return
	var step: Dictionary = _steps[step_index]
	_done_text.text = step["done"]
	for c in _next_row.get_children():
		c.queue_free()
	if step_index < _steps.size() - 1:
		_next_row.add_child(Ui.button("Next", _next, true, 108))
	else:
		for id: String in ["snakes", "paramapadham"]:
			Store.data["games"][id]["tutorial_done"] = true
		Store.save_data()
		_done_text.text = tr("%s You're ready to play.") % step["done"]
		_next_row.add_child(Ui.button("Home", func() -> void: app.home(), false, 108))
		_next_row.add_child(Ui.button("Play the computer", _first_game, true, 108))
	_done_card.visible = true
	_done_card.modulate.a = 0.0
	create_tween().tween_property(_done_card, "modulate:a", 1.0, 0.25).set_delay(0.2)


func _next() -> void:
	step_index += 1
	_show_step()


## First real game: you (Red) against one computer, on the classic board.
func _first_game() -> void:
	Store.set_last("snakes_seats", "you,empty,computer,empty")
	Store.set_last("snakes_board", "classic")
	app.replace(PlayScreen.create(["you", "empty", "computer", "empty"], S.CLASSIC))
