class_name MorrisPreview
extends Control
## A non-interactive Nine Men's Morris board showing any position: home card, game page.

const Board := preload("res://games/morris/board/morris_board_view.gd")
const M := preload("res://games/morris/morris_rules.gd")

var board: Board


static func create(s: M.State, height := 260.0, compact := false) -> MorrisPreview:
	var p := MorrisPreview.new()
	p.custom_minimum_size.y = height
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.board = Board.new()
	p.board.interactive = false
	p.board.show_hints = false
	p.board.reduce_motion = true
	p.board.compact = compact
	StillView.hold(p, p.board)
	p.board.set_state(s)
	p.resized.connect(func() -> void: p.board.layout(p.size))
	return p
