class_name TouchScroll
extends ScrollContainer
## A vertical scroll made for fingers. A drag may start anywhere, on a card or a button
## too: past SLOP it becomes a scroll, and whatever was under the finger is let go without
## being tapped. The page follows the finger, glides on after a flick, and a touch stops
## the glide (that touch taps nothing). The mouse wheel works as usual.

const SLOP := 22.0  ## About 8 dp on a phone: less than this is still a tap.
const SAMPLE := 0.1  ## Seconds of movement that set the speed of a flick.
const DRAG := 2.6  ## How quickly a glide slows.
const MAX_SPEED := 9000.0
const MIN_SPEED := 30.0
const STALE := 0.06  ## A finger that rested this long before lifting doesn't flick.

var dragging := false
var speed := 0.0  ## Of the glide, in units a second; above 0 moves down the page.

var _held := false
var _swallowed := false  ## This touch stopped a glide, so nothing beneath has seen it.
var _sideways := false
var _letting_go := false
var _start := Vector2.ZERO
var _last_y := 0.0
var _at := 0.0  ## The scroll position with its fraction.
var _trail: Array = []  ## [seconds, y] for the last moments of the drag.


func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	mouse_filter = Control.MOUSE_FILTER_PASS
	if DisplayServer.is_touchscreen_available():  # No bar taking room beside the cards.
		vertical_scroll_mode = SCROLL_MODE_SHOW_NEVER
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_stop()


func _stop() -> void:
	_held = false
	dragging = false
	_swallowed = false
	speed = 0.0
	set_process(false)


func room() -> float:
	return maxf(0.0, get_v_scroll_bar().max_value - get_v_scroll_bar().page)


## Only the wheel reaches the built-in container; its own touch drag would fight this one.
func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if (mb != null and mb.button_index == MOUSE_BUTTON_LEFT) or event is InputEventScreenDrag \
			or event is InputEventScreenTouch or event is InputEventMouseMotion:
		accept_event()


## Ahead of the page's own controls, so a scroll can take the finger from them.
func _input(event: InputEvent) -> void:
	if _letting_go or not is_visible_in_tree():
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_press(mb)
		elif _held:
			_release()
		return
	if mb != null and mb.pressed:  # The wheel ends a glide.
		speed = 0.0
		return
	if not _held:
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		_move(mm.position)
	if dragging and (mm != null or event is InputEventScreenDrag):
		get_viewport().set_input_as_handled()


func _press(mb: InputEventMouseButton) -> void:
	if not get_global_rect().has_point(mb.position) or not get_tree().get_nodes_in_group("modal").is_empty():
		return
	var bar := get_v_scroll_bar()
	if bar.visible and bar.get_global_rect().has_point(mb.position) and not DisplayServer.is_touchscreen_available():
		return
	_held = true
	dragging = false
	_sideways = false
	_start = mb.position
	_last_y = mb.position.y
	_trail = [[_now(), mb.position.y]]
	_swallowed = absf(speed) > MIN_SPEED
	speed = 0.0
	set_process(false)
	if _swallowed:
		get_viewport().set_input_as_handled()


func _move(to: Vector2) -> void:
	if not dragging:
		var by := to - _start
		if _sideways or room() <= 0.0:
			return
		if absf(by.x) > SLOP and absf(by.x) > absf(by.y):
			_sideways = true  # A swipe across, such as along a slider.
			return
		if absf(by.y) <= SLOP:
			return
		dragging = true
		_at = scroll_vertical
		_last_y = _start.y + signf(by.y) * SLOP  # Starts from here, without a jump.
		if not _swallowed:
			_let_go()
	_at = clampf(_at - (to.y - _last_y), 0.0, room())
	_last_y = to.y
	scroll_vertical = roundi(_at)
	_trail.append([_now(), to.y])
	while _trail.size() > 2 and _now() - float(_trail[0][0]) > SAMPLE:
		_trail.pop_front()


func _release() -> void:
	var handled := dragging or _swallowed
	if dragging:
		var first: Array = _trail[0]
		var last: Array = _trail[-1]
		var took := float(last[0]) - float(first[0])
		if took > 0.001 and _now() - float(last[0]) < STALE:
			speed = clampf((float(first[1]) - float(last[1])) / took, -MAX_SPEED, MAX_SPEED)
		if absf(speed) > MIN_SPEED:
			set_process(true)
		else:
			speed = 0.0
	_held = false
	dragging = false
	_swallowed = false
	if handled:
		get_viewport().set_input_as_handled()


## Tells the control under the finger that the finger left it and lifted elsewhere, so it
## springs back without being tapped.
func _let_go() -> void:
	_letting_go = true
	var away := Vector2(-100000, -100000)
	var mm := InputEventMouseMotion.new()
	mm.position = away
	mm.global_position = away
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(mm, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = away
	up.global_position = away
	get_viewport().push_input(up, true)
	_letting_go = false


func _process(delta: float) -> void:
	_at = clampf(_at + speed * delta, 0.0, room())
	scroll_vertical = roundi(_at)
	speed *= exp(-DRAG * delta)
	if absf(speed) < MIN_SPEED or _at <= 0.0 or _at >= room():
		speed = 0.0
		set_process(false)


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0
