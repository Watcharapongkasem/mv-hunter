class_name ProcScene
## Zones outside the school that have no painted picture yet: drawn from shapes (see Data.SCENES, "style").
## If a jpg exists at the scene's img path it is used instead, so a painting can replace these any time.
## All coordinates are world units (the scene is 672 x 378).

const W := 672.0
const H := 378.0

static func draw(p: Painter, style: String) -> void:
	match style:
		'hill': _hill(p)
		'beach': _beach(p)

static func _r(n: float) -> float:
	return Data.hsh(n)

static func _tree(p: Painter, x: float, y: float, r: float, k := 0) -> void:
	var leaves: Array = [['#2c7f45', '#43a052', '#74c35f'], ['#3a7d3a', '#5a9e44', '#93c45a'], ['#2a7a5c', '#3b9a70', '#66bd8c']][k % 3]
	p.oval(x + 4, y + 2, r * 1.0, r * .4, '#0003')
	p.tri([[x - 2.6, y], [x - 1.4, y - r], [x + 1.4, y - r], [x + 2.6, y]], '#7a5230')
	var cy := y - r - 4
	for q in [[-.62, .22], [.62, .18], [0.0, -.55]]:
		p.oval(x + q[0] * r, cy + q[1] * r, r * .62, r * .6, leaves[0])
	p.oval(x, cy, r * .95, r * .9, leaves[0])
	p.oval(x - 2.5, cy - 2.5, r * .7, r * .66, leaves[1])
	p.oval(x - r * .35, cy - r * .45, r * .36, r * .32, leaves[2])

static func _palm(p: Painter, x: float, y: float, h: float) -> void:
	p.oval(x + 4, y + 2, 14, 4, '#0003')
	p.line([[x, y], [x + 3, y - h * .5], [x + 1, y - h]], '#8a6038', 3.0)
	for a in [-2.6, -2.0, -1.2, -.5, .2, .8]:
		var tip := Vector2(x + 1 + cos(a) * 24, y - h + 4 - sin(a) * 6 + absf(cos(a)) * 8)
		p.line([[x + 1, y - h], [x + 1 + cos(a) * 12, y - h - 7 + absf(cos(a)) * 3], [tip.x, tip.y]], '#2f9a4a', 3.0)

static func _rock(p: Painter, x: float, y: float, r: float, c := '#8d8f93') -> void:
	p.oval(x + 3, y + 2, r * 1.1, r * .4, '#0003')
	p.oval(x, y - r * .3, r, r * .65, c)
	p.oval(x - r * .25, y - r * .5, r * .55, r * .35, Color.html(c).lightened(.25))

# ---------- เขาตังกวน: a hill over the lake with the white pagoda and lighthouse on top ----------
static func _hill(p: Painter) -> void:
	p.grad_rect(0, 0, W, 150, '#9fd2ee', '#e6f4f8') # sky
	for i in 5:
		p.oval(60 + i * 150, 22 + _r(i) * 30, 46, 10, '#ffffffcc')
	# the lake behind, a pale band
	p.rect(0, 92, W, 26, '#7fc0d8')
	p.rect(0, 92, W, 3, '#b8e2ee')
	# the hill: layered, green, with a stone stair running up the middle
	p.tri([[0, 150], [0, 118], [120, 92], [250, 60], [330, 34], [420, 58], [540, 90], [W, 112], [W, 150]], '#3f8f4c')
	p.tri([[0, 150], [60, 112], [200, 84], [330, 40], [470, 78], [610, 104], [W, 120], [W, 150]], '#56a95a')
	p.tri([[200, 150], [300, 90], [330, 46], [372, 90], [470, 150]], '#6dbb66')
	p.tri([[318, 150], [326, 60], [338, 60], [352, 150]], '#d9ccb2') # the stair
	for i in 9:
		p.line([[322 + i * .4, 142 - i * 9.5], [348 - i * 1.4, 142 - i * 9.5]], '#b9ab90', 1.0)
	# the white pagoda (เจดีย์) and the lighthouse on top
	var px := 330.0; var py := 40.0
	p.oval(px, py + 2, 22, 5, '#0003')
	p.tri([[px - 14, py], [px + 14, py], [px + 11, py - 10], [px - 11, py - 10]], '#f6f1e6')
	p.tri([[px - 10, py - 10], [px + 10, py - 10], [px + 7, py - 20], [px - 7, py - 20]], '#ffffff')
	p.tri([[px - 6, py - 20], [px + 6, py - 20], [px, py - 40]], '#f3c640')
	p.line([[px, py - 40], [px, py - 48]], '#f3c640', 1.6)
	var lx := 392.0; var ly := 66.0
	p.tri([[lx - 6, ly], [lx + 6, ly], [lx + 4, ly - 26], [lx - 4, ly - 26]], '#ffffff')
	p.tri([[lx - 6, ly - 8], [lx + 6, ly - 8], [lx + 5, ly - 12], [lx - 5, ly - 12]], '#d6454a')
	p.rect(lx - 5, ly - 32, 10, 6, '#ffe58a')
	p.tri([[lx - 6, ly - 32], [lx + 6, ly - 32], [lx, ly - 40]], '#d6454a')
	p.glow(lx, ly - 29, 22, '#ffe58a', .5)
	# the foot of the hill: forest floor, path of packed earth
	p.grad_rect(0, 150, W, H - 150, '#6aa650', '#4f8c3e')
	p.tri([[300, 150], [360, 150], [420, 230], [520, 280], [W, 300], [W, 330], [500, 320], [380, 270], [320, 190]], '#c9ad7c')
	p.tri([[300, 150], [360, 150], [330, 190], [250, 240], [120, 280], [0, 300], [0, 330], [130, 318], [270, 280], [330, 225]], '#c9ad7c')
	# trees along the back (the blocked rows) and scattered in front
	for i in 14:
		_tree(p, 20 + i * 48 + _r(i) * 16, 158 + _r(i + 40) * 10, 20 + _r(i + 9) * 8, i)
	for q in [[60, 250], [610, 250], [150, 340], [540, 345], [30, 330], [645, 330]]:
		_tree(p, q[0], q[1], 22, int(q[0]))
	for q in [[220, 210], [450, 200], [250, 320], [430, 330]]:
		_rock(p, q[0], q[1], 11)
	# monkeys' bananas and flowers
	for i in 18:
		var fx: float = 30 + _r(i + 3) * 610
		var fy: float = 200 + _r(i + 11) * 150
		p.oval(fx, fy, 2, 1.4, ['#ff6f91', '#ffd23f', '#ffffff', '#c79bff'][i % 4])

# ---------- หาดสมิหลา: the beach with the mermaid statue on the rocks ----------
static func _beach(p: Painter) -> void:
	p.grad_rect(0, 0, W, 70, '#8fd0f0', '#f4e6c8') # sky into dusk haze
	p.oval(540, 40, 20, 20, '#ffe9a8')
	p.glow(540, 40, 70, '#ffd98a', .45)
	for i in 4:
		p.oval(80 + i * 170, 24 + _r(i) * 16, 40, 8, '#ffffffbb')
	# the sea, with bands that get paler near the shore
	p.grad_rect(0, 70, W, 100, '#2a86b8', '#69c2d6')
	for j in 6:
		var wy: float = 84 + j * 14
		var pts := []
		for i in 30:
			pts.append([i * 24.0, wy + sin(i * .9 + j) * 2.2])
		p.line(pts, '#ffffff55', 1.2)
	# fishing boats far out and the cat island
	p.tri([[100, 112], [150, 112], [142, 122], [108, 122]], '#c8483c')
	p.line([[125, 112], [125, 96]], '#6a4a32', 1.5)
	p.tri([[125, 97], [138, 108], [125, 108]], '#fffdf2')
	p.oval(600, 100, 28, 10, '#6c7a5a')
	p.oval(596, 94, 16, 8, '#7d8c66')
	# sand, a wet edge where the waves reach
	p.grad_rect(0, 160, W, H - 160, '#f1dca8', '#e4c98a')
	var edge := []
	for i in 30:
		edge.append([i * 24.0, 162 + sin(i * .7) * 4])
	p.line(edge, '#ffffffcc', 3.0)
	p.line(edge.map(func(q): return [q[0], q[1] + 7]), '#c9b07a88', 6.0)
	# the rocks and the mermaid (นางเงือก) on them, at the right of the middle
	var mx := 470.0; var my := 150.0
	_rock(p, mx - 30, my + 10, 26, '#6f7276')
	_rock(p, mx + 24, my + 12, 22, '#7b7e82')
	_rock(p, mx, my + 16, 30, '#85888c')
	p.glow(mx, my - 24, 38, '#ffe9a8', .35)
	p.oval(mx - 2, my - 6, 10, 5, '#9fa4aa') # her seat
	p.tri([[mx - 8, my - 6], [mx + 7, my - 6], [mx + 11, my - 24], [mx - 2, my - 30], [mx - 10, my - 22]], '#c9b27a') # body
	p.tri([[mx - 8, my - 6], [mx - 24, my + 2], [mx - 32, my - 4], [mx - 20, my - 12], [mx - 6, my - 12]], '#b8a06a') # tail
	p.tri([[mx - 32, my - 4], [mx - 40, my - 12], [mx - 38, my + 4]], '#b8a06a') # tail fin
	p.oval(mx + 2, my - 34, 5, 5.5, '#d8c8a0') # head
	p.tri([[mx - 3, my - 38], [mx + 7, my - 38], [mx + 9, my - 24], [mx - 5, my - 24]], '#8a7650') # hair
	# umbrellas, palms, a fisher's boat on the sand
	for q in [[120, 260, '#e5524a'], [250, 300, '#2f8fd8'], [560, 280, '#f0b32a']]:
		p.line([[q[0], q[1]], [q[0], q[1] - 24]], '#6a4a32', 1.6)
		p.tri([[q[0] - 20, q[1] - 22], [q[0] + 20, q[1] - 22], [q[0], q[1] - 36]], q[2])
		p.oval(q[0] + 4, q[1] + 3, 14, 3, '#0002')
	for q in [[40, 200], [620, 215], [350, 345], [650, 340], [30, 345]]:
		_palm(p, q[0], q[1], 46)
	p.tri([[330, 232], [400, 232], [390, 250], [340, 250]], '#2f6f9a')
	p.tri([[330, 232], [400, 232], [396, 238], [334, 238]], '#4f90bd')
	for i in 14:
		p.oval(20 + _r(i + 5) * 630, 200 + _r(i + 17) * 160, 2.4, 1.4, ['#ffffff', '#f2a7c0', '#ffd98a'][i % 3]) # shells
