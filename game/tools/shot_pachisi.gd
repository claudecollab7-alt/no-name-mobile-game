extends Node
## Saves pictures of the Pachisi board for design review (BUILD_PLAN.md G15.2).
## Needs a window, not --headless; run as a scene so the app's autoloads exist:
##   godot --path game res://tools/shot_pachisi.tscn -- --out=C:/some/folder

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Board := preload("res://games/pachisi/board/pachisi_board_view.gd")
const SIZE := Vector2i(1080, 1500)


func _ready() -> void:
	_run.call_deferred()


## A Partners game well under way: pieces round the loop, some waiting, partners sharing a
## square, one home, Red to choose after a 10 that captures.
func _busy() -> P.State:
	return P.from_dict({
		"game": "pachisi", "partners": true, "seats": [true, true, true, true], "tokens_each": 4,
		"turn": 0, "phase": "move", "dice": 10, "started": [true, true, true, true],
		"tokens": [[-1, 6, 30, 83], [-1, 11, 33, 33], [5, 40, 40, -1], [-1, -1, -1, 70]],
	})


## Two players alone, red against green, both still bringing pieces out.
func _alone() -> P.State:
	return P.from_dict({
		"game": "pachisi", "partners": false, "seats": [true, false, true, false], "tokens_each": 4,
		"turn": 2, "phase": "roll", "dice": 0, "started": [true, false, true, false],
		"tokens": [[-1, -1, 20, 61], [83, 83, 83, 83], [-1, 3, 33, 83], [83, 83, 83, 83]],
	})


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var shots := [
		["pachisi_start", P.new_game(true, [true, true, true, true], 0), 0, ""],
		["pachisi_move", _busy(), 0, ""],
		["pachisi_throw", _alone(), 2, "throw"],
		["pachisi_capture", _busy(), 0, "capture"],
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
		var s: P.State = shot[1]
		board.names = ["You", "Asha", "Partner", "Ravi"] if s.partners else ["Ana", "", "You", ""]
		vp.add_child(board)
		board.layout(Vector2(SIZE))
		board.set_state(s.copy())
		await _frames(20)
		match str(shot[3]):
			"throw":  # The shells caught mid-tumble.
				board.roll_die(25)
				await _frames(14)
			"capture":  # Red's piece at 6 takes the 10 onto Yellow's two pieces at 33 (Red's 16).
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
