class_name Painter
extends RefCounted
## Canvas-2D-like drawing helper so the original art code ports almost line by line.
## Use inside a CanvasItem's _draw(): p.begin(self) ... draw calls ...

static var _cc = {}
static var _glow: Texture2D
static var _circle: PackedVector2Array
static var font: Font

var ci: CanvasItem
var rid: RID
var xf = Transform2D.IDENTITY
var alpha = 1.0
var flash = false # draw every shape white (hit flash)
var _stack: Array = []
var _dirty = true

static func col(c) -> Color:
	if c is Color:
		return c
	var v = _cc.get(c)
	if v == null:
		v = Color.html(c)
		_cc[c] = v
	return v

static func glow_texture() -> Texture2D:
	if _glow == null:
		var g = Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		var t = GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 96
		t.height = 96
		_glow = t
	return _glow

static func _unit_circle() -> PackedVector2Array:
	if _circle.is_empty():
		for i in 22:
			var a = TAU * i / 22.0
			_circle.append(Vector2(cos(a), sin(a)))
	return _circle

func begin(c: CanvasItem) -> Painter:
	ci = c
	rid = c.get_canvas_item()
	xf = Transform2D.IDENTITY
	alpha = 1.0
	flash = false
	_stack.clear()
	_dirty = true
	return self

func save() -> void:
	_stack.push_back([xf, alpha])

func restore() -> void:
	var s = _stack.pop_back()
	xf = s[0]
	alpha = s[1]
	_dirty = true

func translate(x: float, y: float) -> void:
	xf = xf * Transform2D(0.0, Vector2(x, y))
	_dirty = true

func rotate(a: float) -> void:
	xf = xf * Transform2D(a, Vector2.ZERO)
	_dirty = true

func scale(sx: float, sy: float) -> void:
	xf = xf * Transform2D(Vector2(sx, 0), Vector2(0, sy), Vector2.ZERO)
	_dirty = true

func _ready_draw() -> void:
	if _dirty:
		ci.draw_set_transform_matrix(xf)
		_dirty = false

func c(v, a := 1.0) -> Color:
	var k = Color.WHITE if flash else col(v)
	k.a *= alpha * a
	return k

static func pv(pts) -> PackedVector2Array:
	if pts is PackedVector2Array:
		return pts
	var out = PackedVector2Array()
	out.resize(pts.size())
	for i in pts.size():
		var q = pts[i]
		out[i] = q if q is Vector2 else Vector2(q[0], q[1])
	return out

# ---------- primitives ----------
func oval(x: float, y: float, rx: float, ry: float, color) -> void:
	_ready_draw()
	var u = _unit_circle()
	var pts = PackedVector2Array()
	pts.resize(u.size())
	for i in u.size():
		pts[i] = Vector2(x + u[i].x * rx, y + u[i].y * ry)
	ci.draw_colored_polygon(pts, c(color))

func tri(pts, color) -> void:
	_ready_draw()
	var p = pv(pts)
	if p.size() < 3:
		return
	var idx = Geometry2D.triangulate_polygon(p)
	if idx.is_empty():
		for i in range(1, p.size() - 1):
			idx.append_array([0, i, i + 1])
	var k = c(color)
	var cols = PackedColorArray()
	cols.resize(p.size())
	cols.fill(k)
	RenderingServer.canvas_item_add_triangle_array(rid, idx, p, cols)

func line(pts, color, w: float) -> void:
	_ready_draw()
	var p = pv(pts)
	var k = c(color)
	ci.draw_polyline(p, k, w)
	if w >= 2.0: # round caps like lineCap='round'
		ci.draw_circle(p[0], w * 0.5, k)
		ci.draw_circle(p[p.size() - 1], w * 0.5, k)
		for i in range(1, p.size() - 1):
			ci.draw_circle(p[i], w * 0.5, k)

func rect(x: float, y: float, w: float, h: float, color) -> void:
	_ready_draw()
	ci.draw_rect(Rect2(x, y, w, h), c(color))

func round_rect(x: float, y: float, w: float, h: float, r: float, color) -> void:
	tri(round_rect_pts(x, y, w, h, r), color)

static func round_rect_pts(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	r = min(r, w / 2, h / 2)
	var out = PackedVector2Array()
	var cs = [[x + w - r, y + r, -PI / 2], [x + w - r, y + h - r, 0.0], [x + r, y + h - r, PI / 2], [x + r, y + r, PI]]
	for cc in cs:
		for i in 6:
			var a: float = cc[2] + PI / 2 * i / 5.0
			out.append(Vector2(cc[0] + cos(a) * r, cc[1] + sin(a) * r))
	return out

func glow(x: float, y: float, r: float, color, a := 0.6) -> void:
	_ready_draw()
	ci.draw_texture_rect(glow_texture(), Rect2(x - r, y - r, r * 2, r * 2), false, c(color, a))

func ellipse_line(x: float, y: float, rx: float, ry: float, color, w: float, a0 := 0.0, a1 := TAU) -> void:
	_ready_draw()
	var n = 28
	var pts = PackedVector2Array()
	for i in n + 1:
		var a = a0 + (a1 - a0) * i / n
		pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	ci.draw_polyline(pts, c(color), w)

func arc(x: float, y: float, r: float, a0: float, a1: float, color, w: float) -> void:
	ellipse_line(x, y, r, r, color, w, a0, a1)

## like ctx.arc(...) + ctx.fill(): the arc closed by a straight chord
func arc_fill(x: float, y: float, r: float, a0: float, a1: float, color) -> void:
	var pts = PackedVector2Array()
	for i in 17:
		var a = a0 + (a1 - a0) * i / 16.0
		pts.append(Vector2(x + cos(a) * r, y + sin(a) * r))
	tri(pts, color)

## vertical gradient rectangle
func grad_rect(x: float, y: float, w: float, h: float, top, bottom) -> void:
	_ready_draw()
	var a = c(top); var b = c(bottom)
	ci.draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), PackedColorArray([a, a, b, b]))

func star(x: float, y: float, r: float, color) -> void:
	tri([[x - r, y], [x - r * .22, y - r * .22], [x, y - r], [x + r * .22, y - r * .22], [x + r, y], [x + r * .22, y + r * .22], [x, y + r], [x - r * .22, y + r * .22]], color)

func text(s: String, x: float, y: float, size: float, color, outline = null, ow := 2.0) -> void:
	_ready_draw()
	# draw at a bigger font size and scale down so small world text stays sharp
	var k = 4.0
	var fs = int(round(size * k))
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_set_transform_matrix(xf * Transform2D(Vector2(1 / k, 0), Vector2(0, 1 / k), Vector2(x, y)))
	if outline != null:
		ci.draw_string_outline(font, Vector2(-w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(ow * k), c(outline))
	ci.draw_string(font, Vector2(-w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c(color))
	_dirty = true
