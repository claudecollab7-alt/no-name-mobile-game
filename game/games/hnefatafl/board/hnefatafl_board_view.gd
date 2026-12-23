extends Node2D
## The Hnefatafl board (DISCUSSION.md section 41), 11 × 11 or 7 × 7: a carved wooden board
## lying in the meadow, its squares cut into the wood, with knotwork carved on the four
## corners and the throne. The attackers are dark stones, the king's side pale ones, and
## the king is a larger pale piece with a gold crown, so the sides differ by more than
## colour. The board looks the same from both sides, so it never turns round.
##
## Playing a move: tap one of your pieces (pieces that can move glow when hints are on),
## then tap the square it slides to; its squares show as dots. On the big board the
## squares are small, so a tap near a dot counts. Tap the piece again to put it back, or
## another of yours to pick that one instead. The piece slides, then the pieces it takes
## lift away. When the game ends, how it ended is marked: the king's corner, the attackers
## round a taken king, the king's ring, or the inside of his fort.

signal played(kind: String)  ## "pick", "move", "capture", "nope", "end"
signal changed  ## The position on screen has settled (after a move, or a new position).
signal before_move(state_before)  ## A human move is about to be played; used for undo.
signal human_moved(move: int)  ## A move the player made by tapping (sent to the server online).

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")

const GRASS := Color("#6E9A4C")
const FLOWER := Color("#FFF8E8")
const FLOWER_EYE := Color("#F6C66B")
const WOOD := Color("#9C6A3A")  ## The frame.
const WOOD_EDGE := Color("#6E4622")
const WOOD_SHINE := Color("#C08F5C")
const SURFACE := Color("#D2A86E")  ## The playing surface.
const SURFACE_GRAIN := Color("#B98C55")
const GROOVE := Color("#80562D")  ## The cuts between squares and the carvings.
const SPECIAL := Color("#C29660")  ## The throne and corners, a shade darker.
const SHADOW := Color(0.2, 0.12, 0.05, 0.28)
const HINT := Color("#FFFFFF")
const FOCUS := Color("#E26F2A")
const LAST := Color("#F6C66B")
const WIN := Color("#F2C14E")  ## The king's side's win: his corner, his fort.
const LOSS := Color("#C8352D")  ## The attackers' win, marked on the king.
const CROWN := Color("#E8B83E")
const CROWN_EDGE := Color("#7A5414")
## Piece colours: [face, rim, shine] for the attackers (player 0) and the king's side (1).
const PIECES := [
	[Color("#3A3431"), Color("#1A1615"), Color("#6A605A")],
	[Color("#F1E7D0"), Color("#A8916A"), Color("#FFFFFF")],
]

const MARGIN := 0.4  ## Wooden border around the squares, in cells.
const PIECE_R := 0.37  ## Piece radius, in cells.
const KING_R := 0.43
const SLIDE_LEN := 0.16  ## Seconds for a one-square slide (longer slides take a little more).
const FADE_LEN := 0.22  ## Seconds for a taken piece to lift away.
const NEAR := 0.75  ## A tap within this many cells of a dot counts as that dot.

const BACK := ["size", "cell", "frame", "_area", "compact"]  ## What _draw_back depends on.
const BACK_STATE := []  ## The same, in the state.

var back_only := false  ## The copy that draws only the background, for BoardBack.
var state: H.State
var size := H.DEFAULT_SIZE
var interactive := true  ## False for the result screen and while the computer thinks.
var show_hints := true
var reduce_motion := false
var only_moves := PackedInt32Array()  ## When set, only these moves may be played (lessons).
var focus_points := PackedInt32Array()  ## Squares ringed in orange (lessons, puzzles).
## Asked before a tapped move is played; returning false holds it (the piece stays picked)
## so the screen can ask first and then call commit(). Used for the repeat warning.
var check_move := Callable()
var busy := false  ## A move is playing out.
var last_taken := 0  ## How many pieces the last move played here took (0 after set_state).
var compact := false  ## Small previews: just the board, no grass around it.
var cell := 80.0  ## Width of one square in pixels; everything is sized from it.
var frame := Rect2()  ## The whole board, border included.

var _area := Vector2.ZERO
var _time := 0.0
var _picked := -1  ## The square of the piece picked up, or -1.
var _moves := PackedInt32Array()  ## Legal moves in this position (cached).
var _end_t := -1.0  ## Time since the game ended on screen, or -1.
# The move playing out:
var _anim_from := -1
var _anim_to := -1
var _anim_piece := H.EMPTY
var _anim_taken: Array = []  ## [square, piece] for each piece taken.
var _anim_t := 0.0
var _anim_slide := 0.0  ## When the slide ends and the taken pieces start to lift.
var _anim_len := 0.0


func new_game(board_size := H.DEFAULT_SIZE) -> void:
	set_state(H.new_game(board_size))


## Shows any position without animation (new game, restored game, result screen).
func set_state(s: H.State) -> void:
	state = s
	if s.size != size:
		size = s.size
		if _area != Vector2.ZERO:
			layout(_area)
	busy = false
	last_taken = 0
	_picked = -1
	_anim_from = -1
	_moves = H.legal_moves(s)
	_end_t = 1.0 if H.is_over(s) else -1.0
	queue_redraw()
	changed.emit()


## Plays a move chosen elsewhere (the computer, the other player online), animated.
func play_move(m: int) -> void:
	if busy:
		skip()
	if H.is_legal(state, m):
		_play(m)


## Jumps to the end of the move playing out.
func skip() -> void:
	if busy:
		_finish()


func layout(area: Vector2) -> void:
	_area = area
	var wide := size + MARGIN * 2.0 + (0.1 if compact else 0.5)
	cell = minf(area.x / wide, area.y / wide)
	var side := (size + MARGIN * 2.0) * cell
	frame = Rect2((area - Vector2(side, side)) / 2.0, Vector2(side, side))
	queue_redraw()


# ---------- Geometry ----------

## Centre of square `c`; row 0 is at the bottom.
func square_pos(c: int) -> Vector2:
	var col := c % size
	var row := c / size
	return frame.position + Vector2(MARGIN + col + 0.5, MARGIN + (size - 1 - row) + 0.5) * cell


## The square under a point, or -1.
func square_at(pos: Vector2) -> int:
	var p := (pos - frame.position) / cell - Vector2(MARGIN, MARGIN)
	if p.x < 0.0 or p.y < 0.0 or p.x >= size or p.y >= size:
		return -1
	return Grid.cell(size, int(p.x), size - 1 - int(p.y))


## The square a tap means: a dot or a piece you can pick within reach counts, even when
## the finger lands on the square next to it.
func square_for_tap(pos: Vector2) -> int:
	var exact := square_at(pos)
	var wanted := targets() if _picked >= 0 else movable()
	if exact < 0 or wanted.has(exact) or (_picked >= 0 and _side(exact) == state.turn):
		return exact
	var best := exact
	var best_d := NEAR * cell
	for c in wanted:
		var d := square_pos(c).distance_to(pos)
		if d < best_d:
			best = c
			best_d = d
	return best


func _side(c: int) -> int:
	return H.side_of(state.board[c]) if c >= 0 else H.EMPTY


# ---------- Choosing a move ----------

func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or state == null:
		return
	var local := (make_input_local(event) as InputEventMouseButton).position
	if not frame.has_point(local):
		return
	get_viewport().set_input_as_handled()
	if busy:
		skip()
		return
	if interactive:
		_tap(square_for_tap(local))


## The legal moves the player may make now (all of them, or a lesson's).
func allowed() -> PackedInt32Array:
	if only_moves.is_empty():
		return _moves
	var out := PackedInt32Array()
	for m in _moves:
		if only_moves.has(m):
			out.append(m)
	return out


## Your pieces that have a move now.
func movable() -> PackedInt32Array:
	var out := PackedInt32Array()
	if state == null or H.is_over(state):
		return out
	for m in allowed():
		var from := H.from_of(size, m)
		if not out.has(from):
			out.append(from)
	return out


## The squares the picked piece may slide to.
func targets() -> PackedInt32Array:
	var out := PackedInt32Array()
	if _picked < 0:
		return out
	for m in allowed():
		if H.from_of(size, m) == _picked:
			out.append(H.to_of(size, m))
	return out


## The square of the piece picked up, or -1.
func picked() -> int:
	return _picked


func _tap(c: int) -> void:
	if busy:
		skip()
		return
	if c < 0 or H.is_over(state):
		return
	if _picked >= 0:
		if c == _picked:
			_picked = -1  # Put it back.
			queue_redraw()
			return
		if targets().has(c):
			var m := H.encode(size, _picked, c)
			if check_move.is_valid() and not bool(check_move.call(m)):
				return
			commit(m)
			return
	if movable().has(c):
		_picked = c
		played.emit("pick")
		queue_redraw()
		return
	played.emit("nope")


## Plays a move the player chose (after the screen has asked about it, if it held it).
func commit(m: int) -> void:
	if busy or not H.is_legal(state, m):
		return
	_picked = -1
	before_move.emit(state)
	_play(m)
	human_moved.emit(m)


# ---------- Animation ----------

func _play(m: int) -> void:
	_anim_from = H.from_of(size, m)
	_anim_to = H.to_of(size, m)
	_anim_piece = state.board[_anim_from]
	var before := state.board.duplicate()
	state = H.after(state, m)
	_moves = H.legal_moves(state)
	_anim_taken = []
	for c in state.board.size():
		if before[c] != H.EMPTY and state.board[c] == H.EMPTY and c != _anim_from:
			_anim_taken.append([c, before[c]])
	last_taken = _anim_taken.size()
	var speed := 0.5 if reduce_motion else 1.0
	var steps := square_pos(_anim_from).distance_to(square_pos(_anim_to)) / cell
	_anim_slide = SLIDE_LEN * sqrt(maxf(1.0, steps)) * speed
	_anim_len = _anim_slide + (0.0 if reduce_motion or _anim_taken.is_empty() else FADE_LEN)
	_anim_t = 0.0
	busy = true
	played.emit("move")
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _end_t >= 0.0:
		_end_t += delta
	if busy:
		var was := _anim_t
		_anim_t += delta
		if was < _anim_slide and _anim_t >= _anim_slide and not _anim_taken.is_empty():
			played.emit("capture")
		if _anim_t >= _anim_len:
			_finish()
	if busy or _pulsing():
		queue_redraw()


func _finish() -> void:
	if _anim_t < _anim_slide and not _anim_taken.is_empty():
		played.emit("capture")  # Skipped before the pieces were taken.
	busy = false
	_anim_from = -1
	queue_redraw()
	changed.emit()
	if H.is_over(state):
		_end_t = 0.0
		played.emit("end")


func _pulsing() -> bool:
	if state == null:
		return false
	return not focus_points.is_empty() or _picked >= 0 or H.is_over(state) \
		or (show_hints and interactive and not H.is_over(state))


## Where the moving piece is drawn now.
func _anim_pos() -> Vector2:
	var k := clampf(_anim_t / maxf(_anim_slide, 0.001), 0.0, 1.0)
	return square_pos(_anim_from).lerp(square_pos(_anim_to), k * k * (3.0 - 2.0 * k))


# ---------- How the game ended ----------

## The squares marked when the game is over: the king's corner, the king and the
## attackers round him, the king (ringed in), or the squares inside his fort.
func end_squares() -> PackedInt32Array:
	var out := PackedInt32Array()
	if state == null or not H.is_over(state):
		return out
	var king := H.king_cell(state)
	match state.reason:
		H.ESCAPED, H.RING:
			out.append(king)
		H.KING_TAKEN:
			out.append(king)
			var next := H.neighbours(size)
			for d in 4:
				var n := next[king * 4 + d]
				if n >= 0 and state.board[n] == H.ATTACKER:
					out.append(n)
		H.FORT:
			# The king's square and every empty square he could walk to.
			out.append(king)
			var next := H.neighbours(size)
			var i := 0
			while i < out.size():
				for d in 4:
					var n := next[out[i] * 4 + d]
					if n >= 0 and state.board[n] == H.EMPTY and not out.has(n):
						out.append(n)
				i += 1
	return out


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
	var over := H.is_over(state) and not busy
	# The last move: where it came from and where it went.
	if state.last_move >= 0 and not busy and _picked < 0:
		for c: int in [H.from_of(size, state.last_move), H.to_of(size, state.last_move)]:
			_tint(c, Color(LAST, 0.25))
	if over and state.reason == H.FORT:
		for c in end_squares():
			_tint(c, Color(WIN, 0.25 + 0.15 * pulse))
	for c in state.board.size():
		var piece := state.board[c]
		if piece == H.EMPTY or c == _picked or (busy and c == _anim_to):
			continue
		_draw_piece(square_pos(c), piece)
	# Pieces taken: shown until the mover arrives, then lifting away.
	if busy:
		for e: Array in _anim_taken:
			var k := clampf((_anim_t - _anim_slide) / FADE_LEN, 0.0, 1.0)
			_draw_piece(square_pos(e[0]) - Vector2(0, k * cell * 0.25), int(e[1]), 1.0 - k)
	var hinting := show_hints and interactive and not busy and not H.is_over(state)
	if _picked < 0:
		if hinting:
			for c in movable():
				var r := KING_R if state.board[c] == H.KING else PIECE_R
				_ring(square_pos(c), cell * (r + 0.05 + 0.02 * pulse), Color(HINT, 0.3 + 0.4 * pulse), cell * 0.045)
		if state.last_move >= 0 and not busy and not over:
			var to := H.to_of(size, state.last_move)
			var r := KING_R if state.board[to] == H.KING else PIECE_R
			_ring(square_pos(to), cell * (r + 0.06), Color(LAST, 0.95), cell * 0.05)
	else:
		for c in targets():
			var at := square_pos(c)
			Round.disc(self, at, cell * (0.17 + 0.03 * pulse), Color(HINT, 0.16 + 0.12 * pulse))
			Round.disc(self, at, cell * 0.09, Color(HINT, 0.65 + 0.3 * pulse))
		var lifted := square_pos(_picked) - Vector2(0, cell * 0.08)
		var piece := state.board[_picked]
		_draw_piece(lifted, piece, 1.0, 0.08)
		_ring(lifted, cell * ((KING_R if piece == H.KING else PIECE_R) + 0.06), Color(HINT, 0.9), cell * 0.05)
	if over:
		var grow := clampf(_end_t / 0.4, 0.0, 1.0)
		var king := H.king_cell(state)
		match state.reason:
			H.ESCAPED, H.FORT:
				_ring(square_pos(king), cell * (KING_R + 0.08 + 0.03 * pulse) * (0.6 + 0.4 * grow), Color(WIN, 0.7 + 0.3 * pulse), cell * 0.08)
			H.KING_TAKEN, H.RING:
				for c in end_squares():
					var r := KING_R if c == king else PIECE_R
					_ring(square_pos(c), cell * (r + 0.07 + 0.02 * pulse) * (0.6 + 0.4 * grow), Color(LOSS, 0.6 + 0.35 * pulse), cell * (0.08 if c == king else 0.05))
	for c in focus_points:
		_ring(square_pos(c), cell * (0.46 + 0.02 * pulse), Color(FOCUS, 0.55 + 0.45 * pulse), cell * 0.06)
	if busy and _anim_from >= 0:
		_draw_piece(_anim_pos(), _anim_piece, 1.0, 0.04)


func _tint(c: int, color: Color) -> void:
	var at := square_pos(c)
	draw_rect(Rect2(at - Vector2(cell, cell) * 0.46, Vector2(cell, cell) * 0.92), color)


## A rounded stone with a rim and a little shine; the king is bigger and crowned.
## `lift` raises it off the board (picked up, or moving).
func _draw_piece(c: Vector2, piece: int, alpha := 1.0, lift := 0.0) -> void:
	var tones: Array = PIECES[H.side_of(piece)]
	var r := cell * (KING_R if piece == H.KING else PIECE_R)
	Round.disc(self, c + Vector2(0, r * 0.14 + lift * cell * 0.6), r * (1.0 - lift), Color(0, 0, 0, 0.28 * alpha))
	var top := c - Vector2(0, lift * cell)
	Round.disc(self, top + Vector2(0, r * 0.09), r, Color(tones[1], alpha))  # The side.
	Round.disc(self, top, r, Color(tones[1], alpha))
	Round.disc(self, top - Vector2(0, r * 0.03), r * 0.88, Color(tones[0], alpha))
	Round.arc(self, top - Vector2(0, r * 0.03), r * 0.68, PI * 1.12, PI * 1.5, 12, Color(tones[2], 0.45 * alpha), r * 0.1)
	if piece == H.KING:
		Round.arc(self, top, r * 0.8, 0.0, TAU, 40, Color(CROWN_EDGE, 0.55 * alpha), maxf(1.0, r * 0.06))
		_draw_crown(top + Vector2(0, r * 0.06), r * 0.5, alpha)


func _draw_crown(c: Vector2, w: float, alpha: float) -> void:
	var h := w * 0.8
	var base := c + Vector2(0, h * 0.45)
	var pts := PackedVector2Array([
		base + Vector2(-w, 0), base + Vector2(-w, -h * 0.6), base + Vector2(-w * 0.5, -h * 0.25),
		base + Vector2(0, -h), base + Vector2(w * 0.5, -h * 0.25), base + Vector2(w, -h * 0.6),
		base + Vector2(w, 0),
	])
	draw_colored_polygon(pts, Color(CROWN, alpha))
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(CROWN_EDGE, alpha), maxf(1.0, w * 0.14), true)
	for x: float in [-w, 0.0, w]:
		var tip := base + Vector2(x, -h if x == 0.0 else -h * 0.6)
		Round.disc(self, tip, w * 0.15, Color(CROWN, alpha))
		Round.arc(self, tip, w * 0.15, 0.0, TAU, 12, Color(CROWN_EDGE, alpha), maxf(1.0, w * 0.08))


func _draw_board() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.set_corner_radius_all(int(cell * 0.28))
	sb.set_border_width_all(int(maxf(2.0, cell * 0.05)))
	sb.border_color = WOOD_EDGE
	sb.shadow_color = SHADOW
	sb.shadow_size = int(cell * 0.16)
	sb.shadow_offset = Vector2(0, cell * 0.12)
	sb.anti_aliasing = true
	draw_style_box(sb, frame)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(0, 0, 0, 0)
	shine.set_corner_radius_all(int(cell * 0.22))
	shine.border_width_top = int(maxf(2.0, cell * 0.04))
	shine.border_color = Color(WOOD_SHINE, 0.8)
	shine.anti_aliasing = true
	draw_style_box(shine, frame.grow(-cell * 0.07))
	var inner := frame.grow(-MARGIN * cell)
	draw_rect(inner.grow(cell * 0.05), WOOD_EDGE)
	draw_rect(inner, SURFACE)
	for k in size * 2:
		var y := inner.position.y + inner.size.y * (k + 0.5) / (size * 2)
		_grain(Vector2(inner.position.x + cell * 0.1, y), Vector2(inner.end.x - cell * 0.1, y), k)
	# The special squares, a shade darker, with knotwork carved in them.
	for c in size * size:
		if H.is_special(size, c):
			var at := square_pos(c)
			draw_rect(Rect2(at - Vector2(cell, cell) * 0.5, Vector2(cell, cell)), SPECIAL)
			_knot(at, cell * 0.36, c == H.throne(size))
	# The cuts between the squares, each with a lit lower edge.
	var w := maxf(1.5, cell * 0.045)
	for k in range(1, size):
		var x := inner.position.x + k * cell
		var y := inner.position.y + k * cell
		_groove(Vector2(x, inner.position.y), Vector2(x, inner.end.y), w)
		_groove(Vector2(inner.position.x, y), Vector2(inner.end.x, y), w)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, cell * 0.06)), Color(0, 0, 0, 0.1))


## Knotwork cut into a special square: four loops woven through a ring, and on the
## throne a second ring round them.
func _knot(c: Vector2, r: float, throne: bool) -> void:
	var w := maxf(1.5, r * 0.11)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var loop := c + Vector2(cos(a), sin(a)) * r * 0.46
		_carve_arc(loop, r * 0.38, a - PI * 0.75, a + PI * 0.75, w)
	_carve_arc(c, r * 0.46, 0.0, TAU, w)
	if throne:
		_carve_arc(c, r * 0.98, 0.0, TAU, w)


func _carve_arc(c: Vector2, r: float, from: float, to: float, w: float) -> void:
	Round.arc(self, c + Vector2(0, w * 0.35), r, from, to, 40, Color(1, 1, 1, 0.22), w)
	Round.arc(self, c, r, from, to, 40, GROOVE, w)


func _groove(a: Vector2, b: Vector2, w: float) -> void:
	draw_line(a + Vector2(w * 0.35, w * 0.35), b + Vector2(w * 0.35, w * 0.35), Color(1, 1, 1, 0.2), w, true)
	draw_line(a, b, GROOVE, w, true)


func _grain(a: Vector2, b: Vector2, seed_k: int) -> void:
	var pts := PackedVector2Array()
	var steps := 30
	var across := (b - a).orthogonal().normalized()
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(a.lerp(b, t) + across * sin(t * 11.0 + seed_k * 1.7) * cell * 0.03)
	draw_polyline(pts, Color(SURFACE_GRAIN, 0.4), maxf(1.0, cell * 0.016), true)


## Grass tufts and daisies scattered on the meadow around the board.
func _draw_meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	var spots := int(_area.x * _area.y / (cell * cell) * 0.35)
	var keep_out := frame.grow(cell * 0.3)
	for i in spots:
		var p := Vector2(rng.randf() * _area.x, rng.randf() * _area.y)
		var daisy := rng.randf() < 0.22
		var h := cell * rng.randf_range(0.14, 0.2)
		if keep_out.has_point(p):
			continue
		if daisy:
			_daisy(p, cell * 0.07)
		else:
			_tuft(p, h)


func _tuft(base: Vector2, h: float) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var up := (h if k % 2 == 1 else 0.0) + (h * 0.3 if k == 3 else 0.0)
		pts.append(base + Vector2((k - 3) * h * 0.25, -up))
	draw_polyline(pts, GRASS, maxf(1.5, cell * 0.022), true)


func _daisy(c: Vector2, r: float) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		Round.disc(self, c + Vector2(cos(a), sin(a)) * r, r * 0.75, FLOWER)
	Round.disc(self, c, r * 0.6, FLOWER_EYE)


func _ring(c: Vector2, r: float, color: Color, width: float) -> void:
	Round.arc(self, c, r, 0.0, TAU, 40, color, width)


## Redraws the glows, e.g. after the computer's move hands the turn back.
func refresh_targets() -> void:
	_moves = H.legal_moves(state) if state != null else PackedInt32Array()
	queue_redraw()
