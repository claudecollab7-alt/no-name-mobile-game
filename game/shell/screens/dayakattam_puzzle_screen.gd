extends AppScreen
## One Dayakattam puzzle (BUILD_PLAN.md G9.7), in Ludo's "which token?" form. You play the colour
## to move, turned to the bottom; the sticks already show the throw. Tap the token that reaches the goal.
## In a two-throw puzzle the second throw follows your first move, then you choose again.
## A token that misses says why, and the position resets; each reset counts as a try.
## "Show answer" rings the right token (a revealed puzzle still counts as solved). Solved
## puzzles are remembered, and Next puzzle goes to the next unsolved one, easiest first.

const L := preload("res://games/dayakattam/dayakattam_rules.gd")
const Board := preload("res://games/dayakattam/board/dayakattam_board_view.gd")

var puzzle := {}
var board: Board
var tries := 1
var revealed := false
var _me := 0
var _before: L.State  ## The position just before your latest move.
var _second := false  ## A two-roll puzzle is on its second roll.
var _took := false  ## In a two-roll puzzle, the first move captured.
var _busy := false
var _round := 0  ## Bumps on reset so a pending step is dropped.
var _tries_label: Label
var _feedback: Label
var _end_card: PanelContainer
var _end_title: Label
var _end_text: Label
var _end_row: HBoxContainer
var _answer_button: Button


static func create(p_puzzle: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dayakattam_puzzle_screen.gd").new()
	s.puzzle = p_puzzle
	return s


func _ready() -> void:
	_me = int(puzzle["turn"])
	var col := page(false, 64, 40)
	_tries_label = Ui.label("", 26, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Dayakattam puzzle %d") % int(puzzle["id"]), _tries_label))

	var card := Ui.card(Ui.CARD, Ui.LINE, 26)
	var row := Ui.hbox(20)
	var disc := PanelContainer.new()  # The colour you play.
	disc.custom_minimum_size = Vector2(64, 64)
	disc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	disc.add_theme_stylebox_override("panel", Ui.box(Board.TONES[_me][0], Board.TONES[_me][1], 32, 5, 0))
	row.add_child(disc)
	var words := Ui.vbox(8)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var goal := Ui.label(DayakattamPuzzles.goal_text(puzzle), 30, Ui.INK, "bold")
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(goal)
	var you := Ui.label(tr("You play %s. Out of reach: on a crossed square, or where no rival can land with one throw.") % tr(L.COLOUR_NAMES[_me]), 24, Ui.MUTED)
	you.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(you)
	words.add_child(_difficulty(int(puzzle["difficulty"])))
	row.add_child(words)
	card.add_child(row)
	col.add_child(card)

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 720
	col.add_child(area)
	board = Board.new()
	board.reduce_motion = Store.setting("reduce_motion")
	board.show_hints = Store.setting("hints")
	board.bottom_colour = _me
	var names := []
	for c in L.COLOURS:
		names.append(tr("You") if c == _me else (tr(L.COLOUR_NAMES[c]) if puzzle["seats"][c] else ""))
	board.names = names
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(_on_played)
	board.before_move.connect(func(s: L.State) -> void: _before = s.copy())
	board.human_moved.connect(_on_move)

	_feedback = Ui.label("", 30, Ui.MUTED)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.y = 84
	col.add_child(_feedback)

	var buttons := Ui.hbox(18)
	buttons.add_child(Ui.button("Start over", _reset))
	_answer_button = Ui.button("Show answer", _reveal)
	buttons.add_child(_answer_button)
	col.add_child(buttons)

	_end_card = Ui.card(Ui.WARM, Ui.ACCENT_LINE, 30)
	var ev := Ui.vbox(14)
	_end_title = Ui.heading("", 48)
	ev.add_child(_end_title)
	_end_text = Ui.muted("", 28)
	ev.add_child(_end_text)
	_end_row = Ui.hbox(16)
	ev.add_child(_end_row)
	_end_card.add_child(ev)
	_end_card.visible = false
	col.add_child(_end_card)
	_reset()


func _difficulty(level: int) -> HBoxContainer:
	var row := Ui.hbox(8)
	for i in 4:
		var d := PanelContainer.new()
		d.custom_minimum_size = Vector2(26, 26)
		d.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT if i < level else Ui.SOFT, Color(0, 0, 0, 0), 13, 0, 0))
		row.add_child(d)
	row.add_child(Ui.label(["", "Capture", "Escape", "Capture safely", "Two throws"][clampi(level, 1, 4)], 24, Ui.MUTED))
	return row


func _on_played(kind: String) -> void:
	match kind:
		"roll": Sfx.play("select")
		"out", "step": Sfx.play("move")
		"capture": Sfx.play("capture")
		"home": Sfx.play("solved")
		"nope": Sfx.play("nope")


func _reset() -> void:
	if _end_card.visible:
		return
	_round += 1
	_busy = false
	_second = false
	_took = false
	board.interactive = true
	board.focus_points = []
	board.set_state(DayakattamPuzzles.rolled(puzzle))
	if revealed:
		_ring(int(puzzle["answer"]))
	_tries_label.text = tr("Try %d") % tries
	_feedback.text = "Tap a token"


## Rings the square of token `t` of yours (its start square while it waits off the board).
func _ring(t: int) -> void:
	var s := board.state
	board.focus_points = [L.cell(_me, maxi(int(s.tokens[_me][t]), 0))]


func _on_move(t: int) -> void:
	if _busy or _end_card.visible:
		return
	board.focus_points = []
	if not _second:
		if not DayakattamPuzzles.meets(puzzle, _before, t):
			_wrong(DayakattamPuzzles.why_not(puzzle, _before, t))
			return
		if str(puzzle["goal"]) != "two":
			_solved()
			return
		_took = bool(DayakattamPuzzles.after(_before, t)[1])
		_second_roll()
		return
	if not DayakattamPuzzles.second_meets(_before, t, _took):
		_wrong(DayakattamPuzzles.why_not_second(_before, t, _took))
		return
	_solved()


## A two-roll puzzle: once the first token has landed, the second roll.
func _second_roll() -> void:
	_busy = true
	board.interactive = false
	var round_id := _round
	_feedback.text = tr("Good. Now your second throw: a %d.") % int(puzzle["rolls"][1])
	await _settle()
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree() or round_id != _round:
		return
	board.roll_die(int(puzzle["rolls"][1]))
	await _settle()
	if not is_inside_tree() or round_id != _round:
		return
	_second = true
	_busy = false
	board.interactive = true
	if revealed:
		var hint := DayakattamPuzzles.second_answers(board.state, _took)
		if not hint.is_empty():
			_ring(hint[0])
	_feedback.text = tr("You threw a %d. Tap a token.") % int(puzzle["rolls"][1])


func _settle() -> void:
	while board.busy and is_inside_tree():
		await get_tree().process_frame


## Says why the token misses, then resets for another try.
func _wrong(why: String) -> void:
	Sfx.play("nope")
	_busy = true
	board.interactive = false
	var round_id := _round
	_feedback.text = tr("Not quite. %s") % why
	await get_tree().create_timer(2.6).timeout
	if not is_inside_tree() or round_id != _round:
		return
	tries += 1
	_reset()


func _reveal() -> void:
	revealed = true
	_answer_button.disabled = true
	_reset()
	_feedback.text = "The right token is ringed."


func _solved() -> void:
	board.interactive = false
	_busy = true
	Sfx.vibrate(40)
	Sfx.play("solved")
	_feedback.text = ""
	Store.solve_puzzle("dayakattam", int(puzzle["id"]))
	_end_title.text = "Solved!" if not revealed else "Solved with a hint"
	_end_text.text = tr("First try!") if tries == 1 else tr("Solved in %d tries.") % tries
	for c in _end_row.get_children():
		c.queue_free()
	var next := Store.next_puzzle("dayakattam", int(puzzle["id"]))
	_end_row.add_child(Ui.button("Next puzzle", func() -> void: app.replace(create(next)), false, 104))
	_end_row.add_child(Ui.button("Done", func() -> void: app.pop(), true, 104))
	_end_card.visible = true
	_end_card.modulate.a = 0.0
	create_tween().tween_property(_end_card, "modulate:a", 1.0, 0.25).set_delay(0.3)
