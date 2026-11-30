extends Node
## Saves pictures of the Snakes and Ladders boards for design review (BUILD_PLAN.md G8.2).
## Needs a window, not --headless; run as a scene so the app's autoloads exist:
##   godot --path game res://tools/shot_snakes.tscn -- --out=C:/some/folder

const S := preload("res://games/snakes/snakes_rules.gd")
const Board := preload("res://games/snakes/board/snakes_board_view.gd")
const SIZE := Vector2i(1080, 1500)


func _ready() -> void:
	_run.call_deferred()


func _classic() -> S.State:
	var s := S.new_game(S.CLASSIC, [true, true, true, true], 2)
	s.pos = [27, 42, 54, 0]
	s.dice = 4
	return s


func _parama() -> S.State:
	var s := S.new_game(S.PARAMAPADHAM, [true, true, true, false], 1)
	s.pos = [0, 113, 66, 0]
	s.dice = 1
	return s


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	# [name, state, then: "" | "climb" | "slide" | "bounce", roll]
	var shots := [
		["snakes_classic", _classic(), "", 0],
		["snakes_paramapadham", _parama(), "", 0],
		["snakes_climb", _classic(), "climb", 1],  # Yellow on 54... see below.
		["snakes_slide", _classic(), "slide", 3],
	]
	for shot: Array in shots:
		var vp := SubViewport.new()
		vp.size = SIZE
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var bg := ColorRect.new()
		bg.color = Ui.MEADOW
		bg.size = SIZE
		vp.add_child(bg)
		var board: Board = Board.new()
		var s: S.State = shot[1]
		var names := []
		for c in S.COLOURS:
			names.append(["You", "Green", "Computer", "Blue"][c] if s.seats[c] else "")
		board.names = names
		vp.add_child(board)
		board.set_state(s.copy())
		board.layout(Vector2(SIZE))
		await _frames(20)
		match str(shot[2]):
			"climb":  # Yellow on 54 rolls a 4: 58, the ladder up to 77, caught mid-climb.
				board.roll_die(4)
				await _until_jump(board)
			"slide":  # Green on 42 rolls a 6: 48, a snake down to 26, caught mid-slide.
				board.state.turn = 1
				board.roll_die(6)
				await _until_jump(board, 0.45)
		await _save(vp, "%s/%s.png" % [out, shot[0]])
		vp.queue_free()
	get_tree().quit()


## Waits until the move is part-way up its ladder or down its snake.
func _until_jump(board: Board, part := 0.5) -> void:
	for i in 600:
		await get_tree().process_frame
		if board._anim_jump_at >= 0 and board._anim_ends.size() > board._anim_jump_at:
			var start: float = board._anim_ends[board._anim_jump_at - 1] if board._anim_jump_at > 0 else 0.0
			var end: float = board._anim_ends[-1]
			if board._anim_t >= start + (end - start) * part:
				return


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(vp: SubViewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
	print("saved ", path)
