extends Node
## Autoload "W": hero, monsters, drops, skills, zones and buildings.
## Ported from js/06-world.js, 07-buildings.js, 09-combat.js

signal spawned(m: Dictionary)
signal map_changed # outdoors <-> a building floor
signal toasted(text: String, color: Color)

var nav: Nav
var S: Dictionary:
	get: return G.S
var H: Dictionary = {}
var M: Array = []
var DR: Array = []
var PR: Array = []
var FX: Array = []
var zone = 0
var T = 0.0
var shake = 0.0
var joy = null # {x, y, mag}
var boss = null
var dead_t = 0.0
var boss_t = 0.0
var dun = null # {i, f, clear, start, stairs}
var walls: Array = []
var props: Array = []
var running = false

## microseconds spent per part, summed until read (see main.gd --perf)
var perf = {}
func perf_add(k: String, us: int) -> void:
	perf[k] = perf.get(k, 0) + us

func _ready() -> void:
	nav = Nav.new()
	H = new_hero()

func new_hero() -> Dictionary:
	var cd = []
	cd.resize(Data.SKILLS.size())
	cd.fill(0.0)
	return {x = 556.0, y = 358.0, face = 1, cd = cd, shield = 0.0, rage = 0.0, rageAtk = 0.0,
		chain = null, potCd = 0.0, wait = 0.0, swing = 0.0, spin = 0.0, flash = 0.0, hp = 1.0, moving = false,
		chase = null, best = 0.0, since = 0.0, pet = null,
		buff = {}, aura_t = 0.0, lab_t = 0.0, cls_t = 0.0} # buff: skill index -> seconds left; *_t: set effect timers

func begin(job: String, is_new: bool) -> void:
	G.S = G.fresh(job) if is_new else G.load_save(job)
	H = new_hero()
	H.hp = G.stats().hp
	dead_t = 0
	FX.clear()
	outdoors()
	running = true
	travel(1 if S.zone == 2 else S.zone)

# ---------- effects (drawn by fx.gd) ----------
func toast(t: String, c = '#ffffff') -> void:
	toasted.emit(t, Painter.col(c))

func text(x: float, y: float, s: String, c = '#ffffff', sz := 11.0) -> void:
	FX.append({k = 't', x = x + randf_range(-5, 5), y = y, s = s, c = c, sz = sz, t = .9})

func burst(x: float, y: float, c, n := 8, sp := 80.0) -> void:
	for i in n:
		var a = randf_range(0, TAU); var v = randf_range(15, sp)
		FX.append({k = 'p', x = x, y = y, vx = cos(a) * v, vy = sin(a) * v - 25, t = randf_range(.25, .7), c = c, s = randf_range(.8, 1.8)})

func ring(x: float, y: float, r: float, c, t := .4) -> void:
	FX.append({k = 'r', x = x, y = y, r = r, c = c, t = t, max = t})

# ---------- helpers ----------
func dist(a, b) -> float:
	return Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y))

func spot(z: int, far := 0.0) -> Vector2:
	var r: Array = Data.ZONES[z].rect
	var q = Vector2.ZERO
	for i in 60:
		q = Vector2(randf_range(r[0], r[2]), randf_range(r[1], r[3]))
		if not nav.solid_at(q.x, q.y) and nav.seen[nav.cell_of(q.x, q.y)] and (far == 0 or q.distance_to(Vector2(H.x, H.y)) > far):
			return q
	return nav.free_near(q.x, q.y)

func spawn(type: String, lv: int, at = null, elite := false) -> Dictionary:
	var d: Dictionary = Data.MT[type]
	var q: Vector2 = at if at != null else spot(zone, 55)
	var k: float = 1.0 if type == 'boss' else (1 + .3 * (lv - 1)) * (4 if elite else 1)
	var m = {type = type, lv = lv, elite = elite, v = randi() % 3, x = q.x, y = q.y, hx = q.x, hy = q.y,
		hp = round(d.hp * k), atk = d.atk * (1.0 if type == 'boss' else 2.2 * (1 + .2 * (lv - 1)) * (1.5 if elite else 1.0)),
		wait = randf_range(.3, 1), flash = 0.0, stun = 0.0, ice = 0.0, ph = randf_range(0, 9), face = 1, aggro = false,
		slam = 0.0, cast = null, call = 12.0, lunge = 0.0, moving = false, dead = false, warden = '', skip = 0.0,
		g = 0 if type == 'boss' else Data.mgrade(lv)}
	m.max = m.hp
	Art.queue_monster(type, m.v, m.g)
	M.append(m)
	spawned.emit(m)
	return m

func clear_monsters() -> void:
	for m in M:
		m.dead = true
	M.clear()

func populate() -> void:
	var z: Dictionary = Data.ZONES[zone]
	var alive = M.filter(func(m): return not m.dead and m.type != 'boss').size()
	while alive < z.count:
		var lo: int = max(z.min, min(z.max - 1, S.lv - 1))
		var lv = int(round(randf_range(lo, min(z.max, lo + 2))))
		spawn(z.types.pick_random(), lv, null, randf() < .06)
		alive += 1

func outdoors() -> void:
	if dun == null and not walls.is_empty():
		return
	dun = null
	walls = []
	nav.outdoors()
	map_changed.emit()

func travel(z: int) -> void:
	if S.lv < Data.ZONES[z].need:
		toast('ต้อง Lv %d' % Data.ZONES[z].need)
		return
	var was_in = dun != null
	dun = null
	if was_in:
		nav.outdoors()
		map_changed.emit()
	zone = z
	S.zone = z
	clear_monsters(); DR.clear(); PR.clear(); boss = null
	var q = nav.free_near(Data.ZONES[z].start[0], Data.ZONES[z].start[1])
	H.x = q.x; H.y = q.y; H.chase = null
	if z == 2:
		boss = spawn('boss', 10, Vector2(620, 345))
		toast('👑 พญาวานรแก้ว! หลบวงสีแดง', '#ff8ad8')
		Sfx.play(80, 1.2, 'sawtooth', 45, .12)
		shake = .6
	else:
		populate()
		toast(Data.ZONES[z].n)
	G.save()

# ---------- inside the school buildings ----------
func build_floor() -> void:
	var d: Dictionary = Data.DUN[dun.i]
	var R = Data.IN_RECT
	var x = R.position.x; var y = R.position.y; var w = R.size.x; var h = R.size.y
	walls = [[x, y, w, 16], [x, y + h - 8, w, 8], [x, y, 8, h], [x + w - 8, y, 8, h]]
	props = []
	# corridor in the middle, three rooms on each side
	for wy in [y + 128, y + 200]:
		var sx = x + 8
		for i in 3:
			var door: float = x + 48 + i * 176 + ((dun.f * 40 + i * 32 + (48 if wy > y + 150 else 0)) % 80)
			walls.append([sx, wy, door - sx, 8])
			sx = door + 48
		walls.append([sx, wy, x + w - 8 - sx, 8])
	for wx in [x + 184, x + 360]:
		walls.append([wx, y + 16, 8, 112])
		walls.append([wx, y + 208, 8, h - 216])
	for r in 2:
		for i in 3:
			var rx = x + 40 + i * 176; var ry = y + (236 if r else 44)
			for a in 3:
				for b in 2:
					if (a + b + i + r + dun.f) % 5 == 0:
						continue
					var px = rx + a * 40; var py = ry + b * 40
					if d.theme == 'lib': props.append([px - 8, py, 32, 8])
					elif d.theme == 'tower': props.append([px + ((a + b) % 2) * 8, py, 8, 8])
					else: props.append([px, py, 16, 8])
	var grid = PackedByteArray()
	grid.resize(nav.GW * nav.GH)
	grid.fill(1)
	var rects = [[x, y, w, h, 0]]
	for rc in walls + props:
		rects.append([rc[0], rc[1], rc[2], rc[3], 1])
	for rc in rects:
		for j in range(int(rc[1] / Nav.CS), int(ceil((rc[1] + rc[3]) / Nav.CS))):
			for i in range(int(rc[0] / Nav.CS), int(ceil((rc[0] + rc[2]) / Nav.CS))):
				grid[j * nav.GW + i] = rc[4]
	dun.start = Vector2(x + 28, y + 168)
	dun.stairs = Vector2(x + w - 36, y + 168)
	nav.set_grid(grid)
	nav.flood(dun.start.x, dun.start.y)
	map_changed.emit()

func enter(i: int) -> void:
	var d: Dictionary = Data.DUN[i]
	if not G.unlocked_dun(i):
		toast('ยังล็อกอยู่')
		return
	var best = int(S.dun.get(str(i), 0))
	var f: int = best + 1 if d.floors == 999 else (1 if best >= d.floors else best + 1)
	dun = {i = i, f = f, clear = false}
	zone = 3
	build_floor()
	floor_start()
	G.save()

func floor_start() -> void:
	H.chain = null
	var d: Dictionary = Data.DUN[dun.i]
	var lv: int = d.lv + (dun.f - 1 if d.floors == 999 else int(floor((dun.f - 1) * .6)))
	clear_monsters(); DR.clear(); PR.clear(); boss = null; FX.clear()
	H.x = dun.start.x; H.y = dun.start.y; H.erase('path'); H.chase = null
	var last: bool = dun.f % 5 == 0 if d.floors == 999 else dun.f == d.floors
	var n: int = 32 if last else min(64, 45 + dun.f * 3)
	for i in n:
		spawn(d.types.pick_random(), lv, spot(3, 100), randf() < .06)
	if last:
		var m = spawn(d.boss, lv + 1, nav.free_near(Data.IN_RECT.position.x + 448, Data.IN_RECT.position.y + 72))
		m.warden = d.bn
		m.hp = round(m.hp * 14); m.max = m.hp
		m.atk *= 1.5
		m.slam = 3.0
	# buildings are harder than the open grounds
	var deep: float = 1 + (dun.f - 1) * .08 if d.floors == 999 else 1.0
	var hm: float = (2 + 1.2 * dun.i) * deep
	var am: float = (1.7 + 0.9 * dun.i) * deep * .52
	for m in M:
		m.hp = round(m.max * (hm if m.warden else hm * .6)); m.max = m.hp
		m.atk *= am / .52 if m.warden else am
	toast('%s ชั้น %d%s' % [d.n, dun.f, (' · 👑 ' + d.bn) if last else ''], '#ff8ad8' if last else '#ffffff')

func floor_clear() -> void:
	var d: Dictionary = Data.DUN[dun.i]
	var first: bool = dun.f > int(S.dun.get(str(dun.i), 0))
	if first:
		S.dun[str(dun.i)] = dun.f
	var tk = 0
	if first:
		tk = (5 if dun.f % 5 == 0 else 1) if d.floors == 999 else (8 if dun.f == d.floors else 2)
	elif dun.f == d.floors:
		tk = 2
	S.tk += tk
	S.gold += 40 * d.lv
	S.stone += 3 + dun.i
	dun.clear = true
	toast('ผ่านชั้น %d! %sไปที่บันได' % [dun.f, ('🎟️+%d ' % tk) if tk else ''], '#7dff9a')
	Sfx.play(600, .6, 'sine', 1300, .1)
	G.save()

func next_floor() -> void:
	var d: Dictionary = Data.DUN[dun.i]
	if dun.f >= d.floors:
		toast('🏆 พิชิต ' + d.n + ' แล้ว!', '#ffd83d')
		travel(1)
		return
	dun.f += 1
	dun.clear = false
	build_floor()
	floor_start()

# ---------- combat ----------
func big(m) -> bool:
	return m.type == 'boss' or m.warden != ''

func dmg_mon(m: Dictionary, mult: float, quiet := false) -> void:
	if m.dead:
		return
	var wp = Data.tier(S.eq.w.plus)
	if wp >= 2:
		burst(m.x, m.y - 14 * Data.K, Data.AURA[wp], wp * 3, 50 + wp * 20)
	var s = G.stats()
	var cr = randf() * 100 < s.crit
	if (m.elite or big(m)) and G.set3('tower'):
		mult *= 1.35
	if cr and G.set3('class') and T >= H.cls_t:
		H.cls_t = T + .15
		for j in H.cd.size():
			H.cd[j] = max(0, H.cd[j] - .3)
	var d = int(round(s.atk * mult * randf_range(.9, 1.1) * (2 if cr else 1)))
	m.hp -= d; m.flash = .1; m.aggro = true
	text(m.x, m.y - (80 if m.type == 'boss' else 28) * Data.K, str(d) + ('!' if cr else ''), '#ffb52e' if cr else '#ffffff', 16 if cr else 11)
	burst(m.x, m.y - 12 * Data.K, '#ffd23f' if cr else '#bff6ff', 8 if cr else 3)
	if s.leech:
		H.hp = min(s.hp, H.hp + d * s.leech / 100.0)
	if not quiet:
		Sfx.play(420 if cr else 300, .06, 'square', 180 if cr else 140, .025)
	if m.hp <= 0:
		kill(m)

func kill(m: Dictionary) -> void:
	m.dead = true
	var is_b: bool = m.type == 'boss'
	burst(m.x, m.y - 12 * Data.K, '#7ff5ff', 100 if is_b else 16, 220 if is_b else 100)
	S.kills += 1
	var diff: int = S.lv - m.lv
	var owl: float = 1 + G.pet_lv('owl') * .1 if S.pet == 'owl' else 1.0
	var xp = int(round((900.0 if is_b else (12 + m.lv * 7) * (4 if m.elite else 1) * (1.15 if dun != null else 1.0) * (12 if m.warden else 1) * (.3 if diff > 3 else 1.0)) * owl))
	var gold = int(round((800.0 if is_b else (4 + m.lv * 3) * randf_range(.8, 1.3) * (4 if m.elite else 1) * (15 if m.warden else 1)) * owl))
	S.gold += gold
	gain(xp)
	text(m.x, m.y - 40 * Data.K, '+%d EXP' % xp, '#c9a2ff')
	if is_b:
		S.boss += 1
		S.tk += 10 if S.boss == 1 else 3
		boss = null; shake = 1
		for i in 4:
			drop(m, G.make_item(10, 3 if i < 1 else 2, 'monkey' if i == 1 else ''))
		S.stone += 20; S.wins += 1
		toast('🏆 ชนะพญาวานรแก้ว!', '#ffd83d')
		boss_t = 45
		Sfx.play(500, 1.2, 'triangle', 1500, .12)
	elif m.warden:
		shake = .8
		drop(m, G.make_item(m.lv, 3 if randf() < .35 else 2))
		drop(m, G.make_item(m.lv, 3 if randf() < .35 else 2, Data.DUN[dun.i].theme)) # every warden gives a piece of its building's set
		S.stone += 10
		Sfx.play(500, 1, 'triangle', 1500, .12)
	else:
		if randf() < (1.0 if m.elite else .1 if dun != null else .14):
			var r = null
			if m.elite:
				r = 3 if randf() < .2 else 2 if randf() < .6 else 1
			var set_k = ''
			if dun != null and randf() < (.3 if m.elite else .12):
				set_k = Data.DUN[dun.i].theme
			drop(m, G.make_item(m.lv, r, set_k))
	if G.set3('office'):
		var mx = G.stats().hp
		H.hp = min(mx, H.hp + mx * .03)
	if G.set3('hall') and not is_b:
		ring(m.x, m.y, 40, Data.SETS.hall.c, .35)
		burst(m.x, m.y - 6, '#ff9a4a', 14, 110)
		for o in M:
			if not o.dead and dist(o, m) < 40:
				dmg_mon(o, 1.2, true)
		if randf() < (1.0 if m.elite else .28):
			var n = 5 if m.elite else 1
			S.stone += n
			text(m.x, m.y - 54 * Data.K, '💠+%d' % n, '#7ff5ff')
		if randf() < .08:
			S.pot += 1
			text(m.x, m.y - 66 * Data.K, '🧪+1', '#ff9ab0')

func drop(m: Dictionary, it: Dictionary) -> void:
	var q = nav.free_near(m.x + randf_range(-26, 26), m.y + randf_range(-16, 16))
	DR.append({x = q.x, y = q.y, it = it, t = 0.0, dead = false, magnet = false})
	if it.has('set'):
		Sfx.play(700, .8, 'sine', 1800, .1)
		toast('🧩 ชิ้นชุด! %s (มีแล้ว %d/3 ชิ้นที่ใส่)' % [G.iname(it), G.set_n(it.set)], Data.SETS[it.set].c)
	elif it.r >= 2:
		Sfx.play(700, .6, 'sine', 1500, .1)
		toast(('🔥 ตำนาน! ' if it.r == 3 else '✨ ล้ำค่า! ') + G.iname(it), Data.RAR[it.r].c)

func pick_up(d: Dictionary) -> void:
	var it: Dictionary = d.it
	d.dead = true
	var cur = S.eq[it.s]
	if cur == null:
		S.eq[it.s] = it
		toast('สวมใส่ ' + G.iname(it), Data.RAR[it.r].c)
	elif it.r < S.salv and G.power(it) <= G.power(cur):
		S.stone += G.salv_val(it)
		text(H.x, H.y - 46 * Data.K, 'ย่อย 💠+%d' % G.salv_val(it), '#7ff5ff')
	elif S.bag.size() >= Data.BAG:
		S.stone += G.salv_val(it)
		text(H.x, H.y - 46 * Data.K, 'กระเป๋าเต็ม ย่อยแล้ว', '#ffb4b4')
	else:
		S.bag.append(it)
		text(H.x, H.y - 46 * Data.K, G.iname(it), Data.RAR[it.r].c)
	Sfx.play(900, .08, 'sine', 1300, .04)

func gain(x: int) -> void:
	S.xp += x
	while S.xp >= G.need(S.lv):
		S.xp -= G.need(S.lv)
		S.lv += 1
		S.pts += 3
		H.hp = G.stats().hp
		ring(H.x, H.y, 110, '#ffe45c', .8)
		burst(H.x, H.y - 20 * Data.K, '#ffe45c', 60, 180)
		text(H.x, H.y - 52 * Data.K, 'LEVEL UP!', '#ffe45c', 22)
		Sfx.play(400, .7, 'triangle', 1300, .12)
		if G.can_advance() and S.lv == Data.TIER_LV[G.tier() + 1]:
			toast('🎖️ เลื่อนขั้นเป็น %s ได้แล้ว! แตะเมนูตัวละคร' % G.title(null, G.tier() + 1), Data.TIER_COL[G.tier() + 1])
		for si in Data.SKILLS.size():
			var sk: Dictionary = G.sk(si)
			if sk.lv != S.lv or sk.has('tier'): # buff skills come with the class advancement
				continue
			var free: int = S.slots.find(null)
			if not S.slots.has(si) and free >= 0:
				S.slots[free] = si
			toast('ปลดสกิล ' + sk.ic + ' ' + sk.n + ('' if S.slots.has(si) else ' · ใส่ได้ที่เมนูสกิล'), '#ffe45c')
		for z in Data.ZONES:
			if z.need == S.lv:
				toast('🔓 เปิด' + z.n + ' แล้ว ดูที่แผนที่', '#ffe45c')
		G.save()
		G.changed.emit()

func hurt_hero(d: float) -> void:
	if dead_t > 0:
		return
	var s = G.stats()
	var n: int = max(1, int(round(d * (1 - G.reduction(s.def)) * (.4 if H.shield > 0 else 1.0) * (1 - min(.6, G.buffed('dr'))))))
	H.hp -= n
	H.flash = .12
	text(H.x, H.y - 34 * Data.K, '-%d' % n, '#ff7474')
	if H.hp > 0 and H.hp < s.hp * .3 and T >= H.lab_t and G.set3('lab'):
		H.lab_t = T + 40
		H.shield = 6.0
		H.hp = min(s.hp, H.hp + s.hp * .3)
		ring(H.x, H.y, 34, Data.SETS.lab.c, .7)
		text(H.x, H.y - 50 * Data.K, '🧬 ชุดกลายพันธุ์!', Data.SETS.lab.c, 14)
	if H.hp <= 0:
		H.hp = 0
		dead_t = 4
		var lost = int(round(S.gold * .05))
		S.gold -= lost
		toast('พลังหมด! เสีย 🪙%d กำลังฟื้น' % lost, '#ff9a9a')
		Sfx.play(200, .8, 'sawtooth', 50, .1)

## damage everything in a straight line from the hero toward t; returns the direction
func _line_hit(t: Dictionary, near: Array, length: float, width: float, mult: float, stun := 0.0) -> Vector2:
	var n: float = max(dist(t, H), 1)
	var ux: float = (t.x - H.x) / n; var uy: float = (t.y - H.y) / n
	H.face = -1 if ux < 0 else 1
	for m in near:
		var dx: float = m.x - H.x; var dy: float = m.y - H.y
		var a = dx * ux + dy * uy; var b: float = abs(dx * uy - dy * ux)
		if a > -8 and a < length and b < (width * 1.7 if big(m) else width):
			if stun > 0 and not big(m):
				m.stun = stun
			dmg_mon(m, mult, true)
	return Vector2(ux, uy)

func _bolt(x: float, y: float) -> void:
	# lightning from the sky: a jagged line
	var pts = []
	var px = x
	for j in 7:
		pts.append(Vector2(px, y - 120 + j * 20))
		px = x + randf_range(-9, 9) if j < 5 else x
	for j in 6:
		FX.append({k = 'l', a = pts[j], b = pts[j + 1], t = .3, c = '#c9b8ff'})

func skill(i) -> bool:
	if i == null or i < 0 or i >= Data.SKILLS.size():
		return false
	var k: Dictionary = Data.SKILLS[i]
	if dead_t > 0 or not G.sk_open(i) or H.cd[i] > 0:
		return false
	var s = G.stats()
	var l = G.skl(i)
	var B = G.boost(l)
	var job: String = S.job
	var col: String = Data.JCOL[job]
	var near = M.filter(func(m): return not m.dead)
	near.sort_custom(func(a, b): return dist(a, H) < dist(b, H))
	match i:
		0:
			if job == 'bow':
				var list = near.filter(func(m): return dist(m, H) < 105).slice(0, 5)
				if list.is_empty():
					return false
				for m in list:
					shoot(m)
					dmg_mon(m, 1.7 * B, true)
				H.swing = .22
			else:
				var r = {sword = 46.0, axe = 56.0, mage = 70.0}[job]
				var mult = {sword = 1.8, axe = 2.0, mage = 1.7}[job]
				if job == 'mage' and not near.any(func(m): return dist(m, H) < r):
					return false
				H.spin = .4 if job != 'mage' else 0.0
				ring(H.x, H.y, r, col)
				if job == 'mage':
					ring(H.x, H.y, r * .6, '#ffffff', .5)
					burst(H.x, H.y - 6, col, 30, 140)
				for m in near:
					if dist(m, H) < r + (14 if big(m) else 0):
						dmg_mon(m, mult * B, true)
				Sfx.play(250 if job != 'mage' else 700, .3, 'sawtooth' if job != 'mage' else 'sine', 800 if job != 'mage' else 200, .06)
		1:
			var reach_ = 145.0 if job == 'bow' else 120.0
			if near.is_empty() or dist(near[0], H) > reach_:
				return false
			var t: Dictionary = near[0]
			match job:
				'bow':
					var u = _line_hit(t, near, 150, 16, 2.6 * B, 1.0)
					FX.append({k = 'l', a = Vector2(H.x, H.y - 7), b = Vector2(H.x + u.x * 150, H.y + u.y * 150 - 7), t = .3, c = col})
					H.swing = .22
					Sfx.play(1200, .15, 'square', 300, .06)
				'mage':
					_bolt(t.x, t.y - 6)
					ring(t.x, t.y, 26, col, .4)
					burst(t.x, t.y - 8, '#e8dcff', 24, 120)
					for m in near:
						if dist(m, t) < 26:
							m.stun = 0.0 if big(m) else 1.0
							dmg_mon(m, (3.0 if is_same(m, t) else 1.5) * B, true)
					H.swing = .22
					shake = .25
					Sfx.play(1800, .25, 'sawtooth', 100, .08)
				_:
					var from = Vector2(H.x, H.y)
					var dv = Vector2(t.x - H.x, t.y - H.y)
					var n: float = max(dv.length(), 1)
					var to = nav.free_near(t.x - dv.x / n * 9, t.y - dv.y / n * 9)
					H.x = to.x; H.y = to.y; H.face = -1 if dv.x < 0 else 1
					FX.append({k = 'l', a = from + Vector2(0, -14 * Data.K), b = to + Vector2(0, -14 * Data.K), t = .35, c = '#fff27a' if job == 'sword' else '#ffb03b'})
					var area = 28.0 if job == 'sword' else 40.0
					if job == 'axe':
						ring(t.x, t.y, area, col, .45)
						burst(t.x, t.y, '#c9a27a', 20, 110)
					for m in near:
						if dist(m, t) < area:
							m.stun = 0.0 if big(m) else 1.0
							dmg_mon(m, (2.6 if job == 'sword' else 2.8) * B, true)
					shake = .25 if job == 'sword' else .4
					Sfx.play(900 if job == 'sword' else 160, .2, 'square', 150, .07)
		2:
			var r = 105.0
			var list = near.filter(func(m): return dist(m, H) < r)
			if list.is_empty():
				return false
			var style = {sword = 'sword', axe = 'rock', bow = 'arrow', mage = 'meteor'}[job]
			var mult = 4.0 if job == 'mage' else 3.8
			for j in list.size():
				var m: Dictionary = list[j]
				if style != 'rock':
					FX.append({k = 'sword', style = style, x = m.x, y = m.y, t = .5 + j * .03})
				else:
					burst(m.x, m.y, '#a07850', 8, 90)
				dmg_mon(m, (mult * 1.3 if big(m) else mult) * B, true)
			if style == 'rock':
				for j in 8:
					var a = j * TAU / 8
					FX.append({k = 'l', a = Vector2(H.x, H.y), b = Vector2(H.x + cos(a) * r, H.y + sin(a) * r * .72), t = .45, c = '#c9864a'})
			ring(H.x, H.y, r, col, .6)
			shake = .5
			Sfx.play(1200 if job != 'axe' else 90, .8, 'sawtooth', 80, .1)
		3:
			if near.is_empty() or dist(near[0], H) > (135.0 if job == 'bow' or job == 'mage' else 120.0):
				return false
			var u = _line_hit(near[0], near, 140, 20, {sword = 3.2, axe = 3.4, bow = 3.2, mage = 3.4}[job] * B)
			H.swing = .22
			FX.append({k = 'wave', job = job, x = H.x, y = H.y - 6, ux = u.x, uy = u.y, t = .4})
			shake = .3
			Sfx.play(180, .45, 'sawtooth', 700, .09)
		4:
			var r = 90.0 if job == 'mage' else 70.0
			var list = near.filter(func(m): return dist(m, H) < r)
			if list.is_empty():
				return false
			ring(H.x, H.y, r, '#bff4ff', .6)
			burst(H.x, H.y - 6, '#e8fcff', 50 if job != 'mage' else 80, 160 if job != 'mage' else 200)
			for m in list:
				if not big(m):
					m.stun = 2 + l * .15
					m.ice = m.stun
				if job == 'bow':
					shoot(m)
				dmg_mon(m, 1.6 * B, true)
			Sfx.play(1500, .5, 'sine', 300, .1)
		5:
			var close = near.filter(func(m): return dist(m, H) < 60).size()
			if H.hp > s.hp * .9 and not near.any(big) and close < 3:
				return false
			H.shield = 6.0
			var v = int(round(s.hp * (.18 + l * .02)))
			H.hp = min(s.hp, H.hp + v)
			text(H.x, H.y - 24, '+%d' % v, '#7dff9a', 16)
			ring(H.x, H.y, 30, {sword = '#8ff4ff', axe = '#d9d9d9', bow = '#b6ff6a', mage = '#c79bff'}[job], .6)
			Sfx.play(350, .6, 'sine', 900, .1)
		6:
			if near.is_empty() or dist(near[0], H) > (130.0 if job == 'bow' or job == 'mage' else 90.0):
				return false
			H.rage = 9.0
			H.rageAtk = .35 + l * .05
			ring(H.x, H.y, 55, {sword = '#ff5a3d', axe = '#ff3b1f', bow = '#ffe45c', mage = '#ff7ae0'}[job], .6)
			burst(H.x, H.y - 8, {sword = '#ff7a3d', axe = '#ff5a2a', bow = '#fff27a', mage = '#e9a0ff'}[job], 40, 150)
			shake = .4
			Sfx.play(120, .6, 'sawtooth', 420, .12)
		7:
			if near.is_empty() or dist(near[0], H) > (140.0 if job == 'bow' or job == 'mage' else 110.0):
				return false
			var n = {sword = 8, axe = 6, bow = 10, mage = 8}[job]
			var mult = {sword = 1.7, axe = 2.2, bow = 1.4, mage = 1.6}[job]
			H.chain = {n = n, t = 0.0, m = mult * B, last = null}
			Sfx.play(600, .3, 'square', 1200, .07)
		8, 9:
			# buff skills: only worth casting with monsters around
			if near.is_empty() or dist(near[0], H) > 130 or H.buff.get(i, 0.0) > 1:
				return false
			var bd: Dictionary = G.buff_def(i)
			H.buff[i] = G.buff_dur(i, l)
			if bd.has('hp'):
				H.hp += s.hp * G.buff_val(i, 'hp', l)
			ring(H.x, H.y, 60, bd.c, .7)
			ring(H.x, H.y, 30, '#ffffff', .5)
			burst(H.x, H.y - 10, bd.c, 40, 150)
			text(H.x, H.y - 60 * Data.K, bd.ic + ' ' + bd.n, bd.c, 15)
			shake = .3
			Sfx.play(300, .7, 'triangle', 1100, .1)
	H.cd[i] = k.cd * (1 - .02 * (l - 1)) * (1 - G.set_two('cd'))
	if G.set3('lib') and randf() < .3:
		var tg = M.filter(func(m): return not m.dead and dist(m, H) < 160)
		if not tg.is_empty():
			var m: Dictionary = tg.pick_random()
			_bolt(m.x, m.y - 6)
			dmg_mon(m, 2.5, true)
	return true

func skill_effects(dt: float) -> void:
	H.shield -= dt
	H.rage -= dt
	for b in H.buff:
		H.buff[b] -= dt
	var rg = G.buffed('regen')
	if rg > 0:
		var mx = G.stats().hp
		H.hp = min(mx, H.hp + mx * rg * dt)
	var au = G.buffed('aura')
	if au > 0:
		H.aura_t -= dt
		if H.aura_t <= 0:
			H.aura_t = 1.0
			ring(H.x, H.y, 65, Data.JCOL[S.job], .4)
			for m in M:
				if not m.dead and dist(m, H) < 65 + (14 if big(m) else 0):
					dmg_mon(m, au, true)
	var c = H.chain
	if c == null or dead_t > 0:
		return
	c.t -= dt
	if c.t > 0:
		return
	var job: String = S.job
	var list = M.filter(func(m): return not m.dead and dist(m, H) < (150 if job == 'bow' or job == 'mage' else 120))
	if list.is_empty():
		H.chain = null
		return
	var m: Dictionary = list[c.n % list.size()]
	H.face = -1 if m.x < H.x else 1
	H.swing = .12
	if job == 'bow':
		shoot(m)
		c.t = .09
	elif job == 'mage':
		# lightning hops from the hero (or the last target) to the next
		var from = Vector2(H.x, H.y - 7) if c.last == null else Vector2(c.last.x, c.last.y - 6)
		FX.append({k = 'l', a = from, b = Vector2(m.x, m.y - 6), t = .25, c = '#c9b8ff'})
		burst(m.x, m.y - 6, '#e8dcff', 6, 70)
		c.last = m
		c.t = .12
		Sfx.play(1400 + c.n * 60, .07, 'sawtooth', 300, .04)
	else:
		var from = Vector2(H.x, H.y)
		var to = nav.free_near(m.x + (10 if c.n % 2 else -10), m.y + 2)
		H.x = to.x; H.y = to.y
		H.erase('path')
		FX.append({k = 'l', a = from + Vector2(0, -7), b = to + Vector2(0, -7), t = .3, c = '#b98cff' if job == 'sword' else '#ffb03b'})
		if job == 'axe':
			ring(m.x, m.y, 22, '#ffb03b', .3)
		Sfx.play(500 + c.n * 80, .08, 'square', 200, .05)
		c.t = .11 if job == 'sword' else .15
	dmg_mon(m, c.m, true)
	c.n -= 1
	if c.n <= 0:
		H.chain = null

## auto casting follows the slot order
func auto_skills(t) -> void:
	if t == null:
		return
	var d = dist(t, H)
	for i in S.slots:
		if i == null or H.chain != null:
			continue
		if d < G.sk_range(i):
			skill(i)

func drink() -> void:
	if S.pot < 1 or H.potCd > 0 or dead_t > 0:
		return
	var s = G.stats()
	if H.hp >= s.hp:
		return
	S.pot -= 1
	H.potCd = 3.0
	H.hp = min(s.hp, H.hp + s.hp * .45)
	text(H.x, H.y - 40 * Data.K, 'ฟื้นพลัง', '#7dff9a', 14)
	burst(H.x, H.y - 16 * Data.K, '#7dff9a', 14)
	Sfx.play(500, .3, 'sine', 1000, .07)

func joy_on() -> bool:
	return joy != null and joy.mag > .15

func reach(m) -> float:
	var r = 30.0 if m.type == 'boss' else 26.0 if m.warden else 18.0
	var j: float = G.job().reach
	return max(r, j + r - 18) if j > 0 else r

func ranged() -> bool:
	return G.job().reach > 0

## arrow or magic bolt flying to the target (the damage itself is dealt at once)
func shoot(t: Dictionary) -> void:
	var jk: String = S.job
	var sc = 1.0 if t.type == 'boss' else 2.2 if t.warden else 1.45 if t.elite else 1.0
	var h: float = Data.MT[t.type].h * .5 * sc * Data.K
	FX.append({k = 'shot', job = jk, a = Vector2(H.x + H.face * 9 * Data.K, H.y - 15 * Data.K), b = Vector2(t.x, t.y - h), t = .13, max = .13})
	if jk == 'bow':
		Sfx.play(900, .07, 'triangle', 300, .04)
	else:
		Sfx.play(500, .14, 'sine', 1100, .04)

func update(dt: float) -> void:
	if not running:
		return
	T += dt
	shake = max(0, shake - dt)
	var s = G.stats()
	for f in FX:
		f.t -= dt
		if f.k == 't':
			f.y -= 24 * dt
		elif f.k == 'p':
			f.x += f.vx * dt; f.y += f.vy * dt; f.vy += 110 * dt
	FX = FX.filter(func(f): return f.t > 0)
	var cdt: float = dt * (1 + G.buffed('cdr'))
	for i in Data.SKILLS.size():
		H.cd[i] = max(0, H.cd[i] - cdt)
	var hv: float = 78 * (1 + G.buffed('mv') + s.mv / 100.0)
	H.potCd -= dt; H.wait -= dt; H.swing -= dt; H.spin -= dt; H.flash -= dt
	H.moving = false
	if dead_t > 0:
		dead_t -= dt
		if dead_t <= 0:
			H.hp = s.hp
			if zone >= 2:
				travel(1 if S.lv >= 4 else 0)
			else:
				var q = nav.free_near(Data.ZONES[zone].start[0], Data.ZONES[zone].start[1])
				H.x = q.x; H.y = q.y
				for m in M:
					m.aggro = false
	else:
		H.hp = min(s.hp, H.hp + s.hp * .008 * dt)
		if S.auto and H.hp < s.hp * .4:
			drink()
		var t = null
		var td = 1e9
		for m in M:
			if m.dead or m.skip > T:
				continue
			var dd = dist(m, H)
			if dd < td:
				td = dd; t = m
		if t != null and S.auto and not joy_on() and td > reach(t) + 6:
			if not is_same(H.chase, t) or td < H.best - 4:
				H.chase = t; H.best = td; H.since = T
			elif T - H.since > 4 and t.type != 'boss':
				t.skip = T + 8
				H.chase = null
		else:
			H.chase = null
		if joy_on():
			var v: float = hv * min(1, joy.mag)
			var nx: float = H.x + joy.x * v * dt; var ny: float = H.y + joy.y * v * dt
			if not nav.solid_at(nx, H.y) and nx > 8 and nx < Data.WW - 8: H.x = nx
			if not nav.solid_at(H.x, ny) and ny > 8 and ny < Data.WH - 8: H.y = ny
			if abs(joy.x) > .1:
				H.face = -1 if joy.x < 0 else 1
			H.moving = true
			for d in DR:
				if dist(d, H) < 24 and d.t > .4 and not d.dead:
					pick_up(d)
			if dun != null and dun.clear and Vector2(H.x, H.y).distance_to(dun.stairs) < 14:
				next_floor()
		elif S.auto:
			var dd = null
			var bd = 220.0
			for d in DR:
				if d.t > .5 and not d.dead and dist(d, H) < bd:
					bd = dist(d, H); dd = d
			if dun != null and dun.clear and dd == null:
				if nav.nav(H, dun.stairs.x, dun.stairs.y, hv, dt) or Vector2(H.x, H.y).distance_to(dun.stairs) < 14:
					next_floor()
				else:
					H.moving = true
			elif dd != null and (t == null or td > reach(t)):
				if nav.nav(H, dd.x, dd.y, hv, dt) or dist(dd, H) < 12:
					pick_up(dd)
				H.moving = true
			elif t != null and td > reach(t):
				nav.nav(H, t.x, t.y, hv, dt)
				H.moving = true
		else:
			for d in DR:
				if dist(d, H) < 24 and d.t > .4 and not d.dead:
					pick_up(d)
		if t != null and dist(t, H) <= reach(t) + 6 and not joy_on() and H.wait <= 0:
			H.wait = .8 / (1 + s.spd / 100.0)
			H.swing = .22
			H.face = -1 if t.x < H.x else 1
			if ranged():
				shoot(t)
			dmg_mon(t, 1)
			if G.set3('monkey') and randf() < .2 and not t.dead:
				text(t.x, t.y - 46 * Data.K, 'ตีซ้ำ!', Data.SETS.monkey.c, 12)
				dmg_mon(t, 1, true)
			var multi = int(G.buffed('multi'))
			if multi > 0:
				var others = M.filter(func(m): return not m.dead and not is_same(m, t) and dist(m, H) < reach(m) + 40)
				others.sort_custom(func(a, b): return dist(a, H) < dist(b, H))
				for m in others.slice(0, multi):
					if ranged():
						shoot(m)
					dmg_mon(m, 1, true)
		if S.auto:
			auto_skills(t)
		skill_effects(dt)
	for d in DR:
		d.t += dt
		if d.dead or dead_t > 0:
			continue
		if not d.magnet and d.t > .6 and (dist(d, H) < 34 or (S.auto and d.t > 6 and dist(d, H) < 260)):
			d.magnet = true
		if d.magnet:
			var n: float = max(dist(d, H), 1)
			var v: float = min(n, 230 * dt)
			d.x += (H.x - d.x) / n * v
			d.y += (H.y - d.y) / n * v
			if dist(d, H) < 8:
				pick_up(d)
	DR = DR.filter(func(d): return not d.dead and d.t < 90)
	for m in M.duplicate():
		if m.dead:
			continue
		var d: Dictionary = Data.MT[m.type]
		var h = dist(m, H)
		m.ph += dt * 9; m.flash -= dt; m.ice -= dt; m.wait -= dt; m.moving = false
		if m.stun > 0:
			m.stun -= dt
			continue
		if big(m):
			m.call -= dt
			if m.call <= 0 and not m.warden:
				m.call = 16.0
				for i in 2:
					var minion = spawn('monkey', 6, nav.free_near(m.x + randf_range(-70, 70), m.y + randf_range(-40, 40)))
					minion.aggro = true
				toast('พญาวานรเรียกสมุน!', '#ff8ad8')
			m.slam -= dt
			if m.cast != null:
				m.cast.t -= dt
				if m.cast.t <= 0:
					ring(m.cast.x, m.cast.y, 52, '#ff3b6b', .5)
					burst(m.cast.x, m.cast.y, '#ff5a8a', 40, 170)
					shake = .6
					Sfx.play(90, .5, 'sawtooth', 40, .12)
					if dist(H, m.cast) < 52:
						hurt_hero(m.atk * 2.2)
					m.cast = null
				continue
			if m.slam <= 0 and h < 105:
				m.slam = 6.0
				m.cast = {x = H.x, y = H.y, t = 1.2}
				continue
		if h < (400 if m.type == 'boss' else 62 if m.elite else 44) and dead_t <= 0:
			m.aggro = true
		if dead_t > 0 or (h > 200 and m.type != 'boss'):
			m.aggro = false
		var flyer: bool = d.fly and dun == null
		if m.aggro:
			if h > d.rg * .55:
				if flyer: Nav.walk(m, H.x, H.y, d.v * .72, dt)
				else: nav.nav(m, H.x, H.y, d.v * .72, dt)
				m.moving = true
			elif m.wait <= 0:
				m.wait = d.cd
				m.face = -1 if H.x < m.x else 1
				m.lunge = .2
				if d.rg > 60:
					PR.append({x = m.x, y = m.y - 18 * Data.K, d = m.atk, dead = false})
				else:
					hurt_hero(m.atk)
		else:
			if not m.has('wx') or randf() < dt * .35:
				m.wx = m.hx + randf_range(-28, 28)
				m.wy = m.hy + randf_range(-18, 18)
			if not nav.solid_at(m.wx, m.wy):
				if flyer: Nav.walk(m, m.wx, m.wy, d.v * .3, dt)
				else: nav.nav(m, m.wx, m.wy, d.v * .3, dt)
				m.moving = true
		m.lunge -= dt
	for p in PR:
		var dx: float = H.x - p.x; var dy: float = H.y - 16 * Data.K - p.y
		var n = sqrt(dx * dx + dy * dy)
		if n < 5:
			p.dead = true
			hurt_hero(p.d)
		else:
			p.x += dx / n * 130 * dt
			p.y += dy / n * 130 * dt
	PR = PR.filter(func(p): return not p.dead)
	M = M.filter(func(m): return not m.dead)
	if dun != null and not dun.clear and M.is_empty() and dead_t <= 0:
		floor_clear()
	pet_step(dt)
	if zone < 2 and randf() < dt * 1.1:
		populate()
	if zone == 2 and boss == null:
		boss_t -= dt
		if boss_t <= 0 and dead_t <= 0:
			boss = spawn('boss', 10, Vector2(620, 345))
			toast('👑 พญาวานรแก้วกลับมา!', '#ff8ad8')
			boss_t = 45
	G.quest()

func pet_step(dt: float) -> void:
	if S.pet == null:
		return
	if H.pet == null:
		H.pet = {x = H.x, y = H.y, face = 1, cd = 0.0}
	var p: Dictionary = H.pet
	p.cd -= dt
	if dist(p, H) > 90:
		p.x = H.x; p.y = H.y
	var t = null
	var bd = 1e9
	for m in M:
		if not m.dead and dist(m, H) < 60 and dist(m, p) < bd:
			bd = dist(m, p); t = m
	var goal = t if t != null else {x = H.x - 14 * H.face, y = H.y + 7}
	if dist(p, goal) > (12 if t != null else 3):
		nav.nav(p, goal.x, goal.y, 95, dt)
	if t != null and dist(p, t) < 22 and p.cd <= 0 and dead_t <= 0:
		p.cd = 1.2
		dmg_mon(t, .2 + G.pet_lv(S.pet) * .07, true)

func reset_all() -> void:
	G.S = G.fresh(G.S.job)
	H.pet = null; H.chain = null; H.rage = 0.0; H.shield = 0.0; H.buff = {}
	H.hp = G.stats().hp
	G.changed.emit()
	travel(0)
