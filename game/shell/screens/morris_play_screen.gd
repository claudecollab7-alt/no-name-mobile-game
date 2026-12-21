extends AppScreen
## A Nine Men's Morris game in progress (DISCUSSION.md section 38): the opponent's panel
## on top, the board with each player's stones to place beside it, your panel below, each
## with the stones they have left, and a one-line hint that follows the game: placing,
## moving, flying with three, and taking a stone after a mill. Light (player 0) always
## moves first; against the computer you chose whether that is you. Modes: "computer",
## "pass" (two people, one phone; Player 1 is light) and "online" (through the server,
## which checks every move; 45-second turns, set phrases and faces for chat).

const M := preload("res://games/morris/morris_rules.gd")
const Board := preload("res://games/morris/board/morris_board_view.gd")
const AI := preload("res://games/morris/ai/morris_opponent.gd")
const ResultScreen := preload("res://shell/screens/morris_result_screen.gd")

const LEVEL_NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const END_PAUSE := 0.8  ## Seconds to look at the final board before the result card.

var game_id := "morris"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 if you move first (light), 1 if second (dark).
var tossed := false  ## Who moves first was decided by a coin toss.
var opponent := {}  ## Online: {name, avatar, colour}
var start_state := {}  ## Online: position sent by the server

var board: Board
var _ai := AI.new()
var _panels: Array = []  ## Per player number: [panel, pill, count label]
var _hint: Label
var _history: Array = []  ## States before each of your moves, for undo.
var _thinking := false
var _finished := false
var _game_id := 0  ## Bumps on restart so a pending computer move is dropped.
var _threads: Array[Thread] = []
var _deadline := 0  ## Online: when the current turn runs out (ticks msec)
var _notice_until := 0


static func create(id: String, p_mode: String, p_level: String, p_first := true, p_tossed := false) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/morris_play_screen.gd").new()
	s.game_id = id
	s.mode = p_mode
	s.level = p_level
	s.me = 0 if p_first or p_mode == "pass" else 1
	s.tossed = p_tossed
	return s


## An online game, from the server's "start" message.
static func create_online(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/morris_play_screen.gd").new()
	s.game_id = str(msg.get("game", "morris"))
	s.mode = "online"
	s.me = 0 if str(msg.get("you", "first")) == "first" else 1
	s.opponent = msg.get("opponent", {})
	s.start_state = msg.get("state", {})
	s._deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
	return s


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
	board.bottom = me
	board.show_hints = Store.setting("hints")
	board.reduce_motion = Store.setting("reduce_motion")
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.changed.connect(_on_changed)
	board.played.connect(_on_played)
	board.before_move.connect(func(s: M.State) -> void:
		if mode == "computer":
			_history.append(s))
	board.human_moved.connect(func(m: int) -> void:
		if mode == "online":
			Online.send({"t": "move", "m": m}))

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
		board.set_state(M.from_dict(start_state))
	else:
		board.new_game()


func _them() -> String:
	return str(opponent.get("name", "Player"))


func _player_name(p: int) -> String:
	if mode == "pass":
		return tr("Player %d") % (p + 1)
	if p == me:
		return tr("You")
	return _them() if mode == "online" else tr("Computer")


## How a player is named mid-sentence: "the computer", "Player 2", their name.
func _who(p: int) -> String:
	if mode == "computer" and p != me:
		return tr("the computer")
	return _player_name(p)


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
	elif mode == "online" and p != me:
		row.add_child(Ui.avatar(str(opponent.get("avatar", "goat")), int(opponent.get("colour", 0)), 84))
	elif mode == "pass":
		row.add_child(Ui.avatar("goat" if p == 0 else "tiger", p, 84))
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
	text.add_child(Ui.label("Light · moves first" if p == 0 else "Dark · moves second", 26, Ui.MUTED))
	var count := Ui.heading(str(M.PIECES), 48)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(count)
	row.add_child(_stone(p))
	return [panel, pill, count]


## A stone in the player's colour, as on the board.
func _stone(p: int) -> Control:
	var tones: Array = Board.STONES[p]
	var d := PanelContainer.new()
	d.custom_minimum_size = Vector2(72, 72)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 36, 5, 0))
	return d


func _human_turn() -> bool:
	return mode == "pass" or board.state.turn == me


func _on_played(kind: String) -> void:
	match kind:
		"pick": Sfx.play("select")
		"place": Sfx.play("place")
		"move", "fly": Sfx.play("move")
		"mill": Sfx.play("solved")
		"capture": Sfx.play("capture")
		"nope": Sfx.play("nope")
	# Your own mill waits for you to choose the stone to take; a stone put back undoes that.
	if kind in ["mill", "pick"] and not board.busy and not _finished and not M.is_over(board.state):
		if board.pending >= 0:
			_hint.text = tr("A mill! Tap one of %s stones to take it.") % _whose(1 - board.state.turn)
		elif mode != "online" or Time.get_ticks_msec() >= _notice_until:
			_hint.text = _your_line(board.state)


## "the computer's", "Player 2's", "your".
func _whose(p: int) -> String:
	if mode != "pass" and p == me:
		return tr("your")
	return tr("%s's") % _who(p)


func _pill_text(p: int, res: int) -> String:
	if res != M.ONGOING:
		return "Winner"
	match mode:
		"pass":
			return "To move"
		"computer":
			return "Your turn" if p == me else "Thinking…"
	var left := maxi(0, ceili((_deadline - Time.get_ticks_msec()) / 1000.0))
	return (tr("Your turn · %d") if p == me else tr("Their turn · %d")) % left


## Says so when the other side's last move took one of the stones of the player to move.
func _take_lead(s: M.State) -> String:
	if s.last_move < 0 or M.take_of(s.last_move) == M.NONE:
		return ""
	var taker := 1 - s.turn
	if mode != "pass" and taker == me:
		return ""
	var who := "The computer" if mode == "computer" else _player_name(taker)
	return tr("%s made a mill and took a stone. ") % tr(who)


## What the player to move does now, by tapping.
func _your_line(s: M.State) -> String:
	var p := s.turn
	var line: String
	if M.placing(s, p):
		line = tr("Tap an empty point to place a stone.")
	elif M.can_fly(s, p):
		line = tr("Three stones left, so you can fly: tap a stone, then any empty point.")
	elif board.show_hints:
		line = tr("Tap a glowing stone, then the point it moves to.")
	else:
		line = tr("Tap one of your stones, then the point it moves to.")
	if mode == "pass":
		line = tr("%s: ") % _player_name(p) + line
	return _take_lead(s) + line


func _on_changed() -> void:
	var s := board.state
	var res := M.result(s)
	var over := res != M.ONGOING
	for p in 2:
		var parts: Array = _panels[p]
		var active := (not over and s.turn == p) or (res == M.WIN_0 and p == 0) or (res == M.WIN_1 and p == 1)
		(parts[0] as PanelContainer).add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.ACCENT if active else Ui.LINE, 36, 4 if active else 3, 22))
		(parts[1] as Label).visible = active
		(parts[1] as Label).text = _pill_text(p, res)
		(parts[2] as Label).text = str(M.pieces_left(s, p))
	board.interactive = not over and _human_turn() and not _finished
	if mode == "online":
		if over:
			_hint.text = ResultScreen.end_line(s, _names())
		elif Time.get_ticks_msec() >= _notice_until:
			_hint.text = _your_line(s) if s.turn == me else _take_lead(s) + tr("Waiting for %s…") % _them()
		return
	if over:
		_hint.text = ResultScreen.end_line(s, _names())
		_finish(res)
		return
	if not _human_turn():
		if s.moves_played == 0:
			_hint.text = "Coin toss: the computer moves first." if tossed else "The computer moves first."
		else:
			_hint.text = tr("The computer is thinking…")
		_computer_move()
		return
	if s.moves_played <= 1 and tossed and mode == "computer":
		_hint.text = ("Coin toss: you move first. " if me == 0 else "Coin toss: you move second. ") + _your_line(s)
	else:
		_hint.text = _your_line(s)


## Names for the end line, per player number, as the subject of a sentence.
func _names() -> Array:
	var out: Array = []
	for p in 2:
		if mode != "pass" and p == me:
			out.append("You")
		elif mode == "computer":
			out.append("The computer")
		else:
			out.append(_player_name(p))
	return out


func _computer_move() -> void:
	if _thinking:
		return
	_thinking = true
	board.interactive = false
	var id := _game_id
	await get_tree().create_timer(0.35).timeout  # A short beat so the turn change reads.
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
	_ai = AI.new()  # A search still running from the last game keeps its own copy.
	board.interactive = true
	board.new_game()


## Takes back your last move and everything after it.
func _undo() -> void:
	if _thinking or _history.is_empty() or _finished:
		return
	_game_id += 1
	board.set_state(_history.pop_back())


func _outcome(res: int) -> String:
	if res == M.DRAW:
		return "draw"
	return "win" if (res == M.WIN_0) == (me == 0) else "loss"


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
	var s := board.state
	if M.result(s) == M.ONGOING:
		(_panels[s.turn][1] as Label).text = _pill_text(s.turn, M.ONGOING)
	if _notice_until != 0 and Time.get_ticks_msec() >= _notice_until:
		_notice_until = 0
		_on_changed()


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
			var server := M.from_dict(msg.get("state", {}))
			var m := int(msg.get("m", -1))
			# Their moves play out here; your own taps have already been shown.
			if str(msg.get("by", "")) != _my_side():
				if M.legal_moves(board.state).has(m):
					board.play_move(m)
			if M.to_dict(board.state) != M.to_dict(server):
				board.set_state(server)
			_deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
		"sync", "start":  # "start" again: back after a lost connection.
			board.set_state(M.from_dict(msg.get("state", {})))
			_deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
		"timeout":
			if str(msg.get("side", "")) == _my_side():
				_notice("Time ran out, so a move was played for you. Next time the game is lost.")
			else:
				_notice(tr("%s ran out of time. A move was played for them.") % _them())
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
	var final_state := M.from_dict(msg.get("state", {}))
	var winner := str(msg.get("winner", ""))
	var outcome := "draw" if winner == "draw" else ("win" if winner == _my_side() else "loss")
	Store.record_seat_game(game_id, "online", me == 0, "", outcome)
	if board.busy:
		await board.changed  # Let the last stone land before the result pops up.
	if M.to_dict(board.state) != M.to_dict(final_state):
		board.set_state(final_state)
	if M.result(final_state) != M.ONGOING:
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
