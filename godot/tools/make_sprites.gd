extends SceneTree
## Turns the pictures in art/raw/ (flat green or magenta background) into the sprites in art/mon/:
## background removed, cropped, shrunk, one file per colour variant (Data.TINT).
##   godot --headless --path . -s res://tools/make_sprites.gd
##   godot --headless --path . --import
## Name each raw file after its monster id (slime.jpg, ghost.jpg ...).

const SIZE := 256
const ALIAS := {'desk_golem': 'golem', 'mushroom': 'shroom'}
const EXT := ['jpg', 'jpeg', 'png', 'webp']
## body colours of the monsters that are not in Data.TINT (same as the code-drawn ones)
const MORE_TINT := {
	monkey = ['#8a5598', '#9a5a3a', '#4a6a9a'], bird = ['#3b2f6b', '#6b2f3f', '#1f5a5a'],
	lizard = ['#66804f', '#8a6a45', '#4f6f80'], snake = ['#2fae8f', '#b0502f', '#7a4ac0'],
}
## arms that swing on their own when attacking: [outline of the arm, shoulder], in raw picture pixels.
## Redraw these when the raw picture changes.
const ARMS := {
	monkey = [[612,520, 690,525, 735,600, 765,700, 800,750, 800,835, 700,840, 692,780, 668,690, 625,600], [645,540]],
	boss = [[690,500, 790,500, 840,600, 860,700, 900,790, 895,880, 840,895, 690,885, 680,800, 720,740, 700,650, 665,580], [730,530]],
	imp = [[590,590, 640,600, 680,645, 722,665, 722,720, 670,725, 640,690, 600,650], [608,615]],
	knight = [[330,540, 410,545, 405,620, 385,640, 445,660, 540,700, 575,748, 500,752, 400,712, 385,730, 345,715, 320,690, 278,680, 278,640, 315,630, 305,590], [370,545]],
	golem = [[650,600, 762,598, 768,640, 797,742, 745,748, 715,768, 696,755, 688,700, 660,680, 640,620], [665,610]],
	crab = [[640,535, 695,490, 718,430, 770,368, 872,338, 918,355, 922,420, 872,472, 866,522, 800,548, 740,548, 700,578, 662,588], [655,562]],
}

func _init() -> void:
	var tints: Dictionary = load('res://scripts/data.gd').get_script_constant_map().TINT
	DirAccess.make_dir_recursive_absolute('res://art/mon')
	for f in DirAccess.get_files_at('res://art/raw'):
		if not f.get_extension().to_lower() in EXT:
			continue
		var id: String = ALIAS.get(f.get_basename(), f.get_basename())
		var img = Image.load_from_file(ProjectSettings.globalize_path('res://art/raw/' + f))
		img.convert(Image.FORMAT_RGBA8)
		img = _cut(img)
		var used: Rect2i = img.get_used_rect()
		var parts = {'': img}
		if ARMS.has(id):
			var split = _split_arm(img, ARMS[id][0])
			parts['_body'] = split[0]
			parts['_arm'] = split[1]
			var at = (Vector2(ARMS[id][1][0], ARMS[id][1][1]) - Vector2(used.position)) / Vector2(used.size)
			print('  %s shoulder = Vector2(%.3f, %.3f)' % [id, at.x, at.y])
		var cols: Array = tints.get(id, MORE_TINT.get(id, ['#ffffff', '#ffffff', '#ffffff']))
		var k = float(SIZE) / maxi(used.size.x, used.size.y)
		var size = Vector2i(maxi(1, roundi(used.size.x * k)), maxi(1, roundi(used.size.y * k)))
		for part in parts: # every part keeps the same canvas, so they line up
			var pic: Image = parts[part].get_region(used)
			pic.fix_alpha_edges()
			pic.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			for v in 3:
				var out = pic if v == 0 else _variant(pic, Color(cols[0]), Color(cols[v]))
				out.save_png('res://art/mon/%s_%d%s.png' % [id, v, part])
		print('%s -> %s %dx%d' % [f, id, size.x, size.y])
	quit()

## [body without the arm, the arm alone]. Where the arm covered the body, the hole is
## painted over with the colours around it.
func _split_arm(img: Image, flat: Array) -> Array:
	var poly = PackedVector2Array()
	for i in range(0, flat.size(), 2):
		poly.append(Vector2(flat[i], flat[i + 1]))
	var w = img.get_width(); var h = img.get_height()
	var body: Image = img.duplicate()
	var arm = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var hole = {}
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0 and Geometry2D.is_point_in_polygon(Vector2(x, y), poly):
				arm.set_pixel(x, y, img.get_pixel(x, y))
				body.set_pixel(x, y, Color(0, 0, 0, 0))
				hole[Vector2i(x, y)] = true
	var dirs = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var todo: Array = [] # hole pixels with body on at least three sides
	for at in hole:
		var sides = 0
		for d in dirs:
			var q: Vector2i = at
			for i in 160:
				q += d
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
					break
				if not hole.has(q):
					if img.get_pixelv(q).a > .5:
						sides += 1
						break
		if sides >= 3:
			todo.append(at)
	while not todo.is_empty():
		var done = {}
		var rest: Array = []
		for at in todo:
			var sum = Color(0, 0, 0, 0)
			var n = 0
			for d in dirs:
				var c = body.get_pixelv((at + d).clamp(Vector2i.ZERO, Vector2i(w - 1, h - 1)))
				if c.a > .9:
					sum += c
					n += 1
			if n:
				done[at] = Color(sum.r / n, sum.g / n, sum.b / n, 1)
			else:
				rest.append(at)
		if done.is_empty():
			break
		for at in done:
			body.set_pixelv(at, done[at])
		todo = rest
	return [body, arm]

## how strongly a pixel has the background's hue
func _key(c: Color, green: bool) -> float:
	return c.g - maxf(c.r, c.b) if green else minf(c.r, c.b) - c.g

func _cut(img: Image) -> Image:
	var w = img.get_width(); var h = img.get_height()
	var bg = img.get_pixel(4, 4)
	var green = bg.g > bg.r
	var full = _key(bg, green)
	for y in h:
		for x in w:
			var c = img.get_pixel(x, y)
			var a = 1.0 - smoothstep(full * .25, full * .85, _key(c, green))
			if a < .04:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif a < 1.0: # take the background colour back out of the soft edge
				img.set_pixel(x, y, Color(clampf((c.r - bg.r * (1 - a)) / a, 0, 1), clampf((c.g - bg.g * (1 - a)) / a, 0, 1), clampf((c.b - bg.b * (1 - a)) / a, 0, 1), a))
	# remove the colour fringe, only next to see-through pixels so the art keeps its colours
	var src = img.duplicate()
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			var c: Color = src.get_pixel(x, y)
			if c.a == 0 or _key(c, green) <= 0:
				continue
			var edge = false
			for d in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
				if src.get_pixel(x + d.x, y + d.y).a < .5:
					edge = true
			if edge:
				var m = _key(c, green)
				if green:
					c.g -= m
				else:
					c.r -= m; c.b -= m
				img.set_pixel(x, y, c)
	return img

## the same picture shifted from the first body colour to another one
func _variant(img: Image, from: Color, to: Color) -> Image:
	var out: Image = img.duplicate()
	var pale = from.s < .15 # a white body has no hue to turn: tint it instead
	for y in out.get_height():
		for x in out.get_width():
			var c = out.get_pixel(x, y)
			if c.a == 0:
				continue
			var n: Color
			if pale:
				n = c * to.lerp(Color.WHITE, .2) / from.lerp(Color.WHITE, .2)
			else:
				n = Color.from_hsv(fposmod(c.h + to.h - from.h, 1.0), clampf(c.s * to.s / from.s, 0, 1), clampf(c.v * to.v / from.v, 0, 1))
			n.a = c.a
			out.set_pixel(x, y, n)
	return out
