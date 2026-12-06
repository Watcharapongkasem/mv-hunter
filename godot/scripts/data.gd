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
	{n='โซน A · สนามกีฬา', lv='Lv 1–5', rect=[165,110,585,245], map=[400,285,730,425], start=[373,225], types=['monkey','bird','dog','slime'], min=1, max=4, count=22, need=1},
	{n='โซน D · ลานตึกเรียน', lv='Lv 5–9', rect=[150,100,450,320], map=[975,150,1480,455], start=[310,210], types=['lizard','snake','spider','toad','crab','shroom'], min=5, max=8, count=32, need=4},
	{n='รังพญาวานร', lv='บอส Lv 10', rect=[150,190,540,330], map=[400,285,730,425], start=[300,265], types=[], min=10, max=10, count=0, need=7},
	{n='ในอาคาร', lv='', rect=[504,184,1030,488], start=[524,328], types=[], min=1, max=99, count=0, need=99},
	{n='ตลาดสวัสดิการ', lv='ปลอดภัย', rect=[60,190,600,360], map=[800,256,872,308], start=[336,250], types=[], min=1, max=1, count=0, need=1},
	# after Lv 40: the plaza again, but the monsters grow with the party level and hit much harder (hp x3, attack x3)
	{n='ลานอเวจี', lv='Lv 40+ · มอนโตตามเลเวล', rect=[40,255,640,360], start=[336,310], types=['knight','imp','golem','ghost','eye','spider'], min=40, max=99, count=24, need=40,
		mul=[3.0, 3.0], elite=.15, ab=true},
	# outside the school (the school map has a gate for each): the hill over the lake and the beach with the mermaid statue
	{n='เขาตังกวน', lv='Lv 12–18 · นอกโรงเรียน', rect=[40,175,640,360], start=[330,260], types=['monkey','bat','snake','spider','dog','bird'], min=12, max=18, count=26, need=10,
		mul=[2.0, 1.5], out=true},
	{n='หาดนางเงือก (สมิหลา)', lv='Lv 19–27 · นอกโรงเรียน', rect=[40,175,640,360], start=[330,290], types=['crab','slime','toad','ghost','eye','shroom'], min=19, max=27, count=26, need=18,
		mul=[2.2, 1.7], out=true},
]
const ABYSS := 5 # index in ZONES
const TANGKUAN := 6
const MERMAID := 7
## a boss that walks the grounds of a zone (ZONES index -> spec); a new one comes 90 s after it falls.
## type = which monster it is drawn as, hp/atk are set outright, minion = the pair it calls every 16 s
const ZBOSS := {
	1: {n='จอมเกราะหินแห่งลานตึก', type='stonelizard', g=0, lv=12, hp=9000, atk=70.0, minion='crab', mlv=8},
	5: {n='จอมพลอเวจี', type='abyssknight', g=0, lv=45, hp=140000, atk=1500.0, minion='imp', mlv=44},
	6: {n='พญาลิงเขาตังกวน', type='kingmonkey', g=0, lv=16, hp=30000, atk=300.0, minion='bat', mlv=14},
	7: {n='นางเงือกพิโรธ', type='nangngueak', g=0, lv=25, hp=70000, atk=520.0, minion='slime', mlv=24},
}

# ---------- painted scenes: a zone with its own picture instead of the drawn school map ----------
## zone index -> {img, scale (world units per picture pixel), px (picture size), block (rects in picture pixels nobody can walk into)}
## The picture sits at the top-left corner of the world; the walkable grid is built from "block" (see Nav.scene_grid).
const SCENE_A := {
	img = 'res://art/scene/zone_a.jpg', scale = 0.5, px = Vector2(1344, 756),
	block = [
		[0, 0, 1344, 95], [585, 0, 330, 140], [0, 0, 62, 756], [1295, 0, 49, 756], # trees, fence and the stand along the top and the sides
		[0, 590, 310, 166], [160, 455, 90, 110], # gym corner and the planter on the left
		[385, 515, 380, 200], [893, 540, 222, 185], # the two Thai buildings
		[1120, 560, 180, 196], [0, 725, 1344, 31], # bike rack, bottom edge
		[1230, 130, 70, 150], # hedge on the right
	]}
## zone D: a stone plaza between the school buildings. "poly" = slanted blocked shapes (picture pixels)
const SCENE_D := {
	img = 'res://art/scene/zone_d.jpg', scale = 0.5, px = Vector2(1344, 756),
	block = [],
	poly = [
		[[0,0],[740,0],[740,95],[620,175],[490,265],[380,320],[290,385],[290,440],[300,520],[330,600],[335,756],[0,756]], # the long school building and the left side
		[[335,756],[380,640],[445,598],[625,690],[650,756]], # small house at the bottom
		[[740,0],[1344,0],[1344,330],[1300,330],[1200,350],[1100,330],[1040,300],[1010,260],[960,220],[900,200],[840,185],[740,130]], # top building and the cottage garden
		[[1344,330],[1100,330],[940,420],[850,490],[860,560],[960,650],[1060,725],[1344,756]], # the big hall
		[[585,285],[720,215],[820,260],[740,290],[640,300]], # flower bed with benches
		[[310,430],[400,385],[470,350],[490,375],[380,450],[330,470]], # hedges and benches on the left
		[[905,330],[950,320],[1040,380],[1000,395],[930,370]], # grass patch on the right
		[[545,555],[590,545],[660,585],[620,605],[560,590]], # small bed at the bottom
	]}
## the boss lair: the ruined field at dusk, the rune circle in the middle is where the boss stands
const SCENE_B := {
	img = 'res://art/scene/zone_boss.jpg', scale = 0.5, px = Vector2(1344, 756),
	block = [[1270, 0, 74, 756], [0, 725, 1344, 31]],
	poly = [
		[[0,0],[1344,0],[1344,330],[1100,340],[900,330],[700,335],[500,340],[300,350],[150,380],[0,400]], # sky, stands, scoreboard and the school
		[[0,330],[130,360],[130,640],[0,756]], # left goal post and crystals
		[[0,640],[200,640],[440,670],[440,756],[0,756]], # vines at the bottom left
		[[1140,540],[1344,500],[1344,680],[1200,680]], # crystals on the right
		[[775,650],[830,585],[890,620],[880,700],[800,700]], # crystals at the bottom
	]}
## the market plaza: the four stalls stand along the top, the merchants in front of them
const SCENE_M := {
	img = 'res://art/scene/zone_market.jpg', scale = 0.5, px = Vector2(1344, 756),
	block = [[0, 0, 1344, 340], [0, 735, 1344, 21], [1320, 0, 24, 756]],
	poly = [
		[[0,340],[70,340],[80,410],[190,450],[190,560],[110,600],[0,615]], # crates and the bush on the left
		[[1160,420],[1280,380],[1344,370],[1344,600],[1250,590],[1170,520]], # fountain, sign and bench on the right
	]}
## the Abyss: the plaza corrupted at dusk. Only the wide stone floor in front is walkable
const SCENE_ABYSS := {
	img = 'res://art/scene/zone_abyss.jpg', scale = 0.5, px = Vector2(1344, 756),
	block = [[0, 0, 8, 756], [1336, 0, 8, 756], [0, 748, 1344, 8]],
	poly = [[[0,0],[1344,0],[1344,679],[1210,600],[1052,536],[964,505],[895,497],[491,497],[403,539],[196,600],[0,679]]]}
## outside the school: no painting yet, so "style" has ProcScene draw them (a jpg at img takes over when one is added)
const SCENE_HILL := {
	img = 'res://art/scene/zone_tangkuan.jpg', style = 'hill', scale = 0.5, px = Vector2(1344, 756),
	block = [
		[0, 0, 1344, 350], [0, 0, 20, 756], [1324, 0, 20, 756], [0, 742, 1344, 14], # the hill and the tree row at its foot, the edges
		[0, 630, 600, 126], [1020, 650, 200, 75], # the thick bushes bottom left, the rock bottom right
		[44, 480, 58, 38], [392, 458, 48, 38], [850, 462, 48, 38], [1046, 362, 40, 28], [1244, 488, 48, 38], # the five big trees
		[440, 448, 124, 58], [1090, 355, 52, 30], [748, 342, 30, 20], # rocks
	]}
const SCENE_BEACH := {
	img = 'res://art/scene/zone_beach.jpg', style = 'beach', scale = 0.5, px = Vector2(1344, 756),
	block = [
		[0, 0, 10, 756], [1334, 0, 10, 756], [0, 748, 1344, 8], # the edges
		[218, 482, 28, 22], [388, 525, 30, 22], [1118, 505, 30, 22], # umbrella poles
		[14, 498, 36, 30], [8, 670, 36, 36], [128, 715, 48, 41], [1300, 488, 36, 30], [1296, 672, 40, 34], [1188, 712, 48, 44], # palms
		[852, 452, 84, 70], # the boat
	],
	poly = [ # the sea down to the wet sand, with the mermaid's rocks in it
		[[0,0],[1344,0],[1344,395],[1190,405],[1074,405],[928,462],[781,480],[586,470],[391,421],[195,402],[0,392]],
	]}
const SCENES := {0: SCENE_A, 1: SCENE_D, 2: SCENE_B, 4: SCENE_M, 5: SCENE_ABYSS, 6: SCENE_HILL, 7: SCENE_BEACH}

## the floors inside the buildings, by theme (Data.DUN[i].theme): one picture each. All coordinates are picture
## pixels: "floor" = where you can walk, start / stairs / boss = where the party enters, the way up and the warden.
const INTERIOR := {
	## a whole floor with a hallway and six rooms (the doorways are the gaps in the floor shapes)
	'office': {img = 'res://art/scene/in_office.jpg', scale = 0.65, px = Vector2(1344, 756),
		floor = [
			[[150,370],[1095,370],[1110,468],[150,458]], # the hallway
			[[150,210],[465,210],[465,277],[347,277],[347,368],[297,368],[297,277],[140,277]], # principal's office
			[[520,185],[850,185],[850,277],[703,277],[703,368],[640,368],[640,277],[520,277]], # teachers' room
			[[880,165],[1150,165],[1150,277],[1020,277],[1020,368],[967,368],[967,277],[880,277]], # records room
			[[385,455],[432,455],[432,578],[385,578]], [[120,575],[480,575],[480,705],[120,705]], # meeting room and its doorway
			[[640,455],[702,455],[702,578],[640,578]], [[540,578],[875,578],[875,708],[540,708]], # storeroom and its doorway
			[[1002,460],[1056,460],[1056,578],[1002,578]], [[880,570],[1290,570],[1290,708],[880,708]], # reception and its doorway
		],
		block = [[190,600,225,85]], # the meeting table; the other furniture is walked past
		start = Vector2(215,415), stairs = Vector2(1060,420), boss = Vector2(900,420)},
	'class': {img = 'res://art/scene/in_class.jpg', scale = 0.65, px = Vector2(1344, 756),
		floor = [
			[[115,340],[1130,340],[1140,440],[75,440]], # the hallway
			[[190,145],[495,145],[495,262],[410,262],[410,345],[345,345],[345,262],[190,262]], # classroom
			[[520,150],[830,150],[830,255],[775,255],[775,345],[710,345],[710,255],[520,255]], # art room
			[[850,150],[1170,150],[1170,258],[1090,258],[1090,345],[1010,345],[1010,258],[850,258]], # music room
			[[370,440],[440,440],[440,540],[370,540]], [[150,540],[480,540],[480,675],[120,675]], # computer room
			[[570,440],[640,440],[640,545],[570,545]], [[500,545],[865,545],[865,670],[500,670]], # teachers' lounge
			[[925,440],[990,440],[990,545],[925,545]], [[910,545],[1215,545],[1235,680],[900,680]], # supply room
		],
		start = Vector2(150,395), stairs = Vector2(1105,390), boss = Vector2(900,395)},
	'lib': {img = 'res://art/scene/in_lib.jpg', scale = 0.65, px = Vector2(1344, 756),
		floor = [
			[[150,350],[1110,350],[1130,440],[1070,478],[150,462]], # the hallway
			[[180,150],[500,150],[500,262],[355,262],[355,345],[300,345],[300,262],[200,262]], # reading room
			[[535,110],[820,110],[820,262],[705,262],[705,350],[640,350],[640,262],[535,262]], # rare books vault
			[[880,190],[1100,190],[1100,262],[1050,262],[1050,350],[995,350],[995,262],[880,262]], # map room
			[[282,455],[335,455],[335,540],[282,540]], [[130,545],[465,545],[465,680],[95,680]], # scriptorium
			[[640,455],[712,455],[712,548],[640,548]], [[500,548],[865,548],[865,685],[490,685]], # study nook
			[[1010,455],[1075,455],[1075,548],[1010,548]], [[890,548],[1240,548],[1240,685],[880,685]], # archive
		],
		start = Vector2(215,420), stairs = Vector2(1095,410), boss = Vector2(900,415)},
	'lab': {img = 'res://art/scene/in_lab.jpg', scale = 0.65, px = Vector2(1344, 756),
		floor = [
			[[130,342],[1100,342],[1115,438],[100,455]], # the hallway
			[[245,165],[455,165],[455,250],[365,250],[365,342],[295,342],[295,250],[245,250]], # chemistry lab
			[[540,130],[820,130],[820,248],[708,248],[708,342],[640,342],[640,248],[540,248]], # biology lab
			[[865,135],[1190,135],[1190,248],[1030,248],[1030,342],[968,342],[968,248],[865,248]], # physics lab
			[[275,455],[355,455],[355,545],[275,545]], [[150,545],[470,545],[465,700],[100,700]], # prep room
			[[640,455],[715,455],[715,550],[640,550]], [[520,550],[850,550],[870,700],[480,700]], # greenhouse
			[[995,455],[1075,455],[1075,545],[995,545]], [[890,545],[1260,545],[1280,700],[890,700]], # storeroom
		],
		start = Vector2(190,395), stairs = Vector2(1080,395), boss = Vector2(880,395)},
	'hall': {img = 'res://art/scene/in_hall.jpg', scale = 0.65, px = Vector2(1344, 756),
		floor = [
			[[130,350],[1090,350],[1105,432],[70,455]], # the hallway
			[[190,165],[495,165],[495,240],[355,240],[355,350],[295,350],[295,240],[190,240]], # banquet room
			[[585,195],[770,195],[770,242],[710,242],[710,350],[635,350],[635,242],[585,242]], # theatre
			[[870,110],[1120,110],[1120,240],[1050,240],[1050,350],[990,350],[990,240],[870,240]], # robing room
			[[278,455],[335,455],[335,548],[278,548]], [[115,548],[445,548],[445,685],[100,685]], # trophy room
			[[622,455],[715,455],[715,548],[622,548]], [[495,550],[850,550],[850,690],[480,690]], # meeting room
			[[1010,455],[1065,455],[1065,548],[1010,548]], [[900,548],[1240,548],[1260,690],[895,690]], # kitchen
		],
		block = [[560,590,235,95]], # the long meeting table
		start = Vector2(210,400), stairs = Vector2(1070,395), boss = Vector2(880,400)},
	'tower': {img = 'res://art/scene/in_tower.jpg', scale = 0.65, px = Vector2(1344, 756),
		floor = [
			[[150,350],[1190,350],[1195,412],[110,418]], # the glass causeway
			[[235,195],[470,195],[495,260],[445,295],[365,295],[365,350],[285,350],[285,295],[235,295],[205,255]], # crystal chamber
			[[560,185],[800,185],[820,250],[770,290],[700,290],[700,350],[630,350],[630,290],[580,290],[540,250]], # rune chamber
			[[880,190],[1130,190],[1150,250],[1100,290],[1045,290],[1045,350],[975,350],[975,290],[900,290],[870,250]], # observatory
			[[268,415],[335,415],[335,490],[268,490]], [[160,485],[440,485],[465,540],[450,620],[400,650],[190,650],[125,600]], # library
			[[635,415],[700,415],[700,495],[635,495]], [[530,490],[800,490],[830,545],[810,620],[760,650],[560,650],[510,600]], # mirror chamber
			[[1000,415],[1060,415],[1060,495],[1000,495]], [[915,490],[1190,490],[1230,545],[1210,620],[1160,650],[930,650],[890,600]], # treasure chamber
		],
		start = Vector2(190,385), stairs = Vector2(1170,385), boss = Vector2(900,385)},
}

# ---------- the market: the only safe place, where the merchants stand ----------
const MARKET := 4 # index in ZONES
const MARKET_SPOT := Vector2(836, 276) # where the market is marked on the school map
const NPCS := {
	shop={n='ร้านค้า', ic='🛒', x=115.0, y=178.0},
	forge={n='ช่างตีบวก', ic='⚒️', x=262.0, y=175.0},
	gacha={n='ตู้กาชา', ic='🎰', x=430.0, y=178.0},
	buff={n='ปลุกบัพ', ic='✨', x=565.0, y=175.0},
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
	# only the zone bosses of Khao Tang Kuan and the mermaid beach (Data.ZBOSS): they have their own pictures
	kingmonkey={n='พญาลิงเขาตังกวน',hp=42,atk=6,v=44,rg=48,cd=1.6,h=40,fly=0},
	nangngueak={n='นางเงือกพิโรธ',hp=42,atk=6,v=44,rg=48,cd=1.6,h=44,fly=0},
	stonelizard={n='จอมเกราะหินแห่งลานตึก',hp=42,atk=6,v=36,rg=48,cd=1.6,h=30,fly=0}, # zone D
	abyssknight={n='จอมพลอเวจี',hp=42,atk=6,v=44,rg=48,cd=1.6,h=48,fly=0}, # the Abyss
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
	['lv',40,'เก็บเวลถึง Lv 40 (เปิดลานอเวจี)',{tk=50,item=3}],
	['zboss',1,'ปราบจอมเกราะหินแห่งลานตึก (โซน D)',{tk=10,stone=10,book=10}],
	['kill',1500,'ปราบอสูรรวม 1,500 ตัว',{stone=20,book=15,tk=10}],
	['lv',50,'เก็บเวลถึง Lv 50',{tk=30,item=3,stone=20}],
	['zboss',5,'ปราบจอมบอสโซนต่าง ๆ รวม 5 ตัว',{tk=30,item=3,book=20}],
	['kill',5000,'ปราบอสูรรวม 5,000 ตัว',{stone=40,book=30,tk=30}],
	['lv',60,'เก็บเวลถึง Lv 60',{tk=50,item=3,stone=50}],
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
	eye=[0,-39], knight=[0,-42], imp=[2,-28], kingmonkey=[6,-38], nangngueak=[0,-42], stonelizard=[22,-27], abyssknight=[0,-40]}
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
