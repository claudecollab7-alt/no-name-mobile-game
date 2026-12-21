extends AppScreen
## One Fanorona puzzle (BUILD_PLAN.md G13.7). You play the side to move, with your stones
## on the left. You play a whole turn, chain and all, and it is judged once it is over: a
## "take" puzzle asks for the most stones there are to take this turn; in a "win" puzzle
## the computer answers each turn with its toughest defence until the game is won. A wrong
## turn is explained and the position resets; each reset counts as a try. "Show answer"
## rings the right turn a step at a time (a revealed puzzle still counts as solved). Next
## puzzle goes to the next unsolved one, easiest first. The board stands tall, so the
## closing card takes the place of the buttons instead of squeezing the board.

const F := preload("res://games/fanorona/fanorona_rules.gd")
const Board := preload("res://games/fanorona/board/fanorona_board_view.gd")
const REPLY_MS := 2500  ## The longest the computer looks for its toughest reply.
const WEB_REPLY_MS := 1500  ## The same in the browser, where the screen has to wait for it.

var puzzle := {}
var game_id := "fanorona"
var board: Board
var tries := 1
var revealed := false
var _mover := 0  ## The side you play: 0 light, 1 dark.
var _turns_left := 1
var _turn_start: F.State  ## The position at the start of your turn.
var _steps := PackedInt32Array()  ## The steps of your turn so far.
var _answer := PackedInt32Array()  ## Once revealed: the turn being shown, as its steps.
var _at_start := true  ## Your first turn: its answer is known.
var _busy := false
var _tries_label: Label
var _feedback: Label
var _end_card: PanelContainer
var _end_title: Label
var _end_text: Label
var _end_row: HBoxContainer
var _answer_button: Button
var _done: Button  ## Ends your chain of captures.
var _under: VBoxContainer  ## The hint line and buttons, until the closing card replaces them.
var _round := 0  ## Bumps on reset so a pending reply is dropped.
var _threads: Array[Thread] = []  ## Judging a turn, or finding the computer's reply.


static func create(p_puzzle: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/fanorona_puzzle_screen.gd").new()
	s.puzzle = p_puzzle
	return s


func _ready() -> void:
	_mover = int(puzzle["turn"])
	var col := page(false, 64, 40)
	_tries_label = Ui.label("", 26, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("Fanorona puzzle %d") % int(puzzle["id"]), _tries_label))

	var card := Ui.card(Ui.CARD, Ui.LINE, 26)
	var row := Ui.hbox(20)
	var stone := PanelContainer.new()  # The colour you play.
	stone.custom_minimum_size = Vector2(64, 64)
	stone.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tones: Array = Board.STONES[_mover]
	stone.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 32, 5, 0))
	row.add_child(stone)
	var words := Ui.vbox(8)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var goal := Ui.label(FanoronaPuzzles.goal_text(puzzle), 32, Ui.INK, "bold")
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(goal)
	words.add_child(Ui.label("You play light" if _mover == 0 else "You play dark", 24, Ui.MUTED))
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
	board.bottom = _mover
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(_on_played)
	board.human_moved.connect(_on_step)
	board.changed.connect(_on_settled)

	var below := MarginContainer.new()
	below.custom_minimum_size.y = 310  # Room for the closing card.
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
	_done = Ui.button("Done", func() -> void: board.stop(), true)
	_done.disabled = true
	buttons.add_child(_done)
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
		"pick", "choose", "stop": Sfx.play("select")
		"move": Sfx.play("move")
		"capture": Sfx.play("capture")
		"nope": Sfx.play("nope")
	if _busy or board.busy:
		return
	if kind == "choose":
		_feedback.text = "This step can take either row. Tap a stone in the row you want."
		_ring_answer()
	elif kind == "pick":
		_feedback.text = _line_now()
		_ring_answer()


func _reset() -> void:
	if _end_card.visible:
		return
	_round += 1
	_at_start = true
	_turns_left = int(puzzle["n"])
	if revealed:
		_answer = FanoronaPuzzles.answer(puzzle)
	_tries_label.text = tr("Try %d") % tries
	_begin_turn(FanoronaPuzzles.position(puzzle))


## Your turn, from the position `s` (already on the board when the computer has replied).
func _begin_turn(s: F.State) -> void:
	_turn_start = s
	_steps = PackedInt32Array()
	_busy = false
	board.interactive = true
	if board.state != s:
		board.set_state(s)
	else:
		board.refresh_targets()
	_done.disabled = true
	_feedback.text = _line_now()
	_ring_answer()


## Stones taken so far this turn.
func _taken() -> int:
	return F.count(_turn_start, 1 - _mover) - F.count(board.state, 1 - _mover)


func _line_now() -> String:
	if board.state.chain >= 0:
		return tr("%d taken so far. Capture again, or tap Done to end your turn.") % _taken()
	if str(puzzle["goal"]) == "take" or _at_start:
		return tr("Your turn. Follow the rings.") if revealed else tr("Your turn")
	return tr("Your turn · %d left") % _turns_left if _turns_left > 1 else tr("Your turn · last one")


func _on_step(m: int) -> void:
	if _busy or _end_card.visible:
		return
	_steps.append(m)
	board.focus_points = PackedInt32Array()
	if board.state.chain < 0:  # The turn is over.
		_busy = true
		board.interactive = false
		_done.disabled = true
		_judge()


## A step has played out: in a chain, say what can happen next.
func _on_settled() -> void:
	if _busy or _turn_start == null or _end_card.visible or board.state.chain < 0:
		return
	_done.disabled = not board.can_stop()
	_feedback.text = _line_now()
	_ring_answer()


## Rings the next step of the turn being shown, as long as you have followed it: your
## stone and where it goes, then the row to take when there is a choice.
func _ring_answer() -> void:
	board.focus_points = PackedInt32Array()
	var k := _steps.size()
	if not revealed or k >= _answer.size() or _answer.slice(0, k) != _steps:
		return
	var m := _answer[k]
	if m == F.STOP:
		_feedback.text = "Stop here: tap Done to end your turn."
	elif board.pending < 0:
		board.focus_points = PackedInt32Array([F.from_of(m), F.to_of(m)])
	elif board.pending == F.to_of(m):
		board.focus_points = PackedInt32Array([F.captured(board.state, m)[0]])


## Your turn is over: was it right?
func _judge() -> void:
	var round_id := _round
	await _settle()
	if not is_inside_tree() or round_id != _round:
		return
	var after: F.State = board.state
	var good: bool
	if _at_start and str(puzzle["goal"]) == "win":  # Every right first turn ends in one position.
		good = F.key(after) == F.key(FanoronaPuzzles.after_turn(_turn_start, FanoronaPuzzles.answer(puzzle)))
	else:
		var verdict: Variant = await _on_thread(FanoronaPuzzles.turn_was_good.bind(puzzle, after, _mover, _taken(), _turns_left - 1))
		if not is_inside_tree() or round_id != _round:
			return
		good = verdict
	if not good:
		_wrong()
		return
	_at_start = false
	_turns_left -= 1
	if str(puzzle["goal"]) == "take" or FanoronaPuzzles.has_won(after, _mover):
		_solved()
		return
	_feedback.text = "Good. Now the computer answers…"
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree() or round_id != _round:
		return
	var limit := WEB_REPLY_MS if OS.has_feature("web") else REPLY_MS
	var reply: Variant = await _on_thread(FanoronaPuzzles.toughest_reply.bind(puzzle, after, _turns_left, limit))
	if not is_inside_tree() or round_id != _round:
		return
	for m: int in reply:
		if not is_inside_tree() or round_id != _round:
			return
		board.play_move(m)
		await _settle()
		if not is_inside_tree():
			return
		await get_tree().create_timer(0.25).timeout
	if not is_inside_tree() or round_id != _round:
		return
	if revealed:
		var turns: Variant = await _on_thread(FanoronaPuzzles.good_turns.bind(puzzle, board.state, _turns_left))
		if not is_inside_tree() or round_id != _round:
			return
		_answer = turns[0] if not (turns as Array).is_empty() else PackedInt32Array()
	_begin_turn(board.state)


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


## Says why the turn fails, then resets for another try.
func _wrong() -> void:
	Sfx.play("nope")
	var round_id := _round
	if str(puzzle["goal"]) == "win":
		_feedback.text = "Not quite: with that, they can hold out."
	elif _taken() == 1:
		_feedback.text = tr("Not quite: that takes 1. There are %d to take.") % int(puzzle["target"])
	else:
		_feedback.text = tr("Not quite: that takes %d. There are %d to take.") % [_taken(), int(puzzle["target"])]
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
