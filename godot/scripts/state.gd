extends Node
## Autoload "G": the save data (S) and every rule that works on it.
## Ported from js/04-data.js, 08-gacha.js, 10-menus.js, 11-salvage.js

## every class is its own character with its own save file, like a separate account
const OLD_SAVE := 'user://mvsk4.json'
func save_path(job: String) -> String:
	return 'user://mvsk4_%s.json' % job

signal changed # menus listen to this to redraw themselves

var S: Dictionary = {}
var font: Font

func _ready() -> void:
	font = load('res://fonts/Mitr-Medium.ttf')
	# Mitr has no emoji; browsers give Godot no system fonts, so bundle one as a fallback
	font.fallbacks = [load('res://fonts/NotoEmoji.ttf')]
	Painter.font = font
	S = fresh()

func fresh(job := 'sword') -> Dictionary:
	return {lv = 1, xp = 0, pts = 0, str = 0, vit = 0, agi = 0, gold = 100, stone = 3, pot = 10,
		eq = {w = {id = 1, s = 'w', r = 0, lv = 1, plus = 0, af = []}, h = null, a = null, g = null, b = null, f = null, n = null, r = null},
		bag = [], uid = 2, kills = 0, boss = 0, q = 0, auto = true, salv = 0, zone = 0, wins = 0, tk = 10,
		pets = {}, pet = null, pity = 0, dun = {}, sk = {}, slots = [0, 1, 2, 3], job = job, tier = 0}

func job() -> Dictionary:
	return Data.JOBS.get(S.get('job', 'sword'), Data.JOBS.sword)

# ---------- class advancement ----------
func tier() -> int:
	return int(S.get('tier', 0))

func title(job_k = null, t = null) -> String:
	var k: String = S.get('job', 'sword') if job_k == null else job_k
	return Data.JTITLE[k][tier() if t == null else t]

func can_advance() -> bool:
	return tier() < 2 and S.lv >= Data.TIER_LV[tier() + 1]

## move up one class tier: stronger stats and a new buff skill (8 or 9)
func advance() -> bool:
	if not can_advance():
		return false
	S.tier = tier() + 1
	var si: int = 7 + S.tier
	var free: int = S.slots.find(null)
	if free >= 0:
		S.slots[free] = si
	var H: Dictionary = W.H
	H.hp = stats().hp
	W.ring(H.x, H.y, 130, Data.TIER_COL[S.tier], 1.0)
	W.burst(H.x, H.y - 20 * Data.K, Data.TIER_COL[S.tier], 80, 200)
	W.text(H.x, H.y - 56 * Data.K, title(), Data.TIER_COL[S.tier], 22)
	W.shake = .6
	W.toast('🎖️ เลื่อนขั้นเป็น %s! ปลดสกิล %s %s' % [title(), sk(si).ic, sk(si).n], Data.TIER_COL[S.tier])
	Sfx.play(300, 1.2, 'triangle', 1500, .12)
	save(); changed.emit()
	return true

# ---------- item sets ----------
## how many equipped pieces belong to set k
func set_n(k: String) -> int:
	var n = 0
	for s in S.eq:
		var it = S.eq[s]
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
	return Data.JBUFF[S.get('job', 'sword')][i - 8]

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
	var f = FileAccess.open(save_path(S.job), FileAccess.WRITE)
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
	if v is Dictionary and not FileAccess.file_exists(save_path(j)):
		v.job = j
		var f = FileAccess.open(save_path(j), FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(v))
			f.close()
	DirAccess.rename_absolute(OLD_SAVE, OLD_SAVE + '.bak')

func load_raw(job: String):
	_migrate()
	if not FileAccess.file_exists(save_path(job)):
		return null
	var v = JSON.parse_string(FileAccess.get_file_as_string(save_path(job)))
	return v if v is Dictionary else null

func delete_save(job: String) -> void:
	if not no_save and FileAccess.file_exists(save_path(job)):
		DirAccess.remove_absolute(save_path(job))

func _item(it):
	if it == null:
		return null
	var af = []
	for a in it.get('af', []):
		af.append([str(a[0]), int(a[1])])
	var o = {id = int(it.id), s = str(it.s), r = int(it.r), lv = int(it.lv), plus = int(it.plus), af = af}
	if Data.SETS.has(str(it.get('set', ''))):
		o.set = str(it.set)
	return o

func load_save(job: String) -> Dictionary:
	var s = fresh(job)
	var raw = load_raw(job)
	if raw == null:
		return s
	for k in raw:
		s[k] = raw[k]
	# JSON turns every number into a float; put the ints back
	for k in ['lv', 'xp', 'pts', 'str', 'vit', 'agi', 'gold', 'stone', 'pot', 'uid', 'kills', 'boss', 'q', 'salv', 'zone', 'wins', 'tk', 'pity', 'tier']:
		s[k] = int(s[k])
	# older saves only have w, a, r: the other slots load as empty
	for k in Data.SLOT_ORDER:
		s.eq[k] = _item(s.eq.get(k))
	if s.eq.w == null:
		s.eq.w = fresh().eq.w
	var bag = []
	for it in s.bag:
		bag.append(_item(it))
	s.bag = bag
	for d in ['pets', 'dun', 'sk']:
		var o = {}
		for k in s[d]:
			o[str(k)] = int(s[d][k])
		s[d] = o
	var slots = []
	for i in s.slots:
		slots.append(null if i == null else int(i))
	s.slots = slots
	s.job = job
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
	return min(.75, def / (def + 80 + S.lv * 8))

func pet_lv(k: String) -> int:
	return min(10, int(S.pets.get(k, 0)))

func stats() -> Dictionary:
	var atk: float = 10 + S.lv * 3 + S.str * 3
	var hp: float = 120 + S.lv * 22 + S.vit * 24
	var crit: float = 5 + S.agi * .8
	var spd: float = S.agi * 2
	var leech = 0.0
	var def = 0.0
	var mv = 0
	for k in S.eq:
		var it = S.eq[k]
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
	def += S.vit * .6
	var J = job()
	atk *= J.atk; hp *= J.hp; spd += J.spd; crit += J.crit; def += J.def
	var tm: float = Data.TIER_MUL[tier()]
	atk *= tm; hp *= tm
	# item sets (2 pieces) and running buffs
	atk *= 1 + set_two('atk') + buffed('atk')
	hp *= 1 + set_two('hp') + buffed('hp')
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
	return {atk = int(round(atk)), hp = int(round(hp)), crit = min(75, int(round(crit))), spd = clampi(int(round(spd)), -50, 100), leech = leech, def = int(round(def)), mv = mv}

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
		var noun: String = Data.WNOUN[S.get('job', 'sword')][variant(it)] if it.s == 'w' else 'ชุด' if it.s == 'a' else Data.SLOT[it.s].n
		n = noun + Data.SETS[it.set].n
	elif it.s == 'w':
		# class weapon + material by item level, e.g. "ธนูยาวมรกต"
		n = Data.WNOUN[S.get('job', 'sword')][variant(it)] + Data.MAT[Data.mat(it.lv)][0]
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
		r = 0 if x < .62 else 1 if x < .89 else 2 if x < .98 else 3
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

func is_better(it) -> bool:
	var cur = S.eq[it.s]
	return cur == null or (cur.id != it.id and power(it) > power(cur))

# ---------- skills ----------
func skl(i: int) -> int:
	return int(S.sk.get(str(i), 1))

func boost(l: int) -> float:
	return 1 + .12 * (l - 1)

func pct(m: float, l: int) -> int:
	return int(round(m * boost(l) * 100))

func sk_pts() -> int:
	var used = 0
	for k in S.sk:
		used += S.sk[k] - 1
	return S.lv - 1 - used

## skill i of the current class: {ic, n, cd, lv}
func sk(i: int) -> Dictionary:
	var b: Dictionary = Data.SKILLS[i].duplicate()
	if i >= 8:
		b.ic = buff_def(i).ic; b.n = buff_def(i).n
	else:
		var j: Array = Data.JSKILL[S.get('job', 'sword')][i]
		b.ic = j[0]; b.n = j[1]
	return b

## can skill i be used and levelled? (the buff skills also need the class advancement)
func sk_open(i: int) -> bool:
	return S.lv >= Data.SKILLS[i].lv and tier() >= Data.SKILLS[i].get('tier', 0)

## what the locked skill i is waiting for
func sk_need(i: int) -> String:
	if Data.SKILLS[i].has('tier'):
		return 'เลื่อนขั้นเป็น %s (Lv %d)' % [title(null, Data.SKILLS[i].tier), Data.SKILLS[i].lv]
	return 'Lv %d' % Data.SKILLS[i].lv

## distance at which auto-play casts skill i
func sk_range(i: int) -> float:
	var r: float = Data.SKILL_RANGE[i]
	match [S.get('job', 'sword'), i]:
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
	match [S.get('job', 'sword'), i]:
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

func up_skill(i: int) -> void:
	if sk_pts() < 1 or skl(i) >= Data.SKMAX or not sk_open(i):
		return
	S.sk[str(i)] = skl(i) + 1
	Sfx.play(600, .2, 'triangle', 1200, .08)
	save(); changed.emit()

func auto_skill_pts() -> void:
	for _g in 200:
		if sk_pts() <= 0:
			break
		var list = []
		for i in S.slots:
			if i != null and sk_open(i) and skl(i) < Data.SKMAX:
				list.append(i)
		if list.is_empty():
			break
		list.sort_custom(func(a, b): return skl(a) < skl(b))
		S.sk[str(list[0])] = skl(list[0]) + 1
	save(); changed.emit()

func toggle_slot(i: int) -> void:
	var at: int = S.slots.find(i)
	if at >= 0:
		S.slots[at] = null
	else:
		var free: int = S.slots.find(null)
		if free < 0:
			W.toast('ช่องเต็ม แตะ “ใส่แล้ว” เพื่อถอดก่อน', '#ffcf8a')
			return
		S.slots[free] = i
	save(); changed.emit()

# ---------- stat points ----------
func add_pt(k: String, n: int) -> void:
	n = min(n, S.pts)
	S[k] += n
	S.pts -= n
	if k == 'vit':
		W.H.hp += 24 * n
	save(); changed.emit()

func auto_pts() -> void:
	while S.pts > 0:
		var k: String = ['str', 'str', 'vit'][S.pts % 3]
		S[k] += 1
		S.pts -= 1
		if k == 'vit':
			W.H.hp += 24
	save(); changed.emit()

# ---------- bag ----------
func salv_val(it) -> int:
	return [1, 3, 8, 25][it.r] + it.plus * 2

func up_cost(it) -> Dictionary:
	return {gold = int(round((30 + it.lv * 8) * (1 + it.plus * .7))), stone = 1 + int(floor(it.plus * 1.2))}

func find_item(id: int):
	for k in S.eq:
		if S.eq[k] != null and S.eq[k].id == id:
			return S.eq[k]
	for it in S.bag:
		if it.id == id:
			return it
	return null

func is_eq(it) -> bool:
	return S.eq[it.s] != null and S.eq[it.s].id == it.id

func keep(it) -> bool:
	return it.plus > 0 or is_better(it)

func equip(id: int) -> void:
	for i in S.bag.size():
		if S.bag[i].id == id:
			var it = S.bag[i]
			S.bag.remove_at(i)
			if S.eq[it.s] != null:
				S.bag.append(S.eq[it.s])
			S.eq[it.s] = it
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
			S.stone += salv_val(S.bag[i])
			S.bag.remove_at(i)
			save(); changed.emit()
			return

func salv_ids(ids: Array) -> int:
	var n = 0
	var keep_list = []
	for it in S.bag:
		if it.id in ids:
			n += salv_val(it)
		else:
			keep_list.append(it)
	var count: int = S.bag.size() - keep_list.size()
	S.bag = keep_list
	S.stone += n
	W.toast('ย่อย %d ชิ้น ได้ 💠%d' % [count, n], '#7ff5ff')
	Sfx.play(700, .3, 'triangle', 200, .09)
	quest(); save(); changed.emit()
	return n

func salv_all() -> void:
	var ids = []
	for it in S.bag:
		if it.r < 2 and not it.plus and not is_better(it):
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
	var m: int = S.lv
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
			S.stone += 50
			return {c = '#ff5ad0', ic = Data.PETS[k].ic, n = 'หิน 💠50', s = 'สัตว์เลี้ยงเต็มแล้ว', r = 4}
		S.pets[k] = had + 1
		if S.pet == null:
			S.pet = k
		return {c = '#ff5ad0', ic = Data.PETS[k].ic, n = Data.PETS[k].n, s = 'เลเวล %d' % (had + 1) if had else 'สัตว์เลี้ยงใหม่!', r = 4}
	if kind == 'mat':
		var st = randf() < .6
		var n = 5 + randi() % 10 if st else 3
		if st: S.stone += n
		else: S.pot += n
		return {c = '#cbd5e1', ic = '💠' if st else '🧪', n = ('หินตีบวก' if st else 'ยาฟื้นพลัง') + ' x%d' % n, s = 'วัตถุดิบ', r = 0}
	var r = int(kind[1])
	var it = make_item(gacha_base() + Data.GBONUS[r], r)
	var cur = S.eq[it.s]
	var up: bool = cur == null or power(it) > power(cur)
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
	return (S.boss > 0 or S.lv >= 10) and (i == 0 or int(S.dun.get(str(i - 1), 0)) >= Data.DUN[i - 1].floors)

func quest_value(k: String) -> int:
	match k:
		'kill': return S.kills
		'lv': return S.lv
		'boss': return S.boss
		'dun': return cleared_count()
	var m = 0
	for it in S.eq.values() + S.bag:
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
	if rw.has('item'):
		var it = make_item(S.lv, rw.item)
		if S.bag.size() < Data.BAG: S.bag.append(it)
		else: S.stone += salv_val(it)
	W.toast('📜 ภารกิจสำเร็จ! รับรางวัลแล้ว', '#7dff9a')
	Sfx.play(600, .6, 'sine', 1200, .1)
	save()
