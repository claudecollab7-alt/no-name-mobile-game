extends AppScreen
## A game of Snakes and Ladders or Paramapadham in progress (DISCUSSION.md section 35): the
## board with a pad for each player, a one-line hint saying what each roll did ("Kindness!
## Green climbed to 27."), and buttons to restart or see the roll history. Seats as in Ludo
## (You, Player, Computer, Empty): You with only computers is a game against the computer,
## any Player seat makes it pass and play. The roll decides every move, so a person only
## taps the die and a computer rolls by itself after a short pause. The first player is
## drawn at random; once only computers are left in the race, their places are played out
## at once.
##
## Online (`create_online`, D83, D91) the server rolls every die: a tap on the die asks it
## to roll, and every roll comes back as "rolled", shown in the order they happened (the
## board plays the same move from the number, then is checked against the server's
## position). Other people's seats show their names; a computer plays for anyone who leaves.

const S := preload("res://games/snakes/snakes_rules.gd")
const Board := preload("res://games/snakes/board/snakes_board_view.gd")
const LudoPlay := preload("res://shell/screens/ludo_play_screen.gd")
const LudoBoard := preload("res://games/ludo/board/ludo_board_view.gd")
const ResultScreen := preload("res://shell/screens/snakes_result_screen.gd")

const END_PAUSE := 0.8  ## Seconds to look at the final board before the result card.
const COMPUTER_PAUSE := 0.45  ## Before a computer rolls, so turns can be followed.

var seats: Array = ["you", "empty", "computer", "empty"]
var board_id := S.CLASSIC

var board: Board
var dice := RandomNumberGenerator.new()  ## Every roll; tests may seed it.
var _hint: Label
var _finished := false
var _waiting := false  ## A computer's roll is on its way.
var _game_id := 0  ## Bumps on restart so a roll on its way is dropped.
var _note := ""  ## Said before the next hint: what the last roll did.

var online := false
var people: Array = []  ## Online: each colour's seat from the server ({kind, name, ...}).
var start_state := {}  ## Online: the position the server started with.
var _queue: Array = []  ## Online: server events waiting for the board to finish the last one.
var _expect: S.State = null  ## Online: the server's position after the roll being shown.
var _pumping := false
var _asked := false  ## Online: a roll was asked for and hasn't come back yet.
var _deadline := 0  ## Online: when your turn runs out (ticks msec), or 0.
var _notice := ""
var _notice_until := 0


static func create(p_seats: Array, p_board := S.CLASSIC) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/snakes_play_screen.gd").new()
	s.seats = p_seats.duplicate()
	s.board_id = p_board
	return s


## An online game, from the server's "start" message.
static func create_online(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/snakes_play_screen.gd").new()
	s.online = true
	s.people = (msg.get("seats", []) as Array).duplicate(true)
	s.seats = LudoPlay.seats_online(s.people, int(msg.get("you", 0)))
	s.board_id = S.PARAMAPADHAM if str(msg.get("board", "")) == S.PARAMAPADHAM else S.CLASSIC
	s.start_state = msg.get("state", {})
	var ms := int(msg.get("turn_ms", 0))
	s._deadline = Time.get_ticks_msec() + ms if ms > 0 else 0
	return s


func mode() -> String:
	return "online" if online else LudoPlay.mode_of(seats)


## What each colour is called on its pad: online, the other people's names.
func names() -> Array:
	var out := LudoPlay.names_of(seats)
	if online:
		for c in S.COLOURS:
			if seats[c] == "player":
				out[c] = str((people[c] as Dictionary).get("name", "Player"))
	return out


func me() -> int:
	return seats.find("you")


## The records' game id: "snakes" (classic) or "paramapadham".
func game() -> String:
	return "paramapadham" if board_id == S.PARAMAPADHAM else "snakes"


func _ready() -> void:
	dice.randomize()
	var col := page(false, 64, 40)
	var help := Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, game()))
	if online:
		var bar := Ui.hbox(24)
		bar.add_child(Ui.icon_button("arrow-left", _confirm_leave))
		var t := Ui.heading(Games.title(game()), 48)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		bar.add_child(t)
		bar.add_child(help)
		col.add_child(bar)
	else:
		col.add_child(top_bar(Games.title(game()), help))
	var line := Ui.label({"pass": "Pass and play", "online": "Online"}.get(mode(), "Against the computer"), 24, Ui.MUTED, "bold")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(line)

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 900
	col.add_child(area)
	board = Board.new()
	board.reduce_motion = Store.setting("reduce_motion")
	board.names = names()
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.changed.connect(_on_changed)
	board.played.connect(_on_played)
	board.rolled.connect(_on_rolled)
	board.roll_tapped.connect(func() -> void:
		if online:
			_ask_roll()
		else:
			board.roll_die(roll()))

	_hint = Ui.label("", 30, Ui.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.y = 80
	col.add_child(_hint)
	var row := Ui.hbox(18)
	if online:
		row.add_child(Ui.button("Chat", _open_chat))
	else:
		row.add_child(Ui.button("Restart", _new_game))
	row.add_child(Ui.button("Rolls", _show_rolls))
	col.add_child(row)
	if online:
		Online.message.connect(_on_online)
		OnlineLink.attach(self)
		board.set_state(S.from_dict(start_state))
	else:
		_new_game()


## One roll of a fair die.
func roll() -> int:
	return dice.randi_range(1, 6)


func _new_game() -> void:
	_game_id += 1
	_finished = false
	_waiting = false
	_note = ""
	var playing := []
	var players := []
	for c in S.COLOURS:
		playing.append(seats[c] != "empty")
		if seats[c] != "empty":
			players.append(c)
	board.new_game(board_id, playing, players[dice.randi_range(0, players.size() - 1)])


func _is_person(colour: int) -> bool:
	return seats[colour] == "you" or seats[colour] == "player"


## A colour's name for the hints: "You", "Green" or "Green (Computer)".
func _who(colour: int) -> String:
	if seats[colour] == "you":
		return tr("You")
	if online and seats[colour] == "player":
		return str((people[colour] as Dictionary).get("name", "Player"))
	var colour_name := tr(S.COLOUR_NAMES[colour])
	return colour_name if seats[colour] == "player" else tr("%s (Computer)") % colour_name


func _on_played(kind: String) -> void:
	match kind:
		"roll": Sfx.play("select")
		"step": Sfx.play("move")
		"ladder": Sfx.play("place")
		"snake": Sfx.play("capture")
		"finish": Sfx.play("solved")
		"nope", "wait", "three": Sfx.play("nope")


## Says what the roll just played did.
func _on_rolled(r: Dictionary) -> void:
	var s := board.state
	var last: Array = s.rolls[s.rolls.size() - 1] if not s.rolls.is_empty() else [0, 0]
	var who := _who(int(last[0]))
	var to := int(r.get("to", 0))
	match str(r.get("result", "")):
		"wait":
			_note = tr("%s rolled a %d: a 1 is needed to begin.") % [who, int(last[1])]
		"three":
			_note = tr("Three 6s in a row: %s loses the turn.") % who
		"move":
			var virtue := S.jump_name(board_id, int(r["reached"]))
			if bool(r["finished"]):
				_note = tr("%s reached Vaikuntha!") % who if board_id == S.PARAMAPADHAM else tr("%s reached %d!") % [who, to]
			elif r["jump"] == "ladder":
				_note = (tr("%s! ") % tr(virtue) if virtue != "" else "") + tr("%s climbed to %d.") % [who, to]
			elif r["jump"] == "snake":
				_note = (tr("%s! ") % tr(virtue) if virtue != "" else "") + tr("%s slid down to %d.") % [who, to]
			elif bool(r["bounced"]):
				_note = tr("Too far: %s bounced back to %d.") % [who, to]
			else:
				_note = ""
		_:
			_note = ""


func _on_changed() -> void:
	var s := board.state
	if s == null:
		return
	if online:
		_on_changed_online(s)
		return
	if S.is_over(s):
		_finish()
		return
	var person := _is_person(s.turn)
	board.interactive = person and not _finished
	_hint.text = _hint_for(s)
	if board.busy or _finished:
		return
	if _only_computers_left():
		_play_out()
	elif not person:
		_computer_step()


func _hint_for(s: S.State) -> String:
	var lead := _note + " " if _note != "" else ""
	if s.rolls.is_empty():
		if seats[s.turn] == "you":
			lead = tr("Drawn at random: you go first. ")
		else:
			lead = tr("Drawn at random: %s goes first. ") % _who(s.turn)
	if not _is_person(s.turn):
		return lead + tr("%s is rolling…") % _who(s.turn)
	var many := seats.filter(func(k: String) -> bool: return k == "you" or k == "player").size() > 1
	var tap := tr("%s: tap the die to roll.") % _who(s.turn) if many else tr("Tap the die to roll.")
	if s.pos[s.turn] == 0 and board_id == S.PARAMAPADHAM:
		tap += " " + tr("A 1 brings you onto the board.")
	return lead + tap


## The race is down to computers: every person has finished.
func _only_computers_left() -> bool:
	var s := board.state
	for c in S.players(s):
		if _is_person(c) and not s.places.has(c):
			return false
	return true


func _computer_step() -> void:
	if _waiting:
		return
	_waiting = true
	var id := _game_id
	await get_tree().create_timer(COMPUTER_PAUSE).timeout
	if id != _game_id:
		return  # Restarted meanwhile.
	_waiting = false
	if not is_inside_tree() or _finished or board.busy:
		return
	var s := board.state
	if _is_person(s.turn) or S.is_over(s):
		_on_changed()
		return
	board.roll_die(roll())


## Plays the rest of the race between the computers at once and shows the end.
func _play_out() -> void:
	var s := board.state.copy()
	var guard := 0
	while not S.is_over(s) and guard < 20000:
		guard += 1
		S.roll(s, roll())
	board.set_state(s)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	board.interactive = false
	var s := board.state
	_hint.text = tr("%s win!") % tr("You") if S.winner(s) == me() and me() >= 0 else tr("%s wins!") % _who(S.winner(s))
	Store.record_race_game(game(), mode(), "", s.places.find(me()) if me() >= 0 else -1)
	var id := _game_id
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree() or id != _game_id:
		return
	app.push(ResultScreen.create(s, seats))


## The roll history: how many times each player rolled each number.
func _show_rolls() -> void:
	var s := board.state
	var counts := S.roll_counts(s)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	grid.add_child(Ui.label("", 26))
	for v in range(1, 7):
		grid.add_child(_cell(str(v), Ui.MUTED, "bold"))
	grid.add_child(_cell("All", Ui.MUTED, "bold"))
	for c in S.players(s):
		var who := Ui.hbox(10)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(36, 36)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(LudoBoard.TONES[c][0], LudoBoard.TONES[c][1], 18, 3, 0))
		who.add_child(disc)
		var n := Ui.label(tr("You") if seats[c] == "you" else tr(S.COLOUR_NAMES[c]), 28, Ui.INK, "bold")
		n.custom_minimum_size.x = 170
		n.clip_text = true
		who.add_child(n)
		grid.add_child(who)
		var total := 0
		for v in 6:
			total += int(counts[c][v])
			grid.add_child(_cell(str(counts[c][v]), Ui.ACCENT if v == 5 else Ui.INK, "bold" if v == 5 else "body"))
		grid.add_child(_cell(str(total), Ui.MUTED))
	var rows: Array = [Modal.text("Every roll is random. Here is how the die has fallen for each player this game."), grid]
	if s.rolls.is_empty():
		rows = [Modal.text("No rolls yet. Every roll is random, and each one is counted here as the game goes.")]
	Modal.show(app, "Roll history", rows, [["Close", func() -> void: pass, true]])


func _cell(text: String, color: Color, kind := "body") -> Label:
	var l := Ui.label(text, 30, color, kind)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 52
	return l


# ---------- Online ----------

func _on_changed_online(s: S.State) -> void:
	if not board.busy and _expect != null:
		var want := _expect
		_expect = null
		if not _same(s, want):
			board.set_state(want)  # Comes back here with the server's position.
			return
	board.interactive = not _finished and not S.is_over(s) and s.turn == me() and _queue.is_empty() and not _asked
	_hint.text = _online_hint(s)
	if not board.busy:
		_pump()


static func _same(a: S.State, b: S.State) -> bool:
	return a.pos == b.pos and a.turn == b.turn and a.phase == b.phase and a.places == b.places and a.rolls.size() == b.rolls.size()


func _online_hint(s: S.State) -> String:
	if Time.get_ticks_msec() < _notice_until:
		return _notice
	if S.is_over(s):
		return _hint.text
	var lead := _note + " " if _note != "" else ""
	if s.rolls.is_empty():
		lead = tr("Drawn at random: you go first. ") if s.turn == me() else tr("Drawn at random: %s goes first. ") % _who(s.turn)
	if s.turn == me():
		var left := ""
		if _deadline > 0:
			var secs := ceili((_deadline - Time.get_ticks_msec()) / 1000.0)
			if secs <= 15:
				left = " " + tr("%d s left.") % maxi(secs, 0)
		var tap := tr("Your turn: tap the die to roll.")
		if s.pos[s.turn] == 0 and board_id == S.PARAMAPADHAM:
			tap += " " + tr("A 1 brings you onto the board.")
		return lead + tap + left
	if seats[s.turn] == "computer":
		return lead + tr("%s is rolling…") % _who(s.turn)
	return lead + tr("Waiting for %s to roll…") % _who(s.turn)


func _process(_delta: float) -> void:
	if not online or _finished or board == null or board.state == null:
		return
	var text := _online_hint(board.state)  # The clock, and notices running out.
	if text != _hint.text:
		_hint.text = text


func _ask_roll() -> void:
	if _asked:
		return
	_asked = true
	board.interactive = false
	Online.send({"t": "roll"})


func _on_online(msg: Dictionary) -> void:
	if not is_inside_tree() or _finished:
		return
	var t := str(msg.get("t", ""))
	match t:
		"rolled", "sync", "start", "end":
			if t != "end":
				var ms := int(msg.get("turn_ms", 0))
				_deadline = Time.get_ticks_msec() + ms if ms > 0 else 0
			_queue.append(msg)
			_pump()
		"timeout":
			var c := int(msg.get("colour", -1))
			if c == me():
				var next := "Next time the game is lost." if S.players(board.state).size() == 2 else "Next time a computer takes over."
				_show_notice(tr("Time ran out, so the die was rolled for you. %s") % tr(next))
			else:
				_show_notice(tr("%s ran out of time. The die was rolled for them.") % _who(c))
		"chat":
			if not bool(Store.data["online"]["muted"]):
				_bubble(int(msg.get("colour", -1)), int(msg.get("id", -1)))
		"opponent_away":
			_show_notice(tr("%s lost connection. Waiting up to a minute for them…") % _who(int(msg.get("colour", -1))), 60.0)
		"opponent_back":
			_show_notice(tr("%s is back.") % _who(int(msg.get("colour", -1))))
		"opponent_left":
			_show_notice(tr("%s has left.") % _who(int(msg.get("colour", -1))))
		"taken_over":
			var c := int(msg.get("colour", -1))
			if c < 0 or c >= S.COLOURS:
				return
			var who := _who(c)
			seats[c] = "computer"
			people[c] = {"kind": "computer", "took_over": true}
			board.names = names()
			board.queue_redraw()
			var why: String = {"timeout": "%s ran out of time twice. A computer plays %s now.", "away": "%s didn't come back. A computer plays %s now."} \
				.get(str(msg.get("reason", "")), "%s left. A computer plays %s now.")
			_show_notice(tr(why) % [who, tr(S.COLOUR_NAMES[c])])
		"out":
			_finished = true
			board.interactive = false
			Store.record_result(game(), "online", "", "loss")
			var away := str(msg.get("reason", "")) == "away"
			var why := "You were away for more than a minute, so a computer took over your seat. This game counts as a loss." if away else "Time ran out twice, so a computer took over your seat. This game counts as a loss."
			Modal.show(app, "You were away" if away else "Out of time", [Modal.text(why)],
				[["OK", func() -> void: app.pop(), true]])


func _show_notice(text: String, seconds := 3.5) -> void:
	_notice = text
	_notice_until = Time.get_ticks_msec() + int(seconds * 1000)
	_hint.text = text


## Shows the server's rolls one at a time, each once the board has finished the last.
## If they pile up (a slow phone, a tab in the background), the animations are skipped.
func _pump() -> void:
	if _pumping:
		return
	_pumping = true
	while not _queue.is_empty() and not board.busy and not _finished:
		_apply(_queue.pop_front())
	_pumping = false
	if _queue.size() > 3 and board.busy:
		board.skip()


func _apply(msg: Dictionary) -> void:
	board.interactive = false
	var server := S.from_dict(msg.get("state", {}))
	var s := board.state
	match str(msg.get("t", "")):
		"rolled":
			_asked = false
			if s.phase == S.ROLL and s.turn == int(msg.get("colour", -1)) and s.rolls.size() == server.rolls.size() - 1:
				_expect = server
				board.roll_die(int(msg.get("value", 1)))  # The same move, played from the number.
			else:
				board.set_state(server)
		"sync", "start":  # "start" again: back after a lost connection.
			_asked = false
			board.set_state(server)
		"end":
			_finish_online(msg)


func _finish_online(msg: Dictionary) -> void:
	_finished = true
	board.interactive = false
	var final_state := S.from_dict(msg.get("state", {}))
	var place := final_state.places.find(me())
	Store.record_race_game(game(), "online", "", place)
	if not _same(board.state, final_state):
		board.set_state(final_state)
	var winner := S.winner(final_state)
	_hint.text = tr("%s win!") % tr("You") if winner == me() else tr("%s wins!") % _who(winner)
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree():
		return
	app.push(ResultScreen.create_online(final_state, seats, names(), str(msg.get("reason", ""))))


func _confirm_leave() -> void:
	if _finished:
		app.pop()
		return
	var two := S.players(board.state).size() == 2
	var text := "Leaving counts as a loss, and the other player wins." if two else "Leaving counts as a loss. A computer plays on for you, so the others can finish."
	Modal.show(app, "Leave this game?", [Modal.text(text)], [
		["Stay", func() -> void: pass, true],
		["Leave", func() -> void:
			Online.send({"t": "leave"})
			_finished = true
			Store.record_result(game(), "online", "", "loss")
			app.pop()],
	])


func _open_chat() -> void:
	OnlineChat.open_picker(app, tr("the others"), func(id: int) -> void:
		Online.send({"t": "chat", "id": id})
		_bubble(me(), id))


## A speech bubble by a player's pad for a few seconds.
func _bubble(colour: int, id: int) -> void:
	if colour < 0 or colour >= S.COLOURS or id < 0 or id >= OnlineChat.ITEMS.size():
		return
	var b := PanelContainer.new()
	b.add_theme_stylebox_override("panel", Ui.box(Ui.WHITE, LudoBoard.TONES[colour][0], 30, 4, 16))
	if OnlineChat.is_emote(id):
		b.add_child(Ui.icon(OnlineChat.value(id), 64, Ui.ACCENT))
	else:
		b.add_child(Ui.label(OnlineChat.value(id), 30, Ui.INK, "bold"))
	b.z_index = 60
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)
	await get_tree().process_frame
	if not is_instance_valid(b) or board == null:
		return
	var pad := board.get_global_transform() * board.pad_pos(colour)
	var above := pad.y > (board.get_global_transform() * board.frame.get_center()).y
	var x := clampf(pad.x - b.size.x * 0.5, 20.0, size.x - b.size.x - 20.0)
	b.global_position = Vector2(x, pad.y - b.size.y - board.unit() if above else pad.y + board.unit())
	if colour != me():
		Sfx.tap()
	var tw := b.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(b, "modulate:a", 0.0, 0.4)
	tw.tween_callback(b.queue_free)


func _exit_tree() -> void:
	if online and not _finished:
		Online.send({"t": "leave"})
