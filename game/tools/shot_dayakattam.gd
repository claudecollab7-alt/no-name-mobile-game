extends Node
## Saves pictures of the Dayakattam board for design review (BUILD_PLAN.md G9.2).
## Needs a window, not --headless; run as a scene so the app's autoloads exist:
##   godot --path game res://tools/shot_dayakattam.tscn -- --out=C:/some/folder

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const Board := preload("res://games/dayakattam/board/dayakattam_board_view.gd")
const SIZE := Vector2i(1080, 1500)


func _ready() -> void:
	_run.call_deferred()


## A 4-player game well under way: tokens on every ring, some waiting, one home, Red to
## choose a token after a 3 that captures.
func _busy() -> D.State:
	var s := D.from_dict({
		"seats": [true, true, true, true], "turn": 0, "phase": "move", "dice": 3,
		"cut": [true, false, true, false],
		"tokens": [[-1, 7, 30, 48], [4, -1, -1, 15], [3, 41, -1, -1], [0, 4, 20, -1]],
	})
	return s


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var shots := [
		["dayakattam_start", D.new_game([true, true, true, true], 0), 0, ""],
		["dayakattam_move", _busy(), 0, ""],
		["dayakattam_throw", D.new_game([true, false, true, false], 2), 2, "throw"],
		["dayakattam_capture", _busy(), 0, "capture"],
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
		board.bottom_colour = shot[2]
		var s: D.State = shot[1]
		var names := []
		for c in D.COLOURS:
			names.append(["You", "Green", "Computer", "Blue"][c] if s.seats[c] else "")
		if shot[2] == 2:
			names = ["Ana", "", "You", ""]
		board.names = names
		vp.add_child(board)
		board.layout(Vector2(SIZE))
		board.set_state(s.copy())
		await _frames(20)
		match str(shot[3]):
			"throw":  # The sticks caught mid-tumble.
				board.roll_die(12)
				await _frames(14)
			"capture":  # Red's token at 7 takes the 3 onto Blue's token at 4 (Red's 10).
				board.play_token(1)
				while board.busy and board._anim_t < board._anim_land + Board.BACK_LEN * 0.45:
					await get_tree().process_frame
		await _save(vp, "%s/%s.png" % [out, shot[0]])
		vp.queue_free()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(vp: SubViewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
	print("saved ", path)
