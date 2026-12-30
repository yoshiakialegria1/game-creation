'use strict';
// Textures, rooms, furniture and people.
const W3={}; // named moving parts the story uses
{
const cv=(w,h,f)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);return c};
const tex=(c,w,h)=>{const t=new THREE.CanvasTexture(c);t.encoding=THREE.sRGBEncoding;t.wrapS=t.wrapT=THREE.RepeatWrapping;t.anisotropy=8;if(w)t.repeat.set(1/w,1/h);return t};
const lin=(c,w,h)=>{const t=tex(c,w,h);t.encoding=THREE.LinearEncoding;return t};
const blot=(g,w,h,n,a,col='30,26,20')=>{for(let i=0;i<n;i++){const x=rnd(w),y=rnd(h),r=rnd(12,90);for(const ox of[-w,0,w]){const q=g.createRadialGradient(x+ox,y,0,x+ox,y,r);q.addColorStop(0,`rgba(${col},${rnd(a)})`);q.addColorStop(1,`rgba(${col},0)`);g.fillStyle=q;g.fillRect(x+ox-r,y-r,2*r,2*r)}}};
const speck=(g,w,h,n,a)=>{for(let i=0;i<n;i++){const l=rnd(255)|0;g.fillStyle=`rgba(${l},${l},${l},${a})`;g.fillRect(rnd(w),rnd(h),rnd(1,3),rnd(1,3))}};
const wallC=(base,tile,paint)=>{const line=[];const a=cv(512,768,(g,w,h)=>{g.fillStyle=paint;g.fillRect(0,0,w,h);const y0=h-410;
   if(tile)for(let r=0;r<8;r++)for(let c=0;c<10;c++){const l=rnd(-7,7),x=c*51.2,y=y0+r*51.2;g.fillStyle=`rgb(${base.map(v=>v+l|0)})`;g.fillRect(x+1.3,y+1.3,48.6,48.6);line.push([x,y])}
   g.fillStyle='#0004';if(tile)g.fillRect(0,y0-9,w,8);blot(g,w,h,26,.13);for(let i=0;i<26;i++){const x=rnd(w),y=tile?y0+rnd(-250,200):rnd(h*.7),q=g.createLinearGradient(0,y,0,y+190);q.addColorStop(0,`rgba(40,34,24,${rnd(.16)})`);q.addColorStop(1,'transparent');g.fillStyle=q;g.fillRect(x,y,rnd(1,7),190)}
   const q=g.createLinearGradient(0,h-90,0,h);q.addColorStop(0,'transparent');q.addColorStop(1,'rgba(20,17,12,.5)');g.fillStyle=q;g.fillRect(0,h-90,w,90);speck(g,w,h,5000,.05)});
  const b=cv(512,768,(g,w,h)=>{g.fillStyle='#bbb';g.fillRect(0,0,w,h);g.fillStyle='#444';line.forEach(([x,y])=>{g.fillRect(x-1.5,y,3,51);g.fillRect(x,y-1.5,51,3)});speck(g,w,h,6000,.12)});return[tex(a,2,3),lin(b,2,3)]};
const wA=wallC([150,160,156],1,'#8d9590'),wC=wallC([118,130,124],1,'#7d837b'),wO=wallC([120,110,90],0,'#77766e'),wG=wallC([90,90,86],0,'#6b6c68');
const floorC=(n,base,gap)=>{const a=cv(1024,1024,(g,w,h)=>{const s=w/n;g.fillStyle=gap;g.fillRect(0,0,w,h);for(let y=0;y<n;y++)for(let x=0;x<n;x++){const l=rnd(-6,6);g.fillStyle=`rgb(${base.map(v=>v+l|0)})`;g.fillRect(x*s+1.5,y*s+1.5,s-3,s-3)}blot(g,w,h,60,.2);blot(g,w,h,26,.1,'190,190,180');speck(g,w,h,16000,.06);for(let i=0;i<40;i++){g.strokeStyle='rgba(15,15,14,.22)';g.lineWidth=rnd(1,2.5);g.beginPath();const x=rnd(w),y=rnd(h);g.moveTo(x,y);g.quadraticCurveTo(x+rnd(-60,60),y+rnd(-60,60),x+rnd(-120,120),y+rnd(-60,60));g.stroke()}});
  const r=cv(512,512,(g,w,h)=>{g.fillStyle='#8c8c8c';g.fillRect(0,0,w,h);blot(g,w,h,60,.7,'40,40,40');blot(g,w,h,50,.5,'235,235,235');speck(g,w,h,6000,.08)});return[tex(a,2.4,2.4),lin(r,2.4,2.4)]};
const fT=floorC(8,[108,114,111],'#4a4e4c'),fV=floorC(4,[88,96,92],'#3f4442'),fC=floorC(1,[96,95,91],'#555');
const ceilT=tex(cv(512,512,(g,w,h)=>{g.fillStyle='#767a76';g.fillRect(0,0,w,h);speck(g,w,h,16000,.13);g.fillStyle='#33383699';for(let i=0;i<2;i++){g.fillRect(i*256,0,5,h);g.fillRect(0,i*256,w,5)}blot(g,w,h,9,.32,'70,52,26')}),1.2,1.2);
const steelT=cv(512,512,(g,w,h)=>{g.fillStyle='#a2a8aa';g.fillRect(0,0,w,h);for(let i=0;i<2600;i++){const l=rnd(120,220)|0;g.fillStyle=`rgba(${l},${l+4},${l+6},.13)`;g.fillRect(rnd(-100,w),rnd(h),rnd(40,300),1)}blot(g,w,h,14,.09)});
const steelR=cv(256,256,(g,w,h)=>{g.fillStyle='#6a6a6a';g.fillRect(0,0,w,h);blot(g,w,h,40,.5,'150,150,150');blot(g,w,h,20,.4,'30,30,30')});
const woodT=tex(cv(512,512,(g,w,h)=>{g.fillStyle='#57402c';g.fillRect(0,0,w,h);for(let i=0;i<900;i++){g.fillStyle=`rgba(${rnd()>.5?'20,12,6':'150,110,70'},.09)`;g.fillRect(0,rnd(h),w,rnd(1,3))}speck(g,w,h,3000,.05)}),1,1);
const cardT=tex(cv(256,256,(g,w,h)=>{g.fillStyle='#8a714f';g.fillRect(0,0,w,h);speck(g,w,h,5000,.06);blot(g,w,h,8,.25)}),.6,.6);
const clothT=lin(cv(256,256,(g,w,h)=>{g.fillStyle='#888';g.fillRect(0,0,w,h);for(let i=0;i<w;i+=2){g.fillStyle=i%4?'#9a9a9a':'#777';g.fillRect(i,0,1,h);g.fillRect(0,i,w,1)}}),.12,.12);
const st=tex(steelT,1.3,1.3),sr=lin(steelR,1.3,1.3);
const DEF={ceil:{map:ceilT,roughness:.95},steel:{map:st,roughnessMap:sr,roughness:.85,metalness:.72,color:0xc8ced0},dsteel:{map:st,roughnessMap:sr,roughness:1,metalness:.6,color:0x59605f},enamel:{color:0x8f9893,map:st,roughness:.5},green:{color:0x4c5d54,map:st,roughness:.6},black:{color:0x141617,roughness:.5},rubber:{color:0x1b1c1c,roughness:.95},
 white:{color:0xc9cdc8,roughness:.45},wood:{map:woodT,roughness:.65},card:{map:cardT,roughness:.95},gown:{color:0x4a4d4b,bumpMap:clothT,bumpScale:.002,roughness:1,side:2},cloth:{color:0x868f8f,bumpMap:clothT,bumpScale:.0015,roughness:.95,side:2},paper:{color:0xcfcaba,roughness:1},red:{color:0x86201a,roughness:.5},yellow:{color:0xa5842d,roughness:.6},pipe:{color:0x6b6f6a,roughness:.6,metalness:.4},
 skin:{color:0xb59a88,roughness:.6},pale:{color:0x9a9d97,roughness:.55},scrub:{color:0x3f6a6a,bumpMap:clothT,bumpScale:.002,roughness:.95},coat:{color:0xb9bdb8,bumpMap:clothT,bumpScale:.002,roughness:.95},navy:{color:0x1a2333,roughness:.9},hair:{color:0x0d0b0a,roughness:.8},lens:{color:0xcfe0e4,roughness:.04,transparent:true,opacity:.13,side:2},visor:{color:0x08090a,roughness:.16,side:2},gold:{color:0x9a8348,roughness:.35,metalness:.8},glass:{color:0x9fb6ba,roughness:.08,transparent:true,opacity:.28},amber:{color:0x8a6a2a,roughness:.15,transparent:true,opacity:.72}};
const WALLT={C:wC,R:wC,A:wA,K:wA,H:wA,O:wO,E:wG,L:wA,G:wG},FLOORT={C:fV,R:fV,A:fT,K:fT,H:fT,O:fV,E:fC,L:fV,G:fC};
const mats={};
const mat=(n,r)=>mats[r+n]||(mats[r+n]=litMat(r,n==='wall'?{map:WALLT[r][0],bumpMap:WALLT[r][1],bumpScale:.006,roughness:'OEG'.includes(r)?.9:.42}:n==='floor'?{map:FLOORT[r][0],roughnessMap:FLOORT[r][1],roughness:r==='E'||r==='G'?1:.62,metalness:.04}:DEF[n]));
W3.mat=mat;

// static geometry is merged per room and material; uv comes from world position so textures keep real scale
const bag={};
function add(r,m,geo,x=0,y=0,z=0,rx=0,ry=0,rz=0){const k=r+'|'+m;const g=geo.index?geo.toNonIndexed():geo.clone();g.applyMatrix4(new THREE.Matrix4().compose(new V3(x,y,z),new THREE.Quaternion().setFromEuler(new THREE.Euler(rx,ry,rz)),new V3(1,1,1)));(bag[k]=bag[k]||[]).push(g)}
const box=(r,m,w,h,d,x,y,z,ry=0)=>add(r,m,new THREE.BoxGeometry(w,h,d),x,y,z,0,ry,0);
const cyl=(r,m,a,b,h,x,y,z,rx=0,rz=0,n=18)=>add(r,m,new THREE.CylinderGeometry(a,b,h,n),x,y,z,rx,0,rz);
function triUV(g){const p=g.attributes.position,n=g.attributes.normal,u=new Float32Array(p.count*2);for(let i=0;i<p.count;i++){const a=Math.abs(n.getX(i)),b=Math.abs(n.getY(i)),c=Math.abs(n.getZ(i));const X=p.getX(i),Y=p.getY(i),Z=p.getZ(i);u[i*2]=a>b&&a>c?Z:X;u[i*2+1]=b>=a&&b>=c?Z:Y}g.setAttribute('uv',new THREE.BufferAttribute(u,2));return g}
function flush(){for(const k in bag){const[r,m]=k.split('|'),L=bag[k];let n=0;L.forEach(g=>n+=g.attributes.position.count);const p=new Float32Array(n*3),q=new Float32Array(n*3);let o=0;for(const g of L){p.set(g.attributes.position.array,o);q.set(g.attributes.normal.array,o);o+=g.attributes.position.array.length}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(p,3));g.setAttribute('normal',new THREE.BufferAttribute(q,3));triUV(g);const me=new THREE.Mesh(g,mat(m,r));me.castShadow=!['wall','floor','ceil','glass','amber'].includes(m);me.receiveShadow=true;scene.add(me);delete bag[k]}}
const solid=(x0,z0,x1,z1)=>{const b=[Math.min(x0,x1),Math.min(z0,z1),Math.max(x0,x1),Math.max(z0,z1)];solids.push(b);return b};
const blobT=tex(cv(128,128,(g)=>{const q=g.createRadialGradient(64,64,8,64,64,64);q.addColorStop(0,'rgba(0,0,0,.85)');q.addColorStop(.6,'rgba(0,0,0,.5)');q.addColorStop(1,'rgba(0,0,0,0)');g.fillStyle=q;g.fillRect(0,0,128,128)}));
const blobM=new THREE.MeshBasicMaterial({map:blobT,transparent:true,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-2});
const blob=(x,z,w,d,y=.012)=>{const m=new THREE.Mesh(new THREE.PlaneGeometry(w,d),blobM);m.rotation.x=-Math.PI/2;m.position.set(x,y,z);scene.add(m);return m};
const furn=(x,z,w,d,sh=1.35)=>{solid(x-w/2,z-d/2,x+w/2,z+d/2);blob(x,z,w*sh+.15,d*sh+.15)};
function sign(r,t,w,h,x,y,z,ry,o={}){const c=cv(512,Math.max(64,512*h/w|0),(g,W,H)=>{g.fillStyle=o.bg||'#cfd2cb';g.fillRect(0,0,W,H);g.fillStyle=o.fg||'#1c2422';g.textBaseline='middle';const L=t.split('\n'),s=o.size||Math.min(H/L.length*.62,W/Math.max(...L.map(l=>l.length))*1.75);g.font=`${o.bold===0?'':'bold '}${s}px ${o.font||'"PT Sans",Arial,sans-serif'}`;g.textAlign=o.left?'left':'center';L.forEach((l,i)=>g.fillText(l,o.left?18:W/2,H/2+(i-(L.length-1)/2)*s*1.3));if(!o.clean)blot(g,W,H,5,.2)});
  const m=new THREE.Mesh(new THREE.PlaneGeometry(w,h),o.glow?new THREE.MeshBasicMaterial({map:tex(c),color:o.glow}):litMat(r,{map:tex(c),roughness:.7}));m.position.set(x,y,z);m.rotation.y=ry;if(o.rx){m.rotation.order='YXZ';m.rotation.x=o.rx}scene.add(m);return m}
W3.sign=sign;

// ---- shells ----
const DW=1.1,DH=2.14;
function side(r,ax,at,a,b,dir,gaps){ // ax: axis the wall is perpendicular to
  const ry=ax==='z'?(dir>0?0:Math.PI):(dir>0?Math.PI/2:-Math.PI/2),pos=at+dir*WALL;let c=a+WALL;const end=b-WALL;
  const quad=(s,e,y0,y1)=>{if(e-s<.01)return;const m=(s+e)/2;add(r,'wall',new THREE.PlaneGeometry(e-s,y1-y0),ax==='z'?m:pos,(y0+y1)/2,ax==='z'?pos:m,0,ry,0);
     if(y0===0){add(r,'rubber',new THREE.BoxGeometry(e-s,.1,.015),ax==='z'?m:pos,.05,ax==='z'?pos:m,0,ry,0)}};
  const col=(s,e,l)=>walls.push(ax==='z'?[s,at-WALL,e,at+WALL,l]:[at-WALL,s,at+WALL,e,l]);
  gaps.sort((p,q)=>p-q).forEach(g=>{quad(c,g-DW/2,0,HIGH);col(c-WALL,g-DW/2);quad(g-DW/2,g+DW/2,DH,HIGH);c=g+DW/2});quad(c,end,0,HIGH);col(c,end+WALL)}
for(const id in ROOMS){const r=ROOMS[id],[x0,x1]=r.x,[z0,z1]=r.z,w=x1-x0,d=z1-z0;
  add(id,'floor',new THREE.PlaneGeometry(w,d),(x0+x1)/2,0,(z0+z1)/2,-Math.PI/2);add(id,'ceil',new THREE.PlaneGeometry(w,d),(x0+x1)/2,HIGH,(z0+z1)/2,Math.PI/2);
  const N=[],S=[],E=[],W=[];if(id==='C')for(const k in ROOMS){const q=ROOMS[k];if(q.door!==undefined)(q.south?S:N).push(q.door)}else(r.south?N:S).push(r.door);if(id==='A')E.push(-4.5);if(id==='K')W.push(-4.5);
  side(id,'z',z0,x0,x1,1,N);side(id,'z',z1,x0,x1,-1,S);side(id,'x',x0,z0,z1,1,W);side(id,'x',x1,z0,z1,-1,E);
  r.tubes=r.l.map(([x,z])=>{const m=new THREE.MeshBasicMaterial({color:0xffffff});const long=id==='C';const t=new THREE.Mesh(new THREE.BoxGeometry(long?1.25:1.2,.035,.09),m),t2=t.clone();t.position.set(x,2.9,z-.09);t2.position.set(x,2.9,z+.09);scene.add(t,t2);box(id,'enamel',1.34,.07,.42,x,2.955,z);return m})}
// doors
function door(id,rA,rB,x,z,rot){const g=new THREE.Group();g.position.set(x,0,z);g.rotation.y=rot;scene.add(g);const h=new THREE.Group();h.position.set(-DW/2+.02,0,0);g.add(h);
  const skin=(r,o)=>{const shape=[[DW-.04,.86,0,.43],[DW-.04,.42,0,1.91],[.36,.84,-.34,1.28],[.36,.84,.34,1.28]];const M=mat('green',r);shape.forEach(s=>{const m=new THREE.Mesh(new THREE.BoxGeometry(s[0],s[1],.022),M);m.position.set(DW/2-.02+s[2],s[3],o);m.castShadow=m.receiveShadow=true;h.add(m)});
    const p=new THREE.Mesh(new THREE.BoxGeometry(DW-.06,.24,.006),mat('steel',r));p.position.set(DW/2-.02,.15,o*2.1);h.add(p);const k=new THREE.Mesh(new THREE.BoxGeometry(.05,.26,.05),mat('steel',r));k.position.set(DW-.16,1.05,o*3.4);h.add(k)};
  skin(rA,.012);skin(rB,-.012);const gl=new THREE.Mesh(new THREE.PlaneGeometry(.34,.86),mat('glass',rA));gl.material.side=2;gl.position.set(DW/2-.02,1.28,0);h.add(gl);
  const c=Math.abs(Math.cos(rot))>.5;const fr=(r,s)=>{const W=.07,q=s*.075;const P=(w,H,a,y)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,H,.15),mat('dsteel',r));m.position.set(a,y,q);m.receiveShadow=true;g.add(m)};P(W,DH,-DW/2,DH/2);P(W,DH,DW/2,DH/2);P(DW+W,W,0,DH)};fr(rA,1);fr(rB,-1);
  const d=doors[id]={id,h,open:0,want:0,rA,rB,x,z,box:c?[x-DW/2,z-.05,x+DW/2,z+.05]:[x-.05,z-DW/2,x+.05,z+DW/2],pos:{x,z},locked:null};
  hots.push({id:'door:'+id,any:1,room:rA,min:new V3(d.box[0]-.02,0,d.box[1]-.02),max:new V3(d.box[2]+.02,2.1,d.box[3]+.02),label:()=>d.open>.5?null:d.locked?'Locked':'Open door',act:()=>useDoor(d)});
  if(c)hots.push({id:'shut:'+id,any:1,room:rA,min:new V3(x-DW/2-.05,.6,z+(rB==='C'?0:0)-.9),max:new V3(x-DW/2+.15,1.6,z+.9),label:()=>d.open>.8&&Math.hypot(P.x-x,P.z-z)>.55?'Close door':null,act:()=>{d.want=0;Snd.door(d.pos)}});return d}
for(const id in ROOMS){const r=ROOMS[id];if(r.door===undefined)continue;const z=r.south?1.3:-1.3;door(id,r.south?id:'C',r.south?'C':id,r.door,z,0).dir=r.south?-1:1;
  const s=r.south?-1:1;sign('C',r.name,1.1,.2,r.door,2.36,z+s*.112,r.south?Math.PI:0)}
door('AK','K','A',1.5,-4.5,Math.PI/2).dir=1;sign('A','Cold storage',.8,.18,1.385,2.36,-4.5,-Math.PI/2);
window.useDoor=d=>{if(d.locked){Snd.locked(d.pos);toast(d.locked);return}d.want=1;Snd.door(d.pos)};
window.moveDoors=dt=>{for(const k in doors){const d=doors[k];if(Math.abs(d.open-d.want)>.001){d.open+=clamp(d.want-d.open,-dt*1.9,dt*1.9);const e=d.open*d.open*(3-2*d.open);d.h.rotation.y=d.dir*e*1.65}}};

// ---- furniture kit ----
const counter=(r,x,z,w,d,top='steel',body='enamel',H=.9)=>{furn(x,z,w,d,1.15);box(r,body,w-.04,H-.14,d-.06,x,H/2+.03,z);box(r,'rubber',w-.08,.1,d-.12,x,.05,z);box(r,top,w,.045,d,x,H,z);const n=Math.max(1,Math.round((w>d?w:d)/.6));for(let i=0;i<n;i++){const o=(i+.5)/n-.5;for(const s of[-1,1]){if(w>d){box(r,'dsteel',.012,H-.24,.01,x+o*w+w/n/2,H/2+.03,z+s*(d/2-.027));box(r,'steel',.16,.018,.03,x+o*w,H-.2,z+s*(d/2-.01))}else{box(r,'dsteel',.01,H-.24,.012,x+s*(w/2-.027),H/2+.03,z+o*d+d/n/2);box(r,'steel',.03,.018,.16,x+s*(w/2-.01),H-.2,z+o*d)}}}};
const shelf=(r,x,z,w,d,H=2.1,n=4,m='dsteel')=>{furn(x,z,w,d,1.15);for(let i=0;i<=n;i++)box(r,m,w,.03,d,x,.12+i*(H-.15)/n,z);for(const a of[-1,1])for(const b of[-1,1])box(r,m,.04,H,.04,x+a*(w/2-.02),H/2,z+b*(d/2-.02))};
const monitor=(r,x,y,z,ry,w=.5,h=.32,glow)=>{const c=Math.cos(ry),s=Math.sin(ry);box(r,'black',w+.05,h+.05,.05,x,y+h/2+.12,z,ry);box(r,'black',.06,.14,.05,x-s*.03,y+.06,z-c*.03,ry);box(r,'black',.24,.015,.17,x,y+.01,z,ry);const m=new THREE.Mesh(new THREE.PlaneGeometry(w,h),new THREE.MeshBasicMaterial({color:glow||0x10181a}));m.position.set(x+s*.027,y+h/2+.12,z+c*.027);m.rotation.y=ry;scene.add(m);return m};
const chair=(r,x,z,ry=0,m='black')=>{cyl(r,'dsteel',.02,.02,.42,x,.25,z);cyl(r,'dsteel',.24,.26,.04,x,.05,z);box(r,m,.42,.06,.42,x,.48,z,ry);box(r,m,.4,.42,.05,x-Math.sin(ry)*.2,.8,z-Math.cos(ry)*.2,ry);furn(x,z,.42,.42)};
const jar=(r,x,y,z,s=1)=>{cyl(r,'amber',.06*s,.06*s,.17*s,x,y+.085*s,z);cyl(r,'glass',.063*s,.063*s,.2*s,x,y+.1*s,z);cyl(r,'black',.066*s,.066*s,.025*s,x,y+.21*s,z);const g=new THREE.SphereGeometry(.034*s,10,8);g.scale(1,1.4,.8);add(r,'paper',g,x,y+.075*s,z,0,rnd(3),0)};
const paperS=(r,x,y,z,ry=0)=>box(r,'paper',.21,.004,.297,x,y,z,ry);
const gurney=(r,x,z,along='x')=>{const w=along==='x'?2:.66,d=along==='x'?.66:2;furn(x,z,w,d);box(r,'steel',w,.04,d,x,.84,z);box(r,'steel',w*.96,.03,d*.92,x,.32,z);for(const a of[-1,1])for(const b of[-1,1]){box(r,'steel',.035,.78,.035,x+a*(w/2-.1),.45,z+b*(d/2-.06));cyl(r,'rubber',.065,.065,.04,x+a*(w/2-.1),.065,z+b*(d/2-.06),Math.PI/2)}};

// ---- the sheeted body ----
const SH=atob(SHEET);
function sheetGeo(flat,hand){const nx=130,nz=72,L=2.22,Wd=1.36,g=new THREE.PlaneGeometry(L,Wd,nx,nz),p=g.attributes.position;
  for(let i=0;i<p.count;i++){const x=p.getX(i),v=p.getY(i),z=v;let h=.012;if(!flat){const a=(x/L+.5)*130,b=(z/Wd+.5)*72,i=Math.min(129,a|0),j=Math.min(71,b|0),q=(m,n)=>SH.charCodeAt(n*131+m)/255*.4;h=lerp(lerp(q(i,j),q(i+1,j),a-i),lerp(q(i,j+1),q(i+1,j+1),a-i),b-j)}
    const edge=.385,out=Math.abs(v)-edge;if(flat)h+=Math.sin(x*23+v*31)*.0035+Math.sin(x*9-v*17+1.3)*.0075;
    if(out>0){const f=Math.sin(x*17)*.018+Math.sin(x*41+2)*.009;p.setXYZ(i,x,Math.max(-out*.97,-.4)+.012,Math.sign(v)*(edge+.03+Math.min(out,.1)*.3+f*Math.min(1,out*6)))}else{const b=clamp(-out/.13);p.setXYZ(i,x,.012+h*lerp(.15,1,Math.sqrt(b))+(1-b)*.004,z*lerp(1.06,1,b))}}
  g.computeVertexNormals();const c=g;const n=c.attributes.normal;return c}
W3.bodyAt=(r,x,y,z,ry=0)=>{const m=new THREE.Mesh(W3.sg||(W3.sg=sheetGeo(false)),mat('cloth',r));m.position.set(x,y,z);m.rotation.y=ry;m.castShadow=m.receiveShadow=true;scene.add(m);return m};
W3.flatAt=(r,x,y,z,ry=0)=>{const m=new THREE.Mesh(W3.fg||(W3.fg=sheetGeo(true)),mat('cloth',r));m.position.set(x,y,z);m.rotation.y=ry;m.castShadow=m.receiveShadow=true;scene.add(m);return m};

// ---- people ----
W3.weave=tex(cv(256,256,(g,w,h)=>{g.fillStyle='#e6e6e6';g.fillRect(0,0,w,h);for(let i=0;i<w;i+=2){g.fillStyle=i%4?'#fff':'#c9c9c9';g.fillRect(i,0,1,h);g.fillStyle=i%4?'#0001':'#fff2';g.fillRect(0,i,w,1)}}),.05,.05);
const clampT=t=>{t.wrapS=t.wrapT=THREE.ClampToEdgeWrapping;return t};
W3.pleat=clampT(tex(cv(512,512,(g,w,h)=>{g.beginPath();g.moveTo(70,24);g.quadraticCurveTo(256,-14,442,24);g.quadraticCurveTo(486,30,484,80);g.lineTo(474,400);g.quadraticCurveTo(440,488,256,500);g.quadraticCurveTo(72,488,38,400);g.lineTo(28,80);g.quadraticCurveTo(26,30,70,24);g.fillStyle='#e4e8e7';g.fill();g.save();g.clip();for(let i=0;i<4;i++){const y=120+i*78,q=g.createLinearGradient(0,y-10,0,y+68);q.addColorStop(0,'rgba(30,42,46,.55)');q.addColorStop(.16,'rgba(30,42,46,0)');q.addColorStop(.9,'rgba(255,255,255,.35)');q.addColorStop(1,'rgba(255,255,255,.1)');g.fillStyle=q;g.fillRect(0,y-10,w,78)}g.strokeStyle='#8f9c9f';g.lineWidth=3;g.setLineDash([7,5]);for(const x of[52,460]){g.beginPath();g.moveTo(x,20);g.lineTo(x,470);g.stroke()}g.beginPath();g.moveTo(40,46);g.quadraticCurveTo(256,10,472,46);g.stroke();g.restore();})));
W3.capT=clampT(tex(cv(1024,1024,(g,w,h)=>{g.fillStyle='#d6dcda';g.fillRect(0,0,w,h/2);for(let i=0;i<150;i++){const x=rnd(w),k=rnd(8,26),q=g.createLinearGradient(x,0,x+k,0),l=rnd()>.5?'0,0,0':'255,255,255';q.addColorStop(0,`rgba(${l},0)`);q.addColorStop(.5,`rgba(${l},${rnd(.06,.24)})`);q.addColorStop(1,`rgba(${l},0)`);g.fillStyle=q;g.fillRect(x,h*.5-rnd(60,260),k,300)}g.clearRect(0,h/2,w,h/2);g.fillStyle='rgba(0,0,0,.35)';g.fillRect(0,h/2-34,w,4);g.fillStyle='rgba(0,0,0,.25)';g.fillRect(0,h/2-5,w,5)})));
W3.stain=tex(cv(1024,1024,(g,w,h)=>{g.fillStyle='#d8d5ca';g.fillRect(0,0,w,h);for(let i=0;i<90;i++){const x=rnd(w),q=g.createLinearGradient(x,0,x+26,0);q.addColorStop(0,'#0000');q.addColorStop(.5,`rgba(${rnd()>.5?'0,0,0':'255,255,250'},${rnd(.16)})`);q.addColorStop(1,'#0000');g.fillStyle=q;g.fillRect(x,h*.45,26,h)}blot(g,w,h,50,.22,'62,52,36');const q=g.createLinearGradient(0,h*.7,0,h);q.addColorStop(0,'#0000');q.addColorStop(1,'rgba(38,30,20,.75)');g.fillStyle=q;g.fillRect(0,0,w,h);speck(g,w,h,9000,.05)}));
function person(r,o){const g=People.make(o.who,r,o),R=g.userData.person,c=PEOPLE[o.who].cfg,H=R.B.head,h=new THREE.Group();h.position.copy(H.userData.rest).multiplyScalar(-1);H.add(h);R.extra=[];
  const put=(geo,m,x,y,z,rx=0)=>{const q=new THREE.Mesh(geo,mat(m,r));q.position.set(x,y,z);q.rotation.x=rx;q.castShadow=q.receiveShadow=true;h.add(q);R.extra.push([q,m]);return q},[ex,ey,ez]=c.eye;
  if(o.glasses){for(const s of[-1,1]){const t=new THREE.TorusGeometry(.0225,.0011,8,40);t.scale(1,.8,1);put(t,'black',s*ex*1.04,ey-.004,ez+.028);const l=new THREE.CircleGeometry(.0225,30);l.scale(1,.8,1);put(l,'lens',s*ex*1.04,ey-.004,ez+.0275).castShadow=false;const a=new THREE.CylinderGeometry(.0011,.0011,.105,6);a.rotateX(Math.PI/2);a.rotateY(-s*.2);put(a,'black',s*(ex*1.04+.0325),ey+.001,ez-.023)}const b=new THREE.CylinderGeometry(.0011,.0011,.018,6);b.rotateZ(Math.PI/2);put(b,'black',0,ey+.002,ez+.03)}
  if(o.cap==='police'){const L=(p,n=48)=>{const q=new THREE.LatheGeometry(p.map(a=>new THREE.Vector2(...a)),n);q.scale(.97,1,1.27);return q},z=ez-.07,y=ey+.036;put(L([[.0835,0],[.0845,.012],[.0845,.042]]),'black',0,y,z,-.05);put(L([[.0845,.04],[.1,.056],[.121,.07],[.124,.076],[.115,.086],[.07,.094],[.001,.096]]),'navy',0,y,z,-.05);
    const v=new THREE.CylinderGeometry(.086,.122,.03,40,1,true,-.95,1.9),p=v.attributes.position;v.scale(.97,1,1.27);put(v,'visor',0,y-.012,z+.002,.05);const t=new THREE.CylinderGeometry(.0855,.0855,.007,40,1,true,-1.2,2.4);t.scale(.98,1,1.28);put(t,'gold',0,y+.012,z,-.05);const s=new THREE.SphereGeometry(1,16,12);s.scale(.014,.018,.004);put(s,'gold',0,y+.05,z+.119,-.35)}
  if(o.badge){const q=new THREE.CylinderGeometry(.021,.021,.004,6);q.rotateX(Math.PI/2);const m=new THREE.Mesh(q,mat('gold',r)),b=R.B.spine01,e=b.userData.rest;m.position.set(.085,1.36,.158).sub(e);b.add(m);R.extra.push([m,'gold'])}
  return g}
W3.person=person;

// ================= ROOMS =================
// Autopsy
furn(-2.9,-5,2.2,.86,1.4);box('A','steel',2.26,.05,.86,-2.9,.9,-5);for(const s of[-1,1]){box('A','steel',2.26,.05,.03,-2.9,.93,-5+s*.43);box('A','steel',.03,.05,.86,-2.9+s*1.13,.93,-5)}cyl('A','steel',.17,.22,.8,-2.9,.45,-5);box('A','steel',.9,.05,.6,-2.9,.03,-5);cyl('A','dsteel',.03,.03,.9,-1.95,.45,-5);
cyl('A','dsteel',.13,.13,.015,-3.9,.008,-4.2);
{const x=-2.9,z=-5;cyl('A','steel',.035,.035,.5,x+.5,2.76,z);cyl('A','steel',.03,.03,.56,x+.25,2.52,z,0,Math.PI/2);cyl('A','steel',.38,.34,.09,x,2.44,z,0,0,40);W3.bulbs=new THREE.MeshBasicMaterial({color:0xffffff});for(let i=0;i<7;i++){const a=i/6*Math.PI*2,q=i<6?.235:0;const m=new THREE.Mesh(new THREE.CylinderGeometry(.075,.075,.02,20),W3.bulbs);m.position.set(x+Math.cos(a)*q,2.39,z+Math.sin(a)*q);scene.add(m)}
 const c=new THREE.Mesh(new THREE.CylinderGeometry(.34,1.25,1.45,36,1,true),new THREE.MeshBasicMaterial({color:0xbfdcea,transparent:true,opacity:.028,blending:THREE.AdditiveBlending,side:2,depthWrite:false}));c.position.set(x,1.66,z);scene.add(c);W3.cone=c}
counter('A',-4.6,-8.12,4.6,.6);box('A','steel',.62,.02,.42,-5.6,.925,-8.1);box('A','black',.5,.012,.32,-5.6,.935,-8.1);cyl('A','steel',.014,.014,.34,-5.6,1.08,-8.3);cyl('A','steel',.012,.012,.2,-5.6,1.25,-8.2,Math.PI/2);
for(let i=0;i<5;i++)jar('A',-3.9+i*.22,.925,-8.2,[1,1.25,.9,1.1,1.3][i]);
for(let i=0;i<3;i++){box('A','enamel',1.1,.72,.34,-6.2+i*1.16,1.95,-8.22);box('A','dsteel',.012,.66,.01,-6.2+i*1.16,1.95,-8.045);box('A','steel',.02,.14,.02,-6.14+i*1.16,1.76,-8.035)}
furn(-1.35,-6.3,.85,.5);box('A','steel',.85,.025,.5,-1.35,.92,-6.3);box('A','steel',.8,.02,.46,-1.35,.35,-6.3);for(const a of[-1,1])for(const b of[-1,1])cyl('A','steel',.014,.014,.9,-1.35+a*.39,.45,-6.3+b*.21);box('A','cloth',.7,.008,.38,-1.35,.937,-6.3);
for(let i=0;i<9;i++){const x=-1.62+i*.068;cyl('A','steel',.006,.004,.2+rnd(.05),x,.947,-6.3+rnd(-.02,.02),Math.PI/2,0,8);if(i%3===0){const t=new THREE.TorusGeometry(.017,.004,6,14);add('A','steel',t,x-.016,.947,-6.18,Math.PI/2);add('A','steel',t,x+.018,.947,-6.18,Math.PI/2)}else if(i%3===1)box('A','steel',.012,.003,.05,x,.946,-6.42)}
counter('A',1.06,-7.2,.66,1.9);W3.scanM=monitor('A',1.12,.92,-7.3,-Math.PI/2,.52,.4,0x9cc7d8);{const c=document.createElement('canvas');ART.ribs(c);W3.scanM.material.map=tex(c);W3.scanM.material.needsUpdate=true}
box('A','enamel',1.5,.9,.1,-.35,1.75,-8.34);W3.light1=sign('A',' ',.66,.8,-.7,1.75,-8.28,0,{bg:'#b9d3dd',glow:0x6d8890,clean:1});W3.light2=sign('A',' ',.66,.8,0,1.75,-8.28,0,{bg:'#b9d3dd',glow:0x6d8890,clean:1});{for(const[k,a]of[['light1','ribs'],['light2','heart']]){const c=document.createElement('canvas');ART[a](c);W3[k].material.map=tex(c)}}
sign('A','Before examination\nConfirm case number\nConfirm seal\nPhotograph, then record\nRecord what you see,\nnot what you think',.75,.62,-7.085,1.75,-3.4,Math.PI/2,{size:44,bg:'#d7d5c6'});counter('A',-6.8,-6,.6,1.7);box('A','steel',.36,.1,.3,-6.8,.98,-5.6);paperS('A',-6.75,.927,-6.4,.2);
sign('A','24-117',.34,.1,-1.76,.87,-4.985,Math.PI/2,{bg:'#e5dfc8'});box('A','steel',.02,1.6,.02,-4.6,.8,-6.2);box('A','steel',.36,.02,.28,-4.6,1.6,-6.2);cyl('A','steel',.13,.09,.06,-4.6,1.66,-6.2);
// Cold storage: 4 x 3 bank on the north wall
W3.drawers=[];for(let r=0;r<3;r++)for(let c=0;c<4;c++){const n=r*4+c+1,x=2.75+c*1.32,y=2.0-r*.76,g=new THREE.Group();g.position.set(x,y,-6.2);const q=(w,h,d,a,b,e,m)=>{const k=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mat(m,'K'));k.position.set(a,b,e);k.castShadow=k.receiveShadow=true;g.add(k)};q(1.24,.7,.06,0,0,0,'steel');q(1.08,.55,.012,0,0,.034,'steel');q(.05,.2,.05,.48,0,.06,'dsteel');q(.13,.045,.04,.44,0,.09,'steel');q(1.1,.03,1.6,0,-.2,-.82,'steel');for(const s of[-1,1])q(.04,.12,1.6,s*.55,-.16,-.82,'dsteel');
  const s=sign('K',String(n),.17,.12,-.42,.18,.045,0,{bg:'#dcd8c6'});scene.remove(s);g.add(s);if([2,5,8,11].includes(n)){const s2=sign('K',['','','24-109','','','24-112','','','24-115','','','24-116'][n],.24,.09,-.38,-.1,.045,0,{bg:'#cfc7a6'});scene.remove(s2);g.add(s2)}scene.add(g);W3.drawers[n]=g}
box('K','dsteel',5.5,2.42,.02,4.73,1.24,-6.26);box('K','dsteel',.12,2.5,.7,1.98,1.25,-6.55);box('K','dsteel',.12,2.5,.7,7.48,1.25,-6.55);box('K','dsteel',5.6,.5,.72,4.73,2.74,-6.56);solid(1.5,-7,8,-6.17);blob(4.73,-6.05,5.9,.7);
gurney('K',6.9,-2.1);W3.flatK=W3.flatAt('K',6.9,.87,-2.1);sign('K','Keep closed\nStore at 4 °C',.5,.24,7.885,1.7,-4.2,-Math.PI/2,{bg:'#8c2a22',fg:'#eee'});W3.tempSign=sign('K','4.0 °C',.4,.16,7.88,2.05,-4.2,-Math.PI/2,{bg:'#0b120f',fg:'#7fe0a0',glow:0x99aa99,clean:1});cyl('K','pipe',.05,.05,5.2,4.7,2.75,-2,0,Math.PI/2);
// Reception
counter('R',-9.3,-3.6,2.4,.7,'wood','wood',1.02);W3.cctvM=[monitor('R',-9.9,1.04,-3.55,Math.PI,.44,.3),monitor('R',-9.35,1.04,-3.55,Math.PI,.44,.3)];box('R','black',.44,.02,.16,-9.6,1.055,-3.82);paperS('R',-8.7,1.045,-3.7,.3);paperS('R',-8.55,1.049,-3.6,-.1);chair('R',-9.5,-4.6,0);
box('R','dsteel',2.6,2.5,.05,-11.6,1.25,-7.37);for(let i=0;i<16;i++)box('R','enamel',2.5,.13,.03,-11.6,.1+i*.152,-7.33);sign('R','Deliveries: ring and wait',1.2,.16,-11.6,2.66,-7.38,0);box('R','red',.13,.13,.08,-9.95,1.4,-7.36);cyl('R','steel',.09,.09,.05,-9.95,1.75,-7.34,Math.PI/2);
for(let i=0;i<3;i++){box('R','navy',.5,.05,.46,-13.55,.45,-3.8+i*.58);box('R','navy',.05,.42,.46,-13.8,.72,-3.8+i*.58);box('R','dsteel',.4,.4,.04,-13.55,.22,-3.8+i*.58)}furn(-13.6,-3.2,.55,1.75);
sign('R','County Medical Examiner\nNight intake 20:00 to 06:00',1.5,.4,-7.315,1.9,-5.4,-Math.PI/2);shelf('R',-7.55,-5.6,.4,1.8,1.3,2,'dsteel');for(let i=0;i<5;i++)box('R','card',.3,.22,.28,-7.55,.88,-6.25+i*.33);
// Changing
for(let i=0;i<6;i++){box('H','green',.46,1.9,.5,13.6,.98,-5.5+i*.48+.0,Math.PI/2);box('H','dsteel',.01,1.8,.006,13.345,.98,-5.26+i*.48);for(let k=0;k<3;k++)box('H','black',.008,.008,.22,13.344,1.65+k*.05,-5.5+i*.48);box('H','steel',.03,.1,.02,13.33,1,-5.36+i*.48)}furn(13.6,-4.3,.52,2.95,1.2);
furn(12.2,-4.3,.36,1.9);box('H','wood',.36,.05,1.9,12.2,.45,-4.3);box('H','dsteel',.05,.43,.05,12.2,.22,-5);box('H','dsteel',.05,.43,.05,12.2,.22,-3.6);
box('H','white',1.6,.18,.45,9.6,.86,-5.7);furn(9.6,-5.7,1.6,.5);for(const x of[9.2,10]){box('H','black',.5,.01,.3,x,.952,-5.7);cyl('H','steel',.013,.013,.2,x,1.04,-5.86)}cyl('H','pipe',.03,.03,.8,9.6,.4,-5.8);box('H','steel',1.5,.8,.02,9.6,1.65,-5.89);
shelf('H',8.35,-3.6,.45,1.4,1.7,3);for(let i=0;i<3;i++){box('H','white',.26,.12,.22,8.35,.72,-4+i*.38);box('H','scrub',.34,.14,.32,8.35,1.22,-4+i*.4)}W3.gown=new THREE.Mesh(new THREE.BoxGeometry(.05,1,.45),mat('scrub','H'));W3.gown.position.set(8.14,1.35,-2.3);scene.add(W3.gown);box('H','steel',.06,.03,.5,8.13,1.88,-2.3);
box('H','white',.42,.5,.14,11.9,1.65,-5.83);box('H','red',.22,.06,.01,11.9,1.67,-5.755);box('H','red',.06,.22,.01,11.9,1.67,-5.754);sign('H','Gown and gloves on\nbefore you enter the autopsy room',.9,.26,8.115,2.25,-3.6,Math.PI/2);
// Office
furn(-11.6,5.2,1.9,.85);box('O','wood',1.9,.05,.85,-11.6,.76,5.2);box('O','wood',.5,.7,.75,-12.25,.36,5.2);box('O','wood',.5,.7,.75,-10.95,.36,5.2);for(let i=0;i<3;i++)box('O','steel',.12,.015,.02,-10.95,.2+i*.22,4.81);W3.offM=monitor('O',-12,.785,5.35,Math.PI,.46,.3,0x263b45);chair('O',-11.6,6.1,Math.PI);paperS('O',-11.5,.79,5.1,.15);paperS('O',-11.4,.793,5.15,-.2);
box('O','black',.2,.06,.22,-10.95,.815,5.15);const ph=new THREE.CylinderGeometry(.025,.025,.22,10);add('O','black',ph,-10.95,.865,5.15,0,0,Math.PI/2);cyl('O','dsteel',.07,.08,.02,-12.4,.795,5.05);cyl('O','dsteel',.01,.01,.34,-12.4,.96,5.05);W3.deskL=new THREE.Mesh(new THREE.ConeGeometry(.11,.13,20,1,true),new THREE.MeshBasicMaterial({color:0xffd9a0,side:2}));W3.deskL.position.set(-12.4,1.16,5.05);scene.add(W3.deskL);
for(let i=0;i<4;i++){box('O','green',.5,1.35,.6,-13.55,.68,2+i*.52,Math.PI/2);for(let k=0;k<4;k++){box('O','dsteel',.006,.005,.46,-13.245,.33+k*.33,2+i*.52);box('O','steel',.02,.02,.12,-13.235,.22+k*.33,2+i*.52);box('O','paper',.006,.05,.09,-13.243,.28+k*.33,2+i*.52)}}furn(-13.55,2.78,.65,2.1,1.2);
box('O','wood',1.7,1,.03,-9.5,1.65,6.87);for(let i=0;i<9;i++)box('O','paper',rnd(.14,.24),rnd(.16,.28),.004,-10.15+(i%5)*.33+rnd(.05),1.45+(i/5|0)*.42,6.85);shelf('O',-8.35,4.6,.4,1.6,1.9,4,'wood');for(let i=0;i<34;i++)box('O',['navy','green','red','card','black'][i%5],.24,rnd(.22,.3),.04,-8.35,[.75,1.18,1.6][i%3]+.0,3.95+(i/3|0)*.115);
// Evidence
for(const[z,l]of[[2.6,'1955 to 1974'],[4.2,'1975 to 1994'],[5.75,'1995 onward']]){shelf('E',-7.1,z,1.4,.5,2.2,4);sign('E',l,.7,.12,-7.1,2.08,z-.27,Math.PI,{bg:'#d9d2b6'});for(let i=0;i<14;i++)if(rnd()>.12)box('E','card',.3,.27,.4,-7.6+(i%4)*.34,.29+(i/4|0)*.51,z)}
shelf('E',-3.4,3,.5,2.6,2.2,4);for(let i=0;i<22;i++)if(rnd()>.15)box('E','card',.4,.25,.32,-3.4,.28+(i/6|0)*.51,1.95+(i%6)*.4);furn(-4.9,5.9,1.5,.7);box('E','steel',1.5,.04,.7,-4.9,.86,5.9);for(const a of[-1,1])for(const b of[-1,1])box('E','dsteel',.04,.85,.04,-4.9+a*.7,.43,5.9+b*.3);cyl('E','dsteel',.012,.012,.4,-5.4,1.08,6.05);cyl('E','green',.04,.12,.12,-5.4,1.3,6);
W3.boxes={};for(const[k,x,y,z]of[['61',-6.55,1.31,2.5],['74',-7.25,.8,2.5],['89',-6.55,1.31,4.1],['58',-6.93,1.31,2.68]]){const m=new THREE.Mesh(new THREE.BoxGeometry(.32,.28,.38),mat('card','E'));m.position.set(x,y,z);m.castShadow=true;scene.add(m);const s=sign('E',{61:'61-014',74:'74-031',89:'89-007',58:'58-003'}[k],.22,.1,x,y,z-.195,Math.PI,{bg:'#efe8cf'});W3.boxes[k]={m,s}}
// Laboratory
counter('L',1.4,7.62,8,.62);counter('L',1.8,4.5,3,.85);counter('L',-2.62,5.6,.6,3);for(const x of[-1.6,4.4]){box('L','enamel',2,.7,.36,x,1.95,7.7);box('L','glass',1.9,.6,.01,x,1.95,7.51)}
{const x=1.2,z=4.5,y=.925;box('L','black',.18,.03,.24,x,y+.015,z);box('L','white',.05,.32,.06,x,y+.17,z+.09);box('L','white',.06,.07,.2,x,y+.33,z+.01);cyl('L','black',.02,.024,.14,x,y+.41,z-.1,-.6);cyl('L','black',.014,.018,.1,x,y+.24,z-.05);cyl('L','steel',.012,.012,.07,x+.02,y+.23,z-.03,.4);box('L','black',.14,.012,.13,x,y+.15,z-.03);cyl('L','dsteel',.028,.028,.12,x,y+.09,z+.09,0,Math.PI/2)}
W3.labM=monitor('L',2.3,.925,4.6,Math.PI,.52,.34,0x2b4a52);box('L','black',.42,.02,.15,2.3,.935,4.25);chair('L',2.3,3.6,0);W3.anaL=new THREE.Mesh(new THREE.BoxGeometry(.03,.03,.01),new THREE.MeshBasicMaterial({color:0x3cff80}));box('L','white',.9,.5,.5,3.2,1.17,7.6);box('L','black',.4,.2,.01,3.05,1.25,7.345);W3.anaL.position.set(3.45,1.28,7.34);scene.add(W3.anaL);
cyl('L','white',.18,.2,.24,.4,1.04,7.6);cyl('L','dsteel',.17,.17,.02,.4,1.17,7.6);for(let i=0;i<8;i++)jar('L',-1.4+i*.2,.925,7.72,.8+.08*(i%4));for(let i=0;i<3;i++){box('L','white',.24,.05,.1,1.9+i*.0,.95+0,4.75);cyl('L','red',.008,.008,.1,1.82+i*.06,1,4.75,0,0,8)}
furn(5.55,3,.75,.75);box('L','white',.75,1.9,.75,5.55,.97,3);box('L','glass',.02,1.3,.56,5.17,1.15,3);box('L','steel',.03,.4,.03,5.15,1.1,2.7);sign('L','Specimens',.4,.1,5.16,1.86,3,-Math.PI/2);sign('L','No unlabelled\nspecimens',.6,.3,-2.885,1.9,5.4,Math.PI/2,{bg:'#a88b31'});
// Generator
furn(10.6,4.7,2.6,1.2);box('G','dsteel',2.7,.16,1.2,10.6,.08,4.7);box('G','green',1.5,.85,.8,10.1,.62,4.7);cyl('G','green',.42,.42,.95,11.35,.62,4.7,0,Math.PI/2,26);for(let i=0;i<7;i++)box('G','dsteel',.05,.5,.84,9.5+i*.2,.65,4.7);cyl('G','pipe',.07,.07,1.9,9.7,2,4.7);for(let i=0;i<3;i++)cyl('G','dsteel',.09,.09,.16,9.7+i*.35,1.12,4.7);
box('G','dsteel',.9,1.2,.22,12.6,1.35,6.36);box('G','black',.7,.4,.02,12.6,1.65,6.24);W3.genL=new THREE.Mesh(new THREE.BoxGeometry(.05,.05,.02),new THREE.MeshBasicMaterial({color:0x551111}));W3.genL.position.set(12.9,1.3,6.24);scene.add(W3.genL);box('G','yellow',.12,.2,.08,12.4,1.15,6.22);
box('G','enamel',1.1,1.3,.18,7.4,1.4,6.38);for(let i=0;i<5;i++)box('G','black',.08,.14,.05,7+i*.2,1.35,6.27);sign('G','Emergency circuits: 2 at a time',.95,.14,7.4,1.95,6.28,Math.PI);sign('G','To start\n1  Fit main fuse\n2  Open fuel valve\n3  Prime until gauge is full\n4  Start',.8,.62,11.5,1.6,6.385,Math.PI,{size:46,left:1,bg:'#c9b25a'});
cyl('G','red',.32,.32,1.1,13.4,.75,3,0,0,24);furn(13.4,3,.7,.7);for(let i=0;i<4;i++)cyl('G','pipe',.045,.045,7.8,10,2.7,1.75+i*.16,0,Math.PI/2);
// Corridor
cyl('C','pipe',.055,.055,27.8,0,2.78,-1.02,0,Math.PI/2);cyl('C','pipe',.035,.035,27.8,0,2.72,-.88,0,Math.PI/2);box('C','dsteel',27.8,.09,.16,0,2.84,1.02);for(let i=0;i<14;i++)box('C','dsteel',.03,.2,.3,-13+i*2,2.87,-.97);gurney('C',-1.2,.9);W3.flatAt('C',-1.2,.87,.9);
for(const s of[-1,1]){box('C','dsteel',.06,2.2,1.5,s*13.88,1.1,0);box('C','enamel',.05,2.1,1.36,s*13.86,1.05,0);box('C','steel',.05,.05,1.1,s*13.8,1.02,0)}W3.exit=sign('C','EXIT',.5,.2,13.86,2.48,0,-Math.PI/2,{bg:'#0d3a20',fg:'#c9ffd8',glow:0x88aa88,clean:1});sign('C','Main entrance',.8,.18,-13.86,2.45,0,Math.PI/2);
for(const z of[-1.185,1.185])box('C','enamel',27.6,.1,.03,0,.95,z);cyl('C','red',.08,.08,.45,7.4,.95,-1.05);box('C','white',.3,.3,.12,-7.4,1.5,1.13);
box('C','dsteel',.4,.6,.1,8.6,1.5,1.14);
flush();
// people and set pieces
W3.ward=person('A',{who:'ward',glasses:1,pose:'table',look:1,nod:.34});W3.ward.position.set(-2.9,0,-5.95);
W3.bennett=person('R',{who:'bennett',cap:'police',pose:'hold',badge:1,look:1});W3.bennett.position.set(-10.6,0,-5.75);W3.bennett.rotation.y=.5;
W3.dan=person('A',{who:'daniel',pose:'table',nod:.4});W3.dan.position.set(-2.9,0,-4.1);W3.dan.rotation.y=Math.PI;W3.dan.traverse(q=>{q.layers.set(1);q.castShadow=false});
W3.wardK=person('K',{who:'ward',glasses:1,pose:'limp',still:1});W3.wardK.position.set(4.7,0,-5.35);W3.wardK.rotation.y=Math.PI;W3.wardK.traverse(q=>{q.layers.set(1);q.castShadow=false});
W3.wardReal=person('K',{who:'ward',glasses:1});W3.wardReal.position.set(4.2,0,-4.6);W3.wardReal.rotation.y=.2;
W3.body=W3.bodyAt('A',-2.9,.925,-5);W3.flat=W3.flatAt('A',-2.9,.925,-5);
{const g=People.make('ruth','A',{still:1,pose:'limp'}),R=g.userData.person;R.me.forEach(([m,n])=>m.visible=n==='arm');R.aim('lowerarm01.L','wrist.L',.12,-.42,.9);R.aim('wrist.L','finger3-1.L',.05,-1,.3);R.curl(.3);g.updateMatrixWorld(true);const e=R.B['lowerarm01.L'].getWorldPosition(new V3());g.position.set(-2.95-e.x,.95-e.y,-4.72-e.z);W3.hand=g}
{const g=new THREE.Group();g.position.set(-11.6,0,-6);scene.add(g);const q=(w,h,d,x,y,z,m)=>{const k=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mat(m,'R'));k.position.set(x,y,z);k.castShadow=true;g.add(k)};q(2.05,.04,.66,0,.84,0,'steel');q(1.9,.03,.6,0,.32,0,'steel');for(const a of[-1,1])for(const b of[-1,1]){q(.035,.78,.035,a*.9,.45,b*.28,'steel');q(.12,.12,.04,a*.9,.06,b*.28,'rubber')}const b=W3.bodyAt('R',0,.87,0);scene.remove(b);g.add(b);const f=W3.flatAt('R',0,.87,0);scene.remove(f);g.add(f);W3.gurR=g;W3.gurBody=b;W3.gurFlat=f;W3.gurBox=solid(-12.65,-6.35,-10.55,-5.65)}
W3.she={};for(const r in ROOMS){} // one figure, relit as it moves between rooms
W3.sheMake=()=>{const g=People.make('ruth','C',{pose:'limp',nod:.3});g.visible=false;W3.fig=g};
W3.sheMake();W3.figRoom='C';
W3.putFig=(x,z,ry,plain)=>{const g=W3.fig,r=roomAt(x,z);g.position.set(x,0,z);g.rotation.y=ry;g.visible=true;if(r!==W3.figRoom){g.userData.person.setRoom(r);W3.figRoom=r}g.traverse(q=>{q.layers.set(1);if(plain)q.layers.enable(0)})};
W3.cams={C:['Corridor east',[13.4,2.75,.9],[4,.6,0]],A:['Autopsy',[.9,2.8,-1.9],[-3.4,.7,-5.6]],K:['Cold storage',[7.6,2.8,-1.8],[3.3,.8,-5.6]],R:['Reception',[-7.7,2.8,-1.8],[-11.6,.6,-5.8]],L:['Laboratory',[5.6,2.8,7.4],[.6,.7,3.6]]};
W3.aim=(k,c=cctv)=>{const q=W3.cams[k];c.position.set(...q[1]);c.lookAt(...q[2])};
}
