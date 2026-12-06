class_name Art
## Hero, gear, monsters and pets. Every function draws around the origin (feet) with a Painter.
## Ported from js/14-art-gear.js, 15-art-forge.js, 16-art-monsters.js

static func fm(x: float) -> float:
	return x - floor(x)

static func hsh(n: float) -> float:
	return Data.hsh(n)

# ---------- weapons ----------
## [body, edge, grip] from the item's material (its level), tinted toward its rarity colour
static func wcols(it: Dictionary) -> Array:
	var m: Array = Data.MAT[Data.mat(it.lv)]
	var r: int = it.r
	if r == 0:
		return [m[1], m[2], m[3]]
	var rc = Color(Data.RAR[r].c)
	var k: float = [0.0, .16, .28, .4][r]
	return ['#' + Color(m[1]).lerp(rc, k).to_html(false), '#' + Color(m[2]).lerp(rc, k * .5).to_html(false), m[3]]

## any class weapon, drawn along +x from the hand at the origin
static func weapon(p: Painter, it: Dictionary, t: float, job := '', held := false, reach := 0.0) -> void:
	if job == '':
		job = G.S.get('job', 'sword')
	var tex = _weapon_pic(it, job)
	if tex != null:
		_painted_weapon(p, it, t, job, tex, held, reach)
		return
	match job:
		'axe': axe(p, it, t)
		'bow': bow(p, it, t)
		'mage': staff(p, it, t)
		_: sword(p, it, t)

## glow and fire behind a weapon of length ln (from +upgrade tier)
static func _wfx_back(p: Painter, ln: float, pt: int, t: float, dy := 0.0) -> void:
	var c: String = Data.AURA[pt]
	p.effects(true)
	if pt >= 2:
		for i in 4:
			p.glow(8 + ln * i / 3.0, dy * i / 3.0, 6 + pt * 1.7 + sin(t * 7 + i) * 1.5, c, .2 + pt * .08)
	if pt >= 3:
		for i in 7 + pt * 2:
			var q = fm(t * 1.6 + hsh(i)); var x = 7 + ln * hsh(i + 9); var s = (1 - q) * (4.5 if pt == 4 else 3.2)
			var cc = ('#ff8a1faa' if i % 3 else '#ffe45caa') if pt == 4 else '#b04bffaa'
			p.tri([[x - s, 0], [x - q * 7, (-1 if i % 2 else 1) * (3 + q * (8 + pt * 2))], [x + s, 0]], cc)
	p.effects(false)

## sparkles and lightning over a weapon of length ln
static func _wfx_front(p: Painter, ln: float, pt: int, t: float, dy := 0.0) -> void:
	var c: String = Data.AURA[pt]
	p.effects(true)
	if pt:
		var q = fm(t * .9)
		p.star(7 + ln * q, dy * q, 2 + pt * .7 * sin(q * 3.14), '#fff')
	if pt >= 2:
		var a0 = p.alpha
		for i in pt * 2:
			var q = fm(t * (.7 + hsh(i) * .6) + hsh(i + 3))
			p.alpha = a0 * (1 - q)
			p.star(6 + ln * hsh(i + 5), (hsh(i + 1) - .5) * 14 - q * 12, 1.2 + pt * .35, '#fff' if i % 2 else c)
		p.alpha = a0
	if pt == 4:
		var k = floorf(t * 12)
		for j in 2:
			var pts = []
			for i in 6:
				pts.append([6 + ln * i / 5.0, (hsh(k + i * 3 + j * 17) - .5) * 13 + dy * i / 5.0])
			p.line(pts, '#fff' if j else '#ffe45c', .9)
	p.effects(false)

const GEM := ['', '#2fc4ff', '#ff3b5c', '#7ff5ff']
const GUARD := ['#8a5a2b', '#cbd5e1', '#ffd23f', '#ffd23f']

static func sword(p: Painter, it: Dictionary, t: float) -> void:
	var v: int = int(it.id) % 3
	var r: int = it.r
	var mb: int = Data.mat(it.lv)
	var cols: Array = wcols(it)
	var b: String = cols[0]; var e: String = cols[1]; var g: String = cols[2]
	var pt = Data.tier(it.plus)
	var ln: float = [22, 26, 30, 33][r] + mb * .9 + (-1 if v == 2 else 2 if v == 1 else 0)
	_wfx_back(p, ln, pt, t, -9.0 if v == 1 else 0.0)
	var w: float = 2.4 + r * .35 + mb * .15
	var path: Array
	if v == 0:
		path = [[6, -2.6], [ln, -w], [ln + 7, 0], [ln, w], [6, 2.6]]
	elif v == 1:
		path = [[6, -2], [ln * .55, -4.5], [ln, -8], [ln + 7, -11.5], [ln + 1, -4], [ln * .62, 0], [6, 2]]
	else:
		path = [[6, -2.5], [ln - 9, -4 - r * .5 - mb * .3], [ln - 3, -7 - r * .6 - mb * .3], [ln + 4, -5], [ln + 2, 4 + r * .5], [ln - 8, 4.5], [6, 2.5]]
	p.tri(path, b)
	# a darker back half gives the blade some volume
	if v == 0:
		p.tri([[6, 0], [ln + 7, 0], [ln, w], [6, 2.6]], '#00000022')
	# higher material: saw teeth on the back of the blade
	if mb >= 3 and v != 1:
		for i in 2 + mb / 3:
			var x = 11 + i * (ln - 16) / (2.0 + mb / 3)
			var y0 = -w if v == 0 else -4.0 - r * .4
			p.tri([[x, y0 + .5], [x + 2.5, y0 - 2.5 - mb * .2], [x + 4.5, y0 + .5]], b)
	var mid: Array = [[7, -.3], [ln * .58, -2.3], [ln + 4, -8.8]] if v == 1 else [[7, 0], [ln + (-1 if v == 2 else 3), -1.5 if v == 2 else 0]]
	p.line(mid, e, 1)
	# glowing runes on the top materials
	if mb >= 6:
		for i in 3:
			var x = 10 + i * (ln - 14) / 3.0
			p.oval(x, -i * 1.6 if v == 1 else 0.0, 1.1, 1.1, '#7ff5ff' if mb == 6 else '#ff7ae0')
	if r >= 2:
		for i in range(1, r + 1):
			var x = 9 + i * (ln - 12) / (r + 1); var y = -i * 1.4 if v == 1 else 0.0
			p.tri([[x - 2, y], [x, y - 2], [x + 2, y], [x, y + 2]], '#fff' if r == 3 else e)
	if r == 3:
		if v == 0:
			p.tri([[12, -3], [17, -8], [19, -3]], b); p.tri([[12, 3], [17, 8], [19, 3]], b)
		elif v == 1:
			for i in 4:
				p.tri([[11 + i * 6, 1 - i * 1.7], [13 + i * 6, 5 - i * 1.9], [16 + i * 6, -.5 - i * 1.7]], '#ffb020')
		else:
			p.line([[ln - 6, -7], [ln + 8, -9], [ln + 3, -2], [ln + 9, 2]], '#e6f9ff', 1.2)
	_hilt(p, r, mb, g)
	_wfx_front(p, ln, pt, t, -9.0 if v == 1 else 0.0)

## guard, grip and pommel; fancier with rarity and material
static func _hilt(p: Painter, r: int, mb: int, g: String) -> void:
	var guard: String = GUARD[r] if mb < 5 else '#ffd23f'
	p.line([[4, -4 - r], [4, 4 + r]], guard, 2.4)
	if r >= 2 or mb >= 4:
		p.line([[4, -4 - r], [7, -6 - r]], guard, 1.8); p.line([[4, 4 + r], [7, 6 + r]], guard, 1.8)
	p.oval(4, 0, 1.6, 1.6, GEM[r] if r else g)
	p.line([[-3, 0], [3, 0]], g, 3)
	if mb >= 2:
		for x in [-2, 0, 2]:
			p.line([[x, -1.5], [x + 1, 1.5]], guard, .7)
	p.oval(-4, 0, 1.7, 1.7, guard)

static func axe(p: Painter, it: Dictionary, t: float) -> void:
	var v: int = int(it.id) % 3
	var r: int = it.r
	var mb: int = Data.mat(it.lv)
	var cols: Array = wcols(it)
	var b: String = cols[0]; var e: String = cols[1]; var g: String = cols[2]
	var pt = Data.tier(it.plus)
	var L: float = 21 + r * 2 + mb * .8
	_wfx_back(p, L, pt, t)
	p.line([[-5, 0], [L + 3, 0]], g if mb >= 2 else '#8a5a2b', 3)
	if mb >= 2:
		for x in [L * .35, L * .6]:
			p.line([[x, -1.9], [x, 1.9]], e, 1.3)
	var hs: float = 1 + r * .12 + mb * .05 # head size
	if v == 1: # hammer
		p.round_rect(L - 6 * hs, -8 * hs, 12 * hs, 16 * hs, 2, b)
		p.line([[L - 6 * hs + 1, -8 * hs + 2], [L - 6 * hs + 1, 8 * hs - 2]], e, 1.2)
		p.rect(L - 6 * hs - 1, -2, 12 * hs + 2, 4, '#00000030')
		if mb >= 4:
			for s in [-1, 1]:
				p.tri([[L - 3, s * 8 * hs], [L, s * (12 + mb * .4) * hs], [L + 3, s * 8 * hs]], e)
	else:
		for s in ([-1, 1] if v == 2 else [-1]):
			var hd = [[L - 5, s * 1.5], [L - 8 * hs, s * 9 * hs], [L + 2, s * 13 * hs], [L + 6 * hs, s * 5 * hs], [L + 4, s * 1.5]]
			p.tri(hd, b)
			p.line([[L - 8 * hs, s * 9 * hs], [L + 2, s * 13 * hs], [L + 6 * hs, s * 5 * hs]], e, 1.3)
		if v == 0 and mb >= 3: # back spike
			p.tri([[L - 3, 1.5], [L, 6 + r + mb * .4], [L + 3, 1.5]], b)
	if mb >= 5: # spear tip on top
		p.tri([[L + 3, -1.6], [L + 9 + mb * .5, 0], [L + 3, 1.6]], e)
	if r >= 1:
		p.oval(L - 1, 0, 1.6 + r * .3, 1.6 + r * .3, GEM[r])
	if mb >= 6:
		p.oval(L - 4, -5 * hs, 1, 1, '#7ff5ff'); p.oval(L + 1, -8 * hs, 1, 1, '#7ff5ff')
	p.oval(-5, 0, 1.8, 1.8, GUARD[r])
	_wfx_front(p, L, pt, t)

## bow held at its grip; the limbs bend back to the string on -x
static func bow(p: Painter, it: Dictionary, t: float) -> void:
	var v: int = int(it.id) % 3
	var r: int = it.r
	var mb: int = Data.mat(it.lv)
	var cols: Array = wcols(it)
	var b: String = cols[0]; var e: String = cols[1]; var g: String = cols[2]
	var pt = Data.tier(it.plus)
	var H: float = (15 + r * 1.5 + mb * .7) * (1.25 if v == 2 else 1.0)
	var bulge: float = 7 + (2 if v == 1 else 0)
	p.save(); p.translate(0, H); p.rotate(-PI / 2)
	_wfx_back(p, H * 2 - 8, pt, t)
	p.restore()
	var pts = []
	for i in 13:
		var s = -1 + i / 6.0
		var x = bulge * (1 - s * s) - bulge
		if v == 1 and absf(s) > .75: # recurve tips flick forward
			x += (absf(s) - .75) * 26
		pts.append([x, s * H])
	var tip0: Array = pts[0]; var tip1: Array = pts[12]
	p.line([tip0, tip1], e if mb >= 6 else '#e8e2d0', .8)
	p.line(pts, b, 2.6 + r * .3 + (0.0 if v == 2 else .4))
	p.line(pts.slice(3, 10), e, .8)
	# blades on the tips from steel up
	if mb >= 3:
		for tip in [[tip0, -1], [tip1, 1]]:
			var q: Array = tip[0]; var s: int = tip[1]
			p.tri([[q[0] - 1.5, q[1]], [q[0] + 3 + mb * .3, q[1] + s * (4 + mb * .5)], [q[0] + 2, q[1] - s * 2]], e)
	if r >= 2:
		for s in [-1, 1]:
			p.oval(bulge * .55 - bulge * .45, s * H * .45, 1.3, 1.3, GEM[r])
	p.line([[0, -3.5], [0, 3.5]], g, 3.4)
	p.oval(.5, 0, 1.5, 1.5, GEM[r] if r else GUARD[0])
	p.save(); p.translate(0, H); p.rotate(-PI / 2)
	_wfx_front(p, H * 2 - 8, pt, t)
	p.restore()

## staff or wand with a gem on the far end
static func staff(p: Painter, it: Dictionary, t: float) -> void:
	var v: int = int(it.id) % 3
	var r: int = it.r
	var mb: int = Data.mat(it.lv)
	var cols: Array = wcols(it)
	var b: String = cols[0]; var e: String = cols[1]; var g: String = cols[2]
	var pt = Data.tier(it.plus)
	var L: float = 24 + r * 2 + mb * 1.0 - (5 if v == 2 else 0)
	var orb: String = ['#9fe8ff', '#4db2ff', '#ffd83d', '#ff8a1f'][r] if mb < 7 else '#e07bff'
	_wfx_back(p, L, pt, t)
	var shaft: String = '#8a5a2b' if mb == 0 else g
	p.line([[-8, 0], [L, 0]], shaft, 2.4)
	for x in [L * .25, L * .55] if mb >= 1 else []:
		p.line([[x, -1.7], [x, 1.7]], b, 1.4)
	var R: float = 3.5 + r * .6 + mb * .2
	var cx: float = L + R + 1
	p.glow(cx, 0, R * 3 + sin(t * 5) * 1.5, orb, .55)
	if v == 0: # orb held by prongs
		for s in [-1, 1]:
			p.line([[L - 2, 0], [L + 1, s * (R + 1.5)], [cx + R * .5, s * (R + .5)]], b, 1.6)
		p.oval(cx, 0, R, R, orb)
		p.oval(cx - R * .35, -R * .35, R * .35, R * .35, '#ffffffcc')
	elif v == 1: # crescent moon
		p.arc(cx, 0, R + 3, .9, TAU - .9, b, 2.6)
		p.oval(cx + 1, 0, R * .6, R * .6, orb)
	else: # crystal cluster
		p.tri([[L - 1, -2], [cx + R * 1.6, -R * .4], [L - 1, 2]], orb)
		p.tri([[L, -1], [cx + R * .4, -R * 1.4], [L + 3, 1]], e)
		p.tri([[L, 1], [cx + R * .4, R * 1.4], [L + 3, -1]], orb + 'cc')
	if mb >= 3: # little wings beside the head
		for s in [-1, 1]:
			p.tri([[L - 3, s * 1.5], [L - 9 - mb * .4, s * (6 + mb * .5)], [L - 1, s * 3]], e)
	if mb >= 5: # a ring floating round the head
		p.ellipse_line(cx, 0, R * .9, R + 4, '#ffd23f', 1)
	if r >= 2:
		p.oval(L * .4, 0, 1.4, 1.4, GEM[r])
	p.oval(-8, 0, 1.6, 1.6, GUARD[r])
	_wfx_front(p, L, pt, t)

# ---------- swordsman body; origin at the feet ----------
static func body(p: Painter, a, t: float, moving: bool, flash: bool, helm = null, gloves = null, boots = null, job := '', gripping := false) -> void:
	var full := _full_key(a) if job != '' else '' # only the hero is drawn from a picture
	var r: int = a.r if a else 0
	var v: int = int(a.id) % 3 if a else 0
	var cl: Array = Data.CLOTH[r][v] if a else ['#cbd5e1', '#64748b', '#475569', '#161017']
	var bodyc: String = cl[0]; var trim: String = cl[1]; var cape: String = cl[2]; var hair: String = cl[3]
	var pt = Data.tier(a.plus) if a else 0
	var c: String = Data.AURA[pt]
	var leg = sin(t * 13) * 4 if moving else 0.0
	var sway = sin(t * 6) * 2
	var W_ = func(x): return '#ffffff' if flash else x
	if pt >= 2:
		var a0 = p.alpha
		p.alpha = a0 * .85
		p.ellipse_line(0, 0, 17 + sin(t * 5) * 2, 7, c, 2 if pt == 4 else 1.4)
		if pt >= 3:
			for i in 8:
				var g = t * (1.8 if pt == 4 else 1.1) + i * .785
				p.star(cos(g) * 20, sin(g) * 8, 1.8, '#fff' if i % 2 else c)
		p.alpha = a0
		p.glow(0, -17, 24 + pt * 4 + sin(t * 6) * 2, c, .18 + pt * .08)
	if pt == 4:
		p.grad_rect(-15, -62, 30, 62, '#ffc21a00', '#ffc21a66')
	var draw_cape = func():
		if r == 3:
			var w = sin(t * 4) * 3
			for s in [-1, 1]:
				for i in 4:
					p.tri([[s * 3, -18 + i], [s * (25 - i * 3), -34 + i * 8 + w], [s * (15 - i * 2), -20 + i * 5]], cape + 'bb')
		else:
			if v == 2 and r:
				p.tri([[-7, -22], [-17 - sway, -1], [-8, -3], [1, -1], [-1, -12]], cape)
			else:
				p.tri([[-6, -22], [-14 - r * 2 - sway, -3], [-3, -7]], cape)
	if full != '':
		var wings: Texture2D = _wings(v) if r == 3 else null
		if wings != null: # the tips beat slowly, the feathers lagging behind
			var wide := 56.0
			var high: float = wide * wings.get_height() / wings.get_width()
			var beat = func(uv: Vector2) -> Vector2:
				var far := pow(clampf(absf(uv.x - .5) * 2.0, 0.0, 1.0), 1.6)
				return Vector2(0.0, sin(t * 3.4 - far * 1.4) * 3.4 * far + sin(t * 7.0 + uv.y * 4.0) * .4 * far)
			p.sprite_sway(wings, Rect2(-1 - wide / 2, -37 - high * .2, wide, high), beat, Color.WHITE, 10, 6)
		elif r == 3:
			p.replay(Painter.outline(p.record(draw_cape), 1.2))
		_full_body(p, full, t, moving, gripping, helm, gloves, boots)
	else:
		draw_cape.call()
		_code_figure(p, a, t, moving, flash, helm, gloves, boots)
	if r == 3:
		var halo: float = -57.0 if full != '' else (-45.0 if helm == null else -52.0) # clear of the helmet, plume or crown
		p.ellipse_line(0, halo + sin(t * 3), 7, 2.4, trim, 1.5)
		p.glow(0, halo, 10, trim, .5)
	if pt >= 2:
		var a0 = p.alpha
		for i in pt * 2:
			var q = fm(t * (.6 + hsh(i) * .5) + hsh(i + 7))
			p.alpha = a0 * (1 - q)
			p.star((hsh(i + 2) - .5) * 30, -2 - q * 38, 1 + pt * .35, c if i % 3 else '#fff')
		p.alpha = a0
	elif pt:
		var q = fm(t * .8)
		p.star(-5 + q * 10, -20 + q * 12, sin(q * 3.14) * 2.5, '#fff')

## the figure drawn by code (the market people, and the hero if the pictures are missing)
static func _code_figure(p: Painter, a, t: float, moving: bool, flash: bool, helm, gloves, boots) -> void:
	var r: int = a.r if a else 0
	var v: int = int(a.id) % 3 if a else 0
	var cl: Array = Data.CLOTH[r][v] if a else ['#cbd5e1', '#64748b', '#475569', '#161017']
	var bodyc: String = cl[0]; var trim: String = cl[1]; var cape: String = cl[2]; var hair: String = cl[3]
	var leg = sin(t * 13) * 4 if moving else 0.0
	var sway = sin(t * 6) * 2
	var W_ = func(x): return '#ffffff' if flash else x
	var boot: String = trim if r >= 2 else '#0b1024'
	for s in [-1, 1]:
		var x: float = s * 4 - s * leg
		p.line([[s * 3, -8], [x, 0]], W_.call(bodyc if r >= 2 else '#17224a'), 3.6)
		p.line([[x, -1], [x + 1.8, 0]], boot, 3.6)
		if boots != null:
			var bc: Array = wcols(boots)
			var top: float = lerpf(s * 3, x, .4)
			p.line([[top, -5], [x, -.5]], W_.call(bc[0]), 5.2)
			p.line([[x - .5, -.5], [x + 3.2, 0]], W_.call(bc[0]), 4.8)
			p.line([[x - 2, 2], [x + 5, 2]], bc[2], 1.4)
			p.line([[top - 2.8, -5.5], [top + 2.8, -5.5]], GUARD[boots.r], 1.8)
	if v == 2:
		p.tri([[-7, -20], [-3.5, -21.2], [0, -21.5], [3.5, -21.2], [7, -20], [10, -4], [-10, -4]], W_.call(bodyc))
	else:
		var wide = 1 if v == 1 and r else 0
		p.round_rect(-7 - wide, -21, 14 + wide * 2, 15, 3 if v == 1 else 5, W_.call(bodyc))
	# soft shading on the right side of the torso
	p.tri([[2, -20], [7, -19], [7, -7], [2, -6]], '#00000018')
	if r == 0:
		if v == 0:
			p.line([[-6, -17], [6, -17]], '#fff', 1.6); p.line([[-3, -21], [0, -18], [3, -21]], trim, 1.6)
		if v == 1:
			p.line([[-5, -20], [5, -9]], trim, 2.4)
		if v == 2:
			p.line([[0, -20], [0, -5]], trim, 1.4)
			for y in [-17, -13, -9]:
				p.oval(2.5, y, .9, .9, trim)
	if r > 0 and v == 0:
		p.line([[-4, -21], [3, -10]], trim, 2); p.line([[4, -21], [-3, -10]], trim, 2)
	if r > 0 and v == 1:
		p.tri([[-5, -19], [5, -19], [3, -11], [0, -9], [-3, -11]], trim)
		p.oval(0, -15, 2, 2, '#7ff5ff' if r == 3 else bodyc)
		for s in [-1, 1]:
			p.oval(s * 9, -19, 3.5 + r * .6, 3.5 + r * .4, W_.call(trim))
			if r >= 2:
				p.tri([[s * 8, -21], [s * 15, -27 - r], [s * 12, -18]], trim)
	if r > 0 and v == 2:
		p.line([[0, -20], [0, -5]], trim, 1.4); p.line([[-10, -5], [10, -5]], trim, 1.8)
	p.line([[-7, -10.5], [7, -10.5]], trim, 2)
	if r >= 2:
		p.oval(0, -10.5, 2.2, 2.2, '#7ff5ff')
	if gloves != null:
		var gx: float = -10 - sway * .4
		p.line([[-6, -18], [gx, -12]], W_.call(bodyc), 3.4)
		_glove(p, gloves, gx - .5, -10.5, W_.call(wcols(gloves)[0]))
	p.oval(0, -28, 8.5, 8.5, W_.call('#f1c29a'))
	p.oval(-3.5, -24.5, 1.8, 1.1, '#ff9a8a66') # cheek
	p.arc_fill(0, -30, 9, 3.05, 6.35, hair)
	if helm != null:
		_helmet(p, helm, W_.call(wcols(helm)[0]))
	elif r == 0:
		p.tri([[-8, -31], [-14, -35], [-6, -37]], hair)
		p.line([[-8.5, -33], [8.5, -33]], trim if v == 2 else cape, 2)
		if v == 1:
			p.line([[-8, -34], [8, -34]], bodyc, 4); p.line([[4, -33], [13, -32]], bodyc, 2.4)
	elif v == 0:
		p.tri([[-8, -31], [-15, -36], [-7, -37]], hair)
		p.tri([[-4, -37], [-2, -44 - r], [3, -38]], hair)
		p.line([[-8.5, -33], [8.5, -33]], trim, 2)
		if r >= 2:
			p.oval(0, -34, 2, 2, '#7ff5ff'); p.line([[-8, -33], [-16, -28 + sway]], cape, 2)
	elif v == 1:
		p.arc_fill(0, -31, 10, 3.14, 6.28, bodyc)
		p.line([[-10, -31], [10, -31]], trim, 2)
		p.tri([[-2, -39], [0, -46 - r * 2], [3, -39]], cape if r >= 2 else trim)
		if r >= 2:
			p.tri([[-8, -35], [-15, -45], [-4, -39]], trim); p.tri([[8, -35], [15, -45], [4, -39]], trim)
	else:
		p.arc_fill(-1, -30, 11, 2.4, 6.1, cape)
		p.tri([[-8, -37], [-15, -34], [-10, -27]], cape)
		p.line([[-3, -24], [8, -24]], bodyc if r == 1 else trim, 3.5)
		if r >= 2:
			p.tri([[-2, -40], [1, -47], [5, -40]], trim)
	var eye = '#0bd6ff' if r == 3 else '#222'
	p.oval(2, -27.5, 1.2, 1.7, eye); p.oval(6, -27.5, 1.2, 1.7, eye)
	p.oval(2.4, -28.2, .45, .45, '#fff'); p.oval(6.4, -28.2, .45, .45, '#fff')

## helmet on the hero's head (centre 0,-28), same colours and shape as its bag picture
static func _helmet(p: Painter, it: Dictionary, b: String) -> void:
	var r: int = it.r
	var v: int = int(it.id) % 3
	var e: String = wcols(it)[1]
	var trim: String = GUARD[r]
	var gem: String = GEM[r] if r else e
	if r >= 2: # plume
		p.tri([[-3, -40], [-1 + v, -47 - r], [4, -40]], gem)
	if r == 3: # horns
		for s in [-1, 1]:
			p.tri([[s * 7, -37], [s * 15, -46], [s * 3, -41]], trim)
	p.arc_fill(0, -31.5, 10.5, PI, TAU, b)
	p.arc(0, -31.5, 7.5, 3.6, 4.5, e, 1.4)
	if v == 0: # cheek guard
		p.tri([[-10.5, -31], [-9, -23], [-5, -31]], b)
	elif v == 1: # peak
		p.tri([[7, -33], [15.5, -30], [7, -30]], trim)
	else: # centre ridge
		p.line([[0, -42], [0, -32]], trim, 2)
	p.line([[-11, -31.5], [11, -31.5]], trim, 2.4)
	p.oval(2, -35.5, 1.7, 1.7, gem)

## one gloved fist with its cuff above
static func _glove(p: Painter, it: Dictionary, x: float, y: float, c: String) -> void:
	p.oval(x, y, 3.4, 3.4, c)
	p.line([[x - 3, y - 3], [x + 3, y - 3]], GUARD[it.r], 1.8)
	if it.r:
		p.oval(x, y, 1.1, 1.1, GEM[it.r])

# ---------- the hero, at the origin ----------
static func hero(p: Painter, H: Dictionary, S: Dictionary, T: float, dead: bool, behind: bool, named := true) -> void:
	var w: Dictionary = S.eq.w
	var pt = Data.tier(w.plus)
	var job: String = S.get('job', 'sword')
	var wc: String = Data.AURA[pt] if pt >= 2 else wcols(w)[0]
	p.save()
	p.scale(Data.K, Data.K)
	p.oval(0, 0, 11, 4, '#0006')
	# the ring under the feet shows the class tier
	var tr := int(S.get('tier', 0))
	p.ellipse_line(0, 0, 14, 5.5, Data.TIER_COL[tr], 1.5 + tr * .5)
	if tr >= 1:
		p.ellipse_line(0, 0, 18 + sin(T * 4) * 1.5, 7, Data.TIER_COL[tr], 1.0)
	if tr >= 2:
		p.glow(0, 0, 22, Data.TIER_COL[tr], .35)
	if dead:
		p.rotate(-1.4)
	var bf = H.get('buff', {})
	for i in bf:
		if bf[i] > 0 and not SkillFx.JOBS.has(job): # painted classes have painted buffs (SkillFx.behind)
			var c: String = Data.JBUFF[job][i - 8].c
			p.glow(0, -18, 30 + sin(T * 8 + i) * 3, c, .55)
			p.ellipse_line(0, -2, 20 + fmod(T * 30, 10), 7, c, 1.2)
	if H.rage > 0:
		p.glow(0, -16, 34 + sin(T * 14) * 4, '#ff4a1f', .75)
	if H.rage > 0 and job == 'sword': # flames rising round the feet
		for i in 10:
			var u := fm(T * 1.7 + i * .1)
			var at := Vector2(sin(i * 2.4) * 15, -u * 34)
			var s := 4.5 * (1 - u)
			p.tri([at + Vector2(-s * .7, 0), at + Vector2(0, -s * 2.2), at + Vector2(s * .7, 0), at + Vector2(0, s * .7)], '#ffb03bcc' if i % 2 else '#ff4a1fcc')
	if H.shield > 0 and not SkillFx.JOBS.has(job): # painted classes have a painted shield (SkillFx.worn)
		p.ellipse_line(0, -19, 23, 28, '#8ff4ff', 2.5)
		p.glow(0, -19, 34, '#6fe8ff', .4)
	var bob = absf(sin(T * 13)) * 3 if H.moving else sin(T * 3)
	p.translate(0, -bob)
	p.scale(cos(H.spin * 32) if H.spin > 0 else H.face, 1)
	var hfi = int(fposmod(T, TAU) / TAU * HERO_FRAMES)
	var sw: float = 1 - H.swing / SWING_T if H.swing > 0 else 0.0
	var rolling: bool = H.get('roll', 0.0) > 0
	if rolling: # tumbling: the whole body turns once round its middle, low to the ground
		var u: float = 1 - H.roll / ROLL_T
		p.translate(0, -13 - sin(u * PI) * 4)
		p.rotate(u * TAU)
		p.scale(1.0, .84)
		p.translate(0, 13)
	elif H.swing > 0: # the whole body takes the blow: draw back, step in and lean, then settle
		var pose := _strike_pose(sw)
		p.translate(pose.x, 0)
		p.rotate(pose.y)
		p.scale(1.0 - pose.z * .6, 1.0 + pose.z)
	var full := _full_key(S.eq.a)
	var gripping: bool = full != '' and H.swing <= 0 and _can_grip(w, job)
	if full != '':
		body(p, S.eq.a, T, H.moving, false, S.eq.h, S.eq.g, S.eq.f, job, gripping)
	else:
		p.replay(_hero_body(p, S.eq, H.moving, hfi))
	var ang: float = _blade_angle(sw) if H.swing > 0 else (FULL[full].rest if gripping else -.75)
	var held := _full_hand(full) if full != '' else Vector2(7, -15)
	p.save()
	p.translate(held.x, held.y)
	if job == 'bow' or job == 'mage':
		# ranged: no swing arc; the bow kicks back, the staff thrusts forward
		var kick = sin(sw * PI) if H.swing > 0 else 0.0
		if job == 'bow':
			p.translate((0.0 if full != '' else 5.0) - 2.5 * kick, 0.0 if full != '' else 1.0)
			p.rotate(-.08 if H.swing > 0 else -.2)
		else:
			p.translate(3 * kick, -2 * kick)
			p.rotate(-1.25 + kick * .6)
		_held_weapon(p, w, T, job, S.eq.g, full, gripping)
		p.restore()
		_full_fist(p, full, gripping, S.eq.g)
		p.restore()
		if named:
			_hero_label(p, S, w, pt, job)
		return
	if H.swing > 0 and sw > .22: # the trail only shows once the blade is really moving
		var R: float = 24 + w.r * 3 + pt * 2
		var a0 = p.alpha
		p.alpha = a0 * .75 * clampf((1 - sw) * 2.2, 0, 1)
		p.arc(0, 0, R, -2.4, ang, wc, 6 + pt * 2.5)
		p.arc(0, 0, R, -2.4, ang, '#fff', 2)
		if pt >= 3:
			p.arc(0, 0, R + 8, -2.2, ang, '#ff6a1f' if pt == 4 else '#ff5ad0', 3)
		p.alpha = a0
	p.rotate(ang)
	_held_weapon(p, w, T, job, S.eq.g, full, gripping)
	p.restore()
	_full_fist(p, full, gripping, S.eq.g)
	p.restore()
	if named:
		_hero_label(p, S, w, pt, job)

const SWING_T := .3 # seconds a hero's blow is shown (world.gd sets H.swing to this)
const ROLL_T := .38 # seconds of a dodge roll (the hero cannot be hit while it lasts)

static func _ease_out(k: float) -> float:
	return 1 - pow(1 - clampf(k, 0, 1), 3)

## the body through one blow, sw 0..1: x = step, y = lean (radians, about the feet), z = stretch
static func _strike_pose(sw: float) -> Vector3:
	if sw < .2: # wind-up: pull back and crouch
		var k := _ease_out(sw / .2)
		return Vector3(-2.2 * k, -.14 * k, -.05 * k)
	if sw < .55: # strike: lunge in, lean over the front foot
		var k := _ease_out((sw - .2) / .35)
		return Vector3(lerpf(-2.2, 6.5, k), lerpf(-.14, .24, k), lerpf(-.05, .06, k))
	var k := (sw - .55) / .45 # recover
	return Vector3(lerpf(6.5, 0.0, k), lerpf(.24, 0.0, k), lerpf(.06, 0.0, k))

## the blade's angle through the same blow: back over the shoulder, a fast cut, a short follow-through
static func _blade_angle(sw: float) -> float:
	if sw < .2:
		return lerpf(-2.0, -2.7, _ease_out(sw / .2))
	if sw < .55:
		return lerpf(-2.7, 1.3, _ease_out((sw - .2) / .35))
	return lerpf(1.3, 1.15, (sw - .55) / .45)

## the weapon and the hand holding it, outlined like the body (rebuilt every frame: only the hero).
## A picture hero already has its fist: _full_fist lays it over the grip afterwards.
static func _held_weapon(p: Painter, w: Dictionary, T: float, job: String, gloves = null, full := '', gripping := false) -> void:
	if _weapon_pic(w, job) != null:
		weapon(p, w, T, job, true, FULL[full].reach if gripping else 0.0) # a picture cannot be recorded for outlining
	else:
		p.replay(Painter.outline(p.record(func(): weapon(p, w, T, job)), 1.0))
	if full == '':
		p.replay(Painter.outline(p.record(func(): hand(p, gloves)), 1.0))

## the hand on the weapon, bare or gloved
static func hand(p: Painter, gloves) -> void:
	if gloves == null:
		p.oval(0, 0, 3, 3, '#f1c29a')
	else:
		_glove(p, gloves, 0, 0, wcols(gloves)[0])
static func _hero_label(p: Painter, S: Dictionary, w: Dictionary, pt: int, job: String) -> void:
	var tr := int(S.get('tier', 0))
	var n = 'Lv%d %s' % [S.lv, Data.JTITLE[job][tr]] + (' ✦+%d' % w.plus if w.plus >= 4 else '')
	p.text(n, 0, 8, 5, Data.AURA[pt] if pt >= 2 else Data.TIER_COL[tr] if tr > 0 else '#fff', '#10173a', 1.5)

# ---------- the people at the market, at the origin ----------
static func npc(p: Painter, k: String, T: float) -> void:
	var d: Dictionary = Data.NPCS[k]
	p.save()
	p.scale(Data.K, Data.K)
	p.oval(0, 0, 14, 5, '#0006')
	if k == 'gacha':
		# a capsule machine
		p.round_rect(-12, -22, 24, 22, 4, '#d6204a')
		p.rect(-7, -11, 14, 7, '#5a0f22')
		p.oval(0, -34, 14, 14, '#bfe9ffcc')
		for i in 9:
			p.oval(-8 + (i % 3) * 8 + (i / 3) * 2 - 2, -40 + (i / 3) * 7, 3.6, 3.6, ['#ffd23f', '#4db2ff', '#ff8ad8'][(i + i / 3) % 3])
		p.rect(-9, -50, 18, 4, '#d6204a')
		p.star(10, -46 + sin(T * 3) * 2, 3 + sin(T * 6), '#fff')
	elif k == 'buff': # a keeper of charms with a floating orb
		p.translate(0, -absf(sin(T * 2.2)))
		body(p, {id = 0, r = 3, plus = 0}, T, false, false)
		var oy: float = -22 + sin(T * 3) * 3
		p.glow(14, oy, 14, '#d58bff', .8)
		p.oval(14, oy, 5, 5, '#e9c8ff')
		for i in 3:
			p.star(14 + cos(T * 2 + i * 2.1) * 10, oy + sin(T * 2 + i * 2.1) * 5, 2.2, '#fff')
	else:
		p.translate(0, -absf(sin(T * 2.2)))
		var smith: bool = k == 'forge'
		body(p, {id = 1 if smith else 2, r = 1, plus = 0}, T, false, false)
		if smith: # hammer over an anvil
			var hit: float = absf(sin(T * 3))
			p.line([[7, -16], [16, -22 + hit * 10]], '#8a5a2b', 3)
			p.rect(13, -29 + hit * 10, 9, 8, '#cbd5e1')
			p.rect(10, -9, 18, 5, '#3b4252'); p.rect(15, -4, 8, 5, '#2a2f3a')
		else: # a counter with goods
			p.rect(-17, -9, 34, 10, '#8a5a2b'); p.rect(-18, -11, 36, 3, '#c08a4a')
			p.oval(-9, -13, 3, 3, '#e8375f'); p.oval(0, -13, 3, 3, '#4db2ff'); p.oval(9, -13, 3, 3, '#7ff5ff')
	p.restore()
	p.text('%s %s' % [d.ic, d.n], 0, 8, 5, '#ffe9a3', '#10173a', 1.5)

# ---------- the painted hero (art/hero, made by tools/make_hero.gd) ----------
## An outfit with a full-body picture shows the whole hero from it, in layers: helmet, gloves and
## boots each swap their own layer. Any other outfit is drawn by code. Weapons and wings are separate.
## where the hand holds each weapon picture (share of the picture, printed by make_hero.gd)
const GRIP := {sword_0 = Vector2(0.220, 0.513), sword_1 = Vector2(0.224, 0.551), sword_2 = Vector2(0.228, 0.498)}
## per outfit, from make_hero.gd: the point between the feet; the weapon fist round its painted handle
## (hand, the handle's angle `rest`, where a guard starts `reach`)
const _POSE := {foot = Vector2(0.490, 0.992), hand = Vector2(0.857, 0.631), rest = -0.849, reach = 4.31, tall = 1.115} # every outfit is painted on the same body in the same pose
const FULL := {'0_0': _POSE, '0_1': _POSE, '0_2': _POSE, '1_0': _POSE, '1_1': _POSE, '1_2': _POSE, '2_0': _POSE, '2_1': _POSE, '2_2': _POSE, '3_0': _POSE, '3_1': _POSE, '3_2': _POSE}
## where each weapon picture's handle ends (share of its width): in the hand it is drawn short
const HILT := {sword_0 = .258, sword_1 = .229, sword_2 = .277}
const FULL_H := 44.0 # height of the pictured hero, bare-headed, in body units

## the wings of a legendary outfit (art/fx, painted on black)
static func _wings(v: int) -> Texture2D:
	var path = 'res://art/fx/wings_3_%d.png' % v
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

static func _hpic(name: String) -> Texture2D:
	var path = 'res://art/hero/%s.png' % name
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

## a picture h units tall with its middle at a point
static func _put(p: Painter, tex: Texture2D, at: Vector2, h: float) -> void:
	var w = h * tex.get_width() / tex.get_height()
	p.sprite(tex, Rect2(at.x - w / 2, at.y - h / 2, w, h))

## '3_2' for armour that has a full-body picture, else ''
static func _full_key(a) -> String:
	if a == null:
		return ''
	var key = '%d_%d' % [a.r, int(a.id) % 3]
	return key if FULL.has(key) and _hpic('full_%s_body' % key) != null else ''

static func _full_rect(key: String) -> Rect2:
	var tex = _hpic('full_%s_body' % key)
	var high: float = FULL_H * FULL[key].tall
	var size = Vector2(high * tex.get_width() / tex.get_height(), high)
	return Rect2(-size * FULL[key].foot, size)

## the painted handle is only shown for a sword at rest; it cannot turn with a swing
static func _can_grip(w: Dictionary, job: String) -> bool:
	return job == 'sword' and _weapon_pic(w, job) != null

static func _full_hand(key: String) -> Vector2:
	var r = _full_rect(key)
	return r.position + r.size * FULL[key].hand

## the layer for a worn item: its own painting if there is one, else the base picture's
static func _full_layer(key: String, part: String, it = null, none := '') -> Texture2D:
	if not part in ['body', 'legl', 'legr']:
		key = '3_2' # head, gloves and fist are the same under every outfit
	var name = 'full_%s_%s' % [key, part]
	var own: Texture2D = null
	if it != null:
		own = _hpic('%s_%d' % [name, it.r])
	elif none != '':
		own = _hpic('%s_%s' % [name, none])
	return own if own != null else _hpic(name)

## how far the hem and the cloth of each outfit flutter (body units)
const SWAY := {'0_0': .35, '0_1': .25, '0_2': 1.0, '1_0': .8, '1_1': 1.5, '1_2': 1.6, '2_0': 1.5, '2_1': 1.3, '2_2': 2.1, '3_0': 1.0, '3_1': 1.1, '3_2': 1.4}

## an outfit's picture with its lower cloth swaying like fabric: more at the hem and the far edges, more when running
static func _sway_sprite(p: Painter, tex: Texture2D, r: Rect2, key: String, t: float, moving: bool) -> void:
	var amp: float = SWAY.get(key, 0.0) * (1.6 if moving else 1.0)
	if amp <= 0:
		p.sprite(tex, r)
		return
	var sway = func(uv: Vector2) -> Vector2:
		var low := smoothstep(.5, .78, uv.y) * (1.0 - smoothstep(.8, .86, uv.y)) # the feet stay on the ground
		var edge := .1 + 1.9 * pow(clampf(absf(uv.x - .49) * 2.2, 0.0, 1.0), 2.0) # the cloth at the sides, not the legs
		var wave := sin(t * 3.1 + uv.y * 6.0 + uv.x * 2.5) + .5 * sin(t * 5.3 - uv.y * 9.0)
		return Vector2(wave * amp * low * edge, -absf(wave) * amp * .15 * low)
	p.sprite_sway(tex, r, sway)
## the legs step in turn behind the body
static func _full_body(p: Painter, key: String, t: float, moving: bool, gripping: bool, helm, gloves, boots) -> void:
	var r = _full_rect(key)
	var step = sin(t * 13) if moving else 0.0
	var lift = cos(t * 13) if moving else 0.0
	for side in [['legl', 1.0], ['legr', -1.0]]:
		var move = Vector2(step * 1.6 * side[1], -maxf(0, lift * side[1]) * 2.0)
		_sway_sprite(p, _full_layer(key, side[0], boots), Rect2(r.position + move, r.size), key, t, moving)
	_sway_sprite(p, _hpic('full_%s_body' % key), r, key, t, moving)
	p.sprite(_full_layer(key, 'hands' if gripping else 'swinghands', gloves, 'none'), r)
	p.sprite(_full_layer(key, 'head', helm), r)

static func _full_fist(p: Painter, key: String, gripping := false, gloves = null) -> void:
	if key != '':
		p.sprite(_full_layer(key, 'fist' if gripping else 'swingfist', gloves, 'none'), _full_rect(key))
static func _weapon_pic(it: Dictionary, job: String) -> Texture2D:
	var id = '%s_%d' % [job, int(it.id) % 3]
	return _hpic('%s_m%d' % [id, Data.mat(it.lv)]) if GRIP.has(id) else null

## how the sword in a hero's hand looks when copies of it fall from the sky: its picture, the tint
## its rarity gives and the colour of its light
static func falling_sword(w: Dictionary) -> Dictionary:
	var pt = Data.tier(w.plus)
	var c: String = Data.AURA[pt] if pt >= 2 else wcols(w)[1]
	return {pic = _weapon_pic(w, 'sword'), tint = Color.WHITE.lerp(Color(Data.RAR[w.r].c), [0.0, .15, .25, .35][w.r]), c = Color(c)}

## along +x from the hand, as long as the code-drawn one
static func _painted_weapon(p: Painter, it: Dictionary, t: float, job: String, tex: Texture2D, held := false, reach := 0.0) -> void:
	var r: int = it.r
	var pt = Data.tier(it.plus)
	var grip: Vector2 = GRIP['%s_%d' % [job, int(it.id) % 3]]
	var ln: float = [22, 26, 30, 33][r] + Data.mat(it.lv) * .9
	var w: float = (ln + 4) / (1 - grip.x)
	var h: float = w * tex.get_height() / tex.get_width()
	_wfx_back(p, ln, pt, t)
	var tint = Color.WHITE.lerp(Color(Data.RAR[r].c), [0.0, .15, .25, .35][r])
	var id = '%s_%d' % [job, int(it.id) % 3]
	if held and HILT.has(id):
		# the painted handle is long and would stick out across the body: squeeze it into the fist,
		# pommel just below and guard just above, and let the blade run on from there
		var cut: float = HILT[id]
		var size = tex.get_size()
		var from: float = reach if reach > 0 else 2.7 # where the guard and blade start
		var per: float = (ln + 4 - from) / ((1 - cut) * size.x) # body units per picture pixel
		var high: float = size.y * per
		if reach <= 0: # otherwise the fist is already painted round a handle of its own
			p.sprite(tex, Rect2(-4.2, -grip.y * high, from + 4.2, high), tint, Rect2(0, 0, size.x * cut, size.y))
		p.sprite(tex, Rect2(from, -grip.y * high, ln + 4 - from, high), tint, Rect2(size.x * cut, 0, size.x * (1 - cut), size.y))
	else:
		p.sprite(tex, Rect2(-grip.x * w, -grip.y * h, w, h), tint)
	_wfx_front(p, ln, pt, t)

## the bag picture of a worn piece, if it has been painted (weapons go through weapon())
static func _item_pic(it: Dictionary) -> Texture2D:
	match it.s:
		'a': return _hpic('outfit_%d_%d' % [it.r, int(it.id) % 3])
		'h': return _hpic('helm_%d' % it.r)
		'g': return _hpic('glove_%d' % it.r)
		'f': return _hpic('boot_%d' % it.r)
		'b': return _hpic('belt_%d' % it.r)
		'n': return _hpic('necklace_%d' % it.r)
		'r': return _hpic('ring_%d' % it.r)
	return null

# ---------- gear pictures for the bag / forge ----------
static func gear(p: Painter, it: Dictionary, t: float) -> void:
	var pt = Data.tier(it.plus)
	var pic = _item_pic(it)
	if pic != null:
		if pt >= 2:
			p.glow(0, 0, 22 + sin(t * 6) * 2, Data.AURA[pt], .6)
		_put(p, pic, Vector2.ZERO, minf(30, 30.0 * pic.get_height() / pic.get_width()))
		return
	if it.s == 'w':
		var job: String = G.S.get('job', 'sword')
		p.save()
		if job == 'bow':
			p.translate(5, 0); p.rotate(-.35); p.scale(.85, .85)
		elif job == 'mage':
			p.rotate(-.75); p.scale(.78, .78); p.translate(-20, 0)
		else:
			p.rotate(-.75); p.translate(-17 if job != 'mage' else -19, 4 if job == 'sword' and int(it.id) % 3 == 1 else 0)
		weapon(p, it, t, job)
		p.restore()
	elif it.s == 'a':
		p.save(); p.translate(0, 21); body(p, it, t, false, false); p.restore()
	elif it.s == 'r':
		var c: String = ['#c9ced6', '#d98a4a', '#ffd23f', '#ffb020'][it.r]
		var gem: String = [['#64748b', '#ef4444', '#22c55e'], ['#38bdf8', '#fb7185', '#a3e635'], ['#a855f7', '#f97316', '#06b6d4'], ['#fff', '#ff2d55', '#22d3ee']][it.r][int(it.id) % 3]
		if pt >= 2:
			p.glow(0, 0, 22 + sin(t * 6) * 2, Data.AURA[pt], .6)
		p.ellipse_line(0, 5, 11, 10, c, 3 + it.r * .6)
		var s: float = 4 + it.r * 1.3
		p.tri([[-s, -6], [-s * .5, -6 - s], [s * .5, -6 - s], [s, -6], [0, -1]], gem)
		p.line([[-s * .5, -5 - s], [s * .5, -5 - s]], '#fff', 1)
		if it.r == 3:
			p.tri([[-9, -4], [-15, -13], [-5, -8]], c); p.tri([[9, -4], [15, -13], [5, -8]], c)
		for i in pt * 2:
			var g = t * 1.5 + i * TAU / (pt * 2)
			p.star(cos(g) * 18, sin(g) * 15, 1.2 + pt * .4, Data.AURA[pt])

	else:
		_wear(p, it, t)

## helmet, gloves, belt, boots and necklace: coloured by level material and rarity
static func _wear(p: Painter, it: Dictionary, t: float) -> void:
	var r: int = it.r
	var v: int = int(it.id) % 3
	var pt = Data.tier(it.plus)
	var cols: Array = wcols(it)
	var b: String = cols[0]; var e: String = cols[1]; var g: String = cols[2]
	var trim: String = GUARD[r]
	var gem: String = GEM[r] if r else e
	if pt >= 2:
		p.glow(0, 0, 22 + sin(t * 6) * 2, Data.AURA[pt], .6)
	match it.s:
		'h':
			if r >= 2: # plume
				p.tri([[-4, -9], [-1 + v, -19 - r], [4, -9]], gem)
			if r == 3: # horns
				for s in [-1, 1]:
					p.tri([[s * 9, -5], [s * 17, -17], [s * 5, -10]], trim)
			p.arc_fill(0, 2, 13, PI, TAU, b)
			p.arc(0, 2, 9, 3.5, 4.5, e, 1.6)
			p.round_rect(-15, 1, 30, 5, 2, trim)
			if v == 0: # cheek guards
				for s in [-1, 1]:
					p.tri([[s * 13, 5], [s * 12, 13], [s * 6, 5]], b)
			elif v == 1: # peak
				p.tri([[8, 3], [19, 7], [8, 7]], g)
			else: # centre ridge
				p.line([[0, -11], [0, 1]], trim, 2.4)
			p.oval(0, -3, 2.2, 2.2, gem)
		'g':
			for s in [-1, 1]:
				p.save(); p.translate(s * 8, 0); p.rotate(s * .2)
				for i in 3:
					p.line([[-4 + i * 4, -3], [-4 + i * 4, -11 + absi(i - 1) * 2]], b, 3.6)
				p.line([[-s * 4, 1], [-s * 9, -4]], b, 3.6)
				p.round_rect(-6, -5, 12, 12, 3, b)
				p.round_rect(-6.5, 7, 13, 6, 1.5, trim)
				p.line([[-4, -2], [4, -2]], e, 1.2)
				if r:
					p.oval(0, 2, 2, 2, gem)
				p.restore()
		'b':
			p.round_rect(-18, -5, 36, 10, 3, g)
			p.line([[-17, -3], [17, -3]], b, 1.4)
			p.line([[-17, 3], [17, 3]], b, 1.4)
			for x in [-13, 13]:
				p.oval(x, 0, 1.7, 1.7, e)
			p.round_rect(-8, -8, 16, 16, 3 if v == 0 else 7, trim)
			p.round_rect(-5, -5, 10, 10, 2 if v == 0 else 5, b)
			p.oval(0, 0, 2.8, 2.8, gem)
			if r >= 2:
				for s in [-1, 1]:
					p.tri([[s * 6, 5], [s * 10, 15], [s * 2, 8]], trim)
		'f':
			for q in [[-5, -4, .8], [3, 3, 1.0]]: # the far boot is smaller and higher
				p.save(); p.translate(q[0], q[1]); p.scale(q[2], q[2])
				p.round_rect(-9, -11, 10, 17, 2, b)
				p.round_rect(-9, 0, 20, 8, 4, b)
				p.round_rect(-9.5, 7, 21, 3.5, 1.5, g)
				p.round_rect(-10, -13, 12, 4, 1.5, trim)
				p.line([[-5, -5], [0, -3]], e, 1.2)
				p.line([[-5, -1], [0, 1]], e, 1.2)
				if r >= 2: # little wing
					p.tri([[-8, -4], [-18, -11], [-9, 1]], '#ffffffdd')
				if r:
					p.oval(5, 3, 1.8, 1.8, gem)
				p.restore()
		'n':
			p.ellipse_line(0, -6, 12, 11, trim, 1.8, -.35, PI + .35)
			for i in 5:
				var a = .35 + i * (PI - .7) / 4.0
				p.oval(cos(a) * 12, -6 + sin(a) * 11, 1.6, 1.6, e)
			if v == 1: # fang
				p.tri([[-4, 5], [4, 5], [0, 18 + r]], '#f4f1e4')
				p.round_rect(-4.5, 3, 9, 4, 1.5, trim)
			else: # gem pendant
				var s: float = 4.5 + r * .8
				p.tri([[0, 3], [s, 3 + s], [0, 5 + s * 2], [-s, 3 + s]], b if r == 0 else gem)
				p.tri([[0, 5], [s * .45, 3 + s], [0, 3 + s]], '#ffffffaa')
	if r == 3:
		p.star(11, -11, 2.5 + sin(t * 4), '#fff')
	for i in pt * 2:
		var a = t * 1.5 + i * TAU / (pt * 2)
		p.star(cos(a) * 18, sin(a) * 15, 1.2 + pt * .4, Data.AURA[pt])

# ---------- monsters ----------
static func eyes(p: Painter, x: float, y: float, c := '#ffe14a', r := 1.5, gap := 4.0) -> void:
	p.oval(x, y, r, r * 1.15, c)
	p.oval(x + gap, y, r, r * 1.15, c)

static func monster(p: Painter, m: Dictionary, S: Dictionary, T: float, behind: bool) -> void:
	var f: bool = m.flash > 0
	var is_boss: bool = m.type == 'boss'
	var d: Dictionary = Data.MT[m.type]
	var g: int = m.get('g', 0)
	var s = (2.8 if is_boss else 2.6 if m.get('zb', false) else 2.2 if m.warden else 1.45 if m.elite else 1.0) * (1 + g * .05)
	var die: float = m.get('die', -1.0) # -1 alive, else 0..1 through the death animation
	var atk: float = 1 - m.lunge / ATK_T if m.lunge > 0 and die < 0 else -1.0
	p.save()
	p.scale(Data.K, Data.K)
	p.save()
	p.oval(0, 1, 13 * s, 4 * s, '#0006')
	if die < 0:
		if m.elite: p.glow(0, -14, 34, '#ffd23f', .7)
		if m.warden: p.glow(0, -30, 66, '#ff3bd0', .6)
		if is_boss: p.glow(0, -40, 80, '#c026d3', .45)
	p.scale(s * m.face, s)
	p.save()
	if atk >= 0:
		_attack_pose(p, m.type, atk)
	elif die >= 0:
		_die_pose(p, m.type, die, d.fly == 1)
	# The body is the expensive part. Its look only depends on these few things, so each
	# combination is built once and replayed afterwards (animation is split into BODY_FRAMES steps).
	var tex = _sprite(m.type, m.v)
	if tex != null:
		_sprite_body(p, m, tex, g)
	else:
		var fi = int(fposmod(m.ph, BODY_PERIOD) / BODY_PERIOD * BODY_FRAMES)
		p.replay(_mon_body(p, m.type, m.v, g, m.moving, fi))
	p.restore()
	if atk >= 0:
		_attack_fx(p, m.type, atk, d.rg > 60)
	if die >= 0: # no ice, health bar or name on a falling body
		_die_fx(p, m.type, die)
		p.restore()
		p.restore()
		return
	var top: float = 112.0 if is_boss else ((118.0 if d.fly else 102.0) if m.warden else d.h * (1.4 if m.elite else 1.0))
	if tex != null: # sit the bar just over the picture and its horns or crown
		var sp: Dictionary = SPRITES[m.type]
		var crest: float = [0.0, 7.0, 12.0, 17.0, 17.0][g]
		top = maxf(sp.h + sp.lift, -sp.head[1] + crest) * s + 3
	if m.ice > 0:
		p.oval(0, -26 if d.fly else -14, 18, 19, '#bff4ff99')
		p.tri([[-14, 0], [-10, -14], [-6, 0]], '#e8fcffcc'); p.tri([[7, 0], [13, -19], [17, 0]], '#e8fcffcc')
	p.restore()
	var bw = 70.0 if is_boss or m.warden else 26.0
	var bh = 6.0 if is_boss else 3.0
	p.round_rect(-bw / 2 - .5, -top - .5, bw + 1, bh + 1, 1.5, '#000a')
	var frac: float = max(0, m.hp / m.max)
	if frac > 0:
		p.grad_rect(-bw / 2, -top, bw * frac, bh, '#ffe98a' if m.elite else '#ff8aa0', '#e0a800' if m.elite else '#d61f45')
	var name = ('จ่า ' if m.elite else '') + ((d.n + ' ') if is_boss else (m.warden + ' ') if m.warden else '') + 'Lv%d' % m.lv
	p.text(name, 0, -top - 3, 12 if is_boss else 9, '#ff8a8a' if m.lv > S.lv + 2 else '#ffd23f' if m.elite else '#fff', '#10173a', 2.5)
	p.restore()

static func _draw_mon(p: Painter, m: Dictionary, c: String, k: float, T: float) -> void:
	match m.type:
		'dog':
			p.line([[-11, -12], [-19, -20 + sin(m.ph) * 3]], c, 3.5)
			for q in [[-8, k], [-3, -k], [6, k], [10, -k]]:
				p.line([[q[0], -8], [q[0] + q[1], 0]], c, 3)
			p.oval(0, -11, 12, 6.5, c)
			p.tri([[-10, -15], [-6, -21], [-3, -16], [1, -22], [4, -16]], c)
			p.oval(11, -17, 6.5, 6, c)
			p.tri([[8, -21], [7, -30], [13, -22]], c); p.tri([[13, -22], [17, -29], [17, -19]], c); p.tri([[14, -18], [23, -15], [14, -12]], c)
			p.oval(22, -15, 1.4, 1.4, '#111'); eyes(p, 11, -19, '#ff3b3b', 1.3, 4); p.line([[16, -13], [17, -11]], '#fff', 1)
		'slime':
			var s = sin(m.ph * .8) * (.18 if m.moving else .07)
			p.save(); p.scale(1 + s, 1 - s)
			var pts = []
			for i in 17: # body: a soft dome
				var a = PI + PI * i / 16.0
				pts.append([cos(a) * 14.5, sin(a) * 24 * (0.92 + .08 * cos(a))])
			p.tri(pts, c + 'dd')
			p.oval(-5, -18, 3, 4.5, '#ffffff88'); p.oval(-6.5, -20, 1.2, 1.6, '#ffffffcc')
			eyes(p, 1, -12, '#fff', 3, 8); eyes(p, 2, -11.5, '#101030', 1.5, 8)
			p.line([[2, -6], [5, -4.5], [8, -6]], '#101030', 1.2)
			p.restore(); p.oval(-17, -1, 3, 1.8, c)
		'bat':
			var y = -25 + sin(m.ph * .5) * 3; var w = sin(m.ph * 1.8) * 9
			for s in [-1, 1]:
				p.tri([[s * 4, y], [s * 14, y - 11 - w], [s * 24, y - 4 - w], [s * 19, y - 1 - w * .5], [s * 17, y + 5], [s * 12, y + 2], [s * 8, y + 7], [s * 4, y + 3]], c)
			p.oval(0, y, 6.5, 7.5, c)
			p.tri([[-5, y - 4], [-6, y - 14], [-1, y - 7]], c); p.tri([[5, y - 4], [6, y - 14], [1, y - 7]], c)
			eyes(p, -2.5, y - 2, '#ffdf3b', 1.5, 5)
			p.tri([[-2, y + 2], [-1, y + 6], [0, y + 2]], '#fff'); p.tri([[1, y + 2], [2, y + 6], [3, y + 2]], '#fff')
		'spider':
			for i in 4:
				for s in [-1, 1]:
					var dd = (k if i % 2 else -k) * .6
					p.line([[s * 5, -10], [s * (11 + i * 3.5) + dd, -20 + i * 2.5], [s * (13 + i * 4.5) + dd, 0]], c, 1.8)
			p.oval(-5, -13, 10, 9, c)
			p.tri([[-8, -18], [-5, -12], [-2, -18]], '#ff3b5c'); p.tri([[-8, -8], [-5, -13], [-2, -8]], '#ff3b5c')
			p.oval(7, -10, 6.5, 6, c)
			for q in [[6, -13], [10, -13], [5, -9], [11, -9], [8, -11]]:
				p.oval(q[0], q[1], 1.1, 1.1, '#7ff5ff')
			p.line([[9, -5], [10, -2]], '#fff', 1.2); p.line([[13, -6], [14, -3]], '#fff', 1.2)
		'toad':
			var b = absf(sin(m.ph * .7)) * 5 if m.moving else 0.0
			p.line([[-9, -6], [-15, -2 + b * .3], [-6, 0]], c, 4); p.line([[9, -6], [11, 0], [16, 0]], c, 3)
			p.translate(0, -b)
			p.oval(0, -10, 13, 10, c); p.oval(5, -6, 8 + sin(m.ph * .5) * 1.5, 5, '#e8efb0')
			p.oval(1, -20, 4.5, 4.5, c); p.oval(10, -19, 4.5, 4.5, c)
			eyes(p, 2, -20.5, '#ffd21a', 2.4, 9); eyes(p, 2.5, -20.5, '#111', .9, 9)
			p.line([[4, -11], [14, -12]], '#26340f', 1.3)
			for q in [[-7, -13], [-3, -6], [-9, -7], [-2, -15]]:
				p.oval(q[0], q[1], 1.6, 1.4, '#d8ff5a')
		'shroom':
			p.line([[-4, -5], [-5 + k * .5, 0]], '#d9c8a8', 3.5); p.line([[4, -5], [5 - k * .5, 0]], '#d9c8a8', 3.5)
			p.round_rect(-7, -17, 14, 14, 6, '#f2e6cc')
			eyes(p, 0, -11, '#3a1020', 1.4, 5); p.line([[0, -6], [5, -7]], '#3a1020', 1)
			p.save() # cap: half ellipse 15 x 13
			p.translate(0, -17); p.scale(1, 13.0 / 15.0); p.arc_fill(0, 0, 15, PI, TAU, c)
			p.restore()
			p.oval(0, -17, 15, 2.5, c)
			for q in [[-8, -21, 2.6], [1, -26, 3], [9, -20, 2.2], [-1, -19, 1.5]]:
				p.oval(q[0], q[1], q[2], q[2] * .8, '#fff7e0')
			for i in 3:
				var q = fm(T * .5 + i / 3.0)
				p.oval(-10 + i * 10 + sin(q * 9) * 3, -30 - q * 12, 1.4, 1.4, '#c8ff7acc' if q < .5 else '#c8ff7a55')
		'crab':
			for s in [-1, 1]:
				for i in 3:
					p.line([[s * 8, -8], [s * (15 + i * 3), -11 + i * 2 + (k if i % 2 else -k) * .4], [s * (17 + i * 3), 0]], c, 2.2)
				p.line([[s * 10, -13], [s * 17, -20]], c, 3.5)
				var o = 2 + absf(sin(m.ph * .5)) * 3
				p.tri([[s * 14, -20], [s * 23, -30], [s * 18, -23]], c)
				p.tri([[s * 14, -20], [s * (23 + o), -23], [s * 18, -18]], c)
			p.oval(0, -10, 14, 9, c); p.oval(0, -13, 10, 4.5, '#ffffff2c')
			for x in [-4, 4]:
				p.line([[x, -17], [x, -23]], c, 1.8); p.oval(x, -24, 2.3, 2.3, '#fff'); p.oval(x + .6, -24, 1, 1, '#111')
			p.line([[-4, -7], [0, -5], [4, -7]], '#3a1008', 1.2)
		'ghost':
			var y = sin(m.ph * .35) * 3 - 4
			p.save(); p.translate(0, y)
			var a0 = p.alpha
			p.alpha = a0 * .92
			var pts = [[-11, -6], [-11, -27]]
			for i in 9:
				var a = PI + PI * i / 8.0
				pts.append([cos(a) * 11, -27 + sin(a) * 12])
			pts.append([11, -6])
			for i in 4:
				pts.append([8 - i * 6, -12 + sin(T * 6 + i) * 2]); pts.append([5 - i * 6, -5])
			p.tri(pts, c)
			for yy in [-17, -13]:
				p.line([[-7, yy], [6, yy]], '#8894c8', 1)
			p.line([[-9, -33], [-6, -30]], '#e0304a', 1.4); p.line([[-6, -33], [-9, -30]], '#e0304a', 1.4)
			p.oval(0, -27, 2.6, 3.6, '#1b1440'); p.oval(7, -27, 2.6, 3.6, '#1b1440'); eyes(p, 0, -27, '#ff4d8a', 1, 7)
			p.oval(4, -20, 2, 2.8, '#1b1440')
			p.alpha = a0
			p.restore()
			for i in 2:
				var g = T * 2 + i * 3.14
				p.save(); p.translate(cos(g) * 18, -22 + sin(g) * 6 + y); p.rotate(g)
				p.rect(-3, -4, 6, 8, '#fff'); p.line([[-2, -1], [2, -1]], '#667', .7)
				p.restore()
		'golem':
			p.line([[-8, -9], [-9 + k * .6, 0]], '#4a525f', 4.5); p.line([[8, -9], [9 - k * .6, 0]], '#4a525f', 4.5)
			p.round_rect(-13, -27, 26, 19, 3, c)
			p.line([[-11, -21], [11, -21]], '#00000044', 1.2); p.line([[-11, -14], [11, -14]], '#00000044', 1.2)
			for s in [-1, 1]:
				var y = -12 + sin(m.ph * .6 + s) * 2
				p.line([[s * 13, -23], [s * 19, y]], '#4a525f', 3.5)
				p.rect(s * 19 - 5, y - 3, 10, 10, c)
			p.rect(-8, -39, 17, 11, c); p.rect(-5, -36, 12, 4, '#14100c')
			eyes(p, -1, -34, '#6fffd0', 1.6, 5)
			p.tri([[-3, -27], [1, -21], [5, -27]], '#6fffd0')
			p.glow(1, -25, 8, '#6fffd0', .5)
		'eye':
			var y = -27 + sin(m.ph * .4) * 3
			for i in 5:
				var x = -10 + i * 5
				p.line([[x * .7, y + 8], [x + sin(T * 5 + i) * 3, y + 16], [x + sin(T * 5 + i + 1) * 4, y + 22]], c, 2)
			for i in 6:
				var g = T * .8 + i * 1.047
				p.tri([[cos(g - .25) * 12, y + sin(g - .25) * 12], [cos(g) * 19, y + sin(g) * 19], [cos(g + .25) * 12, y + sin(g + .25) * 12]], '#9ff4ffcc')
			p.oval(0, y, 12, 12, c); p.oval(2, y, 9, 8.5, '#fff'); p.oval(4, y, 5, 5.5, c)
			p.oval(5, y, 1.8, 4.5, '#10061c'); p.oval(2.5, y - 2.5, 1.5, 1.5, '#fff')
		'knight':
			p.line([[-4, -10], [-5 + k, 0]], c, 4.5); p.line([[4, -10], [5 - k, 0]], c, 4.5)
			p.tri([[-8, -26], [-18 + sin(T * 5) * 2, -3], [-4, -8]], '#6b1030')
			p.round_rect(-9, -27, 18, 19, 4, c)
			p.tri([[-4, -23], [0, -26], [4, -23], [0, -14]], '#7ff5ff')
			p.oval(-9, -24, 5, 4, c); p.oval(9, -24, 5, 4, c); p.oval(0, -34, 8, 8, c)
			p.rect(-4, -36, 13, 4.5, '#0b0820'); eyes(p, 0, -34, '#ff3b6b', 1.3, 5)
			p.tri([[-2, -41], [-7, -51], [5, -42]], '#e0304a')
			p.line([[10, -15], [24, -32]], '#d9f6ff', 3); p.line([[8, -19], [15, -13]], '#ffd23f', 2)
			p.oval(-11, -15, 6, 8, '#41507a'); p.oval(-11, -15, 2.5, 3.5, '#ffd23f')
		'imp':
			p.glow(0, -16, 22, c, .6)
			p.line([[-5, -9], [-15, -6], [-18, -15]], c, 2); p.tri([[-21, -14], [-18, -21], [-15, -14]], c)
			p.line([[-3, -7], [-4 + k, 0]], c, 2.8); p.line([[4, -7], [5 - k, 0]], c, 2.8)
			p.oval(0, -11, 7, 6.5, c); p.oval(2, -21, 8, 7.5, c)
			for i in 5:
				var x = -6 + i * 4
				p.tri([[x - 2.5, -25], [x + sin(T * 11 + i * 2) * 3, -34 - (i % 2) * 5], [x + 2.5, -25]], '#ffd23f' if i % 2 else c)
			eyes(p, 2, -21, '#fff6a0', 1.8, 5)
			p.line([[1, -16], [4, -15], [8, -17]], '#3a0a00', 1.1)
			p.tri([[-7, -14], [-17, -24], [-8, -19]], '#7a1030')

# ---------- pet ----------
static func pet(p: Painter, kind: String, face: int, T: float) -> void:
	var c: String = Data.PETS[kind].c
	var b = absf(sin(T * 9)) * 2
	p.save(); p.scale(Data.K, Data.K)
	p.oval(0, 1, 10, 3.5, '#0005'); p.glow(0, -12, 24, c, .6)
	p.translate(0, -b); p.scale(face, 1)
	p.replay(Painter.outline(p.record(func(): _pet_body(p, kind, c, T)), 1.1))
	p.restore()

static func _pet_body(p: Painter, kind: String, c: String, T: float) -> void:
	if kind == 'owl':
		var f = sin(T * 12) * 7
		p.tri([[-5, -24], [-18, -26 - f], [-7, -15]], c); p.tri([[5, -24], [18, -26 - f], [7, -15]], c)
		p.oval(0, -21, 9, 11, '#d9f6ff')
		p.oval(-3, -25, 3.5, 3.5, '#fff'); p.oval(4, -25, 3.5, 3.5, '#fff')
		p.oval(-3, -25, 1.6, 1.6, '#123'); p.oval(4, -25, 1.6, 1.6, '#123')
		p.tri([[-1, -21], [3, -21], [1, -17]], '#ffa526')
	else:
		p.line([[-7, -9], [-14, -18 + sin(T * 8) * 3]], c, 3.5)
		for x in [-5, -1, 3, 6]:
			p.line([[x, -6], [x, 0]], c, 3)
		p.oval(0, -9, 10, 6.5, c); p.oval(7, -18, 8.5, 8, c)
		if kind == 'dog':
			p.oval(1, -20, 3, 5.5, '#d99a43'); p.oval(12, -16, 5, 3.5, '#fff1cc'); p.oval(16, -17, 1.8, 1.8, '#222')
		else:
			p.tri([[0, -22], [1, -31], [7, -25]], c); p.tri([[9, -25], [15, -31], [15, -21]], c)
		p.oval(7, -20, 1.5, 2, '#134e8a'); p.oval(12, -20, 1.5, 2, '#134e8a')

# ---------- painted monsters (art/mon, made by tools/make_sprites.gd) ----------
## monsters that have a picture; the others are still drawn by code.
## h = height in body units, lift = gap above the ground, dx = shift to centre the body, head = for horns and crowns
const SPRITES := {
	slime = {h = 24.0, lift = 0.0, dx = 2.5, head = [0, -22]},
	ghost = {h = 40.0, lift = 4.0, dx = 0.0, head = [5.5, -41]},
	golem = {h = 44.0, lift = 0.0, dx = 0.0, head = [4.5, -42]},
	dog = {h = 30.0, lift = 0.0, dx = 0.0, head = [11, -27]},
	monkey = {h = 32.0, lift = 0.0, dx = -4.0, head = [5.5, -30]},
	bird = {h = 28.0, lift = 14.0, dx = 0.0, head = [5.5, -33]},
	bat = {h = 24.0, lift = 14.0, dx = 0.0, head = [5.5, -34]},
	lizard = {h = 24.0, lift = 0.0, dx = 0.0, head = [14.5, -23]},
	snake = {h = 32.0, lift = 0.0, dx = 0.0, head = [8.5, -31]},
	spider = {h = 26.0, lift = 0.0, dx = 0.0, head = [9.5, -20]},
	toad = {h = 27.0, lift = 0.0, dx = 0.0, head = [9, -25]},
	shroom = {h = 32.0, lift = 0.0, dx = 0.0, head = [0, -31]},
	crab = {h = 28.0, lift = 0.0, dx = 0.0, head = [5, -21]},
	eye = {h = 34.0, lift = 10.0, dx = 0.0, head = [3, -38]},
	knight = {h = 44.0, lift = 0.0, dx = 0.0, head = [2, -39]},
	imp = {h = 36.0, lift = 0.0, dx = -1.5, head = [4.5, -29]},
	boss = {h = 40.0, lift = 0.0, dx = 0.0, head = [4, -37]},
	# the zone bosses of Khao Tang Kuan and the mermaid beach, cut from their character sheets
	kingmonkey = {h = 40.0, lift = 0.0, dx = 0.0, head = [6, -38]},
	nangngueak = {h = 44.0, lift = 4.0, dx = 0.0, head = [0, -42]},
	stonelizard = {h = 36.0, lift = 0.0, dx = 0.0, head = [26, -33]},
	abyssknight = {h = 48.0, lift = 0.0, dx = 0.0, head = [0, -40]},
}
## monsters that hit with an arm: its shoulder (share of the picture, printed by make_sprites.gd)
## and the angle it is raised to, then swung down to; big = how much it swells so it can be seen
const ARMS := {
	monkey = {at = Vector2(.686, .542), up = -2.4, down = -1.0, big = 1.3},
	boss = {at = Vector2(.835, .52), up = -2.3, down = -.8, big = 1.2},
	imp = {at = Vector2(.681, .662), up = -2.3, down = -1.1, big = 1.8},
	knight = {at = Vector2(.206, .563), up = -1.7, down = .2, big = 1.3},
	golem = {at = Vector2(.774, .624), up = -2.2, down = -.9, big = 1.9},
	crab = {at = Vector2(.672, .568), up = -.7, down = .8, big = 1.35},
}
static var _tex_cache = {}

static func _sprite(type: String, v: int, part := '') -> Texture2D:
	if not SPRITES.has(type):
		return null
	var path = 'res://art/mon/%s_%d%s.png' % [type, v, part]
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

## one still picture, brought to life by moving, squashing and tilting it
static func _sprite_body(p: Painter, m: Dictionary, tex: Texture2D, g: int) -> void:
	var d: Dictionary = SPRITES[m.type]
	var h: float = d.h
	var w: float = h * tex.get_width() / tex.get_height()
	p.save()
	var s = sin(m.ph * .8) * (.12 if m.moving else .04)
	match m.type:
		'slime':
			p.scale(1 + s, 1 - s)
		'ghost', 'bird', 'bat', 'eye', 'nangngueak': # floating
			p.translate(0, sin(m.ph * .35) * 3)
			p.rotate(sin(m.ph * .35 + 1) * .05)
		_:
			p.translate(0, -absf(sin(m.ph)) * 2 if m.moving else 0.0)
			p.rotate(sin(m.ph) * .05 if m.moving else 0.0)
			p.scale(1 - s * .2, 1 + s * .2)
	var tint = Color.WHITE if m.flash > 0 else Color(_gc('#ffffff', g))
	var die: float = m.get('die', -1.0)
	var r = Rect2(d.dx - w / 2, -h - d.lift, w, h)
	if die >= 0 and _die_sprite(p, m, tex, r, tint, die):
		p.restore()
		return
	if m.lunge > 0 and die < 0 and ARMS.has(m.type):
		_swing_arm(p, m, r, tint)
	else:
		p.sprite(tex, r, tint)
	if g > 0:
		p.replay(Painter.outline(p.record(func(): _grade_deco(p, m, g, d.head)), 1.2))
	p.restore()

## the body without its arm, then the arm turned round the shoulder: raise, chop, hold, lower
static func _swing_arm(p: Painter, m: Dictionary, r: Rect2, tint: Color) -> void:
	var arm: Dictionary = ARMS[m.type]
	var a = 1 - m.lunge / ATK_T
	var turn: float
	if a < .4:
		turn = arm.up * smoothstep(0, .4, a)
	elif a < .55:
		turn = lerpf(arm.up, arm.down, (a - .4) / .15)
	elif a < .72:
		turn = arm.down
	else:
		turn = arm.down * (1 - smoothstep(.72, 1, a))
	p.sprite(_sprite(m.type, m.v, '_body'), r, tint)
	var at: Vector2 = r.position + r.size * arm.at
	p.save()
	p.translate(at.x, at.y)
	p.rotate(turn)
	var swell: float = lerpf(1, arm.big, smoothstep(0, .35, a) * (1 - smoothstep(.72, 1, a)))
	p.scale(swell, swell)
	p.translate(-at.x, -at.y)
	p.sprite(_sprite(m.type, m.v, '_arm'), r, tint)
	p.restore()

# ---------- attacking and dying ----------
## Units are the monster's own, +x is the way it faces. a and q run from 0 to 1.
const ATK_T := .45 # seconds one attack is shown (world.gd sets m.lunge to this)
const DIE_T := .9
const BOSS_DIE_T := 1.4

## wind up, strike, come back: -1..0 while pulling back, then 0..1..0 for the hit
static func _swing(a: float) -> float:
	if a < .3:
		return -sin(a / .3 * PI / 2)
	if a < .55:
		return lerpf(-1, 1, (a - .3) / .25)
	return 1 - (a - .55) / .45

static func _attack_pose(p: Painter, type: String, a: float) -> void:
	var k = _swing(a)
	var back = maxf(-k, 0); var hit = maxf(k, 0)
	if ARMS.has(type) or type in ['kingmonkey', 'stonelizard', 'abyssknight']: # the arm does the hitting, the body only leans into it
		_strike(p, back, hit, 3, 0.0, .06)
		return
	match type:
		# flyers may leave their height; everything else keeps its feet on the ground
		'ghost', 'nangngueak': # draw back, then swoop
			_turn(p, 20, hit * 13 - back * 5, hit * 3, hit * .25 - back * .18)
		'bird': # dive beak first
			_turn(p, 26, hit * 15 - back * 6, hit * 9 - back * 4, hit * .4 - back * .2)
		'bat': # swoop under
			_turn(p, 28, hit * 14 - back * 6, hit * 8 - back * 3, hit * .2 - back * .15)
		'eye': # shrink to focus, then flare
			_turn(p, 30, -back * 4, 0, sin(a * 45) * .1 * back)
			_grow(p, 30, 1 - back * .15 + hit * .2)
		'toad': # swell up, then spit
			var puff = sin(minf(a / .45, 1) * PI / 2) if a < .45 else maxf(0, 1 - (a - .45) * 4)
			p.translate(-hit * 3, 0)
			p.scale(1 + puff * .22, 1 + puff * .16)
		'shroom': # squash down and burst
			p.scale(1 + back * .2 - hit * .1, 1 - back * .2 + hit * .15)
		'snake': # coil up, then shoot forward
			_strike(p, back, hit, 13, .2, 0.0)
		'slime': # gather, then stretch into the target
			_strike(p, back, hit, 13, .28, 0.0)
		'spider': # draw back and stab
			_strike(p, back, hit, 11, .1, .08)
		_: # dog, lizard: lunge
			_strike(p, back, hit, 13, .12, .07)

## a blow along the ground: pull back and bunch up, then dash forward, stretched and leaning in
static func _strike(p: Painter, back: float, hit: float, reach: float, stretch: float, lean: float) -> void:
	p.translate(hit * reach - back * reach * .35, 0)
	p.rotate(hit * lean - back * lean * .5)
	p.scale(1 - back * stretch * .6 + hit * stretch, 1 + back * stretch * .4 - hit * stretch * .6)

## move and turn around a point h above the feet
static func _turn(p: Painter, h: float, x: float, y: float, a: float) -> void:
	p.translate(x, y - h)
	p.rotate(a)
	p.translate(0, h)

static func _grow(p: Painter, h: float, s: float) -> void:
	p.translate(0, -h)
	p.scale(s, s)
	p.translate(0, h)

## what the hit looks like: claws, jaws, a splash, a ground slam, or what leaves a shooter
static func _attack_fx(p: Painter, type: String, a: float, ranged: bool) -> void:
	if a < .4:
		return
	var q = (a - .4) / .6
	var a0 = p.alpha
	p.alpha = a0 * (1 - q * q)
	match type:
		'slime':
			_splash(p, 24, -6, q, '#8fd0ff')
		'golem':
			_quake(p, 24, q, '#ffe9c4', '#c9a878')
		'boss':
			_quake(p, 18, q, '#ff8ad8', '#c9a878')
			p.ellipse_line(18, -1, 4 + q * 38, 1.5 + q * 12, '#ffe45c', 2)
		'dog', 'bat', 'lizard': # two rows of teeth snapping shut
			var gap = 11 * maxf(0, 1 - q * 2.2) + 1
			var y: float = {dog = -16.0, bat = -17.0, lizard = -13.0}[type]
			for i in 4:
				var x = 22 + i * 4.0
				p.tri([[x - 2, y - gap - 5], [x + 2, y - gap - 5], [x, y - gap]], '#ffffff')
				p.tri([[x - 2, y + gap + 5], [x + 2, y + gap + 5], [x, y + gap]], '#ffffff')
			if type == 'bat':
				for i in 3:
					p.oval(24 + i * 5, y + 4 + q * (10 + i * 3), 1.5, 2.2, '#ff3b5c')
		'monkey': # claw marks, top to bottom
			for i in 3:
				var x = 17 + i * 6.0
				p.line([[x, -30], [x - 7, -30 + 24 * minf(q * 2.5, 1)]], '#ffe9a3', 2.2)
		'bird': # a peck
			p.star(27, -13, 4 + q * 8, '#ffe45c')
			for i in 3:
				p.line([[12 - i * 6, -36 - i * 4], [22 - i * 6, -22 - i * 3]], '#ffffffaa', 1.4)
		'snake', 'toad': # venom
			var c: String = '#9dff5a' if type == 'toad' else '#7ff5d0'
			for i in 5:
				p.oval(16 + q * 22 - i * 3.5, -17 + sin(i * 2.3 + q * 5) * (2 + i), 4.2 - i * .6, 4.2 - i * .6, c)
		'spider': # a web thrown over the target
			var r = 4 + q * 11
			for i in 8:
				var g = i * TAU / 8
				p.line([[26, -12], [26 + cos(g) * r, -12 + sin(g) * r]], '#ffffff', .9)
			for k2 in [.5, 1.0]:
				p.ellipse_line(26, -12, r * k2, r * k2, '#ffffff', .9)
		'shroom': # a cloud of spores
			p.glow(10, -22, 12 + q * 20, '#c8ff7a', .55)
			for i in 12:
				var g = i * TAU / 12
				p.oval(8 + cos(g) * (6 + q * 24), -22 + sin(g) * (4 + q * 15), 2.4 * (1 - q) + .8, 2.4 * (1 - q) + .8, '#c8ff7a' if i % 2 else '#ff9ad0')
		'crab': # both pincers closing
			for s in [-1, 1]:
				var y = -12 + s * (11 * maxf(0, 1 - q * 2) + 1)
				p.arc(25, y, 8, .2 if s < 0 else PI + .2, PI - .2 if s < 0 else TAU - .2, '#ffd0b0', 3)
			p.star(30, -12, 3 + q * 7, '#ffffff')
		'eye': # rings and a short beam
			p.glow(10, -28, 10 + q * 16, '#d58bff', .9)
			p.line([[9, -28], [14 + q * 22, -27]], '#f0d0ff', 4 * (1 - q) + .5)
			for i in 2:
				p.ellipse_line(12 + q * 14 + i * 6, -28, 3 + q * 4, 6 + q * 8, '#d58bff', 1.4)
		'knight': # one wide sword arc
			p.arc(8, -22, 26, -1.9 + q * .8, -.2 + q * 1.4, '#d9f6ff', 6 * (1 - q) + 1)
			p.arc(8, -22, 29, -1.7 + q * .8, -.3 + q * 1.4, '#7ff5ff', 1.6)
		'imp': # a ring of fire
			p.glow(28, -16, 8 + q * 10, '#ff7a1f', .7)
			for i in 8:
				var g = i * TAU / 8 + q * 3
				var at = Vector2(28 + cos(g) * (5 + q * 11), -16 + sin(g) * (5 + q * 10))
				p.tri([[at.x - 3, at.y + 2], [at.x, at.y - 7], [at.x + 3, at.y + 2]], '#ffd23f' if i % 2 else '#ff5a2a')
		'ghost':
			p.glow(14, -18, 8 + q * 12, '#ff8ad8', .9)
			p.star(16, -18, 4 + q * 5, '#ff8ad8')
		_:
			var at = Vector2(14, -18) if ranged else Vector2(24, -16)
			p.star(at.x, at.y, 4 + q * 5, '#ffffff')
	p.alpha = a0

static func _splash(p: Painter, x: float, y: float, q: float, c: String) -> void:
	for i in 6:
		var g = -PI + i * PI / 5.0
		p.oval(x + cos(g) * 14 * q, y + sin(g) * 14 * q, 2.6 * (1 - q) + .6, 2.6 * (1 - q) + .6, c)

static func _quake(p: Painter, x: float, q: float, ring: String, dust: String) -> void:
	p.ellipse_line(x, -1, 6 + q * 22, 2 + q * 7, ring, 2.5)
	for i in 5:
		p.oval(x - 10 + i * 5 + (i - 2) * q * 8, -2 - sin(q * PI) * (4 + i % 3 * 4), 2.2, 2.2, dust)

## how the whole body moves as it goes down; the last part fades out (actor.gd).
## Deaths that cut the picture up are in _die_sprite.
static func _die_pose(p: Painter, type: String, q: float, fly: bool) -> void:
	var e = smoothstep(0, .6, q)
	var shake = sin(q * 70) * maxf(0, .3 - q) * 6
	match type:
		'slime': # melts into a puddle
			var melt = 1 - pow(1 - q, 3)
			p.scale(1 + melt * .9, 1 - melt * .85)
		'ghost', 'nangngueak': # drawn up and away
			p.translate(sin(q * 18) * 3 * (1 - q), -q * 30)
			p.scale(1 - q * .75, 1 + q * .6)
		'golem', 'knight': # shudders, then falls to bits
			p.translate(shake, 0)
		'crab': # its legs give out and it sinks flat
			p.translate(shake, 0)
			p.scale(1 + e * .18, 1 - e * .38)
		'dog': # cowers, then turns tail and runs
			var cower = sin(minf(q / .3, 1) * PI)
			var run = maxf(0, (q - .3) / .7)
			p.translate(-run * 46, -absf(sin(run * PI * 4)) * 5)
			p.scale((1.0 if q < .3 else -1.0) * (1 + cower * .1), 1 - cower * .25)
		'monkey': # sent flying head over heels, lands in a heap
			var t = minf(q / .55, 1)
			_turn(p, 14, -t * 18, -sin(t * PI) * 22, -t * TAU)
			if t >= 1:
				p.scale(1.15, .72)
		'bird': # spins out of the air
			var t = minf(q / .65, 1)
			_turn(p, 28, sin(t * 9) * 7 * (1 - t), t * t * 26, t * TAU * 2)
			_grow(p, 28, 1 - t * .25)
		'spider': # flips over and curls up tight
			var t = minf(q / .5, 1)
			_turn(p, 12, shake, -sin(t * PI) * 12, t * PI)
			_grow(p, 12, 1 - smoothstep(.4, .75, q) * .35)
		'toad': # swells until it bursts
			var puff = smoothstep(0, .45, q)
			p.translate(shake * .5, 0)
			p.scale(1 + puff * .45, 1 + puff * .5)
		'shroom': # wilts and droops
			p.rotate(e * .3)
			p.scale(1 + e * .1, 1 - e * .5)
		'eye': # drops, then the lid shuts
			p.translate(shake, e * 8)
			p.translate(0, -27)
			p.scale((1 + e * .3) * (1 - smoothstep(.55, .85, q)), 1 - smoothstep(.1, .55, q) * .93)
			p.translate(0, 27)
		'imp', 'boss':
			p.translate(shake * (1.0 if type == 'imp' else 2.0), 0)
		'snake', 'lizard', 'bat':
			pass
		_: # drawn by code: knocked over backwards
			var t = minf(q / .55, 1)
			p.translate(-t * 5 - 13, -sin(t * PI) * 8 + (t * t * 16 if fly else 0.0))
			p.rotate(-t * t * 1.5)
			p.translate(13, 0) # it tips over its hind end, so it stays above the ground

## deaths that need the picture in pieces or in another colour; false = draw it as usual
static func _die_sprite(p: Painter, m: Dictionary, tex: Texture2D, r: Rect2, tint: Color, q: float) -> bool:
	match m.type:
		'golem':
			_break_apart(p, tex, r, tint, q)
		'knight': # the empty armour clatters down into a heap
			var size = tex.get_size()
			for i in range(3, -1, -1):
				var t = clampf((q - .12 - (3 - i) * .05) / .35, 0, 1)
				var h = r.size.y / 4
				var y = r.position.y + h * i + h / 2
				var land = -h * .4 - (3 - i) * 2.5
				p.save()
				p.translate(r.get_center().x + [9, -8, 6, -2][i] * t, lerpf(y, land, t * t))
				p.rotate([1.2, -.7, .35, -.1][i] * t)
				p.sprite(tex, Rect2(-r.size.x / 2, -h / 2, r.size.x, h), tint, Rect2(0, size.y / 4 * i, size.x, size.y / 4))
				p.restore()
		'snake': # writhes, then the head drops and it goes limp
			var n = 16
			var size = tex.get_size()
			var w = r.size.x / n
			for i in n:
				var u = (i + .5) / n # 0 = tail, 1 = head
				var fall = smoothstep(0, .3, q - (1 - u) * .3)
				var h = r.size.y * (1 - fall * .58)
				var wave = absf(sin(u * 9 - q * 24)) * 5 * maxf(0, 1 - q * 1.7)
				var x = r.position.x + w * i * (1 + fall * .25) - r.size.x * fall * .12 # stretches out as it lies down
				p.sprite(tex, Rect2(x, r.end.y - h - wave, w * (1 + fall * .25), h), tint, Rect2(size.x / n * i, 0, size.x / n, size.y))
		'lizard': # drops its tail, which keeps wriggling, and slumps
			var size = tex.get_size()
			var cut = .36
			var e = smoothstep(0, .5, q)
			var at = r.position.x + r.size.x * cut
			p.save()
			p.translate(at - e * 10, r.end.y)
			p.rotate(sin(q * 40) * .3 * (1 - q))
			p.sprite(tex, Rect2(-r.size.x * cut, -r.size.y, r.size.x * cut, r.size.y), tint, Rect2(0, 0, size.x * cut, size.y))
			p.restore()
			var h = r.size.y * (1 - e * .45)
			p.sprite(tex, Rect2(at + e * 3, r.end.y - h, r.size.x * (1 - cut), h), tint, Rect2(size.x * cut, 0, size.x * (1 - cut), size.y))
		'crab': # the big pincer drops off
			var arm: Dictionary = ARMS.crab
			var e = smoothstep(.1, .55, q)
			var at: Vector2 = r.position + r.size * arm.at
			p.sprite(_sprite(m.type, m.v, '_body'), r, tint)
			p.save()
			p.translate(at.x + e * 11, at.y + e * e * 7 - sin(e * PI) * 12)
			p.rotate(e * 1.25)
			p.translate(-at.x, -at.y)
			p.sprite(_sprite(m.type, m.v, '_arm'), r, tint)
			p.restore()
		'bat': # bursts into little bats that scatter
			if q < .18:
				p.sprite(tex, r, tint)
			else:
				var t = (q - .18) / .82
				var size = r.size * (.42 - t * .15)
				for i in 5:
					var g = -PI / 2 + (i - 2) * .75
					var at = r.get_center() + Vector2(cos(g), sin(g)) * t * 34 + Vector2(0, sin(t * 22 + i * 2) * 3)
					p.sprite(tex, Rect2(at - size / 2, size), tint)
		'toad': # gone once it has burst
			if q < .45:
				p.sprite(tex, r, tint)
		'shroom': # turns brown as it wilts
			p.sprite(tex, r, tint * Color.WHITE.lerp(Color('#8a6a4a'), smoothstep(0, .55, q)))
		'imp': # burns away from the head down
			var t = smoothstep(.1, .7, q)
			var dark = tint * Color.WHITE.lerp(Color('#6a2018'), smoothstep(0, .35, q))
			var size = tex.get_size()
			var top = r.position.y + r.size.y * t
			p.sprite(tex, Rect2(r.position.x, top, r.size.x, r.size.y * (1 - t)), dark, Rect2(0, size.y * t, size.x, size.y * (1 - t)))
			for i in 7:
				var x = r.position.x + r.size.x * (i + .5) / 7
				var high = (5 + (i * 3) % 7 + sin(q * 40 + i) * 2) * (1 - q)
				p.tri([[x - 3, top + 2], [x, top - high], [x + 3, top + 2]], '#ffd23f' if i % 2 else '#ff5a2a')
		'boss': # swallowed by the ground
			var t = smoothstep(.15, .85, q)
			var size = tex.get_size()
			p.sprite(tex, Rect2(r.position.x, r.position.y + r.size.y * t, r.size.x, r.size.y * (1 - t)), tint * Color.WHITE.lerp(Color('#7a3a9a'), t), Rect2(0, 0, size.x, size.y * (1 - t)))
		_:
			return false
	return true

static func _die_fx(p: Painter, type: String, q: float) -> void:
	var a0 = p.alpha
	p.alpha = a0 * (1 - q * q)
	match type:
		'slime':
			for i in 7:
				var side = (i - 3) / 3.0
				p.oval(side * (10 + q * 26), -4 - sin(minf(q * 1.4, 1) * PI) * (10 + i % 3 * 8), 2.4, 2.4, '#8fd0ff')
		'ghost': # loose exam papers drift down
			for i in 5:
				p.save()
				p.translate((i - 2) * 10 + sin(q * 7 + i) * 6, -34 + q * 34 + i % 2 * 6)
				p.rotate(q * 5 + i)
				p.rect(-3, -4, 6, 8, '#ffffff'); p.line([[-2, -1], [2, 2]], '#e0304a', 1)
				p.restore()
		'golem', 'knight': # dust from the fall
			for i in 6:
				p.oval((i - 2.5) * (7 + q * 7), -3 - q * 6, 3 + q * 4, 2 + q * 3, '#c9a87899')
			if type == 'knight': # the light inside it leaves
				p.glow(0, -16 - q * 30, 9 * (1 - q) + 3, '#7ff5ff', .9)
		'crab': # foam
			for i in 9:
				var up = fposmod(q * 1.6 + i * .23, 1.0)
				p.ellipse_line(7 + (i % 5 - 2) * 4 + sin(up * 8 + i) * 2, -9 - up * 18, 1.2 + i % 3, 1.2 + i % 3, '#ffffff', .9)
		'dog': # dust kicked up as it flees
			if q > .3:
				for i in 4:
					p.oval(-(q - .3) * 40 + i * 8, -3 - i % 2 * 3, 3.5 + i, 2.5 + i * .6, '#c9a87899')
		'monkey': # seeing stars
			if q > .5:
				for i in 3:
					var g = q * 14 + i * TAU / 3
					p.star(-18 + cos(g) * 11, -27 + sin(g) * 4, 3.2, '#ffe45c')
		'bird': # feathers float down
			for i in 8:
				var g = i * TAU / 8
				p.save()
				p.translate(cos(g) * (6 + q * 24) + sin(q * 9 + i) * 3, -28 + sin(g) * (4 + q * 14) + q * q * 22)
				p.rotate(g + q * 6)
				p.oval(0, 0, 4, 1.5, '#8a7ac8' if i % 2 else '#d8d0f0')
				p.restore()
		'bat':
			if q > .15:
				for i in 7:
					var g = i * TAU / 7
					p.oval(cos(g) * (4 + q * 16), -26 + sin(g) * (3 + q * 12), 6 * (1 - q) + 1, 5 * (1 - q) + 1, '#4a2a6699')
		'snake':
			for i in 3:
				p.oval(14 + i * 5, -2 - sin(minf(q * 2, 1) * PI) * (3 + i * 2), 2 - i * .3, 2 - i * .3, '#7ff5d0')
		'lizard':
			_quake(p, 6, minf(q * 1.3, 1), '#ffffff00', '#c9a878')
		'spider': # a few threads
			for i in 5:
				var x = (i - 2) * 7.0
				p.line([[x, -34 + q * 18 + i % 2 * 6], [x + sin(q * 8 + i) * 3, -22 + q * 18]], '#ffffffcc', .8)
		'toad': # the burst
			if q > .45:
				var t = (q - .45) / .55
				p.glow(0, -15, 14 + t * 20, '#9dff5a', .8)
				for i in 12:
					var g = i * TAU / 12
					p.oval(cos(g) * (8 + t * 30), -15 + sin(g) * (6 + t * 20) + t * t * 14, 3.5 * (1 - t) + 1, 3.5 * (1 - t) + 1, '#9dff5a' if i % 2 else '#4a9a3a')
		'shroom': # a last puff of spores
			for i in 10:
				p.oval((i - 4.5) * (3 + q * 5), -14 - q * 24 - i % 3 * 5, 1.8, 1.8, '#c8ff7a' if i % 2 else '#ff9ad0')
		'eye':
			if q > .55:
				var t = (q - .55) / .45
				p.star(0, -19, 3 + sin(t * PI) * 11, '#f0d0ff')
		'imp': # ash and smoke
			p.oval(0, -1, 4 + q * 9, 1.5 + q * 2, '#3a2a28')
			for i in 5:
				p.oval((i - 2) * 6 + sin(q * 9 + i) * 3, -12 - q * 26 - i % 3 * 4, 3 + q * 3, 3 + q * 3, '#4a3a4a88')
		'boss':
			p.ellipse_line(0, -1, 16 + q * 14, 5 + q * 4, '#c026d3', 2.5)
			for i in 9:
				var up = fposmod(q * 1.4 + i * .19, 1.0)
				p.glow((i - 4) * 5 + sin(up * 7 + i) * 3, -2 - up * 38, 7 * (1 - up) + 2, '#c026d3', .8)
		_:
			p.oval(0, -14 - q * 26, 5 - q * 2, 6 - q * 2, '#e8f4ffcc') # its spirit leaves
	p.alpha = a0

## the picture cut into blocks that tumble to the ground
static func _break_apart(p: Painter, tex: Texture2D, r: Rect2, tint: Color, q: float) -> void:
	var t = clampf((q - .15) / .6, 0, 1)
	var size = r.size / 3
	var src = tex.get_size() / 3
	for row in 3:
		for col in 3:
			var at = r.position + size * Vector2(col, row) + size / 2
			var drop = -size.y / 2 - at.y # how far down until the block lands
			var to = at + Vector2((col - 1) * 14 * t + (row - 1) * 3 * t, minf(drop, -sin(t * PI) * (4 + (col + row) % 3 * 3) + drop * t * t))
			p.save()
			p.translate(to.x, to.y)
			p.rotate((col - 1 + (row - 1) * .5) * t * 1.3)
			p.sprite(tex, Rect2(-size / 2, size), tint, Rect2(src * Vector2(col, row), src))
			p.restore()

const BODY_FRAMES = 24
const BODY_PERIOD = 4 * PI # m.ph grows 9/s, so one loop of the animation is ~1.4 s
static var _body_cache = {}

static func _body(p: Painter, m: Dictionary, f: bool, is_boss: bool, T: float) -> void:
	var hop = absf(sin(m.ph)) * 3 if m.moving else 0.0
	var k = sin(m.ph * 1.2) * 4 if m.moving else 0.0
	var g: int = m.get('g', 0)
	if Data.TINT.has(m.type):
		var c: String = '#ffffff' if f else _gc(Data.TINT[m.type][m.v], g)
		_draw_mon(p, m, c, k, T)
	elif m.type == 'monkey' or is_boss:
		p.translate(0, -hop * (.4 if is_boss else 1.0))
		var c: String = '#ffffff' if f else ('#4a2a66' if is_boss else _gc(['#8a5598', '#9a5a3a', '#4a6a9a'][m.v], g))
		p.line([[-6, -6], [-15, -6], [-16, -20], [-10, -18]], c, 2.5)
		p.oval(-1, -8, 8, 7, c); p.oval(-5, -2, 3, 3, c); p.oval(5, -2, 3, 3, c)
		p.oval(0, -19, 3, 3, c); p.oval(13, -19, 3, 3, c)
		p.oval(6.5, -17, 7, 6.5, c); p.oval(7.5, -15.5, 5, 4.5, '#eac7da')
		p.oval(5.5, -17, 1.4, 1.6, '#12e6f5'); p.oval(10, -17, 1.4, 1.6, '#12e6f5')
		if is_boss:
			p.tri([[0, -22], [1, -32], [5, -26], [7, -35], [9, -26], [13, -32], [13, -22]], '#ffd23f')
			p.tri([[-4, -12], [-12, -24], [-7, -22], [-6, -30], [0, -17]], '#6ff0ff')
	elif m.type == 'bird':
		var y = -26 + sin(m.ph * .5) * 3; var w = sin(m.ph * 1.6) * 11
		var c: String = '#ffffff' if f else _gc(['#3b2f6b', '#6b2f3f', '#1f5a5a'][m.v], g)
		p.tri([[-3, y], [-17, y - w - 3], [-8, y + 5]], c); p.tri([[1, y], [-4, y - w - 10], [7, y + 2]], c)
		p.oval(0, y, 8, 6, c); p.oval(7, y - 3, 5, 4.5, c)
		p.tri([[11, y - 4], [17, y - 2], [11, y]], '#ffb52e'); p.oval(8, y - 4, 1.4, 1.5, '#ff4d6d')
	elif m.type == 'lizard':
		var c: String = '#ffffff' if f else _gc(['#66804f', '#8a6a45', '#4f6f80'][m.v], g)
		var kk = sin(m.ph * .6) * (3.0 if m.moving else 0.0)
		p.line([[-10, -6], [-18, -4 + kk], [-27, -7 - kk]], c, 4)
		p.line([[-7, -6], [-7 + kk, 0]], c, 3); p.line([[6, -6], [6 - kk, 0]], c, 3)
		p.oval(0, -8, 13, 7, c); p.oval(14, -10, 7, 5, c); p.oval(16, -12, 1.4, 1.4, '#ffe14a')
		for x in [-8, -1, 6]:
			p.tri([[x - 5, -11], [x - 1, -22], [x + 4, -18], [x + 5, -11]], '#b4bcc9')
	else: # snake
		var c: String = '#ffffff' if f else _gc(['#2fae8f', '#b0502f', '#7a4ac0'][m.v], g)
		var pts = []
		for i in 7:
			pts.append([-20 + i * 4.5, -4 + sin(m.ph * .7 + i) * 3.5])
		pts.append([8, -13]); pts.append([7, -19])
		p.line(pts, c, 6); p.line(pts, '#ffffff66', 1.5)
		p.oval(9, -21, 7, 5.5, c); p.oval(11, -23, 1.4, 1.8, '#ff3b5c'); p.line([[15, -20], [20, -19]], '#ff5a7a', 1)
	if g > 0 and not is_boss:
		_grade_deco(p, m, g)

## darker, richer body colour for stronger monsters
static func _gc(c: String, g: int) -> String:
	if g == 0:
		return c
	var col = Color(c)
	match g:
		1: col = col.darkened(.1)
		2:
			col.h = fposmod(col.h - .05, 1.0); col.s = minf(1, col.s * 1.25); col = col.darkened(.18)
		3: col = col.lerp(Color('#4a1038'), .35)
		_: col = col.lerp(Color('#140a28'), .5)
	return '#' + col.to_html(false)

## horns, crown and dark flames by level grade
static func _grade_deco(p: Painter, m: Dictionary, g: int, head = null) -> void:
	var hd: Array = Data.HEAD.get(m.type, [0, -30]) if head == null else head
	var bob = 0.0
	match m.type if head == null else '': # a picture already moves as a whole
		'bird', 'bat': bob = sin(m.ph * .5) * 3
		'ghost': bob = sin(m.ph * .35) * 3
		'eye': bob = sin(m.ph * .4) * 3
	var x: float = hd[0]; var y: float = hd[1] + bob
	var ph: float = fposmod(m.ph, BODY_PERIOD) / BODY_PERIOD # 0..1, loops with the cached frames
	if g >= 4: # dark flames rising round the body
		for i in 5:
			var q = fm(ph * 2 + i / 5.0)
			var fx = (i - 2) * 6.0 + sin(q * 6 + i) * 2
			var fy = -2 - q * 26
			var sz = (1 - q) * 4 + 1
			p.tri([[fx - sz, fy], [fx, fy - sz * 2.6], [fx + sz, fy]], '#a03bff88' if i % 2 else '#ff3bd088')
	if g == 1: # small bone horns
		for s in [-1, 1]:
			p.tri([[x + s * 2, y + 2], [x + s * 6, y - 5], [x + s * 5, y + 2]], '#efe3c8')
	else: # big curved dark horns with red tips
		for s in [-1, 1]:
			p.tri([[x + s * 1.5, y + 2], [x + s * 8, y - 3], [x + s * 9, y - 10], [x + s * 6.5, y - 4], [x + s * 5.5, y + 2]], '#2a1a22')
			p.tri([[x + s * 8, y - 6], [x + s * 9, y - 10], [x + s * 6.8, y - 6.5]], '#ff4a5a')
	if g >= 3: # floating crown
		var cy = y - 6 - sin(ph * TAU) * 1.2
		p.tri([[x - 6, cy], [x - 6.5, cy - 6], [x - 3, cy - 3], [x, cy - 8], [x + 3, cy - 3], [x + 6.5, cy - 6], [x + 6, cy]], '#ffd23f')
		p.line([[x - 6, cy], [x + 6, cy]], '#c08a10', 1.2)
		p.oval(x, cy - 3, 1.3, 1.3, '#ff3b5c' if g == 3 else '#7ff5ff')
		if g >= 4:
			p.oval(x - 4, cy - 2, .9, .9, '#7ff5ff'); p.oval(x + 4, cy - 2, .9, .9, '#7ff5ff')

# ---------- body mesh cache ----------
const HERO_FRAMES = 96 # one loop = 2*PI seconds, every hero animation repeats in that time
static var _warm: Array = [] # cache entries to build ahead of time, a little each frame
static var _queued = {}
static var _wp: Painter

static func _mon_body(p: Painter, type: String, v: int, g: int, moving: bool, fi: int) -> Array:
	var key = 'm|%s|%d|%d|%d|%d' % [type, v, g, int(moving), fi]
	var ops = _body_cache.get(key)
	if ops == null:
		var ph = fi * BODY_PERIOD / BODY_FRAMES
		var frame = {type = type, v = v, g = g, moving = moving, ph = ph}
		# the boss is drawn much bigger, so its outline is thinner in body units
		ops = Painter.outline(p.record(func(): _body(p, frame, false, type == 'boss', ph / 9.0)), .5 if type == 'boss' else 1.2)
		_body_cache[key] = ops
	return ops

static func _armor_key(a) -> String:
	return 'none' if a == null else '%d|%d|%d' % [a.r, int(a.id) % 3, Data.tier(a.plus)]

## everything about the worn pieces that changes how the body looks
static func _look_key(eq: Dictionary) -> String:
	var k = _armor_key(eq.a)
	for s in ['h', 'g', 'f']:
		var it = eq[s]
		k += '|-' if it == null else '|%d.%d.%d' % [it.r, int(it.id) % 3, Data.mat(it.lv)]
	return k

static var _look = '' # the look whose hero frames are cached

static func _hero_body(p: Painter, eq: Dictionary, moving: bool, fi: int) -> Array:
	var lk = _look_key(eq)
	if lk != _look:
		_look = lk
		_drop_hero_frames()
		queue_hero(eq)
	var key = 'h|%d|%d' % [int(moving), fi]
	var ops = _body_cache.get(key)
	if ops == null:
		ops = Painter.outline(p.record(func(): body(p, eq.a, fi * TAU / HERO_FRAMES, moving, false, eq.h, eq.g, eq.f)), 1.2)
		_body_cache[key] = ops
	return ops

## the old outfit's frames would otherwise pile up with every change of equipment
static func _drop_hero_frames() -> void:
	for k in _body_cache.keys():
		if k.begins_with('h|'):
			_body_cache.erase(k)
	_warm = _warm.filter(func(w): return w[0] != 'h')

## ask for every animation frame of a monster type/colour to be built ahead of time
static func queue_monster(type: String, v: int, g := 0) -> void:
	var q = 'm|%s|%d|%d' % [type, v, g]
	if _queued.has(q) or _sprite(type, v) != null:
		return
	_queued[q] = true
	for fi in BODY_FRAMES:
		for moving in [true, false]:
			_warm.append(['m', type, v, g, moving, fi])

static func queue_hero(eq: Dictionary) -> void:
	var now = eq.duplicate() # the pieces worn at this moment
	for fi in HERO_FRAMES:
		for moving in [true, false]:
			_warm.append(['h', now, moving, fi])

## build queued cache entries until budget_us microseconds are used
static func warm_step(budget_us: int) -> void:
	if _warm.is_empty():
		return
	if _wp == null:
		_wp = Painter.new()
	var t0 = Time.get_ticks_usec()
	while not _warm.is_empty() and Time.get_ticks_usec() - t0 < budget_us:
		var w = _warm.pop_front()
		if w[0] == 'm':
			_mon_body(_wp, w[1], w[2], w[3], w[4], w[5])
		else:
			_hero_body(_wp, w[1], w[2], w[3])
