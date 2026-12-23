extends AppScreen
## "Learn by playing" for Pachisi: six short lessons on the real cloth, run from
## games/pachisi/tutorial/pachisi_tutorial.gd. Tap your pad and the shells throw the number
## the lesson needs; then only the pieces that teach the point can move. In the passing
## lesson the pieces stay still and Pass is the move. Once the piece has landed it says
## what happened. The last lesson leads into a first Partners game against Easy, with a
## computer partner.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Board := preload("res://games/pachisi/board/pachisi_board_view.gd")
const PlayScreen := preload("res://shell/screens/pachisi_play_screen.gd")

var board: Board
var step_index := 0
var _steps: Array = []
var _counter: Label
var _dots: HBoxContainer
var _title: Label
var _text: Label
var _pass_button: Button
var _done_card: PanelContainer
var _done_text: Label
var _next_row: HBoxContainer
var _waiting := false  ## A lesson piece was moved (or the throw passed); it is still on its way.
var before: P.State  ## The position after the lesson's throw, for checking what happened.


static func create(_id := "pachisi") -> AppScreen:
	return load("res://shell/screens/pachisi_tutorial_screen.gd").new()


func _ready() -> void:
	_steps = PachisiTutorial.steps()
	var col := page(false, 64, 40)
	_counter = Ui.label("", 28, Ui.MUTED, "bold")
	col.add_child(top_bar("Learn Pachisi", _counter))

	_dots = Ui.hbox(10)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_dots)

	var card := Ui.card(Ui.CARD, Ui.LINE, 28)
	var row := Ui.hbox(22)
	var disc := PanelContainer.new()  # You play Red in every lesson.
	disc.custom_minimum_size = Vector2(64, 64)
	disc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	disc.add_theme_stylebox_override("panel", Ui.box(Board.TONES[0][0], Board.TONES[0][1], 32, 5, 0))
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
	board.names = [tr("You"), tr("Yellow"), tr("Partner"), tr("Black")]
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(_on_played)
	board.roll_tapped.connect(func() -> void: board.roll_die(int(_steps[step_index]["throw"])))
	board.rolled.connect(_on_rolled)
	board.human_moved.connect(_on_moved)
	board.human_passed.connect(func() -> void: _on_moved(-1))
	board.changed.connect(_on_settled)

	_pass_button = Ui.button("Pass", _pass, true, 108)
	col.add_child(_pass_button)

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
		"out", "step": Sfx.play("move")
		"capture": Sfx.play("capture")
		"home": Sfx.play("solved")
		"nope": Sfx.play("nope")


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
	before = null
	_pass_button.visible = bool(step.get("pass", false))
	_pass_button.disabled = true
	board.interactive = true
	board.show_hints = true
	board.only_tokens = PachisiTutorial.accepted(step)
	board.focus_points = PachisiTutorial.focus_cells(step)
	board.set_state(PachisiTutorial.position(step))


## The shells settled: in the passing lesson the pieces stay still and Pass lights up.
func _on_rolled(_result: String) -> void:
	before = board.state.copy()
	if bool(_steps[step_index].get("pass", false)) and board.state.phase == P.MOVE:
		board.interactive = false
		_pass_button.disabled = false


func _pass() -> void:
	if _pass_button.disabled or board.state.phase != P.MOVE:
		return
	_pass_button.disabled = true
	board.pass_move()


func _on_moved(_token: int) -> void:
	board.interactive = false
	board.focus_points = []
	board.only_tokens = PackedInt32Array()
	_waiting = true


## The piece has landed: say what the lesson showed.
func _on_settled() -> void:
	if not _waiting or board.busy:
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
		Store.data["games"]["pachisi"]["tutorial_done"] = true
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


## First real game: Partners, you (Red) with a computer partner against two computers on Easy.
func _first_game() -> void:
	Store.set_last("pachisi_seats", "you,computer,computer,computer")
	Store.set_last("pachisi_mode", "partners")
	Store.set_last("level", "easy")
	app.replace(PlayScreen.create(["you", "computer", "computer", "computer"], true, "easy"))
