extends SceneTree
## Makes the skill effect pictures in art/fx/ from art/raw/fx/. They are painted on black and drawn
## with additive blending, so black is see-through: the near-black noise is removed and the rest trimmed.
## The ones in SOLID are drawn normally over the scene, so their brightness becomes their opacity.
##   godot --headless --path . -s res://tools/make_fx.gd
##   godot --headless --path . --import
const OUT := 'res://art/fx'
const FLOOR := .045 # darker than this is background
const MOST := 384
const SOLID := ['ice', 'roar', 'aura', 'orbit', 'axe_slam', 'axe_blood', 'axe_giant', 'axe_quake', 'wings_3_0', 'wings_3_1', 'wings_3_2'] # would wash out over bright grass if added to it

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in DirAccess.get_files_at('res://art/raw/fx'):
		if not f.get_extension().to_lower() in ['jpg', 'jpeg', 'png', 'webp']:
			continue
		var img = Image.load_from_file(ProjectSettings.globalize_path('res://art/raw/fx/' + f))
		var solid: bool = f.get_basename() in SOLID
		img.convert(Image.FORMAT_RGBA8 if solid else Image.FORMAT_RGB8)
		var used = Rect2i()
		var any = false
		for y in img.get_height():
			for x in img.get_width():
				var c: Color = img.get_pixel(x, y)
				var n = Color(maxf(0, c.r - FLOOR), maxf(0, c.g - FLOOR), maxf(0, c.b - FLOOR)) * (1.0 / (1.0 - FLOOR))
				var lit := maxf(n.r, maxf(n.g, n.b))
				n.a = 1.0
				if solid:
					var a := minf(1.0, lit * (5.0 if f.begins_with('axe_quake') or f.begins_with('wings') else 1.35)) # dark stone must stay solid
					n = Color(n.r / a, n.g / a, n.b / a, a) if a > 0 else Color(0, 0, 0, 0)
				img.set_pixel(x, y, n)
				if lit > .04:
					used = used.expand(Vector2i(x, y)) if any else Rect2i(x, y, 1, 1)
					any = true
		var out: Image = img.get_region(used)
		if solid:
			out.fix_alpha_edges()
		var k = minf(1.0, float(MOST) / maxi(out.get_width(), out.get_height()))
		out.resize(roundi(out.get_width() * k), roundi(out.get_height() * k), Image.INTERPOLATE_LANCZOS)
		out.save_png('%s/%s.png' % [OUT, f.get_basename()])
		print('%s %dx%d' % [f.get_basename(), out.get_width(), out.get_height()])
	quit()
