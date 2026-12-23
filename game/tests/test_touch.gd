extends GdUnitTestSuite
## Fingers on a phone (found on the first phone test, 2026-12-23): a scroll may start on a
## card or a button and taps nothing, a flick glides and a touch stops it, a slide off a
## card taps nothing; and boards are kept as pictures so scrolling and play stay smooth.

const Settings := preload("res://shell/screens/settings_screen.gd")
const PachisiBoard := preload("res://games/pachisi/board/pachisi_board_view.gd")
const P := preload("res://games/pachisi/pachisi_rules.gd")

var app: Node
var _saved := {}


func after_test() -> void:
	Store.data = _saved
	Store.save_data()


func before_test() -> void:
	_saved = Store.data.duplicate(true)
	Store.data["recent"] = []  # A new player: the Start here card, with its Play button.
	Store.data["stats"]["played"] = 0
	for id: String in Store.data["games"]:
		Store.data["games"][id]["played"] = 0
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _button(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func _slide(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = to
	e.global_position = to
	get_viewport().push_input(e, true)


## A finger down at `from`, across by `by` in small steps, and up.
func _drag(from: Vector2, by: Vector2, steps := 8, lift := true) -> void:
	_button(from, true)
	for i in range(1, steps + 1):
		_slide(from + by * i / steps)
		await get_tree().process_frame
	if lift:
		_button(from + by, false)


func _scroller() -> TouchScroll:
	var top: Node = app._stack[-1] if not app._stack.is_empty() else app._tab_screens[app._current_tab]
	return top.find_children("*", "ScrollContainer", true, false)[0]


func _play() -> Button:
	return app._tab_screens[0].find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Play")[0]


## A spot on the picture of the Start here card.
func _on_card() -> Vector2:
	return _play().get_global_rect().position + Vector2(-100, -300)


func test_a_scroll_that_starts_on_a_card_moves_the_page_and_opens_nothing() -> void:
	var sc := _scroller()
	assert_float(sc.room()).is_greater(500.0)
	await _drag(_on_card(), Vector2(0, -400), 8, false)
	assert_bool(sc.dragging).is_true()
	assert_int(sc.scroll_vertical).is_equal(400 - int(TouchScroll.SLOP))  # It keeps up with the finger.
	_button(_on_card(), false)
	await _frames(2)
	assert_array(app._stack).is_empty()


func test_a_scroll_that_starts_on_a_button_lets_the_button_go() -> void:
	var play := _play()
	var pressed := [0]
	play.pressed.connect(func() -> void: pressed[0] += 1)
	await _drag(play.get_global_rect().get_center(), Vector2(0, -300))
	assert_int(_scroller().scroll_vertical).is_greater(200)
	assert_int(pressed[0]).is_equal(0)
	assert_bool(play.button_pressed).is_false()
	assert_array(app._stack).is_empty()


func test_a_tap_still_opens_even_when_the_finger_wobbles() -> void:
	await _drag(_on_card(), Vector2(6, 14), 2)
	assert_int(_scroller().scroll_vertical).is_equal(0)
	assert_int(app._stack.size()).is_equal(1)
	Store.data["recent"] = []  # Keeps the Start here card for the button.
	app.pop()
	await _frames(3)
	await _drag(_play().get_global_rect().get_center(), Vector2(4, -8), 2)
	assert_int(app._stack.size()).is_equal(1)


func test_a_flick_glides_on_and_a_touch_stops_it_without_tapping() -> void:
	var sc := _scroller()
	await _drag(_on_card(), Vector2(0, -400), 5)
	assert_float(sc.speed).is_greater(0.0)
	var at := sc.scroll_vertical
	await _frames(4)
	assert_int(sc.scroll_vertical).is_greater(at)
	_button(Vector2(500, 900), true)
	at = sc.scroll_vertical
	await _frames(3)
	_button(Vector2(500, 900), false)
	await _frames(2)
	assert_int(sc.scroll_vertical).is_equal(at)
	assert_array(app._stack).is_empty()


func test_the_page_stops_at_its_ends() -> void:
	var sc := _scroller()
	await _drag(_on_card(), Vector2(0, 500))
	await _frames(3)
	assert_int(sc.scroll_vertical).is_equal(0)
	sc.scroll_vertical = int(sc.room())
	await _drag(Vector2(500, 1200), Vector2(0, -500))
	await _frames(3)
	assert_int(sc.scroll_vertical).is_equal(int(sc.room()))
	assert_array(app._stack).is_empty()


func test_a_slide_sideways_or_off_the_control_taps_nothing() -> void:
	await _drag(_on_card(), Vector2(200, 0))
	assert_array(app._stack).is_empty()
	assert_int(_scroller().scroll_vertical).is_equal(0)
	var tab: Control = app._tab_buttons[3]
	await _drag(tab.get_global_rect().get_center(), Vector2(0, -400))
	assert_int(app._current_tab).is_equal(0)


func test_scrolling_over_a_switch_leaves_it_as_it_was() -> void:
	app.push(Settings.new())
	await _frames(3)
	var sw: UiSwitch = _scroller().find_children("*", "UiSwitch", true, false)[0]
	var was := sw.on
	var flips := [0]
	sw.toggled.connect(func(_on: bool) -> void: flips[0] += 1)
	await _drag(sw.get_global_rect().get_center(), Vector2(0, -150))
	assert_bool(sw.on).is_equal(was)
	assert_int(flips[0]).is_equal(0)


func test_a_page_under_a_card_stays_still() -> void:
	Modal.how_to_play(app)
	await _frames(3)
	await _drag(Vector2(500, 1500), Vector2(0, -500))
	assert_int(_scroller().scroll_vertical).is_equal(0)


func test_real_touch_events_scroll_too() -> void:
	var to_screen := get_viewport().get_final_transform()
	var from := _on_card()
	for i in 10:
		var e: InputEvent
		var at := to_screen * (from + Vector2(0, -40.0 * i))
		if i == 0 or i == 9:
			var t := InputEventScreenTouch.new()
			t.pressed = i == 0
			t.position = at
			e = t
		else:
			var d := InputEventScreenDrag.new()
			d.position = at
			e = d
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await get_tree().process_frame
	assert_int(_scroller().scroll_vertical).is_greater(200)
	assert_array(app._stack).is_empty()


# ---------- Smooth drawing ----------

func test_every_board_on_the_play_tab_is_a_picture() -> void:
	var stills: Array = app._tab_screens[0].find_children("*", "StillView", true, false)
	assert_int(stills.size()).is_greater_equal(16)
	await _frames(StillView.FRAMES + 3)
	for s: StillView in stills:
		assert_bool(s.is_processing()).is_false()  # Drawn once, then left alone.
		assert_int(s.board.process_mode).is_equal(Node.PROCESS_MODE_DISABLED)
		assert_vector(Vector2(s.view.size)).is_greater(Vector2(40, 40))


func test_a_board_in_play_keeps_its_background_until_it_changes() -> void:
	var host: Control = auto_free(Control.new())
	add_child(host)
	var board: PachisiBoard = PachisiBoard.new()
	host.add_child(board)
	board.set_state(P.new_game())
	board.layout(Vector2(1000, 1000))
	await _frames(8)
	var back: BoardBack = board.get_meta("back")
	assert_bool(back.ready_now and back.visible).is_true()
	var key := back.key
	board.queue_redraw()  # A hint pulsing: the same picture serves.
	await _frames(2)
	assert_int(back.key).is_equal(key)
	board.bottom_colour = 2  # Turned round: a new one is made.
	board.queue_redraw()
	await _frames(1)
	assert_bool(back.key != key).is_true()
	await _frames(8)
	assert_bool(back.ready_now and back.visible).is_true()


func test_every_board_lists_values_that_exist() -> void:
	for path: String in ["aadupuli/board/board_view", "checkers/board/checkers_board_view", "dayakattam/board/dayakattam_board_view", "dots/board/dots_board_view", "fanorona/board/fanorona_board_view", "fourinrow/board/four_board_view", "hnefatafl/board/hnefatafl_board_view", "ludo/board/ludo_board_view", "morris/board/morris_board_view", "pachisi/board/pachisi_board_view", "reversi/board/reversi_board_view", "snakes/board/snakes_board_view", "sowing/board/sowing_board_view"]:
		var b: Node2D = auto_free(load("res://games/%s.gd" % path).new())
		var has := b.get_property_list().map(func(p: Dictionary) -> String: return p["name"])
		for v: String in b.BACK:
			assert_bool(has.has(v)).override_failure_message("%s: %s" % [path, v]).is_true()
