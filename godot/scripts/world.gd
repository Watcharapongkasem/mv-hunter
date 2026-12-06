extends Node
## Autoload "W": the party, monsters, drops, skills, zones and buildings.
## All four heroes play at once (or one at a time, see SOLO). H is the hero being worked on (and G.C its data):
## the selected hero, except while the simulation steps through the party (see use).
## Ported from js/06-world.js, 07-buildings.js, 09-combat.js

signal spawned(m: Dictionary)
signal map_changed # outdoors <-> a building floor
signal toasted(text: String, color: Color)

var nav: Nav
var S: Dictionary:
	get: return G.S
var H: Dictionary = {}
var party: Array = [] # one entry per class, in Data.JOB_ORDER
var lead = 0 # the selected hero: you steer it and the others follow
var pet = null # the pet's position; it follows the front hero
var M: Array = []
var DR: Array = []
var PR: Array = []
var FX: Array = []
var zone = 0
var T = 0.0
var shake = 0.0
var joy = null # {x, y, mag}
var boss = null
var dead_t = 0.0 # > 0 while the whole party is knocked out
var boss_t = 0.0
var dun = null # {i, f, clear, start, stairs}
var walls: Array = []
var props: Array = []
var running = false

## microseconds spent per part, summed until read (see main.gd --perf)
var perf = {}
func perf_add(k: String, us: int) -> void:
	perf[k] = perf.get(k, 0) + us

## only the selected hero is out on the field; the others rest and take its place when it falls.
## false = all four fight together again
const SOLO := true
var swap_due = false # the hero out on the field just fell
## four heroes share the fighting, so monsters get more health
const PARTY_HP := 2.0
const PARTY_BOSS_HP := 3.0
const REVIVE := 8.0 # seconds before a knocked out hero gets up again
const LEASH := 120.0 # followers only chase monsters this close to the front hero
const FORMATION := [Vector2.ZERO, Vector2(-28, -14), Vector2(-28, 16), Vector2(-54, 2)]

func _ready() -> void:
	nav = Nav.new()
	build_party()

func build_party() -> void:
	party = Data.JOB_ORDER.map(func(k): return new_hero(G.S.heroes[k]))
	lead = max(0, Data.JOB_ORDER.find(G.S.lead))
	pet = null
	for h in party:
		use(h)
		h.hp = G.stats().hp
		h.mp = G.stats().mp
	use(party[lead])

func use(h: Dictionary) -> void:
	H = h
	G.C = h.c

## the heroes out on the field
func fielded() -> Array:
	return [party[lead]] if SOLO else party

## pick the hero you steer and manage
func select(i: int) -> void:
	if SOLO and i != lead: # it steps out where the other one stood
		var old: Dictionary = party[lead]
		var new: Dictionary = party[i]
		new.x = old.x; new.y = old.y; new.face = old.face
		new.chase = null; new.chain = null
		new.erase('path')
		old.chain = null
	lead = i
	G.S.lead = Data.JOB_ORDER[i]
	use(party[i])
	G.changed.emit()

## the hero in front: the selected one, or the next one standing if it is down
func front() -> Dictionary:
	if SOLO or party[lead].down <= 0:
		return party[lead]
	for h in party:
		if h.down <= 0:
			return h
	return party[lead]

func alive(h: Dictionary) -> bool:
	return h.down <= 0 and dead_t <= 0

func nearest_hero(o):
	var best = null
	var bd = 1e9
	for h in fielded():
		if alive(h) and dist(h, o) < bd:
			bd = dist(h, o); best = h
	return best

## put the whole party around a point
func gather(q: Vector2) -> void:
	var f = front()
	var k = 1
	for h in party:
		var off: Vector2 = Vector2.ZERO
		if not is_same(h, f):
			off = FORMATION[k]
			k += 1
		var at = nav.free_near(q.x + off.x, q.y + off.y)
		h.x = at.x; h.y = at.y; h.chase = null; h.chain = null
		h.erase('path')
	pet = null

func new_hero(c: Dictionary) -> Dictionary:
	var cd = []
	cd.resize(Data.SKILLS.size())
	cd.fill(0.0)
	return {c = c, down = 0.0, x = 373.0, y = 225.0, face = 1, cd = cd, shield = 0.0, rage = 0.0, rageAtk = 0.0,
		chain = null, potCd = 0.0, wait = 0.0, swing = 0.0, spin = 0.0, flash = 0.0, hp = 1.0, mp = 1.0, mpotCd = 0.0, moving = false,
		chase = null, best = 0.0, since = 0.0,
		roll = 0.0, roll_cd = 0.0, roll_dir = Vector2.RIGHT, # dodge roll: time left, cooldown, heading
		buff = {}, aura_t = 0.0, lab_t = 0.0, cls_t = 0.0, # buff: skill index -> seconds left; *_t: set effect timers
		using = -1, basic = false, leeched = 0.0} # which skill / a basic attack is dealing damage now

func begin(is_new: bool) -> void:
	G.S = G.fresh() if is_new else G.load_party()
	build_party()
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

## one of the swordsman's effects (see SkillFx); it starts after delay seconds
func sk(id: String, x: float, y: float, t: float, more := {}, delay := 0.0) -> void:
	var f = {k = 'sk', id = id, x = x, y = y, t = t + delay, max = t}
	f.merge(more)
	FX.append(f)

func ring(x: float, y: float, r: float, c, t := .4) -> void:
	FX.append({k = 'r', x = x, y = y, r = r, c = c, t = t, max = t})

# ---------- helpers ----------
func dist(a, b) -> float:
	return Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y))

func spot(z: int, far := 0.0) -> Vector2:
	var r: Array = dun.rect if dun != null and dun.has('rect') else Data.ZONES[z].rect
	var q = Vector2.ZERO
	for i in 60:
		q = Vector2(randf_range(r[0], r[2]), randf_range(r[1], r[3]))
		if not nav.solid_at(q.x, q.y) and nav.seen[nav.cell_of(q.x, q.y)] and (far == 0 or q.distance_to(Vector2(H.x, H.y)) > far):
			return q
	return nav.free_near(q.x, q.y)

func spawn(type: String, lv: int, at = null, elite := false) -> Dictionary:
	var d: Dictionary = Data.MT[type]
	var q: Vector2 = at if at != null else spot(zone, 80)
	var k: float = 1.0 if type == 'boss' else (1 + .3 * (lv - 1)) * (4 if elite else 1)
	var m = {type = type, lv = lv, elite = elite, v = randi() % 3, x = q.x, y = q.y, hx = q.x, hy = q.y,
		hp = round(d.hp * k), atk = d.atk * (1.0 if type == 'boss' else 2.2 * (1 + .2 * (lv - 1)) * (1.5 if elite else 1.0)),
		wait = randf_range(.3, 1), flash = 0.0, stun = 0.0, ice = 0.0, ph = randf_range(0, 9), face = 1, aggro = false,
		slam = 0.0, cast = null, call = 12.0, lunge = 0.0, moving = false, dead = false, warden = '', skip = 0.0,
		g = 0 if type == 'boss' else Data.mgrade(lv)}
	if not SOLO:
		m.hp = round(m.hp * (PARTY_BOSS_HP if type == 'boss' else PARTY_HP))
	m.max = m.hp
	Art.queue_monster(type, m.v, m.g)
	M.append(m)
	spawned.emit(m)
	return m

## zones with a walking boss (Data.ZBOSS): seconds until the next one comes, per zone
var zb_t := {}

func is_zb(m) -> bool:
	return m.get('zb', false)

## a boss that attacks like the nest boss: warnings, charge, shockwave when enraged
func heavy(m) -> bool:
	return m.type == 'boss' or is_zb(m)

func _zone_boss_step(dt: float) -> void:
	if dun != null or not Data.ZBOSS.has(zone) or dead_t > 0:
		return
	if M.any(func(m): return not m.dead and is_zb(m)):
		return
	zb_t[zone] = float(zb_t.get(zone, 25.0)) - dt
	if zb_t[zone] > 0:
		return
	var b: Dictionary = Data.ZBOSS[zone]
	var m = spawn(b.type, b.lv, spot(zone, 160))
	m.warden = b.n
	m.zb = true
	m.g = b.get('g', m.g) # a painted boss has its own look: no horns and flames on top
	m.hp = float(b.hp) * (1.0 if SOLO else PARTY_BOSS_HP); m.max = m.hp
	m.atk = b.atk
	m.slam = 3.0
	m.aggro = false
	toast('👑 %s ปรากฏตัว!' % b.n, '#ff8ad8')
	Sfx.cue('boss_spawn', 80, 1.2, 'sawtooth', 45, .12)
	shake = .5
	zb_t[zone] = 90.0

func clear_monsters() -> void:
	for m in M:
		m.dead = true
	M.clear()

func populate() -> void:
	var z: Dictionary = Data.ZONES[zone]
	var alive = M.filter(func(m): return not m.dead and m.type != 'boss').size()
	while alive < z.count:
		var lo: int = max(z.min, min(z.max - 1, G.plv() - 1))
		var lv = int(round(randf_range(lo, min(z.max, lo + 2))))
		var m = spawn(z.types.pick_random(), lv, null, randf() < z.get('elite', .06))
		if z.has('mul'):
			m.hp = round(m.hp * z.mul[0]); m.max = m.hp
			m.atk *= z.mul[1]
		alive += 1

func outdoors() -> void:
	if dun == null and not walls.is_empty():
		return
	dun = null
	walls = []
	nav.outdoors()
	map_changed.emit()

## the painted scene of the zone the party is in (empty outside one)
func scene() -> Dictionary:
	if dun != null:
		return Data.INTERIOR.get(Data.DUN[dun.i].theme, {})
	return Data.SCENES.get(zone, {})

func in_market() -> bool:
	return dun == null and zone == Data.MARKET

## go shopping, remembering where the party was hunting (10 + i = building i)
func to_market() -> void:
	if in_market():
		return
	S.back = 10 + dun.i if dun != null else zone
	travel(Data.MARKET)

func leave_market() -> void:
	if S.back >= 10:
		enter(S.back - 10)
	else:
		travel(S.back)

## Which background track fits where the player is (see audio/README.md)
func music_track() -> String:
	if dun != null:
		return 'dungeon_boss' if dun.get('last', false) else 'dungeon'
	if zone == Data.MARKET:
		return 'market'
	return 'zone%d' % (1 if zone >= Data.ABYSS else zone)

func travel(z: int) -> void:
	if G.plv() < Data.ZONES[z].need:
		toast('ต้อง Lv %d' % Data.ZONES[z].need)
		return
	var was_in = dun != null
	var was_scene = nav.scene_on
	dun = null
	zone = z
	if Data.SCENES.has(z):
		nav.use_scene(Data.SCENES[z], Vector2(Data.ZONES[z].start[0], Data.ZONES[z].start[1]))
		map_changed.emit()
	elif was_in or was_scene:
		nav.outdoors()
		map_changed.emit()
	S.zone = z
	clear_monsters(); DR.clear(); PR.clear(); boss = null
	gather(Vector2(Data.ZONES[z].start[0], Data.ZONES[z].start[1]))
	if z == 2:
		boss = spawn('boss', 10, Vector2(335, 235))
		toast('👑 พญาวานรแก้ว! หลบวงสีแดง', '#ff8ad8')
		Sfx.cue('boss_spawn', 80, 1.2, 'sawtooth', 45, .12)
		shake = .6
	else:
		populate()
		toast(Data.ZONES[z].n)
	G.save()

# ---------- inside the school buildings ----------
func build_floor() -> void:
	var d: Dictionary = Data.DUN[dun.i]
	var sc: Dictionary = scene()
	if not sc.is_empty(): # a painted room
		var k: float = sc.scale
		walls = []
		props = []
		dun.start = sc.start * k
		dun.stairs = sc.stairs * k
		dun.boss = sc.boss * k
		var lo = Vector2(1e9, 1e9); var hi = Vector2(-1e9, -1e9)
		for shape in sc.floor:
			for q in shape:
				lo = Vector2(min(lo.x, q[0]), min(lo.y, q[1])); hi = Vector2(max(hi.x, q[0]), max(hi.y, q[1]))
		dun.rect = [lo.x * k, lo.y * k, hi.x * k, hi.y * k]
		nav.use_scene(sc, dun.start)
		map_changed.emit()
		return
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
	nav.scene_on = false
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
	var d: Dictionary = Data.DUN[dun.i]
	var lv: int = d.lv + (dun.f - 1 if d.floors == 999 else int(floor((dun.f - 1) * .6)))
	clear_monsters(); DR.clear(); PR.clear(); boss = null; FX.clear()
	gather(dun.start)
	var last: bool = dun.f % 5 == 0 if d.floors == 999 else dun.f == d.floors
	dun.last = last
	var n: int = 32 if last else min(64, 45 + dun.f * 3)
	for i in n:
		spawn(d.types.pick_random(), lv, spot(3, 130), randf() < .06)
	if last:
		var at: Vector2 = dun.boss if dun.has('boss') else Vector2(Data.IN_RECT.position.x + 448, Data.IN_RECT.position.y + 72)
		var m = spawn(d.boss, lv + 1, nav.free_near(at.x, at.y))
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
	S.gold += 25 * d.lv if first else 8 * d.lv
	S.stone += 2 + dun.i / 2 if first else 0
	if first:
		for i in 3:
			G.add_book(G.random_book(), 1)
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
	var wp = Data.tier(G.C.eq.w.plus)
	if wp >= 2:
		burst(m.x, m.y - 14 * Data.K, Data.AURA[wp], wp * 3, 50 + wp * 20)
	var s = G.stats()
	var cr = randf() * 100 < s.crit
	var path: String = G.rune(H.using) if H.using >= 0 else ''
	if H.using >= 0:
		mult *= 1 + G.pv('arcane') / 100.0
	elif H.basic:
		mult *= 1 + G.pv('combo') / 100.0
	if m.elite or big(m):
		mult *= 1 + (G.pv('hunter') + G.gear_bf('boss')) / 100.0
	if path == 'stun' and not big(m):
		m.stun = max(m.stun, 1.2)
	elif path == 'leech' and H.leeched < .15:
		H.leeched += .015
		H.hp = min(s.hp, H.hp + s.hp * .015)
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
		Sfx.cue('crit' if cr else 'hit', 420 if cr else 300, .06, 'square', 180 if cr else 140, .025)
	if m.hp <= 0:
		kill(m)

func kill(m: Dictionary) -> void:
	m.dead = true
	var is_b: bool = m.type == 'boss'
	burst(m.x, m.y - 12 * Data.K, '#7ff5ff', 100 if is_b else 16, 220 if is_b else 100)
	S.kills += 1
	var owl: float = 1 + G.pet_lv('owl') * .1 if S.pet == 'owl' else 1.0
	var base_xp: float = 900.0 if is_b else (12 + m.lv * 7) * (4 if m.elite else 1) * (1.15 if dun != null else 1.0) * (12 if m.warden else 1)
	var gold = int(round((500.0 if is_b else (1 + m.lv * .7) * randf_range(.8, 1.3) * (4 if m.elite else 1) * (10 if m.warden else 1)) * owl))
	S.gold += gold
	# the whole party learns from every kill
	var me = H
	var mk = G.gear_bf('mkill')
	if mk:
		H.mp = min(G.stats().mp, H.mp + mk)
	var shown = 0
	for h in party:
		use(h)
		var xp = int(round(base_xp * (.3 if not is_b and h.c.lv - m.lv > 3 else 1.0) * owl))
		gain(xp)
		if is_same(h, me):
			shown = xp
	use(me)
	text(m.x, m.y - 40 * Data.K, '+%d EXP' % shown, '#c9a2ff')
	if is_b:
		S.boss += 1
		S.tk += 10 if S.boss == 1 else 3
		boss = null; shake = 1
		give_books(m, 8)
		drop(m, G.make_item(10, 3 if randf() < .25 else 2, 'monkey'))
		drop(m, G.make_item(10, 3 if randf() < .25 else 2))
		S.stone += 3; S.wins += 1
		toast('🏆 ชนะพญาวานรแก้ว!', '#ffd83d')
		boss_t = 45
		Sfx.play(500, 1.2, 'triangle', 1500, .12)
	elif is_zb(m):
		var ab: bool = zone == Data.ABYSS
		S.zboss += 1
		S.tk += 2; S.stone += 3 + (3 if ab else 0)
		shake = 1
		give_books(m, 4 + (4 if ab else 0))
		for i in 2:
			var set_k: String = Data.DUN[randi() % Data.DUN.size()].theme if ab and i == 0 else ''
			drop(m, G.make_item(m.lv, 3 if randf() < (.3 if ab else .2) else 2, set_k))
		toast('🏆 ปราบ %s แล้ว! ตัวต่อไปมาใน 90 วิ' % m.warden, '#ffd83d')
		Sfx.play(500, 1, 'triangle', 1500, .12)
	elif m.warden:
		shake = .8
		give_books(m, 5)
		drop(m, G.make_item(m.lv, 3 if randf() < .2 else 2))
		drop(m, G.make_item(m.lv, 3 if randf() < .2 else 2, Data.DUN[dun.i].theme)) # every warden gives a piece of its building's set
		S.stone += 2
		Sfx.play(500, 1, 'triangle', 1500, .12)
	else:
		if randf() < (.3 if m.elite else min(.1, .016 + .004 * m.lv)):
			give_books(m, 1)
		if randf() < (.1 if m.elite else .01):
			S.mpot += 1
			text(m.x, m.y - 70 * Data.K, '💧+1', '#8fd0ff')
		var abyss: bool = dun == null and zone == Data.ABYSS
		if randf() < (.25 if m.elite else .06 if abyss else .025):
			var r = null
			if m.elite:
				r = 3 if randf() < .06 else 2 if randf() < .4 else 1
			elif abyss:
				r = 3 if randf() < .03 else 2 if randf() < .2 else 1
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
		if randf() < (1.0 if m.elite else .05):
			var n = 1
			S.stone += n
			text(m.x, m.y - 54 * Data.K, '💠+%d' % n, '#7ff5ff')
		if randf() < .08:
			S.pot += 1
			text(m.x, m.y - 66 * Data.K, '🧪+1', '#ff9ab0')

## books go straight into the party's pocket
func give_books(m: Dictionary, n: int) -> void:
	for i in n:
		var key: String = G.random_book()
		G.add_book(key, 1)
		if i < 3: # more floating names than that would only pile up
			text(m.x, m.y - (58 + i * 12) * Data.K, '📖 ' + G.book_name(key), '#ffd8ff', 13)
	Sfx.play(800, .3, 'sine', 1600, .07)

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
	# an empty slot is filled at once, the selected hero first
	var bare = null
	for h in [party[lead]] + party:
		if h.c.eq[it.s] == null:
			bare = h
			break
	if bare != null:
		bare.c.eq[it.s] = it
		toast('%s สวมใส่ %s' % [Data.JOBS[bare.c.job].ic, G.iname(it)], Data.RAR[it.r].c)
	elif it.r < S.salv and not G.is_needed(it):
		text(H.x, H.y - 46 * Data.K, 'ขาย +' + G.salv_text(G.take_salvage(it)), '#7ff5ff')
	elif S.bag.size() >= Data.BAG:
		G.take_salvage(it)
		text(H.x, H.y - 46 * Data.K, 'กระเป๋าเต็ม ขายแล้ว', '#ffb4b4')
	else:
		S.bag.append(it)
		text(H.x, H.y - 46 * Data.K, G.iname(it), Data.RAR[it.r].c)
	Sfx.play(900, .08, 'sine', 1300, .04)

func gain(x: int) -> void:
	var C: Dictionary = G.C
	C.xp += x
	while C.xp >= G.need(C.lv):
		C.xp -= G.need(C.lv)
		var party_was = G.plv()
		C.lv += 1
		C.pts += 3
		if H.down <= 0:
			H.hp = G.stats().hp
			H.mp = G.stats().mp
		ring(H.x, H.y, 110, '#ffe45c', .8)
		burst(H.x, H.y - 20 * Data.K, '#ffe45c', 60, 180)
		text(H.x, H.y - 52 * Data.K, 'LEVEL UP!', '#ffe45c', 22)
		Sfx.play(400, .7, 'triangle', 1300, .12)
		if G.can_advance() and C.lv == Data.TIER_LV[G.tier() + 1]:
			toast('🎖️ เลื่อนขั้นเป็น %s ได้แล้ว! แตะเมนูตัวละคร' % G.title(null, G.tier() + 1), Data.TIER_COL[G.tier() + 1])
		for si in Data.SKILLS.size():
			var sk: Dictionary = G.sk(si)
			if sk.lv != C.lv or sk.has('tier'): # buff skills come with the class advancement
				continue
			var free: int = C.slots.find(null)
			if not C.slots.has(si) and free >= 0:
				C.slots[free] = si
			toast(G.title() + ' ปลดสกิล ' + sk.ic + ' ' + sk.n + ('' if C.slots.has(si) else ' · ใส่ได้ที่เมนูสกิล'), '#ffe45c')
		for z in Data.ZONES:
			if z.need == C.lv and party_was < C.lv:
				toast('🔓 เปิด' + z.n + ' แล้ว ดูที่แผนที่', '#ffe45c')
		G.save()
		# deferred: the menus must redraw for the selected hero, not the one levelling now
		G.changed.emit.call_deferred()

## a monster (or its shot) hits hero h
func hurt_hero(d: float, h: Dictionary) -> void:
	if not alive(h):
		return
	if h.roll > .04: # rolling: the blow passes through
		if h.get('dodged_t', -1.0) < T - .3:
			h.dodged_t = T
			text(h.x, h.y - 40 * Data.K, 'หลบ!', '#8ff4ff', 13)
			ring(h.x, h.y, 22, '#8ff4ff', .35)
		return
	var me = H
	use(h)
	_hurt(d)
	use(me)

func _hurt(d: float) -> void:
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
		H.down = REVIVE
		H.chain = null; H.chase = null; H.buff = {}; H.rage = 0.0; H.shield = 0.0; H.moving = false
		Sfx.play(200, .8, 'sawtooth', 50, .1)
		if party.all(func(h): return h.down > 0):
			dead_t = 4
			var lost = int(round(S.gold * .05))
			S.gold -= lost
			toast('ปาร์ตี้ล้มหมด! เสีย 🪙%d กำลังฟื้น' % lost, '#ff9a9a')
		else:
			toast('%s ล้ม! ฟื้นใน %d วิ' % [G.title(), REVIVE], '#ff9a9a')
			swap_due = SOLO and is_same(H, party[lead])

const ROLL_DIST := 78.0
const ROLL_CD := 1.1

## roll out of the way: you cannot be hit for the first part of it. Steer with the stick to pick the
## way; with none it rolls away from the nearest monster (or the way the hero faces).
func dodge(dir := Vector2.ZERO) -> bool:
	if dead_t > 0 or H.down > 0 or H.roll > 0 or H.roll_cd > 0:
		return false
	if dir == Vector2.ZERO:
		if joy_on():
			dir = Vector2(joy.x, joy.y).normalized()
		else:
			var near = null
			var bd = 150.0
			for m in M:
				if not m.dead and dist(m, H) < bd:
					bd = dist(m, H); near = m
			dir = Vector2(H.x - near.x, H.y - near.y).normalized() if near != null else Vector2(H.face, 0)
	H.roll = Art.ROLL_T
	H.roll_cd = ROLL_CD
	H.roll_dir = dir
	H.swing = 0.0; H.spin = 0.0; H.chase = null
	if absf(dir.x) > .1:
		H.face = -1 if dir.x < 0 else 1
	burst(H.x, H.y, '#cfe9ff', 8, 60)
	Sfx.play(420, .16, 'sine', 160, .05)
	return true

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
	if dead_t > 0 or H.down > 0 or not G.sk_open(i) or H.cd[i] > 0:
		return false
	var me = H
	var cost = G.sk_mp(i)
	if me.mp < cost:
		text(me.x, me.y - 40 * Data.K, 'มานาไม่พอ', '#8fd0ff', 12)
		return false
	me.using = i
	me.leeched = 0.0
	var ok = _cast(i)
	me.using = -1
	if ok:
		me.mp -= cost
	return ok

func _cast(i: int) -> bool:
	var s = G.stats()
	var l = G.skl(i)
	var path: String = G.rune(i)
	var B = G.boost(l) * (Data.RUNES[path].dmg if path != '' else 1.0)
	var lasts = 1.5 if path == 'long' else 1.0
	var job: String = G.C.job
	var painted: bool = SkillFx.JOBS.has(job)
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
				H.swing = Art.SWING_T
			else:
				var r = {sword = 46.0, axe = 56.0, mage = 70.0}[job]
				var mult = {sword = 1.8, axe = 2.0, mage = 1.7}[job]
				if job == 'mage' and not near.any(func(m): return dist(m, H) < r):
					return false
				H.spin = .4 if job != 'mage' else 0.0
				if painted:
					sk('spin', H.x, H.y, .45, {r = r + 6, pic = 'spin' if job == 'sword' else 'axe_spin', c = '#4aa8ff' if job == 'sword' else '#ff8a2a'})
					shake = .2
				else:
					ring(H.x, H.y, r, col)
				if job == 'mage':
					ring(H.x, H.y, r * .6, '#ffffff', .5)
					burst(H.x, H.y - 6, col, 30, 140)
				for m in near:
					if dist(m, H) < r + (14 if big(m) else 0):
						dmg_mon(m, mult * B, true)
				Sfx.cue('skill0_' + job, 250 if job != 'mage' else 700, .3, 'sawtooth' if job != 'mage' else 'sine', 800 if job != 'mage' else 200, .06)
		1:
			var reach_ = 145.0 if job == 'bow' else 120.0
			if near.is_empty() or dist(near[0], H) > reach_:
				return false
			var t: Dictionary = near[0]
			match job:
				'bow':
					var u = _line_hit(t, near, 150, 16, 2.6 * B, 1.0)
					FX.append({k = 'l', a = Vector2(H.x, H.y - 7), b = Vector2(H.x + u.x * 150, H.y + u.y * 150 - 7), t = .3, c = col})
					H.swing = Art.SWING_T
					Sfx.cue('skill1_bow', 1200, .15, 'square', 300, .06)
				'mage':
					_bolt(t.x, t.y - 6)
					ring(t.x, t.y, 26, col, .4)
					burst(t.x, t.y - 8, '#e8dcff', 24, 120)
					for m in near:
						if dist(m, t) < 26:
							m.stun = 0.0 if big(m) else 1.0
							dmg_mon(m, (3.0 if is_same(m, t) else 1.5) * B, true)
					H.swing = Art.SWING_T
					shake = .25
					Sfx.cue('skill1_mage', 1800, .25, 'sawtooth', 100, .08)
				_:
					var from = Vector2(H.x, H.y)
					var dv = Vector2(t.x - H.x, t.y - H.y)
					var n: float = max(dv.length(), 1)
					var to = nav.free_near(t.x - dv.x / n * 9, t.y - dv.y / n * 9)
					H.x = to.x; H.y = to.y; H.face = -1 if dv.x < 0 else 1
					if job == 'sword':
						sk('dash', t.x, t.y, .45, {ax = from.x, ay = from.y, r = 34.0})
					else:
						FX.append({k = 'l', a = from + Vector2(0, -14 * Data.K), b = to + Vector2(0, -14 * Data.K), t = .35, c = '#ffb03b'})
						if job == 'axe':
							sk('slam', t.x, t.y, .6, {r = 40.0})
					var area = 28.0 if job == 'sword' else 40.0
					for m in near:
						if dist(m, t) < area:
							m.stun = 0.0 if big(m) else 1.0
							dmg_mon(m, (2.6 if job == 'sword' else 2.8) * B, true)
					shake = .25 if job == 'sword' else .4
					Sfx.cue('skill1_' + job, 900 if job == 'sword' else 160, .2, 'square', 150, .07)
		2:
			var r = 105.0
			var list = near.filter(func(m): return dist(m, H) < r)
			if list.is_empty():
				return false
			var style = {sword = 'sword', axe = 'rock', bow = 'arrow', mage = 'meteor'}[job]
			var fall = Art.falling_sword(G.C.eq.w) if style == 'sword' else {}
			var mult = 4.0 if job == 'mage' else 3.8
			for j in list.size():
				var m: Dictionary = list[j]
				if style == 'sword':
					var wait: float = minf(.35, j * .05)
					sk('rainfall', m.x, m.y, 1.3, fall.merged({size = 1.5 if big(m) else 1.2}), wait)
					sk('impact', m.x, m.y, 1.0, {r = 20.0}, wait + .3)
				elif style != 'rock':
					FX.append({k = 'sword', style = style, x = m.x, y = m.y, t = .5 + j * .03})
				else:
					var wait: float = minf(.35, j * .05)
					sk('rockfall', m.x, m.y, 1.0, {size = 1.5 if big(m) else 1.1}, wait)
				dmg_mon(m, (mult * 1.3 if big(m) else mult) * B, true)
			if job == 'sword':
				sk('circle', H.x, H.y, 1.8, {r = r})
				sk('flash', H.x, H.y, .5, {r = 70.0, c = '#a98bff'})
				for j in 5: # a few more swords around the circle
					var a = j * 2.399
					var d = r * (.3 + .7 * fmod(j * .31, 1.0))
					sk('rainfall', H.x + cos(a) * d, H.y + sin(a) * d * .72, 1.2, fall.merged({size = 1.0}), .08 + j * .07)
			elif job == 'axe':
				sk('slam', H.x, H.y, .8, {r = r * .6})
			else:
				ring(H.x, H.y, r, col, .6)
			shake = .5
			Sfx.cue('skill2_' + job, 1200 if job != 'axe' else 90, .8, 'sawtooth', 80, .1)
		3:
			if near.is_empty() or dist(near[0], H) > (135.0 if job == 'bow' or job == 'mage' else 120.0):
				return false
			var u = _line_hit(near[0], near, 140, 20, {sword = 3.2, axe = 3.4, bow = 3.2, mage = 3.4}[job] * B)
			H.swing = Art.SWING_T
			FX.append({k = 'wave', job = job, x = H.x, y = H.y - 6, ux = u.x, uy = u.y, t = .4})
			if job == 'sword':
				sk('scorch', H.x, H.y, 1.2, {ux = u.x, uy = u.y})
				sk('flash', H.x, H.y, .35, {r = 50.0, c = '#ff7a1f'})
			shake = .3
			Sfx.cue('skill3_' + job, 180, .45, 'sawtooth', 700, .09)
		4:
			var r = 90.0 if job == 'mage' else 70.0
			var list = near.filter(func(m): return dist(m, H) < r)
			if list.is_empty():
				return false
			if painted:
				sk('frost', H.x, H.y, 1.3, {r = r} if job == 'sword' else {r = r, tint = '#ff9a4a'})
				sk('snow', H.x, H.y, .9, {r = r * 1.15} if job == 'sword' else {r = r * 1.15, tint = '#ffb347'})
				shake = .25
			if not painted:
				ring(H.x, H.y, r, '#bff4ff', .6)
				burst(H.x, H.y - 6, '#e8fcff', 50 if job != 'mage' else 80, 160 if job != 'mage' else 200)
			for m in list:
				if not big(m):
					m.stun = 2 + l * .15
					m.ice = m.stun
				if job == 'bow':
					shoot(m)
				dmg_mon(m, 1.6 * B, true)
			Sfx.cue('skill4_' + job, 1500, .5, 'sine', 300, .1)
		5:
			var close = near.filter(func(m): return dist(m, H) < 60).size()
			if H.hp > s.hp * .9 and not near.any(big) and close < 3:
				return false
			H.shield = 6.0 * lasts
			var v = int(round(s.hp * (.18 + l * .02)))
			H.hp = min(s.hp, H.hp + v)
			text(H.x, H.y - 24, '+%d' % v, '#7dff9a', 16)
			if painted:
				sk('bubble', H.x, H.y, .5, {} if job == 'sword' else {pic = 'axe_shield', c = '#ffd76a'})
			if not painted:
				ring(H.x, H.y, 30, {axe = '#d9d9d9', bow = '#b6ff6a', mage = '#c79bff'}[job], .6)
			Sfx.cue('skill5_' + job, 350, .6, 'sine', 900, .1)
		6:
			if near.is_empty() or dist(near[0], H) > (130.0 if job == 'bow' or job == 'mage' else 90.0):
				return false
			H.rage = 9.0 * lasts
			H.rageAtk = .35 + l * .05
			if painted:
				sk('roar', H.x, H.y, .65, {r = 95.0} if job == 'sword' else {r = 120.0, tint = '#ffcf70'})
				if job == 'axe':
					sk('slam', H.x, H.y, .8, {r = 36.0})
				else:
					sk('impact', H.x, H.y, .9, {r = 40.0})
			if not painted:
				ring(H.x, H.y, 55, {axe = '#ff3b1f', bow = '#ffe45c', mage = '#ff7ae0'}[job], .6)
				burst(H.x, H.y - 8, {axe = '#ff5a2a', bow = '#fff27a', mage = '#e9a0ff'}[job], 40, 150)
			shake = .4
			Sfx.cue('skill6_' + job, 120, .6, 'sawtooth', 420, .12)
		7:
			if near.is_empty() or dist(near[0], H) > (140.0 if job == 'bow' or job == 'mage' else 110.0):
				return false
			var n = {sword = 8, axe = 6, bow = 10, mage = 8}[job]
			var mult = {sword = 1.7, axe = 2.2, bow = 1.4, mage = 1.6}[job]
			H.chain = {n = n, t = 0.0, m = mult * B, last = null}
			Sfx.cue('skill7_' + job, 600, .3, 'square', 1200, .07)
		8, 9:
			# buff skills: only worth casting with monsters around
			if near.is_empty() or dist(near[0], H) > 130 or H.buff.get(i, 0.0) > 1:
				return false
			var bd: Dictionary = G.buff_def(i)
			H.buff[i] = G.buff_dur(i, l) * lasts
			if bd.has('hp'):
				H.hp += s.hp * G.buff_val(i, 'hp', l)
			if painted:
				if i == 8:
					sk('focus' if job == 'sword' else 'blood', H.x, H.y, 1.0 if job == 'sword' else 1.2)
				else:
					sk('knight' if job == 'sword' else 'giant', H.x, H.y, 1.2)
			if not painted:
				ring(H.x, H.y, 60, bd.c, .7)
				ring(H.x, H.y, 30, '#ffffff', .5)
				burst(H.x, H.y - 10, bd.c, 40, 150)
			text(H.x, H.y - 60 * Data.K, bd.ic + ' ' + bd.n, bd.c, 15)
			shake = .3
			Sfx.cue('skill%d_%s' % [i, job], 300, .7, 'triangle', 1100, .1)
	H.cd[i] = G.sk_cooldown(i)
	if path == 'heal':
		H.hp = min(s.hp, H.hp + s.hp * .12)
		text(H.x, H.y - 30, '+%d' % int(s.hp * .12), '#7dff9a', 14)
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
			ring(H.x, H.y, 65, Data.JCOL[G.C.job], .4)
			for m in M:
				if not m.dead and dist(m, H) < 65 + (14 if big(m) else 0):
					dmg_mon(m, au, true)
	var c = H.chain
	if c == null or dead_t > 0:
		return
	c.t -= dt
	if c.t > 0:
		return
	var job: String = G.C.job
	var list = M.filter(func(m): return not m.dead and dist(m, H) < (150 if job == 'bow' or job == 'mage' else 120))
	if list.is_empty():
		H.chain = null
		return
	var m: Dictionary = list[c.n % list.size()]
	H.using = 7 # the flurry is skill 7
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
	elif job == 'axe':
		# no dash: the axe stays put and rock bursts out of the ground under each target, blow after blow
		sk('quake', m.x, m.y, .6, {size = 1.0 + (c.n % 3) * .15})
		shake = maxf(shake, .12)
		Sfx.play(160 + c.n * 20, .1, 'square', 60, .08)
		c.t = .17
	else:
		var from = Vector2(H.x, H.y)
		var to = nav.free_near(m.x + (10 if c.n % 2 else -10), m.y + 2)
		H.x = to.x; H.y = to.y
		H.erase('path')
		if job == 'sword':
			sk('shade', from.x, from.y, .35, {bx = m.x, by = m.y, a = c.n * 2.4, face = -1 if m.x < from.x else 1})
		else:
			FX.append({k = 'l', a = from + Vector2(0, -7), b = to + Vector2(0, -7), t = .3, c = '#ffb03b'})
		if job == 'axe':
			sk('axeslash', m.x, m.y, .32, {a = c.n * 2.4})
		Sfx.play(500 + c.n * 80, .08, 'square', 200, .05)
		c.t = .11 if job == 'sword' else .15
	dmg_mon(m, c.m, true)
	H.using = -1
	c.n -= 1
	if c.n <= 0:
		H.chain = null

## auto casting follows the slot order
func auto_skills(t) -> void:
	if t == null:
		return
	var d = dist(t, H)
	for i in G.C.slots:
		if i == null or H.chain != null:
			continue
		if d < G.sk_range(i) and H.mp >= G.sk_mp(i):
			skill(i)

func drink() -> void:
	if S.pot < 1 or H.potCd > 0 or dead_t > 0 or H.down > 0:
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

func drink_mp() -> void:
	if S.mpot < 1 or H.mpotCd > 0 or dead_t > 0 or H.down > 0:
		return
	var s = G.stats()
	if H.mp >= s.mp:
		return
	S.mpot -= 1
	H.mpotCd = 3.0
	H.mp = min(s.mp, H.mp + s.mp * Data.MPOT)
	text(H.x, H.y - 40 * Data.K, 'ฟื้นมานา', '#8fd0ff', 14)
	burst(H.x, H.y - 16 * Data.K, '#8fd0ff', 14)
	Sfx.play(700, .3, 'sine', 1300, .07)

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
	var jk: String = G.C.job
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
	for f in FX:
		f.t -= dt
		if f.k == 't':
			f.y -= 24 * dt
		elif f.k == 'p':
			f.x += f.vx * dt; f.y += f.vy * dt; f.vy += 110 * dt
	FX = FX.filter(func(f): return f.t > 0)
	if dead_t > 0:
		dead_t -= dt
		if dead_t <= 0:
			_wake_party()
	else:
		var f = front()
		for k in party.size():
			if dead_t > 0:
				break
			use(party[k])
			if not SOLO or k == lead:
				hero_step(dt, f)
			elif H.down > 0: # resting heroes get back up too
				H.down -= dt
				if H.down <= 0:
					H.hp = G.stats().hp * .5
					H.mp = G.stats().mp * .5
		use(party[lead])
		if swap_due and dead_t <= 0:
			swap_due = false
			for k in party.size():
				if party[k].down <= 0:
					select(k)
					break
		if not SOLO:
			_spread(dt)
	for d in DR:
		d.t += dt
		if d.dead or dead_t > 0:
			continue
		var h = nearest_hero(d)
		if h == null:
			continue
		if not d.magnet and d.t > .6 and (dist(d, h) < 34 or (S.auto and d.t > 6 and dist(d, h) < 260)):
			d.magnet = true
		if d.magnet:
			var n: float = max(dist(d, h), 1)
			var v: float = min(n, 230 * dt)
			d.x += (h.x - d.x) / n * v
			d.y += (h.y - d.y) / n * v
			if dist(d, h) < 8:
				pick_up(d)
	DR = DR.filter(func(d): return not d.dead and d.t < 90)
	for m in M.duplicate():
		if m.dead:
			continue
		monster_step(m, dt)
	for p in PR:
		var tg: Dictionary = p.h
		if not alive(tg) or (SOLO and not is_same(tg, party[lead])):
			p.dead = true
			continue
		var dx: float = tg.x - p.x; var dy: float = tg.y - 16 * Data.K - p.y
		var n = sqrt(dx * dx + dy * dy)
		if n < 5:
			p.dead = true
			hurt_hero(p.d, tg)
		else:
			p.x += dx / n * 130 * dt
			p.y += dy / n * 130 * dt
	PR = PR.filter(func(p): return not p.dead)
	M = M.filter(func(m): return not m.dead)
	if dun != null and not dun.clear and M.is_empty() and dead_t <= 0:
		floor_clear()
	pet_step(dt)
	if dun == null and Data.ZONES[zone].count > 0 and randf() < dt * 1.1:
		populate()
	_zone_boss_step(dt)
	if zone == 2 and boss == null:
		boss_t -= dt
		if boss_t <= 0 and dead_t <= 0:
			boss = spawn('boss', 10, Vector2(335, 235))
			toast('👑 พญาวานรแก้วกลับมา!', '#ff8ad8')
			boss_t = 45
	G.quest()

## heroes after the same monster would stand on top of each other: nudge them apart
const APART := 17.0
func _spread(dt: float) -> void:
	var f = front()
	for a in party:
		if is_same(a, f) or a.down > 0:
			continue
		for b in party:
			if is_same(a, b) or b.down > 0:
				continue
			var d = Vector2(a.x - b.x, a.y - b.y)
			var n = d.length()
			if n >= APART:
				continue
			# exactly on top of each other: give each its own direction
			var dir: Vector2 = d / n if n > .5 else Vector2.from_angle(party.find(a) * TAU / party.size())
			var q = Vector2(a.x, a.y) + dir * min(APART - n, 40 * dt)
			if not nav.solid_at(q.x, q.y):
				a.x = q.x; a.y = q.y

func _wake_party() -> void:
	for h in party:
		use(h)
		h.down = 0.0
		h.hp = G.stats().hp
		h.mp = G.stats().mp
	use(party[lead])
	if zone >= 2:
		travel(1 if G.plv() >= 4 else 0)
	else:
		gather(Vector2(Data.ZONES[zone].start[0], Data.ZONES[zone].start[1]))
		for m in M:
			m.aggro = false

## one frame of the current hero H; f is the hero in front
func hero_step(dt: float, f: Dictionary) -> void:
	var s = G.stats()
	var cdt: float = dt * (1 + G.buffed('cdr'))
	for i in Data.SKILLS.size():
		H.cd[i] = max(0, H.cd[i] - cdt)
	H.potCd -= dt; H.mpotCd -= dt; H.wait -= dt; H.swing -= dt; H.spin -= dt; H.flash -= dt
	H.roll_cd -= dt
	H.moving = false
	if H.roll > 0 and H.down <= 0:
		H.roll -= dt
		var rv: float = ROLL_DIST / Art.ROLL_T
		var rx: float = H.x + H.roll_dir.x * rv * dt; var ry: float = H.y + H.roll_dir.y * rv * dt
		if not nav.solid_at(rx, H.y) and rx > 8 and rx < Data.WW - 8: H.x = rx
		if not nav.solid_at(H.x, ry) and ry > 8 and ry < Data.WH - 8: H.y = ry
		H.moving = true
		H.erase('path')
		if randf() < dt * 30:
			burst(H.x, H.y, '#dfeeff', 1, 25)
		for d in DR:
			if dist(d, H) < 24 and d.t > .4 and not d.dead:
				pick_up(d)
		skill_effects(dt)
		return
	if H.down > 0:
		H.down -= dt
		if H.down <= 0:
			var at = nav.free_near(f.x - 14, f.y)
			H.x = at.x; H.y = at.y; H.erase('path')
			H.hp = s.hp * .5
			H.mp = s.mp * .5
			ring(H.x, H.y, 30, '#7dff9a', .6)
		return
	var is_front = is_same(H, f)
	# the ออโต้ button is about the front hero; followers always fight by themselves
	var auto: bool = S.auto or not is_front
	var hv: float = 78 * (1 + G.buffed('mv') + s.mv / 100.0)
	if is_front and S.auto and not joy_on():
		_auto_dodge()
	H.hp = min(s.hp, H.hp + s.hp * .008 * dt)
	H.mp = min(s.mp, H.mp + s.mregen * dt)
	if auto and H.hp < s.hp * .4:
		drink()
	# mana potions cost money: only drunk by themselves when the player turns that on
	if S.automp and H.mp < s.mp * .2:
		drink_mp()
	var t = null
	var td = 1e9
	for m in M:
		if m.dead or (is_front and m.skip > T):
			continue
		var dd = dist(m, H)
		if not is_front and dd > reach(m) + 6 and dist(m, f) > LEASH:
			continue
		if dd < td:
			td = dd; t = m
	if is_front:
		_front_move(dt, hv, t, td)
	else:
		_follow(dt, hv * 1.15, f, t, td)
	if dead_t > 0:
		return
	# the front hero may have moved on to the next floor: that target is gone
	if t != null and t.dead:
		t = null
	var steering = is_front and joy_on()
	if t != null and dist(t, H) <= reach(t) + 6 and not steering and H.wait <= 0:
		H.wait = .8 / (1 + s.spd / 100.0)
		H.swing = Art.SWING_T
		H.face = -1 if t.x < H.x else 1
		H.basic = true
		H.mp = min(s.mp, H.mp + s.mhit)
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
		H.basic = false
	if auto:
		auto_skills(t)
	skill_effects(dt)

## the front hero: joystick, or (auto) walk to drops, monsters and stairs
func _front_move(dt: float, hv: float, t, td: float) -> void:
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

## the other heroes: fight what is near the front hero, else walk in formation behind it
func _follow(dt: float, hv: float, f: Dictionary, t, td: float) -> void:
	if dist(H, f) > 220: # left behind (stuck, or the front hero jumped far)
		var at = nav.free_near(f.x - 14, f.y)
		H.x = at.x; H.y = at.y; H.erase('path')
	elif t != null and not joy_on() and dist(H, f) <= LEASH + 30:
		if td > reach(t):
			nav.nav(H, t.x, t.y, hv, dt)
			H.moving = true
	else:
		var k = 1
		for h in party:
			if is_same(h, H):
				break
			if not is_same(h, f):
				k += 1
		var off: Vector2 = FORMATION[k]
		var goal = Vector2(f.x + off.x * f.face, f.y + off.y)
		if Vector2(H.x, H.y).distance_to(goal) > 9:
			H.moving = not nav.nav(H, goal.x, goal.y, hv, dt)

# ---------- boss attacks: each one shows where it will land, then lands when the warning runs out ----------
## kinds: slam (a circle where the hero stood), charge (a lane the boss rushes down), nova (a ring round the boss)
func _cast_start(m: Dictionary, tg: Dictionary, kind: String) -> void:
	var u := Vector2(tg.x - m.x, tg.y - m.y).normalized()
	m.face = -1 if tg.x < m.x else 1
	m.slam = 4.0 if m.get('rage', false) else 5.5
	match kind:
		'charge':
			m.cast = {k = 'charge', x = m.x, y = m.y, ux = u.x, uy = u.y, len = 210.0, w = 20.0, t = 1.0, max = 1.0}
		'nova':
			m.cast = {k = 'nova', x = m.x, y = m.y, r = 88.0, t = 1.5, max = 1.5}
		_:
			m.cast = {k = 'slam', x = tg.x, y = tg.y, r = 52.0, t = 1.2, max = 1.2}
	text(m.x, m.y - 70, '!', '#ff6a88', 22)
	Sfx.play(330, .3, 'square', 520, .06)

## is the point inside what this cast will hit?
func _cast_hits(c: Dictionary, x: float, y: float) -> bool:
	if c.k == 'charge':
		var dx: float = x - c.x; var dy: float = y - c.y
		var a: float = dx * c.ux + dy * c.uy
		var b: float = absf(dx * c.uy - dy * c.ux)
		return a > -10 and a < c.len + 10 and b < c.w + 6
	return Vector2(x - c.x, y - c.y).length() < c.r

func _cast_land(m: Dictionary) -> void:
	var c: Dictionary = m.cast
	var mult := 2.2
	shake = .6
	Sfx.play(90, .5, 'sawtooth', 40, .12)
	match c.k:
		'charge':
			mult = 1.8
			var at := Vector2(m.x, m.y)
			for s in range(1, 13): # rush as far down the lane as the ground allows
				var q := Vector2(c.x + c.ux * c.len * s / 12.0, c.y + c.uy * c.len * s / 12.0)
				if nav.solid_at(q.x, q.y):
					break
				at = q
				burst(q.x, q.y, '#ff5a8a', 3, 90)
			m.x = at.x; m.y = at.y
			m.stun = .8 # out of breath: the moment to strike back
			ring(at.x, at.y, 36, '#ff3b6b', .4)
		'nova':
			mult = 2.0
			ring(c.x, c.y, c.r, '#ff3b6b', .6)
			ring(c.x, c.y, c.r * .6, '#ffb0c0', .5)
			burst(c.x, c.y, '#ff5a8a', 50, 200)
		_:
			ring(c.x, c.y, c.r, '#ff3b6b', .5)
			burst(c.x, c.y, '#ff5a8a', 40, 170)
	for hh in fielded():
		if _cast_hits(c, hh.x, hh.y):
			hurt_hero(m.atk * mult, hh)

## when the player lets the game play (ออโต้), the hero rolls out of a warning in the last moment
func _auto_dodge() -> void:
	if H.roll > 0 or H.roll_cd > 0:
		return
	for m in M:
		var c = m.cast
		if m.dead or c == null or c.t > .34 or c.t < .06 or not _cast_hits(c, H.x, H.y):
			continue
		var dir := Vector2(H.x - c.x, H.y - c.y)
		if c.k == 'charge': # sideways out of the lane
			dir = Vector2(-c.uy, c.ux) * (1.0 if (H.x - c.x) * -c.uy + (H.y - c.y) * c.ux >= 0 else -1.0)
		dodge(dir.normalized() if dir.length() > .5 else Vector2(H.face, 0))
		return

func monster_step(m: Dictionary, dt: float) -> void:
	var d: Dictionary = Data.MT[m.type]
	var tg = nearest_hero(m)
	var h: float = 1e9 if tg == null else dist(tg, m)
	m.ph += dt * 9; m.flash -= dt; m.ice -= dt; m.wait -= dt; m.moving = false
	if m.stun > 0:
		m.stun -= dt
		return
	if big(m):
		m.call -= dt
		if m.call <= 0 and is_zb(m):
			m.call = 16.0
			var zb: Dictionary = Data.ZBOSS[zone]
			for i in 2:
				var minion = spawn(zb.minion, zb.mlv, nav.free_near(m.x + randf_range(-70, 70), m.y + randf_range(-40, 40)))
				minion.aggro = true
			toast('%s เรียกสมุน!' % m.warden, '#ff8ad8')
		elif m.call <= 0 and not m.warden:
			m.call = 16.0
			for i in 2:
				var minion = spawn('monkey', 6, nav.free_near(m.x + randf_range(-70, 70), m.y + randf_range(-40, 40)))
				minion.aggro = true
			toast('พญาวานรเรียกสมุน!', '#ff8ad8')
		m.slam -= dt
		if m.cast != null:
			m.cast.t -= dt
			if m.cast.t <= 0:
				_cast_land(m)
				m.cast = null
			return
		if heavy(m) and not m.get('rage', false) and m.hp < m.max * .5:
			m.rage = true
			ring(m.x, m.y, 60, '#ff3b6b', .8)
			toast('👑 %s โกรธจัด! ระวังคลื่นกระแทก' % (m.warden if is_zb(m) else 'พญาวานร'), '#ff6a88')
		if m.slam <= 0 and tg != null:
			var opts: Array = []
			if h < 105: opts.append('slam')
			if heavy(m):
				if h > 60 and h < 300: opts.append('charge')
				if m.get('rage', false) and h < 140: opts.append('nova')
			if not opts.is_empty():
				_cast_start(m, tg, opts.pick_random())
				return
	if h < (400 if heavy(m) else 62 if m.elite else 44):
		m.aggro = true
	if tg == null or (h > 200 and not heavy(m)):
		m.aggro = false
	var flyer: bool = d.fly and dun == null
	if m.aggro:
		if h > d.rg * .55:
			if flyer: Nav.walk(m, tg.x, tg.y, d.v * .72, dt)
			else: nav.nav(m, tg.x, tg.y, d.v * .72, dt)
			m.moving = true
		elif m.wait <= 0:
			m.wait = d.cd
			m.face = -1 if tg.x < m.x else 1
			m.lunge = Art.ATK_T
			if d.rg > 60:
				PR.append({x = m.x, y = m.y - 18 * Data.K, d = m.atk, h = tg, dead = false})
			else:
				hurt_hero(m.atk, tg)
	else:
		if not m.has('wx') or randf() < dt * .35:
			m.wx = m.hx + randf_range(-28, 28)
			m.wy = m.hy + randf_range(-18, 18)
		if not nav.solid_at(m.wx, m.wy):
			if flyer: Nav.walk(m, m.wx, m.wy, d.v * .3, dt)
			else: nav.nav(m, m.wx, m.wy, d.v * .3, dt)
			m.moving = true
	m.lunge -= dt

func pet_step(dt: float) -> void:
	if S.pet == null or dead_t > 0:
		return
	var f = front()
	use(f)
	if pet == null:
		pet = {x = f.x, y = f.y, face = 1, cd = 0.0}
	var p: Dictionary = pet
	p.cd -= dt
	if dist(p, f) > 90:
		p.x = f.x; p.y = f.y
	var t = null
	var bd = 1e9
	for m in M:
		if not m.dead and dist(m, f) < 60 and dist(m, p) < bd:
			bd = dist(m, p); t = m
	var goal = t if t != null else {x = f.x - 14 * f.face, y = f.y + 7}
	if dist(p, goal) > (12 if t != null else 3):
		nav.nav(p, goal.x, goal.y, 95, dt)
	if t != null and dist(p, t) < 22 and p.cd <= 0 and f.down <= 0:
		p.cd = 1.2
		dmg_mon(t, .2 + G.pet_lv(S.pet) * .07, true)
	use(party[lead])

## throw the party away and start again
func reset_all() -> void:
	G.S = G.fresh()
	build_party()
	dead_t = 0
	G.changed.emit()
	travel(0)
