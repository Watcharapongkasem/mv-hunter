/* ---------- sound & messages ---------- */
let AC,mute=false;
function sfx(f,d=.1,type='triangle',to=f,v=.05){if(mute||!AC)return;const o=AC.createOscillator(),g=AC.createGain(),t=AC.currentTime;o.type=type;o.frequency.setValueAtTime(f,t);o.frequency.exponentialRampToValueAtTime(Math.max(30,to),t+d);g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(.001,t+d);o.connect(g).connect(AC.destination);o.start(t);o.stop(t+d)}
addEventListener('pointerdown',()=>{try{AC??=new AudioContext();AC.resume()}catch(e){}});
let toastT;function toast(t,c){const e=$('toast');e.textContent=t;e.style.color=c||'#fff';e.style.opacity=1;clearTimeout(toastT);toastT=setTimeout(()=>e.style.opacity=0,2400)}
const text=(x,y,s,c='#fff',sz=11)=>FX.push({k:'t',x:x+rnd(-5,5),y,s,c,sz,t:.9});
function burst(x,y,c,n=8,sp=80){for(let i=0;i<n;i++){const a=rnd(0,7),v=rnd(15,sp);FX.push({k:'p',x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-25,t:rnd(.25,.7),c})}}
const ring=(x,y,r,c,t=.4)=>FX.push({k:'r',x,y,r,c,t,max:t});
