extends Node2D
## Effects layers. "ground" sits under the actors, "glow" (additive blending) and "text" over them.

var layer = 'glow' # ground | glow | text | windows
var p = Painter.new()

func _ready() -> void:
	if layer == 'glow' or layer == 'windows':
		var mat = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

func _process(_dt: float) -> void:
	if layer != 'windows':
		queue_redraw()

func _draw() -> void:
	var t0 = Time.get_ticks_usec()
	p.begin(self)
	match layer:
		'ground': _ground()
		'glow': _glow()
		'text': _text()
		'windows': _windows()
	p.end()
	W.perf_add('fx_' + layer, Time.get_ticks_usec() - t0)

## warm light from the classroom windows (drawn once)
func _windows() -> void:
	if W.dun != null:
		return
	for o in Data.places():
		if o.h > 20:
			var n = int(o.w / 38)
			for i in n + 1:
				var q = WorldMap.pt(o,-o.w / 2 + 14 + i * 38, o.d / 2, 14 + (i % 3) * 8)
				p.glow(q.x, q.y, 11, '#ffb347', .28)

func _ground() -> void:
	var T: float = W.T
	if W.dun != null:
		var q: Vector2 = W.dun.stairs
		var o: bool = W.dun.clear
		p.glow(q.x, q.y, 34 if o else 16, '#7dff9a' if o else '#8890a8', .9 if o else .5)
		for i in 5:
			p.rect(q.x - 11 + i * 2, q.y + 8 - i * 4, 22 - i * 4, 4, '#e5e9f2' if i % 2 else '#9aa4b8')
		if o:
			p.text('▲ ขึ้นชั้น', q.x, q.y - 16 - absf(sin(T * 4)) * 3, 9, '#fff', '#10173a', 2)
	for m in W.M:
		if m.cast != null:
			var k: float = 1 - m.cast.t / 1.2
			p.oval(m.cast.x, m.cast.y, 52, 39, '#ff234f33')
			p.oval(m.cast.x, m.cast.y, 52 * k, 39 * k, '#ff234f66')
			p.ellipse_line(m.cast.x, m.cast.y, 52, 39, '#ff6a88', 2)
	for d in W.DR:
		var y: float = d.y - max(0, sin(min(1, d.t * 2.5) * 3.14)) * 13
		p.oval(d.x, d.y + 1, 5, 2, '#0005')
		p.save(); p.translate(d.x, y - 2); p.scale(.32, .32)
		Art.gear(p, d.it, .35)
		p.restore()

func _glow() -> void:
	var T: float = W.T
	for d in W.DR:
		var c: String = Data.RAR[d.it.r].c
		var y: float = d.y - max(0, sin(min(1, d.t * 2.5) * 3.14)) * 13
		if d.it.r:
			var hgt: float = 24 + d.it.r * 18
			p.grad_rect(d.x - 1 - d.it.r / 2.0, y - hgt, 2 + d.it.r, hgt, c + '00', c)
		p.glow(d.x, y, 8 + sin(T * 5 + d.x) * 1.5, c, .8)
	for pr in W.PR:
		p.glow(pr.x, pr.y, 7, '#b6ff4d', 1)
		p.oval(pr.x, pr.y, 1.5, 1.5, '#f4ffd0')
	for f in W.FX:
		match f.k:
			'l':
				p.line([f.a, f.b], f.c, 14 * f.t)
				p.line([f.a, f.b], '#fff', 1)
			'shot':
				var q: float = 1 - f.t / f.max
				var x: float = lerpf(f.a.x, f.b.x, q); var y: float = lerpf(f.a.y, f.b.y, q)
				var u: Vector2 = (f.b - f.a).normalized()
				if f.job == 'bow':
					p.line([[x - u.x * 16, y - u.y * 16], [x, y]], '#fff3c4', 1.6)
					p.tri([[x + u.x * 5, y + u.y * 5], [x - u.y * 2.5, y + u.x * 2.5], [x + u.y * 2.5, y - u.x * 2.5]], '#ffffff')
					p.line([[x - u.x * 16, y - u.y * 16], [x - u.x * 30, y - u.y * 30]], '#ffe45c55', 3)
				else:
					p.line([[x - u.x * 22, y - u.y * 22], [x, y]], '#c45bff88', 6)
					p.glow(x, y, 13, '#c45bff', 1)
					p.oval(x, y, 3, 3, '#ffffff')
			'wave':
				var q: float = (1 - f.t / .4) * 140
				var x: float = f.x + f.ux * q; var y: float = f.y + f.uy * q
				var a = atan2(f.uy, f.ux)
				p.glow(x, y, 30, '#ff7a1f', .9)
				p.arc(x - f.ux * 12, y - f.uy * 12, 20, a - 1.2, a + 1.2, '#ffd27a', 5)
				p.line([[f.x, f.y], [x, y]], '#ff5a1f66', 9 * f.t * 2)
			'sword':
				if f.t < .5:
					var y: float = f.y - 8 - max(0, f.t - .25) * 240
					p.glow(f.x, y, 14, '#c79bff', .9)
					p.tri([[f.x - 1.5, y - 22], [f.x + 1.5, y - 22], [f.x + 1.5, y], [f.x, y + 4], [f.x - 1.5, y]], '#e9fbff')
			'p':
				var a0: float = min(1, f.t * 2.5)
				p.glow(f.x, f.y, 3.2 * f.s, f.c, a0 * .7)
			'r':
				var r: float = f.r * min(1, (1 - f.t / f.max) * 1.8 + .15)
				p.alpha = f.t / f.max
				p.ellipse_line(f.x, f.y, r, r * .72, f.c, 3)
				p.ellipse_line(f.x, f.y, r * .96, r * .69, '#ffffff', 1)
				p.alpha = 1
	# particle cores in one batch (glows above are textures, so mixing them would split the batch)
	for f in W.FX:
		if f.k == 'p':
			p.alpha = min(1, f.t * 2.5)
			p.oval(f.x, f.y, .8 * f.s, .8 * f.s, f.c)
	p.alpha = 1
	# floating motes of light
	for i in 30:
		var x = fmod(i * 173 + sin(T * .5 + i) * 30, Data.WW)
		var y = fposmod(i * 97 - T * 9, Data.WH)
		p.glow(x, y, 3, '#bff6ff', .5 + .3 * sin(T * 2 + i))

func _text() -> void:
	for f in W.FX:
		if f.k == 't':
			p.alpha = min(1, f.t * 2)
			p.text(f.s, f.x, f.y, f.sz * .55, f.c, '#10173a', 1.8)
	p.alpha = 1
