'use strict';
// Evidence photographs, radiographs and micrographs, drawn in code so they can change later.
const ART={};
{const W=640,H=440;
const seed=n=>()=>(n=(n*16807)%2147483647)/2147483647;
const grey=(l,w=0)=>`rgb(${l+w|0},${l|0},${l-w*.8|0})`;
function limb(c,pts,w,lo,hi,ox=-.13,oy=-.16){c.lineCap=c.lineJoin='round';for(let k=0;k<=16;k++){const t=k/16;c.lineWidth=w*(1-t*.93);c.strokeStyle=grey(lerp(lo,hi,Math.pow(t,.8)),5);c.beginPath();pts.forEach((p,i)=>c[i?'lineTo':'moveTo'](p[0]+ox*w*t*.6,p[1]+oy*w*t*.6));c.stroke()}}
function curve(c,p,w,col){c.lineWidth=w;c.strokeStyle=col;c.lineCap='round';c.beginPath();c.moveTo(p[0],p[1]);for(let i=2;i<p.length;i+=4)c.quadraticCurveTo(p[i],p[i+1],p[i+2],p[i+3]);c.stroke()}
function bg(c){const g=c.createRadialGradient(W*.45,H*.4,40,W/2,H/2,W*.62);g.addColorStop(0,'#5a6062');g.addColorStop(1,'#15181a');c.fillStyle=g;c.fillRect(0,0,W,H);const r=seed(5);for(let i=0;i<260;i++){c.fillStyle=`rgba(255,255,255,${r()*.035})`;c.fillRect(0,r()*H,W,1)}}
function finish(c,label,n){const r=seed(n||9);for(let i=0;i<9000;i++){const l=r()*255|0;c.fillStyle=`rgba(${l},${l},${l},.07)`;c.fillRect(r()*W,r()*H,2,2)}
  const g=c.createRadialGradient(W/2,H/2,H*.35,W/2,H/2,W*.64);g.addColorStop(0,'transparent');g.addColorStop(1,'#000b');c.fillStyle=g;c.fillRect(0,0,W,H);
  if(label){c.fillStyle='#e8e6da';c.fillRect(24,H-52,230,28);c.fillStyle='#111';for(let i=0;i<=22;i++)c.fillRect(30+i*10,H-52,1.5,i%5?8:14);c.font='bold 12px monospace';c.fillText(label,32,H-29)}}
const PIC={};if(window.PHOTOS)for(const k in PHOTOS){PIC[k]=new Image();PIC[k].src=PHOTOS[k]}
const shot=(name,label,alt,after)=>(cv,v)=>{const i=PIC[v&&alt?alt:name],go=()=>{const R=1.4;cv.width=W*R;cv.height=H*R;const c=cv.getContext('2d');c.scale(R,R);c.drawImage(i,0,0,W,H);if(after)after(c);finish(c,label,7)};if(i.complete&&i.naturalWidth)go();else i.addEventListener('load',go,{once:true})};
const mk=f=>(cv,v)=>{cv.width=W;cv.height=H;const c=cv.getContext('2d');c.save();f(c,v||0);c.restore()};
function sheet(c,y,dy=0){const r=seed(31);c.fillStyle='#aab0b1';c.beginPath();c.moveTo(0,H);c.lineTo(0,y);c.quadraticCurveTo(W/2,y+dy,W,y);c.lineTo(W,H);c.fill();for(let i=0;i<26;i++){const x=r()*W;curve(c,[x,y+dy*.6+r()*20,x+r()*60-30,y+60,x+r()*120-60,H],4+r()*16,`rgba(${r()>.5?'235,240,240':'60,66,68'},.12)`)}}
ART.face=shot('face','24-117  FACE','face_b');
ART.hands=shot('hand','24-117  R HAND');
ART.wrists=shot('wrist','24-117  L WRIST','wrist_b');
ART.scar=shot('chest','24-117  UPPER CHEST',0,c=>sheet(c,322,14));
ART.feet=shot('feet','24-117  SOLES',0,c=>sheet(c,300,8));
ART.temp=mk(c=>{bg(c);limb(c,[[640,350],[430,250]],40,30,90);c.fillStyle='#23292b';c.beginPath();c.moveTo(110,90);c.lineTo(450,90);c.lineTo(470,330);c.lineTo(90,330);c.fill();c.fillStyle='#8fa394';c.fillRect(134,120,292,130);c.fillStyle='#10201a';c.font='bold 104px monospace';c.fillText('31.0',146,218);c.font='bold 22px monospace';c.fillText('°C CORE    STABLE',152,242);
  ['HOLD','PROBE 1','LOG'].forEach((t,i)=>{c.fillStyle='#4b5558';c.fillRect(134+i*102,274,88,34);c.fillStyle='#dfe5e2';c.font='14px monospace';c.fillText(t,144+i*102,296)});finish(c,'',8)});
function xr(c){c.fillStyle='#020509';c.fillRect(0,0,W,H);const g=c.createRadialGradient(320,230,40,320,230,330);g.addColorStop(0,'#28465a');g.addColorStop(.6,'#12222f');g.addColorStop(1,'#020509');c.fillStyle=g;c.fillRect(70,0,500,H);c.shadowColor='#bfe4ff';c.shadowBlur=9}
function ribs(c,cut){for(let i=0;i<8;i++)for(const s of[-1,1]){const y=52+i*42,r=122+i*9;curve(c,[320+s*16,y,320+s*r*1.2,y-22,320+s*r,y+62],9,'rgba(196,226,240,.42)');curve(c,[320+s*r,y+62,320+s*r*.8,y+88,320+s*70,y+74],10,'rgba(200,230,244,.55)');
   if(cut&&i>0){const x=320+s*88,Y=y+76;c.fillStyle='#eafaff';c.beginPath();c.ellipse(x,Y,10,8,0,0,7);c.fill();c.fillStyle='#0a1620';c.fillRect(x-1.5,Y-9,3,18)}}
  for(let i=0;i<11;i++){c.fillStyle='rgba(196,226,240,.35)';c.fillRect(300,20+i*38,40,28)}curve(c,[320,60,230,30,120,70],13,'rgba(200,230,244,.6)');curve(c,[320,60,410,30,520,70],13,'rgba(200,230,244,.6)')}
ART.ribs=mk(c=>{xr(c);ribs(c,1);finish(c,'',11);c.fillStyle='#d6eefa';c.font='15px monospace';c.fillText('24-117  CHEST AP',26,30);c.fillText('R',40,H-30)});
ART.lungs=mk(c=>{xr(c);for(const s of[-1,1]){c.fillStyle='rgba(2,6,10,.82)';c.beginPath();c.moveTo(320+s*40,70);c.bezierCurveTo(320+s*150,50,320+s*190,250,320+s*170,360);c.quadraticCurveTo(320+s*90,320,320+s*50,356);c.fill();for(let i=0;i<7;i++)curve(c,[320+s*48,190,320+s*(80+i*6),170+i*14,320+s*(100+i*9),110+i*34],2,'rgba(190,220,236,.3)')}ribs(c,0);finish(c,'',12);c.fillStyle='#d6eefa';c.font='15px monospace';c.fillText('24-117  LUNG FIELDS',26,30)});
ART.heart=mk(c=>{xr(c);c.fillStyle='rgba(196,226,240,.55)';c.beginPath();c.moveTo(290,130);c.bezierCurveTo(250,180,236,280,330,330);c.bezierCurveTo(430,340,450,270,390,200);c.bezierCurveTo(370,160,350,130,290,130);c.fill();curve(c,[318,140,320,40,372,60],24,'rgba(196,226,240,.5)');curve(c,[372,60,404,80,398,330],14,'rgba(196,226,240,.3)');curve(c,[320,170,290,240,330,310],2,'#e8f7ff88');curve(c,[340,176,390,240,372,300],2,'#e8f7ff88');finish(c,'',13);c.fillStyle='#d6eefa';c.font='15px monospace';c.fillText('24-117  HEART: chambers, valves, coronaries patent',26,30)});
ART.weights=mk(c=>{c.fillStyle='#cfd4d1';c.fillRect(0,0,W,H);c.strokeStyle='#8a918e';c.lineWidth=10;c.strokeRect(5,5,W-10,H-10);c.fillStyle='#1b2a55';c.font='bold 30px "Courier Prime",monospace';c.fillText('24-117   WEIGHTS (g)',46,66);[['HEART','274'],['LIVER','1412'],['BRAIN','1318'],['R LUNG','391'],['L LUNG','348']].forEach((r,i)=>{c.fillText(r[0],60,130+i*54);c.fillText(r[1],400,130+i*54);c.fillStyle='#1b2a5544';c.fillRect(46,142+i*54,540,2);c.fillStyle='#1b2a55'});finish(c,'',14)});
ART.slide=mk(c=>{c.fillStyle='#e9d3dc';c.fillRect(0,0,W,H);const r=seed(77);for(let i=0;i<150;i++){const x=r()*W,y=r()*H;curve(c,[x,y,x+40,y+r()*30-15,x+80+r()*50,y+r()*20],3+r()*7,`rgba(214,120,150,${.15+r()*.3})`)}
  c.fillStyle='#f6ecee';c.beginPath();c.moveTo(250,0);c.quadraticCurveTo(290,200,240,H);c.lineTo(330,H);c.quadraticCurveTo(370,220,318,0);c.fill();
  for(let i=0;i<520;i++){const s=r()>.5?1:-1,x=300+s*(40+Math.pow(r(),2)*230),y=r()*H;c.fillStyle='#4a2a78';c.beginPath();c.arc(x,y,3.6,0,7);c.arc(x+4,y+2,3,0,7);c.arc(x+1,y+5,2.8,0,7);c.fill()}
  for(let i=0;i<240;i++){const x=r()*W,y=r()*H;c.fillStyle='rgba(206,62,70,.62)';c.beginPath();c.arc(x,y,6,0,7);c.fill();c.fillStyle='#f3c5c9aa';c.beginPath();c.arc(x,y,2.4,0,7);c.fill()}});
}
