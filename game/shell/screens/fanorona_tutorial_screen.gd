extends AppScreen
## "Learn by playing" for Fanorona: six short lessons on the real board, run from
## games/fanorona/tutorial/fanorona_tutorial.gd. Each lesson accepts only the moves that
## teach the point. When a step can capture either way the card asks for the row; a chain
## goes on one step at a time, the card saying what to do next. Once the stones have
## settled it says what happened. The last lesson leads into a first game against Easy,
## moving first. The board stands tall, so the space under it is kept for the card that
## says what happened: the board never changes size in the middle of a lesson.

const Board := preload("res://games/fanorona/board/fanorona_board_view.gd")
const PlayScreen := preload("res://shell/screens/fanorona_play_screen.gd")
const DONE_SPACE := 320  ## Kept free under the board for the "what happened" card.

var game_id := "fanorona"
var board: Board
var step_index := 0
var stage_index := 0  ## The step of a chain; 0 in the other lessons.
var _steps: Array = []
var _counter: Label
var _dots: HBoxContainer
var _title: Label
var _text: Label
var _done_card: PanelContainer
var _done_text: Label
var _next_row: HBoxContainer
var _waiting := false  ## A lesson move was played; its stones are still moving.


static func create(id := "fanorona") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/fanorona_tutorial_screen.gd").new()
	s.game_id = id
	return s


func _ready() -> void:
	_steps = FanoronaTutorial.steps()
	var col := page(false, 64, 40)
	_counter = Ui.label("", 28, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Learn %s") % tr(Games.title(game_id)), _counter))

	_dots = Ui.hbox(10)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_dots)

	var card := Ui.card(Ui.CARD, Ui.LINE, 28)
	var row := Ui.hbox(22)
	var stone := PanelContainer.new()  # You play light in every lesson.
	stone.custom_minimum_size = Vector2(64, 64)
	stone.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tones: Array = Board.STONES[0]
	stone.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 32, 5, 0))
	row.add_child(stone)
	var words := Ui.vbox(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = Ui.heading("", 42)
	words.add_child(_title)
	_text = Ui.muted("", 30)
	_text.custom_minimum_size.y = 84  # Two lines, so the board stays put when the text changes.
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

	var below := MarginContainer.new()
	below.custom_minimum_size.y = DONE_SPACE
	below.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(below)
	_done_card = Ui.card(Ui.WARM, Ui.ACCENT_LINE, 28)
	var dv := Ui.vbox(18)
	_done_text = Ui.label("", 32, Ui.INK, "bold")
	_done_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_done_text)
	_next_row = Ui.hbox(16)
	dv.add_child(_next_row)
	_done_card.add_child(dv)
	_done_card.size_flags_vertical = Control.SIZE_SHRINK_END
	_done_card.visible = false
	below.add_child(_done_card)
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
	stage_index = 0
	board.set_state(FanoronaTutorial.position(step))
	_show_stage()


## What to do now, and the moves that do it.
func _show_stage() -> void:
	var stage := _stage()
	_text.text = stage["text"]
	board.show_hints = true
	board.only_moves = FanoronaTutorial.accepted(stage, board.state)
	board.focus_points = FanoronaTutorial.focus_points(stage)
	board.interactive = true
	board.refresh_targets()


func _stage() -> Dictionary:
	return _steps[step_index]["stages"][stage_index]


func _on_played(kind: String) -> void:
	match kind:
		"pick", "choose": Sfx.play("select")
		"move": Sfx.play("move")
		"capture": Sfx.play("capture")
		"nope": Sfx.play("nope")
	if kind in ["choose", "pick"] and not board.busy and not _waiting:
		if board.pending >= 0:
			board.focus_points = PackedInt32Array()
			_text.text = tr("Both rows glow red. Tap a stone in the row you want to take.")
		else:
			board.focus_points = FanoronaTutorial.focus_points(_stage())
			_text.text = _stage()["text"]


func _on_moved(_m: int) -> void:
	board.interactive = false
	board.focus_points = PackedInt32Array()
	board.only_moves = PackedInt32Array()
	_waiting = true


## The stones have settled: on to the chain's next step, or say what the lesson showed.
func _on_settled() -> void:
	if not _waiting or board.busy:
		return
	_waiting = false
	var step: Dictionary = _steps[step_index]
	if stage_index < (step["stages"] as Array).size() - 1:
		stage_index += 1
		_show_stage()
		return
	board.interactive = false
	_text.text = _stage()["text"]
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
