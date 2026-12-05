class_name Data
## Static game tables, ported 1:1 from js/00-map-data.js, 04-data.js, 07-buildings.js, 08-gacha.js, 14-art-gear.js

const WW := 1540
const WH := 660
const K := 0.54 # character size against the buildings
const CORE := Vector2(556, 358)
const BAG := 100
const SKMAX := 10

# id,name,zone,x,y,w,d,h,type,food
const P_RAW := [
	[1,'อาคาร 1 (อำนวยการ)','B',905,430,180,48,40,'main',2],
	[2,'อาคาร 2','A',708,455,95,42,38,'thai',1],
	[3,'อาคาร 3','D',1110,222,235,30,36,'long',1],
	[4,'อาคาร 4 (ภาษา)','D',1088,148,220,30,34,'long',1],
	[5,'อาคาร 5','A',586,482,112,44,48,'long',1],
	[6,'อาคาร 6','D',1132,288,225,36,50,'long',1],
	[7,'อาคาร 7 + โรงอาหาร 2','C',718,205,232,46,84,'tall',5],
	[8,'อาคาร 8 (วิทยาศาสตร์)','F',138,340,112,44,58,'tall',2],
	[9,'หอสมุดเนตรแก้ว','B',962,318,46,78,58,'tower',3],
	[10,'อนุสาวรีย์แก้ว','B',908,312,30,24,14,'monument',0],
	[11,'อาคารดนตรี','A',432,492,145,60,46,'hall',2],
	[12,'ยิมเนเซียม 1','B',885,228,95,46,30,'hall',2],
	[13,'หอประชุมใหญ่','D',1160,372,208,70,36,'hall',2],
	[14,'ยิมเนเซียม 2 + โรงอาหาร 1','C',893,156,100,46,34,'hall',5],
	[15,'ร้านค้าสวัสดิการ','C',963,176,28,26,20,'house',4],
	[16,'บ้านพักครูและบุคลากร','C',1025,96,85,24,22,'houses',2],
	[17,'อัฒจันทร์กลาง','C',515,240,124,38,18,'stand',1],
	[18,'หอประชุมเล็ก','F',92,402,70,56,40,'hall',2],
	[19,'อาคารการงาน 1','E',1378,382,118,30,22,'long',1],
	[20,'อาคารการงาน 2','E',1348,335,92,24,20,'long',1],
	[21,'อาคารการงาน 3','E',1318,292,62,24,20,'long',1],
	[22,'อาคารการงาน 4','E',1382,274,44,24,20,'long',1],
	[23,'บ้านพักครู','E',1446,288,38,70,20,'houses',2],
	[24,'ยิมเนเซียม 3','E',1308,214,88,84,40,'hall',2],
	[25,'อาคารศูนย์ศิลปะ','D',1220,190,28,30,26,'house',1],
	[26,'สมาคมนักเรียนเก่า','A',405,540,36,26,36,'thai',1],
	[27,'สวนสุขภาพ','A',343,566,70,50,0,'garden',2],
	[28,'สนามตะกร้อ/ฟุตซอล','A',322,500,52,60,0,'court',1],
	[29,'หอพักนักกีฬา','A',350,448,40,24,28,'house',2],
	[30,'สนามฟุตบอล','A',556,358,330,150,0,'field',1],
]
const GATES := [[1,430,600],[2,640,565],[3,1205,462],[4,296,296],[5,232,366]]

static var P: Array = []
static func places() -> Array:
	if P.is_empty():
		for a in P_RAW:
			var p = {id=a[0], name=a[1], zone=a[2], x=float(a[3]), y=float(a[4]), w=float(a[5]), d=float(a[6]), h=float(a[7]), type=a[8], food=a[9]}
			if not (p.type in ['field','court','garden','monument','stand']):
				p.h = round(p.h * 1.5)
			P.append(p)
	return P

const ZONES := [
	{n='โซน A · สนามกีฬา', lv='Lv 1–5', rect=[400,285,730,425], start=[556,358], types=['monkey','bird','dog','slime'], min=1, max=4, count=22, need=1},
	{n='โซน D · ลานตึกเรียน', lv='Lv 5–9', rect=[975,150,1480,455], start=[1000,440], types=['lizard','snake','spider','toad','crab','shroom'], min=5, max=8, count=32, need=4},
	{n='รังพญาวานร', lv='บอส Lv 10', rect=[400,285,730,425], start=[450,400], types=[], min=10, max=10, count=0, need=7},
	{n='ในอาคาร', lv='', rect=[504,184,1030,488], start=[524,328], types=[], min=1, max=99, count=0, need=99},
	{n='ตลาดสวัสดิการ', lv='ปลอดภัย', rect=[800,256,872,308], start=[836,309], types=[], min=1, max=1, count=0, need=1},
]

# ---------- the market: the only safe place, where the merchants stand ----------
const MARKET := 4 # index in ZONES
const MARKET_SPOT := Vector2(836, 276)
const NPCS := {
	shop={n='ร้านค้า', ic='🛒', x=798.0, y=270.0},
	forge={n='ช่างตีบวก', ic='⚒️', x=824.0, y=256.0},
	gacha={n='ตู้กาชา', ic='🎰', x=852.0, y=270.0},
	buff={n='ปลุกบัพ', ic='✨', x=878.0, y=256.0},
}
## the shop sells weapons and outfits, only ธรรมดา and หายาก. Everything else (ล้ำค่า, ตำนาน,
## set pieces, belts, necklaces, rings) has to drop.
const SHOP_SLOTS := ['w', 'a', 'h', 'g', 'f']
const SHOP_PRICE := {w=1.0, a=.8, h=.6, g=.6, f=.6}
const SHOP_LV := [1, 5, 10, 15, 20, 25, 30, 35, 40]
const STONE_PACKS := [[1, 120], [10, 1100]] # [stones, gold]

const MT := {
	monkey={n='ลิงเนตรแก้ว',hp=42,atk=6,v=52,rg=24,cd=1.3,h=34,fly=0},
	bird={n='นกเงา',hp=30,atk=7,v=68,rg=24,cd=1.1,h=44,fly=1},
	lizard={n='ตัวเงินตัวทองเกราะหิน',hp=90,atk=9,v=34,rg=28,cd=1.7,h=34,fly=0},
	snake={n='พญางูหมอก',hp=48,atk=9,v=40,rg=110,cd=1.8,h=36,fly=0},
	boss={n='พญาวานรแก้ว',hp=18000,atk=100,v=36,rg=48,cd=1.6,h=112,fly=0},
	dog={n='หมาป่าเงา',hp=38,atk=7,v=64,rg=24,cd=1.1,h=36,fly=0},
	slime={n='สไลม์หมึก',hp=60,atk=5,v=38,rg=24,cd=1.4,h=34,fly=0},
	bat={n='ค้างคาวแก้ว',hp=30,atk=7,v=70,rg=24,cd=1.0,h=46,fly=1},
	spider={n='แมงมุมใยแก้ว',hp=50,atk=8,v=55,rg=26,cd=1.2,h=30,fly=0},
	toad={n='คางคกพิษ',hp=55,atk=9,v=36,rg=105,cd=1.9,h=33,fly=0},
	shroom={n='เห็ดพิษ',hp=60,atk=8,v=30,rg=95,cd=1.8,h=48,fly=0},
	crab={n='ปูเกราะทะเล',hp=95,atk=9,v=34,rg=28,cd=1.7,h=36,fly=0},
	ghost={n='ผีกระดาษข้อสอบ',hp=40,atk=9,v=44,rg=100,cd=1.8,h=48,fly=1},
	golem={n='โกเลมโต๊ะเรียน',hp=100,atk=10,v=30,rg=28,cd=1.8,h=46,fly=0},
	eye={n='เนตรแก้วลอย',hp=38,atk=9,v=42,rg=115,cd=1.7,h=52,fly=1},
	knight={n='อัศวินหุ่นแก้ว',hp=85,atk=10,v=42,rg=30,cd=1.5,h=56,fly=0},
	imp={n='ภูตเพลิง',hp=42,atk=9,v=66,rg=24,cd=1.0,h=45,fly=0},
}

const RAR := [
	{n='ธรรมดา', c='#e8eef7', m=1.0, a=0},
	{n='หายาก', c='#4db2ff', m=1.25, a=1},
	{n='ล้ำค่า', c='#ffd83d', m=1.6, a=2},
	{n='ตำนาน', c='#ff8a1f', m=2.2, a=3},
]
## equipment slots. stat = what the item's main number adds; names = item name by rarity
const SLOT := {
	w={n='อาวุธ', ic='🗡️', stat='atk'},
	h={n='หมวก', ic='🧢', stat='hp', names=['หมวกแก๊ปโรงเรียน','หมวกเหล็กยาม','หมวกขุนพล','มงกุฎแก้ว']},
	a={n='เกราะ', ic='🥋', stat='hp'},
	g={n='ถุงมือ', ic='🧤', stat='spd', names=['ถุงมือผ้า','ถุงมือหนัง','ถุงมือเหล็กคราม','ถุงมือเทพอสนี']},
	b={n='เข็มขัด', ic='🎗️', stat='hp', names=['เข็มขัดนักเรียน','เข็มขัดหนังหนา','เข็มขัดนักสู้','เข็มขัดราชัน']},
	f={n='รองเท้า', ic='👟', stat='def', names=['รองเท้าผ้าใบ','รองเท้าสตั๊ด','รองเท้าบูทเหล็ก','รองเท้าเหยียบเมฆ']},
	n={n='สร้อยคอ', ic='📿', stat='atk', names=['สร้อยเชือกถัก','สร้อยเงิน','สร้อยเขี้ยวหมาป่า','สร้อยเนตรแก้ว']},
	r={n='แหวน', ic='💍', stat='crit', names=['แหวนยางรัด','แหวนทองแดง','แหวนตาแมว','แหวนจ่าฝูง']},
}
const SLOT_ORDER := ['w', 'h', 'a', 'g', 'b', 'f', 'n', 'r']
## which slot a new item is for (weapons and armour drop more often)
const SLOT_DROP := ['w', 'w', 'a', 'a', 'h', 'g', 'b', 'f', 'n', 'r']
const AFF := {atk='พลังโจมตี', hp='พลังชีวิต', crit='คริติคอล %', spd='ความเร็วตี %', leech='ดูดเลือด %', def='ป้องกัน'}
## random extra lines an item can roll
const AFF_ROLL := ['atk', 'hp', 'crit', 'spd', 'leech']

const SKILLS := [
	{ic='🌀', n='ฟันวงกลม', cd=5, lv=1, mp=12},
	{ic='⚡', n='พุ่งทะลวง', cd=8, lv=3, mp=16},
	{ic='🌠', n='ดาบแก้วพิรุณ', cd=18, lv=6, mp=30},
	{ic='🔥', n='คลื่นดาบเพลิง', cd=7, lv=10, mp=18},
	{ic='❄️', n='วงน้ำแข็ง', cd=14, lv=14, mp=20},
	{ic='🛡️', n='เกราะแก้ว', cd=22, lv=18, mp=22},
	{ic='💢', n='คำรามนักสู้', cd=25, lv=22, mp=24},
	{ic='👥', n='ดาบเงา', cd=20, lv=28, mp=34},
	# buffs unlocked by the class advancements (see TIER_LV)
	{ic='✨', n='บัพขั้น 2', cd=24, lv=20, tier=1, mp=28},
	{ic='✨', n='บัพขั้น 3', cd=30, lv=40, tier=2, mp=36},
]
## mana: every hero has MP_BASE + MP_LV per level, and gets back MP_REGEN + 1.5% of it a second
const MP_BASE := 60
const MP_LV := 4
const MP_REGEN := 2.0
const MPOT := .5 # share of max mana one mana potion gives back
const MPOT_PACK := [5, 150] # [potions, gold]

# ---------- item buffs ----------
## weapons and outfit pieces each carry one buff. Dropped (and gacha) ones roll it at random,
## shop goods roll it when bought, and the buff keeper at the market rerolls it for gold.
## lo..hi is the roll of a ธรรมดา item; every rarity step adds 20%.
## w is the chance weight: mana buffs are kept rare so rolls lean towards combat.
const BUFF_SLOTS := ['w', 'a', 'h', 'g', 'f']
const BUFFS := {
	mregen={w=3, t='ฟื้นมานาเร็วขึ้น %d%%', lo=10, hi=25},
	mmax={w=3, t='มานาสูงสุด +%d%%', lo=10, hi=25},
	mcost={w=3, t='สกิลใช้มานาน้อยลง %d%%', lo=4, hi=10},
	mkill={w=3, t='ฆ่ามอนได้มานาคืน %d', lo=1, hi=3},
	mhit={w=3, t='ตีปกติได้มานาคืน %d', lo=1, hi=2},
	atk={w=10, t='พลังโจมตี +%d%%', lo=4, hi=10},
	hp={w=10, t='พลังชีวิต +%d%%', lo=5, hi=12},
	crit={w=10, t='คริติคอล +%d%%', lo=3, hi=8},
	spd={w=10, t='ความเร็วตี +%d%%', lo=5, hi=12},
	leech={w=10, t='ดูดเลือด +%d%%', lo=1, hi=3},
	mv={w=10, t='เดินเร็ว +%d%%', lo=4, hi=10},
	cdr={w=10, t='คูลดาวน์สกิล -%d%%', lo=3, hi=8},
	boss={w=10, t='ดาเมจใส่เอลีทและบอส +%d%%', lo=6, hi=15},
}

const SKILL_RANGE := [44, 118, 100, 112, 60, 110, 88, 108, 110, 110]

# ---------- builds ----------
## books drop from monsters and pay for every upgrade. Each active skill of each class has its
## own book (key "bow:2"); passives use the class tome (key "bow:p"). S.books counts them.
const TRADE := 3 # other books of the same class traded for one you want
## a skill at RUNE_LV can take one "path" (rune), changeable for free
const RUNE_LV := 3
const SUPPORT := [5, 6, 8, 9] # skills that do not hit: they get their own paths
const RUNE_ATK := ['power', 'haste', 'leech', 'stun']
const RUNE_SUP := ['long', 'haste', 'heal']
const RUNES := {
	power={ic='💥', n='ทำลายล้าง', t='ดาเมจ +35% แต่คูลดาวน์ +20%', dmg=1.35, cd=1.2},
	haste={ic='⏱️', n='ว่องไว', t='คูลดาวน์ -30% (สกิลโจมตีดาเมจ -10%)', dmg=.9, cd=.7},
	leech={ic='🩸', n='ดูดชีวิต', t='ฟื้นเลือด 1.5% ต่อศัตรูที่โดน (สูงสุด 15% ต่อครั้ง)', dmg=1.0, cd=1.0},
	stun={ic='🕸️', n='สะกด', t='ศัตรูที่โดนชะงัก 1.2 วิ (ยกเว้นบอส) ดาเมจ -10%', dmg=.9, cd=1.0},
	long={ic='⌛', n='ยาวนาน', t='ผลอยู่นานขึ้น 50%', dmg=1.0, cd=1.0},
	heal={ic='💚', n='ฟื้นฟู', t='ใช้แล้วฟื้นเลือด 12%', dmg=1.0, cd=1.0},
}
## passive skills: each hero equips up to three. v = effect per level
const PASSIVES := {
	might={ic='💪', n='พลังกล้า', t='พลังโจมตี +%s%%', v=4.0},
	tough={ic='🛡️', n='กายแกร่ง', t='พลังชีวิต +%s%%', v=6.0},
	keen={ic='🎯', n='จุดตาย', t='คริติคอล +%s%%', v=3.0},
	swift={ic='🌪️', n='มือไว', t='ความเร็วตี +%s%%', v=6.0},
	vamp={ic='🩸', n='กระหายเลือด', t='ดูดเลือด +%s%%', v=.8},
	focus={ic='🧠', n='สมาธิ', t='คูลดาวน์สกิล -%s%%', v=4.0},
	combo={ic='⚔️', n='เพลงอาวุธ', t='ดาเมจตีปกติ +%s%%', v=9.0},
	arcane={ic='🔮', n='เชี่ยวสกิล', t='ดาเมจสกิล +%s%%', v=7.0},
	hunter={ic='👑', n='นักล่าตัวใหญ่', t='ดาเมจใส่เอลีทและบอส +%s%%', v=8.0},
}
const PMAX := 5
const PSLOT_LV := [1, 10, 25] # hero level that opens each passive slot

## class advancement: level needed for each tier, stat multiplier, and each class's title per tier
const TIER_LV := [1, 20, 40]
const TIER_MUL := [1.0, 1.15, 1.35]
const TIER_COL := ['#ffe45c', '#7ff5ff', '#ff8ad8']
const JTITLE := {
	sword=['นักดาบ', 'อัศวินแก้ว', 'ปรมาจารย์ดาบ'],
	axe=['นักรบขวาน', 'ขุนศึกคลั่ง', 'ราชันขวานพิโรธ'],
	bow=['นักธนู', 'พรานเงา', 'เทพธนูวายุ'],
	mage=['จอมเวท', 'ผู้เรียกอสนี', 'มหาจอมเวทแก้ว'],
}

## buff skills 8 and 9 of each class. Effects (scaled by skill level unless noted):
## atk/hp = fraction more, crit/spd/leech = flat %, regen = fraction of max HP per second,
## aura = damage multiplier per second to everything close, dr = damage taken cut,
## multi = extra targets for basic attacks (not scaled), cdr = extra cooldown speed (not scaled),
## mv = faster walking (not scaled)
const JBUFF := {
	sword=[{ic='🧘', n='จิตดาบ', dur=10, c='#7ff5ff', atk=.15, crit=15},
		{ic='👑', n='ออร่าอัศวิน', dur=12, c='#ffe45c', atk=.1, regen=.03, dr=.25}],
	axe=[{ic='🩸', n='เลือดนักรบ', dur=10, c='#ff4a4a', atk=.1, leech=6},
		{ic='🗿', n='ร่างยักษ์', dur=12, c='#ffb03b', hp=.3, dr=.2, aura=.5}],
	bow=[{ic='🌬️', n='ฝีเท้าลม', dur=10, c='#b6ff6a', spd=40, crit=5, mv=.3},
		{ic='👁️', n='ตาเทพ', dur=10, c='#fff27a', crit=10, multi=2}],
	mage=[{ic='🧠', n='สมาธิเวท', dur=8, c='#c79bff', atk=.1, cdr=1.0},
		{ic='🌀', n='เกราะธาตุ', dur=12, c='#8fe8ff', aura=.6, dr=.3}],
}

## item sets: wearing 2 pieces gives a stat, any 3 pieces a special effect.
## Each building drops its own set (key = its theme), the stadium boss drops 'monkey'.
const SETS := {
	'monkey': {n='พญาวานร', c='#ff8ad8', two={spd=15}, t2='ความเร็วตี +15%', t3='ตีปกติมีโอกาส 20% ตีซ้ำอีกครั้ง'},
	'office': {n='ผู้คุมพัสดุ', c='#d8a66a', two={hp=.15}, t2='พลังชีวิต +15%', t3='ฆ่ามอนแต่ละตัวฟื้นเลือด 3%'},
	'class': {n='ราชานกเงา', c='#4db2ff', two={crit=8}, t2='คริติคอล +8%', t3='ตีคริติคอลลดคูลดาวน์ทุกสกิล 0.3 วิ'},
	'lib': {n='เฝ้าตำรา', c='#c8a57c', two={cd=.1}, t2='คูลดาวน์สกิล -10%', t3='ใช้สกิลแล้ว 30% ฟาดสายฟ้าใส่เป้า 250%'},
	'lab': {n='กลายพันธุ์', c='#3fd8a0', two={def=25}, t2='ป้องกัน +25', t3='เลือดต่ำกว่า 30% ได้โล่ + ฟื้นเลือด 30% (ทุก 40 วิ)'},
	'hall': {n='ราชครู', c='#ff6a4a', two={atk=.12}, t2='พลังโจมตี +12%', t3='ฆ่ามอนแล้วศพระเบิดใส่รอบข้าง 120%'},
	'tower': {n='ผู้พิทักษ์หอคอย', c='#8f7be0', two={leech=3}, t2='ดูดเลือด +3%', t3='ดาเมจใส่บอสและมอนเอลีท +35%'},
}
## each class has its own 8 skills: same slot, unlock level and cooldown, own name, look and behaviour
const JSKILL := {
	sword=[['🌀','ฟันวงกลม'],['⚡','พุ่งทะลวง'],['🌠','ดาบแก้วพิรุณ'],['🔥','คลื่นดาบเพลิง'],['❄️','วงน้ำแข็ง'],['🛡️','เกราะแก้ว'],['💢','คำรามนักสู้'],['👥','ดาบเงา']],
	axe=[['🌪️','พายุขวาน'],['💥','กระโดดทุบ'],['🪨','แผ่นดินแยก'],['🔥','ขวานเพลิงบิน'],['❄️','ทุบน้ำแข็ง'],['🛡️','กายเหล็ก'],['😡','คลั่งศึก'],['⚒️','ทุบรัวพิฆาต']],
	bow=[['🎯','ยิงกระจาย'],['➹','ธนูทะลวง'],['🌧️','ฝนธนู'],['🔥','ธนูเพลิง'],['❄️','ธนูเยือกแข็ง'],['🍃','ลมคุ้มกัน'],['🦅','ตาเหยี่ยว'],['🏹','ยิงรัว']],
	mage=[['💫','วงเวทระเบิด'],['⚡','สายฟ้าฟาด'],['☄️','อุกกาบาต'],['🔥','ลำแสงเพลิง'],['❄️','พายุหิมะ'],['🔮','โล่มานา'],['✨','เวทล้นพลัง'],['🌩️','สายฟ้าลูกโซ่']],
} # skills 8 and 9 take their icon and name from JBUFF
## colour of each class's skill effects
const JCOL := {sword='#7ff5ff', axe='#ffb03b', bow='#b6ff6a', mage='#c79bff'}

const QUEST := [
	['kill',10,'ปราบอสูร 10 ตัว',{gold=150,stone=3,book=3}],
	['lv',3,'ถึง Lv 3 (ปลดพุ่งทะลวง)',{gold=100,pot=5}],
	['plus',3,'ตีบวกถึง +3 (ช่างตีบวกที่ตลาด)',{stone=5}],
	['lv',5,'ถึง Lv 5',{gold=300,item=2,book=3}],
	['kill',80,'ปราบอสูรรวม 80 ตัว',{stone=8,pot=5,book=5}],
	['lv',7,'ถึง Lv 7 (เปิดรังบอส)',{gold=500,item=2}],
	['boss',1,'ปราบพญาวานรแก้ว',{gold=2000,item=3,stone=10,book=10}],
	['dun',1,'พิชิตอาคาร 1 (ดูที่แผนที่)',{tk=10,stone=10,book=10}],
	['dun',3,'พิชิตอาคารให้ได้ 3 หลัง',{tk=20,item=3,book=15}],
	['lv',20,'เก็บเวลถึง Lv 20',{item=3,tk=10,book=15}],
	['dun',5,'พิชิตอาคารครบ 5 หลัง',{tk=30,stone=30,book=30}],
	['lv',40,'เก็บเวลถึง Lv 40',{tk=50,item=3}],
]

const DUN := [
	{b=1, n='อาคาร 1', floors=3, lv=10, theme='office', types=['slime','ghost','dog'], boss='golem', bn='ผู้คุมห้องพัสดุ'},
	{b=3, n='อาคาร 3', floors=4, lv=13, theme='class', types=['golem','bat','ghost'], boss='bat', bn='ราชานกเงา'},
	{b=9, n='หอสมุดเนตรแก้ว', floors=4, lv=16, theme='lib', types=['ghost','eye','spider','snake'], boss='snake', bn='พญางูเฝ้าตำรา'},
	{b=6, n='อาคาร 6', floors=5, lv=20, theme='lab', types=['slime','shroom','toad','eye'], boss='crab', bn='เกราะหินกลายพันธุ์'},
	{b=7, n='อาคาร 7', floors=6, lv=25, theme='hall', types=['imp','knight','bat','monkey'], boss='monkey', bn='ราชครูวานร'},
	{b=7, n='หอคอยแก้วไร้สิ้นสุด', floors=999, lv=31, theme='tower', types=['knight','eye','imp','golem','ghost'], boss='knight', bn='ผู้พิทักษ์หอคอย'},
]
const IN_RECT := Rect2(496, 160, 544, 336)
const THEME := {
	'office': ['#d8c3a0','#cdb48e','#7a5a44','#8a5a33'], 'class': ['#c9dbe8','#b9cfdf','#4a6c8f','#b57a3f'],
	'lib': ['#c8a57c','#bb966c','#5b3d2b','#6e3f22'], 'lab': ['#cfe5da','#bdd9cc','#3f7566','#e8eef2'],
	'hall': ['#d9c4cf','#ccb2c0','#6b3f5c','#a8463c'], 'tower': ['#4a4278','#403868','#8f7be0','#6ff0ff'],
}

const PETS := {
	dog={n='หมาวิญญาณ', ic='🐕', t='พลังโจมตี', c='#ffd98a'},
	cat={n='แมวแก้ว', ic='🐈', t='คริติคอลและดูดเลือด', c='#c4a7ff'},
	owl={n='นกฮูกห้องสมุด', ic='🦉', t='EXP และเหรียญ', c='#8fe8ff'},
}
const GBONUS := [0, 1, 3, 5]
const RATE := [100,100,100,80,70,60,50,40,35,30]

const GNAMES := {
	a=[['เสื้อพละ','เกราะสนามกีฬา','เสื้อคลุมกันฝน'],['เกราะผ้ายันต์','เกราะเหล็กคราม','ชุดนินจาราตรี'],['ชุดจอมยุทธ์มรกต','เกราะทองขุนศึก','อาภรณ์อำพัน'],['ชุดเทพแก้วคราม','เกราะเพลิงครุฑ','อาภรณ์ราชันม่วง']],
}

## classes: the weapon the hero draws, stat multipliers and basic attack range
const JOBS := {
	sword={n='นักดาบ', ic='⚔️', atk=1.0, hp=1.0, spd=0, crit=0, def=0, reach=0, t='สมดุล ตีระยะประชิด'},
	axe={n='นักรบขวาน', ic='🪓', atk=1.12, hp=1.25, spd=-15, crit=0, def=12, reach=0, t='เลือดหนา ตีแรง แต่ตีช้า'},
	bow={n='นักธนู', ic='🏹', atk=.9, hp=.85, spd=20, crit=8, def=0, reach=92, t='ยิงไกล ตีเร็ว คริติคอลสูง ตัวบาง'},
	mage={n='จอมเวท', ic='🔮', atk=1.22, hp=.8, spd=-10, crit=3, def=0, reach=80, t='เวทระยะไกล ดาเมจสูง ตัวบาง'},
}
const JOB_ORDER := ['sword', 'axe', 'bow', 'mage']
## weapon nouns by class and variant (item id % 3)
const WNOUN := {sword=['ดาบ','กระบี่','ดาบใหญ่'], axe=['ขวาน','ค้อน','ขวานคู่'], bow=['ธนูสั้น','ธนูโค้ง','ธนูยาว'], mage=['คทา','ไม้เท้าจันทร์','คทาผลึก']}
const EPITHET := ['พญานาค', 'อสนี', 'ครุฑ']
## weapon material by item level (one step every 5 levels): [name, body, edge, grip]
const MAT := [
	['ไม้', '#a8743f', '#d9a86a', '#5a3517'],
	['สำริด', '#c07a3a', '#f2c088', '#4a2a14'],
	['เหล็ก', '#8d939c', '#d4d9e0', '#3b2a1f'],
	['เหล็กกล้า', '#aebfd4', '#ffffff', '#1d3a8a'],
	['คราม', '#4aa8ff', '#e2f6ff', '#14213d'],
	['ทองคำ', '#ffd83d', '#fffbe0', '#8a2c0d'],
	['มรกต', '#2fd89a', '#d6fff0', '#14463a'],
	['นิลกาฬ', '#7b4ae0', '#efe3ff', '#16103a'],
]
static func mat(lv) -> int:
	return clampi((int(lv) - 1) / 5, 0, MAT.size() - 1)

## monster look grade by level: 0 plain, 1 small horns, 2 big horns, 3 crown, 4 crown + dark flames
static func mgrade(lv) -> int:
	return 0 if lv < 5 else 1 if lv < 10 else 2 if lv < 18 else 3 if lv < 28 else 4
## top of the head per monster type, for horns and crowns
const HEAD := {monkey=[6.5,-23], bird=[7,-33.5], lizard=[14,-15], snake=[9,-26], dog=[11,-23], slime=[0,-23],
	bat=[0,-32.5], spider=[7,-16], toad=[5,-24], shroom=[0,-31], crab=[0,-19], ghost=[0,-43], golem=[.5,-39],
	eye=[0,-39], knight=[0,-42], imp=[2,-28]}
# [body, trim, cape, hair]
const CLOTH := [
	[['#2563eb','#ffd23f','#d6204a','#161017'],['#b91c1c','#f4f4f5','#1f2937','#161017'],['#4b7a3a','#e8d9a0','#33502a','#161017']],
	[['#e9e2cf','#c0262d','#7c2d12','#161017'],['#2f5fa8','#c9d8ee','#16254a','#2a1d14'],['#22222e','#e11d48','#4a0f26','#0d0b10']],
	[['#0f9d77','#ffe08a','#065f46','#0f2a20'],['#e0a622','#fff3c0','#9f1239','#2b1608'],['#c2630f','#ffe9c4','#6b2208','#3a1d0a']],
	[['#14b8e6','#f0fdff','#2438c9','#dff8ff'],['#e8421a','#ffd23f','#ffb020','#ffcf4a'],['#6d28d9','#f5d0fe','#c026d3','#f3e8ff']],
]
const AURA := ['', '#e8f4ff', '#2fc4ff', '#c45bff', '#ffc21a']
const TINT := {
	dog=['#3d3a63','#5a3340','#2b4a55'], slime=['#3b6fe0','#8a3fd0','#12a37a'], bat=['#4b2a6e','#6e2a3a','#25456e'],
	spider=['#2f2440','#4a1f26','#1f3a3a'], toad=['#5e9a2c','#a0642a','#6b4aa0'], shroom=['#d93a4e','#8a4ad0','#e8892a'],
	crab=['#e0592f','#c0356a','#2f7fa8'], ghost=['#eef2ff','#fff2d6','#d9fff4'], golem=['#a0703c','#707a8c','#6b4a3a'],
	eye=['#7c3aed','#0e9aa8','#c0264a'], knight=['#7f93b8','#6a4f9a','#2f8f7a'], imp=['#ff5a2a','#ff2a6a','#ffa51f'],
}

static func tier(p: int) -> int:
	return 4 if p >= 9 else 3 if p >= 7 else 2 if p >= 4 else 1 if p >= 1 else 0

static func hsh(n: float) -> float:
	var v = sin(n * 127.1) * 43758.5453
	return v - floor(v)
