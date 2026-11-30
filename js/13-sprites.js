/* ---------- sprites ---------- */
const oval=(x,y,rx,ry,c)=>{cx.fillStyle=c;cx.beginPath();cx.ellipse(x,y,rx,ry,0,0,7);cx.fill()};
const tri=(p,c)=>{cx.fillStyle=c;cx.beginPath();p.forEach((q,i)=>i?cx.lineTo(...q):cx.moveTo(...q));cx.fill()};
const line=(p,c,w)=>{cx.strokeStyle=c;cx.lineWidth=w;cx.lineCap='round';cx.lineJoin='round';cx.beginPath();p.forEach((q,i)=>i?cx.lineTo(...q):cx.moveTo(...q));cx.stroke()};
function glow(x,y,r,c,a=.6){if(c.length==4)c='#'+c[1]+c[1]+c[2]+c[2]+c[3]+c[3];const g=cx.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,c);g.addColorStop(1,c+'00');cx.globalAlpha=a;cx.fillStyle=g;cx.beginPath();cx.arc(x,y,r,0,7);cx.fill();cx.globalAlpha=1}
