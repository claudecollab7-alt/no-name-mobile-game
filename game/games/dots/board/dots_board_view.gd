extends Node2D
## The Dots and Boxes board (DISCUSSION.md section 39): a sheet of squared paper on a
## wooden board lying in the meadow, with a brass pin at every dot. Lines are drawn in
## ink, red for player 0 (who moves first) and blue for player 1, like two pens on paper.
## A closed box is washed in its owner's ink and stamped: a round stamp for red, a
## diamond for blue, so the two differ by shape as well as colour.
##
## Playing a move (D111): tap anywhere near the gap between two dots and the line is
## drawn; the nearest undrawn line wins, so a tap inside a box draws its nearest open
## side. Tapping right on a drawn line does nothing (a soft "nope"). With a mouse, the
## line under the pointer shows faintly first. A line draws itself from one dot to the
## other, then any box it closed fills in and gets its stamp. Tapping while a move plays
## out skips to its end.

signal played(kind: String)  ## "line", "box", "nope", "end"
signal changed  ## The position on screen has settled (after a move, or a new position).
signal before_move(state_before)  ## A human move is about to be played; used for undo.
signal human_moved(move: int)  ## A line the player drew by tapping (sent to the server online).

const D := preload("res://games/dots/dots_rules.gd")

const GRASS := Color("#6E9A4C")
const FLOWER := Color("#FFF8E8")
const FLOWER_EYE := Color("#F6C66B")
const WOOD := Color("#A8743F")  ## The frame.
const WOOD_EDGE := Color("#7A4E24")
const WOOD_SHINE := Color("#C99560")
const GRAIN := Color("#93622F")
const PAPER := Color("#FBF7EC")
const PAPER_EDGE := Color("#E4DCC6")
const SQUARES := Color("#BFD3E0")  ## The paper's printed squares.
const BRASS := Color("#C99A3E")
const BRASS_DARK := Color("#8A6526")
const BRASS_SHINE := Color("#F4DC9A")
const SHADOW := Color(0.2, 0.12, 0.05, 0.28)
const PENCIL := Color("#7D8790")  ## A line under the pointer, before it is drawn.
const FOCUS := Color("#E26F2A")
const LAST := Color("#F6C66B")
const NOPE := Color("#D2553F")

## Each player's ink: [line, wash for their boxes, stamp].
const INKS := [
	[Color("#C8463A"), Color(0.86, 0.36, 0.30, 0.2), Color("#B23A2F")],
	[Color("#2D5F9A"), Color(0.24, 0.45, 0.72, 0.2), Color("#244F84")],
]

const MARGIN := 0.62  ## Frame and paper border around the outer dots, in cells.
const LINE_W := 0.085  ## Ink width, in cells.
const PIN_R := 0.085  ## Brass pin radius, in cells.
const REACH := 0.58  ## How far from a line (in cells) a tap still draws it.
const ON_LINE := 0.16  ## A tap this close to a drawn line is on it.
const DRAW_LEN := 0.2  ## Seconds for a line to draw itself.
const FILL_LEN := 0.3  ## Seconds for a closed box to fill and its stamp to land.
const NOPE_LEN := 0.35  ## Seconds a tapped drawn line flashes.

const BACK := ["cell", "frame", "_area", "compact"]  ## What _draw_back depends on.
const BACK_STATE := ["size"]  ## The same, in the state.

var back_only := false  ## The copy that draws only the background, for BoardBack.
var state: D.State
var interactive := true  ## False for the result screen and while the computer thinks.
var show_hints := true
var reduce_motion := false
var only_moves := PackedInt32Array()  ## When set, only these lines may be drawn (lessons).
var focus_lines := PackedInt32Array()  ## Lines glowing orange (lessons, puzzles).
var focus_boxes := PackedInt32Array()  ## Boxes ringed in orange (lessons, puzzles).
var busy := false  ## A move is playing out.
var compact := false  ## Small previews: just the board, no meadow.
var cell := 100.0  ## The gap between two dots in pixels; everything is sized from it.
var frame := Rect2()  ## The board, frame included.
var hover := -1  ## The line under the mouse pointer, shown faintly, or -1.

var _area := Vector2.ZERO
var _time := 0.0
var _anim_line := -1
var _anim_mover := 0
var _anim_closed := PackedInt32Array()
var _anim_t := 0.0
var _anim_draw := 0.0  ## When the line is fully drawn.
var _anim_len := 0.0
var _box_sent := false
var _nope_line := -1
var _nope_t := -1.0


func new_game(size := D.DEFAULT_SIZE) -> void:
	set_state(D.new_game(size))


## Shows any position without animation (new game, restored game, result screen).
func set_state(s: D.State) -> void:
	state = s
	busy = false
	hover = -1
	_anim_line = -1
	_anim_closed = PackedInt32Array()
	_nope_t = -1.0
	if _area != Vector2.ZERO:
		layout(_area)
	queue_redraw()
	changed.emit()


## Draws a line chosen elsewhere (the computer, the other player online), animated.
func play_move(line: int) -> void:
	if busy:
		skip()
	if D.is_legal(state, line):
		_play(line)


## Jumps to the end of the move playing out.
func skip() -> void:
	if busy:
		_finish()


func layout(area: Vector2) -> void:
	_area = area
	var n := float(state.size if state != null else D.DEFAULT_SIZE)
	var side := n + MARGIN * 2.0
	if compact:
		cell = minf(area.x, area.y) / (side + 0.1)
	else:
		cell = minf(area.x, area.y) / (side + 0.5)
	var px := side * cell
	frame = Rect2((area - Vector2(px, px)) / 2.0, Vector2(px, px))
	queue_redraw()


# ---------- Geometry ----------

## Centre of a dot, (column, row) with row 0 at the top.
func dot_pos(d: Vector2i) -> Vector2:
	return frame.position + Vector2(MARGIN + d.x, MARGIN + d.y) * cell


func line_ends(line: int) -> Array[Vector2]:
	var ends := D.line_dots(state.size, line)
	return [dot_pos(ends[0]), dot_pos(ends[1])]


func line_mid(line: int) -> Vector2:
	var e := line_ends(line)
	return (e[0] + e[1]) / 2.0


func box_rect(box: int) -> Rect2:
	var c := box % state.size
	var r := box / state.size
	return Rect2(dot_pos(Vector2i(c, r)), Vector2(cell, cell))


## The line a tap at `pos` means: -1 for none, or the line. A tap right on a drawn line
## means that line (so it can say no); otherwise the nearest undrawn line in reach.
func line_at(pos: Vector2) -> int:
	var nearest := -1
	var nearest_d := INF
	var open := -1
	var open_d := INF
	for l in state.lines.size():
		var e := line_ends(l)
		var d := Geometry2D.get_closest_point_to_segment(pos, e[0], e[1]).distance_to(pos)
		if d < nearest_d:
			nearest_d = d
			nearest = l
		if state.lines[l] < 0 and d < open_d:
			open_d = d
			open = l
	if nearest >= 0 and state.lines[nearest] >= 0 and nearest_d <= cell * ON_LINE:
		return nearest
	return open if open_d <= cell * REACH else -1


# ---------- Choosing a move ----------

func _unhandled_input(event: InputEvent) -> void:
	if state == null:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		var at := (make_input_local(event) as InputEventMouseMotion).position
		var h := -1
		if interactive and not busy and not D.is_over(state) and frame.has_point(at):
			h = line_at(at)
			if h >= 0 and (state.lines[h] >= 0 or not allowed().has(h)):
				h = -1
		if h != hover:
			hover = h
			queue_redraw()
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var local := (make_input_local(event) as InputEventMouseButton).position
	if not frame.has_point(local):
		return
	get_viewport().set_input_as_handled()
	if busy:
		skip()
		return
	if interactive:
		_tap(line_at(local))


## The lines the player may draw now (all undrawn ones, or a lesson's).
func allowed() -> PackedInt32Array:
	var all := D.legal_moves(state)
	if only_moves.is_empty():
		return all
	var out := PackedInt32Array()
	for l in all:
		if only_moves.has(l):
			out.append(l)
	return out


## A tap meaning `line` (-1 for none).
func _tap(line: int) -> void:
	hover = -1
	if line < 0 or D.is_over(state):
		return
	if not allowed().has(line):
		_nope_line = line
		_nope_t = 0.0
		played.emit("nope")
		queue_redraw()
		return
	before_move.emit(state.copy())
	_play(line)
	human_moved.emit(line)


func _play(line: int) -> void:
	_anim_mover = state.turn
	_anim_line = line
	var next := state.copy()
	_anim_closed = D.play(next, line)
	state = next
	var speed := 0.5 if reduce_motion else 1.0
	_anim_draw = DRAW_LEN * speed
	_anim_len = _anim_draw + (FILL_LEN * speed if not _anim_closed.is_empty() else 0.0)
	_anim_t = 0.0
	_box_sent = false
	_nope_t = -1.0
	busy = true
	played.emit("line")
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _nope_t >= 0.0:
		_nope_t += delta
		if _nope_t >= NOPE_LEN:
			_nope_t = -1.0
		queue_redraw()
	if busy:
		_anim_t += delta
		_send_due()
		if _anim_t >= _anim_len:
			_finish()
		queue_redraw()
	elif _pulsing():
		queue_redraw()


func _send_due() -> void:
	if not _box_sent and not _anim_closed.is_empty() and _anim_t >= _anim_draw:
		_box_sent = true
		played.emit("box")


func _finish() -> void:
	_anim_t = _anim_len
	_send_due()  # A skipped move still reports its box.
	busy = false
	_anim_line = -1
	queue_redraw()
	changed.emit()
	if D.is_over(state):
		played.emit("end")


func _pulsing() -> bool:
	return not focus_lines.is_empty() or not focus_boxes.is_empty()


# ---------- Drawing ----------

## The part that never moves, kept as a picture by BoardBack.
func _draw_back() -> void:
	if not compact:
		_draw_meadow()
	_draw_board()


func _draw() -> void:
	if state == null or frame.size == Vector2.ZERO:
		return
	if back_only or not BoardBack.ready_for(self):
		_draw_back()
	if back_only:
		return
	var pulse := 0.5 + 0.5 * sin(_time * 3.4)
	var fill_k := 1.0
	if busy and not _anim_closed.is_empty():
		fill_k = clampf((_anim_t - _anim_draw) / maxf(_anim_len - _anim_draw, 0.001), 0.0, 1.0)
	# Closed boxes: a wash of ink and a stamp.
	for b in state.boxes.size():
		var who := state.boxes[b]
		if who < 0:
			continue
		var k := fill_k if busy and _anim_closed.has(b) else 1.0
		if k > 0.0:
			_draw_box(b, who, k)
	for b in focus_boxes:
		_draw_box_ring(b, Color(FOCUS, 0.55 + 0.45 * pulse))
	# The last line drawn, under a soft glow, once things have settled.
	var last := state.last_move
	if not busy and last >= 0 and state.lines[last] >= 0:
		var e := line_ends(last)
		draw_line(e[0], e[1], Color(LAST, 0.7), cell * LINE_W * 2.6, true)
	for l in focus_lines:
		var e := line_ends(l)
		draw_line(e[0], e[1], Color(FOCUS, 0.25 + 0.3 * pulse), cell * LINE_W * 3.0, true)
		if state.lines[l] < 0:
			_draw_dashes(l, Color(FOCUS, 0.9))
	# A line under the pointer, in pencil.
	if hover >= 0 and not busy and state.lines[hover] < 0:
		_draw_dashes(hover, Color(PENCIL, 0.75))
	# The lines drawn.
	for l in state.lines.size():
		var who := state.lines[l]
		if who < 0:
			continue
		if busy and l == _anim_line:
			var k := clampf(_anim_t / maxf(_anim_draw, 0.001), 0.0, 1.0)
			_draw_ink(l, who, k * k * (3.0 - 2.0 * k))
		else:
			_draw_ink(l, who, 1.0)
	if _nope_t >= 0.0 and _nope_line >= 0:
		var e := line_ends(_nope_line)
		var a := 1.0 - _nope_t / NOPE_LEN
		draw_line(e[0], e[1], Color(NOPE, 0.55 * a), cell * LINE_W * 2.4, true)
	# The brass pins, on top of the ink.
	for r in state.size + 1:
		for c in state.size + 1:
			_draw_pin(dot_pos(Vector2i(c, r)))


## A line in its player's ink, drawn from its first dot `k` of the way to the second.
func _draw_ink(line: int, who: int, k: float) -> void:
	var e := line_ends(line)
	var dir := (e[1] - e[0]).normalized()
	var a := e[0] + dir * cell * PIN_R * 0.6
	var b := e[1] - dir * cell * PIN_R * 0.6
	var end := a.lerp(b, k)
	var ink: Color = INKS[who][0]
	var w := cell * LINE_W
	draw_line(a, end, ink, w, true)
	Round.disc(self, a, w * 0.5, ink)
	Round.disc(self, end, w * 0.5, ink)


## An undrawn line in faint pencil dashes.
func _draw_dashes(line: int, color: Color) -> void:
	var e := line_ends(line)
	var n := 6
	for i in n:
		var a := e[0].lerp(e[1], (i + 0.2) / n)
		var b := e[0].lerp(e[1], (i + 0.75) / n)
		draw_line(a, b, color, cell * LINE_W * 0.7, true)


## A closed box: washed in its owner's ink, and stamped. `k` from 0 to 1 as it lands.
func _draw_box(box: int, who: int, k: float) -> void:
	var r := box_rect(box).grow(-cell * LINE_W * 0.5)
	var wash: Color = INKS[who][1]
	draw_rect(r, Color(wash, wash.a * k))
	var stamp: Color = INKS[who][2]
	var c := r.get_center()
	# The stamp lands a little large and settles.
	var grow := 1.0 + 0.35 * (1.0 - k) if k < 1.0 else 1.0
	var size := cell * 0.17 * grow
	var col := Color(stamp, 0.85 * k)
	if who == 0:
		Round.arc(self, c, size, 0.0, TAU, 32, col, cell * 0.045)
		Round.disc(self, c, size * 0.42, col)
	else:
		var pts := PackedVector2Array([c + Vector2(0, -size * 1.15), c + Vector2(size * 1.15, 0), c + Vector2(0, size * 1.15), c + Vector2(-size * 1.15, 0), c + Vector2(0, -size * 1.15)])
		draw_polyline(pts, col, cell * 0.045, true)
		var inner := PackedVector2Array()
		for p in pts.slice(0, 4):
			inner.append(c + (p - c) * 0.42)
		draw_colored_polygon(inner, col)


func _draw_box_ring(box: int, color: Color) -> void:
	var r := box_rect(box).grow(-cell * 0.12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = color
	sb.set_border_width_all(int(maxf(2.0, cell * 0.05)))
	sb.set_corner_radius_all(int(cell * 0.12))
	sb.anti_aliasing = true
	draw_style_box(sb, r)


## A brass pin: shadow, rim, face and a glint.
func _draw_pin(c: Vector2) -> void:
	var r := cell * PIN_R
	Round.disc(self, c + Vector2(0, r * 0.35), r * 1.05, Color(0, 0, 0, 0.22))
	Round.disc(self, c, r, BRASS_DARK)
	Round.disc(self, c - Vector2(0, r * 0.08), r * 0.82, BRASS)
	Round.disc(self, c - Vector2(r * 0.28, r * 0.32), r * 0.3, Color(BRASS_SHINE, 0.9))


func _draw_board() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.set_corner_radius_all(int(cell * 0.24))
	sb.set_border_width_all(int(maxf(2.0, cell * 0.04)))
	sb.border_color = WOOD_EDGE
	sb.shadow_color = SHADOW
	sb.shadow_size = int(cell * 0.14)
	sb.shadow_offset = Vector2(0, cell * 0.1)
	sb.anti_aliasing = true
	draw_style_box(sb, frame)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(0, 0, 0, 0)
	shine.set_corner_radius_all(int(cell * 0.2))
	shine.border_width_top = int(maxf(2.0, cell * 0.035))
	shine.border_color = Color(WOOD_SHINE, 0.8)
	shine.anti_aliasing = true
	draw_style_box(shine, frame.grow(-cell * 0.06))
	for k in 2:
		var off := cell * (0.08 + 0.08 * k)
		_grain(Vector2(frame.position.x + cell * 0.25, frame.position.y + off), Vector2(frame.end.x - cell * 0.25, frame.position.y + off), k, GRAIN, 0.3)
		_grain(Vector2(frame.position.x + cell * 0.25, frame.end.y - off), Vector2(frame.end.x - cell * 0.25, frame.end.y - off), k + 2, GRAIN, 0.3)
	# The sheet of squared paper, a little shadow under it.
	var paper := frame.grow(-cell * 0.24)
	draw_rect(Rect2(paper.position + Vector2(0, cell * 0.03), paper.size), Color(0, 0, 0, 0.14))
	draw_rect(paper, PAPER)
	var step := cell / 2.0
	var origin := dot_pos(Vector2i.ZERO)
	var w := maxf(1.0, cell * 0.012)
	var x := origin.x - step * ceilf((origin.x - paper.position.x) / step)
	while x < paper.end.x:
		if x > paper.position.x + 1.0:
			draw_line(Vector2(x, paper.position.y), Vector2(x, paper.end.y), Color(SQUARES, 0.55), w)
		x += step
	var y := origin.y - step * ceilf((origin.y - paper.position.y) / step)
	while y < paper.end.y:
		if y > paper.position.y + 1.0:
			draw_line(Vector2(paper.position.x, y), Vector2(paper.end.x, y), Color(SQUARES, 0.55), w)
		y += step
	draw_rect(paper, PAPER_EDGE, false, maxf(1.0, cell * 0.015))


func _grain(a: Vector2, b: Vector2, seed_k: int, color: Color, alpha: float) -> void:
	var pts := PackedVector2Array()
	var steps := 24
	var across := (b - a).orthogonal().normalized()
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(a.lerp(b, t) + across * sin(t * 9.0 + seed_k * 1.7) * cell * 0.02)
	draw_polyline(pts, Color(color, alpha), maxf(1.0, cell * 0.014), true)


## Grass tufts and daisies scattered on the meadow around the board.
func _draw_meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var unit := frame.size.x / 7.5  ## Sized from the board, so both boards get the same meadow.
	var spots := int(_area.x * _area.y / (unit * unit) * 0.5)
	var keep_out := frame.grow(unit * 0.3)
	for i in spots:
		var p := Vector2(rng.randf() * _area.x, rng.randf() * _area.y)
		var daisy := rng.randf() < 0.22
		var h := unit * rng.randf_range(0.14, 0.2)
		if keep_out.has_point(p):
			continue
		if daisy:
			_daisy(p, unit * 0.07)
		else:
			_tuft(p, h, unit)


func _tuft(base: Vector2, h: float, unit: float) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var up := (h if k % 2 == 1 else 0.0) + (h * 0.3 if k == 3 else 0.0)
		pts.append(base + Vector2((k - 3) * h * 0.25, -up))
	draw_polyline(pts, GRASS, maxf(1.5, unit * 0.022), true)


func _daisy(c: Vector2, r: float) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		Round.disc(self, c + Vector2(cos(a), sin(a)) * r, r * 0.75, FLOWER)
	Round.disc(self, c, r * 0.6, FLOWER_EYE)


## Redraws, e.g. after the computer's move hands the turn back.
func refresh_targets() -> void:
	queue_redraw()
