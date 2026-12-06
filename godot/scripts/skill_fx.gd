class_name SkillFx
extends RefCounted
## The painted skill effects (swordsman and axeman). An entry in W.FX is {k = 'sk', id, x, y, t, max, ...}; t counts down,
## and an entry with t > max has not started yet (that is how pieces are staggered).
## ground() draws marks under the actors, solid() things over them, glow() the light over those
## (additive blending).

const JOBS := ['sword', 'axe'] # the classes whose skills are painted
const FLAT := .72 # circles on the floor are drawn as ellipses
const MID := 13.0 # the middle of a hero, above the feet
const SHIELD := 46.0 # how tall the shield bubble is
const RING_AT := .87 # where the floor ring sits in art/fx/aura, from the top
const ICE_MID := .52 # where the far half of art/fx/ice ends, from the top
const ORBIT := 80.0 # how wide the ring of sword spirits is
const ORBIT_RR := .72 # the ring in art/fx/orbit is this much flatter than it is wide
const ORBIT_FLAT := .55 # and on the ground it is this flat
const GIANT_AT := .78 # where the whirl's floor sits in art/fx/axe_giant
const SLASH := -.76 # the way the cut in art/fx/shadow runs
const AXE_SLASH := -.81 # and the one in art/fx/axe_slash
const DROP := .3 # the share of a falling boulder's life spent in the air

static func _at(x: float, y: float, a: float, r: float, flat := FLAT) -> Vector2:
	return Vector2(x + cos(a) * r, y + sin(a) * r * flat)

static var _pics := {}

## a painted effect (art/fx, made by tools/make_fx.gd), drawn with additive blending
static func _pic(name: String) -> Texture2D:
	if not _pics.has(name):
		_pics[name] = load('res://art/fx/%s.png' % name)
	return _pics[name]

## the sword that falls: the one in the hero's hand (f.pic), stood on its point
const FALL := .23 # the share of a falling sword's life spent in the air; then it stays planted
## point at (x, y), ln long; sunk = share of the point that is in the ground, not drawn
static func _sword(p: Painter, f: Dictionary, x: float, y: float, ln: float, sunk := 0.0) -> void:
	var tex: Texture2D = f.pic
	var size := tex.get_size()
	var high := ln * size.y / size.x
	p.save()
	p.translate(x, y)
	p.rotate(PI / 2) # the picture lies flat, handle left
	var src := Rect2(0, 0, size.x * (1 - sunk), size.y)
	var r := Rect2(-ln * (1 - sunk), -high / 2, ln * (1 - sunk), high)
	p.sprite(tex, r.grow(1.2), Color(f.c, .6), src) # a rim in the sword's colour
	p.sprite(tex, r, f.tint, src)
	p.restore()

## a sword of light, point first along angle a, its point at (x, y)
static func _blade(p: Painter, x: float, y: float, a: float, ln: float, edge: String, core := '#ffffff') -> void:
	p.save()
	p.translate(x, y)
	p.rotate(a)
	var w := ln * .11
	p.tri([[0, 0], [-ln * .18, -w], [-ln * .74, -w * .8], [-ln * .74, w * .8], [-ln * .18, w]], edge)
	p.tri([[-ln * .04, 0], [-ln * .2, -w * .4], [-ln * .72, -w * .3], [-ln * .72, w * .3], [-ln * .2, w * .4]], core)
	p.tri([[-ln * .72, -w * 2.4], [-ln * .78, -w * .5], [-ln * .78, w * .5], [-ln * .72, w * 2.4], [-ln * .8, 0]], '#ffd76a')
	p.line([[-ln * .78, 0], [-ln, 0]], '#c9b8ff', w * .6)
	p.restore()

## a thin spike of light, thickest in the middle
static func _streak(p: Painter, a: Vector2, b: Vector2, w: float, color) -> void:
	var mid := a.lerp(b, .6)
	var n := (b - a).orthogonal().normalized() * w
	p.tri([a, mid + n, b, mid - n], color)

static func _sparks(p: Painter, x: float, y: float, q: float, r: float, n: int, color, seed_ := 0) -> void:
	for i in n:
		var a := i * TAU / n + seed_ * 1.7 + sin(i * 12.9) * .4
		var d := r * (.35 + .65 * q) * (1.0 + .3 * sin(i * 7.3 + seed_))
		p.line([_at(x, y, a, d * .72), _at(x, y, a, d)], color, 1.6 * (1 - q) + .4)

static func _cracks(p: Painter, x: float, y: float, r: float, n: int, color, seed_ := 0) -> void:
	for i in n:
		var a := i * TAU / n + seed_
		var mid := _at(x, y, a + sin(i * 5.1 + seed_) * .35, r * .55)
		p.line([[x, y], mid], color, 1.6)
		p.line([mid, _at(x, y, a + sin(i * 2.3) * .2, r)], color, .9)

# ---------- under the actors ----------
static func ground(p: Painter, f: Dictionary) -> void:
	if f.t > f.max:
		return
	var q: float = 1.0 - f.t / f.max # 0 at the start, 1 at the end
	var out := 1.0 - pow(1.0 - q, 3) # fast then slow
	var x: float = f.x
	var y: float = f.y
	var fade := minf(1.0, f.t / f.max * 2.5)
	p.alpha = fade
	match f.id:
		'spin': # a scuffed circle where the blade passed
			p.ellipse_line(x, y, f.r * (.5 + .55 * q), f.r * FLAT * (.5 + .55 * q), '#c9b79a88', 5 * (1 - q) + 1)
		'dash', 'impact':
			_cracks(p, x, y, f.r * minf(1.0, q * 5), 7, '#241a3dcc', int(x))
		'circle': # the glyph under the sword rain
			var r: float = f.r * minf(1.0, q * 4)
			p.oval(x, y, r, r * FLAT, '#3a246633')
			p.ellipse_line(x, y, r, r * FLAT, '#b9a0ffbb', 1.6)
			p.ellipse_line(x, y, r * .82, r * FLAT * .82, '#8ff4ff88', 1)
			for i in 8:
				var a := i * TAU / 8 + q * 1.4
				p.line([_at(x, y, a, r * .82), _at(x, y, a + TAU * 3 / 8, r * .82)], '#b9a0ff55', .8)
		'scorch': # a soft burnt trail behind the wave: many faint smudges run together, the heart cooling
			var length := minf(150.0, q * 420)
			var cool := clampf(1.0 - q * 1.8, 0.0, 1.0)
			var d := 16.0
			while d < length:
				var thin := sin(PI * clampf(d / 160.0, .08, .94)) # fades out at both ends
				var at := Vector2(x + f.ux * d, y + f.uy * d + 6)
				p.glow(at.x, at.y, 6 + 7 * thin, '#1c0a04', .34 * thin)
				if cool > 0:
					p.glow(at.x, at.y, 3 + 4 * thin, '#ff7a1f', .3 * thin * cool)
				d += 5.0
		'frost': # a frozen floor and the far side of the ring of ice
			var r: float = f.r * minf(1.0, q * 4)
			p.oval(x, y, r, r * FLAT, '#9fe6ff3d' if not f.has('tint') else '#ff8a2a3d')
			_ice(p, f, q, false)
		'roar': # a ring of fire bursting outward along the ground
			var tex := _pic('roar')
			for i in 2:
				var size: float = f.r * (.5 + 1.7 * out) * (1.0 - i * .35)
				p.save()
				p.translate(x, y - 6)
				p.scale(1, FLAT)
				p.rotate(i * .4 + q * (.5 - i))
				p.alpha = fade * (1.0 - i * .5)
				p.sprite(tex, Rect2(-size / 2, -size / 2, size, size * tex.get_height() / tex.get_width()), Color(f.get('tint', '#ffffff')))
				p.restore()
		'slam': # the ground breaking, seen from above
			var size: float = f.r * 3.0 * (.45 + .55 * out)
			var tex := _pic('axe_slam')
			p.save()
			p.translate(x, y - 2)
			p.scale(1, FLAT)
			p.alpha = fade
			p.sprite(tex, Rect2(-size / 2, -size / 2, size, size * tex.get_height() / tex.get_width()))
			p.restore()
		'blood': # crimson flames standing up from a ring at the feet
			p.alpha = fade
			_stand(p, 'axe_blood', x, y, 46.0 + 30.0 * minf(1.0, out * 1.3), RING_AT)
		'giant': # a whirl of stone and gold
			p.alpha = fade
			_stand(p, 'axe_giant', x, y, 48.0 + 30.0 * minf(1.0, out * 1.3), GIANT_AT)
		'focus': # the ring of swords closes in on the hero (its back half)
			p.alpha = fade
			_orbit(p, x, y, W.T, lerpf(150.0, ORBIT, minf(1.0, out * 1.3)), false)
		'knight': # golden flames standing up from a ring at the feet
			var high := 50.0 + 36.0 * minf(1.0, out * 1.3)
			p.alpha = fade
			_stand(p, 'aura', x, y, high, RING_AT)
		'shade': # a shadow of the swordsman left behind
			p.alpha = fade * .75
			var c := '#2a1458'
			var k: float = f.face
			var o := Vector2(x, y)
			var shape = func(pts: Array, colour: String) -> void:
				p.tri(pts.map(func(v): return o + Vector2(v[0] * k, v[1])), colour)
			shape.call([[-2, -29], [-30, -22], [-20, -18], [-32, -10], [-6, -15]], '#170a38') # cape
			shape.call([[0, -30], [10, -27], [3, -12], [-7, -14]], c) # body, leaning in
			shape.call([[-6, -15], [0, -13], [-9, -6], [-18, 0], [-17, -4], [-11, -8]], c) # back leg
			shape.call([[-1, -14], [4, -12], [12, -7], [11, 0], [8, 0], [8, -5]], c) # front leg
			shape.call([[5, -27], [17, -23], [16, -20], [4, -22]], c) # sword arm
			p.oval(x + 7 * k, y - 35, 7, 7, c)
			shape.call([[0, -37], [-9, -40], [2, -43], [3, -46], [10, -42], [14, -37]], c) # hair
			p.oval(x + 8.5 * k, y - 36, 1.4, 1.4, '#e9d8ff') # the eye
			_blade(p, x + 38 * k, y - 28, -.25 if k > 0 else PI + .25, 30, '#7a4dff', '#c9b8ff')
	p.alpha = 1.0

# ---------- solid things over the actors ----------
static func solid(p: Painter, f: Dictionary) -> void:
	if f.t > f.max or not f.id in ['rainfall', 'frost', 'focus', 'quake']:
		return
	var q: float = 1.0 - f.t / f.max
	if f.id == 'focus': # the front half of the ring
		var out := 1.0 - pow(1.0 - q, 3)
		p.alpha = minf(1.0, f.t / f.max * 2.5)
		_orbit(p, f.x, f.y, W.T, lerpf(150.0, ORBIT, minf(1.0, out * 1.3)), true)
		p.alpha = 1.0
		return
	if f.id == 'frost': # the near side of the ice stands in front of whoever is inside
		p.alpha = minf(1.0, f.t / f.max * 2.5)
		_ice(p, f, q, true)
		p.alpha = 1.0
		return
	if f.id == 'quake': # rock thrown up out of the ground
		_quake(p, f, q)
		return
	var ln: float = 56 * f.get('size', 1.0)
	if q < FALL:
		var u := q / FALL
		_sword(p, f, f.x, f.y - (1 - u * u) * 130, ln)
	else: # planted in the ground, then fading
		p.alpha = clampf((1.0 - q) * 3.5, 0.0, 1.0)
		_sword(p, f, f.x, f.y, ln, .14)
		p.alpha = 1.0

# ---------- the light over the actors ----------
static func glow(p: Painter, f: Dictionary) -> void:
	if f.t > f.max:
		return
	var q: float = 1.0 - f.t / f.max
	var x: float = f.x
	var y: float = f.y
	var fade := minf(1.0, f.t / f.max * 2.5)
	var out := 1.0 - pow(1.0 - q, 3) # fast then slow
	p.alpha = fade
	match f.id:
		'spin': # two painted rings of blade light turning flat around the hero
			var r: float = f.r * (.7 + .35 * out)
			p.glow(x, y - 8, r * 1.2, f.get('c', '#4aa8ff'), .3)
			for i in 2:
				var size := r * (2.45 - i * .55)
				p.save()
				p.translate(x, y - 10)
				p.scale(1, FLAT)
				p.rotate(out * TAU * (1.35 + i * .6) + i * 2.0)
				p.alpha = fade * (1.0 - i * .35)
				p.sprite(_pic(f.get('pic', 'spin')), Rect2(-size / 2, -size / 2, size, size))
				p.restore()
			p.alpha = fade
			_sparks(p, x, y - 8, q, r * 1.3, 10, '#bff4ff' if f.get('pic', 'spin') == 'spin' else '#ffd9a0')
		'dash': # (x, y) is where the thrust lands, (ax, ay) where it began
			var from := Vector2(f.ax, f.ay - MID)
			var to := Vector2(x, y - MID)
			var way := (to - from).normalized()
			var tex := _pic('dash')
			var length := maxf(90.0, from.distance_to(to) + 36) * minf(1.0, .5 + q * 4)
			var high := 40.0 * (1.0 - q * .5)
			p.save()
			p.translate(to.x + way.x * 14, to.y + way.y * 14)
			p.rotate(way.angle())
			p.sprite(tex, Rect2(-length, -high / 2, length, high)) # the point leads
			p.restore()
			var s := 24.0 * minf(1.0, q * 5)
			for a in [.7, -.7]: # the cross cut
				var u := Vector2.from_angle(a) * s
				_streak(p, to - u, to + u, 4.5 * (1 - q), '#ffd76a')
				_streak(p, to - u * .8, to + u * .8, 1.8 * (1 - q), '#ffffff')
			p.glow(to.x, to.y, 20 * (1 - q) + 4, '#ffe9a0', .6)
			_sparks(p, to.x, to.y, q, 40, 12, '#fff27a', int(x))
		'rainfall': # one glass sword dropping on (x, y), then breaking
			var big: float = f.get('size', 1.0)
			if q < FALL:
				var u := q / FALL
				var h := (1 - u * u) * 130
				p.glow(x, y - h - 20, 18 * big, f.c, .35)
				p.line([[x, y - h - 56 * big], [x, y - h - 110 * big]], '#a98bff55', 3 * big) # the trail
			else:
				var u := minf(1.0, (q - FALL) * 3.5) # the burst is over quickly, the sword stays
				p.glow(x, y - 3, 22 * big * (1 - u) + 4, '#a8d8ff', .55 * (1 - u))
				p.ellipse_line(x, y, 4 + 16 * u * big, (4 + 16 * u * big) * FLAT, '#8fd4f5', 1.6 * (1 - u))
				for i in 6: # shards of glass
					var a := -PI + PI * (i + .5) / 6
					var d := Vector2(cos(a), sin(a)) * (6 + 26 * u * big) + Vector2(0, 30 * u * u)
					p.tri([Vector2(x, y) + d + Vector2(-2, 0), Vector2(x, y) + d + Vector2(1, -5 * (1 - u) - 1), Vector2(x, y) + d + Vector2(2, 1)], '#e8fcff')
		'flash':
			p.glow(x, y - 10, f.r * (.6 + .6 * out), f.c, .8 * (1 - q))
		'rockfall': # a burning boulder dropping on (x, y)
			var big: float = f.get('size', 1.0)
			var tex := _pic('axe_rock')
			var high := 62.0 * big
			var w := high * tex.get_width() / tex.get_height()
			var pos := Vector2(x, y)
			if q < DROP:
				var u := q / DROP
				pos += Vector2(46, -130) * (1 - u * u) # it comes down along its own trail
			else:
				var u := minf(1.0, (q - DROP) * 3.0)
				p.alpha = fade * (1.0 - u)
				p.glow(x, y - 3, 30 * big * (1 - u) + 6, '#ff8a2a', .8 * (1 - u))
				_sparks(p, x, y - 4, u, 34 * big, 9, '#ffd27a', int(x))
			if p.alpha > 0:
				p.sprite(tex, Rect2(pos.x - w * .38, pos.y - high * .81, w, high))
		'axeslash': # the axe cutting across the target (x, y)
			var size := 80.0 * minf(1.0, .4 + q * 4)
			p.save()
			p.translate(x, y - MID)
			p.rotate(f.a - AXE_SLASH)
			p.sprite(_pic('axe_slash'), Rect2(-size / 2, -size / 2, size, size))
			p.restore()
			p.glow(x, y - MID, 16 * (1 - q) + 3, '#ffb03b', .8)
			_sparks(p, x, y - MID, q, 22, 6, '#ffd27a', int(f.a * 10))
		'roar':
			p.glow(x, y - 12, 26 * (1 - q) + 8, '#ff5a1f', .5 * (1 - q))
		'focus':
			p.glow(x, y - MID, 30 * (1 - q) + 12, '#7ff5ff', .4 * (1 - q))
		'knight':
			p.glow(x, y - 4, 28 * (1 - q) + 6, '#ffe45c', .3 * (1 - q))
		'bubble': # the shield closing round the hero
			var size := lerpf(78.0, SHIELD, minf(1.0, out * 1.2))
			_stand(p, f.get('pic', 'shield'), x, y - MID, size, .5)
			p.glow(x, y - MID, size * .8, f.get('c', '#8ff4ff'), .6 * (1 - q))
		'snow':
			for i in 26:
				var a := i * 2.399
				var d: float = f.r * out * (.3 + .7 * fmod(i * .37, 1.0))
				var at := _at(x, y - 6, a + q * 1.5, d) + Vector2(0, -14 * (1 - q))
				var s := 3.5 * (1 - q) + 1
				for k in 3:
					var u := Vector2.from_angle(k * PI / 3 + q * 4) * s
					p.line([at - u, at + u], f.get('tint', '#e8fcff'), .9)
			p.glow(x, y - 8, f.r * out, f.get('tint', '#9fe6ff'), .35 * (1 - q))
		'shade': # a shadow of the swordsman left behind, and the cut across the target (bx, by)
			p.alpha = fade
			var at := Vector2(f.bx, f.by - MID)
			var size := 84.0 * minf(1.0, .4 + q * 4)
			p.save()
			p.translate(at.x, at.y)
			p.rotate(f.a - SLASH)
			p.sprite(_pic('shadow'), Rect2(-size / 2, -size / 2, size, size))
			p.restore()
			p.glow(at.x, at.y, 18 * (1 - q) + 3, '#b98cff', .8)
			_sparks(p, at.x, at.y, q, 24, 6, '#e9d8ff', int(f.a * 10))
	p.alpha = 1.0

## stone spikes bursting out of the ground at (x, y), then sinking back, with chips flying
static func _quake(p: Painter, f: Dictionary, q: float) -> void:
	var big: float = f.get('size', 1.0)
	var rise := 1.0 - pow(1.0 - minf(1.0, q * 6), 3)
	var sink := clampf((q - .55) / .45, 0.0, 1.0)
	var x: float = f.x
	var y: float = f.y
	p.alpha = 1.0 - sink * sink
	var high := 54.0 * big * (.2 + .8 * rise) # it grows up out of the ground, its foot staying put
	var tex := _pic('axe_quake')
	var w := 54.0 * big * tex.get_width() / tex.get_height() * (.7 + .3 * rise)
	p.sprite(tex, Rect2(x - w / 2, y - high * .9, w, high))
	for i in 10: # chips thrown up
		var a := -PI * .5 + (fmod(i * .73, 1.0) - .5) * 2.2
		var u := minf(1.0, q * 1.6)
		var v := 34.0 + 30.0 * fmod(i * .41, 1.0)
		var at := Vector2(x + cos(a) * v * u * big, y - 4 - (sin(-a) * v * u - 60 * u * u) * big)
		var s := (1.6 + fmod(i * .29, 1.0) * 1.6) * big
		p.tri([at + Vector2(-s, 0), at + Vector2(0, -s * 1.2), at + Vector2(s, s * .4)], '#7d7365')
	p.alpha = 1.0

## the painted effect, high units tall, with the point `anchor` of its height at (x, y)
static func _stand(p: Painter, name: String, x: float, y: float, high: float, anchor: float) -> void:
	var tex := _pic(name)
	var w := high * tex.get_width() / tex.get_height()
	p.sprite(tex, Rect2(x - w / 2, y - high * anchor, w, high))

## the ring of ice crystals, its far half or its near half
static func _ice(p: Painter, f: Dictionary, q: float, near: bool) -> void:
	var tex := _pic('ice')
	var size := tex.get_size()
	var w: float = f.r * 2.3 * (.35 + .65 * minf(1.0, q * 5))
	var high := w * size.y / size.x * .85
	var half := size.y * ICE_MID
	var src := Rect2(0, half if near else 0.0, size.x, size.y - half if near else half)
	var top: float = f.y - high * ICE_MID
	var r := Rect2(f.x - w / 2, top + (high * ICE_MID if near else 0.0), w, high * (1 - ICE_MID if near else ICE_MID))
	p.sprite(tex, r, Color(f.get('tint', '#ffffff')), src)

## the shield and the sword spirits' light stay on the swordsman while they last (additive layer)
static func worn(p: Painter, H: Dictionary, T: float) -> void:
	if H.shield > 0:
		p.alpha = minf(1.0, H.shield * 2) * (.62 + .08 * sin(T * 5))
		_stand(p, 'axe_shield' if H.c.job == 'axe' else 'shield', H.x, H.y - MID, SHIELD, .5)
	var spirit: float = H.get('buff', {}).get(8, 0.0)
	if spirit > 0 and H.c.job == 'sword':
		p.alpha = minf(1.0, spirit)
		p.glow(H.x, H.y - MID, 24 + 2 * sin(T * 5), '#7ff5ff', .22)
		for i in 5: # bright motes running round the ring
			var a := T * 2.2 + i * TAU / 5
			p.glow(H.x + cos(a) * ORBIT * .44, H.y - MID + 3 + sin(a) * ORBIT * .44 * ORBIT_FLAT, 4, '#bff9ff', .6)
	p.alpha = 1.0

## the ring of swords, w wide, turning flat round (x, y) at the hero's middle: its far half or its near half.
## The picture is stretched out to a circle, turned, and squashed again, then cut along the hero's middle
static func _orbit(p: Painter, x: float, y: float, T: float, w: float, near: bool) -> void:
	var tex := _pic('orbit')
	var h := w * tex.get_height() / tex.get_width() / ORBIT_RR
	var mid := Vector2(x, y - MID + 3)
	for k in 2: # a smaller one turning the other way inside
		var big := 1.0 - k * .24
		var turn := T * 4.5 if k == 0 else -T * 5.5 + 1.7
		var corners := [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(.5, .5), Vector2(-.5, .5)]
		var pts: Array = []
		for c in corners:
			var v := Vector2(c.x * w * big, c.y * h * big).rotated(turn)
			pts.append([mid + Vector2(v.x, v.y * ORBIT_FLAT), c + Vector2(.5, .5)])
		var poly := PackedVector2Array()
		var uv := PackedVector2Array()
		var sign := 1.0 if near else -1.0
		for n in 4: # keep the half below (near) or above (far) the middle
			var a: Array = pts[n]
			var b: Array = pts[(n + 1) % 4]
			var da: float = (a[0].y - mid.y) * sign
			var db: float = (b[0].y - mid.y) * sign
			if da >= 0:
				poly.append(p.xf * a[0])
				uv.append(a[1])
			if (da >= 0) != (db >= 0):
				var t := da / (da - db)
				poly.append(p.xf * a[0].lerp(b[0], t))
				uv.append(a[1].lerp(b[1], t))
		if poly.size() >= 3:
			p.flush()
			p.ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			p.ci.draw_colored_polygon(poly, Color(1, 1, 1, p.alpha * (1.0 - k * .4)), uv, tex)

## the lasting ring round a hero, the back half (under the actors) or the front half (over them)
static func circle(p: Painter, H: Dictionary, T: float, front: bool) -> void:
	var spirit: float = H.get('buff', {}).get(8, 0.0)
	if spirit > 0 and H.c.job == 'sword':
		p.alpha = minf(1.0, spirit) * (.85 + .1 * sin(T * 4))
		_orbit(p, H.x, H.y, T, ORBIT * (1 + .03 * sin(T * 5)), front)
		p.alpha = 1.0

## the buffs stand behind the swordsman (under the actors)
static func behind(p: Painter, H: Dictionary, T: float) -> void:
	var buff: Dictionary = H.get('buff', {})
	if H.c.job == 'axe':
		if buff.get(8, 0.0) > 0:
			p.alpha = minf(1.0, buff[8]) * (.6 + .08 * sin(T * 7))
			_stand(p, 'axe_blood', H.x, H.y, 46 + 3 * sin(T * 5), RING_AT)
		if buff.get(9, 0.0) > 0:
			p.alpha = minf(1.0, buff[9]) * (.6 + .08 * sin(T * 4))
			_stand(p, 'axe_giant', H.x, H.y, 48 + 3 * sin(T * 3), GIANT_AT)
		p.alpha = 1.0
		return
	circle(p, H, T, false)
	if buff.get(9, 0.0) > 0:
		p.alpha = minf(1.0, buff[9]) * (.65 + .08 * sin(T * 7))
		_stand(p, 'aura', H.x, H.y, 48 + 3 * sin(T * 5), RING_AT)
	p.alpha = 1.0

## the flying flame crescent: at (x, y), heading (ux, uy), life t of .4
static func fire_wave(p: Painter, x: float, y: float, ux: float, uy: float, T: float, t: float, name := 'wave', wide := 96.0) -> void:
	var tex := _pic(name)
	var fade := minf(1.0, t * 8)
	var w := wide * (1 + .05 * sin(T * 40)) * (1.0 + (.4 - t) * .6) # swells as it flies
	var h := w * tex.get_height() / tex.get_width()
	p.glow(x, y, 44, '#ff5a1f', .6 * fade)
	for i in [1, 0]: # an echo behind, then the wave itself
		p.save()
		p.translate(x - ux * i * 22, y - uy * i * 22)
		p.rotate(atan2(uy, ux))
		if ux < 0:
			p.scale(1, -1) # keep the flames the right way up when flying left
		p.alpha = fade * (1.0 - i * .55)
		p.sprite(tex, Rect2(24 - w, -h * .52, w, h)) # the white edge leads
		p.restore()
	p.alpha = 1.0
