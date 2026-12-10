extends Node
## Saves pictures of the Dots and Boxes board for design review (BUILD_PLAN.md G12.2).
## Needs a window, not --headless; run as a scene so the app's autoloads exist:
##   godot --path game res://tools/shot_dots.tscn -- --out=C:/some/folder

const D := preload("res://games/dots/dots_rules.gd")
const Board := preload("res://games/dots/board/dots_board_view.gd")
const SIZE := Vector2i(1080, 1400)


func _ready() -> void:
	_run.call_deferred()


## A game of `size` played from the start with `moves` random lines (seeded), stopping
## before it ends.
func _random(size: int, moves: int, seed_n: int) -> D.State:
	var s := D.new_game(size)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	for i in moves:
		var all := D.legal_moves(s)
		# Mostly safe lines, as people play, so boxes come in runs later.
		var safe := Array(all).filter(func(l: int) -> bool: return D.gives(s, l) == 0 or D.closes(s, l) > 0)
		var pick: int = safe[rng.randi_range(0, safe.size() - 1)] if not safe.is_empty() else all[rng.randi_range(0, all.size() - 1)]
		D.play(s, pick)
	return s


## The first line in `s` that closes a box, or -1.
func _closer(s: D.State) -> int:
	for l in D.legal_moves(s):
		if D.closes(s, l) > 0:
			return l
	return -1


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var small := _random(3, 14, 4)
	var big := _random(5, 44, 9)
	var finished := _random(5, 60, 21)
	var shots := [["dots_start3", D.new_game(3)], ["dots_start5", D.new_game(5)], ["dots_small", small],
		["dots_hover", small], ["dots_closing", big], ["dots_big", big], ["dots_end", finished], ["dots_focus", small]]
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
		vp.add_child(board)
		board.set_state((shot[1] as D.State).copy())
		board.layout(Vector2(SIZE))
		match shot[0]:
			"dots_hover":  # The pointer over an open line: it shows in pencil.
				board.hover = D.legal_moves(board.state)[3]
			"dots_closing":  # A line closing a box, caught as the box fills.
				var l := _closer(board.state)
				if l >= 0:
					board._tap(l)
					board.set_process(false)
					board._anim_t = board._anim_draw + 0.12
					board.queue_redraw()
			"dots_focus":
				var open := D.legal_moves(board.state)
				board.focus_lines = PackedInt32Array([open[0]])
				board.focus_boxes = PackedInt32Array([4])
		await _frames(30 if shot[0] != "dots_closing" else 1)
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
