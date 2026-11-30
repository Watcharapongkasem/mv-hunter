/* ---------- gacha (in-game coupons only) ---------- */
const PETS={dog:{n:'หมาวิญญาณ',ic:'🐕',t:'พลังโจมตี',stat:'atk',per:8,c:'#ffd98a'},cat:{n:'แมวแก้ว',ic:'🐈',t:'คริติคอลและดูดเลือด',stat:'crit',per:4,c:'#c4a7ff'},owl:{n:'นกฮูกห้องสมุด',ic:'🦉',t:'EXP และเหรียญ',stat:'exp',per:10,c:'#8fe8ff'}};
const petLv=k=>Math.min(10,S.pets[k]||0);
/* gacha gear follows the hardest floor you have cleared, plus a rarity bonus */
const gachaBase=()=>Math.max(S.lv,...DUN.map((d,i)=>{const f=S.dun[i]||0;return f?d.lv+(d.floors==999?f-1:Math.floor((f-1)*.6)):0}));
const GBONUS=[0,1,3,5];
function rollOne(minR){
 S.pity++;let x=Math.random()*100;
 let kind=x<3?'pet':x<9?'g3':x<27?'g2':x<65?'g1':'mat';
 if(S.pity>=30)kind=Math.random()<.35?'pet':'g3';
 if(minR&&(kind=='mat'||kind=='g1'))kind='g2';
 if(kind=='pet'||kind=='g3')S.pity=0;
 if(kind=='pet'){const k=pick(Object.keys(PETS)),had=S.pets[k]||0;if(had>=10){S.stone+=50;return{c:'#ff5ad0',ic:PETS[k].ic,n:'หิน 💠50',s:'สัตว์เลี้ยงเต็มแล้ว',r:4}}S.pets[k]=had+1;if(!S.pet)S.pet=k;return{c:'#ff5ad0',ic:PETS[k].ic,n:PETS[k].n,s:had?'เลเวล '+(had+1):'สัตว์เลี้ยงใหม่!',r:4}}
 if(kind=='mat'){const st=Math.random()<.6,n=st?5+Math.random()*10|0:3;if(st)S.stone+=n;else S.pot+=n;return{c:'#cbd5e1',ic:st?'💠':'🧪',n:(st?'หินตีบวก':'ยาฟื้นพลัง')+' x'+n,s:'วัตถุดิบ',r:0}}
 const r=+kind[1],it=makeItem(gachaBase()+GBONUS[r],r),cur=S.eq[it.s],up=!cur||power(it)>power(cur);S.bag.push(it);return{c:RAR[r].c,ic:`<img src="${gearIcon(it)}" alt="">`,n:iname(it),s:RAR[r].n+' · Lv'+it.lv+(up?' <i>▲ดีกว่า</i>':''),r}}
function pull(n){const price=n==10?9:1;if(S.tk<price)return;if(S.bag.length+n>BAG){toast('กระเป๋าใกล้เต็ม ย่อยของก่อน','#ff9a9a');return}
 S.tk-=price;const res=[];for(let i=0;i<n;i++)res.push(rollOne(n==10&&i==9&&!res.some(a=>a.r>=2)));save();
 const top=Math.max(...res.map(a=>a.r));
 $('card').innerHTML=`<h1>${top>=4?'🌟 สัตว์เลี้ยง!':top==3?'🔥 ตำนาน!':'ผลการสุ่ม'}</h1><div class="pulls ${n==1?'one':''}">${res.map((a,i)=>`<div style="--c:${a.c};animation-delay:${i*.13}s" class="${a.r>=3?'hot':''}"><span>${a.ic}</span><b>${a.n}</b><small>${a.s}</small></div>`).join('')}</div><button onclick="$('modal').style.display='none';openGacha()">ตกลง</button>`;$('modal').style.display='flex';
 res.forEach((a,i)=>setTimeout(()=>sfx(400+a.r*200,.18+a.r*.1,'triangle',700+a.r*350,.08),i*130))}
function openGacha(){sheetTab='gacha';const mine=Object.keys(PETS).filter(k=>S.pets[k]);
 sheet(`<h3>🎰 ตู้กาชาสวัสดิการ</h3><p>มีคูปอง <b>🎟️ ${S.tk}</b> · ได้จากผ่านชั้นในอาคาร บอส และภารกิจ</p>
 <div class="btns"><button class="forge" ${S.tk<1?'disabled':''} onclick="pull(1)">สุ่ม 1 · 🎟️1</button><button class="forge" ${S.tk<9?'disabled':''} onclick="pull(10)">สุ่ม 10 · 🎟️9<br><small>การันตีล้ำค่าขึ้นไป</small></button></div>
 <div class="btns"><button ${S.gold<500?'disabled':''} onclick="S.gold-=500;S.tk++;openGacha();save()">แลกคูปอง 1 ใบ · 🪙500</button></div>
 <div class="stat" style="margin-top:10px">อัตรา: สัตว์เลี้ยง 3% · ตำนาน 6% · ล้ำค่า 18% · หายาก 38% · วัตถุดิบ 35%<br>การันตีตำนานหรือสัตว์เลี้ยงภายใน ${30-S.pity} ครั้ง<br>ของที่ได้ตอนนี้: หายาก Lv${gachaBase()+1} · ล้ำค่า Lv${gachaBase()+3} · ตำนาน Lv${gachaBase()+5}</div>
 <p>สัตว์เลี้ยง (ได้ซ้ำ = เลเวลขึ้น สูงสุด 10)</p>${mine.map(k=>`<div class="item"><span>${PETS[k].ic} ${PETS[k].n} Lv${petLv(k)}<small>${PETS[k].t} เพิ่มขึ้นตามเลเวล · ช่วยโจมตี</small></span><button ${S.pet==k?'disabled':''} onclick="S.pet='${k}';openGacha();save()">${S.pet==k?'ใช้อยู่':'พาไป'}</button></div>`).join('')||'<p>ยังไม่มี ลองสุ่มดู</p>'}`)}
