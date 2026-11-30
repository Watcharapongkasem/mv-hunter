/* ---------- map art ---------- */
const WW=1540,WH=660,map=document.createElement('canvas');map.width=WW*3;map.height=WH*3;
const U=[1,-.16],V=[.24,.72];
const pt=(p,a,b,z=0)=>[p.x+U[0]*a+V[0]*b,p.y+U[1]*a+V[1]*b-z];
function poly(g,pts,fill,stroke){g.beginPath();pts.forEach((q,i)=>i?g.lineTo(...q):g.moveTo(...q));g.closePath();if(fill){g.fillStyle=fill;g.fill()}if(stroke){g.strokeStyle=stroke;g.lineWidth=1;g.stroke()}}
function tree(g,x,y,r){g.fillStyle='#0002';g.beginPath();g.ellipse(x+5,y+2,r,r*.45,0,0,7);g.fill();g.fillStyle='#7a5230';g.fillRect(x-1.5,y-r,3,r);[['#2f8f4a',0,0,1],['#47ad57',-3,-3,.72],['#7ccf63',-4,-6,.36]].forEach(c=>{g.fillStyle=c[0];g.beginPath();g.arc(x+c[1],y-r-4+c[2],r*c[3],0,7);g.fill()})}
function block(g,p,w,d,h,roof,wall,rh){
 const a=-w/2,b=w/2,e=-d/2,f=d/2;
 poly(g,[pt(p,a,f),pt(p,b,f),pt(p,b+26,f+8),pt(p,b+20,e),pt(p,b,e)],'#17335c26');
 poly(g,[pt(p,a,f),pt(p,b,f),pt(p,b,f,h),pt(p,a,f,h)],wall,'#7d8ea866');
 poly(g,[pt(p,b,f),pt(p,b,e),pt(p,b,e,h),pt(p,b,f,h)],'#cdbf9f','#7d8ea866');
 const floors=Math.max(1,h/18|0),cols=Math.max(2,w/10|0);
 for(let j=0;j<floors;j++){const z=5+j*(h-4)/floors;
  for(let i=0;i<cols;i++){const x=a+4+i*(w-6)/cols,wd=(w-6)/cols-3.5;poly(g,[pt(p,x,f,z+1),pt(p,x+wd,f,z+1),pt(p,x+wd,f,z+11),pt(p,x,f,z+11)],'#3c79b8');g.strokeStyle='#dcecff';g.lineWidth=.6;g.beginPath();g.moveTo(...pt(p,x+wd/2,f,z+1));g.lineTo(...pt(p,x+wd/2,f,z+11));g.stroke()}
  poly(g,[pt(p,a,f,z-2.5),pt(p,b,f,z-2.5),pt(p,b,f,z-1),pt(p,a,f,z-1)],'#fff')}
 if(w>24){poly(g,[pt(p,-6,f),pt(p,6,f),pt(p,6,f,17),pt(p,-6,f,17)],'#6b3f22','#fff');poly(g,[pt(p,-10,f,18),pt(p,10,f,18),pt(p,12,f+5,15),pt(p,-8,f+5,15)],shade(roof,10),'#fff8')}
 const o=4,i=Math.min(w*.2,d*.6),r1=pt(p,a+i,0,h+rh),r2=pt(p,b-i,0,h+rh);
 const A=pt(p,a-o,f+o,h),B=pt(p,b+o,f+o,h),C=pt(p,b+o,e-o,h),E=pt(p,a-o,e-o,h);
 poly(g,[E,C,r2,r1],shade(roof,25),'#fff5');poly(g,[A,E,r1],shade(roof,5),'#fff5');
 poly(g,[B,C,r2],shade(roof,-40),'#fff5');poly(g,[A,B,r2,r1],roof,'#fff6');
}
function shade(h,n){const v=parseInt(h.slice(1),16);return'#'+[16,8,0].map(s=>Math.max(0,Math.min(255,(v>>s&255)+n)).toString(16).padStart(2,'0')).join('')}
function building(g,p){
 const {w,d,h}=p;
 if(p.type=='field'){
  [[1.22,'#d9825a'],[1.1,'#e89a70']].forEach(s=>{g.save();g.translate(p.x,p.y);g.rotate(-.13);g.fillStyle=s[1];g.beginPath();g.roundRect(-w*s[0]/2,-d*s[0]/2,w*s[0],d*s[0],70);g.fill();g.restore()});
  for(let i=0;i<8;i++)poly(g,[pt(p,-w/2+i*w/8,-d/2),pt(p,-w/2+(i+1)*w/8,-d/2),pt(p,-w/2+(i+1)*w/8,d/2),pt(p,-w/2+i*w/8,d/2)],i%2?'#55b957':'#66c862');
  g.strokeStyle='#fffc';poly(g,[pt(p,-w/2+6,-d/2+6),pt(p,w/2-6,-d/2+6),pt(p,w/2-6,d/2-6),pt(p,-w/2+6,d/2-6)],null,'#fff');
  g.beginPath();g.moveTo(...pt(p,0,-d/2+6));g.lineTo(...pt(p,0,d/2-6));g.stroke();g.beginPath();g.ellipse(p.x,p.y,32,20,-.15,0,7);g.stroke();
  [-1,1].forEach(s=>poly(g,[pt(p,s*(w/2-6),-28),pt(p,s*(w/2-45),-28),pt(p,s*(w/2-45),28),pt(p,s*(w/2-6),28)],null,'#fff'));return}
 if(p.type=='court'){poly(g,[pt(p,-w/2,-d/2),pt(p,w/2,-d/2),pt(p,w/2,d/2),pt(p,-w/2,d/2)],'#3f9ac9','#fff');poly(g,[pt(p,-w/3,-d/3),pt(p,w/3,-d/3),pt(p,w/3,d/3),pt(p,-w/3,d/3)],'#e9895b','#fff');return}
 if(p.type=='garden'){poly(g,[pt(p,-w/2,-d/2),pt(p,w/2,-d/2),pt(p,w/2,d/2),pt(p,-w/2,d/2)],'#8fd36b','#fff');for(let i=0;i<14;i++){g.fillStyle=['#ff6f91','#ffd23f','#fff'][i%3];g.beginPath();g.arc(...pt(p,(i*29%60)-30,(i*17%40)-20),2.6,0,7);g.fill()}tree(g,p.x-24,p.y,9);tree(g,p.x+22,p.y+8,10);return}
 if(p.type=='stand'){for(let i=0;i<5;i++){const q={x:p.x,y:p.y};poly(g,[pt(q,-w/2,-d/2+i*8,22-i*4),pt(q,w/2,-d/2+i*8,22-i*4),pt(q,w/2,-d/2+i*8+8,22-i*4),pt(q,-w/2,-d/2+i*8+8,22-i*4)],i%2?'#2e74c9':'#f5f8ff','#8aa')}return}
 if(p.type=='monument'){block(g,p,w,d,h,'#d8dde6','#f4f1e8',0);const [x,y]=pt(p,0,0,h);g.fillStyle='#e2b53a';g.fillRect(x-3,y-18,6,18);g.beginPath();g.arc(x,y-22,5,0,7);g.fill();return}
 const roof={main:'#c8503c',thai:'#b8443a',long:'#2f6fc0',tall:'#b94b3b',tower:'#a83f33',hall:'#d96b3f',house:'#2c8c8a',houses:'#5b77a8'}[p.type];
 if(p.type=='houses'){const n=3;for(let i=0;i<n;i++){const o=(i-1);const q=w>d?pt(p,o*w/n,0):pt(p,0,o*d/n);block(g,{x:q[0],y:q[1]},w>d?w/n-7:w,w>d?d:d/n-7,h,roof,'#fff3da',9)}return}
 if(p.type=='main'){block(g,p,w,d*.65,h,roof,'#fff0c9',20);[-1,1].forEach(s=>{const q=pt(p,s*(w/2-18),22);block(g,{x:q[0],y:q[1]},36,50,h,roof,'#fff0c9',16)});const q=pt(p,0,24);block(g,{x:q[0],y:q[1]},34,24,h+6,roof,'#fff7e0',18);
  g.strokeStyle='#667';g.beginPath();g.moveTo(p.x+18,p.y+55);g.lineTo(p.x+18,p.y-15);g.stroke();['#d33','#fff','#2a3f9d','#fff','#d33'].forEach((c,i)=>{g.fillStyle=c;g.fillRect(p.x+19,p.y-15+i*3,20,3)});return}
 block(g,p,w,d,h,roof,p.type=='tall'?'#fbf6ea':'#fff0cf',p.type=='hall'?14:18);
 if(p.type=='tower'){const q=pt(p,0,20,h+8);block(g,{x:q[0],y:q[1]},22,18,26,'#b8443a','#fff7e0',22)}
}
function drawBase(){
 const g=map.getContext('2d');g.setTransform(3,0,0,3,0,0);
 const gr=g.createLinearGradient(0,0,0,WH);gr.addColorStop(0,'#bfe6a8');gr.addColorStop(1,'#98d487');g.fillStyle=gr;g.fillRect(0,0,WW,WH);
 const road=(a,b,w)=>{g.lineCap='butt';g.strokeStyle='#e8e2d2';g.lineWidth=w+10;g.beginPath();g.moveTo(...a);g.lineTo(...b);g.stroke();g.strokeStyle='#66748a';g.lineWidth=w;g.stroke();g.strokeStyle='#fff9';g.lineWidth=1.5;g.setLineDash([12,10]);g.stroke();g.setLineDash([])};
 road([-20,140],[1000,-30],30);road([-20,668],[1560,415],44);road([250,-20],[268,700],28);road([-20,490],[255,445],24);
 poly(g,[[288,262],[1180,45],[1505,215],[1512,405],[292,622]],'#e9dfc6','#fff');
 poly(g,[[25,342],[236,305],[242,432],[70,462]],'#e9dfc6','#fff');
 for(let i=0;i<42;i++){tree(g,40+i*37+(i%3)*8,655-i*5.9+(i%2)*8,10+i%3*2)}
 for(let i=0;i<24;i++)tree(g,18+(i*67%200),30+(i*43%230),11+i%4);
 for(let i=0;i<20;i++)tree(g,1050+(i*83%470),18+i%4*14+Math.max(0,i*83%470-200)*.35,11+i%3*2);
 for(let i=0;i<18;i++)tree(g,660+i*30,565-i*5-(i%2)*3,6);
 [...P].sort((a,b)=>(a.type=='field'?-999:a.y)-(b.type=='field'?-999:b.y)).forEach(p=>building(g,p));
 g.font='600 13px Mitr,sans-serif';g.textAlign='center';
 GATES.forEach(([n,x,y])=>{g.fillStyle='#fff';g.fillRect(x-17,y-18,6,20);g.fillRect(x+11,y-18,6,20);g.fillStyle='#0d4a9c';g.beginPath();g.roundRect(x-25,y,50,17,8);g.fill();g.fillStyle='#fff';g.fillText('ประตู '+n,x,y+13)});
 g.fillStyle='#fff';g.font='500 14px Mitr,sans-serif';[['ถนนเนตรแก้ว',900,528,-.16],['ถนนหูกวาง',420,66,-.165],['ถนนพิกุล',100,474,-.17]].forEach(r=>{g.save();g.translate(r[1],r[2]);g.rotate(r[3]);g.fillText(r[0],0,0);g.restore()});
}
