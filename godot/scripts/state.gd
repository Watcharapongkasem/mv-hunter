extends Node
## Autoload "G": the save data and every rule that works on it.
## Ported from js/04-data.js, 08-gacha.js, 10-menus.js, 11-salvage.js
##
## The four classes play together as one party with one save file:
##   S = what the whole party shares (gold, bag, pets, dungeon progress, ...)
##   C = one hero (level, stats, skills, worn items). It is the selected hero,
##       except while W is simulating another one (see W.use).
## Every "per hero" rule below works on C.

const PARTY_SAVE := 'user://mvsk_party.json'
## saves from when every class was a separate character: imported once into the party
const OLD_SAVE := 'user://mvsk4.json'
func old_path(job: String) -> String:
	return 'user://mvsk4_%s.json' % job

signal changed # menus listen to this to redraw themselves

var S: Dictionary = {}
var C: Dictionary = {}
var font: Font

func _ready() -> void:
	font = load('res://fonts/Mitr-Medium.ttf')
	# Mitr has no emoji. Browsers give Godot no system fonts, so every fallback is bundled
	# (and system fallback is off in the .import files) to look the same everywhere.
	# Color emoji first; the mono font only covers what it lacks.
	font.fallbacks = [
		load('res://fonts/Twemoji.ttf'),
		load('res://fonts/NotoEmoji.ttf'),
		load('res://fonts/NotoSymbols.ttf'),
	]
	Painter.font = font
	S = fresh()
	C = S.heroes[S.lead]

func fresh_hero(job: String) -> Dictionary:
	# starter weapons: ids 1, 4, 7, 10 (unique, and all the same look as before)
	var wid: int = Data.JOB_ORDER.find(job) * 3 + 1
	return {job = job, lv = 1, xp = 0, pts = 0, str = 0, vit = 0, agi = 0,
		eq = {w = {id = wid, s = 'w', r = 0, lv = 1, plus = 0, af = [], bf = roll_buff(0)}, h = null, a = null, g = null, b = null, f = null, n = null, r = null},
		sk = {}, slots = [0, 1, 2, 3], tier = 0, rune = {}, pas = {}, ps = [null, null, null]}

func fresh() -> Dictionary:
	var heroes = {}
	for k in Data.JOB_ORDER:
		heroes[k] = fresh_hero(k)
	var books = {}
	for k in Data.JOB_ORDER:
		books[k + ':0'] = 1 # enough for each hero's first upgrade
	return {gold = 100, stone = 3, books = books, pot = 10, mpot = 5, automp = false, bag = [], uid = 20, kills = 0, boss = 0, q = 0, auto = true, salv = 0, zone = 0, wins = 0, tk = 10, zboss = 0,
		pets = {}, pet = null, pity = 0, dun = {}, back = 0, lead = 'sword', heroes = heroes}

## the party level: the highest hero. It opens zones and buildings.
func plv() -> int:
	var m = 1
	for h in S.heroes.values():
		m = max(m, h.lv)
	return m

## run fn as if hero h were the current one
func as_hero(h: Dictionary, fn: Callable):
	var keep = C
	C = h
	var r = fn.call()
	C = keep
	return r

func job() -> Dictionary:
	return Data.JOBS.get(C.get('job', 'sword'), Data.JOBS.sword)

# ---------- class advancement ----------
func tier() -> int:
	return int(C.get('tier', 0))

func title(job_k = null, t = null) -> String:
	var k: String = C.job if job_k == null else job_k
	return Data.JTITLE[k][tier() if t == null else t]

func can_advance() -> bool:
	return tier() < 2 and C.lv >= Data.TIER_LV[tier() + 1]

## move up one class tier: stronger stats and a new buff skill (8 or 9)
func advance() -> bool:
	if not can_advance():
		return false
	C.tier = tier() + 1
	var si: int = 7 + C.tier
	var free: int = C.slots.find(null)
	if free >= 0:
		C.slots[free] = si
	var H: Dictionary = W.H
	H.hp = stats().hp
	W.ring(H.x, H.y, 130, Data.TIER_COL[C.tier], 1.0)
	W.burst(H.x, H.y - 20 * Data.K, Data.TIER_COL[C.tier], 80, 200)
	W.text(H.x, H.y - 56 * Data.K, title(), Data.TIER_COL[C.tier], 22)
	W.shake = .6
	W.toast('🎖️ เลื่อนขั้นเป็น %s! ปลดสกิล %s %s' % [title(), sk(si).ic, sk(si).n], Data.TIER_COL[C.tier])
	Sfx.play(300, 1.2, 'triangle', 1500, .12)
	save(); changed.emit()
	return true

# ---------- item sets ----------
## how many equipped pieces belong to set k
func set_n(k: String) -> int:
	var n = 0
	for s in C.eq:
		var it = C.eq[s]
		if it != null and it.get('set', '') == k:
			n += 1
	return n

## the 2-piece stat of every set worn twice or more
func set_two(stat: String) -> float:
	var v = 0.0
	for k in Data.SETS:
		if set_n(k) >= 2:
			v += Data.SETS[k].two.get(stat, 0.0)
	return v

func set3(k: String) -> bool:
	return set_n(k) >= 3

# ---------- buffs (skills 8 and 9) ----------
func buff_def(i: int) -> Dictionary:
	return Data.JBUFF[C.job][i - 8]

## value of effect e of buff skill i at level l
func buff_val(i: int, e: String, l: int) -> float:
	var v: float = buff_def(i).get(e, 0.0)
	match e:
		'multi', 'cdr', 'mv': return v
		'dr': return min(.6, v * (1 + .05 * (l - 1)))
	return v * boost(l)

func buff_dur(i: int, l: int) -> float:
	return buff_def(i).dur + .4 * (l - 1)

## sum of effect e over the buffs running on the hero now
func buffed(e: String) -> float:
	var v = 0.0
	var b = W.H.get('buff', {})
	for i in b:
		if b[i] > 0:
			v += buff_val(i, e, skl(i))
	return v

# ---------- save ----------
var no_save = false # the automatic tests must never overwrite the player's save

func save() -> void:
	if no_save:
		return
	var f = FileAccess.open(PARTY_SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(S))

## the save from before classes were separate characters becomes the character of its class
func _migrate() -> void:
	if no_save or not FileAccess.file_exists(OLD_SAVE):
		return
	var v = JSON.parse_string(FileAccess.get_file_as_string(OLD_SAVE))
	var j = str(v.get('job', 'sword')) if v is Dictionary else 'sword'
	if not Data.JOBS.has(j):
		j = 'sword'
	if v is Dictionary and not FileAccess.file_exists(old_path(j)):
		v.job = j
		var f = FileAccess.open(old_path(j), FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(v))
			f.close()
	DirAccess.rename_absolute(OLD_SAVE, OLD_SAVE + '.bak')

func _read(path: String):
	if not FileAccess.file_exists(path):
		return null
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else null

func has_save() -> bool:
	_migrate()
	return FileAccess.file_exists(PARTY_SAVE) or Data.JOB_ORDER.any(func(k): return FileAccess.file_exists(old_path(k)))

func _item(it):
	if it == null:
		return null
	var af = []
	for a in it.get('af', []):
		af.append([str(a[0]), int(a[1])])
	var o = {id = int(it.id), s = str(it.s), r = int(it.r), lv = int(it.lv), plus = int(it.plus), af = af}
	if Data.SETS.has(str(it.get('set', ''))):
		o.set = str(it.set)
	if o.s in Data.BUFF_SLOTS:
		var b = it.get('bf')
		# items from before buffs get one now
		o.bf = [str(b[0]), int(b[1])] if b is Array and Data.BUFFS.has(str(b[0])) else roll_buff(o.r)
	return o

func _int_map(d) -> Dictionary:
	var o = {}
	for k in d:
		o[str(k)] = int(d[k])
	return o

## one hero from saved data (JSON turns every number into a float; put the ints back)
func _hero(job: String, raw: Dictionary) -> Dictionary:
	var h = fresh_hero(job)
	for k in ['lv', 'xp', 'pts', 'str', 'vit', 'agi', 'tier']:
		h[k] = int(raw.get(k, h[k]))
	# older saves only have w, a, r: the other slots load as empty
	var eq: Dictionary = raw.get('eq', {})
	for k in Data.SLOT_ORDER:
		var it = _item(eq.get(k))
		if it != null or k != 'w':
			h.eq[k] = it
	h.sk = _int_map(raw.get('sk', {}))
	if raw.has('slots'):
		h.slots = raw.slots.map(func(i): return null if i == null else int(i))
	for k in raw.get('rune', {}):
		if Data.RUNES.has(str(raw.rune[k])):
			h.rune[str(k)] = str(raw.rune[k])
	h.pas = _int_map(raw.get('pas', {}))
	var ps: Array = raw.get('ps', [])
	for i in mini(ps.size(), 3):
		if ps[i] != null and Data.PASSIVES.has(str(ps[i])):
			h.ps[i] = str(ps[i])
	return h

## the shared part of saved data, over the defaults
func _shared(s: Dictionary, raw: Dictionary) -> void:
	for k in ['gold', 'stone', 'pot', 'mpot', 'uid', 'kills', 'boss', 'q', 'salv', 'zone', 'wins', 'tk', 'pity', 'back', 'zboss']:
		s[k] = int(raw.get(k, s[k]))
	s.auto = raw.get('auto', s.auto)
	s.automp = raw.get('automp', s.automp)
	s.pet = raw.get('pet', s.pet)
	s.pets = _int_map(raw.get('pets', {}))
	s.books = _int_map(raw.get('books', {}))
	s.dun = _int_map(raw.get('dun', {}))
	s.bag = raw.get('bag', []).map(_item)

func load_party() -> Dictionary:
	_migrate()
	var raw = _read(PARTY_SAVE)
	if raw == null:
		return _import_old()
	var s = fresh()
	_shared(s, raw)
	for k in Data.JOB_ORDER:
		s.heroes[k] = _hero(k, raw.get('heroes', {}).get(k, {}))
	s.lead = str(raw.get('lead', 'sword'))
	if not s.heroes.has(s.lead):
		s.lead = 'sword'
	if not raw.has('books'):
		var backup = PARTY_SAVE + '.before_class_books'
		if not no_save and not FileAccess.file_exists(backup):
			DirAccess.copy_absolute(PARTY_SAVE, backup)
		# saves with one kind of book keep their levels; older ones still have skill points
		_split_books(s, int(raw.book) if raw.has('book') else _points_to_books(s))
	return s

## saves from before skill books: skills go back to level 1 and every point that
## had been spent comes back as one book (returns how many)
func _points_to_books(s: Dictionary) -> int:
	var n = 0
	for h in s.heroes.values():
		for k in h.sk:
			n += int(h.sk[k]) - 1
		h.sk = {}
	return n

## hand out n books evenly: to each hero's equipped skills and class tome in turn
func _split_books(s: Dictionary, n: int) -> void:
	var keys = []
	for column in 5:
		for job in Data.JOB_ORDER:
			var slots: Array = s.heroes[job].slots
			if column == 4:
				keys.append(job + ':p')
			elif column < slots.size() and slots[column] != null:
				keys.append('%s:%d' % [job, slots[column]])
	for i in n:
		var k: String = keys[i % keys.size()]
		s.books[k] = int(s.books.get(k, 0)) + 1

## join the separate class characters into one party: each keeps its level, skills and
## worn items; money, bags, kills and tickets are added up; progress takes the best.
## The old files stay where they are.
func _import_old() -> Dictionary:
	var s = fresh()
	var found = 0
	var best_lv = 0
	for j in Data.JOB_ORDER.size():
		var job: String = Data.JOB_ORDER[j]
		var raw = _read(old_path(job))
		if raw == null:
			continue
		var one = fresh()
		_shared(one, raw)
		var h = _hero(job, raw)
		# every old character counted its item ids from 1: move them apart
		# (a multiple of 3, because id % 3 picks the look and the name)
		var off: int = j * 3000000
		for it in h.eq.values() + one.bag:
			if it != null:
				it.id += off
		s.heroes[job] = h
		for k in ['gold', 'stone', 'pot', 'kills', 'boss', 'wins', 'tk']:
			s[k] = one[k] + (s[k] if found else 0)
		for k in ['q', 'pity']:
			s[k] = max(s[k], one[k])
		s.uid = max(s.uid, one.uid + off)
		s.bag.append_array(one.bag) # may go over the bag size; nothing is thrown away
		for d in ['pets', 'dun']:
			for k in one[d]:
				s[d][k] = max(int(s[d].get(k, 0)), one[d][k])
		if s.pet == null:
			s.pet = one.pet
		if h.lv > best_lv:
			best_lv = h.lv
			s.lead = job
			for k in ['auto', 'salv', 'zone']:
				s[k] = one[k]
		found += 1
	if found:
		_split_books(s, _points_to_books(s))
	return s

# ---------- numbers ----------
func need(l: int) -> int:
	return int(round(60 * pow(l, 2.4) if l <= 10 else 60 * pow(10, 2.4) * pow(l / 10.0, 1.7)))

func base(it) -> int:
	var k: float = Data.RAR[it.r].m * (1 + .12 * it.plus)
	if it.s == 'w':
		return int(round((8 + it.lv * 3.2) * k))
	match it.s:
		'a': return int(round((30 + it.lv * 14) * k))
		'h': return int(round((15 + it.lv * 6) * k))
		'b': return int(round((20 + it.lv * 8) * k))
		'g': return int(round((2 + it.lv * .2) * k))
		'f': return int(round((3 + it.lv * 1.2) * k))
		'n': return int(round((3 + it.lv * 1.1) * k))
	return int(round((3 + it.lv * .5) * k))

func armor_def(it) -> int:
	return int(round(base(it) * .3))

## walking speed % that boots give on top of their defence
func boot_mv(it) -> int:
	return 4 + it.r * 3

func reduction(def: float) -> float:
	return min(.75, def / (def + 80 + C.lv * 8))

func pet_lv(k: String) -> int:
	return min(10, int(S.pets.get(k, 0)))

func stats() -> Dictionary:
	var atk: float = 10 + C.lv * 3 + C.str * 3
	var hp: float = 120 + C.lv * 22 + C.vit * 24
	var crit: float = 5 + C.agi * .8
	var spd: float = C.agi * 2
	var leech = 0.0
	var def = 0.0
	var mv = 0
	for k in C.eq:
		var it = C.eq[k]
		if it == null:
			continue
		match Data.SLOT[k].stat:
			'atk': atk += base(it)
			'hp': hp += base(it)
			'crit': crit += base(it)
			'spd': spd += base(it)
			'def': def += base(it)
		if k == 'a' or k == 'h': def += armor_def(it)
		if k == 'f': mv += boot_mv(it)
		for a in it.af:
			match a[0]:
				'atk': atk += a[1]
				'hp': hp += a[1]
				'crit': crit += a[1]
				'spd': spd += a[1]
				'leech': leech += a[1]
	def += C.vit * .6
	crit += pv('keen')
	spd += pv('swift')
	leech += pv('vamp')
	# one buff on each weapon / outfit piece
	var b = {}
	for k in C.eq:
		var it = C.eq[k]
		if it != null and it.has('bf'):
			b[it.bf[0]] = b.get(it.bf[0], 0) + it.bf[1]
	crit += b.get('crit', 0)
	spd += b.get('spd', 0)
	leech += b.get('leech', 0)
	mv += b.get('mv', 0)
	var mp: float = (Data.MP_BASE + C.lv * Data.MP_LV) * (1 + b.get('mmax', 0) / 100.0)
	var mregen: float = (Data.MP_REGEN + mp * .015) * (1 + b.get('mregen', 0) / 100.0)
	var J = job()
	atk *= J.atk; hp *= J.hp; spd += J.spd; crit += J.crit; def += J.def
	var tm: float = Data.TIER_MUL[tier()]
	atk *= tm; hp *= tm
	# item sets (2 pieces) and running buffs
	atk *= 1 + set_two('atk') + buffed('atk') + pv('might') / 100.0 + b.get('atk', 0) / 100.0
	hp *= 1 + set_two('hp') + buffed('hp') + pv('tough') / 100.0 + b.get('hp', 0) / 100.0
	crit += set_two('crit') + buffed('crit')
	spd += set_two('spd') + buffed('spd')
	leech += set_two('leech') + buffed('leech')
	def += set_two('def')
	if S.pet != null:
		var l = pet_lv(S.pet)
		if S.pet == 'dog': atk *= 1 + l * .08
		if S.pet == 'cat':
			crit += l * 4
			leech += l * .6
	var H: Dictionary = W.H
	if H and H.rage > 0:
		atk *= 1 + H.rageAtk
		spd += 40
	return {atk = int(round(atk)), hp = int(round(hp)), crit = min(75, int(round(crit))), spd = clampi(int(round(spd)), -50, 100), leech = leech, def = int(round(def)), mv = mv,
		mp = int(round(mp)), mregen = mregen, mhit = b.get('mhit', 0), mkill = b.get('mkill', 0)}

func power(it) -> float:
	var w = {atk = 1.0, hp = .15, crit = 1.6, spd = 1.0, leech = 3.0}
	var s: float = base(it) * {w = 1.0, h = .3, a = .15, g = 1.5, b = .15, f = 1.2, n = 1.0, r = 1.6}[it.s]
	for a in it.af:
		s += a[1] * w[a[0]]
	return s

func variant(it) -> int:
	return int(it.id) % 3

func iname(it) -> String:
	var n: String
	if it.has('set'):
		# set pieces are named after their set, e.g. "ธนูยาวพญาวานร", "ชุดพญาวานร"
		var noun: String = Data.WNOUN[C.job][variant(it)] if it.s == 'w' else 'ชุด' if it.s == 'a' else Data.SLOT[it.s].n
		n = noun + Data.SETS[it.set].n
	elif it.s == 'w':
		# class weapon + material by item level, e.g. "ธนูยาวมรกต"
		n = Data.WNOUN[C.job][variant(it)] + Data.MAT[Data.mat(it.lv)][0]
		if it.r == 3:
			n += Data.EPITHET[variant(it)]
	elif Data.GNAMES.has(it.s):
		n = Data.GNAMES[it.s][it.r][variant(it)]
	else:
		n = Data.SLOT[it.s].names[it.r]
	return n + (' +%d' % it.plus if it.plus else '')

func make_item(lv: int, r = null, set_k := '') -> Dictionary:
	if r == null:
		var x = randf()
		r = 0 if x < .75 else 1 if x < .95 else 2 if x < .995 else 3
	if set_k != '':
		r = max(r, 2) # set pieces are always ล้ำค่า or better
	var s: String = Data.SLOT_DROP.pick_random()
	var keys = Data.AFF_ROLL.duplicate()
	keys.shuffle()
	var per = {atk = 2 + lv * .9, hp = 10 + lv * 6, crit = 2 + lv * .3, spd = 4 + lv * .6, leech = 1 + lv * .25}
	var af = []
	for a in keys.slice(0, Data.RAR[r].a):
		af.append([a, max(1, int(round(per[a] * randf_range(.7, 1.2))))])
	var it = {id = S.uid, s = s, r = r, lv = lv, plus = 0, af = af}
	if s in Data.BUFF_SLOTS:
		it.bf = roll_buff(r)
	if set_k != '':
		it.set = set_k
	S.uid += 1
	return it

func stat1(it) -> String:
	var t = '%s +%d' % [Data.AFF[Data.SLOT[it.s].stat], base(it)]
	if it.s == 'a' or it.s == 'h':
		t += ' · ป้องกัน +%d' % armor_def(it)
	if it.s == 'f':
		t += ' · ความเร็วเดิน +%d%%' % boot_mv(it)
	return t

## better than what the current hero wears
func is_better(it) -> bool:
	var cur = C.eq[it.s]
	return cur == null or (cur.id != it.id and power(it) > power(cur))

## better than what any hero of the party wears (such items are never auto-salvaged)
func is_better_any(it) -> bool:
	return S.heroes.values().any(func(h): return as_hero(h, func(): return is_better(it)))

# ---------- item buffs ----------
## total of buff k over what the current hero wears
func gear_bf(k: String) -> int:
	var n = 0
	for s in C.eq:
		var it = C.eq[s]
		if it != null and it.has('bf') and it.bf[0] == k:
			n += it.bf[1]
	return n

func roll_buff(r: int) -> Array:
	var x: float = randf() * Data.BUFFS.values().reduce(func(n, v): return n + v.w, 0)
	var k := ''
	for key in Data.BUFFS:
		k = key
		x -= Data.BUFFS[key].w
		if x < 0:
			break
	var d: Dictionary = Data.BUFFS[k]
	return [k, max(1, int(round(randf_range(d.lo, d.hi) * (1 + .2 * r))))]

func buff_text(bf) -> String:
	return 'ยังไม่มีบัพ' if bf == null else Data.BUFFS[bf[0]].t % bf[1]

## the biggest roll buff k can have on an item of rarity r
func buff_top(k: String, r: int) -> int:
	return int(round(Data.BUFFS[k].hi * (1 + .2 * r)))

func reroll_cost(it) -> int:
	return (150 + it.lv * 30) * (1 + it.r)

## pay for a new buff. It is only offered: apply_buff puts it on the item.
func reroll_buff(id: int):
	var it = find_item(id)
	if it == null or not it.s in Data.BUFF_SLOTS or S.gold < reroll_cost(it):
		return null
	S.gold -= reroll_cost(it)
	var bf = roll_buff(it.r)
	save(); changed.emit()
	return bf

func apply_buff(id: int, bf: Array) -> void:
	var it = find_item(id)
	if it == null:
		return
	it.bf = bf
	W.H.hp = min(W.H.hp, stats().hp)
	W.H.mp = min(W.H.mp, stats().mp)
	save(); changed.emit()

## mana that skill i takes
func sk_mp(i: int) -> int:
	return int(ceil(Data.SKILLS[i].mp * (1 + .05 * (skl(i) - 1)) * (1 - min(.5, gear_bf('mcost') / 100.0))))

# ---------- skills ----------
func skl(i: int) -> int:
	return int(C.sk.get(str(i), 1))

func boost(l: int) -> float:
	return 1 + .12 * (l - 1)

func pct(m: float, l: int) -> int:
	return int(round(m * boost(l) * 100))

## skill i of the current class: {ic, n, cd, lv}
func sk(i: int) -> Dictionary:
	var b: Dictionary = Data.SKILLS[i].duplicate()
	if i >= 8:
		b.ic = buff_def(i).ic; b.n = buff_def(i).n
	else:
		var j: Array = Data.JSKILL[C.job][i]
		b.ic = j[0]; b.n = j[1]
	return b

## can skill i be used and levelled? (the buff skills also need the class advancement)
func sk_open(i: int) -> bool:
	return C.lv >= Data.SKILLS[i].lv and tier() >= Data.SKILLS[i].get('tier', 0)

## what the locked skill i is waiting for
func sk_need(i: int) -> String:
	if Data.SKILLS[i].has('tier'):
		return 'เลื่อนขั้นเป็น %s (Lv %d)' % [title(null, Data.SKILLS[i].tier), Data.SKILLS[i].lv]
	return 'Lv %d' % Data.SKILLS[i].lv

## distance at which auto-play casts skill i
func sk_range(i: int) -> float:
	var r: float = Data.SKILL_RANGE[i]
	match [C.job, i]:
		['axe', 0]: r = 54
		['bow', 0]: r = 100
		['bow', 1]: r = 140
		['bow', 3], ['mage', 3]: r = 130
		['mage', 0]: r = 68
		['mage', 1]: r = 120
		['bow', 4], ['mage', 4]: r = 85
	return r

func skill_desc(i: int, l: int) -> String:
	if i >= 8:
		var bits = []
		var names = {atk = 'โจมตี +%d%%', hp = 'พลังชีวิต +%d%%', crit = 'คริ +%d%%', spd = 'ความเร็วตี +%d%%', leech = 'ดูดเลือด +%d%%',
			regen = 'ฟื้นเลือด %d%%/วิ', dr = 'ลดดาเมจ %d%%', aura = 'ดาเมจรอบตัว %d%%/วิ', cdr = 'คูลดาวน์เร็วขึ้น %d%%', mv = 'เดินเร็ว +%d%%'}
		for e in ['atk', 'hp', 'crit', 'spd', 'leech', 'regen', 'dr', 'aura', 'cdr', 'mv']:
			if buff_def(i).has(e):
				var v = buff_val(i, e, l)
				bits.append(names[e] % roundi(v * 100 if e in ['atk', 'hp', 'regen', 'dr', 'aura', 'cdr', 'mv'] else v))
		if buff_def(i).has('multi'):
			bits.append('ตีปกติโดนเพิ่ม %d ตัว' % buff_def(i).multi)
		return 'บัพ %.0f วิ: %s' % [buff_dur(i, l), ' · '.join(bits)]
	match [C.job, i]:
		['axe', 0]: return 'หมุนขวานรอบตัว (วงกว้าง) ดาเมจ %d%%' % pct(2.0, l)
		['axe', 1]: return 'กระโดดทุบใส่เป้า ดาเมจ %d%% รอบจุดตก ชะงัก' % pct(2.8, l)
		['axe', 2]: return 'ทุบพื้นแยก ทุกตัวในวงกว้าง %d%%' % pct(3.8, l)
		['axe', 3]: return 'ขว้างขวานไฟทะลุแนวตรง %d%%' % pct(3.4, l)
		['axe', 7]: return 'วาร์ปทุบ 6 ครั้ง ครั้งละ %d%%' % pct(2.2, l)
		['bow', 0]: return 'ยิงพร้อมกัน 5 ดอก ดอกละ %d%%' % pct(1.7, l)
		['bow', 1]: return 'ธนูทะลุทุกตัวในแนวตรง %d%% ชะงัก' % pct(2.6, l)
		['bow', 2]: return 'ฝนธนูตกใส่ทุกตัวในวงกว้าง %d%%' % pct(3.8, l)
		['bow', 3]: return 'ธนูเพลิงทะลุแนวตรง %d%%' % pct(3.2, l)
		['bow', 7]: return 'ยิงรัว 10 ดอกไม่ต้องขยับ ดอกละ %d%%' % pct(1.4, l)
		['mage', 0]: return 'ระเบิดเวทรอบตัว (วงกว้าง) ดาเมจ %d%%' % pct(1.7, l)
		['mage', 1]: return 'สายฟ้าฟาดเป้า %d%% ช็อตรอบข้าง ชะงัก' % pct(3.0, l)
		['mage', 2]: return 'อุกกาบาตตกใส่ทุกตัวในวงกว้าง %d%%' % pct(4.0, l)
		['mage', 3]: return 'ลำแสงเพลิงทะลุแนวตรง %d%%' % pct(3.4, l)
		['mage', 4]: return 'พายุหิมะแช่แข็งวงกว้าง %.1f วิ ดาเมจ %d%%' % [2 + l * .15, pct(1.6, l)]
		['mage', 7]: return 'สายฟ้ากระโดด 8 ทอดไม่ต้องขยับ ทอดละ %d%%' % pct(1.6, l)
	match i:
		0: return 'ฟันรอบตัว ดาเมจ %d%%' % pct(1.8, l)
		1: return 'พุ่งใส่เป้า ดาเมจ %d%% ชะงัก' % pct(2.6, l)
		2: return 'ดาบตกใส่ทุกตัวในวงกว้าง %d%%' % pct(3.8, l)
		3: return 'คลื่นทะลุแนวตรง %d%%' % pct(3.2, l)
		4: return 'แช่แข็ง %.1f วิ ดาเมจ %d%% (บอสไม่ติดแข็ง)' % [2 + l * .15, pct(1.6, l)]
		5: return 'ฟื้นเลือด %d%% และลดดาเมจ 60%% นาน 6 วิ' % (18 + l * 2)
		6: return 'โจมตี +%d%% ตีเร็วขึ้น นาน 9 วิ' % (35 + l * 5)
		7: return 'วาร์ปฟัน 8 ครั้ง ครั้งละ %d%%' % pct(1.7, l)
	return ''

# ---------- books ----------
## key of the book for skill i of the current class; i = -1 is the class tome (passives)
func bkey(i: int) -> String:
	return '%s:%s' % [C.job, 'p' if i < 0 else str(i)]

func books_of(i: int) -> int:
	return int(S.books.get(bkey(i), 0))

func add_book(key: String, n: int) -> void:
	S.books[key] = int(S.books.get(key, 0)) + n

func book_name(key: String) -> String:
	var parts = key.split(':')
	var job_k: String = parts[0]
	if parts[1] == 'p':
		return 'ตำรา' + Data.JOBS[job_k].n
	var i = int(parts[1])
	return 'สมุด' + (Data.JBUFF[job_k][i - 8].n if i >= 8 else Data.JSKILL[job_k][i][1])

## which book a drop turns out to be: any class; a quarter are tomes; among the skill books
## only skills that hero can still raise, the equipped ones three times as often
func random_book() -> String:
	var job_k: String = Data.JOB_ORDER.pick_random()
	if randf() < .25:
		return job_k + ':p'
	return as_hero(S.heroes[job_k], func():
		var pool = []
		for i in Data.SKILLS.size():
			if sk_open(i) and skl(i) < Data.SKMAX:
				for n in (3 if C.slots.has(i) else 1):
					pool.append(i)
		return bkey(-1) if pool.is_empty() else bkey(pool.pick_random()))

## the current class's books that could be traded away for book i
func spare_books(i: int) -> int:
	var n = 0
	for k in S.books:
		if k.begins_with(C.job + ':') and k != bkey(i):
			n += int(S.books[k])
	return n

## give TRADE other books of this class (from the biggest piles) for one of book i
func trade_book(i: int) -> void:
	if spare_books(i) < Data.TRADE:
		return
	for n in Data.TRADE:
		var best = ''
		for k in S.books:
			if k.begins_with(C.job + ':') and k != bkey(i) and (best == '' or S.books[k] > S.books[best]):
				best = k
		S.books[best] -= 1
	add_book(bkey(i), 1)
	W.toast('แลกได้ 📖 ' + book_name(bkey(i)), '#ffd8ff')
	Sfx.play(700, .2, 'triangle', 1400, .08)
	save(); changed.emit()

## books needed to go from level l to l+1
func sk_cost_at(l: int) -> int:
	return (l + 1) / 2

func sk_cost(i: int) -> int:
	return sk_cost_at(skl(i))

func can_up(i: int) -> bool:
	return sk_open(i) and skl(i) < Data.SKMAX and books_of(i) >= sk_cost(i)

func up_skill(i: int) -> void:
	if not can_up(i):
		return
	S.books[bkey(i)] -= sk_cost(i)
	C.sk[str(i)] = skl(i) + 1
	Sfx.play(600, .2, 'triangle', 1200, .08)
	if skl(i) == Data.RUNE_LV:
		W.toast('✨ %s เลือกสายสกิลได้แล้ว' % sk(i).n, '#ffe45c')
	save(); changed.emit()

## spend books on the equipped skills, lowest level first
func auto_skill_up() -> void:
	for _g in 100:
		var list = []
		for i in C.slots:
			if i != null and can_up(i):
				list.append(i)
		if list.is_empty():
			break
		list.sort_custom(func(a, b): return skl(a) < skl(b))
		S.books[bkey(list[0])] -= sk_cost(list[0])
		C.sk[str(list[0])] = skl(list[0]) + 1
	Sfx.play(600, .2, 'triangle', 1200, .08)
	save(); changed.emit()

# ---------- skill paths (runes) ----------
## the path of skill i, '' while none is chosen or the skill is too low
func rune(i: int) -> String:
	if i < 0 or skl(i) < Data.RUNE_LV:
		return ''
	return C.rune.get(str(i), '')

func rune_list(i: int) -> Array:
	return Data.RUNE_SUP if i in Data.SUPPORT else Data.RUNE_ATK

## choose a path; choosing it again takes it off
func set_rune(i: int, k: String) -> void:
	if skl(i) < Data.RUNE_LV:
		return
	if C.rune.get(str(i), '') == k:
		C.rune.erase(str(i))
	else:
		C.rune[str(i)] = k
	save(); changed.emit()

func sk_cooldown(i: int) -> float:
	var r = rune(i)
	var m: float = Data.RUNES[r].cd if r != '' else 1.0
	return Data.SKILLS[i].cd * (1 - .02 * (skl(i) - 1)) * (1 - set_two('cd')) * (1 - pv('focus') / 100.0) * (1 - min(.4, gear_bf('cdr') / 100.0)) * m

# ---------- passives ----------
func pas_lv(k: String) -> int:
	return int(C.pas.get(k, 0))

## effect of passive k on the current hero: only counts while equipped
func pv(k: String) -> float:
	return Data.PASSIVES[k].v * pas_lv(k) if C.ps.has(k) else 0.0

func pas_text(k: String, l: int) -> String:
	var v: float = Data.PASSIVES[k].v * l
	return Data.PASSIVES[k].t % str(snappedf(v, .1)).trim_suffix('.0')

func pas_cost(k: String) -> int:
	return pas_lv(k) + 1

func can_up_pas(k: String) -> bool:
	return pas_lv(k) < Data.PMAX and books_of(-1) >= pas_cost(k)

func up_pas(k: String) -> void:
	if not can_up_pas(k):
		return
	S.books[bkey(-1)] -= pas_cost(k)
	C.pas[k] = pas_lv(k) + 1
	var free: int = free_pslot()
	if pas_lv(k) == 1 and not C.ps.has(k) and free >= 0:
		C.ps[free] = k # a newly learnt passive goes into an empty slot
	Sfx.play(600, .2, 'triangle', 1200, .08)
	W.H.hp = min(W.H.hp, stats().hp)
	save(); changed.emit()

func pslot_open(n: int) -> bool:
	return C.lv >= Data.PSLOT_LV[n]

func free_pslot() -> int:
	for n in 3:
		if C.ps[n] == null and pslot_open(n):
			return n
	return -1

func toggle_pas(k: String) -> void:
	var at: int = C.ps.find(k)
	if at >= 0:
		C.ps[at] = null
	elif pas_lv(k) > 0:
		var free = free_pslot()
		if free < 0:
			W.toast('ช่องติดตัวเต็ม ถอดอันอื่นก่อน', '#ffcf8a')
			return
		C.ps[free] = k
	W.H.hp = min(W.H.hp, stats().hp)
	save(); changed.emit()

# ---------- reset a build ----------
## books spent by the current hero
func books_spent() -> int:
	var n = 0
	for k in C.sk:
		for l in range(1, int(C.sk[k])):
			n += sk_cost_at(l)
	for k in C.pas:
		for l in int(C.pas[k]):
			n += l + 1
	return n

func reset_cost() -> int:
	return books_spent() * 20

## give every book back, for a fee in gold
func reset_build() -> void:
	var n = books_spent()
	var cost = reset_cost()
	if n == 0 or S.gold < cost:
		return
	S.gold -= cost
	# every book goes back to the pile it came from
	for k in C.sk:
		for l in range(1, int(C.sk[k])):
			add_book(bkey(int(k)), sk_cost_at(l))
	for k in C.pas:
		for l in int(C.pas[k]):
			add_book(bkey(-1), l + 1)
	C.sk = {}
	C.rune = {}
	C.pas = {}
	C.ps = [null, null, null]
	W.H.hp = min(W.H.hp, stats().hp)
	W.toast('ล้างบิลด์ ได้คืน 📖%d' % n, '#7ff5ff')
	save(); changed.emit()

func toggle_slot(i: int) -> void:
	var at: int = C.slots.find(i)
	if at >= 0:
		C.slots[at] = null
	else:
		var free: int = C.slots.find(null)
		if free < 0:
			W.toast('ช่องเต็ม แตะ “ใส่แล้ว” เพื่อถอดก่อน', '#ffcf8a')
			return
		C.slots[free] = i
	save(); changed.emit()

# ---------- stat points ----------
func add_pt(k: String, n: int) -> void:
	n = min(n, C.pts)
	C[k] += n
	C.pts -= n
	if k == 'vit':
		W.H.hp += 24 * n
	save(); changed.emit()

func auto_pts() -> void:
	while C.pts > 0:
		var k: String = ['str', 'str', 'vit'][C.pts % 3]
		C[k] += 1
		C.pts -= 1
		if k == 'vit':
			W.H.hp += 24
	save(); changed.emit()

# ---------- bag ----------
## what breaking an item down gives: ordinary things are sold for a little gold,
## only ล้ำค่า and ตำนาน (and upgraded items) give back stones
func salv_val(it) -> Dictionary:
	return {gold = [5 + it.lv, 12 + it.lv * 2, 25 + it.lv * 3, 60 + it.lv * 5][it.r], stone = [0, 0, 1, 4][it.r] + int(it.plus / 2)}

func salv_text(v: Dictionary) -> String:
	return '🪙%d' % v.gold + (' 💠%d' % v.stone if v.stone else '')

func take_salvage(it) -> Dictionary:
	var v = salv_val(it)
	S.gold += v.gold
	S.stone += v.stone
	return v

# ---------- shop ----------
## the shop's goods follow the selected hero's level, in steps of 5
func shop_lv() -> int:
	var lv = 1
	for step in Data.SHOP_LV:
		if step <= C.lv:
			lv = step
	return lv

## one thing on the shelf: slot s, rarity r (0 or 1). Its id only picks the look (id % 3).
func shop_item(s: String, r: int) -> Dictionary:
	var lv = shop_lv()
	var af = []
	if r > 0:
		var a: String = {w = 'atk', a = 'hp', h = 'hp', g = 'spd', f = 'hp'}[s]
		var per = {atk = 2 + lv * .9, hp = 10 + lv * 6, spd = 4 + lv * .6}
		af.append([a, int(round(per[a]))])
	return {id = Data.SHOP_LV.find(lv) % 3, s = s, r = r, lv = lv, plus = 0, af = af} # the buff is rolled on purchase

func price(it) -> int:
	var v: float = (150 + 60 * it.lv + 6 * it.lv * it.lv) * Data.SHOP_PRICE[it.s] * (3 if it.r else 1)
	return int(round(v / 10.0)) * 10

## buy from the shelf; the selected hero puts it on at once if it is better
func buy_item(s: String, r: int) -> bool:
	var it = shop_item(s, r)
	var cost = price(it)
	if S.gold < cost:
		return false
	if S.bag.size() >= Data.BAG:
		W.toast('กระเป๋าเต็ม ขายของก่อน', '#ff9a9a')
		return false
	S.gold -= cost
	it.bf = roll_buff(r)
	while S.uid % 3 != it.id: # keep the look that was shown
		S.uid += 1
	it.id = S.uid
	S.uid += 1
	S.bag.append(it)
	var wear = is_better(it)
	W.toast('ซื้อ %s%s\n✨ %s' % [iname(it), ' · %sสวมใส่แล้ว' % title() if wear else ' · เก็บในกระเป๋า', buff_text(it.bf)], Data.RAR[r].c)
	Sfx.play(900, .2, 'triangle', 1300, .08)
	if wear:
		equip(it.id) # saves and redraws
	else:
		save(); changed.emit()
	return true

## potions ('pot'), mana potions ('mpot') and upgrade stones ('stone')
func buy_supply(k: String, n: int, cost: int) -> void:
	if S.gold < cost:
		return
	S.gold -= cost
	S[k] += n
	Sfx.play(900, .1, 'triangle', 1300, .06)
	save(); changed.emit()

func up_cost(it) -> Dictionary:
	return {gold = int(round((30 + it.lv * 8) * (1 + it.plus * .7))), stone = 1 + int(floor(it.plus * 1.2))}

func find_item(id: int):
	for k in C.eq:
		if C.eq[k] != null and C.eq[k].id == id:
			return C.eq[k]
	for it in S.bag:
		if it.id == id:
			return it
	return null

func is_eq(it) -> bool:
	return C.eq[it.s] != null and C.eq[it.s].id == it.id

## still wanted by the party: it beats what some hero wears, and no more than as many stronger pieces
## of its slot sit in the bag as there are heroes it would upgrade (each hero wears only one).
## "better than someone" alone is too wide: one hero in starter gear makes every spare piece look needed.
func is_needed(it) -> bool:
	var heroes: int = S.heroes.values().filter(func(h): return as_hero(h, func(): return is_better(it))).size()
	if heroes == 0:
		return false
	var p: float = power(it)
	var ahead: int = S.bag.filter(func(o): return o.s == it.s and o.id != it.id and (power(o) > p or (power(o) == p and o.id < it.id))).size()
	return ahead < heroes

func keep(it) -> bool:
	return it.plus > 0 or is_needed(it)

func equip(id: int) -> void:
	for i in S.bag.size():
		if S.bag[i].id == id:
			var it = S.bag[i]
			S.bag.remove_at(i)
			if C.eq[it.s] != null:
				S.bag.append(C.eq[it.s])
			C.eq[it.s] = it
			W.H.hp = min(W.H.hp, stats().hp)
			save(); changed.emit()
			return

## put on the strongest item of every slot
func equip_best() -> void:
	var n = 0
	for s in Data.SLOT_ORDER:
		var best = null
		for it in S.bag:
			if it.s == s and (best == null or power(it) > power(best)):
				best = it
		if best != null and is_better(best):
			equip(best.id)
			n += 1
	if n:
		W.toast('สวมของที่ดีกว่า %d ชิ้น' % n, '#7dff9a')

func salv_one(id: int) -> void:
	for i in S.bag.size():
		if S.bag[i].id == id:
			take_salvage(S.bag[i])
			S.bag.remove_at(i)
			save(); changed.emit()
			return

func salv_ids(ids: Array) -> void:
	var got = {gold = 0, stone = 0}
	var keep_list = []
	for it in S.bag:
		if it.id in ids:
			var v = take_salvage(it)
			got.gold += v.gold
			got.stone += v.stone
		else:
			keep_list.append(it)
	var count: int = S.bag.size() - keep_list.size()
	S.bag = keep_list
	W.toast('ขาย/ย่อย %d ชิ้น ได้ %s' % [count, salv_text(got)], '#7ff5ff')
	Sfx.play(700, .3, 'triangle', 200, .09)
	quest(); save(); changed.emit()

func salv_all() -> void:
	var ids = []
	for it in S.bag:
		if it.r < 2 and not keep(it):
			ids.append(it.id)
	salv_ids(ids)

## returns {ok, from} or null when it could not be tried
func forge(id: int):
	var it = find_item(id)
	if it == null or it.plus >= 10:
		return null
	var c = up_cost(it)
	if S.gold < c.gold or S.stone < c.stone:
		return null
	S.gold -= c.gold
	S.stone -= c.stone
	var from: int = it.plus
	var ok = randf() * 100 < Data.RATE[it.plus]
	if ok:
		it.plus += 1
	elif it.plus >= 6:
		it.plus -= 1
	quest(); save(); changed.emit()
	return {ok = ok, from = from}

# ---------- gacha ----------
func gacha_base() -> int:
	var m: int = plv()
	for i in Data.DUN.size():
		var d = Data.DUN[i]
		var f = int(S.dun.get(str(i), 0))
		if f:
			m = max(m, d.lv + (f - 1 if d.floors == 999 else int(floor((f - 1) * .6))))
	return m

func roll_one(min_r: bool) -> Dictionary:
	S.pity += 1
	var x = randf() * 100
	var kind = 'pet' if x < 3 else 'g3' if x < 9 else 'g2' if x < 27 else 'g1' if x < 65 else 'mat'
	if S.pity >= 30:
		kind = 'pet' if randf() < .35 else 'g3'
	if min_r and (kind == 'mat' or kind == 'g1'):
		kind = 'g2'
	if kind == 'pet' or kind == 'g3':
		S.pity = 0
	if kind == 'pet':
		var k: String = Data.PETS.keys().pick_random()
		var had = int(S.pets.get(k, 0))
		if had >= 10:
			S.stone += 10
			return {c = '#ff5ad0', ic = Data.PETS[k].ic, n = 'หิน 💠10', s = 'สัตว์เลี้ยงเต็มแล้ว', r = 4}
		S.pets[k] = had + 1
		if S.pet == null:
			S.pet = k
		return {c = '#ff5ad0', ic = Data.PETS[k].ic, n = Data.PETS[k].n, s = 'เลเวล %d' % (had + 1) if had else 'สัตว์เลี้ยงใหม่!', r = 4}
	if kind == 'mat':
		var st = randf() < .6
		var n = 2 + randi() % 3 if st else 3
		if st: S.stone += n
		else: S.pot += n
		return {c = '#cbd5e1', ic = '💠' if st else '🧪', n = ('หินตีบวก' if st else 'ยาฟื้นพลัง') + ' x%d' % n, s = 'วัตถุดิบ', r = 0}
	var r = int(kind[1])
	var it = make_item(gacha_base() + Data.GBONUS[r], r)
	var up: bool = is_better_any(it)
	S.bag.append(it)
	return {c = Data.RAR[r].c, item = it, n = iname(it), s = Data.RAR[r].n + ' · Lv%d' % it.lv + ('  ▲ดีกว่า' if up else ''), r = r}

func pull(n: int) -> Array:
	var price = 9 if n == 10 else 1
	if S.tk < price:
		return []
	if S.bag.size() + n > Data.BAG:
		W.toast('กระเป๋าใกล้เต็ม ย่อยของก่อน', '#ff9a9a')
		return []
	S.tk -= price
	var res = []
	for i in n:
		var need_r = n == 10 and i == 9 and not res.any(func(a): return a.r >= 2)
		res.append(roll_one(need_r))
	save(); changed.emit()
	return res

# ---------- quests ----------
func cleared_count() -> int:
	var n = 0
	for i in Data.DUN.size():
		if int(S.dun.get(str(i), 0)) >= Data.DUN[i].floors:
			n += 1
	return n

func unlocked_dun(i: int) -> bool:
	return (S.boss > 0 or plv() >= 10) and (i == 0 or int(S.dun.get(str(i - 1), 0)) >= Data.DUN[i - 1].floors)

func quest_value(k: String) -> int:
	match k:
		'kill': return S.kills
		'lv': return plv()
		'boss': return S.boss
		'zboss': return S.zboss
		'dun': return cleared_count()
	var m = 0
	var items: Array = S.bag.duplicate()
	for h in S.heroes.values():
		items.append_array(h.eq.values())
	for it in items:
		if it != null:
			m = max(m, it.plus)
	return m

func quest() -> void:
	if S.q >= Data.QUEST.size():
		return
	var q = Data.QUEST[S.q]
	if quest_value(q[0]) < q[1]:
		return
	var rw: Dictionary = q[3]
	S.q += 1
	S.gold += rw.get('gold', 0)
	S.stone += rw.get('stone', 0)
	S.pot += rw.get('pot', 0)
	S.tk += rw.get('tk', 0)
	for i in rw.get('book', 0):
		add_book(random_book(), 1)
	if rw.has('item'):
		var it = make_item(plv(), rw.item)
		if S.bag.size() < Data.BAG: S.bag.append(it)
		else: take_salvage(it)
	W.toast('📜 ภารกิจสำเร็จ! รับรางวัลแล้ว', '#7dff9a')
	Sfx.play(600, .6, 'sine', 1200, .1)
	save()
