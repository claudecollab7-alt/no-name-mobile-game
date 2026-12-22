extends AppScreen
## One Hnefatafl puzzle (BUILD_PLAN.md G14.7), on either board. You play the side to move:
## get the king out, or capture him, within n of your moves. Your first move is checked
## against the one right answer; after that each move is judged by searching it out, and
## the computer answers with its toughest defence. A wrong move is explained and the
## position resets; each reset counts as a try. "Show answer" rings the right move, piece
## and square, each time it is yours (a revealed puzzle still counts as solved). Next
## puzzle goes to the next unsolved one, easiest first.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const Board := preload("res://games/hnefatafl/board/hnefatafl_board_view.gd")
const REPLY_MS := 2500  ## The longest the computer looks for its toughest reply.
const WEB_REPLY_MS := 1500  ## The same in the browser, where the screen has to wait for it.

var puzzle := {}
var game_id := "hnefatafl7"
var board: Board
var tries := 1
var revealed := false
var _mover := H.KINGS_SIDE
var _size := 7
var _moves_left := 1
var _at_start := true  ## Your first move: its answer is known.
var _answer := -1  ## Once revealed: the move to ring.
var _busy := false
var _tries_label: Label
var _feedback: Label
var _end_card: PanelContainer
var _end_title: Label
var _end_text: Label
var _end_row: HBoxContainer
var _answer_button: Button
var _under: VBoxContainer  ## The hint line and buttons, until the closing card replaces them.
var _round := 0  ## Bumps on reset so a pending reply is dropped.
var _threads: Array[Thread] = []  ## Judging a move, or finding the computer's reply.


static func create(p_puzzle: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/hnefatafl_puzzle_screen.gd").new()
	s.puzzle = p_puzzle
	s.game_id = "hnefatafl11" if int(p_puzzle.get("size", 7)) == 11 else "hnefatafl7"
	return s


func _ready() -> void:
	_mover = int(puzzle["turn"])
	_size = int(puzzle["size"])
	var col := page(false, 64, 40)
	_tries_label = Ui.label("", 26, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Hnefatafl puzzle %s · %d") % [str(Games.info(game_id)["rules_name"]), int(puzzle["id"])], _tries_label))

	var card := Ui.card(Ui.CARD, Ui.LINE, 26)
	var row := Ui.hbox(20)
	var piece := PanelContainer.new()  # The side you play.
	piece.custom_minimum_size = Vector2(64, 64)
	piece.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tones: Array = Board.PIECES[_mover]
	piece.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 32, 5, 0))
	row.add_child(piece)
	var words := Ui.vbox(8)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var goal := Ui.label(HnefataflPuzzles.goal_text(puzzle), 32, Ui.INK, "bold")
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(goal)
	words.add_child(Ui.label("You play the king's side" if _mover == H.KINGS_SIDE else "You play the attackers", 24, Ui.MUTED))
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
	board.human_moved.connect(_on_moved)

	var below := MarginContainer.new()
	below.custom_minimum_size.y = 300  # Room for the closing card.
	below.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(below)
	_under = Ui.vbox(24)
	below.add_child(_under)
	_feedback = Ui.label("", 30, Ui.MUTED)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.y = 84
	_under.add_child(_feedback)

	var buttons := Ui.hbox(18)
	buttons.add_child(Ui.button("Start over", _reset))
	_answer_button = Ui.button("Show answer", _reveal)
	buttons.add_child(_answer_button)
	_under.add_child(buttons)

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
	_end_card.size_flags_vertical = Control.SIZE_SHRINK_END
	below.add_child(_end_card)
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
		"pick": Sfx.play("select")
		"move": Sfx.play("move")
		"capture": Sfx.play("capture")
		"nope": Sfx.play("nope")


func _reset() -> void:
	if _end_card.visible:
		return
	_round += 1
	_at_start = true
	_moves_left = int(puzzle["n"])
	_answer = HnefataflPuzzles.answer(puzzle) if revealed else -1
	_tries_label.text = tr("Try %d") % tries
	board.set_state(HnefataflPuzzles.position(puzzle))
	_your_move()


## Your move, from the position on the board.
func _your_move() -> void:
	_busy = false
	board.interactive = true
	board.refresh_targets()
	_ring_answer()
	if _at_start:
		_feedback.text = tr("Your move. Follow the rings.") if revealed else tr("Your move")
	elif _moves_left > 1:
		_feedback.text = tr("Your move · %d left") % _moves_left
	else:
		_feedback.text = tr("Your move · last one")


## Rings the piece to move and its square, once the answer is shown.
func _ring_answer() -> void:
	if revealed and _answer >= 0:
		board.focus_points = PackedInt32Array([H.from_of(_size, _answer), H.to_of(_size, _answer)])
	else:
		board.focus_points = PackedInt32Array()


func _on_moved(m: int) -> void:
	if _busy or _end_card.visible:
		return
	_busy = true
	board.interactive = false
	board.focus_points = PackedInt32Array()
	_judge(m)


## Your move has been played: was it right?
func _judge(m: int) -> void:
	var round_id := _round
	await _settle()
	if not is_inside_tree() or round_id != _round:
		return
	var after: H.State = board.state
	var good: bool
	if _at_start:  # Only one first move does it.
		good = m == HnefataflPuzzles.answer(puzzle)
	else:
		var verdict: Variant = await _on_thread(HnefataflPuzzles.move_was_good.bind(after, _mover, _moves_left - 1))
		if not is_inside_tree() or round_id != _round:
			return
		good = verdict
	if not good:
		_wrong()
		return
	_at_start = false
	_moves_left -= 1
	if HnefataflPuzzles.has_won(after, _mover):
		_solved()
		return
	_feedback.text = "Good. Now the computer answers…"
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree() or round_id != _round:
		return
	var limit := WEB_REPLY_MS if OS.has_feature("web") else REPLY_MS
	var reply: Variant = await _on_thread(HnefataflPuzzles.toughest_reply.bind(after, _moves_left, limit))
	if not is_inside_tree() or round_id != _round:
		return
	board.play_move(int(reply))
	await _settle()
	if not is_inside_tree() or round_id != _round:
		return
	if revealed:
		var good_moves: Variant = await _on_thread(HnefataflPuzzles.good_moves.bind(board.state, _moves_left))
		if not is_inside_tree() or round_id != _round:
			return
		_answer = (good_moves as PackedInt32Array)[0] if not (good_moves as PackedInt32Array).is_empty() else -1
	_your_move()


## Runs a search on its own thread so the screen keeps moving. The web build has no
## threads, so there it runs at once.
func _on_thread(work: Callable) -> Variant:
	if OS.has_feature("web"):
		return work.call()
	var t := Thread.new()
	_threads.append(t)
	t.start(work)
	while t.is_alive():
		await get_tree().process_frame
	if not t.is_started():
		return null  # The screen closed and collected it.
	var out: Variant = t.wait_to_finish()
	_threads.erase(t)
	return out


func _exit_tree() -> void:
	for t in _threads:
		if t.is_started():
			t.wait_to_finish()


func _settle() -> void:
	while board.busy and is_inside_tree():
		await get_tree().process_frame


## Says why the move fails, then resets for another try.
func _wrong() -> void:
	Sfx.play("nope")
	var round_id := _round
	if _moves_left == 1:
		_feedback.text = "Not quite: the king isn't out yet." if _mover == H.KINGS_SIDE else "Not quite: that doesn't take the king."
	else:
		_feedback.text = "Not quite: with that, they can hold out."
	await get_tree().create_timer(2.0).timeout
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
	_busy = true
	Sfx.vibrate(40)
	Sfx.play("solved")
	_under.visible = false
	Store.solve_puzzle(game_id, int(puzzle["id"]))
	_end_title.text = "Solved!" if not revealed else "Solved with a hint"
	_end_text.text = tr("First try!") if tries == 1 else tr("Solved in %d tries.") % tries
	for c in _end_row.get_children():
		c.queue_free()
	var next := Store.next_puzzle(game_id, int(puzzle["id"]))
	_end_row.add_child(Ui.button("Next puzzle", func() -> void: app.replace(create(next)), false, 104))
	_end_row.add_child(Ui.button("Done", func() -> void: app.pop(), true, 104))
	_end_card.visible = true
	_end_card.modulate.a = 0.0
	create_tween().tween_property(_end_card, "modulate:a", 1.0, 0.25).set_delay(0.3)
