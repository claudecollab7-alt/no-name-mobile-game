extends Node2D
## The Fanorona board (DISCUSSION.md section 40): a carved wooden board lying in the
## meadow, its lines cut into the wood with a small hollow at each of the 45 points, and
## smooth river stones for pieces, light for player 0 (who moves first) and dark for
## player 1, as in Nine Men's Morris.
##
## The board stands upright when the space for it is taller than it is wide (a phone):
## 9 rows of 5, with the player `bottom` on the left, since each side starts along a long
## edge. When the space is wider (a computer screen), it lies flat, 5 rows of 9, with the
## player `bottom` along the bottom edge.
##
## Playing a move: tap one of your stones (those that can move glow when hints are on;
## when a capture is possible only the stones that can capture glow, in gold), then the
## point it steps to. The stones a step would take are ringed faintly. When the step
## could capture either way (D115), the stone waits on its new point and both rows glow
## red: tap a stone in the row you want to take. Tapping the stone you picked or moved
## puts it back. While a chain can go on, your stone stays picked with its next captures
## showing: tap one to go on, or tap the stone (or the play screen's Done button, stop())
## to end your turn. The points the stone has been on this turn are joined by a gold
## trail. A step slides along its line and the stones it takes lift away one after
## another. Tapping while a move plays out skips to its end.

signal played(kind: String)  ## "pick", "move", "choose", "capture", "stop", "nope", "end"
signal changed  ## The position on screen has settled (after a move, or a new position).
signal before_move(state_before)  ## A human move is about to be played; used for undo.
signal human_moved(move: int)  ## A move the player made by tapping (sent to the server online).

const F := preload("res://games/fanorona/fanorona_rules.gd")

const GRASS := Color("#6E9A4C")
const FLOWER := Color("#FFF8E8")
const FLOWER_EYE := Color("#F6C66B")
const WOOD := Color("#8E5A32")  ## The frame: a darker, redder wood than Morris.
const WOOD_EDGE := Color("#5E3618")
const WOOD_SHINE := Color("#B47A4C")
const GRAIN := Color("#7A4A26")
const SURFACE := Color("#DDB27A")  ## The playing surface.
const SURFACE_GRAIN := Color("#CDA066")
const GROOVE := Color("#6A3F1E")  ## The carved lines and the hollows at the points.
const GROOVE_LIGHT := Color("#8A5A32")
const SHADOW := Color(0.2, 0.12, 0.05, 0.28)
const HINT := Color("#FFFFFF")
const MUST := Color("#F6C66B")  ## Stones that can capture, when a capture is compulsory.
const FOCUS := Color("#E26F2A")
const LAST := Color("#F6C66B")  ## The trail of the last turn.
const TAKE := Color("#D2553F")  ## Stones a step would take.
## Stone colours: [face, rim, shine] for light (player 0) and dark (player 1).
const STONES := [
	[Color("#F3EEE3"), Color("#BFB4A0"), Color("#FFFFFF")],
	[Color("#41464E"), Color("#1E2125"), Color("#6A717B")],
]

const MARGIN := 0.62  ## Frame and border around the outer points, in cells.
const STONE_R := 0.36  ## Stone radius, in cells (points are 1 cell apart).
const STEP_LEN := 0.2  ## Seconds for a step along a line.
const FADE_LEN := 0.24  ## Seconds for a taken stone to lift away.
const FADE_GAP := 0.05  ## Seconds between one taken stone and the next starting to lift.

const BACK := ["bottom", "upright", "cell", "frame", "_area", "compact"]  ## What _draw_back depends on.
const BACK_STATE := []  ## The same, in the state.

var back_only := false  ## The copy that draws only the background, for BoardBack.
var state: F.State
var interactive := true  ## False for the result screen and while the computer thinks.
var show_hints := true
var reduce_motion := false
var bottom := 0  ## The player on the left (upright) or along the bottom (flat).
var shape := "auto"  ## "auto" (upright when the space is taller than wide), "upright" or "flat".
var only_moves := PackedInt32Array()  ## When set, only these moves may be played (tutorial).
var focus_points := PackedInt32Array()  ## Points ringed in orange (tutorial, puzzles).
var busy := false  ## A move is playing out.
var compact := false  ## Small previews: just the board, no meadow.
var upright := true  ## Set by layout().
var cell := 100.0  ## One step between points, in pixels; everything is sized from it.
var frame := Rect2()  ## The board, frame included.
var picked := -1  ## Your stone picked up to move, or -1 (a chain's stone is picked by itself).
var pending := -1  ## The point your stone stepped to when it could capture either way.

var _area := Vector2.ZERO
var _time := 0.0
var _moves := PackedInt32Array()  ## Legal moves in this position (cached).
var _pending_from := -1
var _pending_moves := PackedInt32Array()  ## The approach and the withdrawal waiting for a choice.
var _trail := PackedInt32Array()  ## The points the stone moving this turn (or last turn) has been on.
var _trail_player := -1
# The move playing out:
var _anim_move := -1
var _anim_mover := 0
var _anim_from := Vector2.ZERO
var _anim_to := Vector2.ZERO
var _anim_taken := PackedInt32Array()
var _anim_travel := 0.0  ## When the stone arrives and the taking starts.
var _anim_t := 0.0
var _anim_len := 0.0
var _anim_sent := false  ## The capture signal has gone.


func new_game() -> void:
	set_state(F.new_game())


## Shows any position without animation (new game, restored game, result screen).
func set_state(s: F.State) -> void:
	state = s
	busy = false
	picked = -1
	pending = -1
	_anim_move = -1
	_trail = s.visited.duplicate()
	_trail_player = s.turn if s.chain >= 0 else -1
	_moves = F.legal_moves(s)
	queue_redraw()
	changed.emit()


## Plays a move chosen elsewhere (the computer, the other player online), animated.
func play_move(m: int) -> void:
	if busy:
		skip()
	picked = -1
	pending = -1
	if _moves.has(m):
		_play(m, false)


## Jumps to the end of the move playing out.
func skip() -> void:
	if busy:
		_finish()


func layout(area: Vector2) -> void:
	_area = area
	upright = area.y >= area.x if shape == "auto" else shape == "upright"
	var side := _span() + Vector2(MARGIN, MARGIN) * 2.0
	var pad := 0.1 if compact else 0.4
	cell = minf(area.x / (side.x + pad), area.y / (side.y + pad))
	var px := side * cell
	frame = Rect2((area - px) / 2.0, px)
	queue_redraw()


# ---------- Geometry ----------

## The board's size between its outer points, in cells: 4 × 8 upright, 8 × 4 flat.
func _span() -> Vector2:
	return Vector2(4, 8) if upright else Vector2(8, 4)


## Where a point sits on the grid, in cells from the top-left point.
func _grid(p: int) -> Vector2:
	var c := F.col_of(p)
	var r := F.row_of(p)
	var g := Vector2(r, 8 - c) if upright else Vector2(c, 4 - r)
	if bottom == 1:
		g = _span() - g
	return g


## Centre of a point on the board.
func point_pos(p: int) -> Vector2:
	return frame.position + (Vector2(MARGIN, MARGIN) + _grid(p)) * cell


## The point under a tap, or -1.
func point_at(pos: Vector2) -> int:
	var best := -1
	var best_d := cell * 0.5
	for p in F.POINTS_COUNT:
		var d := point_pos(p).distance_to(pos)
		if d < best_d:
			best_d = d
			best = p
	return best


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
		_tap(point_at(local))


## The legal moves the player may make now (all of them, or a lesson's).
func allowed() -> PackedInt32Array:
	if only_moves.is_empty():
		return _moves
	var out := PackedInt32Array()
	for m in _moves:
		if only_moves.has(m):
			out.append(m)
	return out


## The stone being moved: the chain's stone, else the one you picked, else -1.
func active() -> int:
	if state != null and state.chain >= 0:
		return state.chain
	return picked


## Your stones that can move now (only the chain's stone during a chain).
func movable() -> PackedInt32Array:
	var out := PackedInt32Array()
	for m in allowed():
		if m == F.STOP:
			continue
		var f := F.from_of(m)
		if not out.has(f):
			out.append(f)
	return out


## Where the stone on `from` may step now.
func targets_from(from: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for m in allowed():
		if m != F.STOP and F.from_of(m) == from and not out.has(F.to_of(m)):
			out.append(F.to_of(m))
	return out


## The moves stepping from `from` to `to`: one, or an approach and a withdrawal.
func moves_between(from: int, to: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for m in allowed():
		if m != F.STOP and F.from_of(m) == from and F.to_of(m) == to:
			out.append(m)
	return out


## Whether the player may end their chain now.
func can_stop() -> bool:
	return interactive and not busy and state != null and state.chain >= 0 and allowed().has(F.STOP)


## Ends your chain (the play screen's Done button).
func stop() -> void:
	if can_stop():
		pending = -1
		_complete(F.STOP, false)


func _tap(p: int) -> void:
	if busy:
		skip()
		return
	if p < 0 or F.is_over(state):
		return
	if pending >= 0:
		if p == pending:
			pending = -1  # Put it back.
			played.emit("pick")
			queue_redraw()
			return
		for m in _pending_moves:
			if F.captured(state, m).has(p):
				_complete(m, true)
				return
		played.emit("nope")
		return
	if state.chain >= 0:
		if p == state.chain and allowed().has(F.STOP):
			_complete(F.STOP, false)
		elif targets_from(state.chain).has(p):
			_go(state.chain, p)
		else:
			played.emit("nope")
		return
	if picked < 0:
		_pick(p)
	elif p == picked:
		picked = -1  # Put it back.
		played.emit("pick")
		queue_redraw()
	elif targets_from(picked).has(p):
		_go(picked, p)
	elif movable().has(p):
		_pick(p)
	else:
		played.emit("nope")


func _pick(p: int) -> void:
	if not movable().has(p):
		played.emit("nope")
		return
	picked = p
	played.emit("pick")
	queue_redraw()


## Steps a stone from `from` to `to`: played at once, or held for the choice of row.
func _go(from: int, to: int) -> void:
	var ms := moves_between(from, to)
	if ms.is_empty():
		played.emit("nope")
		return
	if ms.size() == 1:
		_complete(ms[0], false)
		return
	pending = to
	_pending_from = from
	_pending_moves = ms
	played.emit("choose")
	queue_redraw()


func _complete(m: int, already_there: bool) -> void:
	picked = -1
	pending = -1
	before_move.emit(state)
	_play(m, already_there)
	human_moved.emit(m)


## The board as you see it while you choose a row: your stone on its new point.
func _pending_board() -> PackedInt32Array:
	var b := state.board.duplicate()
	b[_pending_from] = -1
	b[pending] = state.turn
	return b


# ---------- Animation ----------

## Plays `m` in place. `already_there`: the stone was already shown on its new point (the
## player stepped there and then chose the row), so only the taking plays out.
func _play(m: int, already_there: bool) -> void:
	var mover := state.turn
	if m == F.STOP:
		state = F.after(state, m)
		_moves = F.legal_moves(state)
		played.emit("stop")
		queue_redraw()
		changed.emit()
		if F.is_over(state):
			played.emit("end")
		return
	var from := F.from_of(m)
	var to := F.to_of(m)
	_anim_taken = F.captured(state, m)
	_anim_from = point_pos(from)
	_anim_to = point_pos(to)
	if state.chain < 0 or _trail_player != mover:
		_trail = PackedInt32Array([from])
	_trail.append(to)
	_trail_player = mover
	_anim_move = m
	_anim_mover = mover
	_anim_sent = false
	state = F.after(state, m)
	_moves = F.legal_moves(state)
	var speed := 0.5 if reduce_motion else 1.0
	var travel := 0.0 if already_there else STEP_LEN * speed * (1.15 if F.dir_of(m) % 2 == 1 else 1.0)
	_anim_travel = travel
	_anim_len = travel
	if not _anim_taken.is_empty():
		_anim_len = travel + (FADE_LEN + FADE_GAP * (_anim_taken.size() - 1)) * speed
	_anim_t = 0.0
	busy = true
	if not already_there:
		played.emit("move")
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if busy:
		_anim_t += delta
		_send_due()
		if _anim_t >= _anim_len:
			_finish()
	if busy or _pulsing():
		queue_redraw()


## Sends the capture signal once the stone has arrived.
func _send_due() -> void:
	if not _anim_sent and not _anim_taken.is_empty() and _anim_t >= _anim_travel:
		_anim_sent = true
		played.emit("capture")


func _finish() -> void:
	_anim_t = _anim_len
	_send_due()  # A skipped move still reports its capture.
	busy = false
	_anim_move = -1
	queue_redraw()
	changed.emit()
	if F.is_over(state):
		played.emit("end")


func _pulsing() -> bool:
	return not focus_points.is_empty() or picked >= 0 or pending >= 0 or (show_hints and interactive and state != null and not F.is_over(state))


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
	var board := _pending_board() if pending >= 0 else state.board
	var speed := 0.5 if reduce_motion else 1.0
	var mine := interactive and not busy and not F.is_over(state)
	var stone := active() if mine else -1
	if pending >= 0:
		stone = -1
	_draw_trail()
	# The rows waiting for a choice glow along their line, under the stones.
	if pending >= 0:
		for m in _pending_moves:
			var row := F.captured(state, m)
			var a := point_pos(row[0])
			var b := point_pos(row[row.size() - 1])
			draw_line(a, b, Color(TAKE, 0.25 + 0.2 * pulse), cell * 0.62, true)
	# Stones on the board.
	var hidden := -1
	if busy and _anim_move >= 0:
		hidden = F.to_of(_anim_move)
	for p in F.POINTS_COUNT:
		if board[p] < 0 or p == hidden or p == stone:
			continue
		_draw_stone(point_pos(p), board[p], STONE_R, 1.0)
	# Stones being taken lift away one after another, nearest first.
	if busy and _anim_move >= 0:
		for i in _anim_taken.size():
			var since := _anim_t - _anim_travel - FADE_GAP * speed * i
			var k := clampf(since / (FADE_LEN * speed), 0.0, 1.0) if since > 0.0 else 0.0
			if k < 1.0:
				_draw_stone(point_pos(_anim_taken[i]) - Vector2(0, k * cell * 0.3), 1 - _anim_mover, STONE_R, 1.0 - k)
	if pending >= 0:
		for m in _pending_moves:
			for p in F.captured(state, m):
				_ring(point_pos(p), cell * (STONE_R + 0.06 + 0.02 * pulse), Color(TAKE, 0.6 + 0.35 * pulse), cell * 0.06)
		_ring(point_pos(pending), cell * (STONE_R + 0.05), Color(HINT, 0.9), cell * 0.04)
	elif stone >= 0:
		for m in allowed():
			if m != F.STOP and F.from_of(m) == stone:
				for p in F.captured(state, m):
					_ring(point_pos(p), cell * (STONE_R + 0.04), Color(TAKE, 0.3 + 0.2 * pulse), cell * 0.04)
		for p in targets_from(stone):
			_dot(point_pos(p), pulse)
		var at := point_pos(stone)
		_draw_stone(at, state.turn, STONE_R, 1.0, 0.08)  # Picked up.
		_ring(at - Vector2(0, cell * 0.08), cell * (STONE_R + 0.06), Color(HINT, 0.9), cell * 0.05)
	elif show_hints and mine:
		var must := F.must_capture(state)
		for p in movable():
			var col := MUST if must else HINT
			_ring(point_pos(p), cell * (STONE_R + 0.05 + 0.02 * pulse), Color(col, (0.5 if must else 0.35) + 0.4 * pulse), cell * 0.045)
	for p in focus_points:
		_ring(point_pos(p), cell * (0.46 + 0.02 * pulse), Color(FOCUS, 0.55 + 0.45 * pulse), cell * 0.06)
	if busy and _anim_move >= 0:
		var k := clampf(_anim_t / maxf(_anim_travel, 0.001), 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		_draw_stone(_anim_from.lerp(_anim_to, e), _anim_mover, STONE_R, 1.0)


## The path the stone moving this turn (or last turn) took: a gold line through the
## points it has been on, which a chain may not land on again.
func _draw_trail() -> void:
	if _trail.size() < 2:
		return
	var upto := _trail.size()
	if busy and _anim_move >= 0:
		upto -= 1  # The step playing out is drawn as it arrives.
	var pts := PackedVector2Array()
	for i in upto:
		pts.append(point_pos(_trail[i]))
	if busy and _anim_move >= 0:
		var k := clampf(_anim_t / maxf(_anim_travel, 0.001), 0.0, 1.0)
		pts.append(_anim_from.lerp(_anim_to, k))
	if pts.size() >= 2:
		draw_polyline(pts, Color(LAST, 0.75), cell * 0.1, true)
	for i in upto - 1:
		Round.disc(self, pts[i], cell * 0.13, Color(LAST, 0.85))


## A target point: a soft white dot that pulses.
func _dot(c: Vector2, pulse: float) -> void:
	Round.disc(self, c, cell * (0.17 + 0.03 * pulse), Color(HINT, 0.14 + 0.12 * pulse))
	Round.disc(self, c, cell * 0.09, Color(HINT, 0.55 + 0.35 * pulse))


## A smooth river stone: shadow, rim, face and a soft shine. `lift` raises it.
func _draw_stone(c: Vector2, player: int, radius: float, alpha := 1.0, lift := 0.0) -> void:
	var tones: Array = STONES[player]
	var r := cell * radius
	Round.disc(self, c + Vector2(0, r * 0.16 + lift * cell * 0.6), r * (1.0 - lift * 0.8), Color(0, 0, 0, 0.26 * alpha))
	var top := c - Vector2(0, lift * cell)
	Round.disc(self, top + Vector2(0, r * 0.1), r, Color(tones[1], alpha))
	Round.disc(self, top, r * 0.97, Color(tones[1], alpha))
	Round.disc(self, top - Vector2(0, r * 0.04), r * 0.88, Color(tones[0], alpha))
	Round.disc(self, top - Vector2(r * 0.3, r * 0.34), r * 0.26, Color(tones[2], 0.35 * alpha))
	Round.arc(self, top - Vector2(0, r * 0.04), r * 0.7, PI * 1.12, PI * 1.5, 12, Color(tones[2], 0.5 * alpha), r * 0.1)


func _draw_board() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.set_corner_radius_all(int(cell * 0.26))
	sb.set_border_width_all(int(maxf(2.0, cell * 0.05)))
	sb.border_color = WOOD_EDGE
	sb.shadow_color = SHADOW
	sb.shadow_size = int(cell * 0.16)
	sb.shadow_offset = Vector2(0, cell * 0.12)
	sb.anti_aliasing = true
	draw_style_box(sb, frame)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(0, 0, 0, 0)
	shine.set_corner_radius_all(int(cell * 0.2))
	shine.border_width_top = int(maxf(2.0, cell * 0.04))
	shine.border_color = Color(WOOD_SHINE, 0.8)
	shine.anti_aliasing = true
	draw_style_box(shine, frame.grow(-cell * 0.07))
	# The surface, with a little grain running along the board's length.
	var inner := frame.grow(-cell * 0.24)
	draw_rect(inner.grow(cell * 0.03), WOOD_EDGE)
	draw_rect(inner, SURFACE)
	var lines := 11
	for k in lines:
		var t := (k + 0.5) / lines
		if upright:
			var x := inner.position.x + inner.size.x * t
			_grain(Vector2(x, inner.position.y + cell * 0.1), Vector2(x, inner.end.y - cell * 0.1), k, SURFACE_GRAIN, 0.45)
		else:
			var y := inner.position.y + inner.size.y * t
			_grain(Vector2(inner.position.x + cell * 0.1, y), Vector2(inner.end.x - cell * 0.1, y), k, SURFACE_GRAIN, 0.45)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, cell * 0.05)), Color(0, 0, 0, 0.08))
	# The carved lines: across, down, and the diagonals from the strong points.
	var w := maxf(2.0, cell * 0.08)
	for p in F.POINTS_COUNT:
		for d in 4:  # Right, up-right, up, up-left: each line once.
			var q := F.step(p, d)
			if q >= 0:
				_groove(point_pos(p), point_pos(q), w)
	# A small hollow at each point.
	for p in F.POINTS_COUNT:
		var c := point_pos(p)
		Round.disc(self, c, cell * 0.15, GROOVE)
		Round.disc(self, c + Vector2(0, cell * 0.025), cell * 0.1, GROOVE_LIGHT)


func _groove(a: Vector2, b: Vector2, w: float) -> void:
	draw_line(a + Vector2(0, w * 0.3), b + Vector2(0, w * 0.3), Color(1, 1, 1, 0.2), w, true)  # A lit lower edge.
	draw_line(a, b, GROOVE, w, true)


func _grain(a: Vector2, b: Vector2, seed_k: int, color: Color, alpha: float) -> void:
	var pts := PackedVector2Array()
	var steps := 24
	var across := (b - a).orthogonal().normalized()
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(a.lerp(b, t) + across * sin(t * 9.0 + seed_k * 1.7) * cell * 0.025)
	draw_polyline(pts, Color(color, alpha), maxf(1.0, cell * 0.016), true)


## Grass tufts and daisies scattered on the meadow around the board.
func _draw_meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var spots := int(_area.x * _area.y / (cell * cell) * 0.5)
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
	_moves = F.legal_moves(state) if state != null else PackedInt32Array()
	queue_redraw()
