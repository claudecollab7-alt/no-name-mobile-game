extends AppScreen
## One Dots and Boxes puzzle (BUILD_PLAN.md G12.7). You play the side to move; the goal
## is to take at least the puzzle's target of the boxes left, the most the best defence
## allows, so every line you draw must keep that in reach. Your first line is the proven
## answer; later ones are checked by searching to the end (by then there may be several
## right lines). Closing a box means drawing again, for you and for the computer, which
## answers with its toughest defence. A wrong line says how few boxes it would leave you
## and the position resets; each reset counts as a try. "Show answer" makes the right line
## glow (a revealed puzzle still counts as solved). Next puzzle goes to the next unsolved
## one on the same board, easiest first.

const D := preload("res://games/dots/dots_rules.gd")
const Board := preload("res://games/dots/board/dots_board_view.gd")
const PlayScreen := preload("res://shell/screens/dots_play_screen.gd")

var puzzle := {}
var game_id := "dots3"
var board: Board
var tries := 1
var revealed := false
var _mover := 0  ## The side you play: 0 red, 1 blue.
var _start_boxes := 0  ## Your boxes when the puzzle starts.
var _before: D.State  ## The position just before your latest line.
var _at_start := true
var _busy := false
var _solver: DotsPuzzles.Solver
var _tries_label: Label
var _feedback: Label
var _end_card: PanelContainer
var _end_title: Label
var _end_text: Label
var _end_row: HBoxContainer
var _answer_button: Button
var _round := 0  ## Bumps on reset so a pending search is dropped.
var _threads: Array[Thread] = []


static func create(p_puzzle: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dots_puzzle_screen.gd").new()
	s.puzzle = p_puzzle
	s.game_id = "dots5" if int(p_puzzle.get("size", 3)) == 5 else "dots3"
	return s


func _ready() -> void:
	_mover = int(puzzle["turn"])
	_solver = DotsPuzzles.Solver.new(int(puzzle["size"]))
	var col := page(false, 64, 40)
	_tries_label = Ui.label("", 26, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Dots puzzle %s · %d") % [str(Games.info(game_id)["rules_name"]), int(puzzle["id"])], _tries_label))

	var card := Ui.card(Ui.CARD, Ui.LINE, 26)
	var row := Ui.hbox(20)
	var ink := PlayScreen.ink_swatch(_mover)  # The colour you play.
	ink.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ink)
	var words := Ui.vbox(8)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var goal := Ui.label(DotsPuzzles.goal_text(puzzle), 32, Ui.INK, "bold")
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(goal)
	words.add_child(Ui.label("You play red" if _mover == 0 else "You play blue", 24, Ui.MUTED))
	words.add_child(_difficulty(int(puzzle["difficulty"])))
	row.add_child(words)
	card.add_child(row)
	col.add_child(card)

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 600
	col.add_child(area)
	board = Board.new()
	board.reduce_motion = Store.setting("reduce_motion")
	board.show_hints = Store.setting("hints")
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(_on_played)
	board.before_move.connect(func(s: D.State) -> void: _before = s)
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
	_end_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ev.add_child(_end_text)
	_end_row = Ui.hbox(16)
	ev.add_child(_end_row)
	_end_card.add_child(ev)
	_end_card.visible = false
	col.add_child(_end_card)
	_reset()


func _difficulty(level: int) -> HBoxContainer:
	var row := Ui.hbox(8)
	for i in 5:
		var d := PanelContainer.new()
		d.custom_minimum_size = Vector2(26, 26)
		d.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT if i < level else Ui.SOFT, Color(0, 0, 0, 0), 13, 0, 0))
		row.add_child(d)
	row.add_child(Ui.label(["", "Gentle", "Easy", "Medium", "Tricky", "Hard"][clampi(level, 1, 5)], 24, Ui.MUTED))
	return row


func _on_played(kind: String) -> void:
	match kind:
		"line": Sfx.play("place")
		"box": Sfx.play("capture")
		"nope": Sfx.play("nope")


func _taken(s: D.State) -> int:
	return s.score[_mover] - _start_boxes


func _reset() -> void:
	if _end_card.visible:
		return
	_round += 1
	_busy = false
	_at_start = true
	var s := DotsPuzzles.position(puzzle)
	_start_boxes = s.score[_mover]
	board.interactive = true
	board.focus_lines = PackedInt32Array()
	board.set_state(s)
	if revealed:
		board.focus_lines = PackedInt32Array([int(puzzle["answer"])])
	_tries_label.text = tr("Try %d") % tries
	_feedback.text = "Your move"


## Runs a search on its own thread so the screen keeps moving (the web build has no
## threads, so there it runs at once). A search left over from before a reset finishes
## first.
func _search(job: Callable) -> Variant:
	if OS.has_feature("web"):
		return job.call()
	while not _threads.is_empty():  # One search at a time: they share the solver's table.
		await get_tree().process_frame
	var t := Thread.new()
	_threads.append(t)
	t.start(job)
	while t.is_alive():
		await get_tree().process_frame
	var out: Variant = t.wait_to_finish()
	_threads.erase(t)
	return out


func _on_move(line: int) -> void:
	if _busy or _end_card.visible:
		return
	_busy = true
	board.interactive = false
	board.focus_lines = PackedInt32Array()
	var round_id := _round
	var before := _before
	# The first line is the proven answer; later ones are checked by searching.
	var good := line == int(puzzle["answer"])
	if not _at_start:
		var lines: PackedInt32Array = await _search(_solver.good_lines.bind(before))
		if not is_inside_tree() or round_id != _round:
			return
		good = lines.has(line)
	_at_start = false
	if not good:
		var v: int = await _search(_solver.line_value.bind(before, line))
		if not is_inside_tree() or round_id != _round:
			return
		_wrong(_taken(before) + (D.boxes_left(before) + v) / 2)
		return
	await _settle()
	if not is_inside_tree() or round_id != _round:
		return
	# Your turn goes on while you close boxes; otherwise the computer answers, line by
	# line, until your turn comes round again.
	var theirs := 0
	while not D.is_over(board.state) and board.state.turn != _mover:
		_feedback.text = "Good. Now the computer answers…" if theirs == 0 else "The computer closed a box and goes again…"
		await get_tree().create_timer(0.5 if theirs == 0 else 0.35).timeout
		if not is_inside_tree() or round_id != _round:
			return
		var reply: int = await _search(_solver.toughest.bind(board.state, 1500 if OS.has_feature("web") else 0))
		if not is_inside_tree() or round_id != _round:
			return
		board.play_move(reply)
		theirs += 1
		await _settle()
		if not is_inside_tree() or round_id != _round:
			return
	if D.is_over(board.state):
		_solved()
		return
	_busy = false
	board.interactive = true
	var s := board.state
	if theirs == 0:
		_feedback.text = tr("A box! Draw another line. You have %d of %d.") % [_taken(s), int(puzzle["target"])]
	else:
		_feedback.text = tr("Your move. You have %d of %d.") % [_taken(s), int(puzzle["target"])]
	if revealed:
		var hint: PackedInt32Array = await _search(_solver.good_lines.bind(s))
		if is_inside_tree() and round_id == _round and not hint.is_empty():
			board.focus_lines = PackedInt32Array([hint[0]])


func _settle() -> void:
	while board.busy and is_inside_tree():
		await get_tree().process_frame


## Says how few boxes the line would leave you, then resets for another try.
func _wrong(at_most: int) -> void:
	Sfx.play("nope")
	board.interactive = false
	var round_id := _round
	_feedback.text = tr("Not quite: after that line, their best play holds you to %d.") % at_most
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree() or round_id != _round:
		return
	tries += 1
	_reset()


func _reveal() -> void:
	revealed = true
	_answer_button.disabled = true
	_reset()
	_feedback.text = "The glowing line is the right one to start with."


func _solved() -> void:
	board.interactive = false
	_busy = true
	Sfx.vibrate(40)
	Sfx.play("solved")
	_feedback.text = tr("You took %d of the %d boxes.") % [_taken(board.state), int(puzzle["left"])]
	Store.solve_puzzle(game_id, int(puzzle["id"]))
	_end_title.text = "Solved!" if not revealed else "Solved with a hint"
	var how := tr("First try!") if tries == 1 else tr("Solved in %d tries.") % tries
	_end_text.text = how + " " + DotsPuzzles.lesson(puzzle)
	for c in _end_row.get_children():
		c.queue_free()
	var next := Store.next_puzzle(game_id, int(puzzle["id"]))
	_end_row.add_child(Ui.button("Next puzzle", func() -> void: app.replace(create(next)), false, 104))
	_end_row.add_child(Ui.button("Done", func() -> void: app.pop(), true, 104))
	_end_card.visible = true
	_end_card.modulate.a = 0.0
	create_tween().tween_property(_end_card, "modulate:a", 1.0, 0.25).set_delay(0.3)


func _exit_tree() -> void:
	for t in _threads:
		if t.is_started():
			t.wait_to_finish()
