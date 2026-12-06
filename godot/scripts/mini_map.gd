class_name MiniMap
extends Control
## The picture map in the map menu: the whole school (the same drawing as the game world, shrunk)
## with the zones, the buildings you can enter, the monsters and a "you are here" marker.
## With indoor = true it shows the floor of the building the hero is in instead.
## Tapping a zone or a building on the school map emits picked(kind, i): kind is 'zone' or 'dun'.

signal picked(kind: String, i: int)

var indoor = false
var sel = null # [kind, i] chosen by tapping
var view := Rect2(300, 70, 1220, 540) # the school grounds; the roads and trees around them are left out
var map: WorldMap
var p = Painter.new()
var _room_tex = {}

func _init(is_floor := false) -> void:
	indoor = is_floor
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP if not indoor else MOUSE_FILTER_IGNORE
	if indoor:
		var sc: Dictionary = W.scene()
		view = Rect2(Vector2.ZERO, sc.px * sc.scale) if not sc.is_empty() else Data.IN_RECT.grow(6)
	else:
		# the school drawing itself; drawn behind this control so the markers go on top
		map = WorldMap.new()
		map.show_behind_parent = true
		add_child(map)
		map.show_outdoors()
	resized.connect(_fit)

func k() -> float:
	return size.x / view.size.x

func _fit() -> void:
	# keep the map's shape: the height follows the width
	var h: float = round(size.x * view.size.y / view.size.x)
	if absf(custom_minimum_size.y - h) > .5:
		custom_minimum_size.y = h
	if map != null:
		map.scale = Vector2(k(), k())
		map.position = -view.position * k()

func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

## where a building you can enter is marked (two of them share อาคาร 7)
func dun_spot(i: int) -> Vector2:
	var d: Dictionary = Data.DUN[i]
	for o in Data.places():
		if o.id == d.b:
			var x: float = o.x
			if d.b == 7:
				x += -26 if d.floors < 999 else 26
			return Vector2(x, o.y - o.h * .5 - 6)
	return Vector2.ZERO

static func short_name(n: String) -> String:
	return n.replace('อาคาร ', 'อ.').replace('หอสมุดเนตรแก้ว', 'หอสมุด').replace('หอคอยแก้วไร้สิ้นสุด', 'หอคอย')

const BOSS_SPOT := Vector2(620, 345)
const ABYSS_SPOT := Vector2(1380, 100) # the plaza after Lv 40
const HILL_SPOT := Vector2(1475, 565) # outside the school: the east gate leads to the hill, the west one to the beach
const BEACH_SPOT := Vector2(345, 575)

func _gui_input(e: InputEvent) -> void:
	var down = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if not down or indoor:
		return
	var w: Vector2 = e.position / k() + view.position
	var r: float = 16 / k() # how close a tap must be to a marker, in world units
	var best = null
	var bd = r
	for i in Data.DUN.size():
		var dd = w.distance_to(dun_spot(i))
		if dd < bd:
			bd = dd; best = ['dun', i]
	if best == null and w.distance_to(Data.MARKET_SPOT) < r:
		best = ['zone', Data.MARKET]
	if best == null and w.distance_to(BOSS_SPOT) < r:
		best = ['zone', 2]
	if best == null and w.distance_to(ABYSS_SPOT) < r:
		best = ['zone', Data.ABYSS]
	if best == null and w.distance_to(HILL_SPOT) < r:
		best = ['zone', Data.TANGKUAN]
	if best == null and w.distance_to(BEACH_SPOT) < r:
		best = ['zone', Data.MERMAID]
	if best == null:
		for i in 2:
			var z: Array = Data.ZONES[i].get('map', Data.ZONES[i].rect)
			if Rect2(z[0], z[1], z[2] - z[0], z[3] - z[1]).grow(10).has_point(w):
				best = ['zone', i]
	if best != null:
		sel = best
		picked.emit(best[0], best[1])
		accept_event()

func _draw() -> void:
	p.begin(self)
	var s := k()
	p.save()
	p.scale(s, s)
	p.translate(-view.position.x, -view.position.y)
	if indoor:
		_draw_floor(s)
	else:
		_draw_school(s)
	p.restore()
	p.end()
	# frame
	draw_rect(Rect2(Vector2.ZERO, size), Color('#17335c'), false, 2.0)

## a ring that grows and fades, to make the hero easy to find
func _pulse(x: float, y: float, s: float, c: String) -> void:
	var t = fmod(W.T * 1.2, 1.0)
	p.ellipse_line(x, y, (6 + t * 14) / s, (6 + t * 14) / s, Painter.col(c).lerp(Color(1, 1, 1, 0), t), 2 / s)
	p.oval(x, y, 6 / s, 6 / s, '#ffffff')
	p.oval(x, y, 4.2 / s, 4.2 / s, c)

func _draw_school(s: float) -> void:
	var S: Dictionary = G.S
	var ts := 11.0 / s # text size that stays the same on screen
	# zones
	for i in 2:
		var z: Dictionary = Data.ZONES[i]
		var r: Array = z.get('map', z.rect)
		var lock: bool = G.plv() < z.need
		var here: bool = W.dun == null and W.zone == i
		var c = '#8a94a6' if lock else '#2fb36a' if i == 0 else '#e0861a'
		var on: bool = sel != null and sel[0] == 'zone' and sel[1] == i
		var fill = Painter.col(c)
		fill.a = .28 if on else .14 if here else .08
		p.rect(r[0], r[1], r[2] - r[0], r[3] - r[1], fill)
		var pts = [[r[0], r[1]], [r[2], r[1]], [r[2], r[3]], [r[0], r[3]], [r[0], r[1]]]
		p.line(pts, c, (3.0 if on or here else 1.6) / s)
		var name = z.n.split(' · ')[0] + (' 🔒' if lock else '')
		p.text(name, (r[0] + r[2]) / 2, r[1] + ts * 1.1, ts, c, '#ffffff', 2.5)
		p.text(z.lv, (r[0] + r[2]) / 2, r[1] + ts * 2.2, ts * .85, '#17335c', '#ffffff', 2.5)
	# monsters on the grounds
	if W.dun == null and not Data.ZONES[W.zone].get('out', false):
		for m in W.M:
			if m.dead:
				continue
			if m.type == 'boss':
				p.oval(m.x, m.y, 5 / s, 5 / s, '#ff3b6b')
			else:
				p.oval(m.x, m.y, (2.6 if m.elite else 1.8) / s, (2.6 if m.elite else 1.8) / s, '#ffc21a' if m.elite else '#e0304a')
	# the boss nest
	var bl: bool = G.plv() < Data.ZONES[2].need
	var bon: bool = sel != null and sel[0] == 'zone' and sel[1] == 2
	var mon: bool = sel != null and sel[0] == 'zone' and sel[1] == Data.MARKET
	_marker(Data.MARKET_SPOT, '🛒', 'ตลาด', false, mon, W.in_market(), '#12a150', s)
	_marker(BOSS_SPOT, '👑', 'รังบอส', bl, bon, W.dun == null and W.zone == 2, '#d6204a', s)
	var ab: bool = sel != null and sel[0] == 'zone' and sel[1] == Data.ABYSS
	for o in [[HILL_SPOT, '⛰️', 'เขาตังกวน', Data.TANGKUAN, '#2f9a4a'], [BEACH_SPOT, '🧜', 'นางเงือก', Data.MERMAID, '#2a86b8']]:
		_marker(o[0], o[1], o[2], G.plv() < Data.ZONES[o[3]].need, sel != null and sel[0] == 'zone' and sel[1] == o[3], W.dun == null and W.zone == o[3], o[4], s)
	_marker(ABYSS_SPOT, '🌀', 'อเวจี', G.plv() < Data.ZONES[Data.ABYSS].need, ab, W.dun == null and W.zone == Data.ABYSS, '#7b4ae0', s)
	# buildings you can enter
	for i in Data.DUN.size():
		var d: Dictionary = Data.DUN[i]
		var o: bool = G.unlocked_dun(i)
		var done: bool = int(S.dun.get(str(i), 0)) >= d.floors
		var on: bool = sel != null and sel[0] == 'dun' and sel[1] == i
		_marker(dun_spot(i), '✅' if done else '🏫', short_name(d.n), not o, on, W.dun != null and W.dun.i == i, Data.SETS[d.theme].c, s)
	# you are here
	if W.dun == null:
		_pulse(W.H.x, W.H.y, s, '#1766c4')
		p.text('ปาร์ตี้', W.H.x, W.H.y - 9 / s, ts, '#1766c4', '#ffffff', 2.5)
	else:
		var q = dun_spot(W.dun.i)
		_pulse(q.x, q.y + 16 / s, s, '#1766c4')

func _marker(q: Vector2, ic: String, name: String, lock: bool, on: bool, here: bool, c: String, s: float) -> void:
	var r := 11.0 / s
	if on or here:
		p.oval(q.x, q.y, r * 1.45, r * 1.45, '#1766c4' if here else '#f08a00')
	p.oval(q.x, q.y, r, r, '#ffffff')
	p.ellipse_line(q.x, q.y, r, r, '#8a94a6' if lock else c, 2 / s)
	p.text('🔒' if lock else ic, q.x, q.y + 4.5 / s, 12 / s, '#17335c')
	p.text(name, q.x, q.y + r + 10 / s, 10 / s, '#8a94a6' if lock else '#17335c', '#ffffff', 2.5)

func _draw_floor(s: float) -> void:
	var R: Rect2 = Data.IN_RECT
	var th: Array = Data.THEME[Data.DUN[W.dun.i].theme] if W.dun != null else Data.THEME.office
	p.rect(view.position.x, view.position.y, view.size.x, view.size.y, '#0b1030')
	var sc: Dictionary = W.scene()
	if not sc.is_empty():
		if not _room_tex.has(sc.img):
			_room_tex[sc.img] = load(sc.img) if ResourceLoader.exists(sc.img) else null
		if _room_tex[sc.img] != null:
			p.sprite(_room_tex[sc.img], view)
	else:
		p.rect(R.position.x, R.position.y, R.size.x, R.size.y, th[0])
		for r in W.walls:
			p.rect(r[0], r[1], r[2], r[3], th[2])
		for r in W.props:
			p.rect(r[0], r[1] - 5, r[2], r[3] + 5, th[3])
	if W.dun == null:
		return
	var st: Vector2 = W.dun.stairs
	p.oval(st.x, st.y, 9 / s, 9 / s, '#7dff9a' if W.dun.clear else '#ffffff55')
	p.text('🪜', st.x, st.y + 4 / s, 11 / s, '#17335c')
	for m in W.M:
		if m.dead:
			continue
		var big: bool = m.warden != ''
		p.oval(m.x, m.y, (5.0 if big else 2.6 if m.elite else 2.0) / s, (5.0 if big else 2.6 if m.elite else 2.0) / s, '#ff3b6b' if big else '#ffc21a' if m.elite else '#e0304a')
	_pulse(W.H.x, W.H.y, s, '#1766c4')
