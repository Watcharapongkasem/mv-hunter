class_name Painter
extends RefCounted
## Canvas-2D-like drawing helper so the original art code ports almost line by line.
## Use inside a CanvasItem's _draw():  p.begin(self) ... draw calls ... p.end()
##
## Speed: the web (Compatibility) renderer sends every polygon to the GPU as its own draw call,
## so this painter transforms shapes on the CPU and collects them into ONE triangle mesh,
## sent with a single call when a glow/text needs to go in between, or at end().

static var _cc = {}
static var _glow: Texture2D
static var _circle: PackedVector2Array
static var _circle_idx: PackedInt32Array
static var _cap: PackedVector2Array
static var _cap_idx: PackedInt32Array
static var font: Font

var ci: CanvasItem
var rid: RID
var xf = Transform2D.IDENTITY
var alpha = 1.0
var flash = false # draw every shape white (hit flash)
var _stack: Array = []
var _pts = PackedVector2Array()
var _cols = PackedColorArray()
var _idx = PackedInt32Array()
var _rec = null # while recording: list of ops instead of drawing
var _fx = false # shapes recorded now are effects: outline() leaves them alone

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

static func _fan(n: int) -> Array:
	var pts = PackedVector2Array()
	var idx = PackedInt32Array()
	for i in n:
		var a = TAU * i / n
		pts.append(Vector2(cos(a), sin(a)))
	for i in range(1, n - 1):
		idx.append_array([0, i, i + 1])
	return [pts, idx]

static func _init_shapes() -> void:
	if _circle.is_empty():
		var f = _fan(20)
		_circle = f[0]; _circle_idx = f[1]
		f = _fan(8)
		_cap = f[0]; _cap_idx = f[1]

func begin(c: CanvasItem) -> Painter:
	_init_shapes()
	ci = c
	rid = c.get_canvas_item()
	xf = Transform2D.IDENTITY
	alpha = 1.0
	flash = false
	_stack.clear()
	_pts.clear(); _cols.clear(); _idx.clear()
	return self

## send everything collected so far as one draw call
func flush() -> void:
	if _idx.is_empty():
		return
	if _rec != null:
		_rec.append(['m', _pts, _cols, _idx, _fx])
	else:
		RenderingServer.canvas_item_add_triangle_array(rid, _idx, _pts, _cols)
	_pts = PackedVector2Array(); _cols = PackedColorArray(); _idx = PackedInt32Array()

func end() -> void:
	flush()

## wrap effects (auras, sparks) in effects(true) ... effects(false) so they get no outline
func effects(on: bool) -> void:
	flush()
	_fx = on

func save() -> void:
	_stack.push_back([xf, alpha])

func restore() -> void:
	var s = _stack.pop_back()
	xf = s[0]
	alpha = s[1]

func translate(x: float, y: float) -> void:
	xf = xf * Transform2D(0.0, Vector2(x, y))

func rotate(a: float) -> void:
	xf = xf * Transform2D(a, Vector2.ZERO)

func scale(sx: float, sy: float) -> void:
	xf = xf * Transform2D(Vector2(sx, 0), Vector2(0, sy), Vector2.ZERO)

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

## add a mesh given in local (untransformed) coordinates
func _add(local: PackedVector2Array, idx: PackedInt32Array, k: Color) -> void:
	if k.a <= 0.003:
		return
	var base = _pts.size()
	_pts.append_array(xf * local)
	var cols = PackedColorArray()
	cols.resize(local.size())
	cols.fill(k)
	_cols.append_array(cols)
	for i in idx:
		_idx.append(base + i)

# ---------- primitives ----------
func oval(x: float, y: float, rx: float, ry: float, color) -> void:
	_add(Transform2D(Vector2(rx, 0), Vector2(0, ry), Vector2(x, y)) * _circle, _circle_idx, c(color))

func tri(pts, color) -> void:
	var p = pv(pts)
	if p.size() < 3:
		return
	var idx = Geometry2D.triangulate_polygon(p)
	if idx.is_empty():
		for i in range(1, p.size() - 1):
			idx.append_array([0, i, i + 1])
	_add(p, idx, c(color))

const _QUAD = [0, 1, 2, 0, 2, 3]
func _segments(p: PackedVector2Array, k: Color, w: float) -> void:
	if k.a <= 0.003 or p.size() < 2:
		return
	var h = w * .5
	var local = PackedVector2Array()
	var idx = PackedInt32Array()
	for i in p.size() - 1:
		var a = p[i]; var b = p[i + 1]
		var d = b - a
		if d.length_squared() < 1e-6:
			continue
		var n = Vector2(-d.y, d.x).normalized() * h
		var o = local.size()
		local.append_array([a + n, b + n, b - n, a - n])
		for q in _QUAD:
			idx.append(o + q)
	_add(local, idx, k)

func line(pts, color, w: float) -> void:
	var p = pv(pts)
	var k = c(color)
	_segments(p, k, w)
	if w >= 2.0: # round caps and joints like lineCap='round'
		var r = w * .5
		for q in p:
			_add(Transform2D(Vector2(r, 0), Vector2(0, r), q) * _cap, _cap_idx, k)

func rect(x: float, y: float, w: float, h: float, color) -> void:
	_add(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), PackedInt32Array(_QUAD), c(color))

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
	var k = c(color, a)
	if k.a <= 0.003:
		return
	flush()
	if _rec != null:
		_rec.append(['g', xf, Rect2(x - r, y - r, r * 2, r * 2), k])
		return
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect(glow_texture(), Rect2(x - r, y - r, r * 2, r * 2), false, k)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

## a picture (or the src part of it), following the current transform (not recordable, like text)
func sprite(tex: Texture2D, r: Rect2, tint := Color.WHITE, src := Rect2()) -> void:
	flush()
	tint.a *= alpha
	ci.draw_set_transform_matrix(xf)
	if src.has_area():
		ci.draw_texture_rect_region(tex, r, src, tint)
	else:
		ci.draw_texture_rect(tex, r, false, tint)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

## a picture bent by sway.call(uv) -> Vector2, how far each point of it moves (in the same units as r)
func sprite_sway(tex: Texture2D, r: Rect2, sway: Callable, tint := Color.WHITE, nx := 6, ny := 14) -> void:
	flush()
	tint.a *= alpha
	var pts = PackedVector2Array()
	var uvs = PackedVector2Array()
	var cols = PackedColorArray()
	for j in ny + 1:
		for i in nx + 1:
			var uv = Vector2(float(i) / nx, float(j) / ny)
			pts.append(xf * (r.position + r.size * uv + sway.call(uv)))
			uvs.append(uv)
			cols.append(tint)
	var idx = PackedInt32Array()
	for j in ny:
		for i in nx:
			var a = j * (nx + 1) + i
			idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	RenderingServer.canvas_item_add_triangle_array(rid, idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
func ellipse_line(x: float, y: float, rx: float, ry: float, color, w: float, a0 := 0.0, a1 := TAU) -> void:
	var n = 24
	var pts = PackedVector2Array()
	for i in n + 1:
		var a = a0 + (a1 - a0) * i / n
		pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	_segments(pts, c(color), w)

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
	var a = c(top); var b = c(bottom)
	var base = _pts.size()
	_pts.append_array(xf * PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]))
	_cols.append_array(PackedColorArray([a, a, b, b]))
	for q in _QUAD:
		_idx.append(base + q)

func star(x: float, y: float, r: float, color) -> void:
	tri([[x - r, y], [x - r * .22, y - r * .22], [x, y - r], [x + r * .22, y - r * .22], [x + r, y], [x + r * .22, y + r * .22], [x, y + r], [x - r * .22, y + r * .22]], color)

func text(s: String, x: float, y: float, size: float, color, outline = null, ow := 2.0) -> void:
	flush()
	# draw at a bigger font size and scale down so small world text stays sharp
	var k = 4.0
	var fs = int(round(size * k))
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_set_transform_matrix(xf * Transform2D(Vector2(1 / k, 0), Vector2(0, 1 / k), Vector2(x, y)))
	if outline != null:
		ci.draw_string_outline(font, Vector2(-w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(ow * k), c(outline))
	ci.draw_string(font, Vector2(-w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c(color))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ---------- record once, replay cheaply ----------
## Run fn with this painter and keep the meshes it makes instead of drawing them.
## Shapes are kept relative to the current transform, so replay() can put them anywhere.
func record(fn: Callable) -> Array:
	flush()
	_init_shapes()
	var saved_xf = xf
	var saved_alpha = alpha
	var saved_flash = flash
	_rec = []
	xf = Transform2D.IDENTITY
	alpha = 1.0
	flash = false
	fn.call()
	flush()
	var ops = _rec
	_rec = null
	xf = saved_xf
	alpha = saved_alpha
	flash = saved_flash
	return ops

## Give recorded ops a dark outline of width w: the solid shapes are copied four times, shifted
## diagonally and painted dark, underneath the original. They are merged into the first mesh,
## so an outlined body is still one draw call. See-through shapes get no outline.
const OUTLINE = Color(0.05, 0.04, 0.13, 0.9)
static func outline(ops: Array, w := 1.0) -> Array:
	var solid = PackedVector2Array() # corners used by solid triangles, shared between them
	var tris = PackedInt32Array()
	var first = -1
	for n in ops.size():
		var op: Array = ops[n]
		if op[0] != 'm' or op[4]:
			continue
		if first < 0:
			first = n
		var pts: PackedVector2Array = op[1]
		var cols: PackedColorArray = op[2]
		var idx: PackedInt32Array = op[3]
		var at = PackedInt32Array() # position in solid + 1, 0 = not copied yet
		at.resize(pts.size())
		for i in idx:
			if cols[i].a < .55:
				continue
			if at[i] == 0:
				solid.append(pts[i])
				at[i] = solid.size()
			tris.append(at[i] - 1)
	if tris.is_empty():
		return ops
	var all_pts = PackedVector2Array()
	var all_idx = PackedInt32Array()
	for off in [Vector2(-w, -w), Vector2(w, -w), Vector2(-w, w), Vector2(w, w)]:
		var base = all_pts.size()
		all_pts.append_array(Transform2D(0.0, off * .75) * solid)
		for i in tris:
			all_idx.append(base + i)
	var n_dark = all_pts.size()
	var all_cols = PackedColorArray()
	all_cols.resize(n_dark)
	all_cols.fill(OUTLINE)
	var body: Array = ops[first]
	all_pts.append_array(body[1])
	all_cols.append_array(body[2])
	for i in body[3]:
		all_idx.append(n_dark + i)
	var out = ops.duplicate()
	out[first] = ['m', all_pts, all_cols, all_idx, false]
	return out

## draw recorded ops at the current transform: no shape math, just hand the stored meshes to the GPU
func replay(ops: Array) -> void:
	flush()
	for op in ops:
		if op[0] == 'm':
			ci.draw_set_transform_matrix(xf)
			RenderingServer.canvas_item_add_triangle_array(rid, op[3], op[1], op[2])
		else:
			ci.draw_set_transform_matrix(xf * op[1])
			ci.draw_texture_rect(glow_texture(), op[2], false, op[3])
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
