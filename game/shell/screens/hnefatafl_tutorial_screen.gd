extends AppScreen
## "Learn by playing" for Hnefatafl: short lessons on the board being played, run from
## games/hnefatafl/tutorial/hnefatafl_tutorial.gd. Five on 7 x 7; on 11 x 11 two more,
## the shieldwall and the exit fort. Each lesson accepts only the moves that teach the
## point; the card shows which side you play in it. Where a lesson has the other side
## answer, its move is played for them before you go on. Once the pieces have settled the
## card says what happened. The last lesson leads into a first game against Easy, on the
## king's side. The lessons count for both boards, since the first five are the same.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const Board := preload("res://games/hnefatafl/board/hnefatafl_board_view.gd")
const PlayScreen := preload("res://shell/screens/hnefatafl_play_screen.gd")
const IDS := ["hnefatafl7", "hnefatafl11"]
const DONE_SPACE := 320  ## Kept free under the board for the "what happened" card.
const REPLY_PAUSE := 0.45  ## Seconds before the other side answers.

var game_id := "hnefatafl7"
var board_size := 7
var board: Board
var step_index := 0
var stage_index := 0
var _steps: Array = []
var _counter: Label
var _dots: HBoxContainer
var _piece: PanelContainer
var _title: Label
var _text: Label
var _done_card: PanelContainer
var _done_text: Label
var _next_row: HBoxContainer
var _waiting := false  ## A lesson move was played; its pieces are still moving.
var _replying := false  ## The other side's answer is playing out.


static func create(id := "hnefatafl7") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/hnefatafl_tutorial_screen.gd").new()
	s.game_id = id if id in IDS else "hnefatafl7"
	s.board_size = 11 if s.game_id == "hnefatafl11" else 7
	return s


func _ready() -> void:
	_steps = HnefataflTutorial.steps(board_size)
	var col := page(false, 64, 40)
	_counter = Ui.label("", 28, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Learn %s %s") % [tr(Games.title(game_id)), str(Games.info(game_id)["rules_name"])], _counter))

	_dots = Ui.hbox(10)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_dots)

	var card := Ui.card(Ui.CARD, Ui.LINE, 28)
	var row := Ui.hbox(22)
	_piece = PanelContainer.new()  # The side you play in this lesson.
	_piece.custom_minimum_size = Vector2(64, 64)
	_piece.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_piece)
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
	var tones: Array = Board.PIECES[int(step["side"])]
	_piece.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 32, 5, 0))
	_title.text = step["title"]
	_done_card.visible = false
	_waiting = false
	_replying = false
	stage_index = 0
	board.set_state(HnefataflTutorial.position(step, board_size))
	_show_stage()


## What to do now, and the moves that do it.
func _show_stage() -> void:
	var stage := _stage()
	_text.text = stage["text"]
	board.show_hints = true
	board.only_moves = HnefataflTutorial.accepted(stage, board.state)
	board.focus_points = HnefataflTutorial.focus_points(stage, board_size)
	board.interactive = true
	board.refresh_targets()


func _stage() -> Dictionary:
	return _steps[step_index]["stages"][stage_index]


func _on_played(kind: String) -> void:
	match kind:
		"pick": Sfx.play("select")
		"move": Sfx.play("move")
		"capture": Sfx.play("capture")
		"nope": Sfx.play("nope")


func _on_moved(_m: int) -> void:
	board.interactive = false
	board.focus_points = PackedInt32Array()
	board.only_moves = PackedInt32Array()
	_waiting = true


## The pieces have settled: the other side's answer, the next stage, or what the lesson showed.
func _on_settled() -> void:
	if board.busy:
		return
	if _replying:
		_replying = false
		stage_index += 1
		_show_stage()
		return
	if not _waiting:
		return
	_waiting = false
	var step: Dictionary = _steps[step_index]
	var answer := HnefataflTutorial.reply(_stage(), board_size)
	if answer >= 0:
		_answer(answer)
		return
	if stage_index < (step["stages"] as Array).size() - 1:
		stage_index += 1
		_show_stage()
		return
	board.interactive = false
	_done_text.text = step["done"]
	for c in _next_row.get_children():
		c.queue_free()
	if step_index < _steps.size() - 1:
		_next_row.add_child(Ui.button("Next", _next, true, 108))
	else:
		for id: String in IDS:
			Store.data["games"][id]["tutorial_done"] = true
		Store.save_data()
		Sfx.play("solved")
		_done_text.text = tr("%s You're ready to play.") % step["done"]
		_next_row.add_child(Ui.button("Home", func() -> void: app.home(), false, 108))
		_next_row.add_child(Ui.button("Play the computer", _first_game, true, 108))
	_done_card.visible = true
	_done_card.modulate.a = 0.0
	create_tween().tween_property(_done_card, "modulate:a", 1.0, 0.25).set_delay(0.2)


## The other side answers, after a moment, and the lesson goes on once it has settled.
func _answer(m: int) -> void:
	_text.text = tr("Now the attackers answer…") if board.state.turn == H.ATTACKERS else tr("Now the king's side answers…")
	var at := step_index
	await get_tree().create_timer(REPLY_PAUSE).timeout
	if not is_inside_tree() or at != step_index:
		return
	_replying = true
	board.play_move(m)


func _next() -> void:
	step_index += 1
	_show_step()


## First real game: against Easy, on the king's side.
func _first_game() -> void:
	Store.set_last("mode", "computer")
	Store.set_last("level", "easy")
	Store.set_last("tafl_side", "kings")
	Store.set_last("hnefatafl", game_id)
	app.replace(PlayScreen.create(game_id, "computer", "easy", false))
