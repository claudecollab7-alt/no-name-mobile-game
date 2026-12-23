class_name StillView
extends TextureRect
## Shows a board that doesn't move as one picture. A board is hundreds of shapes, and the
## Play tab holds one for every game: drawing them all on every frame made scrolling jerky
## on phones. The board is drawn off screen when it changes, then only the picture is used.

const FRAMES := 3  ## Frames drawn after a change, so late children are in the picture.

## Rounds the picture's corners. Cheap: clipping children would copy the screen each time.
const ROUNDED := """shader_type canvas_item;
render_mode blend_premul_alpha;
uniform vec2 size;
uniform vec4 radius; // top left, top right, bottom right, bottom left
void fragment() {
	vec2 p = UV * size;
	float r = p.x < size.x * 0.5 ? (p.y < size.y * 0.5 ? radius.x : radius.w) : (p.y < size.y * 0.5 ? radius.y : radius.z);
	vec2 q = max(vec2(r) - min(p, size - p), vec2(0.0));
	COLOR = texture(TEXTURE, UV) * clamp(r - length(q) + 0.5, 0.0, 1.0);
	if (r <= 0.0) { COLOR = texture(TEXTURE, UV); }
}"""

static var _shader: Shader

var view: SubViewport
var board: Node2D
var _left := 0


## Puts `p_board` inside `host` as a still, filling it. The host still lays the board out.
static func hold(host: Control, p_board: Node2D) -> StillView:
	var s := StillView.new()
	s.board = p_board
	p_board.set_meta("still", true)
	s.view = SubViewport.new()
	s.view.transparent_bg = true
	s.view.disable_3d = true
	s.view.gui_disable_input = true
	s.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	s.view.size_2d_override_stretch = true
	s.view.add_child(p_board)
	s.add_child(s.view)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.stretch_mode = TextureRect.STRETCH_SCALE
	var m := CanvasItemMaterial.new()  # What is drawn over nothing comes out premultiplied.
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	s.material = m
	s.texture = s.view.get_texture()
	host.add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.resized.connect(s.refresh)
	p_board.draw.connect(s.refresh)
	return s


func _ready() -> void:
	get_viewport().size_changed.connect(refresh)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:  # Android may have dropped the picture.
		refresh()


## Gives the picture the corners of the box it sits in.
func round_corners(b: StyleBoxFlat) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = ROUNDED
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("radius", Vector4(b.corner_radius_top_left, b.corner_radius_top_right, b.corner_radius_bottom_right, b.corner_radius_bottom_left))
	m.set_shader_parameter("size", size)
	material = m
	resized.connect(func() -> void: m.set_shader_parameter("size", size))


## Draws the board again over the next few frames.
func refresh() -> void:
	if not is_inside_tree() or size.x < 1.0 or size.y < 1.0:
		return
	var sharp := clampf(get_viewport().get_final_transform().get_scale().x, 0.25, 2.0)
	var pixels := Vector2i((size * sharp).ceil())
	if view.size != pixels:
		view.size = pixels
	var units := Vector2i(size.ceil())
	if view.size_2d_override != units:
		view.size_2d_override = units
	_left = FRAMES
	board.process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)


func _process(_delta: float) -> void:
	if _left <= 0:
		board.process_mode = Node.PROCESS_MODE_DISABLED
		set_process(false)
		return
	_left -= 1
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
