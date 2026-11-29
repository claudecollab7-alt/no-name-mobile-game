extends AppScreen
## "Learn by playing" for Checkers: five short lessons on the real board for the rule set
## in `game_id` ("checkers" English, "checkers_intl" International), run from
## games/checkers/tutorial/checkers_tutorial.gd. Each lesson accepts only the moves of the
## kind it teaches; once the move has played out it says what happened. The last lesson
## leads into a first game against Easy, moving first.

const C := preload("res://games/checkers/checkers_rules.gd")
const Board := preload("res://games/checkers/board/checkers_board_view.gd")
const PlayScreen := preload("res://shell/screens/checkers_play_screen.gd")

var game_id := "checkers"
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
var _waiting := false  ## A lesson move was played; it is still playing out.


static func create(id := "checkers") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/checkers_tutorial_screen.gd").new()
	s.game_id = id
	return s


func variant() -> String:
	return C.INTERNATIONAL if game_id == "checkers_intl" else C.ENGLISH


func _ready() -> void:
	_steps = CheckersTutorial.steps(variant())
	var col := page(false, 64, 40)
	_counter = Ui.label("", 28, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Learn %s") % tr(Games.title(game_id)), _counter))

	_dots = Ui.hbox(10)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_dots)

	var card := Ui.card(Ui.CARD, Ui.LINE, 28)
	var row := Ui.hbox(22)
	var piece := PanelContainer.new()  # You play Black in every lesson.
	piece.custom_minimum_size = Vector2(64, 64)
	piece.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tones: Array = Board.PIECES[0]
	piece.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 32, 5, 0))
	row.add_child(piece)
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
	area.custom_minimum_size.y = 560
	col.add_child(area)
	board = Board.new()
	board.reduce_motion = Store.setting("reduce_motion")
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(func(kind: String) -> void:
		if kind == "move" or kind == "pick":
			Sfx.play("place")
		elif kind == "capture":
			Sfx.play("capture")
		elif kind == "crown":
			Sfx.play("solved")
		elif kind == "nope":
			Sfx.play("nope"))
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
	_text.text = step["text"]
	_done_card.visible = false
	_waiting = false
	board.interactive = true
	board.show_hints = true
	board.only_moves = CheckersTutorial.accepted(variant(), step)
	board.focus_points = CheckersTutorial.focus_cells(step)
	board.set_state(CheckersTutorial.position(variant(), step))


func _on_moved(_path: PackedInt32Array) -> void:
	board.interactive = false
	board.focus_points = PackedInt32Array()
	board.only_moves = []
	_waiting = true


## The move has played out: say what the lesson showed.
func _on_settled() -> void:
	if not _waiting:
		return
	_waiting = false
	board.interactive = false
	var step: Dictionary = _steps[step_index]
	_done_text.text = step["done"]
	for c in _next_row.get_children():
		c.queue_free()
	if step_index < _steps.size() - 1:
		_next_row.add_child(Ui.button("Next", _next, true, 108))
	else:
		Store.data["games"][game_id]["tutorial_done"] = true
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
