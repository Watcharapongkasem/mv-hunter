/* ---------- data ---------- */
const ZONES=[
 {n:'โซน A · สนามกีฬา',lv:'Lv 1–5',rect:[400,285,730,425],start:[556,358],types:['monkey','bird','dog','slime'],min:1,max:4,count:22,need:1},
 {n:'โซน D · ลานตึกเรียน',lv:'Lv 5–9',rect:[975,150,1480,455],start:[1000,440],types:['lizard','snake','spider','toad','crab','shroom'],min:5,max:8,count:32,need:4},
 {n:'รังพญาวานร',lv:'บอส Lv 10',rect:[400,285,730,425],start:[450,400],types:[],min:10,max:10,count:0,need:7},
 {n:'ในอาคาร',lv:'',rect:[504,184,1030,488],start:[524,328],types:[],min:1,max:99,count:0,need:99}];
const MT={monkey:{n:'ลิงเนตรแก้ว',hp:42,atk:6,v:52,rg:24,cd:1.3,h:34,fly:0},bird:{n:'นกเงา',hp:30,atk:7,v:68,rg:24,cd:1.1,h:44,fly:1},lizard:{n:'ตัวเงินตัวทองเกราะหิน',hp:90,atk:9,v:34,rg:28,cd:1.7,h:34,fly:0},snake:{n:'พญางูหมอก',hp:48,atk:9,v:40,rg:110,cd:1.8,h:36,fly:0},boss:{n:'พญาวานรแก้ว',hp:18000,atk:100,v:36,rg:48,cd:1.6,h:112,fly:0},dog:{n:'หมาป่าเงา',hp:38,atk:7,v:64,rg:24,cd:1.1,h:36,fly:0},slime:{n:'สไลม์หมึก',hp:60,atk:5,v:38,rg:24,cd:1.4,h:34,fly:0},bat:{n:'ค้างคาวแก้ว',hp:30,atk:7,v:70,rg:24,cd:1.0,h:46,fly:1},spider:{n:'แมงมุมใยแก้ว',hp:50,atk:8,v:55,rg:26,cd:1.2,h:30,fly:0},toad:{n:'คางคกพิษ',hp:55,atk:9,v:36,rg:105,cd:1.9,h:33,fly:0},shroom:{n:'เห็ดพิษ',hp:60,atk:8,v:30,rg:95,cd:1.8,h:48,fly:0},crab:{n:'ปูเกราะทะเล',hp:95,atk:9,v:34,rg:28,cd:1.7,h:36,fly:0},ghost:{n:'ผีกระดาษข้อสอบ',hp:40,atk:9,v:44,rg:100,cd:1.8,h:48,fly:1},golem:{n:'โกเลมโต๊ะเรียน',hp:100,atk:10,v:30,rg:28,cd:1.8,h:46,fly:0},eye:{n:'เนตรแก้วลอย',hp:38,atk:9,v:42,rg:115,cd:1.7,h:52,fly:1},knight:{n:'อัศวินหุ่นแก้ว',hp:85,atk:10,v:42,rg:30,cd:1.5,h:56,fly:0},imp:{n:'ภูตเพลิง',hp:42,atk:9,v:66,rg:24,cd:1.0,h:45,fly:0}};
const RAR=[{n:'ธรรมดา',c:'#e8eef7',m:1,a:0},{n:'หายาก',c:'#4db2ff',m:1.25,a:1},{n:'ล้ำค่า',c:'#ffd83d',m:1.6,a:2},{n:'ตำนาน',c:'#ff8a1f',m:2.2,a:3}];
const SLOT={w:{n:'ดาบ',ic:'🗡️',stat:'atk',names:['ดาบไม้พละ','กระบี่เหล็ก','ดาบเนตรแก้ว','ดาบมหาวชิระ']},a:{n:'เกราะ',ic:'🥋',stat:'hp',names:['เสื้อพละ','เกราะผ้ายันต์','เกราะเกล็ดหิน','อาภรณ์แก้วคราม']},r:{n:'แหวน',ic:'💍',stat:'crit',names:['แหวนยางรัด','แหวนทองแดง','แหวนตาแมว','แหวนจ่าฝูง']}};
const AFF={atk:'พลังโจมตี',hp:'พลังชีวิต',crit:'คริติคอล %',spd:'ความเร็วตี %',leech:'ดูดเลือด %'};
const SKILLS=[
 {ic:'🌀',n:'ฟันวงกลม',cd:5,lv:1,d:l=>`ฟันรอบตัว ดาเมจ ${pct(1.8,l)}%`},
 {ic:'⚡',n:'พุ่งทะลวง',cd:8,lv:3,d:l=>`พุ่งใส่เป้า ดาเมจ ${pct(2.6,l)}% ชะงัก`},
 {ic:'🌠',n:'ดาบแก้วพิรุณ',cd:18,lv:6,d:l=>`ดาบตกใส่ทุกตัวในวงกว้าง ${pct(3.8,l)}%`},
 {ic:'🔥',n:'คลื่นดาบเพลิง',cd:7,lv:10,d:l=>`คลื่นทะลุแนวตรง ${pct(3.2,l)}%`},
 {ic:'❄️',n:'วงน้ำแข็ง',cd:14,lv:14,d:l=>`แช่แข็ง ${(2+l*.15).toFixed(1)} วิ ดาเมจ ${pct(1.6,l)}% (บอสไม่ติดแข็ง)`},
 {ic:'🛡️',n:'เกราะแก้ว',cd:22,lv:18,d:l=>`ฟื้นเลือด ${18+l*2}% และลดดาเมจ 60% นาน 6 วิ`},
 {ic:'💢',n:'คำรามนักสู้',cd:25,lv:22,d:l=>`โจมตี +${35+l*5}% ตีเร็วขึ้น นาน 9 วิ`},
 {ic:'👥',n:'ดาบเงา',cd:20,lv:28,d:l=>`วาร์ปฟัน 8 ครั้ง ครั้งละ ${pct(1.7,l)}%`}];
const SKMAX=10;
const skl=i=>S.sk[i]||1, boost=l=>1+.12*(l-1), pct=(m,l)=>Math.round(m*boost(l)*100);
const skPts=()=>S.lv-1-Object.values(S.sk).reduce((a,l)=>a+l-1,0);
const QUEST=[['kill',10,'ปราบอสูร 10 ตัว',{gold:150,stone:5}],['lv',3,'ถึง Lv 3 (ปลดพุ่งทะลวง)',{gold:100,pot:5}],['plus',3,'ตีบวกของชิ้นใดก็ได้ถึง +3',{stone:10}],['lv',5,'ถึง Lv 5',{gold:300,item:2}],['kill',80,'ปราบอสูรรวม 80 ตัว',{stone:15,pot:5}],['lv',7,'ถึง Lv 7 (เปิดรังบอส)',{gold:500,item:2}],['boss',1,'ปราบพญาวานรแก้ว',{gold:2000,item:3,stone:50}],['dun',1,'พิชิตอาคาร 1 (ดูที่แผนที่)',{tk:10,stone:30}],['dun',3,'พิชิตอาคารให้ได้ 3 หลัง',{tk:20,item:3}],['lv',20,'เก็บเวลถึง Lv 20',{item:3,tk:10}],['dun',5,'พิชิตอาคารครบ 5 หลัง',{tk:30,stone:100}],['lv',40,'เก็บเวลถึง Lv 40',{tk:50,item:3}]];
let S,H,M=[],DR=[],FX=[],PR=[],zone=0,T=0,shake=0,joy=null,paused=false,boss=null,deadT=0,sheetTab=null,selItem=null;
const fresh=()=>({lv:1,xp:0,pts:0,str:0,vit:0,agi:0,gold:100,stone:3,pot:10,eq:{w:{id:1,s:'w',r:0,lv:1,plus:0,af:[]},a:null,r:null},bag:[],uid:2,kills:0,boss:0,q:0,auto:true,salv:false,zone:0,wins:0,tk:10,pets:{},pet:null,pity:0,dun:{},sk:{},slots:[0,1,2,3]});
const BAG=100;
function loadSave(){const s=load();return s?Object.assign(fresh(),s):fresh()}
function save(){try{localStorage.setItem('mvsk4',JSON.stringify(S))}catch(e){}}
function load(){try{return JSON.parse(localStorage.getItem('mvsk4'))}catch(e){return null}}
const need=l=>Math.round(l<=10?60*Math.pow(l,2.4):60*Math.pow(10,2.4)*Math.pow(l/10,1.7));
const base=it=>{const k=RAR[it.r].m*(1+.12*it.plus);return it.s=='w'?Math.round((8+it.lv*3.2)*k):it.s=='a'?Math.round((30+it.lv*14)*k):Math.round((3+it.lv*.5)*k)};
/* armour defence; the share of damage it blocks is measured against the hero's level */
const armorDef=it=>Math.round(base(it)*.3);
const reduction=def=>Math.min(.75,def/(def+80+S.lv*8));
function stats(){let atk=10+S.lv*3+S.str*3,hp=120+S.lv*22+S.vit*24,crit=5+S.agi*.8,spd=S.agi*2,leech=0,def=0;
 for(const k in S.eq){const it=S.eq[k];if(!it)continue;if(k=='w')atk+=base(it);if(k=='a'){hp+=base(it);def+=armorDef(it)}if(k=='r')crit+=base(it);for(const[a,v]of it.af){if(a=='atk')atk+=v;if(a=='hp')hp+=v;if(a=='crit')crit+=v;if(a=='spd')spd+=v;if(a=='leech')leech+=v}}
 def+=S.vit*.6;
 if(S.pet){const l=petLv(S.pet);if(S.pet=='dog')atk*=1+l*.08;if(S.pet=='cat'){crit+=l*4;leech+=l*.6}}
 if(H&&H.rage>0){atk*=1+H.rageAtk;spd+=40}
 return{atk:Math.round(atk),hp:Math.round(hp),crit:Math.min(75,Math.round(crit)),spd:Math.min(100,Math.round(spd)),leech,def:Math.round(def)}}
const power=it=>base(it)*(it.s=='a'?.15:it.s=='r'?1.6:1)+it.af.reduce((s,[a,v])=>s+v*{atk:1,hp:.15,crit:1.6,spd:1,leech:3}[a],0);
function makeItem(lv,r){if(r==null){const x=Math.random();r=x<.62?0:x<.89?1:x<.98?2:3}const s=pick(['w','w','a','a','r']),keys=Object.keys(AFF).sort(()=>Math.random()-.5).slice(0,RAR[r].a);
 return{id:S.uid++,s,r,lv,plus:0,af:keys.map(a=>[a,Math.max(1,Math.round({atk:2+lv*.9,hp:10+lv*6,crit:2+lv*.3,spd:4+lv*.6,leech:1+lv*.25}[a]*rnd(.7,1.2)))])}}
const iname=it=>(GNAMES[it.s]?GNAMES[it.s][it.r][variant(it)]:SLOT[it.s].names[it.r])+(it.plus?' +'+it.plus:'');
