extends Node2D
## Builds the scene: map, glow layers, Y-sorted actors, lighting, camera and the UI.

const ZONE_TINT := [Color(0.9, 0.91, 0.96), Color(0.86, 0.84, 0.94), Color(0.78, 0.58, 0.68), Color(0.86, 0.86, 1.0)]

var world_map: WorldMap
var windows: Node2D
var ground: Node2D
var actors: Node2D
var glow: Node2D
var texts: Node2D
var cam: Camera2D
var zoom_mul = 1.0 # the self-test zooms in for close-up screenshots
var tint: CanvasModulate
var light: PointLight2D
var hero: Node2D
var ui: Control

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color('#122046'))
	world_map = WorldMap.new()
	add_child(world_map)
	windows = _fx('windows')
	ground = _fx('ground')
	actors = Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	_make_xray()
	glow = _fx('glow')
	texts = _fx('text')
	hero = _actor('hero')
	_actor('pet')
	tint = CanvasModulate.new()
	tint.color = ZONE_TINT[0]
	add_child(tint)
	# a soft warm light that follows the hero
	light = PointLight2D.new()
	light.texture = Painter.glow_texture()
	light.texture_scale = 1.6
	light.energy = .18
	light.color = Color('#ffe2b0')
	add_child(light)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	cam.position = Data.CORE
	W.spawned.connect(_on_spawn)
	W.map_changed.connect(_on_map)
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = preload('res://scripts/ui.gd').new()
	layer.add_child(ui)
	ui.menu()
	if '--test' in OS.get_cmdline_user_args():
		_self_test()
	var q = str(JavaScriptBridge.eval('location.search')) if OS.has_feature('web') else ''
	# measuring switches, e.g. index.html?perftest&nolight
	if q.contains('nolight'): light.visible = false
	if q.contains('nomap'): world_map.visible = false
	if q.contains('noglow'):
		glow.visible = false
		windows.visible = false
	if q.contains('novig'): ui.vignette.visible = false
	if q.contains('nofx'):
		ground.visible = false
		texts.visible = false
	if '--perf' in OS.get_cmdline_user_args() or q.contains('perftest'):
		_perf_test()
	elif q.contains('perf') or '--fps' in OS.get_cmdline_user_args():
		ui.show_fps()

## performance test: godot --path . -- --perf  or  index.html?perftest  (prints where each frame's time goes)
## index.html?perf only shows an fps / GPU box on screen and leaves the game alone.
func _perf_test() -> void:
	G.no_save = true
	ui.show_fps()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await get_tree().create_timer(.3).timeout
	ui._start(true)
	G.S.lv = 9
	W.travel(1) # zone D: the busiest outdoor zone
	await get_tree().create_timer(3).timeout
	var tw = Time.get_ticks_msec()
	while not Art._warm.is_empty() and Time.get_ticks_msec() - tw < 60000:
		await get_tree().process_frame
	print('PERF cache warm after %.1fs' % ((Time.get_ticks_msec() - tw) / 1000.0 + 3))
	await get_tree().create_timer(1).timeout
	W.perf.clear()
	var frames = 0
	var worst = 0.0
	var hitches = 0
	var t0 = Time.get_ticks_usec()
	var last = t0
	while Time.get_ticks_usec() - t0 < 6_000_000:
		await get_tree().process_frame
		var now = Time.get_ticks_usec()
		worst = max(worst, (now - last) / 1000.0)
		if now - last > 25000:
			hitches += 1
		last = now
		frames += 1
	var total = (Time.get_ticks_usec() - t0) / 1000.0
	print('PERF frames=%d avg=%.2fms fps=%d worst=%.1fms hitches>25ms=%d monsters=%d drawcalls=%d' % [frames, total / frames, frames * 1000 / total, worst, hitches, W.M.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	print('PERF memory=%.0fMB cached bodies=%d' % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Art._body_cache.size()])
	var keys = W.perf.keys()
	keys.sort_custom(func(a, b): return W.perf[a] > W.perf[b])
	for k in keys:
		print('PERF   %-14s %.2f ms/frame' % [k, W.perf[k] / 1000.0 / frames])
	if not OS.has_feature('web'):
		get_tree().quit()

## smoke test: godot --path . -- --test  (plays a little, opens every menu, saves screenshots to user://)
func _self_test() -> void:
	G.no_save = true
	var shot := func(n: String):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png('user://test_%s.png' % n)
		print('shot ', n)
	await get_tree().create_timer(.5).timeout
	await shot.call('menu')
	ui._start(true)
	G.S.lv = 12; G.S.gold = 99999; G.S.stone = 999; G.S.tk = 30; G.S.pts = 5
	for i in 16: # weapons from Lv 1 to 38: every material step should look different
		var it = G.make_item(1 + i * 5 / 2, i % 4)
		if i < 12: it.s = 'w'
		G.S.bag.append(it)
	G.S.eq.w.plus = 9
	await get_tree().create_timer(6).timeout
	await shot.call('zone_a')
	for i in 8:
		W.skill(i)
	await get_tree().create_timer(.25).timeout
	await shot.call('skills_fx')
	for i in 8: # one piece for every slot, some worn and some left in the bag
		var it = G.make_item(12, i % 4)
		it.s = Data.SLOT_ORDER[i]
		G.S.bag.append(it)
		if i in [1, 3, 5, 6]:
			G.equip(it.id)
	ui.open_bag(); await shot.call('bag')
	await get_tree().process_frame
	ui.sheet_scroll.scroll_vertical = 320; await shot.call('bag_list')
	ui._set_filter('f'); await shot.call('bag_boots')
	ui._set_filter('')
	G.equip_best(); await shot.call('bag_best')
	ui.show_item(G.S.eq.w.id); ui._forge(G.S.eq.w.id)
	await get_tree().create_timer(1.4).timeout
	await shot.call('forge')
	ui.open_stat(); await shot.call('stat')
	ui.open_skills(); await shot.call('skilltab')
	ui.open_map()
	await get_tree().process_frame
	for c in ui.sheet_body.get_children():
		if c is MiniMap:
			c.sel = ['dun', 0]
			c.picked.emit('dun', 0)
	await shot.call('map')
	ui.open_gacha(); ui._pull(10)
	await get_tree().create_timer(1.6).timeout
	await shot.call('gacha')
	ui.modal.visible = false
	ui.open_pick(); ui._pick_group(0); await shot.call('pick')
	ui.close_sheet()
	W.travel(2)
	await get_tree().create_timer(4).timeout
	await shot.call('boss')
	W.enter(0)
	await get_tree().create_timer(5).timeout
	await shot.call('dungeon')
	ui.open_map(); await get_tree().process_frame; await shot.call('map_dungeon')
	ui.close_sheet()
	W.travel(1)
	await get_tree().create_timer(4).timeout
	await shot.call('zone_d')
	# monster look by level grade, side by side next to the hero
	G.S.auto = false
	W.clear_monsters()
	zoom_mul = 2.4
	for k in Data.JOB_ORDER:
		G.S.job = k
		await get_tree().create_timer(.8).timeout
		await shot.call('job_' + k)
	zoom_mul = 1.3
	for row in 2:
		for i in 5:
			var ty = ['monkey', 'dog', 'knight', 'slime', 'imp'] if row == 0 else ['bird', 'spider', 'ghost', 'golem', 'eye']
			var m = W.spawn(ty[i], [2, 7, 14, 22, 32][i], Vector2(W.H.x - 60 + i * 30, W.H.y - 70 + row * 45))
			m.wait = 999.0; m.stun = 999.0
	await get_tree().create_timer(2.5).timeout
	await shot.call('grades')
	# every class's skills, cast on the stunned monsters above
	for k in Data.JOB_ORDER:
		G.S.job = k
		for i in 8:
			W.H.cd[i] = 0.0
		for i in [0, 2, 3, 1]:
			W.skill(i)
		await get_tree().create_timer(.2).timeout
		await shot.call('skills_' + k)
	# hero and a monster standing behind a building: the wall should go see-through around them
	G.S.job = 'sword'
	var spot = null
	for j in range(40, 80):
		for i in range(60, 180):
			var x = i * 8.0; var y = j * 8.0
			if not W.nav.solid_at(x, y) and W.nav.solid_at(x, y + 12) and W.nav.solid_at(x + 40, y + 12) and not W.nav.solid_at(x + 40, y):
				spot = Vector2(x, y)
				break
		if spot != null:
			break
	if spot != null:
		W.clear_monsters()
		W.H.x = spot.x; W.H.y = spot.y
		var mm = W.spawn('knight', 20, Vector2(spot.x + 40, spot.y))
		mm.wait = 999.0; mm.stun = 999.0
		zoom_mul = 2.4
		await get_tree().create_timer(1.2).timeout
		await shot.call('xray')
	zoom_mul = 1.0
	ui.open_stat(); await shot.call('stat_jobs')
	ui.open_bag(); await shot.call('bag_mage')
	# class advancement, a full item set and the buff skills
	ui.close_sheet()
	G.S.job = 'axe'
	G.S.lv = 45; G.S.tier = 0
	var before = G.stats().atk
	print('advance ', G.advance(), ' ', G.advance(), ' ', G.advance(), ' tier=', G.tier(), ' atk ', before, '->', G.stats().atk)
	for s in ['w', 'a', 'r']:
		var it = G.make_item(30, 0, 'monkey')
		it.s = s
		G.S.eq[s] = it
	print('set monkey=', G.set_n('monkey'), ' 3pc=', G.set3('monkey'), ' name=', G.iname(G.S.eq.w))
	var mm2 = W.spawn('golem', 20, Vector2(W.H.x + 30, W.H.y))
	mm2.wait = 999.0; mm2.stun = 999.0
	for i in [8, 9]:
		W.H.cd[i] = 0.0
		print('buff ', i, ' ', G.sk(i).n, ' cast=', W.skill(i), ' : ', G.skill_desc(i, 1))
	print('buffed hp ', G.buffed('hp'), ' dr ', G.buffed('dr'), ' aura ', G.buffed('aura'))
	zoom_mul = 2.4
	await get_tree().create_timer(.6).timeout
	await shot.call('buffs')
	zoom_mul = 1.0
	ui.open_stat(); await shot.call('advance')
	ui.show_item(G.S.eq.w.id); await shot.call('set_item')
	ui.open_skills(); await shot.call('skills_buff')
	print('TEST DONE lv=%d kills=%d' % [G.S.lv, G.S.kills])
	get_tree().quit()

func _fx(kind: String) -> Node2D:
	var n = Node2D.new()
	n.set_script(preload('res://scripts/fx.gd'))
	n.layer = kind
	add_child(n)
	return n

func _actor(kind: String, m := {}) -> Node2D:
	var n = Node2D.new()
	n.set_script(preload('res://scripts/actor.gd'))
	actors.add_child(n)
	n.setup(kind, m)
	return n

func _on_spawn(m: Dictionary) -> void:
	_actor('mon', m)

# ---------- see-through walls ----------
## Every building is drawn a second time, OVER the characters. That copy is invisible except in
## soft oval "windows" around the characters standing behind that building, where it is
## half transparent: the wall covers them, but you can still see them through it.
var xray: Array = [] # [node, building]
const XRAY_MAX = 16
const XRAY_SHADER = """
shader_type canvas_item;
uniform vec4 holes[16]; // centre x, y, radius x, y in world pixels
uniform int count = 0;
uniform float strength = 0.6;
varying vec2 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float a = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= count) { break; }
		vec2 d = (wpos - holes[i].xy) / holes[i].zw;
		a = max(a, 1.0 - smoothstep(0.7, 1.0, length(d)));
	}
	if (a <= 0.001) { discard; }
	COLOR.a *= a * strength;
}
"""

func _make_xray() -> void:
	var sh = Shader.new()
	sh.code = XRAY_SHADER
	for o in world_map._sorted():
		if o.h <= 0:
			continue
		var n = WorldMap.new()
		n.only = o
		var mat = ShaderMaterial.new()
		mat.shader = sh
		n.material = mat
		n.visible = false
		add_child(n)
		xray.append([n, o])

## is (x, y) hidden behind building o? (same test as Nav.behind, for one building)
static func _covers(o, x: float, y: float) -> bool:
	if Nav.in_foot(o, x, y):
		return false
	var z = 4.0
	while z <= o.h + 4:
		if Nav.in_foot(o, x, y - 8 + z):
			return true
		z += 5
	return false

func _update_xray() -> void:
	var holes = {}
	if W.dun == null:
		for a in actors.get_children():
			if not a.visible or a.kind == 'pet' or a.fly:
				continue
			var o = a._src()
			if o.is_empty() or (a.kind == 'mon' and o.dead) or not a._is_behind(o.x, o.y):
				continue
			var h: float
			if a.kind == 'hero':
				h = 52.0 * Data.K
			elif o.type == 'boss':
				h = 112.0 * Data.K
			else:
				h = Data.MT[o.type].h * (2.2 if o.warden else 1.45 if o.elite else 1.0) * (1 + o.get('g', 0) * .05) * Data.K
			var hole = Vector4(o.x, o.y - h * .45, max(10.0, h * .6), h * .68 + 4)
			for i in xray.size():
				if _covers(xray[i][1], o.x, o.y):
					if not holes.has(i):
						holes[i] = []
					if holes[i].size() < XRAY_MAX:
						holes[i].append(hole)
	for i in xray.size():
		var n: Node2D = xray[i][0]
		var list: Array = holes.get(i, [])
		n.visible = not list.is_empty()
		if n.visible:
			var pad = list.duplicate()
			while pad.size() < XRAY_MAX:
				pad.append(Vector4.ZERO)
			n.material.set_shader_parameter('holes', pad)
			n.material.set_shader_parameter('count', list.size())

func _on_map() -> void:
	if W.dun != null:
		world_map.show_floor(Data.DUN[W.dun.i].theme, W.walls, W.props)
	else:
		world_map.show_outdoors()
	windows.queue_redraw()

func _process(dt: float) -> void:
	if not ui.modal_open():
		_keys()
		var t0 = Time.get_ticks_usec()
		W.update(dt)
		W.perf_add('update', Time.get_ticks_usec() - t0)
	var tw = Time.get_ticks_usec()
	Art.warm_step(3000)
	Sfx.warm_step(2000)
	W.perf_add('warm', Time.get_ticks_usec() - tw)
	_update_xray()
	var vs = get_viewport_rect().size
	cam.zoom = Vector2.ONE * (2.5 if vs.x < 600 else 3.2) * zoom_mul
	var hx = vs.x / 2 / cam.zoom.x; var hy = vs.y / 2 / cam.zoom.y
	var tx: float = clamp(W.H.x, hx, Data.WW - hx); var ty: float = clamp(W.H.y - 8, hy, Data.WH - hy)
	var k = 1 - pow(.86, dt * 60)
	cam.position += (Vector2(tx, ty) - cam.position) * k
	cam.offset = Vector2(randf_range(-6, 6), randf_range(-6, 6)) * W.shake / cam.zoom.x if W.shake > 0 else Vector2.ZERO
	tint.color = tint.color.lerp(ZONE_TINT[W.zone], min(1, dt * 3))
	light.position = Vector2(W.H.x, W.H.y - 8)

var _key_joy = false
func _keys() -> void:
	var x = int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y = int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if x != 0 or y != 0:
		var v = Vector2(x, y).normalized()
		W.joy = {x = v.x, y = v.y, mag = 1.0}
		_key_joy = true
	elif _key_joy:
		W.joy = null
		_key_joy = false

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo) or ui.modal_open():
		return
	match e.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			W.skill(G.S.slots[e.keycode - KEY_1])
		KEY_Q:
			W.drink()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if W.running:
			G.save()
