extends AppScreen
## A Dots and Boxes game in progress (DISCUSSION.md section 39): the opponent's panel on
## top, the board, your panel below, each with the boxes they have closed, and a one-line
## hint that follows the game: draw a line, a box closed so go again, a box ready to
## close, and when every line gives boxes away. Red (player 0) always moves first; against
## the computer you chose whether that is you. Modes: "computer", "pass" (two people,
## one phone; Player 1 is red) and "online" (through the server, which checks every line;
## 45 seconds a line, set phrases and faces for chat). A turn can be several lines:
## closing a box means drawing again, for the computer and the other player online too,
## whose lines are drawn here one after another.

const D := preload("res://games/dots/dots_rules.gd")
const Board := preload("res://games/dots/board/dots_board_view.gd")
const AI := preload("res://games/dots/ai/dots_opponent.gd")
const ResultScreen := preload("res://shell/screens/dots_result_screen.gd")
const GamePage := preload("res://shell/screens/dots_game_page.gd")

const LEVEL_NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const END_PAUSE := 0.8  ## Seconds to look at the final board before the result card.

var game_id := "dots3"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 if you move first (red), 1 if second (blue).
var tossed := false  ## Who moves first was decided by a coin toss.
var opponent := {}  ## Online: {name, avatar, colour}
var start_state := {}  ## Online: position sent by the server

var board: Board
var _ai := AI.new()
var _panels: Array = []  ## Per player number: [panel, pill, count label]
var _hint: Label
var _history: Array = []  ## States before each of your lines, for undo.
var _thinking := false
var _finished := false
var _game_id := 0  ## Bumps on restart so a pending computer move is dropped.
var _threads: Array[Thread] = []
var _turn_of := -1  ## Whose turn it was at the last settled position.
var _score_at_turn := PackedInt32Array([0, 0])  ## The score when that turn began.
var _lead := ""  ## What the other side took in their last turn, said when yours begins.
var _deadline := 0  ## Online: when the current line runs out (ticks msec)
var _notice_until := 0  ## Online: a notice shows in the hint line until then
var _incoming: Array = []  ## Online: [line, side, server state] still to draw here, in order
var _unconfirmed := 0  ## Online: your lines sent but not yet back from the server


static func create(id: String, p_mode: String, p_level: String, p_first := true, p_tossed := false) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dots_play_screen.gd").new()
	s.game_id = id
	s.mode = p_mode
	s.level = p_level
	s.me = 0 if p_first or p_mode == "pass" else 1
	s.tossed = p_tossed
	return s


## An online game, from the server's "start" message.
static func create_online(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dots_play_screen.gd").new()
	s.game_id = str(msg.get("game", "dots3"))
	s.mode = "online"
	s.me = 0 if str(msg.get("you", "first")) == "first" else 1
	s.opponent = msg.get("opponent", {})
	s.start_state = msg.get("state", {})
	s._deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
	return s


func _size() -> int:
	return GamePage.size_of(game_id)


func _ready() -> void:
	var col := page(false, 64, 40)
	var help := Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, game_id))
	if mode == "online":
		var bar := Ui.hbox(24)
		bar.add_child(Ui.icon_button("arrow-left", _confirm_leave))
		var t := Ui.heading(tr("vs %s") % _them(), 48)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		bar.add_child(t)
		bar.add_child(help)
		col.add_child(bar)
	else:
		var title := "Pass and play" if mode == "pass" else tr("vs Computer · %s") % tr(LEVEL_NAMES.get(level, "Medium"))
		col.add_child(top_bar(title, help))
	_panels.resize(2)
	_panels[1 - me] = _player_panel(1 - me)
	col.add_child(_panels[1 - me][0])

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 700
	col.add_child(area)
	board = Board.new()
	board.show_hints = Store.setting("hints")
	board.reduce_motion = Store.setting("reduce_motion")
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.changed.connect(_on_changed)
	board.played.connect(_on_played)
	board.before_move.connect(func(s: D.State) -> void:
		if mode == "computer":
			_history.append(s))
	board.human_moved.connect(func(line: int) -> void:
		if mode == "online":
			_unconfirmed += 1
			Online.send({"t": "move", "m": line}))

	_panels[me] = _player_panel(me)
	col.add_child(_panels[me][0])

	_hint = Ui.label("", 30, Ui.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.y = 80
	col.add_child(_hint)

	var row := Ui.hbox(18)
	if mode == "online":
		row.add_child(Ui.button("Chat", _open_chat))
		row.add_child(Ui.button("Resign", _confirm_resign))
		Online.message.connect(_on_online)
		OnlineLink.attach(self)
	else:
		row.add_child(Ui.button("Restart", _restart))
	if mode == "computer":
		row.add_child(Ui.button("Undo", _undo))
	col.add_child(row)
	if mode == "online":
		board.set_state(D.from_dict(start_state))
	else:
		board.new_game(_size())


func _them() -> String:
	return str(opponent.get("name", "Player"))


func _player_name(p: int) -> String:
	if mode == "pass":
		return tr("Player %d") % (p + 1)
	if p == me:
		return tr("You")
	return _them() if mode == "online" else tr("Computer")


func _player_panel(p: int) -> Array:
	var panel := Ui.card(Ui.PANEL, Ui.LINE, 22)
	var row := Ui.hbox(22)
	panel.add_child(row)
	if mode == "computer" and p != me:
		var bot := PanelContainer.new()
		bot.custom_minimum_size = Vector2(84, 84)
		bot.add_theme_stylebox_override("panel", Ui.box(Ui.WARM, Ui.ACCENT_LINE, 42, 3, 0))
		var ic := Ui.icon("robot", 52, Ui.ACCENT)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bot.add_child(ic)
		row.add_child(bot)
	elif mode == "pass":
		row.add_child(Ui.avatar("goat" if p == 0 else "tiger", p, 84))
	elif mode == "online" and p != me:
		row.add_child(Ui.avatar(str(opponent.get("avatar", "goat")), int(opponent.get("colour", 0)), 84))
	else:
		row.add_child(Ui.avatar(Store.avatar(), Store.avatar_colour(), 84))
	var text := Ui.vbox(0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var name_row := Ui.hbox(14)
	text.add_child(name_row)
	name_row.add_child(Ui.heading(_player_name(p), 40))
	var pill := Ui.pill("Your turn")
	name_row.add_child(pill)
	text.add_child(Ui.label("Red · moves first" if p == 0 else "Blue · moves second", 26, Ui.MUTED))
	var count := Ui.heading("0", 48)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(count)
	row.add_child(ink_swatch(p))
	return [panel, pill, count]


## A small closed box in the player's ink, as stamped on the board.
static func ink_swatch(p: int, side := 64) -> Control:
	var ink: Array = Board.INKS[p]
	var d := PanelContainer.new()
	d.custom_minimum_size = Vector2(side, side)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg: Color = ink[1]
	d.add_theme_stylebox_override("panel", Ui.box(Color(bg, 0.35), ink[0], 10, 5, 0))
	return d


func _human_turn() -> bool:
	return mode == "pass" or board.state.turn == me


func _on_played(kind: String) -> void:
	match kind:
		"line": Sfx.play("place")
		"box": Sfx.play("capture")
		"nope": Sfx.play("nope")


func _pill_text(p: int, res: int) -> String:
	if res != D.ONGOING:
		return "Winner"
	if mode == "pass":
		return "To move"
	if mode == "computer":
		return "Your turn" if p == me else "Thinking…"
	var left := maxi(0, ceili((_deadline - Time.get_ticks_msec()) / 1000.0))
	return (tr("Your turn · %d") if p == me else tr("Their turn · %d")) % left


## "The computer closed 3 boxes. ", said when your turn comes back after it took some.
func _took_line(p: int, n: int) -> String:
	if n <= 0 or (mode != "pass" and p == me):
		return ""
	var who := tr("The computer") if mode == "computer" else _player_name(p)  # Online: their name.
	return (tr("%s closed a box. ") % who) if n == 1 else (tr("%s closed %d boxes. ") % [who, n])


## What the player to move does now.
func _your_line(s: D.State) -> String:
	var line: String
	var moves := D.legal_moves(s)
	var can_close := Array(moves).any(func(l: int) -> bool: return D.closes(s, l) > 0)
	var any_safe := Array(moves).any(func(l: int) -> bool: return D.gives(s, l) == 0)
	if board.show_hints and can_close:
		line = tr("A box has three sides: draw the fourth to close it.")
	elif board.show_hints and not any_safe:
		line = tr("Every line now gives boxes away. Give away as few as you can.")
	else:
		line = tr("Tap between two dots to draw a line.")
	if mode == "pass":
		line = tr("%s: ") % _player_name(s.turn) + line
	return line


func _on_changed() -> void:
	var s := board.state
	var res := D.result(s)
	var over := res != D.ONGOING
	for p in 2:
		var parts: Array = _panels[p]
		var active := (not over and s.turn == p) or (res == D.WIN_0 and p == 0) or (res == D.WIN_1 and p == 1)
		(parts[0] as PanelContainer).add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.ACCENT if active else Ui.LINE, 36, 4 if active else 3, 22))
		(parts[1] as Label).visible = active
		(parts[1] as Label).text = _pill_text(p, res)
		(parts[2] as Label).text = str(s.score[p])
	board.interactive = not over and _human_turn() and not _finished and _incoming.is_empty()
	# What the last turn brought, worked out once when the turn changes hands.
	if s.turn != _turn_of or s.moves_played == 0:
		_lead = ""
		if _turn_of >= 0 and s.moves_played > 0:
			_lead = _took_line(_turn_of, s.score[_turn_of] - _score_at_turn[_turn_of])
		_turn_of = s.turn
		_score_at_turn = s.score.duplicate()
	var lead := _lead
	# The player to move drew the last line too: it closed a box, so they go again.
	var again := s.last_move >= 0 and s.lines[s.last_move] == s.turn
	if mode == "online":
		if over:
			_hint.text = ResultScreen.end_line(s, _names())
		elif Time.get_ticks_msec() < _notice_until:
			pass
		elif s.turn != me:
			_hint.text = (tr("%s closed a box and goes again…") % _them()) if again else tr("Waiting for %s…") % _them()
		elif again:
			_hint.text = tr("A box! Draw another line.")
		else:
			_hint.text = lead + _your_line(s)
		return
	if over:
		_hint.text = ResultScreen.end_line(s, _names())
		_finish(res)
		return
	if not _human_turn():
		if s.moves_played == 0:
			_hint.text = "Coin toss: the computer moves first." if tossed else "The computer moves first."
		elif again:
			_hint.text = tr("The computer closed a box and goes again…")
		else:
			_hint.text = tr("The computer is thinking…")
		_computer_move()
		return
	if again:
		_hint.text = tr("A box! Draw another line.") if mode != "pass" else tr("%s: a box! Draw another line.") % _player_name(s.turn)
	elif s.moves_played <= 1 and tossed and mode == "computer":
		_hint.text = ("Coin toss: you move first. " if me == 0 else "Coin toss: you move second. ") + _your_line(s)
	else:
		_hint.text = lead + _your_line(s)


## Names for the end line, per player number, as the subject of a sentence.
func _names() -> Array:
	var out: Array = []
	for p in 2:
		if mode != "pass" and p == me:
			out.append("You")
		elif mode == "computer":
			out.append("The computer")
		elif mode == "online":
			out.append(_them())
		else:
			out.append(_player_name(p))
	return out


func _computer_move() -> void:
	if _thinking:
		return
	_thinking = true
	board.interactive = false
	var id := _game_id
	await get_tree().create_timer(0.35).timeout  # A short beat so each line reads.
	if not is_inside_tree() or _finished or id != _game_id:
		return
	var snapshot := board.state
	var m: int
	if OS.has_feature("web"):
		m = _ai.choose_move(snapshot, level, 700)  # Single-threaded: keep pauses short.
	else:
		var t := Thread.new()
		_threads.append(t)
		t.start(_ai.choose_move.bind(snapshot, level))
		while t.is_alive():
			await get_tree().process_frame
		m = t.wait_to_finish()
		_threads.erase(t)
	if not is_inside_tree() or _finished or id != _game_id:
		return
	_thinking = false
	board.play_move(m)


func _restart() -> void:
	_game_id += 1
	_history.clear()
	_finished = false
	_thinking = false
	_turn_of = -1
	_ai = AI.new()  # A search still running from the last game keeps its own copy.
	board.interactive = true
	board.new_game(_size())


## Takes back your last line and everything after it.
func _undo() -> void:
	if _thinking or _history.is_empty() or _finished:
		return
	_game_id += 1
	_turn_of = -1
	board.set_state(_history.pop_back())


func _outcome(res: int) -> String:
	if res == D.DRAW:
		return "draw"
	return "win" if (res == D.WIN_0) == (me == 0) else "loss"


func _finish(res: int) -> void:
	if _finished:
		return
	_finished = true
	board.interactive = false
	Store.record_seat_game(game_id, mode, me == 0, level, _outcome(res))
	var id := _game_id
	await get_tree().create_timer(END_PAUSE).timeout  # A look at the final board first.
	if not is_inside_tree() or id != _game_id:
		return
	app.push(ResultScreen.create(board.state, game_id, mode, level, me, tossed))


# ---------- Online ----------

func _process(_delta: float) -> void:
	if mode != "online" or _finished or board == null or board.state == null:
		return
	if not _incoming.is_empty() and not board.busy:
		_draw_incoming(_incoming.pop_front())
	var s := board.state
	if D.result(s) == D.ONGOING:
		(_panels[s.turn][1] as Label).text = _pill_text(s.turn, D.ONGOING)
	if _notice_until != 0 and Time.get_ticks_msec() >= _notice_until:
		_notice_until = 0
		_on_changed()


## One line the server has played: theirs (or one played for you when time ran out) is
## drawn here; yours is already drawn. Once nothing of yours is still on its way, the
## board is checked against the server's.
func _draw_incoming(item: Array) -> void:
	var line: int = item[0]
	var server: D.State = item[2]
	if item[1] == _my_side() and _unconfirmed > 0:
		_unconfirmed -= 1
	elif D.is_legal(board.state, line):
		board.play_move(line)
	if _unconfirmed == 0 and D.to_dict(board.state) != D.to_dict(server):
		board.set_state(server)
	if _incoming.is_empty():
		_on_changed()  # The board can take taps again.


func _notice(text: String) -> void:
	_hint.text = text
	_notice_until = Time.get_ticks_msec() + 3500


func _my_side() -> String:
	return "first" if me == 0 else "second"


func _on_online(msg: Dictionary) -> void:
	if not is_inside_tree() or _finished:
		return
	match str(msg.get("t", "")):
		"moved":
			_incoming.append([int(msg.get("m", -1)), str(msg.get("by", "")), D.from_dict(msg.get("state", {}))])
			board.interactive = false
			_deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
		"sync", "start":  # "start" again: back after a lost connection.
			_incoming.clear()
			_unconfirmed = 0
			board.set_state(D.from_dict(msg.get("state", {})))
			_deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
		"timeout":
			if str(msg.get("side", "")) == _my_side():
				_notice("Time ran out, so a line was drawn for you. Next time the game is lost.")
			else:
				_notice(tr("%s ran out of time. A line was drawn for them.") % _them())
		"chat":
			if not bool(Store.data["online"]["muted"]):
				_bubble(false, int(msg.get("id", -1)))
		"opponent_away":
			_notice(tr("%s lost connection. Waiting up to a minute for them…") % _them())
			_notice_until = Time.get_ticks_msec() + 60000
		"opponent_back":
			_notice(tr("%s is back.") % _them())
		"end":
			_finish_online(msg)


func _finish_online(msg: Dictionary) -> void:
	_finished = true
	board.interactive = false
	var final_state := D.from_dict(msg.get("state", {}))
	var winner := str(msg.get("winner", ""))
	var outcome := "draw" if winner == "draw" else ("win" if winner == _my_side() else "loss")
	Store.record_seat_game(game_id, "online", me == 0, "", outcome)
	# Let the last lines draw before the result pops up.
	while is_inside_tree() and (not _incoming.is_empty() or board.busy):
		if not board.busy:
			var item: Array = _incoming.pop_front()
			if item[1] != _my_side() and D.is_legal(board.state, item[0]):
				board.play_move(item[0])
		await get_tree().process_frame
	if not is_inside_tree():
		return
	if D.to_dict(board.state) != D.to_dict(final_state):
		board.set_state(final_state)
	if D.result(final_state) != D.ONGOING:
		await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree():
		return
	var r: AppScreen = ResultScreen.create(final_state, game_id, "online", "", me, false)
	r.set("opponent", opponent)
	r.set("winner", winner)
	r.set("reason", str(msg.get("reason", "")))
	app.push(r)


func _confirm_leave() -> void:
	if _finished:
		app.pop()
		return
	Modal.show(app, "Leave this game?", [Modal.text("Leaving counts as a loss, and your opponent wins.")], [
		["Stay", func() -> void: pass, true],
		["Leave", func() -> void:
			Online.send({"t": "leave"})
			_finished = true
			app.pop()],
	])


func _confirm_resign() -> void:
	Modal.show(app, "Resign?", [Modal.text(tr("%s wins this game.") % _them())], [
		["Keep playing", func() -> void: pass, true],
		["Resign", func() -> void: Online.send({"t": "resign"})],
	])


func _open_chat() -> void:
	OnlineChat.open_picker(app, _them(), func(id: int) -> void:
		Online.send({"t": "chat", "id": id})
		_bubble(true, id))


func _bubble(mine: bool, id: int) -> void:
	OnlineChat.bubble(self, _panels[me if mine else 1 - me][0], mine, id)


func _exit_tree() -> void:
	for t in _threads:
		if t.is_started():
			t.wait_to_finish()
	if mode == "online" and not _finished:
		Online.send({"t": "leave"})
