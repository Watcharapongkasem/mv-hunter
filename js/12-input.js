/* ---------- input ---------- */
const cv=$('c');let cx=cv.getContext('2d');let W=0,Hh=0,dpr=1,cam={x:556,y:358,z:1.7};
function resize(){dpr=Math.min(2,devicePixelRatio||1);W=cv.clientWidth;Hh=cv.clientHeight;cv.width=W*dpr;cv.height=Hh*dpr;cam.z=W<600?2.5:3.2}
addEventListener('resize',resize);
cv.onpointerdown=e=>{closeSheet();cv.setPointerCapture(e.pointerId);joy={id:e.pointerId,ox:e.offsetX,oy:e.offsetY,x:0,y:0,mag:0}};
cv.onpointermove=e=>{if(!joy||e.pointerId!=joy.id)return;const dx=e.offsetX-joy.ox,dy=e.offsetY-joy.oy,n=Math.hypot(dx,dy)||1;joy.x=dx/n;joy.y=dy/n;joy.mag=Math.min(1,n/45)};
cv.onpointerup=cv.onpointercancel=e=>{if(joy&&e.pointerId==joy.id)joy=null};
const keys={};
function keyJoy(){const x=(keys.ArrowRight||keys.d?1:0)-(keys.ArrowLeft||keys.a?1:0),y=(keys.ArrowDown||keys.s?1:0)-(keys.ArrowUp||keys.w?1:0);const n=Math.hypot(x,y);joy=n?{x:x/n,y:y/n,mag:1,key:1}:null}
addEventListener('keydown',e=>{if('1234'.includes(e.key))skill(S.slots[+e.key-1]);else if(e.key=='q')drink();else{keys[e.key]=1;if(/Arrow|^[wasd]$/.test(e.key))keyJoy()}});
addEventListener('keyup',e=>{delete keys[e.key];if(/Arrow|^[wasd]$/.test(e.key))keyJoy()});
$('bagB').onclick=openBag;$('statB').onclick=openStat;$('mapB').onclick=openMap;$('gachaB').onclick=openGacha;
$('auto').onclick=()=>{S.auto=!S.auto;save();hud()};$('pot').onclick=drink;
$('snd').onclick=()=>{mute=!mute;$('snd').textContent=mute?'🔇':'🔊'};
$('skillB').onclick=openSkills;
function hud(){const s=stats();$('lv').textContent=S.lv;$('hpb').style.width=Math.max(0,H.hp/s.hp*100)+'%';$('hpt').textContent=Math.ceil(H.hp)+'/'+s.hp;$('xpb').style.width=S.xp/need(S.lv)*100+'%';$('xpt').textContent='EXP '+Math.floor(S.xp/need(S.lv)*100)+'%';$('gold').textContent=S.gold;$('stone').textContent=S.stone;
 const q=QUEST[S.q];$('quest').textContent=q?'📜 '+q[2]+(q[0]=='kill'?` (${S.kills}/${q[1]})`:''):'📜 ภารกิจครบแล้ว';
 SKILLS.forEach((k,i)=>{const e=$('sk'+i),lock=S.lv<k.lv;if(!e)return;e.style.opacity=lock?.4:1;e.lastElementChild.textContent=lock?'Lv'+k.lv:H.cd[i]>0?Math.ceil(H.cd[i]):'';e.lastElementChild.style.display=lock||H.cd[i]>0?'flex':'none'});$('skillB').textContent=skPts()>0?'สกิล ('+skPts()+')':'สกิล';
 $('pot').innerHTML='🧪<em>'+S.pot+'</em>';$('auto').textContent=S.auto?'ออโต้ ✓':'ออโต้';$('auto').className=S.auto?'on':'';
 $('tk').textContent=S.tk;if(dun){$('quest').textContent=`🏫 ${DUN[dun.i].n} ชั้น ${dun.f}${DUN[dun.i].floors<999?'/'+DUN[dun.i].floors:''} · ${dun.clear?'ขึ้นบันได':'เหลือ '+M.length+' ตัว'}`}$('statB').textContent='ค่าพลัง'+(S.pts?' ('+S.pts+')':'');const better=S.bag.some(i=>S.eq[i.s]&&power(i)>power(S.eq[i.s]));$('bagB').textContent='กระเป๋า'+(better?' ▲':'')}
