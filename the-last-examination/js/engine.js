'use strict';
// Rendering, input, sound and movement. Knows nothing about the story.
const $=id=>document.getElementById(id), V3=THREE.Vector3;
const clamp=(v,a=0,b=1)=>Math.max(a,Math.min(b,v)), lerp=(a,b,t)=>a+(b-a)*t, rnd=(a=1,b)=>b===undefined?Math.random()*a:a+Math.random()*(b-a);
const wait=s=>new Promise(r=>setTimeout(r,s*1000));

// ---------- settings ----------
const CFG={sens:1,vol:.8,bright:1,calm:matchMedia('(prefers-reduced-motion:reduce)').matches,story:false,low:/Mobi|Android|iPhone|iPad/.test(navigator.userAgent)};
try{Object.assign(CFG,JSON.parse(localStorage.getItem('tle-cfg')||'{}'))}catch(e){}
const saveCfg=()=>{try{localStorage.setItem('tle-cfg',JSON.stringify(CFG))}catch(e){}};

// ---------- facility plan, metres. Each room is lit only by its own fixtures ----------
const WALL=.1, HIGH=3;
const ROOMS={
  C:{name:'Service corridor',x:[-14,14],z:[-1.3,1.3],l:[[-11.5,0],[-5.7,0],[0,0],[5.7,0],[11.5,0]],k:.75},
  R:{name:'Reception and intake',x:[-14,-7.2],z:[-7.5,-1.3],door:-10.5,l:[[-12,-4.4],[-9,-4.4]],k:.9},
  A:{name:'Autopsy room',x:[-7.2,1.5],z:[-8.5,-1.3],door:-3,l:[[-5.4,-3],[-.4,-3],[-5.4,-7],[-.4,-7]],k:.62},
  K:{name:'Cold storage',x:[1.5,8],z:[-7,-1.3],door:4.7,l:[[3.2,-3.6],[6.4,-3.6]],k:.85},
  H:{name:'Changing area',x:[8,14],z:[-6,-1.3],door:11,l:[[11,-3.6]],k:1.2},
  O:{name:'Staff office',x:[-14,-8],z:[1.3,7],door:-11,l:[[-11,3.9]],k:.8,warm:1},
  E:{name:'Evidence room',x:[-8,-3],z:[1.3,6.5],door:-5.5,l:[[-5.5,3.8]],k:.85},
  L:{name:'Laboratory',x:[-3,6],z:[1.3,8],door:1.5,l:[[-1,3.6],[4,3.6],[1.5,6.4]],k:.75},
  G:{name:'Generator room',x:[6,14],z:[1.3,6.5],door:10,l:[[8,3.9],[12,3.9]],k:.6,warm:1}};
for(const id in ROOMS){const r=ROOMS[id];r.id=id;r.south=r.z[0]>0;r.power=1;r.red=0;r.flick=0;
  r.u={uL:{value:[...Array(5)].map((_,i)=>new V3(r.l[i]?r.l[i][0]:0,2.82,r.l[i]?r.l[i][1]:0))},uF:{value:[0,0,0,0,0]},uC:{value:new THREE.Color(1,1,1)},
    uAmb:{value:new THREE.Color(.01,.01,.012)},uLo:{value:new V3(r.x[0],0,r.z[0])},uHi:{value:new V3(r.x[1],HIGH,r.z[1])}};r.mats=[]}
const roomAt=(x,z)=>{for(const id in ROOMS){const r=ROOMS[id];if(x>=r.x[0]&&x<=r.x[1]&&z>=r.z[0]&&z<=r.z[1])return id}return'C'};

// ---------- renderer ----------
const renderer=new THREE.WebGLRenderer({canvas:$('view'),powerPreference:'high-performance'});
renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
const scene=new THREE.Scene();scene.background=new THREE.Color(0x010203);
const cam=new THREE.PerspectiveCamera(68,1,.05,40);cam.rotation.order='YXZ';scene.add(cam);
const cctv=new THREE.PerspectiveCamera(82,1,.05,40);cctv.layers.enable(1);
const torch=new THREE.SpotLight(0xfff0d8,0,17,.5,.65,1.3);torch.castShadow=true;torch.shadow.mapSize.set(1024,1024);torch.shadow.bias=-.002;torch.shadow.camera.near=.2;
cam.add(torch,torch.target);torch.position.set(.18,-.16,0);torch.target.position.set(0,-.05,-4);
const lamp=new THREE.SpotLight(0xeaf4ff,1.25,7,.62,.75,1.1);lamp.castShadow=true;lamp.shadow.mapSize.set(1024,1024);lamp.shadow.bias=-.001;
lamp.position.set(-2.9,2.35,-5);lamp.target.position.set(-2.9,0,-4.95);scene.add(lamp,lamp.target);

// a small lit box stands in for reflections on steel
{const s=new THREE.Scene(),b=(w,h,d,x,y,z,c)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),new THREE.MeshBasicMaterial({color:c,side:2}));m.position.set(x,y,z);s.add(m)};
 b(10,5,10,0,0,0,0x22282b);b(3,.1,.6,-2,2.4,0,0xffffff);b(3,.1,.6,2,2.4,2,0xffffff);b(1,3,.1,3,-1,-4.8,0x050607);b(10,.1,10,0,-2.4,0,0x0c0e0f);
 const p=new THREE.PMREMGenerator(renderer);scene.environment=p.fromScene(s,.04).texture;p.dispose()}

const roomLight=`{vec3 q=min(vWP-uLo,uHi-vWP);float a=min(q.x,q.y),b=max(q.x,q.y);float ao=.38+.62*smoothstep(-.02,.75,max(a,min(b,q.z)));
IncidentLight rl;rl.visible=true;for(int i=0;i<5;i++){if(uF[i]<=0.)continue;vec3 dv=(viewMatrix*vec4(uL[i],1.)).xyz-geometry.position;float d2=dot(dv,dv);
rl.direction=normalize(dv);rl.color=uC*uF[i]*ao*(3.4/(1.+d2*.62));RE_Direct(rl,geometry,material,reflectedLight);}
reflectedLight.indirectDiffuse+=uAmb*ao*material.diffuseColor;}`;
function litMat(room,o,flesh){ // a standard material that also receives its room's fixtures
  const m=new THREE.MeshStandardMaterial(Object.assign({roughness:.8,metalness:0},o));m.shadowSide=THREE.DoubleSide;const u=ROOMS[room].u;
  m.onBeforeCompile=s=>{Object.assign(s.uniforms,u);
    s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vWP;').replace('#include <project_vertex>','#include <project_vertex>\nvWP=(modelMatrix*vec4(transformed,1.)).xyz;');
    s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vWP;uniform vec3 uL[5];uniform float uF[5];uniform vec3 uC,uAmb,uLo,uHi;').replace('#include <lights_fragment_begin>','#include <lights_fragment_begin>\n'+(flesh?roomLight.replace('RE_Direct(rl',`float wr=dot(geometry.normal,rl.direction);reflectedLight.directDiffuse+=rl.color*diffuseColor.rgb*vec3(.5,.16,.09)*${flesh.toFixed(2)}*(clamp((wr+.45)/1.45,0.,1.)-clamp(wr,0.,1.));RE_Direct(rl`):roomLight))};
  m.customProgramCacheKey=()=>'room'+(flesh||'');m.userData.env=o.metalness?1:.35;ROOMS[room].mats.push(m);return m}

// post: glow, grain, vignette, lens split, camera look
const quad=new THREE.Mesh(new THREE.PlaneGeometry(2,2)),qs=new THREE.Scene(),qc=new THREE.OrthographicCamera(-1,1,1,-1,0,1);quad.frustumCulled=false;qs.add(quad);
const vs='varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}';
const blurM=new THREE.ShaderMaterial({uniforms:{t:{value:null},d:{value:new THREE.Vector2()},k:{value:0}},vertexShader:vs,depthTest:false,
  fragmentShader:'varying vec2 v;uniform sampler2D t;uniform vec2 d;uniform float k;void main(){vec3 c=vec3(0);float w=0.;for(int i=-4;i<=4;i++){float g=exp(-float(i*i)*.12);c+=min(texture2D(t,v+d*float(i)).rgb,vec3(6.))*g;w+=g;}c/=w;gl_FragColor=vec4(max(c-k,0.),1.);}'});
const postM=new THREE.ShaderMaterial({uniforms:{t:{value:null},b:{value:null},time:{value:0},fear:{value:0},tv:{value:0},gain:{value:1}},vertexShader:vs,depthTest:false,
  fragmentShader:`varying vec2 v;uniform sampler2D t,b;uniform float time,fear,tv,gain;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233))+time)*43758.5453);}
void main(){vec2 c=v-.5,u=v;if(tv>.5){u=.5+c*(1.+dot(c,c)*.16);u.x+=(h(vec2(floor(v.y*160.),2.))-.5)*.003;}
u+=c*sin(time*3.)*fear*.012;float s=(.0006+fear*.005)*dot(c,c)*6.;
vec3 x=vec3(texture2D(t,u+c*s).r,texture2D(t,u).g,texture2D(t,u-c*s).b)+texture2D(b,u).rgb*.55;x*=gain;
x=clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);x=pow(x,vec3(1./2.2));x=mix(x,x*x*(3.-2.*x),tv>.5?.2:.6);
float l=dot(x,vec3(.3,.59,.11));x=mix(vec3(l),x,tv>.5?.12:.86);if(tv>.5)x=x*vec3(.86,1.,.93)+.03;
x*=1.-dot(c,c)*(1.05+fear*1.3);x+=(h(v*917.)-.5)*(tv>.5?.13:.045+fear*.05);gl_FragColor=vec4(x,1.);}`});
let rt,b1,b2,view={cam:null,tv:0};
function resize(){const w=innerWidth,h=innerHeight,q=CFG.low?Math.min(devicePixelRatio||1,1.25):Math.min(devicePixelRatio||1,1.5);renderer.setPixelRatio(1);renderer.setSize(w,h,false);
  const W=Math.max(2,w*q|0),H=Math.max(2,h*q|0),o={type:THREE.HalfFloatType,minFilter:THREE.LinearFilter,magFilter:THREE.LinearFilter};
  renderer.setSize(W,H,false);[rt,b1,b2].forEach(x=>x&&x.dispose());
  rt=renderer.capabilities.isWebGL2&&!CFG.low?new THREE.WebGLMultisampleRenderTarget(W,H,o):new THREE.WebGLRenderTarget(W,H,o);
  b1=new THREE.WebGLRenderTarget(W>>2,H>>2,o);b2=b1.clone();cam.aspect=cctv.aspect=w/h;cam.fov=w<h?80:68;cam.updateProjectionMatrix();cctv.updateProjectionMatrix();
  torch.castShadow=lamp.castShadow=!CFG.low}
addEventListener('resize',resize);resize();
function pass(m,to){quad.material=m;renderer.setRenderTarget(to);renderer.render(qs,qc)}
function draw(time,fear){const c=view.cam||cam;renderer.setRenderTarget(rt);renderer.render(scene,c);
  const w=b1.width,h=b1.height;blurM.uniforms.t.value=rt.texture;blurM.uniforms.k.value=.7;blurM.uniforms.d.value.set(1.4/w,0);pass(blurM,b1);
  blurM.uniforms.k.value=0;blurM.uniforms.t.value=b1.texture;blurM.uniforms.d.value.set(0,1.4/h);pass(blurM,b2);
  const u=postM.uniforms;u.t.value=rt.texture;u.b.value=b2.texture;u.time.value=time%97;u.fear.value=CFG.calm?fear*.4:fear;u.tv.value=view.tv;u.gain.value=1.2*CFG.bright*(view.tv||1);pass(postM,null)}

// fixtures: power 0..1, red 0/1, flick = unsteadiness
function lightRooms(t){for(const id in ROOMS){const r=ROOMS[id],u=r.u;let sum=0;
  for(let i=0;i<5;i++){let f=r.l[i]?r.power*r.k*.72:0;if(f&&r.red&&r.l.length>1&&i%2)f=0;
    if(f&&r.flick&&!r.red){const n=Math.sin(t*31+i*9)*Math.sin(t*17.3+i*4)*Math.sin(t*5.1+i);if(CFG.calm)f*=1-r.flick*.35;else if(n>1-r.flick*.95)f*=.08}
    if(r.dead&&r.dead[i])f=0;u.uF.value[i]=f;sum+=f}
  if(r.red)u.uC.value.setRGB(.95,.055,.035);else if(r.warm)u.uC.value.setRGB(1,.9,.74);else u.uC.value.setRGB(.8,.95,1);
  const a=sum/Math.max(1,r.l.length);u.uAmb.value.copy(u.uC.value).multiplyScalar(.13*a).addScalar(view.tv>1?.05:.006);
  for(const m of r.mats)m.envMapIntensity=m.userData.env*(.04+a*(r.red?.12:.75));
  if(r.tubes)r.tubes.forEach((m,i)=>m.color.copy(u.uC.value).multiplyScalar(.03+u.uF.value[i]*(r.red?2:3.4)))}}

// ---------- sound: all synthesised ----------
const Snd={ctx:null,on(){if(this.ctx){this.ctx.resume();return}
  try{const c=this.ctx=new(window.AudioContext||window.webkitAudioContext)();this.out=c.createGain();this.out.gain.value=CFG.vol;const k=c.createDynamicsCompressor();this.out.connect(k);k.connect(c.destination);
  const n=this.noiseBuf=c.createBuffer(1,c.sampleRate*3,c.sampleRate),d=n.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;
  const ir=c.createBuffer(2,c.sampleRate*1.8,c.sampleRate);for(let ch=0;ch<2;ch++){const x=ir.getChannelData(ch);for(let i=0;i<x.length;i++)x[i]=(Math.random()*2-1)*Math.pow(1-i/x.length,3.2)}
  this.verb=c.createConvolver();this.verb.buffer=ir;const vg=c.createGain();vg.gain.value=.35;this.verb.connect(vg);vg.connect(this.out);
  this.vent=this.loopNoise(240,.05);this.hum=this.loopTone([60,120,180],[.5,.35,.1],.03);this.buzz=this.loopTone([120,2400],[.4,.02],0);this.fridge=this.loopTone([47,94,141],[.6,.4,.2],0);
  this.gen=this.loopTone([31,62,93,124],[.5,.4,.3,.2],0,'sawtooth');this.dread=this.loopTone([36.7,38.9,55.2],[.6,.6,.3],0)}catch(e){this.ctx=null}},
  loopNoise(f,g){const c=this.ctx,s=c.createBufferSource(),l=c.createBiquadFilter(),a=c.createGain();s.buffer=this.noiseBuf;s.loop=true;l.type='lowpass';l.frequency.value=f;a.gain.value=g;s.connect(l);l.connect(a);a.connect(this.out);s.start();return a},
  loopTone(fs,gs,g,type='sine'){const c=this.ctx,a=c.createGain(),l=c.createBiquadFilter();l.type='lowpass';l.frequency.value=type==='sine'?6000:260;a.gain.value=g;l.connect(a);a.connect(this.out);fs.forEach((f,i)=>{const o=c.createOscillator(),k=c.createGain();o.type=type;o.frequency.value=f;k.gain.value=gs[i];o.connect(k);k.connect(l);o.start()});return a},
  set(n,g){if(this.ctx&&this[n])this[n].gain.setTargetAtTime(g,this.ctx.currentTime,.3)},
  vol(){if(this.ctx)this.out.gain.value=CFG.vol},
  bus(at,g){const c=this.ctx,a=c.createGain(),p=c.createStereoPanner?c.createStereoPanner():c.createGain();let k=1,pan=0;
    if(at){const dx=at.x-P.x,dz=at.z-P.z,d=Math.hypot(dx,dz);k=1/(1+d*.22);if(roomAt(at.x,at.z)!==P.room)k*=.6;pan=clamp((dx*Math.cos(P.yaw)-dz*Math.sin(P.yaw))/(d+.6),-1,1)}
    a.gain.value=g*k;if(p.pan)p.pan.value=pan*.85;a.connect(p);p.connect(this.out);p.connect(this.verb);return a},
  noise(at,{g=.3,f=800,q=1,t=.2,type='bandpass',d=0,a=.004}={}){if(!this.ctx)return;const c=this.ctx,n=c.currentTime+d,s=c.createBufferSource(),l=c.createBiquadFilter(),e=c.createGain();s.buffer=this.noiseBuf;l.type=type;l.frequency.value=f;l.Q.value=q;
    e.gain.setValueAtTime(0,n);e.gain.linearRampToValueAtTime(1,n+a);e.gain.exponentialRampToValueAtTime(.001,n+a+t);s.connect(l);l.connect(e);e.connect(this.bus(at,g));s.start(n,rnd(2));s.stop(n+a+t+.1)},
  tone(at,{g=.2,f=440,f2,t=.3,type='sine',d=0,a=.005}={}){if(!this.ctx)return;const c=this.ctx,n=c.currentTime+d,o=c.createOscillator(),e=c.createGain();o.type=type;o.frequency.setValueAtTime(f,n);if(f2)o.frequency.exponentialRampToValueAtTime(f2,n+a+t);
    e.gain.setValueAtTime(0,n);e.gain.linearRampToValueAtTime(1,n+a);e.gain.exponentialRampToValueAtTime(.001,n+a+t);o.connect(e);e.connect(this.bus(at,g));o.start(n);o.stop(n+a+t+.1)},
  step(at,g=.2){this.noise(at,{g,f:rnd(160,240),t:.09,type:'lowpass'});this.noise(at,{g:g*.35,f:rnd(1500,2300),t:.04,d:.02})},
  bare(at){this.noise(at,{g:.55,f:rnd(300,420),t:.13,type:'lowpass'})},
  door(at){this.noise(at,{g:.3,f:300,t:.5,q:3});this.tone(at,{g:.05,f:rnd(240,330),f2:rnd(180,420),t:.5,type:'sawtooth'});this.noise(at,{g:.35,f:140,t:.15,type:'lowpass',d:.45})},
  locked(at){for(let i=0;i<2;i++)this.noise(at,{g:.3,f:1300,t:.05,d:i*.13,q:4})},
  bang(at,g=.9){this.noise(at,{g,f:130,t:.7,type:'lowpass'});this.tone(at,{g:g*.7,f:74,f2:34,t:.6})},
  metal(at,g=.18){[523,811,1290,1874].forEach(f=>this.tone(at,{g:g/2,f:f*rnd(.98,1.02),t:.7}));this.noise(at,{g,f:3000,t:.06})},
  paper(){this.noise(null,{g:.14,f:3600,t:.16,q:.6})},click(at){this.noise(at,{g:.2,f:2200,t:.03,q:2})},
  shutter(){this.noise(null,{g:.3,f:2600,t:.04});this.noise(null,{g:.25,f:1700,t:.06,d:.09});this.tone(null,{g:.03,f:5200,f2:9000,t:1})},
  ring(at){for(let k=0;k<2;k++)for(let i=0;i<9;i++)this.tone(at,{g:.13,f:i%2?1180:930,t:.045,d:k*.55+i*.045,type:'triangle'})},
  bell(at){this.tone(at,{g:.3,f:660,t:1.2});this.tone(at,{g:.2,f:524,t:1.4,d:.35})},
  beat(g){this.tone(null,{g,f:58,f2:38,t:.16});this.tone(null,{g:g*.7,f:52,f2:36,t:.16,d:.22})},
  breath(at,g=.25){this.noise(at,{g,f:900,t:.9,a:.6,q:.8})},
  sting(g=.3){[61,64.6,92,97.5].forEach(f=>this.tone(null,{g:g/2,f,t:3,a:.05,type:'sawtooth'}));this.noise(null,{g:g*.4,f:500,t:2.2,a:.3})},
  power(){this.tone(null,{g:.35,f:120,f2:22,t:2.2,type:'sawtooth'});this.bang(null,.6)}};

// ---------- colliders, doors, interactables ----------
const walls=[],solids=[],doors={},hots=[];
function hot(id,room,box,label,act){const h={id,room,min:new V3(box[0],box[1],box[2]),max:new V3(box[3],box[4],box[5]),label,act};hots.push(h);return h}
const ho=(id,room,x,y,z,s,label,act)=>{const[a,b,c]=typeof s==='number'?[s,s,s]:s;return hot(id,room,[x-a/2,y-b/2,z-c/2,x+a/2,y+b/2,z+c/2],label,act)};
function rayBox(o,d,mn,mx){let a=0,b=1e9;for(const k of['x','y','z']){const i=1/d[k];let p=(mn[k]-o[k])*i,q=(mx[k]-o[k])*i;if(p>q)[p,q]=[q,p];a=Math.max(a,p);b=Math.min(b,q);if(a>b)return -1}return a}

// ---------- player ----------
const P={x:11,y:1.62,z:-3.6,yaw:0,pitch:0,room:'H',move:0,bob:0,light:false,quiet:false,still:0,eye:1.62};
const keys={},inp={dx:0,dy:0,mx:0,my:0};
let frozen=true; // set by story when a panel, line or card is up
let onUse=()=>{},onKey=()=>{},onLost=()=>{},canLook=()=>false;
const canvas=$('view');let isTouch=false,dragging=false;
function grab(){if(isTouch)return;try{const p=canvas.requestPointerLock();if(p&&p.catch)p.catch(()=>{})}catch(e){}}
const locked=()=>document.pointerLockElement===canvas;
addEventListener('keydown',e=>{if(e.code==='Tab'&&!$('hud').hidden&&$('panel').hidden)e.preventDefault();if(e.target.tagName==='INPUT')return;if(!e.repeat)onKey(e);keys[e.code]=true;if(/Arrow|Space/.test(e.code)&&e.target===document.body)e.preventDefault()});
addEventListener('keyup',e=>keys[e.code]=false);addEventListener('blur',()=>{for(const k in keys)keys[k]=false});
document.addEventListener('pointerlockchange',()=>{if(!locked())onLost()});
document.addEventListener('mousemove',e=>{if(!isTouch&&(locked()||dragging)&&canLook()){inp.dx+=clamp(e.movementX,-200,200);inp.dy+=clamp(e.movementY,-200,200)}});
let downAt=0,moved=0;
canvas.addEventListener('mousedown',e=>{if(isTouch)return;if(locked()){if(e.button===0)onUse();return}dragging=true;downAt=performance.now();moved=0});
addEventListener('mousemove',e=>{if(dragging)moved+=Math.abs(e.movementX)+Math.abs(e.movementY)});
addEventListener('mouseup',()=>{if(dragging&&!locked()){dragging=false;if(performance.now()-downAt<300&&moved<6){onUse();if(canLook())grab()}}});
let lookId=null,lx,ly;
addEventListener('pointerdown',e=>{if(e.pointerType==='touch'&&!isTouch){isTouch=true;document.documentElement.classList.add('touch')}},true);
canvas.addEventListener('touchstart',e=>{const t=e.changedTouches[0];lookId=t.identifier;lx=t.clientX;ly=t.clientY},{passive:true});
canvas.addEventListener('touchmove',e=>{for(const t of e.changedTouches)if(t.identifier===lookId){if(canLook()){inp.dx+=(t.clientX-lx)*2.1;inp.dy+=(t.clientY-ly)*2.1}lx=t.clientX;ly=t.clientY}},{passive:true});
{const st=$('stick'),k=st.firstElementChild;let id=null;const mv=e=>{for(const t of e.changedTouches)if(t.identifier===id){const r=st.getBoundingClientRect();let x=(t.clientX-r.left-60)/46,y=(t.clientY-r.top-60)/46;const m=Math.hypot(x,y);if(m>1){x/=m;y/=m}inp.mx=x;inp.my=y;k.style.transform=`translate(${x*36}px,${y*36}px)`}};
 st.addEventListener('touchstart',e=>{id=e.changedTouches[0].identifier;mv(e);e.preventDefault()});st.addEventListener('touchmove',e=>{mv(e);e.preventDefault()});for(const n of['touchend','touchcancel'])st.addEventListener(n,()=>{id=null;inp.mx=inp.my=0;k.style.transform=''})}

function hitSolid(x,z,r){const t=b=>x>b[0]-r&&x<b[2]+r&&z>b[1]-r&&z<b[3]+r;for(const b of walls)if(t(b))return b;for(const b of solids)if(!b.off&&t(b))return b;for(const k in doors){const d=doors[k];if(d.open<.6&&t(d.box))return d.box}return null}
function movePlayer(dt){
  const s=.0021*CFG.sens;P.yaw-=inp.dx*s;P.pitch=clamp(P.pitch-inp.dy*s,-1.35,1.35);inp.dx=inp.dy=0;P.move=0;
  if(!frozen){if(keys.ArrowLeft)P.yaw+=dt*1.9;if(keys.ArrowRight)P.yaw-=dt*1.9;
    let f=(keys.KeyW||keys.ArrowUp?1:0)-(keys.KeyS||keys.ArrowDown?1:0)-inp.my,r=(keys.KeyD?1:0)-(keys.KeyA?1:0)+inp.mx;const m=Math.hypot(f,r);
    if(m>.12){if(m>1){f/=m;r/=m}const run=(keys.ShiftLeft||keys.ShiftRight||(isTouch&&m>.97))&&!P.quiet,v=P.quiet?1.05:run?3.7:2.2;P.move=P.quiet?.25:run?2:1;
      const dx=(-Math.sin(P.yaw)*f+Math.cos(P.yaw)*r)*v*dt,dz=(-Math.cos(P.yaw)*f-Math.sin(P.yaw)*r)*v*dt,R=.24;
      if(!hitSolid(P.x+dx,P.z,R))P.x+=dx;if(!hitSolid(P.x,P.z+dz,R))P.z+=dz;
      const b=P.bob;P.bob+=dt*v*2.05;if(Math.floor(b/Math.PI)!==Math.floor(P.bob/Math.PI))Snd.step(null,P.quiet?.03:run?.22:.13)}}
  P.still=P.move?0:P.still+dt;P.eye=lerp(P.eye,P.quiet?1.05:1.62,1-Math.exp(-dt*9));P.room=roomAt(P.x,P.z);
  cam.position.set(P.x,P.eye+Math.sin(P.bob*2)*(CFG.calm?0:.018),P.z);cam.rotation.set(P.pitch,P.yaw,CFG.calm?0:Math.sin(P.bob)*.003)}
const _d=new V3();
function pickHot(){cam.getWorldDirection(_d);const o=cam.position;let best=null,bd=2.5;
  for(const h of hots){if(h.room!==P.room&&!h.any)continue;const l=typeof h.label==='function'?h.label():h.label;if(!l)continue;const t=rayBox(o,_d,h.min,h.max);if(t>=0&&t<bd){bd=t;best=h;h.text=l}}
  if(best&&best.any!==1)for(const b of walls){const t=rayBox(o,_d,{x:b[0],y:0,z:b[1]},{x:b[2],y:b[4]?2.1:HIGH,z:b[3]});if(t>=0&&t<bd-.15)return null}
  return best}
