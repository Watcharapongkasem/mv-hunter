/* ---------- combat ---------- */
function dmgMon(m,mult,quiet){if(m.dead)return;const wp=tier(S.eq.w.plus);if(wp>=2)burst(m.x,m.y-14*K,AURA[wp],wp*3,50+wp*20);const s=stats(),cr=Math.random()*100<s.crit,d=Math.round(s.atk*mult*rnd(.9,1.1)*(cr?2:1));m.hp-=d;m.flash=.1;m.aggro=true;
 text(m.x,m.y-(m.type=='boss'?80:28)*K,d+(cr?'!':''),cr?'#ffb52e':'#fff',cr?16:11);burst(m.x,m.y-12*K,cr?'#ffd23f':'#bff6ff',cr?8:3);
 if(s.leech)H.hp=Math.min(s.hp,H.hp+d*s.leech/100);if(!quiet)sfx(cr?420:300,.06,'square',cr?180:140,.025);
 if(m.hp<=0)kill(m)}
function kill(m){m.dead=true;burst(m.x,m.y-12*K,'#7ff5ff',m.type=='boss'?100:16,m.type=='boss'?220:100);S.kills++;
 const isB=m.type=='boss',diff=S.lv-m.lv,xp=Math.round((isB?900:(12+m.lv*7)*(m.elite?4:1)*(dun?1.15:1)*(m.warden?12:1)*(diff>3?.3:1))*(S.pet=='owl'?1+petLv('owl')*.1:1));
 const gold=Math.round((isB?800:(4+m.lv*3)*rnd(.8,1.3)*(m.elite?4:1)*(m.warden?15:1))*(S.pet=='owl'?1+petLv('owl')*.1:1));S.gold+=gold;gain(xp);text(m.x,m.y-40*K,'+'+xp+' EXP','#c9a2ff');
 if(isB){S.boss++;S.tk+=S.boss==1?10:3;boss=null;shake=1;for(let i=0;i<4;i++)drop(m,makeItem(10,i<1?3:2));S.stone+=20;S.wins++;toast('🏆 ชนะพญาวานรแก้ว!','#ffd83d');bossT=45;sfx(500,1.2,'triangle',1500,.12)}
 else if(m.warden){shake=.8;drop(m,makeItem(m.lv,Math.random()<.35?3:2));drop(m,makeItem(m.lv,2));S.stone+=10;sfx(500,1,'triangle',1500,.12)}
 else{if(Math.random()<(m.elite?1:dun?.1:.14))drop(m,makeItem(m.lv,m.elite?(Math.random()<.2?3:Math.random()<.6?2:1):null));if(Math.random()<(m.elite?1:.28)){const n=m.elite?5:1;S.stone+=n;text(m.x,m.y-54*K,'💠+'+n,'#7ff5ff')}if(Math.random()<.08){S.pot++;text(m.x,m.y-66*K,'🧪+1','#ff9ab0')}}}
function drop(m,it){const q=freeNear(m.x+rnd(-26,26),m.y+rnd(-16,16));DR.push({x:q.x,y:q.y,it,t:0});if(it.r>=2){sfx(700,.6,'sine',1500,.1);toast((it.r==3?'🔥 ตำนาน! ':'✨ ล้ำค่า! ')+iname(it),RAR[it.r].c)}}
function pickUp(d){const it=d.it;d.dead=true;const cur=S.eq[it.s];
 if(!cur){S.eq[it.s]=it;toast('สวมใส่ '+iname(it),RAR[it.r].c)}
 else if(it.r<+S.salv&&power(it)<=power(cur)){S.stone+=salvVal(it);text(H.x,H.y-46*K,'ย่อย 💠+'+salvVal(it),'#7ff5ff')}
 else if(S.bag.length>=BAG){S.stone+=salvVal(it);text(H.x,H.y-46*K,'กระเป๋าเต็ม ย่อยแล้ว','#ffb4b4')}
 else{S.bag.push(it);text(H.x,H.y-46*K,iname(it),RAR[it.r].c)}sfx(900,.08,'sine',1300,.04)}
function gain(x){S.xp+=x;while(S.xp>=need(S.lv)){S.xp-=need(S.lv);S.lv++;S.pts+=3;H.hp=stats().hp;ring(H.x,H.y,110,'#ffe45c',.8);burst(H.x,H.y-20*K,'#ffe45c',60,180);text(H.x,H.y-52*K,'LEVEL UP!','#ffe45c',22);sfx(400,.7,'triangle',1300,.12);
 const si=SKILLS.findIndex(k=>k.lv==S.lv);if(si>=0){const sk=SKILLS[si],free=S.slots.indexOf(null);if(!S.slots.includes(si)&&free>=0){S.slots[free]=si;skillBar()}toast('ปลดสกิล '+sk.ic+' '+sk.n+(S.slots.includes(si)?'':' · ใส่ได้ที่เมนูสกิล'),'#ffe45c')}const z=ZONES.find(z=>z.need==S.lv);if(z)toast('🔓 เปิด'+z.n+' แล้ว ดูที่แผนที่','#ffe45c');save()}}
function hurtHero(d){if(deadT>0)return;const s=stats();d=Math.max(1,Math.round(d*(1-reduction(s.def))*(H.shield>0?.4:1)));H.hp-=d;H.flash=.12;text(H.x,H.y-34*K,'-'+d,'#ff7474');
 if(H.hp<=0){H.hp=0;deadT=4;const lost=Math.round(S.gold*.05);S.gold-=lost;toast('พลังหมด! เสีย 🪙'+lost+' กำลังฟื้น','#ff9a9a');sfx(200,.8,'sawtooth',50,.1)}}
function skill(i){const k=SKILLS[i];if(!k||deadT>0||S.lv<k.lv||H.cd[i]>0)return false;const s=stats(),l=skl(i),B=boost(l);
 const near=M.filter(m=>!m.dead).sort((a,b)=>dist(a,H)-dist(b,H)),big=m=>m.type=='boss'||m.warden;
 if(i==0){H.spin=.4;ring(H.x,H.y,46,'#7ff5ff');near.filter(m=>dist(m,H)<(big(m)?60:46)).forEach(m=>dmgMon(m,1.8*B,true));sfx(250,.3,'sawtooth',800,.06)}
 if(i==1){const t=near[0];if(!t||dist(t,H)>120)return false;const from={x:H.x,y:H.y},dx=t.x-H.x,dy=t.y-H.y,n=Math.hypot(dx,dy)||1;const to=freeNear(t.x-dx/n*9,t.y-dy/n*9);H.x=to.x;H.y=to.y;H.face=dx<0?-1:1;FX.push({k:'l',a:[from.x,from.y-14*K],b:[to.x,to.y-14*K],t:.35,c:'#fff27a'});M.filter(m=>!m.dead&&(dist(m,t)<28)).forEach(m=>{m.stun=big(m)?0:1;dmgMon(m,2.6*B,true)});shake=.25;sfx(900,.2,'square',150,.07)}
 if(i==2){const list=near.filter(m=>dist(m,H)<105);if(!list.length)return false;list.forEach((m,j)=>{FX.push({k:'sword',x:m.x,y:m.y,t:.5+j*.03});dmgMon(m,(big(m)?5:3.8)*B,true)});ring(H.x,H.y,105,'#c79bff',.6);shake=.5;sfx(1200,.8,'sawtooth',80,.1)}
 if(i==3){const t=near[0];if(!t||dist(t,H)>120)return false;const n=dist(t,H)||1,ux=(t.x-H.x)/n,uy=(t.y-H.y)/n;H.face=ux<0?-1:1;H.swing=.22;
  M.filter(m=>{const dx=m.x-H.x,dy=m.y-H.y,a=dx*ux+dy*uy,b=Math.abs(dx*uy-dy*ux);return !m.dead&&a>-8&&a<140&&b<(big(m)?34:20)}).forEach(m=>dmgMon(m,3.2*B,true));
  FX.push({k:'wave',x:H.x,y:H.y-6,ux,uy,t:.4});shake=.3;sfx(180,.45,'sawtooth',700,.09)}
 if(i==4){const list=near.filter(m=>dist(m,H)<70);if(!list.length)return false;ring(H.x,H.y,70,'#bff4ff',.6);burst(H.x,H.y-6,'#e8fcff',50,160);list.forEach(m=>{if(!big(m)){m.stun=2+l*.15;m.ice=m.stun}dmgMon(m,1.6*B,true)});sfx(1500,.5,'sine',300,.1)}
 if(i==5){if(H.hp>s.hp*.9&&!near.some(big)&&near.filter(m=>dist(m,H)<60).length<3)return false;H.shield=6;const v=Math.round(s.hp*(.18+l*.02));H.hp=Math.min(s.hp,H.hp+v);text(H.x,H.y-24,'+'+v,'#7dff9a',16);ring(H.x,H.y,30,'#8ff4ff',.6);sfx(350,.6,'sine',900,.1)}
 if(i==6){if(!near[0]||dist(near[0],H)>90)return false;H.rage=9;H.rageAtk=.35+l*.05;ring(H.x,H.y,55,'#ff5a3d',.6);burst(H.x,H.y-8,'#ff7a3d',40,150);shake=.4;sfx(120,.6,'sawtooth',420,.12)}
 if(i==7){if(!near[0]||dist(near[0],H)>110)return false;H.chain={n:8,t:0,m:1.7*B};sfx(600,.3,'square',1200,.07)}
 H.cd[i]=k.cd*(1-.02*(l-1));return true}
function skillEffects(dt){H.shield-=dt;H.rage-=dt;const c=H.chain;if(!c||deadT>0)return;c.t-=dt;if(c.t>0)return;
 const list=M.filter(m=>!m.dead&&dist(m,H)<120);if(!list.length){H.chain=null;return}
 const m=list[c.n%list.length],from={x:H.x,y:H.y},to=freeNear(m.x+(c.n%2?10:-10),m.y+2);H.x=to.x;H.y=to.y;H.face=m.x<H.x?-1:1;H.swing=.12;H.path=null;
 FX.push({k:'l',a:[from.x,from.y-7],b:[to.x,to.y-7],t:.3,c:'#b98cff'});dmgMon(m,c.m,true);sfx(500+c.n*80,.08,'square',200,.05);c.n--;c.t=.11;if(c.n<=0)H.chain=null}
/* auto casting follows the slot order */
function autoSkills(t){if(!t)return;const d=dist(t,H),range=[44,118,100,112,60,110,88,108];
 for(const i of S.slots){if(i==null||H.chain)continue;if(d<range[i])skill(i)}}
function openSkills(){sheetTab='skill';const p=skPts();sheet(`<h3>สกิลนักดาบ</h3><p>แต้มสกิล <b>${p}</b> (ได้ 1 แต้มต่อเลเวล) · ใส่ได้ 4 ท่า ออโต้ใช้ตามช่อง</p>${SKILLS.map((k,i)=>{const open=S.lv>=k.lv,l=skl(i),on=S.slots.includes(i);return`<div class="item" style="opacity:${open?1:.5}"><span>${k.ic} ${k.n} ${open?'Lv'+l:''}<small>${open?k.d(l):'ปลดเมื่อ Lv '+k.lv+' · '+k.d(1)}</small></span><span style="white-space:nowrap">${open?`<button ${p&&l<SKMAX?'':'disabled'} onclick="upSkill(${i})">${l<SKMAX?'อัป':'MAX'}</button> <button style="background:${on?'#12a150':'#8793a8'}" onclick="slot(${i})">${on?'ใส่แล้ว':'ใส่'}</button>`:'🔒'}</span></div>`}).join('')}<div class="btns"><button ${p?'':'disabled'} onclick="autoSkillPts()">อัปอัตโนมัติ (ท่าที่ใส่)</button><button class="red" onclick="S.sk={};openSkills();save()">คืนแต้ม (ฟรี)</button></div>`)}
function upSkill(i){if(skPts()<1||skl(i)>=SKMAX||S.lv<SKILLS[i].lv)return;S.sk[i]=skl(i)+1;sfx(600,.2,'triangle',1200,.08);openSkills();save()}
function autoSkillPts(){for(let g=0;g<200&&skPts()>0;g++){const list=S.slots.filter(i=>i!=null&&S.lv>=SKILLS[i].lv&&skl(i)<SKMAX).sort((a,b)=>skl(a)-skl(b));if(!list.length)break;S.sk[list[0]]=skl(list[0])+1}openSkills();save()}
function slot(i){const at=S.slots.indexOf(i);if(at>=0)S.slots[at]=null;else{const free=S.slots.indexOf(null);if(free<0){toast('ช่องเต็ม แตะ “ใส่แล้ว” เพื่อถอดก่อน','#ffcf8a');return}S.slots[free]=i}skillBar();openSkills();save()}
function skillBar(){$('skills').innerHTML=S.slots.map((i,n)=>i==null?`<button class="sk" onclick="openSkills()" aria-label="ช่องว่าง">＋<s></s></button>`:`<button class="sk" id="sk${i}" onclick="skill(${i})" aria-label="${SKILLS[i].n}">${SKILLS[i].ic}<s></s></button>`).join('')}
function drink(){if(S.pot<1||H.potCd>0||deadT>0)return;const s=stats();if(H.hp>=s.hp)return;S.pot--;H.potCd=3;H.hp=Math.min(s.hp,H.hp+s.hp*.45);text(H.x,H.y-40*K,'ฟื้นพลัง','#7dff9a',14);burst(H.x,H.y-16*K,'#7dff9a',14);sfx(500,.3,'sine',1000,.07)}
let bossT=0;
function update(dt){
 T+=dt;shake=Math.max(0,shake-dt);const s=stats();
 FX.forEach(f=>{f.t-=dt;if(f.k=='t')f.y-=24*dt;if(f.k=='p'){f.x+=f.vx*dt;f.y+=f.vy*dt;f.vy+=110*dt}});FX=FX.filter(f=>f.t>0);
 for(let i=0;i<SKILLS.length;i++)H.cd[i]=Math.max(0,H.cd[i]-dt);H.potCd-=dt;H.wait-=dt;H.swing-=dt;H.spin-=dt;H.flash-=dt;H.moving=false;
 if(deadT>0){deadT-=dt;if(deadT<=0){H.hp=s.hp;if(zone>=2)travel(S.lv>=4?1:0);else{const q=freeNear(...ZONES[zone].start);H.x=q.x;H.y=q.y;M.forEach(m=>m.aggro=false)}}}
 else{
  H.hp=Math.min(s.hp,H.hp+s.hp*.008*dt);
  if(S.auto&&H.hp<s.hp*.4)drink();
  const reach=m=>m.type=='boss'?30:m.warden?26:18;
  let t=M.filter(m=>!m.dead&&!(m.skip>T)).sort((a,b)=>dist(a,H)-dist(b,H))[0];
  if(t&&S.auto&&!(joy&&joy.mag>.15)&&dist(t,H)>reach(t)+6){if(H.chase!==t||dist(t,H)<H.best-4){H.chase=t;H.best=dist(t,H);H.since=T}else if(T-H.since>4&&t.type!='boss'){t.skip=T+8;H.chase=null}}else H.chase=null;
  if(joy&&joy.mag>.15){const v=78*Math.min(1,joy.mag),nx=H.x+joy.x*v*dt,ny=H.y+joy.y*v*dt;if(!solidAt(nx,H.y)&&nx>8&&nx<WW-8)H.x=nx;if(!solidAt(H.x,ny)&&ny>8&&ny<WH-8)H.y=ny;if(Math.abs(joy.x)>.1)H.face=joy.x<0?-1:1;H.moving=true;
   DR.forEach(d=>{if(dist(d,H)<24&&d.t>.4)pickUp(d)});if(dun&&dun.clear&&dist(H,dun.stairs)<14)nextFloor()}
  else if(S.auto){const d=DR.filter(d=>d.t>.5&&dist(d,H)<220).sort((a,b)=>dist(a,H)-dist(b,H))[0];
   if(dun&&dun.clear&&!d){if(nav(H,dun.stairs.x,dun.stairs.y,78,dt)||dist(H,dun.stairs)<14)nextFloor();else H.moving=true}
   else if(d&&(!t||dist(t,H)>reach(t))){if(nav(H,d.x,d.y,78,dt)||dist(d,H)<12)pickUp(d);H.moving=true}
   else if(t&&dist(t,H)>reach(t)){nav(H,t.x,t.y,78,dt);H.moving=true}}
  else DR.forEach(d=>{if(dist(d,H)<24&&d.t>.4)pickUp(d)});
  if(t&&dist(t,H)<=reach(t)+6&&!(joy&&joy.mag>.15)&&H.wait<=0){H.wait=.8/(1+s.spd/100);H.swing=.22;H.face=t.x<H.x?-1:1;dmgMon(t,1);}
  if(S.auto)autoSkills(t);
  skillEffects(dt);
 }
 for(const d of DR){d.t+=dt;if(d.dead||deadT>0)continue;
  if(!d.magnet&&d.t>.6&&(dist(d,H)<34||(S.auto&&d.t>6&&dist(d,H)<260)))d.magnet=true;
  if(d.magnet){const n=dist(d,H)||1,v=Math.min(n,230*dt);d.x+=(H.x-d.x)/n*v;d.y+=(H.y-d.y)/n*v;if(dist(d,H)<8)pickUp(d)}}
 DR=DR.filter(d=>!d.dead&&d.t<90);
 for(const m of M){if(m.dead)continue;const d=MT[m.type],h=dist(m,H);m.ph+=dt*9;m.flash-=dt;m.ice-=dt;m.wait-=dt;m.moving=false;if(m.stun>0){m.stun-=dt;continue}
  if(m.type=='boss'||m.warden){m.call-=dt;if(m.call<=0&&!m.warden){m.call=16;for(let i=0;i<2;i++)spawn('monkey',6,freeNear(m.x+rnd(-70,70),m.y+rnd(-40,40))).aggro=true;toast('พญาวานรเรียกสมุน!','#ff8ad8')}
   m.slam-=dt;if(m.cast){m.cast.t-=dt;if(m.cast.t<=0){ring(m.cast.x,m.cast.y,52,'#ff3b6b',.5);burst(m.cast.x,m.cast.y,'#ff5a8a',40,170);shake=.6;sfx(90,.5,'sawtooth',40,.12);if(dist(H,m.cast)<52)hurtHero(m.atk*2.2);m.cast=null}continue}
   if(m.slam<=0&&h<105){m.slam=6;m.cast={x:H.x,y:H.y,t:1.2};continue}}
  if(h<(m.type=='boss'?400:m.elite?62:44)&&deadT<=0)m.aggro=true;if(deadT>0||h>200&&m.type!='boss')m.aggro=false;
  if(m.aggro){if(h>d.rg*.55){(d.fly&&!dun?walk:nav)(m,H.x,H.y,d.v*.72,dt);m.moving=true}else if(m.wait<=0){m.wait=d.cd;m.face=H.x<m.x?-1:1;m.lunge=.2;if(d.rg>60){PR.push({x:m.x,y:m.y-18*K,d:m.atk})}else hurtHero(m.atk)}}
  else{if(!m.wx||Math.random()<dt*.35){m.wx=m.hx+rnd(-28,28);m.wy=m.hy+rnd(-18,18)}if(!solidAt(m.wx,m.wy)){(d.fly&&!dun?walk:nav)(m,m.wx,m.wy,d.v*.3,dt);m.moving=true}}
  m.lunge-=dt}
 for(const p of PR){const dx=H.x-p.x,dy=H.y-16*K-p.y,n=Math.hypot(dx,dy);if(n<5){p.dead=1;hurtHero(p.d)}else{p.x+=dx/n*130*dt;p.y+=dy/n*130*dt}}PR=PR.filter(p=>!p.dead);
 M=M.filter(m=>!m.dead);
 if(dun&&!dun.clear&&!M.length&&deadT<=0)floorClear();
 petStep(dt);
 if(zone<2&&Math.random()<dt*1.1)populate();
 if(zone==2&&!boss){bossT-=dt;if(bossT<=0&&deadT<=0){boss=spawn('boss',10,{x:620,y:345});toast('👑 พญาวานรแก้วกลับมา!','#ff8ad8');bossT=45}}
 quest()}
function petStep(dt){if(!S.pet)return;const p=H.pet??={x:H.x,y:H.y,face:1,cd:0};p.cd-=dt;if(dist(p,H)>90){p.x=H.x;p.y=H.y}
 const t=M.filter(m=>!m.dead&&dist(m,H)<60).sort((a,b)=>dist(a,p)-dist(b,p))[0];const goal=t||{x:H.x-14*H.face,y:H.y+7};const n=dist(p,goal);
 if(n>(t?12:3))nav(p,goal.x,goal.y,95,dt);
 if(t&&dist(p,t)<22&&p.cd<=0&&deadT<=0){p.cd=1.2;dmgMon(t,.2+petLv(S.pet)*.07,true)}}
function quest(){const q=QUEST[S.q];if(!q)return;const[k,n,,rw]=q,v=k=='kill'?S.kills:k=='lv'?S.lv:k=='boss'?S.boss:k=='dun'?clearedCount():Math.max(0,...[...Object.values(S.eq),...S.bag].filter(Boolean).map(i=>i.plus));
 if(v>=n){S.q++;S.gold+=rw.gold||0;S.stone+=rw.stone||0;S.pot+=rw.pot||0;S.tk+=rw.tk||0;if(rw.item){const it=makeItem(S.lv,rw.item);if(S.bag.length<BAG)S.bag.push(it);else S.stone+=salvVal(it)}toast('📜 ภารกิจสำเร็จ! รับรางวัลแล้ว','#7dff9a');sfx(600,.6,'sine',1200,.1);save()}}
