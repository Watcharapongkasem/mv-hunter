/* ---------- pictures for the bag and the forge ---------- */
function withCtx(c,fn){const old=cx;cx=c;try{fn()}finally{cx=old}}
function drawGear(it,t){const p=tier(it.plus);
 if(it.s=='w'){cx.save();cx.rotate(-.75);cx.translate(-17,it.id%3==1?4:0);drawSword(it,t);cx.restore()}
 else if(it.s=='a'){cx.save();cx.translate(0,21);drawBody(it,{t,moving:false});cx.restore()}
 else{const c=['#c9ced6','#d98a4a','#ffd23f','#ffb020'][it.r],gem=[['#64748b','#ef4444','#22c55e'],['#38bdf8','#fb7185','#a3e635'],['#a855f7','#f97316','#06b6d4'],['#fff','#ff2d55','#22d3ee']][it.r][variant(it)];if(p>=2)glow(0,0,22+Math.sin(t*6)*2,AURA[p],.6);cx.strokeStyle=c;cx.lineWidth=3+it.r*.6;cx.beginPath();cx.ellipse(0,5,11,10,0,0,7);cx.stroke();const s=4+it.r*1.3;tri([[-s,-6],[-s*.5,-6-s],[s*.5,-6-s],[s,-6],[0,-1]],gem);line([[-s*.5,-5-s],[s*.5,-5-s]],'#fff',1);if(it.r==3){tri([[-9,-4],[-15,-13],[-5,-8]],c);tri([[9,-4],[15,-13],[5,-8]],c)}for(let i=0;i<p*2;i++){const g=t*1.5+i*6.28/(p*2);star(Math.cos(g)*18,Math.sin(g)*15,1.2+p*.4,AURA[p])}}}
const icons=new Map();
function gearIcon(it){const key=it.s+it.r+variant(it)+tier(it.plus);if(!icons.has(key)){const c=document.createElement('canvas');c.width=c.height=112;const g=c.getContext('2d');withCtx(g,()=>{g.translate(56,56);g.scale(it.s=='a'?1.55:2.2,it.s=='a'?1.55:2.2);drawGear({...it,id:variant(it)},.35)});icons.set(key,c.toDataURL())}return icons.get(key)}
let FA=null,prevOn=false;
function forgePreview(){if(prevOn)return;prevOn=true;const step=()=>{const e=document.getElementById('prev'),it=sheetTab=='item'&&find(selItem);if(!e||!it){prevOn=false;FA=null;return}
 const t=performance.now()/1000,g=e.getContext('2d'),f=FA&&FA.id==it.id?t-FA.t0:99;
 withCtx(g,()=>{g.setTransform(2,0,0,2,0,0);const bg=g.createRadialGradient(160,75,5,160,75,190);bg.addColorStop(0,'#33468f');bg.addColorStop(1,'#0e1433');g.fillStyle=bg;g.fillRect(0,0,320,150);
  const p=tier(it.plus);if(p){g.save();g.translate(160,75);g.rotate(t*.35);g.globalCompositeOperation='lighter';for(let i=0;i<p*3+3;i++){g.rotate(6.283/(p*3+3));tri([[0,0],[170,-9],[170,9]],AURA[p]+'16')}g.restore()}
  const shk=f<1.2&&[.3,.65,1].some(h=>f>h&&f<h+.12)?(Math.random()-.5)*7:f>=1.2&&f<1.7&&!FA.ok?(Math.random()-.5)*12*(1.7-f):0;
  g.save();g.translate(160+shk,it.s=='a'?82:76);const z=it.s=='w'?2.8:it.s=='a'?2:2.7;g.scale(z,z);drawGear(f<1.2?{...it,plus:FA.from}:it,t);g.restore();
  if(f<1.2){for(const h of [.3,.65,1]){const d=f-h;if(d>-.22&&d<0){g.save();g.translate(205,45);g.rotate(-.2+Math.max(0,(d+.08)/.08)*-.9+(d<-.08?(-.08-d)*3:0));line([[0,0],[34,-14]],'#8a5a2b',6);g.fillStyle='#cbd5e1';g.fillRect(-9,-12,16,26);g.restore()}
     if(d>=0&&d<.28)for(let i=0;i<22;i++){const an=hsh(i+h*50)*6.28,R=d*(120+hsh(i)*260);g.globalAlpha=1-d/.28;line([[180+Math.cos(an)*R,68+Math.sin(an)*R*.7+d*d*200],[180+Math.cos(an)*(R+9),68+Math.sin(an)*(R+9)*.7+d*d*200]],i%2?'#ffd23f':'#fff',2);g.globalAlpha=1}}}
  else if(f<2.8){const d=f-1.2,al=Math.max(0,1-d/1.6);if(FA.ok){const c=AURA[tier(it.plus)];g.globalCompositeOperation='lighter';glow(160,75,40+d*190,c,al*.9);g.globalAlpha=al;for(let i=0;i<3;i++){const R=(d-i*.14)*220;if(R>0){g.strokeStyle=i?c:'#fff';g.lineWidth=4-i;g.beginPath();g.arc(160,75,R,0,7);g.stroke()}}
     for(let i=0;i<34;i++){const an=hsh(i)*6.28,R=d*(60+hsh(i+4)*170);star(160+Math.cos(an)*R,75+Math.sin(an)*R*.65,2+hsh(i+8)*5,i%3?c:'#fff')}g.globalAlpha=1;g.globalCompositeOperation='source-over';if(d<.18){g.fillStyle=`rgba(255,255,255,${1-d/.18})`;g.fillRect(0,0,320,150)}}
    else{g.fillStyle=`rgba(190,10,40,${al*.45})`;g.fillRect(0,0,320,150);g.globalAlpha=al;line([[120,20],[148,55],[136,70],[170,96],[158,132]],'#fff',2);line([[148,55],[190,48],[212,66]],'#fff',1.5);for(let i=0;i<16;i++){const x=110+hsh(i)*100,y=60+d*d*(70+hsh(i+2)*80)+hsh(i+6)*30;tri([[x,y],[x+7,y+3],[x+2,y+9]],'#94a3b8')}oval(160,40-d*20,26*d+8,14*d+5,'#47556955');g.globalAlpha=1}
    g.globalAlpha=Math.min(1,(2.8-f)*2);g.font='600 24px Mitr';g.textAlign='center';g.lineWidth=5;g.strokeStyle='#10173a';const s=FA.ok?'สำเร็จ! +'+it.plus:'พลาด!';g.strokeText(s,160,136);g.fillStyle=FA.ok?'#ffe45c':'#ff6a88';g.fillText(s,160,136);g.globalAlpha=1}
 });requestAnimationFrame(step)};requestAnimationFrame(step)}
