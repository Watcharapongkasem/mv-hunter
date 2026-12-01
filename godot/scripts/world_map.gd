class_name WorldMap
extends Node2D
## Draws the school grounds (outdoors) or the current floor of a building (indoors).
## The drawing is static, so Godot keeps it on the GPU and _draw only runs when the map changes.

const U := Vector2(1, -.16)
const V := Vector2(.24, .72)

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

func show_outdoors() -> void:
	indoor = false
	queue_redraw()

func show_floor(theme: String, w: Array, pr: Array) -> void:
	indoor = true
	dun_theme = theme
	walls = w
	props = pr
	queue_redraw()

## set for a copy of ONE building drawn over the characters (see "xray" in main.gd)
var only = {}

func _draw() -> void:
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

func tree(x: float, y: float, r: float) -> void:
	p.oval(x + 5, y + 2, r, r * .45, '#0002')
	p.rect(x - 1.5, y - r, 3, r, '#7a5230')
	for cc in [['#2f8f4a', 0, 0, 1.0], ['#47ad57', -3, -3, .72], ['#7ccf63', -4, -6, .36]]:
		p.oval(x + cc[1], y - r - 4 + cc[2], r * cc[3], r * cc[3], cc[0])

func block(o, w: float, d: float, h: float, roof: String, wall: String, rh: float) -> void:
	var a = -w / 2; var b = w / 2; var e = -d / 2; var f = d / 2
	poly([pt(o, a, f), pt(o, b, f), pt(o, b + 26, f + 8), pt(o, b + 20, e), pt(o, b, e)], '#17335c26')
	poly([pt(o, a, f), pt(o, b, f), pt(o, b, f, h), pt(o, a, f, h)], wall, '#7d8ea866')
	poly([pt(o, b, f), pt(o, b, e), pt(o, b, e, h), pt(o, b, f, h)], '#cdbf9f', '#7d8ea866')
	var floors: int = max(1, int(h / 18))
	var cols: int = max(2, int(w / 10))
	for j in floors:
		var z = 5 + j * (h - 4) / floors
		for i in cols:
			var x = a + 4 + i * (w - 6) / cols
			var wd = (w - 6) / cols - 3.5
			poly([pt(o, x, f, z + 1), pt(o, x + wd, f, z + 1), pt(o, x + wd, f, z + 11), pt(o, x, f, z + 11)], '#3c79b8')
			# glass highlight: a lighter top half makes windows read as glass
			poly([pt(o, x, f, z + 7), pt(o, x + wd, f, z + 7), pt(o, x + wd, f, z + 11), pt(o, x, f, z + 11)], '#6aa6dd')
			p.line([pt(o, x + wd / 2, f, z + 1), pt(o, x + wd / 2, f, z + 11)], '#dcecff', .6)
		poly([pt(o, a, f, z - 2.5), pt(o, b, f, z - 2.5), pt(o, b, f, z - 1), pt(o, a, f, z - 1)], '#fff')
	if w > 24:
		poly([pt(o, -6, f), pt(o, 6, f), pt(o, 6, f, 17), pt(o, -6, f, 17)], '#6b3f22', '#fff')
		poly([pt(o, -10, f, 18), pt(o, 10, f, 18), pt(o, 12, f + 5, 15), pt(o, -8, f + 5, 15)], shade(roof, 10), '#fff8')
	var off = 4.0
	var ii: float = min(w * .2, d * .6)
	var r1 = pt(o, a + ii, 0, h + rh); var r2 = pt(o, b - ii, 0, h + rh)
	var A = pt(o, a - off, f + off, h); var B = pt(o, b + off, f + off, h)
	var C = pt(o, b + off, e - off, h); var E = pt(o, a - off, e - off, h)
	poly([E, C, r2, r1], shade(roof, 25), '#fff5')
	poly([A, E, r1], shade(roof, 5), '#fff5')
	poly([B, C, r2], shade(roof, -40), '#fff5')
	poly([A, B, r2, r1], roof, '#fff6')

func building(o) -> void:
	var w: float = o.w; var d: float = o.d; var h: float = o.h
	match o.type:
		'field':
			for s in [[1.22, '#d9825a'], [1.1, '#e89a70']]:
				p.save(); p.translate(o.x, o.y); p.rotate(-.13)
				p.round_rect(-w * s[0] / 2, -d * s[0] / 2, w * s[0], d * s[0], 70, s[1])
				p.restore()
			for i in 8:
				poly([pt(o, -w / 2 + i * w / 8, -d / 2), pt(o, -w / 2 + (i + 1) * w / 8, -d / 2), pt(o, -w / 2 + (i + 1) * w / 8, d / 2), pt(o, -w / 2 + i * w / 8, d / 2)], '#55b957' if i % 2 else '#66c862')
			poly([pt(o, -w / 2 + 6, -d / 2 + 6), pt(o, w / 2 - 6, -d / 2 + 6), pt(o, w / 2 - 6, d / 2 - 6), pt(o, -w / 2 + 6, d / 2 - 6)], null, '#fff')
			p.line([pt(o, 0, -d / 2 + 6), pt(o, 0, d / 2 - 6)], '#fff', 1)
			p.save(); p.translate(o.x, o.y); p.rotate(-.15); p.ellipse_line(0, 0, 32, 20, '#fff', 1); p.restore()
			for s in [-1, 1]:
				poly([pt(o, s * (w / 2 - 6), -28), pt(o, s * (w / 2 - 45), -28), pt(o, s * (w / 2 - 45), 28), pt(o, s * (w / 2 - 6), 28)], null, '#fff')
		'court':
			poly([pt(o, -w / 2, -d / 2), pt(o, w / 2, -d / 2), pt(o, w / 2, d / 2), pt(o, -w / 2, d / 2)], '#3f9ac9', '#fff')
			poly([pt(o, -w / 3, -d / 3), pt(o, w / 3, -d / 3), pt(o, w / 3, d / 3), pt(o, -w / 3, d / 3)], '#e9895b', '#fff')
		'garden':
			poly([pt(o, -w / 2, -d / 2), pt(o, w / 2, -d / 2), pt(o, w / 2, d / 2), pt(o, -w / 2, d / 2)], '#8fd36b', '#fff')
			for i in 14:
				var q = pt(o, (i * 29 % 60) - 30, (i * 17 % 40) - 20)
				p.oval(q.x, q.y, 2.6, 2.6, ['#ff6f91', '#ffd23f', '#fff'][i % 3])
			tree(o.x - 24, o.y, 9); tree(o.x + 22, o.y + 8, 10)
		'stand':
			for i in 5:
				poly([pt(o, -w / 2, -d / 2 + i * 8, 22 - i * 4), pt(o, w / 2, -d / 2 + i * 8, 22 - i * 4), pt(o, w / 2, -d / 2 + i * 8 + 8, 22 - i * 4), pt(o, -w / 2, -d / 2 + i * 8 + 8, 22 - i * 4)], '#2e74c9' if i % 2 else '#f5f8ff', '#8aa')
		'monument':
			block(o, w, d, h, '#d8dde6', '#f4f1e8', 0)
			var q = pt(o, 0, 0, h)
			p.rect(q.x - 3, q.y - 18, 6, 18, '#e2b53a')
			p.oval(q.x, q.y - 22, 5, 5, '#e2b53a')
		_:
			var roof: String = {main = '#c8503c', thai = '#b8443a', long = '#2f6fc0', tall = '#b94b3b', tower = '#a83f33', hall = '#d96b3f', house = '#2c8c8a', houses = '#5b77a8'}[o.type]
			if o.type == 'houses':
				for i in 3:
					var q = pt(o, (i - 1) * w / 3, 0) if w > d else pt(o, 0, (i - 1) * d / 3)
					block(q, w / 3 - 7 if w > d else w, d if w > d else d / 3 - 7, h, roof, '#fff3da', 9)
				return
			if o.type == 'main':
				block(o, w, d * .65, h, roof, '#fff0c9', 20)
				for s in [-1, 1]:
					block(pt(o, s * (w / 2 - 18), 22), 36, 50, h, roof, '#fff0c9', 16)
				block(pt(o, 0, 24), 34, 24, h + 6, roof, '#fff7e0', 18)
				p.line([Vector2(o.x + 18, o.y + 55), Vector2(o.x + 18, o.y - 15)], '#667', 1)
				var flag = ['#d33', '#fff', '#2a3f9d', '#fff', '#d33']
				for i in 5:
					p.rect(o.x + 19, o.y - 15 + i * 3, 20, 3, flag[i])
				return
			block(o, w, d, h, roof, '#fbf6ea' if o.type == 'tall' else '#fff0cf', 14 if o.type == 'hall' else 18)
			if o.type == 'tower':
				block(pt(o, 0, 20, h + 8), 22, 18, 26, '#b8443a', '#fff7e0', 22)

func road(a: Vector2, b: Vector2, w: float) -> void:
	p.line([a, b], '#e8e2d2', w + 10)
	p.line([a, b], '#66748a', w)
	var n = int(a.distance_to(b) / 22)
	for i in n:
		var t0 = i / float(n)
		var t1 = t0 + 12.0 / a.distance_to(b)
		p.line([a.lerp(b, t0), a.lerp(b, t1)], '#fff9', 1.5)

func _draw_base() -> void:
	# soft vertical grass gradient
	var top = Color.html('#bfe6a8'); var bot = Color.html('#98d487')
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(Data.WW, 0), Vector2(Data.WW, Data.WH), Vector2(0, Data.WH)]),
		PackedColorArray([top, top, bot, bot]))
	# grass texture: little darker tufts so the ground is not flat
	for i in 900:
		var x = Data.hsh(i) * Data.WW; var y = Data.hsh(i + 3000) * Data.WH
		p.oval(x, y, 2 + Data.hsh(i + 7) * 3, 1 + Data.hsh(i + 11), '#7fbf6a40' if i % 3 else '#e6ffd040')
	road(Vector2(-20, 140), Vector2(1000, -30), 30)
	road(Vector2(-20, 668), Vector2(1560, 415), 44)
	road(Vector2(250, -20), Vector2(268, 700), 28)
	road(Vector2(-20, 490), Vector2(255, 445), 24)
	poly([[288, 262], [1180, 45], [1505, 215], [1512, 405], [292, 622]], '#e9dfc6', '#fff')
	poly([[25, 342], [236, 305], [242, 432], [70, 462]], '#e9dfc6', '#fff')
	# paving tiles on the school yard
	for i in 260:
		var x = 300 + Data.hsh(i + 50) * 1200; var y = 60 + Data.hsh(i + 90) * 560
		if Geometry2D.is_point_in_polygon(Vector2(x, y), PackedVector2Array([Vector2(288, 262), Vector2(1180, 45), Vector2(1505, 215), Vector2(1512, 405), Vector2(292, 622)])):
			p.oval(x, y, 5, 2, '#d8ccad55')
	for i in 42:
		tree(40 + i * 37 + (i % 3) * 8, 655 - i * 5.9 + (i % 2) * 8, 10 + i % 3 * 2)
	for i in 24:
		tree(18 + (i * 67 % 200), 30 + (i * 43 % 230), 11 + i % 4)
	for i in 20:
		tree(1050 + (i * 83 % 470), 18 + i % 4 * 14 + max(0, i * 83 % 470 - 200) * .35, 11 + i % 3 * 2)
	for i in 18:
		tree(660 + i * 30, 565 - i * 5 - (i % 2) * 3, 6)
	for o in _sorted():
		building(o)
	for g in Data.GATES:
		var x: float = g[1]; var y: float = g[2]
		p.rect(x - 17, y - 18, 6, 20, '#fff'); p.rect(x + 11, y - 18, 6, 20, '#fff')
		p.round_rect(x - 25, y, 50, 17, 8, '#0d4a9c')
		p.text('ประตู %d' % g[0], x, y + 13, 13, '#fff')
	for r in [['ถนนเนตรแก้ว', 900, 528, -.16], ['ถนนหูกวาง', 420, 66, -.165], ['ถนนพิกุล', 100, 474, -.17]]:
		p.save(); p.translate(r[1], r[2]); p.rotate(r[3]); p.text(r[0], 0, 0, 14, '#fff'); p.restore()

## buildings back to front
func _sorted() -> Array:
	var list = Data.places().duplicate()
	list.sort_custom(func(a, b): return (-999.0 if a.type == 'field' else a.y) < (-999.0 if b.type == 'field' else b.y))
	return list

# ---------- inside a building ----------
func _draw_inside() -> void:
	var R = Data.IN_RECT
	var x = R.position.x; var y = R.position.y; var w = R.size.x; var h = R.size.y
	var th: Array = Data.THEME[dun_theme]
	p.rect(0, 0, Data.WW, Data.WH, '#0b1030')
	for j in int(h / 16):
		for i in int(w / 16):
			p.rect(x + i * 16, y + j * 16, 16.4, 16.4, th[(i + j) % 2])
	p.rect(x + 8, y + 152, w - 16, 32, '#b8404044')
	for i in 3:
		p.rect(x + 52 + i * 176, y + 2, 72, 11, '#1f5c46')
		p.rect(x + 60 + i * 176, y + 6, 34, 1, '#fff9'); p.rect(x + 62 + i * 176, y + 9, 22, 1, '#fff9')
	for r in walls:
		p.rect(r[0] + 3, r[1] + 3, r[2], r[3], '#0003')
		if r[2] > 0 and r[3] > 0:
			p.rect(r[0], r[1], r[2], r[3], th[2]); p.rect(r[0], r[1], r[2], 2, '#ffffff55')
	var lib = ['#d9483b', '#3b82d9', '#e3b23c', '#4caf6d']
	for r in props:
		var a: float = r[0]; var b: float = r[1]; var cw: float = r[2]; var e: float = r[3]
		p.rect(a + 2, b + 3, cw, e, '#0003'); p.rect(a, b - 5, cw, e + 5, th[3]); p.rect(a, b - 5, cw, 2, '#ffffff66')
		if dun_theme == 'lib':
			for k in int(cw / 4):
				p.rect(a + k * 4 + .5, b, 3, 7, lib[k % 4])
		elif dun_theme == 'lab':
			p.oval(a + cw / 2, b - 6, 2.5, 2.5, ['#34e0a1', '#ff7ab8'][int(a / 8) % 2])
		elif dun_theme != 'tower':
			p.rect(a + 4, b - 4, 6, 4, '#fff'); p.rect(a + 4, b + e + 1, 8, 3, '#334')
