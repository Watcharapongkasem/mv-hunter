/* ---------- inside the school buildings ---------- */
const DUN=[
 {b:1,n:'อาคาร 1',floors:3,lv:10,theme:'office',types:['slime','ghost','dog'],boss:'golem',bn:'ผู้คุมห้องพัสดุ'},
 {b:3,n:'อาคาร 3',floors:4,lv:13,theme:'class',types:['golem','bat','ghost'],boss:'bat',bn:'ราชานกเงา'},
 {b:9,n:'หอสมุดเนตรแก้ว',floors:4,lv:16,theme:'lib',types:['ghost','eye','spider','snake'],boss:'snake',bn:'พญางูเฝ้าตำรา'},
 {b:6,n:'อาคาร 6',floors:5,lv:20,theme:'lab',types:['slime','shroom','toad','eye'],boss:'crab',bn:'เกราะหินกลายพันธุ์'},
 {b:7,n:'อาคาร 7',floors:6,lv:25,theme:'hall',types:['imp','knight','bat','monkey'],boss:'monkey',bn:'ราชครูวานร'},
 {b:7,n:'หอคอยแก้วไร้สิ้นสุด',floors:999,lv:31,theme:'tower',types:['knight','eye','imp','golem','ghost'],boss:'knight',bn:'ผู้พิทักษ์หอคอย'}];
const IN={x:496,y:160,w:544,h:336};
const inside=document.createElement('canvas');inside.width=WW*3/2;inside.height=WH*3/2;
const OUT=SOLID.slice();
let dun=null;
function setGrid(grid){SOLID.set(grid);fields.clear();nearMemo.clear()}
function flood(x,y){MAIN.seen.fill(0);MAIN.cells.length=0;const c=cellOf(x,y);MAIN.seen[c]=1;MAIN.cells.push(c);for(let k=0;k<MAIN.cells.length;k++)around(MAIN.cells[k],n=>{if(!MAIN.seen[n]){MAIN.seen[n]=1;MAIN.cells.push(n)}})}
function outdoors(){if(!dun)return;dun=null;setGrid(OUT);flood(CORE.x,CORE.y)}
function buildFloor(){
 const d=DUN[dun.i],{x,y,w,h}=IN,walls=[],props=[];
 walls.push([x,y,w,16],[x,y+h-8,w,8],[x,y,8,h],[x+w-8,y,8,h]);
 /* corridor in the middle, three rooms on each side */
 for(const wy of [y+128,y+200]){let sx=x+8;for(let i=0;i<3;i++){const door=x+48+i*176+((dun.f*40+i*32+(wy>y+150?48:0))%80);walls.push([sx,wy,door-sx,8]);sx=door+48}walls.push([sx,wy,x+w-8-sx,8])}
 for(const wx of [x+184,x+360]){walls.push([wx,y+16,8,112],[wx,y+208,8,h-216])}
 for(let r=0;r<2;r++)for(let i=0;i<3;i++){const rx=x+40+i*176,ry=y+(r?236:44);
  for(let a=0;a<3;a++)for(let b=0;b<2;b++){if((a+b+i+r+dun.f)%5==0)continue;
   const px=rx+a*40,py=ry+b*40;props.push(d.theme=='lib'?[px-8,py,32,8]:d.theme=='tower'?[px+((a+b)%2)*8,py,8,8]:[px,py,16,8])}}
 const grid=new Uint8Array(GW*GH).fill(1),paint=(r,v)=>{for(let j=r[1]/CS|0;j<(r[1]+r[3])/CS;j++)for(let i=r[0]/CS|0;i<(r[0]+r[2])/CS;i++)grid[j*GW+i]=v};
 paint([x,y,w,h],0);[...walls,...props].forEach(r=>paint(r,1));
 dun.start={x:x+28,y:y+168};dun.stairs={x:x+w-36,y:y+168};setGrid(grid);flood(dun.start.x,dun.start.y);
 drawInside(d,walls,props)}
function drawInside(d,walls,props){
 const g=inside.getContext('2d'),{x,y,w,h}=IN;g.setTransform(1.5,0,0,1.5,0,0);g.fillStyle='#0b1030';g.fillRect(0,0,WW,WH);
 const th={office:['#d8c3a0','#cdb48e','#7a5a44','#8a5a33'],class:['#c9dbe8','#b9cfdf','#4a6c8f','#b57a3f'],lib:['#c8a57c','#bb966c','#5b3d2b','#6e3f22'],lab:['#cfe5da','#bdd9cc','#3f7566','#e8eef2'],hall:['#d9c4cf','#ccb2c0','#6b3f5c','#a8463c'],tower:['#4a4278','#403868','#8f7be0','#6ff0ff']}[d.theme];
 for(let j=0;j<h/16;j++)for(let i=0;i<w/16;i++){g.fillStyle=th[(i+j)%2];g.fillRect(x+i*16,y+j*16,16.4,16.4)}
 g.fillStyle='#b8404044';g.fillRect(x+8,y+152,w-16,32);
 for(let i=0;i<3;i++){g.fillStyle='#1f5c46';g.fillRect(x+52+i*176,y+2,72,11);g.strokeStyle='#8a5a33';g.lineWidth=2;g.strokeRect(x+52+i*176,y+2,72,11);g.fillStyle='#fff9';g.fillRect(x+60+i*176,y+6,34,1);g.fillRect(x+62+i*176,y+9,22,1)}
 for(const[a,b,c,e]of walls){g.fillStyle='#0003';g.fillRect(a+3,b+3,c,e);if(c>0&&e>0){g.fillStyle=th[2];g.fillRect(a,b,c,e);g.fillStyle='#ffffff55';g.fillRect(a,b,c,2)}}
 for(const[a,b,c,e]of props){g.fillStyle='#0003';g.fillRect(a+2,b+3,c,e);g.fillStyle=th[3];g.fillRect(a,b-5,c,e+5);g.fillStyle='#ffffff66';g.fillRect(a,b-5,c,2);
  if(d.theme=='lib')for(let k=0;k<c/4;k++){g.fillStyle=['#d9483b','#3b82d9','#e3b23c','#4caf6d'][k%4];g.fillRect(a+k*4+.5,b,3,7)}
  else if(d.theme=='lab'){g.fillStyle=['#34e0a1','#ff7ab8'][(a/8|0)%2];g.beginPath();g.arc(a+c/2,b-6,2.5,0,7);g.fill()}
  else if(d.theme!='tower'){g.fillStyle='#fff';g.fillRect(a+4,b-4,6,4);g.fillStyle='#334';g.fillRect(a+4,b+e+1,8,3)}}}
function enter(i){const d=DUN[i];if(!unlockedDun(i)){toast('ยังล็อกอยู่');return}
 const best=S.dun[i]||0,f=d.floors==999?best+1:best>=d.floors?1:best+1;
 dun={i,f};zone=3;buildFloor();floorStart();closeSheet();save()}
function floorStart(){
 H.chain=null;
 const d=DUN[dun.i],lv=d.lv+(d.floors==999?dun.f-1:Math.floor((dun.f-1)*.6));M=[];DR=[];PR=[];boss=null;FX=[];
 Object.assign(H,{x:dun.start.x,y:dun.start.y,path:null,chase:null});cam.x=H.x;cam.y=H.y;
 const last=d.floors==999?dun.f%5==0:dun.f==d.floors,n=last?32:Math.min(64,45+dun.f*3);
 for(let i=0;i<n;i++)spawn(pick(d.types),lv,spot(3,100),Math.random()<.06);
 if(last){const m=spawn(d.boss,lv+1,freeNear(IN.x+448,IN.y+72));m.warden=d.bn;m.max=m.hp=Math.round(m.hp*14);m.atk*=1.5;m.slam=3}
 /* buildings are harder than the open grounds */
 const deep=d.floors==999?1+(dun.f-1)*.08:1,hm=(2+1.2*dun.i)*deep,am=(1.7+0.9*dun.i)*deep*.52;for(const m of M){m.hp=m.max=Math.round(m.max*(m.warden?hm:hm*.6));m.atk*=m.warden?am/.52:am}
 toast(`${d.n} ชั้น ${dun.f}${last?' · 👑 '+d.bn:''}`,last?'#ff8ad8':'#fff')}
function floorClear(){
 const d=DUN[dun.i],first=dun.f>(S.dun[dun.i]||0);if(first)S.dun[dun.i]=dun.f;
 const tk=first?(d.floors==999?(dun.f%5==0?5:1):dun.f==d.floors?8:2):(dun.f==d.floors?2:0);
 S.tk+=tk;S.gold+=40*d.lv;S.stone+=3+dun.i;dun.clear=true;toast(`ผ่านชั้น ${dun.f}! ${tk?'🎟️+'+tk+' ':''}ไปที่บันได`,'#7dff9a');sfx(600,.6,'sine',1300,.1);save()}
function nextFloor(){const d=DUN[dun.i];if(dun.f>=d.floors){toast('🏆 พิชิต '+d.n+' แล้ว!','#ffd83d');const i=dun.i;travel(1);openMap();return}dun.f++;dun.clear=false;buildFloor();floorStart()}
const clearedCount=()=>DUN.filter((d,i)=>(S.dun[i]||0)>=d.floors).length;
const unlockedDun=i=>(S.boss>0||S.lv>=10)&&(i==0||(S.dun[i-1]||0)>=DUN[i-1].floors);
