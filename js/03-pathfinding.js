/* ---------- pathfinding ---------- */
const CS=8,GW=Math.ceil(WW/CS),GH=Math.ceil(WH/CS),SOLID=new Uint8Array(GW*GH),fields=new Map();
const BLD=P.filter(p=>p.h>0);
function inFoot(p,x,y,m=0){const dx=x-p.x,dy=y-p.y,det=U[0]*V[1]-U[1]*V[0],a=(dx*V[1]-dy*V[0])/det,b=(U[0]*dy-U[1]*dx)/det;return Math.abs(a)<p.w/2+m&&Math.abs(b)<p.d/2+m}
for(let j=0;j<GH;j++)for(let i=0;i<GW;i++)if(BLD.some(p=>inFoot(p,i*CS+CS/2,j*CS+CS/2,2)))SOLID[j*GW+i]=1;
const cellOf=(x,y)=>Math.max(0,Math.min(GH-1,y/CS|0))*GW+Math.max(0,Math.min(GW-1,x/CS|0));
const solidAt=(x,y)=>SOLID[cellOf(x,y)]==1;
const centre=c=>({x:c%GW*CS+CS/2,y:(c/GW|0)*CS+CS/2});
function around(c,f){const i=c%GW,j=c/GW|0;for(let b=-1;b<=1;b++)for(let a=-1;a<=1;a++){if(!a&&!b)continue;const x=i+a,y=j+b;if(x<0||y<0||x>=GW||y>=GH||SOLID[y*GW+x])continue;if(a&&b&&(SOLID[j*GW+x]||SOLID[y*GW+i]))continue;f(y*GW+x,a&&b?1.414:1)}}
const MAIN=(()=>{const seen=new Uint8Array(GW*GH),q=[cellOf(CORE.x,CORE.y)];seen[q[0]]=1;for(let k=0;k<q.length;k++)around(q[k],n=>{if(!seen[n]){seen[n]=1;q.push(n)}});return{seen,cells:q}})();
const nearMemo=new Map();
function freeNear(x,y){const c=cellOf(x,y);if(MAIN.seen[c])return{x,y};let best=nearMemo.get(c);if(!best){const o=centre(c);let bd=1e9;for(const n of MAIN.cells){const q=centre(n),d=(q.x-o.x)**2+(q.y-o.y)**2;if(d<bd){bd=d;best=q}}nearMemo.set(c,best)}return{x:best.x,y:best.y}}
function field(goal){let D=fields.get(goal);if(D)return D;D=new Float64Array(GW*GH).fill(1e9);D[goal]=0;const heap=[[0,goal]];
 const push=e=>{heap.push(e);let i=heap.length-1;while(i){const p=i-1>>1;if(heap[p][0]<=e[0])break;heap[i]=heap[p];i=p}heap[i]=e};
 const pop=()=>{const top=heap[0],e=heap.pop();if(heap.length){let i=0;for(;;){let c=i*2+1;if(c>=heap.length)break;if(c+1<heap.length&&heap[c+1][0]<heap[c][0])c++;if(heap[c][0]>=e[0])break;heap[i]=heap[c];i=c}heap[i]=e}return top};
 while(heap.length){const[d,c]=pop();if(d>D[c])continue;around(c,(n,w)=>{if(d+w<D[n]){D[n]=d+w;push([d+w,n])}})}
 if(fields.size>400)fields.clear();fields.set(goal,D);return D}
function clear(a,b){const n=Math.ceil(dist(a,b)/3);for(let k=1;k<=n;k++)if(solidAt(a.x+(b.x-a.x)*k/n,a.y+(b.y-a.y)*k/n))return false;return true}
/* ground units walk around buildings */
function nav(o,tx,ty,v,dt){
 const g=freeNear(tx,ty);
 if(dist(o,g)<3)return true;
 if(!MAIN.seen[cellOf(o.x,o.y)])Object.assign(o,freeNear(o.x,o.y));
 if(clear(o,g)){o.path=null;return walk(o,g.x,g.y,v,dt)}
 /* keep the same route until the target has really moved */
 if(!o.path||dist(o.path,g)>14)o.path={x:g.x,y:g.y,c:cellOf(g.x,g.y)};
 const D=field(o.path.c);let left=v*dt;
 for(let k=0;k<8&&left>.01;k++){const c=cellOf(o.x,o.y);let q;
  if(c==o.path.c)q=g;else{let best=c;around(c,n=>{if(D[n]<D[best])best=n});q=centre(best)}
  const d=dist(o,q);if(d<.01)break;const step=Math.min(left,d);if(Math.abs(q.x-o.x)>1)o.face=q.x<o.x?-1:1;o.x+=(q.x-o.x)/d*step;o.y+=(q.y-o.y)/d*step;left-=step}
 return false}
const behind=m=>!dun&&BLD.some(p=>{if(inFoot(p,m.x,m.y))return false;for(let z=4;z<=p.h+4;z+=5)if(inFoot(p,m.x,m.y-8+z))return true;return false});
const rnd=(a,b)=>a+Math.random()*(b-a),pick=a=>a[Math.random()*a.length|0],dist=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y),place=i=>P[i-1];
function walk(o,tx,ty,v,dt){const dx=tx-o.x,dy=ty-o.y,n=Math.hypot(dx,dy);if(n<3)return true;const s=Math.min(n,v*dt);o.x+=dx/n*s;o.y+=dy/n*s;if(Math.abs(dx)>1)o.face=dx<0?-1:1;return false}
