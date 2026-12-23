class_name FanoronaPreview
extends Control
## A non-interactive Fanorona board showing any position: home card, game page. It lies
## flat in a wide space and stands upright in a tall one.

const Board := preload("res://games/fanorona/board/fanorona_board_view.gd")
const F := preload("res://games/fanorona/fanorona_rules.gd")

var board: Board


static func create(s: F.State, height := 260.0, compact := false) -> FanoronaPreview:
	var p := FanoronaPreview.new()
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
