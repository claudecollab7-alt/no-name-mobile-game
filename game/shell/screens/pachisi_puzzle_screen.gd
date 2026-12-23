extends AppScreen
## One Pachisi puzzle (BUILD_PLAN.md G15.7), in Ludo's "which token?" form. You play the
## colour to move, turned to the bottom; the shells already show the throw. Tap the piece
## that reaches the goal, or Pass: in Pachisi declining the throw is a choice too, and
## sometimes it is the answer. In a two-throw puzzle the second throw follows your first
## choice, then you choose again. A choice that misses says why, and the position resets;
## each reset counts as a try. "Show answer" rings the right piece's square, or says to
## pass (a revealed puzzle still counts as solved). Solved puzzles are remembered, and Next
## puzzle goes to the next unsolved one, easiest first.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Z := preload("res://games/pachisi/puzzles/pachisi_puzzles.gd")
const Board := preload("res://games/pachisi/board/pachisi_board_view.gd")

var puzzle := {}
var board: Board
var tries := 1
var revealed := false
var _me := 0
var _before: P.State  ## The position just before your latest choice.
var _second := false  ## A two-throw puzzle is on its second throw.
var _took := false  ## In a two-throw puzzle, the first move captured.
var _busy := false
var _round := 0  ## Bumps on reset so a pending step is dropped.
var _tries_label: Label
var _feedback: Label
var _pass_button: Button
var _end_card: PanelContainer
var _end_title: Label
var _end_text: Label
var _end_row: HBoxContainer
var _answer_button: Button


static func create(p_puzzle: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/pachisi_puzzle_screen.gd").new()
	s.puzzle = p_puzzle
	return s


func _ready() -> void:
	_me = int(puzzle["turn"])
	var partners := bool(puzzle["partners"])
	var col := page(false, 64, 40)
	_tries_label = Ui.label("", 26, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Pachisi puzzle %d") % int(puzzle["id"]), _tries_label))

	var card := Ui.card(Ui.CARD, Ui.LINE, 26)
	var row := Ui.hbox(20)
	var disc := PanelContainer.new()  # The colour you play.
	disc.custom_minimum_size = Vector2(64, 64)
	disc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	disc.add_theme_stylebox_override("panel", Ui.box(Board.TONES[_me][0], Board.TONES[_me][1], 32, 5, 0))
	row.add_child(disc)
	var words := Ui.vbox(8)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var goal := Ui.label(PachisiPuzzles.goal_text(puzzle), 30, Ui.INK, "bold")
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(goal)
	var who := tr("You play %s, with %s as your partner.") % [tr(P.COLOUR_NAMES[_me]), tr(P.COLOUR_NAMES[P.partner(_me)])] if partners \
		else tr("You play %s, each for yourself.") % tr(P.COLOUR_NAMES[_me])
	var you := Ui.label(who + " " + tr("Out of reach: on a castle, in your own column, or where no rival can land with one throw."), 24, Ui.MUTED)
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
	for c in P.COLOURS:
		var n := ""
		if c == _me:
			n = tr("You")
		elif puzzle["seats"][c]:
			n = tr("Partner") if partners and c == P.partner(_me) else tr(P.COLOUR_NAMES[c])
		names.append(n)
	board.names = names
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(_on_played)
	board.before_move.connect(func(s: P.State) -> void: _before = s.copy())
	board.human_moved.connect(_on_move)
	board.human_passed.connect(func() -> void: _on_move(Z.PASS))

	_feedback = Ui.label("", 30, Ui.MUTED)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.y = 84
	col.add_child(_feedback)

	var buttons := Ui.hbox(18)
	buttons.add_child(Ui.button("Start over", _reset))
	_pass_button = Ui.button("Pass", _pass)
	buttons.add_child(_pass_button)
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
	_pass_button.disabled = false
	board.set_state(PachisiPuzzles.rolled(puzzle))
	_tries_label.text = tr("Try %d") % tries
	_feedback.text = "Tap a piece, or Pass"
	if revealed:
		_show(int(puzzle["answer"]))


## Rings the square of your piece `t` (where it lands while it waits in the Charkoni), or
## says to pass.
func _show(t: int) -> void:
	if t == Z.PASS:
		board.focus_points = []
		_feedback.text = "The answer is to pass."
		return
	var s := board.state
	var pos: int = s.tokens[_me][t]
	board.focus_points = [P.cell(_me, pos if pos >= 0 else P.target(s, _me, t, s.dice))]
	_feedback.text = "The right piece is ringed."


func _pass() -> void:
	if _busy or _end_card.visible or board.state == null or board.state.phase != P.MOVE or board.busy:
		return
	board.pass_move()


func _on_move(t: int) -> void:
	if _busy or _end_card.visible:
		return
	board.focus_points = []
	if not _second:
		if not PachisiPuzzles.meets(puzzle, _before, t):
			_wrong(PachisiPuzzles.why_not(puzzle, _before, t))
			return
		if str(puzzle["goal"]) != "two":
			_solved()
			return
		_took = bool(PachisiPuzzles.after(_before, t)[1])
		_second_roll()
		return
	if not PachisiPuzzles.second_meets(_before, t, _took):
		_wrong(PachisiPuzzles.why_not_second(_before, t, _took))
		return
	_solved()


## A two-throw puzzle: once the first piece has landed, the second throw.
func _second_roll() -> void:
	_busy = true
	board.interactive = false
	_pass_button.disabled = true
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
	_pass_button.disabled = false
	_feedback.text = tr("You threw a %d. Tap a piece, or Pass.") % int(puzzle["rolls"][1])
	if revealed:
		var hint := PachisiPuzzles.second_answers(board.state, _took)
		if not hint.is_empty():
			_show(int(hint[0]))


func _settle() -> void:
	while board.busy and is_inside_tree():
		await get_tree().process_frame


## Says why the choice misses, then resets for another try.
func _wrong(why: String) -> void:
	Sfx.play("nope")
	_busy = true
	board.interactive = false
	_pass_button.disabled = true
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


func _solved() -> void:
	board.interactive = false
	_pass_button.disabled = true
	_busy = true
	Sfx.vibrate(40)
	Sfx.play("solved")
	_feedback.text = ""
	Store.solve_puzzle("pachisi", int(puzzle["id"]))
	_end_title.text = "Solved!" if not revealed else "Solved with a hint"
	_end_text.text = tr("First try!") if tries == 1 else tr("Solved in %d tries.") % tries
	for c in _end_row.get_children():
		c.queue_free()
	var next := Store.next_puzzle("pachisi", int(puzzle["id"]))
	_end_row.add_child(Ui.button("Next puzzle", func() -> void: app.replace(create(next)), false, 104))
	_end_row.add_child(Ui.button("Done", func() -> void: app.pop(), true, 104))
	_end_card.visible = true
	_end_card.modulate.a = 0.0
	create_tween().tween_property(_end_card, "modulate:a", 1.0, 0.25).set_delay(0.3)
