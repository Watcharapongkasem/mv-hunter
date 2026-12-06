extends Node2D
## Effects layers. "ground" sits under the actors, "solid" (skill things), "glow" (additive blending) and "text" over them.

var layer = 'glow' # ground | solid | glow | text | windows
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
		'solid': _solid()
		'glow': _glow()
		'text': _text()
		'windows': _windows()
	p.end()
	W.perf_add('fx_' + layer, Time.get_ticks_usec() - t0)

## warm light from the classroom windows (drawn once)
func _windows() -> void:
	if W.dun != null or not W.scene().is_empty():
		return
	for o in Data.places():
		if o.h > 20:
			var n = int(o.w / 38)
			for i in n + 1:
				var q = WorldMap.pt(o,-o.w / 2 + 14 + i * 38, o.d / 2, 14 + (i % 3) * 8)
				p.glow(q.x, q.y, 9, '#ffb347', .12)

## the red warning of a boss attack: the area, filling up until the blow lands
func _warning(c: Dictionary, T: float) -> void:
	var k: float = clampf(1 - c.t / c.max, 0, 1)
	var flash: float = 1.0 if c.t > .3 else (.6 + .4 * sin(T * 40)) # blinks in the last moment
	match c.k:
		'charge':
			var a := Vector2(c.x, c.y)
			var b := Vector2(c.x + c.ux * c.len, c.y + c.uy * c.len)
			var e := a.lerp(b, k)
			p.line([a, b], '#ff234f33', c.w * 2)
			p.line([a, e], '#ff234f77', c.w * 2 * flash)
			var n: Vector2 = Vector2(-c.uy, c.ux) * c.w
			p.line([a + n, b + n], '#ff6a88', 2)
			p.line([a - n, b - n], '#ff6a88', 2)
			p.tri([b + Vector2(c.ux, c.uy) * 14, b + n * 1.3, b - n * 1.3], '#ff6a88')
		_:
			p.oval(c.x, c.y, c.r, c.r * .75, '#ff234f33')
			p.oval(c.x, c.y, c.r * k, c.r * .75 * k, '#ff234f66' if flash > .8 else '#ff8aa0aa')
			p.ellipse_line(c.x, c.y, c.r, c.r * .75, '#ff6a88', 2)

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
			_warning(m.cast, T)
	for f in W.FX:
		if f.k == 'sk':
			SkillFx.ground(p, f)
	if SkillFx.JOBS.has(W.H.c.job) and W.H.down <= 0 and W.dead_t <= 0:
		SkillFx.behind(p, W.H, T)
	for d in W.DR:
		var y: float = d.y - max(0, sin(min(1, d.t * 2.5) * 3.14)) * 13
		p.oval(d.x, d.y + 1, 5, 2, '#0005')
		p.save(); p.translate(d.x, y - 2); p.scale(.32, .32)
		Art.gear(p, d.it, .35)
		p.restore()

func _solid() -> void:
	for f in W.FX:
		if f.k == 'sk':
			SkillFx.solid(p, f)
	if SkillFx.JOBS.has(W.H.c.job) and W.H.down <= 0 and W.dead_t <= 0:
		SkillFx.circle(p, W.H, W.T, true)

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
			'sk':
				SkillFx.glow(p, f)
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
				var job: String = f.get('job', 'sword')
				match job:
					'axe':
						p.line([[f.x, f.y], [x, y]], '#ff7a1f55', 7 * f.t * 2)
						SkillFx.fire_wave(p, x, y, f.ux, f.uy, W.T, f.t, 'axe_fly', 84.0)
					'bow': # a big burning arrow
						p.glow(x, y, 22, '#ff7a1f', .9)
						p.line([[x - f.ux * 26, y - f.uy * 26], [x, y]], '#ffe9b0', 2.5)
						p.tri([[x + f.ux * 8, y + f.uy * 8], [x - f.uy * 4, y + f.ux * 4], [x + f.uy * 4, y - f.ux * 4]], '#ffffff')
						p.line([[f.x, f.y], [x, y]], '#ff5a1f66', 6 * f.t * 2)
					'mage': # a solid beam of fire
						p.line([[f.x, f.y], [x, y]], '#ff5a1fcc', 16 * f.t * 2.5)
						p.line([[f.x, f.y], [x, y]], '#ffe9b0', 4 * f.t * 2.5)
						p.glow(x, y, 34, '#ff7a1f', 1)
					_:
						p.line([[f.x, f.y], [x, y]], '#ff5a1f44', 14 * f.t * 2)
						SkillFx.fire_wave(p, x, y, f.ux, f.uy, W.T, f.t)
			'sword':
				if f.t < .5:
					var y: float = f.y - 8 - max(0, f.t - .25) * 240
					match f.get('style', 'sword'):
						'arrow':
							p.glow(f.x, y, 10, '#b6ff6a', .8)
							p.line([[f.x, y - 20], [f.x, y]], '#fff3c4', 1.4)
							p.tri([[f.x - 2.2, y - 1], [f.x + 2.2, y - 1], [f.x, y + 5]], '#ffffff')
							p.tri([[f.x, y - 20], [f.x - 3, y - 24], [f.x, y - 16]], '#b6ff6a'); p.tri([[f.x, y - 20], [f.x + 3, y - 24], [f.x, y - 16]], '#b6ff6a')
						'meteor':
							var x2 = f.x + max(0, f.t - .25) * 120
							p.glow(x2, y, 22, '#ff7a1f', 1)
							p.line([[x2 + 14, y - 22], [x2, y]], '#ffb03b88', 8)
							p.oval(x2, y, 5, 5, '#ffe9b0')
						_:
							p.glow(f.x, y, 14, '#c79bff', .9)
							p.tri([[f.x - 1.5, y - 22], [f.x + 1.5, y - 22], [f.x + 1.5, y], [f.x, y + 4], [f.x - 1.5, y]], '#e9fbff')
			'p':
				var a0: float = min(1, f.t * 2.5)
				p.glow(f.x, f.y, 2.6 * f.s, f.c, a0 * .45)
			'r':
				var r: float = f.r * min(1, (1 - f.t / f.max) * 1.8 + .15)
				p.alpha = f.t / f.max
				p.ellipse_line(f.x, f.y, r, r * .72, f.c, 3)
				p.ellipse_line(f.x, f.y, r * .96, r * .69, '#ffffff', 1)
				p.alpha = 1
	var H: Dictionary = W.H
	if SkillFx.JOBS.has(H.c.job) and H.down <= 0 and W.dead_t <= 0:
		SkillFx.worn(p, H, T)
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
