extends RefCounted
## Background removal shared by make_sprites.gd and make_hero.gd. The background is a flat green
## or magenta, or the grey-and-white checkerboard some picture makers paint for "transparent".

## how strongly a pixel has the background's hue
static func _key(c: Color, green: bool) -> float:
	return c.g - maxf(c.r, c.b) if green else minf(c.r, c.b) - c.g

static func cut(img: Image) -> Image:
	var bg = img.get_pixel(4, 4)
	if bg.s < .1 and bg.v > .7:
		return _cut_checker(img)
	var w = img.get_width(); var h = img.get_height()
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

## flood in from the border over the pale greys, which stops at the picture's dark outline,
## then shave the light rim that is left
static func _cut_checker(img: Image) -> Image:
	var w = img.get_width(); var h = img.get_height()
	var todo: Array[Vector2i] = []
	for x in w:
		todo.append(Vector2i(x, 0)); todo.append(Vector2i(x, h - 1))
	for y in h:
		todo.append(Vector2i(0, y)); todo.append(Vector2i(w - 1, y))
	var gone = {}
	var dirs = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	while not todo.is_empty():
		var at: Vector2i = todo.pop_back()
		if gone.has(at):
			continue
		var c = img.get_pixelv(at)
		if c.s > .1 or c.v < .72:
			continue
		gone[at] = true
		for d in dirs:
			var q: Vector2i = at + d
			if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
				todo.append(q)
	for pass_ in 3:
		var rim = {}
		for at in gone:
			for d in dirs:
				var q: Vector2i = at + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and not gone.has(q):
					var c = img.get_pixelv(q)
					if c.s < .3 and c.v > .45:
						rim[q] = true
		gone.merge(rim)
	for at in gone:
		img.set_pixelv(at, Color(0, 0, 0, 0))
	return img
