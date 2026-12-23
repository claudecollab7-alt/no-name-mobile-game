class_name BoardBack
extends Sprite2D
## The part of a board that never moves (meadow, wood, cloth, squares), kept as a picture
## behind the pieces. Boards redraw on every frame while hints pulse or a piece moves, and
## drawing the hundreds of shapes beneath each time was too slow on phones.
##
## A board draws that part in _draw_back(), lists the values it depends on in BACK and
## BACK_STATE, and starts _draw() with:
##     if back_only or not BoardBack.ready_for(self): _draw_back()
##     if back_only: return
## A second copy of the board, with back_only set, draws the picture off screen. Until it
## is ready, and whenever one of those values changes, the board draws the part itself.

const EDGE := 48.0  ## Room around the board for shadows.
const FRAMES := 2

var view: SubViewport
var painter: Node2D
var key := 0
var ready_now := false
var _left := 0


static func ready_for(board: Node2D) -> bool:
	if board.has_meta("still") or not board.is_inside_tree():
		return false  # A StillView keeps the whole board as a picture already.
	var area: Vector2 = board.get("_area")
	if area.x < 1.0 or area.y < 1.0:
		return false
	if not board.has_meta("back"):  # Children can't be added while drawing.
		_attach.call_deferred(board.get_instance_id())
		return false
	var back: BoardBack = board.get_meta("back")
	var now := key_of(board)
	if back.key != now:
		back.key = now
		back._start.call_deferred(board, area)
		return false
	return back.ready_now


static func _attach(id: int) -> void:
	var board := instance_from_id(id) as Node2D
	if board == null or board.is_queued_for_deletion() or board.has_meta("back"):
		return
	var back := BoardBack.new()
	back.show_behind_parent = true
	back.centered = false
	back.visible = false
	board.set_meta("back", back)
	board.add_child(back)
	board.queue_redraw()


static func key_of(board: Node2D) -> int:
	var on: Array = [board.get_viewport().get_final_transform().get_scale()]
	for v: String in board.BACK:
		on.append(board.get(v))
	if board.get("state") != null:
		for v: String in board.BACK_STATE:
			on.append(board.state.get(v))
	return hash(on)


func _init() -> void:
	set_process(false)
	var m := CanvasItemMaterial.new()  # What is drawn over nothing comes out premultiplied.
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = m


func _start(board: Node2D, area: Vector2) -> void:
	if not is_inside_tree():
		key = 0  # Tried again on the next draw.
		return
	ready_now = false
	visible = false
	if view == null:
		view = SubViewport.new()
		view.transparent_bg = true
		view.disable_3d = true
		view.gui_disable_input = true
		view.size_2d_override_stretch = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		painter = board.get_script().new()
		painter.back_only = true
		painter.process_mode = Node.PROCESS_MODE_DISABLED
		painter.position = Vector2(EDGE, EDGE)
		view.add_child(painter)
		add_child(view)
		texture = view.get_texture()
	painter.state = board.state
	for v: String in board.BACK:
		painter.set(v, board.get(v))
	var units := Vector2i((area + Vector2(EDGE, EDGE) * 2.0).ceil())
	var sharp := clampf(get_viewport().get_final_transform().get_scale().x, 0.25, 2.0)
	view.size = Vector2i((Vector2(units) * sharp).ceil())
	view.size_2d_override = units
	scale = Vector2(units) / Vector2(view.size)
	position = -Vector2(EDGE, EDGE)
	painter.queue_redraw()
	_left = FRAMES
	set_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and ready_now:  # Android may have dropped it.
		_left = FRAMES
		set_process(true)


func _process(_delta: float) -> void:
	if _left > 0:
		_left -= 1
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	set_process(false)
	ready_now = true
	visible = true
	get_parent().queue_redraw()
