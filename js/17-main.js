addEventListener('pagehide',()=>S&&save());
drawBase();S=fresh();H={x:556,y:358,face:1,cd:Array(8).fill(0),shield:0,rage:0,chain:null,potCd:0,wait:0,swing:0,spin:0,flash:0,hp:1};H.hp=stats().hp;resize();hud();menu();requestAnimationFrame(loop);document.fonts?.ready.then(drawBase);
