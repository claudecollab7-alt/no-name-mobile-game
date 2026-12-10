extends AppScreen
## "Learn by playing" for Dots and Boxes: five short lessons on the real board, run from
## games/dots/tutorial/dots_tutorial.gd. Each lesson accepts only the lines that teach the
## point. Closing a box means drawing again, so a lesson goes on, with a new line of
## text, until your turn is over; then it says what happened. The lessons are played on
## 3 x 3 boxes and count for both boards. The last leads into a first game against Easy,
## moving first, on the board you came from.

const D := preload("res://games/dots/dots_rules.gd")
const Board := preload("res://games/dots/board/dots_board_view.gd")
const PlayScreen := preload("res://shell/screens/dots_play_screen.gd")
const IDS := ["dots3", "dots5"]

var game_id := "dots3"
var board: Board
var step_index := 0
var lines_drawn := 0  ## Your lines so far in this lesson.
var _steps: Array = []
var _counter: Label
var _dots: HBoxContainer
var _title: Label
var _text: Label
var _done_card: PanelContainer
var _done_text: Label
var _next_row: HBoxContainer
var _waiting := false  ## A lesson line was drawn; it is still drawing.


static func create(id := "dots3") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dots_tutorial_screen.gd").new()
	s.game_id = id if id in IDS else "dots3"
	return s


func _ready() -> void:
	_steps = DotsTutorial.steps()
	var col := page(false, 64, 40)
	_counter = Ui.label("", 28, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Learn %s") % tr(Games.title(game_id)), _counter))

	_dots = Ui.hbox(10)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_dots)

	var card := Ui.card(Ui.CARD, Ui.LINE, 28)
	var row := Ui.hbox(22)
	var ink := PlayScreen.ink_swatch(0)  # You play red in every lesson.
	ink.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ink)
	var words := Ui.vbox(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = Ui.heading("", 42)
	words.add_child(_title)
	_text = Ui.muted("", 30)
	words.add_child(_text)
	row.add_child(words)
	card.add_child(row)
	col.add_child(card)

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 640
	col.add_child(area)
	board = Board.new()
	board.reduce_motion = Store.setting("reduce_motion")
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(_on_played)
	board.human_moved.connect(_on_moved)
	board.changed.connect(_on_settled)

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
	_done_card.visible = false
	_waiting = false
	lines_drawn = 0
	board.show_hints = true
	board.focus_boxes = DotsTutorial.focus_boxes(step)
	board.set_state(DotsTutorial.position(step))
	_ask()


## Sets up your next line: what it may be, what glows, what the card says.
func _ask() -> void:
	var step: Dictionary = _steps[step_index]
	_text.text = DotsTutorial.text_for(step, lines_drawn)
	board.only_moves = DotsTutorial.accepted(step, board.state, lines_drawn)
	board.focus_lines = DotsTutorial.focus_lines(step, lines_drawn)
	board.interactive = true


func _on_played(kind: String) -> void:
	match kind:
		"line": Sfx.play("place")
		"box": Sfx.play("capture")
		"nope": Sfx.play("nope")


func _on_moved(_line: int) -> void:
	lines_drawn += 1
	board.interactive = false
	board.focus_lines = PackedInt32Array()
	board.focus_boxes = PackedInt32Array()
	board.only_moves = PackedInt32Array()
	_waiting = true


## The line has drawn: your turn goes on (a box was closed), or the lesson is over.
func _on_settled() -> void:
	if not _waiting or board.busy:
		return
	_waiting = false
	var s := board.state
	if not D.is_over(s) and s.turn == 0:
		_ask()
		return
	board.interactive = false
	var step: Dictionary = _steps[step_index]
	_done_text.text = step["done"]
	for c in _next_row.get_children():
		c.queue_free()
	if step_index < _steps.size() - 1:
		_next_row.add_child(Ui.button("Next", _next, true, 108))
	else:
		for id: String in IDS:  # The lessons count for both boards.
			Store.data["games"][id]["tutorial_done"] = true
		Store.save_data()
		Sfx.play("solved")
		_done_text.text = tr("%s You're ready to play.") % step["done"]
		_next_row.add_child(Ui.button("Home", func() -> void: app.home(), false, 108))
		_next_row.add_child(Ui.button("Play the computer", _first_game, true, 108))
	_done_card.visible = true
	_done_card.modulate.a = 0.0
	create_tween().tween_property(_done_card, "modulate:a", 1.0, 0.25).set_delay(0.2)


func _next() -> void:
	step_index += 1
	_show_step()


## First real game: against Easy, and you move first.
func _first_game() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("level", "easy")
	Store.set_last("seat", "first")
	app.replace(PlayScreen.create(game_id, "computer", "easy", true))
