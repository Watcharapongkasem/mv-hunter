extends SceneTree
## Makes the pictures in art/hero/ from art/raw/:
##   part/    the whole hero in one outfit (<outfit>: see FULL), front fist round a tilted handle with
##            no blade. base_bare has a bare head; helm_N, glove_N, glove_none and boot_N are that same
##            picture edited to change one thing only (N = rarity), so each piece can be cut out and swapped
##   icon/    items on their own, for the bag: one item named like it (helm_N), or four of a kind in
##            a 2x2 sheet (see GRIDS), rarity 0-3 reading left to right, top to bottom
##   sheet/   several pieces in one picture (only the wings are used)
##   weapon/  drawn in silver steel; one colour per material (Data.MAT)
##   godot --headless --path . -s res://tools/make_hero.gd
##   godot --headless --path . --import
const Cut = preload('res://tools/cut.gd')
const OUT := 'res://art/hero'
## where the hand holds each weapon, in raw picture pixels. Add a line for every new weapon.
const GRIP := {sword_0 = Vector2(282, 515), sword_1 = Vector2(284, 522), sword_2 = Vector2(272, 512)} # just behind the guard
## pieces on a sheet: [name, area in raw picture pixels]
const SHEETS := {sword_set = [['wings_2', Rect2i(670, 170, 340, 270)]]}
## icon sheets of four
const GRIDS := ['belt', 'necklace', 'ring']
## where to cut the full-body pictures, in raw pixels: the hem above the legs, the line between the
## legs, the head with any helmet, the two gloves, the fist that closes over the weapon, the parts of
## the painted handle outside that fist (erased while swinging), the middle of the fist, the handle's
## upper end and the point between the feet
const FULL := {
	outfit_3_2 = {hem = [360,712, 400,726, 450,722, 490,712, 520,736, 550,712, 590,718, 630,712, 700,712], split = 512,
		head = [240,30, 720,30, 720,440, 660,470, 600,472, 565,466, 535,478, 490,478, 450,464, 380,458, 240,430],
		gloves = [[322,570, 436,570, 436,728, 322,728], [604,500, 784,500, 784,670, 604,670]],
		grip = [636,644, 650,662, 668,660, 680,638, 702,634, 732,622, 744,596, 742,572, 764,540, 766,532, 744,514, 716,548, 692,548, 668,564, 656,592, 662,612, 646,628, 636,632],
		handle = [[706,556, 712,540, 744,508, 774,534, 750,572, 736,574, 728,562], [628,630, 660,606, 668,622, 682,636, 676,662, 650,668, 632,648]],
		# bag pictures: one glove, the boots below this line and the outfit without head and arms
		glove_icon = [352,578, 428,590, 436,625, 430,660, 424,695, 400,724, 332,722, 328,650], boots_from = 750,
		outfit_icon = [388,500, 440,462, 565,458, 625,492, 630,545, 600,570, 606,640, 618,715, 540,740, 424,730, 436,690, 430,640, 442,580, 386,555],
		hand = Vector2(703, 585), top = Vector2(762, 518), foot = Vector2(515, 888)},
}
const BOOTS_OVER := 760 # from this line down the worn boots are drawn over an outfit's own feet
const HOLES := {helm_1 = [154,310, 196,302, 248,323, 282,302, 282,336, 270,356, 268,404, 240,392, 212,385, 188,385, 187,361, 157,347, 154,330]}

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for id in FULL:
		_full(id)
		_outfits(id)
	# a piece painted on its own replaces the bag picture cut from the worn one
	for f in DirAccess.get_files_at('res://art/raw/icon'):
		if f.get_extension().to_lower() in ['jpg', 'jpeg', 'png', 'webp']:
			var img: Image = Cut.cut(_load('res://art/raw/icon/' + f))
			var id: String = f.get_basename()
			if not id in GRIDS:
				_save(img.get_region(img.get_used_rect()), id)
				continue
			var half: Vector2i = img.get_size() / 2
			for r in 4:
				var piece: Image = img.get_region(Rect2i(Vector2i(r % 2, r / 2) * half, half))
				_save(piece.get_region(piece.get_used_rect()), '%s_%d' % [id, r])
	for f in DirAccess.get_files_at('res://art/raw/sheet'):
		if not SHEETS.has(f.get_basename()) or f.get_extension() == 'import':
			continue
		var img: Image = Cut.cut(_load('res://art/raw/sheet/' + f))
		for part in SHEETS[f.get_basename()]:
			var piece = img.get_region(part[1])
			_save(piece.get_region(piece.get_used_rect()), part[0])
	var mats: Array = load('res://scripts/data.gd').get_script_constant_map().MAT
	for f in DirAccess.get_files_at('res://art/raw/weapon'):
		if not f.get_extension().to_lower() in ['jpg', 'jpeg', 'png', 'webp']:
			continue
		var id = f.get_basename()
		var img: Image = Cut.cut(_load('res://art/raw/weapon/' + f))
		var used: Rect2i = img.get_used_rect()
		if GRIP.has(id):
			var g: Vector2 = (GRIP[id] - Vector2(used.position)) / Vector2(used.size)
			print('  %s grip = Vector2(%.3f, %.3f)' % [id, g.x, g.y])
		var pic = img.get_region(used)
		for i in mats.size():
			_save(_recolour(pic, Color(mats[i][1]), Color(mats[i][2])), '%s_m%d' % [id, i])
	quit()

func _load(path: String) -> Image:
	var img = Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img

func _save(img: Image, name: String, most := 160) -> void:
	img.fix_alpha_edges()
	var k = minf(1.0, float(most) / maxi(img.get_width(), img.get_height()))
	img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	img.save_png('%s/%s.png' % [OUT, name])
	print('%s %dx%d' % [name, img.get_width(), img.get_height()])

## layers on one canvas, back to front: the two legs (per boots), the body, both gloves, the head
## (per helmet) and the fist that goes over the weapon. Gloves and fist once more without the painted
## handle, for swinging. A layer for item rarity N ends in _N; the plain name is the base picture.
func _full(id: String) -> void:
	var d: Dictionary = FULL[id]
	var pics = {}
	for f in DirAccess.get_files_at('res://art/raw/part'):
		if f.get_extension().to_lower() in ['jpg', 'jpeg', 'png', 'webp']:
			pics[f.get_basename()] = Cut.cut(_load('res://art/raw/part/' + f))
	var base: Image = pics.base_bare
	var used: Rect2i = base.get_used_rect()
	for n in pics:
		used = used.merge(pics[n].get_used_rect())
	var name = id.replace('outfit_', 'full_')
	var head = _poly(d.head)
	var below = _poly(d.hem + [700, base.get_height(), 330, base.get_height()])
	var gloves = d.gloves.map(_poly)
	var grip = _poly(d.grip)
	var handle = d.handle.map(_poly)
	var inside = func(at: Vector2, polys: Array) -> bool:
		return polys.any(func(q): return Geometry2D.is_point_in_polygon(at, q))
	# a little less is cut out of the body than the pieces cover, so no seam shows between them
	var holes: Array = []
	for q in [head] + gloves:
		holes.append_array(Geometry2D.offset_polygon(q, -4))
	_layer(base, used, '%s_body' % name, func(at): return not Geometry2D.is_point_in_polygon(at, below) and not inside.call(at, holes))
	for n in pics:
		var bits: PackedStringArray = n.split('_')
		var kind: String = bits[0]
		var end = '' if n == 'base_bare' else '_' + bits[1]
		if kind == 'base' or kind == 'boot':
			for side in ['legl', 'legr']: # the top of each leg hides behind the body
				_layer(pics[n], used, '%s_%s%s' % [name, side, end], func(at):
					return at.y >= 690 and at.x >= 330 and at.x < 700 and (at.x < d.split) == (side == 'legl') and (at.y > 728 or not inside.call(at, gloves)))
		if kind == 'base' or kind == 'helm':
			_layer(pics[n], used, '%s_head%s' % [name, end], func(at): return Geometry2D.is_point_in_polygon(at, head))
		if kind == 'base' or kind == 'glove':
			var on_hands = func(at): return inside.call(at, gloves) and not Geometry2D.is_point_in_polygon(at, below)
			var on_fist = func(at): return Geometry2D.is_point_in_polygon(at, grip)
			_layer(pics[n], used, '%s_hands%s' % [name, end], on_hands)
			_layer(pics[n], used, '%s_fist%s' % [name, end], on_fist)
			_layer(pics[n], used, '%s_swinghands%s' % [name, end], func(at): return on_hands.call(at) and not inside.call(at, handle))
			_layer(pics[n], used, '%s_swingfist%s' % [name, end], func(at): return on_fist.call(at) and not inside.call(at, handle))
	# the bag shows each piece as it looks when worn, so cut those from the same pictures
	_icon(base, id, func(at): return Geometry2D.is_point_in_polygon(at, _poly(d.outfit_icon)))
	for n in pics:
		if n.begins_with('helm_'):
			_icon(pics[n], n, func(at): return Geometry2D.is_point_in_polygon(at, head))
		elif n.begins_with('boot_'):
			_icon(pics[n], n, func(at): return at.y >= d.boots_from and at.x >= 320 and at.x < 700)
		elif n.begins_with('glove_') and n != 'glove_none':
			_icon(pics[n], n, func(at): return Geometry2D.is_point_in_polygon(at, _poly(d.glove_icon)))
	var share = func(v: Vector2): return (v - Vector2(used.position)) / Vector2(used.size)
	var foot: Vector2 = share.call(d.foot)
	var hand: Vector2 = share.call(d.hand)
	var axis: Vector2 = d.top - d.hand
	# the hero without a helmet is 44 body units tall; tall = the canvas against that, so a plume or
	# crown sticks out above without shrinking the hero. reach = where along the handle a guard starts
	var bare: float = base.get_used_rect().size.y
	print('  FULL %s = {foot = Vector2(%.3f, %.3f), hand = Vector2(%.3f, %.3f), rest = %.3f, reach = %.2f, tall = %.3f}' % [
		name.replace('full_', ''), foot.x, foot.y, hand.x, hand.y, axis.angle(), axis.length() * 44.0 / bare - .9, used.size.y / bare])

## The other outfits are painted on the same body in the same pose as the first one, so they share its
## head, gloves and fist layers and its cuts. Each only brings its own body, and legs per kind of boots:
## its own trousers and skirts, with the worn boots drawn over the feet.
func _outfits(first: String) -> void:
	var d: Dictionary = FULL[first]
	var pics = {}
	for f in DirAccess.get_files_at('res://art/raw/part'):
		if f.get_extension().to_lower() in ['jpg', 'jpeg', 'png', 'webp']:
			pics[f.get_basename()] = Cut.cut(_load('res://art/raw/part/' + f))
	var used: Rect2i = pics.base_bare.get_used_rect()
	for n in pics:
		used = used.merge(pics[n].get_used_rect())
	var below = _poly(d.hem + [700, pics.base_bare.get_height(), 330, pics.base_bare.get_height()])
	var gloves = d.gloves.map(_poly)
	var holes: Array = []
	for q in [_poly(d.head)] + gloves:
		holes.append_array(Geometry2D.offset_polygon(q, -4))
	var inside = func(at: Vector2, polys: Array) -> bool:
		return polys.any(func(q): return Geometry2D.is_point_in_polygon(at, q))
	for f in DirAccess.get_files_at('res://art/raw/full'):
		var id: String = f.get_basename()
		if not id.begins_with('outfit_') or id.ends_with('_swing') or id == first or f.get_extension() == 'import':
			continue
		var img: Image = Cut.cut(_load('res://art/raw/full/' + f))
		var name = id.replace('outfit_', 'full_')
		_layer(img, used, '%s_body' % name, func(at): return not Geometry2D.is_point_in_polygon(at, below) and not inside.call(at, holes))
		var boots = {'': null}
		for n in pics:
			if n.begins_with('boot_'):
				boots['_' + n.get_slice('_', 1)] = pics[n]
		for end in boots:
			for side in ['legl', 'legr']:
				var worn: Image = boots[end]
				_layer(img, used, '%s_%s%s' % [name, side, end], func(at):
					return at.y >= 690 and at.x >= 250 and at.x < 700 and (at.x < d.split) == (side == 'legl') and (at.y > 728 or not inside.call(at, gloves)), worn)
		_icon(img, id, func(at): return Geometry2D.is_point_in_polygon(at, _poly(d.outfit_icon)))
## the part of a picture where keep(point) holds, trimmed
func _icon(img: Image, name: String, keep: Callable) -> void:
	var out = Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a > 0 and keep.call(Vector2(x, y)):
				out.set_pixel(x, y, c)
	_save(out.get_region(out.get_used_rect()), name)

## the part of a picture where keep(point) holds, on the shared canvas
func _layer(img: Image, used: Rect2i, name: String, keep: Callable, over: Image = null) -> void:
	var out = Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0 and keep.call(Vector2(x, y)):
				out.set_pixel(x, y, c)
			if over != null and y >= BOOTS_OVER and keep.call(Vector2(x, y)):
				var b: Color = over.get_pixel(x, y) # worn boots go over the outfit's own feet
				if b.a > 0:
					out.set_pixel(x, y, b)
	_save(out.get_region(used), name, 320)
func _poly(flat: Array) -> PackedVector2Array:
	var poly = PackedVector2Array()
	for i in range(0, flat.size(), 2):
		poly.append(Vector2(flat[i], flat[i + 1]))
	return poly
## the grey and silver parts take the material's colours; outline, grip and brass stay
func _recolour(img: Image, body: Color, edge: Color) -> Image:
	var out: Image = img.duplicate()
	for y in out.get_height():
		for x in out.get_width():
			var c = out.get_pixel(x, y)
			if c.a == 0 or c.s > .22 or c.v < .3:
				continue
			var n = body.darkened(clampf((.75 - c.v) * 1.2, 0, .6)).lerp(edge, smoothstep(.72, 1.0, c.v))
			n.a = c.a
			out.set_pixel(x, y, n)
	return out
