class_name WorldMap
extends Node2D
## Draws the school grounds (outdoors) or the current floor of a building (indoors).
## The drawing is static, so Godot keeps it on the GPU and _draw only runs when the map changes.
## Everything decorative is flat or low and has no collision (characters are drawn over the map).

const U := Vector2(1, -.16)
const V := Vector2(.24, .72)

## the paved school yard and the small yard in the west
const YARD := [[288, 262], [1180, 45], [1505, 215], [1512, 405], [292, 622]]
const YARD_W := [[25, 342], [236, 305], [242, 432], [70, 462]]
## roads: from, to, width
const ROADS := [
	[Vector2(-20, 140), Vector2(1000, -30), 30],
	[Vector2(-20, 668), Vector2(1560, 415), 44],
	[Vector2(250, -20), Vector2(268, 700), 28],
	[Vector2(-20, 490), Vector2(255, 445), 24],
]
const ROOF := {main = '#b95645', thai = '#a84a3e', long = '#41699f', tall = '#a95547', tower = '#96443a', hall = '#bf6b46', house = '#38807c', houses = '#5d7399'}

var indoor = false
var dun_theme = ''
var walls: Array = []
var props: Array = []
var p = Painter.new()

static func pt(o, a: float, b: float, z := 0.0) -> Vector2:
	return Vector2(o.x + U.x * a + V.x * b, o.y + U.y * a + V.y * b - z)

static func shade(h: String, n: int) -> Color:
	var k = Color.html(h)
	return Color(clamp(k.r + n / 255.0, 0, 1), clamp(k.g + n / 255.0, 0, 1), clamp(k.b + n / 255.0, 0, 1), k.a)

static func h2(n: float) -> float:
	return Data.hsh(n)

func show_outdoors() -> void:
	indoor = false
	scene = {}
	queue_redraw()

## a zone with its own painted picture (Data.SCENES)
var scene: Dictionary = {}
var _scene_tex = {}

func show_scene(sc: Dictionary) -> void:
	indoor = false
	scene = sc
	queue_redraw()

func _draw_scene() -> void:
	var k: float = scene.scale
	var size: Vector2 = scene.px * k
	draw_rect(Rect2(-200, -200, size.x + 400, size.y + 400), Color('#122046'))
	if not _scene_tex.has(scene.img):
		_scene_tex[scene.img] = load(scene.img) if ResourceLoader.exists(scene.img) else null
	var tex: Texture2D = _scene_tex[scene.img]
	if tex != null:
		draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
	elif scene.has('style'): # no painting yet: drawn from shapes
		p.begin(self)
		ProcScene.draw(p, scene.style)
		p.end()
	if '--grid' in OS.get_cmdline_user_args(): # debug: tint everything nobody can walk on
		for j in W.nav.GH:
			for i in W.nav.GW:
				if W.nav.solid[j * W.nav.GW + i] == 1 and i * Nav.CS < size.x and j * Nav.CS < size.y:
					draw_rect(Rect2(i * Nav.CS, j * Nav.CS, Nav.CS, Nav.CS), Color(1, 0, 0, .38))

func show_floor(theme: String, w: Array, pr: Array) -> void:
	indoor = true
	dun_theme = theme
	walls = w
	props = pr
	queue_redraw()

## set for a copy of ONE building drawn over the characters (see "xray" in main.gd)
var only = {}

func _draw() -> void:
	if not scene.is_empty() and only.is_empty():
		_draw_scene()
		return
	p.begin(self)
	if not only.is_empty():
		building(only)
	elif indoor:
		_draw_inside()
	else:
		_draw_base()
	p.end()

# ---------- outdoors ----------
func poly(pts: Array, fill, stroke = null) -> void:
	if fill != null:
		p.tri(pts, fill)
	if stroke != null:
		var q = Painter.pv(pts)
		q.append(q[0])
		p.line(q, stroke, 1.0)

## a four-sided face of a building: the part between a0..a1 along the wall at depth b, z0..z1 high
func face(o, a0: float, a1: float, b: float, z0: float, z1: float, fill) -> void:
	p.tri([pt(o, a0, b, z0), pt(o, a1, b, z0), pt(o, a1, b, z1), pt(o, a0, b, z1)], fill)

## the same on a side wall (fixed a, running along b)
func side(o, a: float, b0: float, b1: float, z0: float, z1: float, fill) -> void:
	p.tri([pt(o, a, b0, z0), pt(o, a, b1, z0), pt(o, a, b1, z1), pt(o, a, b0, z1)], fill)

func tree(x: float, y: float, r: float, kind := 0) -> void:
	p.oval(x + 5, y + 2, r * 1.05, r * .45, '#0002')
	p.tri([[x - 2.4, y], [x - 1.2, y - r], [x + 1.2, y - r], [x + 2.4, y]], '#7a5230')
	var leaves: Array = [['#2c7f45', '#43a052', '#74c35f'], ['#3a7d3a', '#5a9e44', '#93c45a'], ['#2a7a5c', '#3b9a70', '#66bd8c']][kind % 3]
	var cy = y - r - 4
	# clumps give the crown an uneven edge
	for q in [[-.62, .22], [.62, .18], [0.0, -.55]]:
		p.oval(x + q[0] * r, cy + q[1] * r, r * .62, r * .6, leaves[0])
	p.oval(x, cy, r * .95, r * .9, leaves[0])
	p.oval(x - 2.5, cy - 2.5, r * .7, r * .66, leaves[1])
	p.oval(x - r * .35, cy - r * .45, r * .36, r * .32, leaves[2])
	if kind % 5 == 4: # a flowering tree now and then
		for i in 9:
			p.oval(x + (h2(x + i) - .5) * r * 1.5, cy + (h2(y + i) - .5) * r * 1.3, 1.5, 1.5, '#ffd1e0' if i % 2 else '#ff9fbe')

func bush(x: float, y: float, r: float) -> void:
	p.oval(x + 2, y + 1, r * 1.1, r * .45, '#0002')
	p.oval(x - r * .5, y - r * .3, r * .7, r * .6, '#3d8f48')
	p.oval(x + r * .5, y - r * .3, r * .7, r * .6, '#3d8f48')
	p.oval(x, y - r * .55, r * .8, r * .7, '#4ea454')
	p.oval(x - r * .25, y - r * .8, r * .35, r * .28, '#82c568')

func flowers(x: float, y: float, seed_: float) -> void:
	var cols = ['#ff6f91', '#ffd23f', '#ffffff', '#c79bff']
	var c: String = cols[int(h2(seed_) * 3.99)]
	for i in 5:
		var q = Vector2(x + (h2(seed_ + i) - .5) * 14, y + (h2(seed_ + i + 20) - .5) * 7)
		p.oval(q.x, q.y + 1.2, 2.2, 1.2, '#4c9a4a')
		p.oval(q.x, q.y, 1.5, 1.4, c)

func _planter(x: float, y: float, seed_: float) -> void:
	p.oval(x + 3, y + 2, 13, 6, '#0002')
	p.oval(x, y, 12, 6, '#a9998a')
	p.oval(x, y - 2, 12, 6, '#d9ccb8')
	p.oval(x, y - 2, 9, 4.2, '#7a5a3c')
	bush(x, y - 1, 6.5)
	if h2(seed_ + 3) > .5:
		flowers(x, y - 5, seed_)

func _bench(x: float, y: float) -> void:
	var o = Vector2(x, y)
	poly([pt(o, -9, 1), pt(o, 13, 1), pt(o, 13, 8), pt(o, -9, 8)], '#00000018')
	for a in [-9, 8]:
		p.line([pt(o, a, 3), pt(o, a, 3, 4)], '#4c4038', 1.6)
	poly([pt(o, -11, -1, 4), pt(o, 11, -1, 4), pt(o, 11, 5, 4), pt(o, -11, 5, 4)], '#b9813f')
	p.line([pt(o, -11, 2, 4), pt(o, 11, 2, 4)], '#8a5a28', .7)
	poly([pt(o, -11, -2, 6), pt(o, 11, -2, 6), pt(o, 11, -2, 10), pt(o, -11, -2, 10)], '#a56f34')

func block(o, w: float, d: float, h: float, roof: String, wall: String, rh: float, style := 'plain') -> void:
	var a = -w / 2; var b = w / 2; var e = -d / 2; var f = d / 2
	# shadow on the ground
	poly([pt(o, a, f), pt(o, b, f), pt(o, b + 26, f + 8), pt(o, b + 20, e), pt(o, b, e)], '#17335c30')
	# The side wall we can see is the LEFT one: depth runs up and to the right on screen (V.x > 0),
	# so going back from the front-left corner moves outwards, left of the front wall.
	var side_col = Color.html(wall).darkened(.2)
	poly([pt(o, a, f), pt(o, b, f), pt(o, b, f, h), pt(o, a, f, h)], wall, '#6d6a7866')
	poly([pt(o, a, f), pt(o, a, e), pt(o, a, e, h), pt(o, a, f, h)], side_col, '#6d6a7866')
	var floors: int = max(1, int(h / 18))
	var fh: float = (h - 4) / floors
	match style:
		'corridor': _front_corridor(o, a, b, f, floors, fh, wall)
		'thai': _front_thai(o, a, b, f, floors, fh)
		'hall': _front_hall(o, a, b, f, h, wall)
		_: _front_plain(o, a, b, f, floors, fh)
	# windows on the side wall
	var sc: int = int(d / 15)
	for j in floors:
		var z = 5 + j * fh
		for i in sc:
			var y0 = e + 4 + i * (d - 6) / sc
			var yd = (d - 6) / sc - 5
			side(o, a, y0, y0 + yd, z + 2, z + 11, '#2f5b88')
			side(o, a, y0, y0 + yd, z + 8, z + 11, '#4a7cab')
	# plinth, and the shade the eaves throw on the top of the wall
	face(o, a, b, f, 0, 3.5, '#8d8478')
	side(o, a, f, e, 0, 3.5, '#6f685f')
	face(o, a, b, f, h - 4, h, '#00000028')
	side(o, a, f, e, h - 4, h, '#00000028')
	if w > 24:
		_door(o, f, roof, style)
	_roof(o, w, d, h, rh, roof)

func _window(o, x: float, wd: float, f: float, z0: float, z1: float) -> void:
	face(o, x - .8, x + wd + .8, f, z0 - .8, z1 + .8, '#fffaf0')
	face(o, x, x + wd, f, z0, z1, '#376f9f')
	var mid = z0 + (z1 - z0) * .6
	face(o, x, x + wd, f, mid, z1, '#6fa6cc')
	p.line([pt(o, x + wd / 2, f, z0), pt(o, x + wd / 2, f, z1)], '#fffaf0', .6)

func _front_plain(o, a: float, b: float, f: float, floors: int, fh: float) -> void:
	var w = b - a
	var cols: int = max(2, int(w / 12))
	for j in floors:
		var z = 5 + j * fh
		for i in cols:
			var x = a + 4 + i * (w - 6) / cols
			_window(o, x, (w - 6) / cols - 4.5, f, z + 2, z + 11)
		face(o, a, b, f, z - 2.5, z - 1, '#ffffffcc')

## open walkway in front of the classrooms: dark gallery, doors and windows, white railing, columns
func _front_corridor(o, a: float, b: float, f: float, floors: int, fh: float, wall: String) -> void:
	var w = b - a
	var bays: int = max(2, int(w / 24))
	var bw = w / bays
	for j in floors:
		var z = 4 + j * fh
		face(o, a + 2, b - 2, f, z, z + fh - 3, Color.html(wall).darkened(.34))
		for i in bays:
			var x = a + i * bw
			face(o, x + 4, x + 9, f, z, z + 11, '#8a5a38')
			face(o, x + 12, x + bw - 3, f, z + 4.5, z + 10.5, '#7fb2d4')
			p.line([pt(o, x + 12 + (bw - 15) / 2, f, z + 4.5), pt(o, x + 12 + (bw - 15) / 2, f, z + 10.5)], '#e8f2ff', .6)
		# railing
		var n = int(w / 6)
		for i in n:
			var x = a + 3 + i * (w - 6) / n
			face(o, x, x + 1.2, f, z, z + 5, '#e9edf2')
		face(o, a, b, f, z + 4.6, z + 6, '#ffffff')
		face(o, a, b, f, z - 2.6, z, '#ded6c6')
	for i in bays + 1:
		var x = clamp(a + i * bw, a + 1.5, b - 1.5)
		face(o, x - 1.5, x + 1.5, f, 0, floors * fh + 3, wall)

## tall arched windows with green shutters
func _front_thai(o, a: float, b: float, f: float, floors: int, fh: float) -> void:
	var w = b - a
	var cols: int = max(2, int(w / 17))
	var cw = (w - 6) / cols
	for j in floors:
		var z = 5 + j * fh
		for i in cols:
			var x = a + 3 + i * cw + cw * .28
			var wd = cw * .44
			face(o, x - 2.8, x - .6, f, z + 1, z + 10, '#4d7a5a')
			face(o, x + wd + .6, x + wd + 2.8, f, z + 1, z + 10, '#4d7a5a')
			face(o, x, x + wd, f, z + 1, z + 10, '#2f5b78')
			p.tri([pt(o, x - .6, f, z + 10), pt(o, x + wd / 2, f, z + 13.5), pt(o, x + wd + .6, f, z + 10)], '#fffaf0')
			p.line([pt(o, x + wd / 2, f, z + 1), pt(o, x + wd / 2, f, z + 10)], '#fffaf0', .6)
		face(o, a, b, f, z - 2.5, z - 1, '#c98a5a')

## big two-storey windows between pillars
func _front_hall(o, a: float, b: float, f: float, h: float, wall: String) -> void:
	var w = b - a
	var cols: int = max(2, int(w / 22))
	var cw = w / cols
	for i in cols:
		var x = a + i * cw
		_window(o, x + 6, cw - 10, f, 8, h - 9)
		p.line([pt(o, x + 6, f, (h - 1) / 2), pt(o, x + cw - 4, f, (h - 1) / 2)], '#fffaf0', .7)
	for i in cols + 1:
		var x = clamp(a + i * cw, a + 2.5, b - 2.5)
		face(o, x - 2.5, x + 2.5, f, 0, h - 3, Color.html(wall).lightened(.35))
		face(o, x + 1, x + 2.5, f, 0, h - 3, '#00000018')

func _door(o, f: float, roof: String, style: String) -> void:
	var dw = 9.0 if style == 'hall' else 6.5
	# steps
	poly([pt(o, -dw - 4, f), pt(o, dw + 4, f), pt(o, dw + 4, f + 6), pt(o, -dw - 4, f + 6)], '#c9c0b2')
	p.line([pt(o, -dw - 4, f + 3), pt(o, dw + 4, f + 3)], '#a89f92', 1.0)
	face(o, -dw, dw, f, 0, 17, '#fffaf0')
	face(o, -dw + 1.2, dw - 1.2, f, 0, 15.8, '#5e3820')
	p.line([pt(o, 0, f), pt(o, 0, f, 15.8)], '#c9a06a', .7)
	p.oval(pt(o, -1.8, f, 7).x, pt(o, -1.8, f, 7).y, .8, .8, '#ffd23f')
	p.oval(pt(o, 1.8, f, 7).x, pt(o, 1.8, f, 7).y, .8, .8, '#ffd23f')
	# awning
	poly([pt(o, -dw - 4, f, 19), pt(o, dw + 4, f, 19), pt(o, dw + 6, f + 5, 16), pt(o, -dw - 2, f + 5, 16)], shade(roof, 14), '#fff6')

func _roof(o, w: float, d: float, h: float, rh: float, roof: String) -> void:
	var a = -w / 2; var b = w / 2; var e = -d / 2; var f = d / 2
	var off = 4.0
	var ii: float = min(w * .2, d * .6)
	var r1 = pt(o, a + ii, 0, h + rh); var r2 = pt(o, b - ii, 0, h + rh)
	var A = pt(o, a - off, f + off, h); var B = pt(o, b + off, f + off, h)
	var C = pt(o, b + off, e - off, h); var E = pt(o, a - off, e - off, h)
	poly([E, C, r2, r1], shade(roof, 22))
	poly([A, E, r1], shade(roof, 5))
	poly([B, C, r2], shade(roof, -38))
	poly([A, B, r2, r1], roof)
	if rh > 0:
		# rows of tiles on the slopes
		var rows = max(2, int(d / 11))
		for k in range(1, rows):
			var t = k / float(rows)
			p.line([A.lerp(r1, t), B.lerp(r2, t)], '#00000024', .8)
			p.line([E.lerp(r1, t), C.lerp(r2, t)], '#00000018', .8)
		var ribs = int(w / 9)
		for k in range(1, ribs):
			var t = k / float(ribs)
			p.line([A.lerp(B, t), r1.lerp(r2, t)], '#ffffff14', .7)
		p.line([r1, r2], shade(roof, 55), 1.8)
		p.line([A, r1], shade(roof, 35), 1.0)
		p.line([B, r2], shade(roof, 35), 1.0)
		p.line([E, r1], shade(roof, 35), 1.0)
		p.line([C, r2], shade(roof, 35), 1.0)
	# eaves
	p.line([A, B], shade(roof, -55), 1.8)
	p.line([B, C], shade(roof, -70), 1.8)

## shrubs along the front wall, leaving the door clear
func _hedge(o, w: float, d: float) -> void:
	var n = int(w / 13)
	for i in n:
		var a = -w / 2 + 7 + i * (w - 14) / max(1, n - 1)
		if absf(a) < 18:
			continue
		var q = pt(o, a, d / 2 + 3)
		bush(q.x, q.y, 3.4 + h2(o.x + i) * 1.4)

func building(o) -> void:
	var w: float = o.w; var d: float = o.d; var h: float = o.h
	match o.type:
		'field':
			for s in [[1.22, '#c4714f'], [1.1, '#d6845f'], [1.04, '#c4714f']]:
				p.save(); p.translate(o.x, o.y); p.rotate(-.13)
				p.round_rect(-w * s[0] / 2, -d * s[0] / 2, w * s[0], d * s[0], 70, s[1])
				p.restore()
			# lane lines on the running track
			for s in [1.19, 1.13]:
				p.save(); p.translate(o.x, o.y); p.rotate(-.13)
				var q = Painter.round_rect_pts(-w * s / 2, -d * s / 2, w * s, d * s, 70)
				q.append(q[0])
				p.line(q, '#ffffff77', 1.0)
				p.restore()
			for i in 10:
				poly([pt(o, -w / 2 + i * w / 10, -d / 2), pt(o, -w / 2 + (i + 1) * w / 10, -d / 2), pt(o, -w / 2 + (i + 1) * w / 10, d / 2), pt(o, -w / 2 + i * w / 10, d / 2)], '#4fa94f' if i % 2 else '#5dbb57')
			# worn grass
			for i in 260:
				var q = pt(o, (h2(i + 11) - .5) * (w - 8), (h2(i + 411) - .5) * (d - 8))
				p.line([q, q + Vector2((h2(i) - .5) * 2, -2.2)], '#3f8f4388' if i % 3 else '#8fd87688', 1.0)
			poly([pt(o, -w / 2 + 6, -d / 2 + 6), pt(o, w / 2 - 6, -d / 2 + 6), pt(o, w / 2 - 6, d / 2 - 6), pt(o, -w / 2 + 6, d / 2 - 6)], null, '#fff')
			p.line([pt(o, 0, -d / 2 + 6), pt(o, 0, d / 2 - 6)], '#fff', 1)
			p.save(); p.translate(o.x, o.y); p.rotate(-.15); p.ellipse_line(0, 0, 32, 20, '#fff', 1); p.restore()
			for s in [-1, 1]:
				poly([pt(o, s * (w / 2 - 6), -28), pt(o, s * (w / 2 - 45), -28), pt(o, s * (w / 2 - 45), 28), pt(o, s * (w / 2 - 6), 28)], null, '#fff')
		'court':
			poly([pt(o, -w / 2, -d / 2), pt(o, w / 2, -d / 2), pt(o, w / 2, d / 2), pt(o, -w / 2, d / 2)], '#3f8fba', '#fff')
			poly([pt(o, -w / 3, -d / 3), pt(o, w / 3, -d / 3), pt(o, w / 3, d / 3), pt(o, -w / 3, d / 3)], '#d9825a', '#fff')
			p.line([pt(o, -w / 2, 0), pt(o, w / 2, 0)], '#fff', 1.0)
		'garden':
			poly([pt(o, -w / 2, -d / 2), pt(o, w / 2, -d / 2), pt(o, w / 2, d / 2), pt(o, -w / 2, d / 2)], '#84c862', '#fff')
			poly([pt(o, -6, -d / 2), pt(o, 6, -d / 2), pt(o, 6, d / 2), pt(o, -6, d / 2)], '#dccba4')
			for i in 8:
				var q = pt(o, (i * 29 % 60) - 30, (i * 17 % 40) - 20)
				flowers(q.x, q.y, i * 7.0)
			tree(o.x - 24, o.y, 9); tree(o.x + 22, o.y + 8, 10, 4)
		'stand':
			for i in 5:
				poly([pt(o, -w / 2, -d / 2 + i * 8, 22 - i * 4), pt(o, w / 2, -d / 2 + i * 8, 22 - i * 4), pt(o, w / 2, -d / 2 + i * 8 + 8, 22 - i * 4), pt(o, -w / 2, -d / 2 + i * 8 + 8, 22 - i * 4)], '#3a74b8' if i % 2 else '#e8ecf2', '#8aa')
				face(o, -w / 2, w / 2, -d / 2 + i * 8 + 8, 18 - i * 4, 22 - i * 4, '#00000033')
		'monument':
			for k in 3:
				var s = 1.5 - k * .22
				poly([pt(o, -w * s / 2, -d * s / 2, k * 2), pt(o, w * s / 2, -d * s / 2, k * 2), pt(o, w * s / 2, d * s / 2, k * 2), pt(o, -w * s / 2, d * s / 2, k * 2)], '#b9b2a6' if k % 2 else '#d6cfc2', '#8887')
			block(o, w * .7, d * .7, h, '#d8dde6', '#f1ede2', 0)
			var q = pt(o, 0, 0, h)
			p.tri([[q.x - 4, q.y], [q.x - 2, q.y - 18], [q.x + 2, q.y - 18], [q.x + 4, q.y]], '#d6a52e')
			p.glow(q.x, q.y - 23, 14, '#bff6ff', .7)
			p.tri([[q.x, q.y - 31], [q.x + 6, q.y - 23], [q.x, q.y - 15], [q.x - 6, q.y - 23]], '#7fe4f5')
			p.tri([[q.x, q.y - 31], [q.x, q.y - 15], [q.x - 6, q.y - 23]], '#d4fbff')
		_:
			var roof: String = ROOF[o.type]
			if o.type == 'houses':
				for i in 3:
					var q = pt(o, (i - 1) * w / 3, 0) if w > d else pt(o, 0, (i - 1) * d / 3)
					block(q, w / 3 - 7 if w > d else w, d if w > d else d / 3 - 7, h, ['#5d7399', '#8a6a8f', '#6f8a5c'][i], '#f6ead2', 11)
				return
			if o.type == 'main':
				block(o, w, d * .65, h, roof, '#f7e6bd', 20, 'corridor')
				for s in [-1, 1]:
					block(pt(o, s * (w / 2 - 18), 22), 36, 50, h, roof, '#f7e6bd', 16, 'thai')
				block(pt(o, 0, 24), 34, 24, h + 6, roof, '#fcf0d4', 18, 'thai')
				p.line([Vector2(o.x + 18, o.y + 55), Vector2(o.x + 18, o.y - 15)], '#667', 1.6)
				var flag = ['#d33', '#fff', '#2a3f9d', '#fff', '#d33']
				for i in 5:
					p.rect(o.x + 19, o.y - 15 + i * 3, 20, 3, flag[i])
				return
			# each building gets its own wall colour, so neighbours do not look like copies
			var wall: String = ['#f4e4c1', '#eef0e6', '#f2dcc8', '#e2ecdd', '#f6edc4', '#e6e4ee'][int(o.id) % 6]
			if o.type == 'long':
				roof = ['#41699f', '#a95547', '#4a7f6a', '#7a5f96'][int(o.id) % 4]
			var style: String = {long = 'corridor', tall = 'corridor', thai = 'thai', hall = 'hall'}.get(o.type, 'plain')
			if w < 70 and style == 'corridor':
				style = 'plain'
			block(o, w, d, h, roof, wall, 14 if o.type == 'hall' else 18, style)
			if o.type == 'tower':
				block(pt(o, 0, 20, h + 8), 22, 18, 26, '#a84a3e', '#fcf0d4', 22, 'thai')
				return
			if w > 60:
				_hedge(o, w, d)

func road(a: Vector2, b: Vector2, w: float) -> void:
	var n = (b - a).normalized().orthogonal()
	p.line([a, b], '#cfc5ae', w + 12)
	p.line([a, b], '#efe8d6', w + 8)
	p.line([a, b], '#596477', w)
	var len_: float = a.distance_to(b)
	for i in int(len_ / 4): # asphalt grain
		var q = a.lerp(b, h2(i + w) ) + n * (h2(i * 3 + 1) - .5) * (w - 4)
		p.oval(q.x, q.y, 1.1, .8, '#ffffff1c' if i % 2 else '#00000026')
	for s in [-1, 1]:
		p.line([a + n * s * (w / 2 - 2.5), b + n * s * (w / 2 - 2.5)], '#ffffff55', 1.0)
	var cnt = int(len_ / 22)
	for i in cnt:
		var t0 = i / float(cnt)
		var t1 = t0 + 12.0 / len_
		p.line([a.lerp(b, t0), a.lerp(b, t1)], '#ffe08acc', 1.6)

## paving: blocks of slightly different stone with joints, clipped to the yard
func _pave(shape: PackedVector2Array) -> void:
	p.tri(shape, '#ddcba3')
	var o = Vector2(288, 262)
	for j in range(-16, 40):
		for i in range(-14, 46):
			var q = o + U * (i * 32.0) + V * (j * 26.0)
			var mid = q + U * 16 + V * 13
			var r = h2(i * 57 + j * 131)
			if r > .62 or r < .18:
				if Geometry2D.is_point_in_polygon(mid, shape):
					p.tri([q + U * 1 + V * 1, q + U * 31 + V * 1, q + U * 31 + V * 25, q + U * 1 + V * 25], '#e8d9b4' if r > .62 else '#d0bb91')
	for j in range(-16, 40):
		var q = o + V * (j * 26.0)
		for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([q - U * 500, q + U * 1500]), shape):
			p.line(seg, '#a8946c66', 1.0)
	for i in range(-14, 46):
		var q = o + U * (i * 32.0)
		for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([q - V * 500, q + V * 900]), shape):
			p.line(seg, '#a8946c44', 1.0)
	# kerb
	var edge = shape.duplicate()
	edge.append(edge[0])
	p.line(edge, '#b7a47c', 4.0)
	p.line(edge, '#f4ecd8', 1.8)

## is there room for decoration here? (not under or against a building, not on a road or gate)
func _open_ground(q: Vector2, margin: float) -> bool:
	for o in Data.places():
		if Nav.in_foot(o, q.x, q.y, 60.0 if o.type == 'field' else margin):
			return false
	for r in ROADS:
		if Geometry2D.get_closest_point_to_segment(q, r[0], r[1]).distance_to(q) < r[2] / 2.0 + 12:
			return false
	for g in Data.GATES:
		if q.distance_to(Vector2(g[1], g[2])) < 40:
			return false
	return true

func _decorate(yard: PackedVector2Array, yard_w: PackedVector2Array) -> void:
	var n = 0
	for gy in range(50, 640, 38):
		for gx in range(20, 1520, 52):
			n += 1
			var q = Vector2(gx + (h2(n) - .5) * 30, gy + (h2(n + 500) - .5) * 22)
			var paved = Geometry2D.is_point_in_polygon(q, yard) or Geometry2D.is_point_in_polygon(q, yard_w)
			var r = h2(n + 900)
			if not _open_ground(q, 16):
				continue
			if paved:
				if r < .10:
					_planter(q.x, q.y, n)
				elif r < .16:
					_bench(q.x, q.y)
				elif r < .19: # drain cover
					p.oval(q.x, q.y, 6, 4, '#8f8677')
					for k in [-3, 0, 3]:
						p.line([[q.x + k, q.y - 2.5], [q.x + k, q.y + 2.5]], '#5f594f', 1.0)
				elif r < .32: # fallen leaves
					for k in 6:
						var l = q + Vector2((h2(n + k) - .5) * 22, (h2(n + k + 40) - .5) * 12)
						p.oval(l.x, l.y, 1.8, 1.0, ['#c9a23a', '#a8742f', '#8fa845'][k % 3])
			else:
				if r < .16:
					bush(q.x, q.y, 5 + h2(n + 7) * 3)
				elif r < .34:
					flowers(q.x, q.y, n)
				elif r < .37: # rock
					p.oval(q.x + 1, q.y + 1, 6, 3, '#0002')
					p.oval(q.x, q.y - 1, 5.5, 3.5, '#a8a99c')
					p.oval(q.x - 1.5, q.y - 2, 2.5, 1.4, '#c9cabc')

func _draw_base() -> void:
	# soft vertical grass gradient
	var top = Color.html('#a9d88c'); var bot = Color.html('#84c570')
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(Data.WW, 0), Vector2(Data.WW, Data.WH), Vector2(0, Data.WH)]),
		PackedColorArray([top, top, bot, bot]))
	# patches of lighter and darker grass, then blades
	for i in 220:
		p.oval(h2(i + 7000) * Data.WW, h2(i + 8000) * Data.WH, 14 + h2(i) * 30, 7 + h2(i + 1) * 14, '#5fa8551c' if i % 2 else '#d2f09a22')
	for i in 1500:
		var x = h2(i) * Data.WW; var y = h2(i + 3000) * Data.WH
		var c = '#5c9e4e' if i % 3 else '#c4e894'
		p.line([[x - 2, y - 2.5], [x, y]], c, 1.0)
		p.line([[x + 1.8, y - 3], [x, y]], c, 1.0)
	for r in ROADS:
		road(r[0], r[1], r[2])
	var yard = Painter.pv(YARD)
	var yard_w = Painter.pv(YARD_W)
	_pave(yard)
	_pave(yard_w)
	_decorate(yard, yard_w)
	for i in 42:
		tree(40 + i * 37 + (i % 3) * 8, 655 - i * 5.9 + (i % 2) * 8, 10 + i % 3 * 2, i)
	for i in 24:
		tree(18 + (i * 67 % 200), 30 + (i * 43 % 230), 11 + i % 4, i)
	for i in 20:
		tree(1050 + (i * 83 % 470), 18 + i % 4 * 14 + max(0, i * 83 % 470 - 200) * .35, 11 + i % 3 * 2, i)
	for i in 18:
		tree(660 + i * 30, 565 - i * 5 - (i % 2) * 3, 6, i)
	for o in _sorted():
		building(o)
	for g in Data.GATES:
		var x: float = g[1]; var y: float = g[2]
		for px in [x - 17, x + 11]:
			p.rect(px, y - 18, 6, 20, '#f1ede2'); p.rect(px + 4, y - 18, 2, 20, '#00000022'); p.rect(px - 1.5, y - 22, 9, 4.5, '#b95645')
		p.round_rect(x - 26, y - 1, 52, 19, 9, '#ffd23f')
		p.round_rect(x - 25, y, 50, 17, 8, '#0d4a9c')
		p.text('ประตู %d' % g[0], x, y + 13, 13, '#fff')
	for r in [['ถนนเนตรแก้ว', 900, 528, -.16], ['ถนนหูกวาง', 420, 66, -.165], ['ถนนพิกุล', 100, 474, -.17]]:
		p.save(); p.translate(r[1], r[2]); p.rotate(r[3]); p.text(r[0], 0, 0, 14, '#fff', '#2a3346', 2.0); p.restore()

## buildings back to front
func _sorted() -> Array:
	var list = Data.places().duplicate()
	list.sort_custom(func(a, b): return (-999.0 if a.type == 'field' else a.y) < (-999.0 if b.type == 'field' else b.y))
	return list

# ---------- inside a building ----------
func _floor(R: Rect2, th: Array) -> void:
	var x = R.position.x; var y = R.position.y; var w = R.size.x; var h = R.size.y
	var c0 = Color.html(th[0]); var c1 = Color.html(th[1])
	match dun_theme:
		'lab': # square tiles with grout
			for j in int(h / 16):
				for i in int(w / 16):
					p.rect(x + i * 16, y + j * 16, 16.4, 16.4, c0.lerp(c1, h2(i * 31 + j * 77)))
			for j in int(h / 16) + 1:
				p.rect(x, y + j * 16 - .5, w, 1, '#ffffff88')
			for i in int(w / 16) + 1:
				p.rect(x + i * 16 - .5, y, 1, h, '#ffffff88')
		'tower': # big stone blocks, some with a glowing crack
			for j in int(h / 24):
				var shift = 16.0 if j % 2 else 0.0
				for i in int(w / 32) + 1:
					var bx = x + i * 32 - shift
					var l: float = max(bx, x); var r: float = min(bx + 32, x + w)
					if r <= l:
						continue
					p.rect(l, y + j * 24, r - l, 24, c1.darkened(.35))
					p.rect(l + 1, y + j * 24 + 1, max(0, r - l - 2), 22, c0.lerp(c1, h2(i * 13 + j * 41)))
					if h2(i * 7 + j * 19) > .9 and r - l > 28:
						p.line([[l + 6, y + j * 24 + 6], [l + 13, y + j * 24 + 11], [l + 11, y + j * 24 + 16], [l + 21, y + j * 24 + 19]], '#6ff0ffaa', 1.0)
		_: # wooden planks
			for j in int(h / 9) + 1:
				var yy = y + j * 9
				var hh: float = min(9.0, y + h - yy)
				if hh <= 0:
					break
				var bx = x - h2(j * 3) * 50
				var i = 0
				while bx < x + w:
					var ln = 34 + h2(j * 17 + i) * 34
					var l: float = max(bx, x); var r: float = min(bx + ln, x + w)
					if r > l:
						p.rect(l, yy, r - l, hh, c0.lerp(c1.darkened(.07), h2(j * 29 + i * 5)))
						p.rect(r - .8, yy, .8, hh, '#00000030')
					bx += ln
					i += 1
				p.rect(x, yy, w, .8, '#00000028')

func _draw_inside() -> void:
	var R = Data.IN_RECT
	var x = R.position.x; var y = R.position.y; var w = R.size.x; var h = R.size.y
	var th: Array = Data.THEME[dun_theme]
	p.rect(0, 0, Data.WW, Data.WH, '#0b1030')
	_floor(R, th)
	# carpet runner with a trimmed edge
	p.rect(x + 8, y + 152, w - 16, 32, '#9c3038aa')
	p.rect(x + 8, y + 155, w - 16, 1.5, '#ffd27acc'); p.rect(x + 8, y + 179.5, w - 16, 1.5, '#ffd27acc')
	for i in int((w - 30) / 22):
		var cx = x + 20 + i * 22
		p.tri([[cx - 4, y + 168], [cx, y + 163], [cx + 4, y + 168], [cx, y + 173]], '#ffd27a44')
	# scuffs and loose paper
	for i in 70:
		var q = Vector2(x + 10 + h2(i + 31) * (w - 20), y + 20 + h2(i + 131) * (h - 30))
		if i % 5 == 0 and dun_theme != 'tower':
			p.save(); p.translate(q.x, q.y); p.rotate(h2(i) * 3); p.rect(-3, -2, 6, 4.5, '#ffffffbb'); p.rect(-2, -.8, 4, .7, '#6678'); p.restore()
		else:
			p.oval(q.x, q.y, 2 + h2(i) * 5, 1 + h2(i + 2) * 2, '#00000014')
	# shade along the edges of the room
	p.grad_rect(x, y, w, 26, '#00000055', '#00000000')
	p.grad_rect(x, y + h - 20, w, 20, '#00000000', '#00000040')
	# blackboards
	for i in 3:
		var bx = x + 52 + i * 176
		p.rect(bx - 2, y + 1, 76, 15, '#a8743f')
		p.rect(bx, y + 2.5, 72, 11, '#1f5c46')
		p.rect(bx + 8, y + 6, 34, 1, '#fff9'); p.rect(bx + 10, y + 9, 22, 1, '#fff9')
		p.rect(bx + 56, y + 13, 7, 1.5, '#fff')
	# walls have height: a light top and a darker front face
	var wall_col = Color.html(th[2])
	var list = walls.duplicate()
	list.sort_custom(func(a, b): return a[1] < b[1])
	for r in list:
		if r[2] <= 0 or r[3] <= 0:
			continue
		p.rect(r[0] + 4, r[1] + 4, r[2], r[3], '#00000038')
		p.rect(r[0], r[1] - 7, r[2], r[3] + 7, wall_col.darkened(.22))
		p.rect(r[0], r[1] - 7, r[2], r[3], wall_col.lightened(.16))
		p.rect(r[0], r[1] - 7, r[2], 1.5, '#ffffff66')
		p.rect(r[0], r[1] + r[3] - 7, r[2], 1.2, '#00000040')
	var lib = ['#d9483b', '#3b82d9', '#e3b23c', '#4caf6d']
	var wood = Color.html(th[3])
	for r in props:
		var a: float = r[0]; var b: float = r[1]; var cw: float = r[2]; var e: float = r[3]
		p.oval(a + cw / 2 + 2, b + e + 1, cw * .65, 4, '#00000030')
		if dun_theme == 'lib': # a bookshelf with two rows of books
			p.rect(a, b - 10, cw, e + 10, wood)
			p.rect(a, b - 10, cw, 2, '#ffffff55')
			for row in 2:
				for k in int((cw - 2) / 3.4):
					var tall = 5 + h2(a + k + row * 7) * 2
					p.rect(a + 1 + k * 3.4, b - 1 + row * 8 - tall, 2.8, tall, lib[int(h2(a * 3 + k + row) * 3.99)])
				p.rect(a, b - 1 + row * 8, cw, 1.2, wood.lightened(.25))
			continue
		# legs, then the top
		p.rect(a + 1, b - 2, 2, e + 2, wood.darkened(.45)); p.rect(a + cw - 3, b - 2, 2, e + 2, wood.darkened(.45))
		p.rect(a, b - 5, cw, e, wood)
		p.rect(a, b - 5, cw, 1.5, '#ffffff77')
		p.rect(a, b - 5 + e, cw, 2.5, wood.darkened(.28))
		if dun_theme == 'lab':
			var fx = a + cw * .35
			var liquid: String = ['#34e0a1', '#ff7ab8'][int(a / 8) % 2]
			p.tri([[fx - 3.5, b - 2], [fx - 1, b - 7], [fx - 1, b - 10], [fx + 1, b - 10], [fx + 1, b - 7], [fx + 3.5, b - 2]], '#ffffffcc')
			p.tri([[fx - 3.5, b - 2], [fx - 2, b - 5], [fx + 2, b - 5], [fx + 3.5, b - 2]], liquid)
			p.glow(fx, b - 5, 8, liquid, .5)
		elif dun_theme == 'tower':
			p.glow(a + cw / 2, b - 6, 10, '#6ff0ff', .5)
			p.tri([[a + cw / 2, b - 12], [a + cw / 2 + 3, b - 6], [a + cw / 2, b - 2], [a + cw / 2 - 3, b - 6]], '#9ff8ff')
		else:
			p.rect(a + 4, b - 3.5, 7, 4.5, '#fff'); p.rect(a + 5, b - 2, 4, .7, '#6678')
			p.rect(a + cw - 8, b - 3, 5, 1.2, '#e3b23c')
			# chair
			p.rect(a + cw / 2 - 5, b + e + 1, 10, 4, wood.darkened(.15))
			p.rect(a + cw / 2 - 4, b + e + 5, 1.6, 3, '#334'); p.rect(a + cw / 2 + 2.4, b + e + 5, 1.6, 3, '#334')
