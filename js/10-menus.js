/* ---------- menus ---------- */
const salvVal=it=>[1,3,8,25][it.r]+it.plus*2;
const RATE=[100,100,100,80,70,60,50,40,35,30];
const upCost=it=>({gold:Math.round((30+it.lv*8)*(1+it.plus*.7)),stone:1+Math.floor(it.plus*1.2)});
const find=id=>Object.values(S.eq).find(i=>i&&i.id==id)||S.bag.find(i=>i.id==id);
const isEq=it=>S.eq[it.s]&&S.eq[it.s].id==it.id;
function sheet(h){const e=$('sheet'),y=e.scrollTop;e.innerHTML='<button class="close" onclick="closeSheet()">✕</button>'+h;e.style.display='block';e.scrollTop=y}
function closeSheet(){$('sheet').style.display='none';sheetTab=null}
const stat1=it=>`${AFF[SLOT[it.s].stat]} +${base(it)}${it.s=='a'?` · 🛡️ ป้องกัน +${armorDef(it)}`:''}`;
function cell(it){const cur=S.eq[it.s],up=!isEq(it)&&cur&&power(it)>power(cur);return`<button class="cell" style="border-color:${RAR[it.r].c}" onclick="show(${it.id})"><img src="${gearIcon(it)}" alt="${iname(it)}"><small>Lv${it.lv}${it.plus?' +'+it.plus:''}</small>${up?'<u>▲</u>':''}</button>`}
function openBag(){sheetTab='bag';selItem=null;sheet(`<h3>กระเป๋า ${S.bag.length}/${BAG}</h3><div class="btns" style="margin-top:0"><button class="red" onclick="openPick()">☑️ เลือกย่อยหลายชิ้น</button></div><p>สวมอยู่</p><div class="grid">${Object.keys(SLOT).map(k=>S.eq[k]?cell(S.eq[k]):`<button class="cell">${SLOT[k].ic}<small>ว่าง</small></button>`).join('')}</div><p>ในกระเป๋า (▲ = ดีกว่าที่ใส่)</p><div class="grid">${S.bag.slice().sort((a,b)=>power(b)-power(a)).map(cell).join('')||'<p>ยังไม่มีของ</p>'}</div><div class="btns"><button onclick="salvAll()">ย่อยของขาวและฟ้า</button><button onclick="S.salv=(+S.salv+1)%3;openBag();save()">ย่อยอัตโนมัติ: ${['ปิด','ของขาว','ขาว+ฟ้า'][+S.salv]}</button></div>`)}
