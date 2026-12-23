class_name Round
extends RefCounted
## Smooth discs, rings and arcs for the boards, drawn from small ready-made pictures. The
## engine builds every smooth circle as a shape of its own and sends it to the graphics
## chip each time a board redraws; a board of stones has hundreds, which was too slow on
## phones. Pictures of the same size are drawn together in one go, and look the same.
## The arguments are those of draw_circle and draw_arc, after the canvas item.

const SIZES := [12, 16, 24, 32, 48, 64, 96, 128, 192, 256]  ## Pixels across; the next size up is used.
const RIM := 0.4  ## Screen pixels of soft edge the engine adds to a smooth shape.
const MOST := 400  ## Pictures kept. Past this, shapes are drawn the engine's way.

static var _made := {}
static var _sharp := 1.0  ## Screen pixels to a unit, looked up once a frame.
static var _frame := -1


static func disc(on: CanvasItem, c: Vector2, r: float, colour: Color) -> void:
	if r <= 0.0:
		return
	var px := _pixels(on, r * 2.0)
	if px == 0:
		on.draw_circle(c, r, colour, true, -1.0, true)
		return
	var e := 1.0 + 3.0 / px  # A clear edge, so the picture isn't cut off.
	r += RIM / _sharp
	var tex := _picture([px], "<circle r='1' fill='white'/>", e, px)
	on.draw_texture_rect(tex, Rect2(c - Vector2(r, r) * e, Vector2(r, r) * 2.0 * e), false, colour)


static func arc(on: CanvasItem, c: Vector2, r: float, from: float, to: float, points: int, colour: Color, width: float) -> void:
	if r <= 0.0 or width <= 0.0:
		return
	var px := _pixels(on, r * 2.0 + width)
	var w := snappedf((width + RIM * 2.0 / _sharp) / r, 0.01)
	var a := snappedf(from, 0.01)
	var b := snappedf(to, 0.01)
	var key := [px, w, a, b]
	if px == 0 or w <= 0.0 or w > 1.9 or (_made.size() >= MOST and not _made.has(key)):
		on.draw_arc(c, r, from, to, points, colour, width, true)
		return
	var e := (1.0 + w / 2.0) * (1.0 + 3.0 / px)
	var shape := "<circle r='1' fill='none' stroke='white' stroke-width='%.3f'/>" % w
	if absf(b - a) < TAU - 0.02:
		shape = "<path d='M %.5f %.5f A 1 1 0 %d %d %.5f %.5f' fill='none' stroke='white' stroke-width='%.3f'/>" % [
			cos(a), sin(a), 1 if absf(b - a) > PI else 0, 1 if b > a else 0, cos(b), sin(b), w]
	on.draw_texture_rect(_picture(key, shape, e, px), Rect2(c - Vector2(r, r) * e, Vector2(r, r) * 2.0 * e), false, colour)


static func _picture(key: Array, shape: String, e: float, px: int) -> Texture2D:
	if not _made.has(key):
		var img := Image.new()
		img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='%.5f %.5f %.5f %.5f'>%s</svg>" % [px, px, -e, -e, e * 2.0, e * 2.0, shape])
		img.convert(Image.FORMAT_RGBA8)
		_whiten(img)
		_made[key] = ImageTexture.create_from_image(img)
	return _made[key]


## Clear pixels are white too, so edges don't pick up a dark rim when scaled.
static func _whiten(img: Image) -> void:
	var d := img.get_data()
	for i in range(0, d.size(), 4):
		d[i] = 255
		d[i + 1] = 255
		d[i + 2] = 255
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)


## The picture size for something `across` units wide, or 0 when it's too big for one.
static func _pixels(on: CanvasItem, across: float) -> int:
	var now := Engine.get_process_frames()
	if now != _frame:
		_frame = now
		_sharp = maxf(0.1, on.get_tree().root.get_final_transform().get_scale().x)
	for s: int in SIZES:
		if across * _sharp <= s:
			return s
	return 0
