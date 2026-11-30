/* ---------- gear looks ---------- */
const GNAMES={w:[['ดาบไม้พละ','พร้าสนาม','ไม้บรรทัดเหล็ก'],['กระบี่เหล็ก','คาตานะคราม','ดาบใหญ่เหล็กกล้า'],['ดาบเนตรแก้ว','ดาบจันทร์ทอง','ปังตอมรกต'],['ดาบมหาวชิระ','ดาบเพลิงพญานาค','ดาบม่วงอสนี']],
 a:[['เสื้อพละ','เกราะสนามกีฬา','เสื้อคลุมกันฝน'],['เกราะผ้ายันต์','เกราะเหล็กคราม','ชุดนินจาราตรี'],['ชุดจอมยุทธ์มรกต','เกราะทองขุนศึก','อาภรณ์อำพัน'],['ชุดเทพแก้วคราม','เกราะเพลิงครุฑ','อาภรณ์ราชันม่วง']]};
const variant=it=>it.id%3;
/* [blade, edge, grip] */
const BLADE=[[['#a8743f','#d9a86a','#5a3517'],['#8d939c','#c9ced6','#6b3f1f'],['#b9c0c9','#f2f4f8','#39404c']],
 [['#aebfd4','#ffffff','#1d3a8a'],['#4aa8ff','#e2f6ff','#14213d'],['#7c93b8','#dbe9ff','#243049']],
 [['#ffd83d','#fffbe0','#8a2c0d'],['#ffb43d','#fff0b0','#3b1d5e'],['#2fd89a','#d6fff0','#14463a']],
 [['#ff9a1f','#fff3c4','#7a1020'],['#ff3d55','#ffd0a0','#2a0f3a'],['#b05bff','#e6f9ff','#16103a']]];
/* [body, trim, cape, hair] */
const CLOTH=[[['#2563eb','#ffd23f','#d6204a','#161017'],['#b91c1c','#f4f4f5','#1f2937','#161017'],['#4b7a3a','#e8d9a0','#33502a','#161017']],
 [['#e9e2cf','#c0262d','#7c2d12','#161017'],['#2f5fa8','#c9d8ee','#16254a','#2a1d14'],['#22222e','#e11d48','#4a0f26','#0d0b10']],
 [['#0f9d77','#ffe08a','#065f46','#0f2a20'],['#e0a622','#fff3c0','#9f1239','#2b1608'],['#c2630f','#ffe9c4','#6b2208','#3a1d0a']],
 [['#14b8e6','#f0fdff','#2438c9','#dff8ff'],['#e8421a','#ffd23f','#ffb020','#ffcf4a'],['#6d28d9','#f5d0fe','#c026d3','#f3e8ff']]];
const AURA=['','#e8f4ff','#2fc4ff','#c45bff','#ffc21a'];
const tier=p=>p>=9?4:p>=7?3:p>=4?2:p>=1?1:0;
const hsh=n=>{const v=Math.sin(n*127.1)*43758.5453;return v-Math.floor(v)};
function star(x,y,r,c){tri([[x-r,y],[x-r*.22,y-r*.22],[x,y-r],[x+r*.22,y-r*.22],[x+r,y],[x+r*.22,y+r*.22],[x,y+r],[x-r*.22,y+r*.22]],c)}
function drawSword(it,t){const v=variant(it),r=it.r,[b,e,g]=BLADE[r][v],p=tier(it.plus),c=AURA[p],len=[22,26,30,33][r]+(v==2?-1:v==1?2:0);
 if(p>=2){for(let i=0;i<=3;i++)glow(8+len*i/3,v==1?-2:0,6+p*1.7+Math.sin(t*7+i)*1.5,c,.2+p*.08)}
 if(p>=3){cx.globalCompositeOperation='lighter';for(let i=0;i<7+p*2;i++){const q=(t*1.6+hsh(i))%1,x=7+len*hsh(i+9),s=(1-q)*(p==4?4.5:3.2);tri([[x-s,0],[x-q*7,(i%2?-1:1)*(3+q*(8+p*2))],[x+s,0]],p==4?(i%3?'#ff8a1faa':'#ffe45caa'):'#b04bffaa')}cx.globalCompositeOperation='source-over'}
 const path=v==0?[[6,-2.6],[len,-2.4-r*.35],[len+7,0],[len,2.4+r*.35],[6,2.6]]:
  v==1?[[6,-2],[len*.55,-4.5],[len,-8],[len+7,-11.5],[len+1,-4],[len*.62,0],[6,2]]:
  [[6,-2.5],[len-9,-4-r*.5],[len-3,-7-r*.6],[len+4,-5],[len+2,4+r*.5],[len-8,4.5],[6,2.5]];
 tri(path,b);
 const mid=v==1?[[7,-.3],[len*.58,-2.3],[len+4,-8.8]]:[[7,0],[len+(v==2?-1:3),v==2?-1.5:0]];line(mid,e,1);
 if(r>=2)for(let i=1;i<=r;i++){const x=9+i*(len-12)/(r+1),y=v==1?-i*1.4:0;tri([[x-2,y],[x,y-2],[x+2,y],[x,y+2]],r==3?'#fff':e)}
 if(r==3){if(v==0){tri([[12,-3],[17,-8],[19,-3]],b);tri([[12,3],[17,8],[19,3]],b)}if(v==1)for(let i=0;i<4;i++)tri([[11+i*6,1-i*1.7],[13+i*6,5-i*1.9],[16+i*6,-.5-i*1.7]],'#ffb020');if(v==2)line([[len-6,-7],[len+8,-9],[len+3,-2],[len+9,2]],'#e6f9ff',1.2)}
 const guard=['#8a5a2b','#cbd5e1','#ffd23f','#ffd23f'][r];line([[4,-4-r],[4,4+r]],guard,2.4);if(r>=2){line([[4,-4-r],[7,-6-r]],guard,1.8);line([[4,4+r],[7,6+r]],guard,1.8)}oval(4,0,1.6,1.6,r?['','#2fc4ff','#ff3b5c','#7ff5ff'][r]:g);
 line([[-3,0],[3,0]],g,3);oval(-4,0,1.7,1.7,guard);
 if(p){const q=(t*.9)%1;star(7+len*q,v==1?-q*9:0,2+p*.7*Math.sin(q*3.14),'#fff')}
 if(p>=2)for(let i=0;i<p*2;i++){const q=(t*(.7+hsh(i)*.6)+hsh(i+3))%1;cx.globalAlpha=1-q;star(6+len*hsh(i+5),(hsh(i+1)-.5)*14-q*12,1.2+p*.35,i%2?'#fff':c);cx.globalAlpha=1}
 if(p==4){const k=Math.floor(t*12);cx.globalCompositeOperation='lighter';for(let j=0;j<2;j++){const pts=[];for(let i=0;i<=5;i++)pts.push([6+len*i/5,(hsh(k+i*3+j*17)-.5)*13+(v==1?-i*1.7:0)]);line(pts,j?'#fff':'#ffe45c',.9)}cx.globalCompositeOperation='source-over'}}
/* body and head of the swordsman; origin at the feet */
function drawBody(a,o){const r=a?a.r:0,v=a?variant(a):0,[body,trim,cape,hair]=a?CLOTH[r][v]:['#cbd5e1','#64748b','#475569','#161017'],t=o.t,p=a?tier(a.plus):0,c=AURA[p],f=o.flash,leg=o.moving?Math.sin(t*13)*4:0,W_=x=>f?'#fff':x,sway=Math.sin(t*6)*2;
 if(p>=2){cx.save();cx.strokeStyle=c;cx.lineWidth=p==4?2:1.4;cx.globalAlpha=.85;cx.beginPath();cx.ellipse(0,0,17+Math.sin(t*5)*2,7,0,0,7);cx.stroke();if(p>=3)for(let i=0;i<8;i++){const g=t*(p==4?1.8:1.1)+i*.785;star(Math.cos(g)*20,Math.sin(g)*8,1.8,i%2?'#fff':c)}cx.restore();glow(0,-17,24+p*4+Math.sin(t*6)*2,c,.18+p*.08)}
 if(p==4){cx.globalCompositeOperation='lighter';const g=cx.createLinearGradient(0,-62,0,0);g.addColorStop(0,'#ffc21a00');g.addColorStop(1,'#ffc21a66');cx.fillStyle=g;cx.fillRect(-15,-62,30,62);cx.globalCompositeOperation='source-over'}
 if(r==3){const w=Math.sin(t*4)*3;cx.globalCompositeOperation='lighter';for(const s of [-1,1])for(let i=0;i<4;i++)tri([[s*3,-18+i],[s*(25-i*3),-34+i*8+w],[s*(15-i*2),-20+i*5]],cape+'bb');cx.globalCompositeOperation='source-over'}
 if(r!=3)tri(v==2&&r?[[-7,-22],[-17-sway,-1],[-8,-3],[1,-1],[-1,-12]]:[[-6,-22],[-14-r*2-sway,-3],[-3,-7]],cape);
 const boot=r>=2?trim:'#0b1024';for(const s of [-1,1]){const x=s*4-s*leg;line([[s*3,-8],[x,0]],W_(r>=2?body:'#17224a'),3.6);line([[x,-1],[x+1.8,0]],boot,3.6)}
 cx.fillStyle=W_(body);cx.beginPath();if(v==2){cx.moveTo(-7,-20);cx.quadraticCurveTo(0,-23,7,-20);cx.lineTo(10,-4);cx.lineTo(-10,-4)}else cx.roundRect(-7-(v==1&&r?1:0),-21,14+(v==1&&r?2:0),15,v==1?3:5);cx.fill();
 if(r==0){if(v==0){line([[-6,-17],[6,-17]],'#fff',1.6);line([[-3,-21],[0,-18],[3,-21]],trim,1.6)}if(v==1){line([[-5,-20],[5,-9]],trim,2.4)}if(v==2){line([[0,-20],[0,-5]],trim,1.4);[-17,-13,-9].forEach(y=>oval(2.5,y,.9,.9,trim))}}
 if(r>0&&v==0){line([[-4,-21],[3,-10]],trim,2);line([[4,-21],[-3,-10]],trim,2)}
 if(r>0&&v==1){tri([[-5,-19],[5,-19],[3,-11],[0,-9],[-3,-11]],trim);oval(0,-15,2,2,r==3?'#7ff5ff':body);for(const s of [-1,1]){oval(s*9,-19,3.5+r*.6,3.5+r*.4,W_(trim));if(r>=2)tri([[s*8,-21],[s*15,-27-r],[s*12,-18]],trim)}}
 if(r>0&&v==2){line([[0,-20],[0,-5]],trim,1.4);line([[-10,-5],[10,-5]],trim,1.8)}
 line([[-7,-10.5],[7,-10.5]],trim,2);if(r>=2)oval(0,-10.5,2.2,2.2,'#7ff5ff');
 oval(0,-28,8.5,8.5,W_('#f1c29a'));cx.fillStyle=hair;cx.beginPath();cx.arc(0,-30,9,3.05,6.35);cx.fill();
 if(r==0){tri([[-8,-31],[-14,-35],[-6,-37]],hair);line([[-8.5,-33],[8.5,-33]],v==2?trim:cape,2);if(v==1){line([[-8,-34],[8,-34]],body,4);line([[4,-33],[13,-32]],body,2.4)}}
 else if(v==0){tri([[-8,-31],[-15,-36],[-7,-37]],hair);tri([[-4,-37],[-2,-44-r],[3,-38]],hair);line([[-8.5,-33],[8.5,-33]],trim,2);if(r>=2){oval(0,-34,2,2,'#7ff5ff');line([[-8,-33],[-16,-28+sway]],cape,2)}}
 else if(v==1){cx.fillStyle=body;cx.beginPath();cx.arc(0,-31,10,3.14,6.28);cx.fill();line([[-10,-31],[10,-31]],trim,2);tri([[-2,-39],[0,-46-r*2],[3,-39]],r>=2?cape:trim);if(r>=2){tri([[-8,-35],[-15,-45],[-4,-39]],trim);tri([[8,-35],[15,-45],[4,-39]],trim)}}
 else{cx.fillStyle=cape;cx.beginPath();cx.arc(-1,-30,11,2.4,6.1);cx.fill();tri([[-8,-37],[-15,-34],[-10,-27]],cape);line([[-3,-24],[8,-24]],r==1?body:trim,3.5);if(r>=2){tri([[-2,-40],[1,-47],[5,-40]],trim)}}
 oval(2,-27.5,1.2,1.7,r==3?'#0bd6ff':'#222');oval(6,-27.5,1.2,1.7,r==3?'#0bd6ff':'#222');
 if(r==3){cx.strokeStyle=trim;cx.lineWidth=1.5;cx.beginPath();cx.ellipse(0,-45+Math.sin(t*3),7,2.4,0,0,7);cx.stroke();glow(0,-45,10,trim,.5)}
 if(p>=2)for(let i=0;i<p*2;i++){const q=(t*(.6+hsh(i)*.5)+hsh(i+7))%1;cx.globalAlpha=1-q;star((hsh(i+2)-.5)*30,-2-q*38,1+p*.35,i%3?c:'#fff');cx.globalAlpha=1}
 else if(p){const q=(t*.8)%1;star(-5+q*10,-20+q*12,Math.sin(q*3.14)*2.5,'#fff')}}
function hero(){const w=S.eq.w,a=S.eq.a,p=tier(w.plus),wc=p>=2?AURA[p]:BLADE[w.r][variant(w)][0];cx.save();cx.translate(H.x,H.y);cx.scale(K,K);oval(0,0,11,4,'#0006');
 cx.strokeStyle='#ffe45c';cx.lineWidth=1.5;cx.beginPath();cx.ellipse(0,0,14,5.5,0,0,7);cx.stroke();
 if(deadT>0){cx.rotate(-1.4);cx.globalAlpha=.7}else if(behind(H))cx.globalAlpha=.6;
 if(H.rage>0)glow(0,-16,34+Math.sin(T*14)*4,'#ff4a1f',.75);if(H.shield>0){cx.strokeStyle='#8ff4ff';cx.lineWidth=2.5;cx.beginPath();cx.ellipse(0,-19,23,28,0,0,7);cx.stroke();glow(0,-19,34,'#6fe8ff',.4)}
 const bob=H.moving?Math.abs(Math.sin(T*13))*3:Math.sin(T*3);cx.translate(0,-bob);cx.scale(H.spin>0?Math.cos(H.spin*32):H.face,1);
 drawBody(a,{t:T,moving:H.moving,flash:H.flash>0});
 const sw=H.swing>0?1-H.swing/.22:0,ang=H.swing>0?-2+sw*3.2:-.75;cx.translate(7,-15);
 if(H.swing>0){const R=24+w.r*3+p*2;cx.save();cx.globalCompositeOperation='lighter';cx.strokeStyle=wc;cx.globalAlpha*=.75;cx.lineWidth=6+p*2.5;cx.beginPath();cx.arc(0,0,R,-2,ang);cx.stroke();cx.strokeStyle='#fff';cx.lineWidth=2;cx.stroke();if(p>=3){cx.strokeStyle=p==4?'#ff6a1f':'#ff5ad0';cx.lineWidth=3;cx.beginPath();cx.arc(0,0,R+8,-1.8,ang);cx.stroke()}cx.restore()}
 cx.rotate(ang);drawSword(w,T);oval(0,0,3,3,'#f1c29a');cx.restore();
 cx.font='500 5px Mitr';cx.textAlign='center';cx.lineWidth=1.5;cx.strokeStyle='#10173a';cx.fillStyle=p>=2?AURA[p]:'#fff';const n='Lv'+S.lv+' นักดาบ'+(w.plus>=4?' ✦+'+w.plus:'');cx.strokeText(n,H.x,H.y+8);cx.fillText(n,H.x,H.y+8)}
