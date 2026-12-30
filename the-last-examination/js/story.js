'use strict';
// ---------- state ----------
const fresh=()=>({step:'c1_ppe',f:{},ev:[],docs:[],photos:{},rec:{},good:0,asked:0,ent:0,batt:100,torch:false,warm:0,power:[],min:1422,p:[11,-3,0],picked:{}});
let S=fresh(),started=false,tFear=0,fear=0,now=0,busy=false;
const readSave=()=>{try{return JSON.parse(localStorage.getItem('tle-save'))}catch(e){return null}};
const save=()=>{S.p=[P.x,P.z,P.yaw];try{localStorage.setItem('tle-save',JSON.stringify(S))}catch(e){}};
const has=e=>S.ev.includes(e);
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const clock=(m=S.min)=>{m=Math.floor(m)%1440;return String(m/60|0).padStart(2,'0')+':'+String(m%60).padStart(2,'0')};
let toastT;function toast(t,s=3.5){const e=$('toast');e.textContent=t;e.classList.add('on');clearTimeout(toastT);toastT=setTimeout(()=>e.classList.remove('on'),s*1000)}
function gain(id){if(has(id))return;S.ev.push(id);toast('Added to casebook: '+EV[id][0]);Snd.paper()}

// ---------- objectives. min = clock when the step begins ----------
const STEPS={
 c1_ppe:['H','Put on a gown and gloves',1422],c1_bell:['R','Answer the intake bell',1428],c1_ward:['A','Take the paperwork to Dr. Ward',1440],c1_exam:['A','Carry out the external examination',1446],c1_phone:['O','Answer the office telephone',1490],
 c2_ward:['A','Go back to the autopsy room',1505],c2_exam:['A','Read the films on the light box',1512],c2_spec:['A','Collect and label three specimens at the instrument trolley',1535],c2_log:['L','Log the specimens at the laboratory fridge',1545],c2_micro:['L','Examine the scar tissue under the microscope',1552],c2_back:['A','Tell Dr. Ward what the slide shows',1562],
 c3_lab:['L','Read the results on the laboratory computer',1570],c3_files:['E','Find the three archived cases Dr. Ward marked',1582],c3_pat:['E','Compare the files at the evidence table',1594],c3_cctv:['R','Check the intake recording at the security desk',1602],c3_ward:['A','Confront Dr. Ward',1610],
 c4_fuse:['H','Find a spare main fuse',1653],c4_gen:['G','Start the generator',1658],c4_pow:['G','Choose which circuits to power',1662],c4_cam:['R','Find Dr. Ward on the cameras',1664],c4_draw:['K','Search cold storage where he was standing',1670],c4_find:['O','Find what Dr. Ward was hiding',1676],
 c5_board:['O','Lay out the evidence at the office desk',1725],c5_rep:['A','Write the final report beside the table',1732]};
const CH={c1:['Chapter 1','The Arrival'],c2:['Chapter 2','Internal Evidence'],c3:['Chapter 3','The Contradictions'],c4:['Chapter 4','The Morgue Is Not Empty'],c5:['Chapter 5','The Final Diagnosis']};
const at=(...s)=>s.includes(S.step), ch=()=>+S.step[1], idx=()=>Object.keys(STEPS).indexOf(S.step), past=s=>idx()>Object.keys(STEPS).indexOf(s);
async function go(step){const c0=S.step.slice(0,2);S.step=step;S.min=Math.max(S.min,STEPS[step][2]);if(step.slice(0,2)!==c0)await chapter(step.slice(0,2));sync();save();hud();Snd.click()}
async function chapter(c){const k=$('card');busy=true;k.style.opacity=0;k.hidden=false;$('cardA').textContent=CH[c][0];$('cardB').textContent=CH[c][1];$('cardC').textContent=clock();await wait(.05);k.style.opacity=1;await wait(CFG.fast?.05:2.9);sync();k.style.opacity=0;await wait(CFG.fast?.05:1);k.hidden=true;busy=false}
function hud(){const s=STEPS[S.step];$('objRoom').textContent=ROOMS[s[0]].name;$('objText').textContent=s[1];
  let sub='';if(S.step==='c3_files')sub=['c61','c74','c89'].filter(has).length+' of 3 found';
  if(S.step==='c4_find'){sub=(has('statement')?'':'His desk drawer. ')+(has('ledger')?'':'Whatever is missing from the evidence room. ');$('objText').textContent=has('statement')||has('ledger')?'Keep searching, or go to the autopsy room when you are ready':s[1]}
  if(ch()===4&&past('c4_pow')&&!S.power.includes('cold'))sub+=(sub?' · ':'')+(S.f.spoiled?'Specimens spoiled':'Specimens warming: '+Math.round(S.warm/300*100)+'%');$('objSub').textContent=sub}

// ---------- world follows state ----------
const PWR={door:'Door access',cctv:'Cameras',cold:'Refrigeration',hall:'Corridor lighting',lab:'Laboratory'};
function sync(){const c=ch(),dark=c===4&&!past('c4_gen'),p=k=>S.power.includes(k);
  W3.gown.visible=S.step==='c1_ppe';
  const wheeled=past('c1_bell');W3.gurR.visible=!wheeled;W3.gurBox.off=wheeled;W3.gurFlat.visible=false;W3.gurBody.visible=true;W3.bennett.visible=!wheeled&&S.f.met!==2;
  W3.ward.visible=c<4;W3.dan.visible=S.step==='c3_cctv';W3.wardK.visible=c===4&&past('c4_pow');W3.wardReal.visible=false;
  W3.body.visible=wheeled&&(c<4||c===5);W3.hand.visible=past('c2_micro')&&c<4;W3.flat.visible=wheeled&&!W3.body.visible;W3.flat.position.y=.925;
  W3.fig.visible=false;
  for(const b of['61','74','89'])W3.boxes[b].m.visible=W3.boxes[b].s.visible=!has('c'+b);W3.boxes['58'].m.visible=W3.boxes['58'].s.visible=!has('ledger')&&has('c61');
  for(const id in ROOMS){const r=ROOMS[id];r.power=1;r.red=0;r.dead=null;r.flick=c===1?0:c===2?.12:c===3?.3:0;
    if(c===4){r.red=1;r.power=dark?(id==='C'||id==='G'?.32:.12):.55;if(!dark){if(id==='C'&&p('hall')||id==='L'&&p('lab')||id==='R'&&p('cctv')){r.red=0;r.power=.5;r.flick=.35}if(id==='G'){r.red=0;r.power=.7}}}
    if(c===5){r.power=.32;r.flick=.35;r.red=id==='A'||id==='O'?0:1}}
  if(c===2)ROOMS.C.dead={3:1};if(c===3)ROOMS.C.dead={3:1,1:1};if(c<4)ROOMS.O.power=.55;
  for(const k in doors)doors[k].locked=null;
  if(c<3||S.step==='c3_lab')doors.E.locked='Card access. Dr. Ward holds the card.';if(S.step==='c1_ppe')doors.A.locked='Gown and gloves first.';
  if(c===4&&!p('door')){doors.E.locked='The card reader is dead. Door access has no power.';doors.O.locked=doors.E.locked}
  if(c===4)for(const k of['E','O'])if(doors[k].locked)doors[k].want=0;
  W3.drawers[9].position.z=S.f.d9?-5.35:-6.2;W3.drawers[6].position.z=c===2&&past('c2_spec')||c===3?-5.7:-6.2;
  lamp.intensity=c===4?0:c===5?.95:1.25;W3.bulbs.color.setScalar(c===4?.03:5);W3.cone.visible=c!==4;lamp.shadow.autoUpdate=false;lamp.shadow.needsUpdate=true;
  W3.genL.material.color.set(c===4&&past('c4_gen')?0x30ff60:0x551111);const warm=c===4&&!p('cold');
  for(const m of[W3.labM,W3.offM])m.material.color.setHex(c===4&&!(m===W3.labM&&p('lab'))?0x020303:m===W3.labM?0x2b4a52:0x263b45);W3.scanM.material.color.setHex(c===4?0x020303:0x9cc7d8);for(const l of[W3.light1,W3.light2])l.material.color.setHex(c===4?0x030404:0x6d8890);
  W3.cctvM.forEach(m=>m.visible=c<4||p('cctv')||c===5);W3.deskL.material.color.setHex(c===4?0x111111:0xffd9a0);W3.tempSign.material.color.setHex(c===4&&!p('cold')?0x111111:0x99aa99);
  Snd.set('hum',c===4?.006:.03);Snd.set('gen',c===4&&!dark?.05:0);Snd.set('vent',dark?.012:.05);Snd.set('dread',[0,.0,.02,.045,.075,.06][c])}

// ---------- talk ----------
let talkStep=null,choose=null;
function say(lines,opts){return new Promise(async done=>{$('more').textContent=isTouch?'Tap to continue':'Click or press E';frozen=true;const T=$('talk');T.hidden=false;for(const[w,t]of lines){const sp={[WD]:W3.ward,[BN]:W3.bennett}[w];if(sp)sp.userData.person.talk=t.length*.045;$('who').textContent=w;$('opts').innerHTML='';const last=lines[lines.length-1][1]===t;$('more').hidden=false;$('line').textContent='';let i=0,skip=false;
    const tick=setInterval(()=>{i+=2;$('line').textContent=t.slice(0,i);if(i%6===0&&!CFG.fast)Snd.click();if(i>=t.length||skip){$('line').textContent=t;clearInterval(tick)}},22);
    await new Promise(r=>{talkStep=()=>{if($('line').textContent.length<t.length){skip=true;$('line').textContent=t;clearInterval(tick);return}if(last&&opts)return;r()};if(last&&opts){$('more').hidden=true;choose=n=>{if(opts[n]){choose=null;clearInterval(tick);r(done.v=n)}};$('opts').innerHTML=opts.map((o,n)=>`<button data-n="${n}"><b>${n+1}</b>${esc(o)}</button>`).join('')}})}
  T.hidden=true;talkStep=choose=null;frozen=!$('panel').hidden;done(done.v)})}
$('talk').addEventListener('click',e=>{const b=e.target.closest('[data-n]');if(b)choose&&choose(+b.dataset.n);else talkStep&&talkStep()});
const D='Daniel',WD='Dr. Ward',BN='Officer Bennett';

// ---------- panels ----------
let onClose=null,acts={};
function panel(html,a={},o={}){acts=a;onClose=o.close||null;const p=$('panel'),s=$('sheet');s.className=o.small?'small':'';s.innerHTML=html+(o.noClose?'':`<div class="row"><button data-a="_x">${o.x||'Close'}</button></div>`);const was=p.hidden;p.hidden=false;frozen=true;if(locked())document.exitPointerLock();if(was)s.scrollTop=0;if(o.fixed)acts._fixed=1}
function closePanel(){if($('panel').hidden)return;$('panel').hidden=true;frozen=false;const f=onClose;onClose=null;acts={};if(f)f();else if(started&&$('title').hidden)grab()}
$('sheet').addEventListener('click',e=>{const b=e.target.closest('[data-a]');if(!b)return;const a=b.dataset.a;if(a==='_x')return closePanel();if(acts[a])acts[a](b.dataset.v,b)});
const paper=k=>`<div class="paper">${esc(DOC[k][1])}</div>`;
function doc(k,then){if(!S.docs.includes(k))S.docs.push(k);Snd.paper();panel(`<h2>${DOC[k][0]}</h2><p class="dim">Kept in your casebook.</p>${paper(k)}`,{},{close:then});save()}
const verdict=(n,d)=>{S.asked+=d;S.good+=n};

function examine(kind,done){const X=EXAM[kind],ids=Object.keys(X.sites),R=S.rec[kind]=S.rec[kind]||{};let cur=ids.find(i=>R[i]===undefined)||ids[0];
  const show=()=>{const s=X.sites[cur],ph=S.photos[cur],all=ids.every(i=>R[i]!==undefined&&S.photos[i]);
    panel(`<h2>${X.title}</h2><p class="dim">${X.ctx}</p><div class="tabs">${ids.map(i=>`<button data-a="tab" data-v="${i}" class="${i===cur?'on':''} ${R[i]!==undefined&&S.photos[i]?'ok':''}">${X.sites[i][0]}</button>`).join('')}</div>
     <div class="two"><div><canvas id="shot"></canvas><div class="row"><button data-a="snap">${ph?'Photographed '+clock(ph):kind==='internal'?'Copy film to file':'Photograph'}</button></div></div>
     <div><p>${s[2]}</p><h3>Record as</h3><div class="pick">${s[3].map((o,i)=>`<button data-a="rec" data-v="${i}" class="${R[cur]===i?'on':''}">${o}</button>`).join('')}</div>
     <div class="row"><button class="main" data-a="sign" ${all?'':'disabled'}>${X.sign}</button></div>${all?'':'<p class="dim" style="margin-top:8px">Every area needs a photograph and an entry before you can sign.</p>'}</div></div>`,
     {tab(v){cur=v;show()},snap(){if(S.photos[cur])return;S.photos[cur]=S.min;S.min+=2;Snd.shutter();if(!CFG.calm){const f=$('flash');f.style.transition='none';f.style.opacity=.85;setTimeout(()=>{f.style.transition='opacity .5s';f.style.opacity=0},40)}show()},
      rec(v){R[cur]=+v;Snd.click();show()},sign(){ids.forEach(i=>{const s=X.sites[i];verdict(R[i]===s[4]?1:0,1);if(s[5]&&!has(s[5]))S.ev.push(s[5])});const bad=ids.filter(i=>R[i]!==X.sites[i][4]);
        $('panel').hidden=true;frozen=false;onClose=null;done(bad.map(i=>X.sites[i]))}},{x:'Step back'});
    ART[s[1]]($('shot'),0)};show()}

function intake(){const F=[['Case number','24-117','24-117',0],['Seal number','0440912','0440921',1],['Time','Body recovered 21:40','Bag sealed 21:10',1],['Sex and age','Female, twenties','Female, twenties',0],['Identity','Unknown','Unknown',0]],m={};
  const show=()=>panel(`<h2>Intake check</h2><p class="dim">Compare the transfer form with the tag and seal on the bag. Mark every line.</p>
   <div class="papers"><div class="paper"><b>TRANSFER FORM</b>\n${F.map(f=>f[0]+'\n<b>'+f[1]+'</b>').join('\n')}\nOfficer: T. Bennett</div><div class="paper"><b>BAG TAG AND SEAL</b>\n${F.map(f=>f[0]+'\n<b>'+f[2]+'</b>').join('\n')}\nCondition: seal intact</div></div>
   <div class="fields">${F.map((f,i)=>`<div><span>${f[0]}</span><div class="pick h"><button data-a="m" data-v="${i}0" class="${m[i]===0?'on':''}">Agrees</button><button data-a="m" data-v="${i}1" class="${m[i]===1?'on':''}">Discrepancy</button></div></div>`).join('')}</div>
   <div class="row"><button class="main" data-a="ok" ${Object.keys(m).length<5?'disabled':''}>Sign the intake sheet</button></div>`,
   {m(v){m[v[0]]=+v[1];show()},async ok(){const n=F.filter((f,i)=>m[i]===f[3]).length;verdict(n,5);closePanel();S.ev.push('seal','time');
     await say([n===5?[D,'The seal number is wrong, and she was sealed half an hour before you found her.']:[BN,'You sure about that? Look again. The seal number is off by a digit or two, and the times run backwards.'],[BN,'I closed that bag myself. I wrote the number down while I was looking at it.'],[BN,'Farmhouse out on Tallow Road. Nobody has lived there since before I was born. The cellar was bolted from the outside.'],[BN,'She is still warm, you know. I checked for a pulse twice.']]);S.f.met=2;await go('c1_ward');toast('The gurney has been taken through to the autopsy room')}},{x:'Not yet'});show()}

function specimens(){const Q=[['Femoral blood',1],['Scar margin, tissue',2],['Hair, with roots',0]],C=['Paper envelope','Fluoride tube','Formalin jar'],N=['24-117','24-171'],m={};let msg='';
  const show=()=>panel(`<h2>Specimen collection</h2><p class="dim">Choose the right container for each specimen, then the case number for its label. Dry material goes in paper, tissue is fixed, and blood is preserved.</p><div class="fields">${Q.map((q,i)=>`<div><span>${q[0]}</span><div class="pick h">${C.map((c,k)=>`<button data-a="c" data-v="${i}${k}" class="${m[i]===k?'on':''}">${c}</button>`).join('')}</div></div>`).join('')}<div><span>Case number on all labels</span><div class="pick h">${N.map((c,k)=>`<button data-a="n" data-v="${k}" class="${m.n===k?'on':''}">${c}</button>`).join('')}</div></div></div><p class="red">${msg}</p><div class="row"><button class="main" data-a="ok" ${Object.keys(m).length<4?'disabled':''}>Seal and sign</button></div>`,
   {c(v){m[v[0]]=+v[1];show()},n(v){m.n=+v;show()},ok(){const bad=Q.filter((q,i)=>m[i]!==q[1]).map(q=>q[0].toLowerCase());if(m.n)bad.push('the case number');if(!S.f.sp){S.f.sp=1;verdict(4-bad.length,4)}if(bad.length){msg='Dr. Ward turns a label toward you. Check '+bad.join(', ')+'.';show();return}closePanel();Snd.metal();go('c2_log')}},{x:'Not yet'});show()}

function micro(){let f=.1,seen=false,msg='';const target=.68;panel(`<h2>Scar margin, H&amp;E stain</h2><div class="two"><canvas id="shot" style="border-radius:50%;aspect-ratio:1;object-fit:cover"></canvas><div><p>Turn the fine focus until the cells are sharp.</p><input type="range" id="focus" min="0" max="1" step=".005" value=".1" aria-label="Fine focus"><div id="mread"></div></div></div>`,
   {async r(v){verdict(+v===1?1:0,1);S.ev.push('margin');closePanel();S.min+=4;await say([[D,+v===1?'White cells, packed along the cut. That only happens while the heart is beating.':'No. Look again. Those dark clusters are white cells, packed along the cut. The heart was still beating.'],[D,'It is an autopsy scar. She was alive for it.']]);Snd.bare({x:1.5,z:0});await wait(.5);Snd.bare({x:0,z:0});await wait(.5);Snd.bare({x:-1.4,z:0});S.f.d6=1;go('c2_back')}},{x:'Step back'});
  ART.slide($('shot'));const u=()=>{const d=Math.abs($('focus').value-target);$('shot').style.filter=`blur(${Math.max(0,d-.02)*26}px)`;if(d<.035&&!seen){seen=true;Snd.click();$('mread').innerHTML=`<h3>What do the dark clusters show?</h3><div class="pick">${['Decomposition. Bacteria along an old cut','Vital reaction. Inflammatory cells along a cut made in life','Contamination of the slide'].map((o,i)=>`<button data-a="r" data-v="${i}">${o}</button>`).join('')}</div>`}};$('focus').addEventListener('input',u);u()}

function labs(){const m={};const show=(fin)=>panel(`<h2>Results, 24-117</h2><p class="dim">Mark each result. A limitation is a true result that cannot carry the conclusion.</p><div class="fields">${LABS.map((l,i)=>`<div><span><b>${l[0]}</b><br>${l[1]}${fin?`<br><span class="${m[i]===l[2]?'dim':'red'}">${l[3]}</span>`:''}</span><div class="pick h">${Object.keys(TAGS).map(k=>`<button data-a="m" data-v="${i}${k}" class="${(fin?l[2]:m[i])===k?'on':''}">${TAGS[k]}</button>`).join('')}</div></div>`).join('')}</div><div class="row">${fin?'<button class="main" data-a="next">File the results</button>':`<button class="main" data-a="ok" ${Object.keys(m).length<5?'disabled':''}>Submit review</button>`}</div>`,
   {m(v){if(fin)return;m[v[0]]=v[1];show()},ok(){verdict(LABS.filter((l,i)=>m[i]===l[2]).length,5);S.ev.push('hair');Snd.paper();show(1)},async next(){closePanel();S.f.card=1;Snd.click(doors.L.pos);await say([[WD,'You have read it, then.'],[D,'Dr. Ward? I did not hear you come in.'],[WD,'Take my card. Evidence room. 61-014, 74-031 and 89-007. Read them before you ask me anything.']]);await go('c3_files');toast('You have Dr. Ward’s access card')}},{x:'Step back',noClose:fin});show()}

function pattern(){const m={};let msg='';const show=()=>panel(`<h2>Three closed cases</h2><p class="dim">Mark only what is true of all three files.</p><div class="papers">${['c61','c74','c89'].map(paper).join('')}</div><h3>Shared by all three</h3><div class="pick h">${PATTERN.map((q,i)=>`<button data-a="t" data-v="${i}" class="${m[i]?'on':''}">${q[0]}</button>`).join('')}</div><p class="red" style="margin-top:10px">${msg}</p><div class="row"><button class="main" data-a="ok">Write the comparison</button></div>`,
   {t(v){m[v]=!m[v];show()},async ok(){const miss=PATTERN.filter((q,i)=>q[1]&&!m[i]).length,ex=PATTERN.filter((q,i)=>!q[1]&&m[i]);if(!S.f.pt){S.f.pt=1;verdict(clamp(4-miss-ex.length,0,4),4)}if(ex.length||miss){msg=ex.length?`“${ex[0][0]}” is not true of every file.`:'There is more that all three share.';show();return}
     closePanel();await say([[D,'Heart 274. Liver 1412. Brain 1318. I wrote those numbers down two hours ago.'],[D,'It is not a pattern of deaths. It is one body.'],[D,'Bennett brought her in tonight. That part is on camera, at least.']]);glimpse();go('c3_cctv')}},{x:'Step back'});show()}

function board(){const m=S.picked;let msg=['','',''];const show=()=>{const ok=BOARD.every((b,i)=>b[1].includes(m[i]));panel(`<h2>Lay out the evidence</h2><p class="dim">Choose the one item that best answers each question.</p>${BOARD.map((b,i)=>`<h3>${b[0]}</h3><div class="pick h">${S.ev.filter(e=>['margin','ledger','weights','c61','c74','c89','statement','temp','cctv','hair','photo','tag'].includes(e)).map(e=>`<button data-a="p" data-v="${i}${e}" class="${m[i]===e?'on':''}">${EV[e][0]}</button>`).join('')}</div>${m[i]?`<p class="${b[1].includes(m[i])?'':'red'}" style="margin-top:8px">${b[1].includes(m[i])?b[2]:b[3]}</p>`:''}`).join('')}<div class="row"><button class="main" data-a="ok" ${ok?'':'disabled'}>Take it to the autopsy room</button></div>`,
   {p(v){m[v[0]]=v.slice(1);Snd.paper();show()},async ok(){closePanel();await go('c5_rep');Snd.bell({x:-10,z:-6})}},{x:'Step back'})};show()}

function report(){const r={};const show=()=>panel(`<h2>Final report, 24-117</h2><p class="dim">Examiner of record: D. Mercer. You may write “undetermined” wherever the evidence stops. Notes accepted tonight: ${S.good} of ${S.asked}.</p><div class="fields">${Object.keys(REPORT).map(k=>`<div><span><b>${REPORT[k][0]}</b></span><div class="pick h">${REPORT[k][1].map((o,i)=>k==='id'&&i===1&&!has('tag')?'':`<button data-a="s" data-v="${k}:${i}" class="${r[k]===i?'on':''}">${o}</button>`).join('')}</div></div>`).join('')}</div><div class="row"><button class="main" data-a="ok" ${Object.keys(r).length<5?'disabled':''}>Sign the report</button><button data-a="lie">Put down the pen and take her hand</button></div><p class="dim" style="margin-top:12px">${S.ent>1?'There are two faint lines around your own wrist. You have been rubbing them for an hour.':'The room is very quiet. There is room on the table for one.'}</p>`,
   {s(v){const[k,i]=v.split(':');r[k]=+i;show()},lie(){closePanel();ending('final','hand')},ok(){closePanel();
     if(!r.attach)return ending('official');const full=r.id===1&&r.cause===3&&r.mech===3&&r.manner===3,open=!r.cause&&!r.mech&&!r.manner&&r.id<2;
     if(full&&has('ledger'))return ending('truth',S.f.spoiled?'spoiled':'full');if(open&&(has('statement')||has('ledger')))return ending('truth','open');ending('final',full?'unproven':'false')}},{x:'Not yet'});show()}

// ---------- security cameras ----------
let tv=null;
function cameras(list,o={}){tv={list,o};frozen=true;if(locked())document.exitPointerLock();$('hud').hidden=true;$('cam').hidden=false;view.tv=ch()===4?2.6:1;view.cam=cctv;setCam(0)}
function setCam(i){const q=tv.list[i];tv.i=i;W3.aim(q.k);if(q.on)q.on();$('camName').textContent='CAM '+(i+1)+'  '+W3.cams[q.k][0];tv.time=q.time;$('camNote').textContent=q.note||'';Snd.click();
  $('camBtns').innerHTML=tv.list.map((c,n)=>`<button data-c="${n}" class="${n===i?'on':''}">${c.b||W3.cams[c.k][0]}</button>`).join('')+'<button data-c="x">Step back</button>'}
function closeCams(){const o=tv.o;tv=null;view.tv=0;view.cam=null;$('cam').hidden=true;$('hud').hidden=false;frozen=false;sync();if(o.done)o.done();else grab()}
$('camBtns').addEventListener('click',e=>{const b=e.target.closest('[data-c]');if(b)b.dataset.c==='x'?closeCams():setCam(+b.dataset.c)});

// ---------- the presence: heard, filmed, almost never seen ----------
const G={on:false,x:0,z:0,path:[],mode:'drift',step:0,cool:0,see:0};
const route=(tx,tz)=>{const a=roomAt(G.x,G.z),b=roomAt(tx,tz),p=[];if(a!==b){if(a!=='C')p.push([ROOMS[a].door,ROOMS[a].south?1.9:-1.9],[ROOMS[a].door,0]);if(b!=='C')p.push([ROOMS[b].door,0],[ROOMS[b].door,ROOMS[b].south?1.9:-1.9])}p.push([tx,tz]);return p};
function ghost(dt){const active=ch()===4&&started&&!CFG.story&&!busy;if(!active){G.on=false;if(CFG.story||ch()!==4)return;return}
  if(!G.on){G.on=true;G.x=P.x>0?-12:12;G.z=0;G.path=[];G.cool=8}
  if(frozen&&!tv)return;const d=Math.hypot(G.x-P.x,G.z-P.z),near=P.room===roomAt(G.x,G.z);G.cool-=dt;
  const lit=S.power.includes('hall')?.6:1,ear=(P.quiet?1.6:P.move>1?11:6.5)*lit*(near?1:.7);
  if(P.move&&d<ear&&G.cool<0&&!tv){if(G.mode!=='hunt'){G.mode='hunt';Snd.breath(G,.4)}G.path=route(P.x,P.z);G.lost=0}
  else if(G.mode==='hunt'&&P.still>1.1){G.lost=(G.lost||0)+dt;if(G.lost>1.2){G.mode='drift';G.cool=4;const k=P.x>0?-11:11;G.path=route(k,0)}}
  if(!G.path.length){const r=['C','C','C','A','K','L','H'][rnd(7)|0],q=ROOMS[r];G.path=route(r==='C'?rnd(-12,12):rnd(q.x[0]+1.4,q.x[1]-1.4),r==='C'?0:q.south?rnd(2.4,3.2):rnd(-3.2,-2.4))}
  const t=G.path[0],dx=t[0]-G.x,dz=t[1]-G.z,l=Math.hypot(dx,dz),v=G.mode==='hunt'?1.95:.95;if(l<.12)G.path.shift();else{G.x+=dx/l*Math.min(l,v*dt);G.z+=dz/l*Math.min(l,v*dt);G.ry=Math.atan2(dx,dz)}
  G.step+=v*dt;if(G.step>.62){G.step=0;if(d<13)Snd.bare({x:G.x,z:G.z})}
  G.see-=dt;const show=!tv&&near&&d<6.5&&G.mode==='hunt'&&!CFG.calm&&G.see<-1.8;if(show)G.see=.13;W3.putFig(G.x,G.z,G.ry||0,G.see>0);
  tFear=Math.max(tFear,clamp(1.15-d/7)*(near?1:.55));if(d<.75&&G.cool<0&&!tv&&P.still<1)caught()}
async function caught(){if(busy)return;busy=true;frozen=true;Snd.sting(.5);Snd.bang(null,.8);const k=$('card');$('cardA').textContent='';$('cardB').textContent='';$('cardC').textContent='A hand closes around your wrist. It is not cold.';k.hidden=false;k.style.opacity=1;S.ent++;S.min+=7;S.batt=Math.max(12,S.batt-12);await wait(CFG.fast?.1:3.4);
  P.x=11;P.z=-2.6;P.yaw=Math.PI;G.x=-12;G.z=0;G.cool=12;G.mode='drift';G.path=[];$('cardC').textContent='You are on the changing room floor. There are lines around your wrist, and seven minutes are gone.';await wait(CFG.fast?.1:3.4);k.style.opacity=0;await wait(.6);k.hidden=true;frozen=false;busy=false;save();if(!S.f.tip){S.f.tip=1;toast(S.docs.includes('c74')?'“It comes to sound. I stood still and it went past me.”':'Standing still makes no sound.',7)}}
async function glimpse(){await wait(2.5);if(ch()!==3||P.room!=='C'&&P.room!=='E')return;const x=P.x>0?-12.6:12.6;W3.putFig(x,0,x>0?-1.57:1.57,true);ROOMS.C.flick=1;Snd.sting(.16);tFear=.6;await wait(2.6);W3.fig.visible=false;ROOMS.C.flick=.3}

// ---------- things to use ----------
ho('gown','H',8.2,1.35,-2.3,[.3,1.1,.6],()=>S.step==='c1_ppe'&&'Put on gown and gloves',async()=>{Snd.paper();await go('c1_bell');Snd.bell({x:-10,z:-6});await wait(1.2);say([[D,'That is the intake bell. Reception is at the far end of the corridor.']])});
ho('notice','H',8.2,2.2,-3.6,[.2,.5,1],()=>S.step!=='c1_ppe'&&'Read shift notice',()=>doc('notice'));
ho('fuse','H',11.9,1.65,-5.8,[.5,.6,.3],()=>S.step==='c4_fuse'?'Open first-aid cabinet':ch()===4&&!S.f.b1?'Take batteries':null,async()=>{Snd.click();if(S.step==='c4_fuse'){S.f.b1=1;S.batt=Math.min(100,S.batt+35);await go('c4_gen');toast('Main fuse taken. Two batteries behind it.')}});
ho('sinkH','H',9.6,.95,-5.7,[1.6,.3,.5],()=>ch()<4&&S.step!=='c1_ppe'&&'Wash hands',()=>{Snd.noise({x:9.6,z:-5.7},{g:.3,f:2400,t:1.6,q:.4});if(ch()===3)say([[D,'The lines on my wrist do not wash off.']]).then(()=>{if(!S.f.wash){S.f.wash=1;S.ent++}})});
ho('bennett','R',-10.6,1.3,-5.75,[.7,1.4,.7],()=>S.step==='c1_bell'&&S.f.met!==2&&(S.f.met?'Check the paperwork':'Talk to Officer Bennett'),async()=>{if(!S.f.met){await say([[BN,'You the new one? Mercer? I have a female, twenties, no name. Sorry about the hour.'],[D,'Any idea how she died?'],[BN,'Not a mark on her. That is what bothers me. Check the form against the tag and I will get out of your way.']]);S.f.met=1}intake()});
ho('rgur','R',-11.6,.95,-6,[2,.4,.7],()=>S.step==='c1_bell'&&'Look at the body bag tag',()=>say([[D,'24-117. I should speak to the officer before I touch anything.']]));
ho('ward','A',-2.9,1.4,-5.95,[.7,1.2,.6],()=>ch()<4&&({c1_ward:'Give Dr. Ward the paperwork',c2_ward:'Tell Dr. Ward about the call',c2_back:'Show Dr. Ward the slide report',c3_ward:'Ask about 1989'}[S.step]||'Talk to Dr. Ward'),wardTalk);
ho('table','A',-2.9,1.05,-5,[2.2,.35,.85],()=>S.step==='c1_exam'?'Begin external examination':S.step==='c5_rep'?'Write the final report':W3.hand.visible?'Her hand has moved':null,async()=>{
  if(S.step==='c1_exam')return examine('external',async bad=>{await say([[WD,bad.length?`${bad.length===1?'One entry':bad.length+' entries'} I have struck through. Start with “${bad[0][3][bad[0][4]]}” Write what you see. Leave what you think for the end.`:'Good. Observation, and nothing you cannot stand behind.'],[D,'She has an autopsy scar. A healed one.'],[WD,'Surgery. A bad surgeon. Do not get ahead of the evidence.'],[D,'And the temperature? It has not moved in forty minutes.'],[WD,'Then we have a broken thermometer.']]);await go('c1_phone');ringing();ROOMS.O.flick=.4;await wait(2);say([[WD,'That is the internal line. There are only two of us in the building.']])});
  if(S.step==='c5_rep')return report();
  const c=await say([[D,'It was under the sheet when I left. Now the arm hangs over the edge, palm open.']],['Place it back under the sheet','Take a photograph and leave it']);if(c===0){S.ent++;await say([[D,'Warm. As if she had been holding something.']]);W3.hand.visible=false}else{Snd.shutter();say([[D,'Recorded. I am not touching it.']])}});
async function wardTalk(){const s=S.step;
  if(s==='c1_ward'){await say([[WD,'Mercer. Two discrepancies before midnight. You read the form, at least.'],[WD,'External first. Photograph every area, then record it. Describe, do not explain.'],[D,'Has she been identified?'],[WD,'No.'],[WD,'She is a Jane Doe until somebody proves otherwise. Begin when you are ready.']]);return go('c1_exam')}
  if(s==='c2_ward'){const c=await say([[WD,'Well? Who was it?']],['“It was my own voice, reading notes I have not written yet.”','“Nobody. A fault on the line.”']);if(c===0){S.f.told=1;await say([[WD,'...What time did the notes give?'],[D,'Three thirty-three.'],[WD,'You are tired. Read the films, please.']])}else await say([[WD,'Old building. I have scanned her and taken the weights. The films are on the light box.']]);return go('c2_exam')}
  if(s==='c2_back'){await say([[D,'The scar tissue shows a vital reaction. Somebody opened her while she was alive, and she healed.'],[WD,'That is not possible.'],[D,'I know. I am only describing it.'],[WD,'Her hand. Did you do that?'],[D,'No.'],[WD,'Muscle relaxes. It happens. Go and see if the laboratory results are up.']]);return go('c3_lab')}
  if(s==='c3_ward'){const c=await say([[D,'61, 74, 89. It is her every time. And that is your signature on the last one.'],[WD,'I was twenty-six. Lowell Crane was the best pathologist I ever saw, and he wanted to write down the truth.'],[WD,'I signed “undetermined, no further inquiry” while he was washing his hands.'],[D,'What happened to him?'],[WD,'Write the same thing, Daniel. Close it and go home. It will take someone, but it will not be you.']],['“I will not sign something I know is false.”','“Tell me what I would be signing.”']);
    await say(c===0?[[WD,'No. I thought not. That is why I put you on this shift, God forgive me.']]:[[WD,'A door. You would be holding a door shut with your name.']]);await say([[WD,'What time is it?']]);
    busy=true;for(const k in ROOMS)ROOMS[k].flick=1;Snd.power();await wait(CFG.fast?.1:1.4);for(const k in ROOMS)ROOMS[k].power=0;lamp.intensity=0;W3.bulbs.color.setScalar(.02);W3.cone.visible=false;Snd.set('hum',0);Snd.set('vent',0);await wait(CFG.fast?.1:1.8);W3.ward.visible=false;W3.body.visible=false;Snd.bare({x:-3,z:-6});await wait(CFG.fast?.1:.6);Snd.bare({x:-3,z:-3});await wait(CFG.fast?.1:1);busy=false;
    S.torch=true;S.batt=100;await go('c4_fuse');await say([[D,'Dr. Ward?'],[D,'He was standing right there. So was... the table is empty.'],[D,'Generator first. It needs a main fuse. The shift notice said the spares are in the first-aid cabinet, in the changing area.']]);return toast(isTouch?'Torch button toggles your torch. Watch the battery.':'F toggles your torch. C to crouch. Watch the battery.',7)}
  say([[WD,({c1_exam:'Photograph, then record. She is not going anywhere.',c1_phone:'The telephone, Mercer.',c2_exam:'The light box is behind me. Four films.',c2_spec:'Blood, hair, and a margin of that scar. Label them before you leave the room.',c2_log:'Laboratory, across the corridor. Sign the log.',c2_micro:'The microscope. Take your time with the focus.',c3_lab:'The results, please.',c3_files:'Evidence room. You have my card.'}[s]||'Not now.')]])}
ho('films','A',-.35,1.75,-8.25,[1.6,1,.3],()=>S.step==='c2_exam'&&'Read the films',()=>examine('internal',async bad=>{await say([[WD,bad.length?`Not quite. I would write “${bad[0][3][bad[0][4]]}”`:'Yes. That is how I would have written it.'],[D,'Someone cut every rib, the way we do. Then it healed.'],[WD,'Take specimens. Femoral blood, hair, and the edge of that scar. Let the laboratory be the one to say it.']]);go('c2_spec')}));
ho('tray','A',-1.35,1,-6.3,[.9,.3,.55],()=>S.step==='c2_spec'&&'Collect specimens',specimens);
ho('poster','A',-7.05,1.75,-3.4,[.2,.7,.8],()=>'Read procedure',()=>say([['Wall chart','Confirm case number. Confirm seal. Photograph, then record. Record what you see, not what you think.']]));
ho('scan','A',1.1,1.3,-7.3,[.3,.6,.7],()=>ch()<4&&'Look at the scan',()=>say([[D,ch()<2?'Queued. Dr. Ward runs the scans himself.':'The timestamp in the corner of the film reads 1958. The machine was installed in 2016.']]));
// telephone
let ringT=null;const PH={x:-10.95,z:5.15};function ringing(){clearInterval(ringT);Snd.ring(PH);ringT=setInterval(()=>{if(S.step!=='c1_phone'){clearInterval(ringT);return}if($('panel').hidden&&started)Snd.ring(PH)},3200)}
ho('phone','O',-10.95,.9,5.15,[.35,.3,.4],()=>S.step==='c1_phone'?'Answer the telephone':ch()<4?'Lift the receiver':null,async()=>{if(S.step!=='c1_phone')return say([[D,'A dial tone. Under it, very faint, someone turning pages.']]);
  clearInterval(ringT);Snd.click(PH);if(S.f.ph)return;S.f.ph=1;await say([['Telephone','“...external examination of an unidentified male, late twenties. Time is 03:33.”'],[D,'That is my voice.'],['Telephone','“Faint parallel marks around both wrists. Core temperature thirty-one degrees, not falling...”']]);
  const c=await say([['Telephone','The voice stops. It is waiting.']],['“Who is this?”','Hang up']);if(c===0){S.ent++;await say([['Telephone','“You are the examiner of record,” says your voice. The line goes dead.']])}Snd.click(PH);Snd.bang({x:-3,z:-6},.5);ROOMS.C.flick=1;await wait(CFG.fast?.1:1);S.f.ph=0;go('c2_ward')});
ho('hand','O',-8.35,1.2,4.6,[.45,1.9,1.7],()=>'Read guide to certifying a death',()=>doc('handbook'));
ho('cork','O',-9.5,1.65,6.85,[1.7,1,.15],()=>'Read newspaper cutting',()=>doc('clipping'));
ho('mug','O',-11.45,.85,5.1,[.4,.2,.4],()=>S.step!=='c5_board'&&'Read note on the desk',()=>doc('mug'));
ho('drawerO','O',-12.25,.5,5.2,[.6,.6,1],()=>S.f.key&&!has('statement')?'Unlock Dr. Ward’s drawer':S.f.key||S.step==='c5_board'?null:'Desk drawer',()=>{if(!S.f.key){Snd.locked();return toast('Locked. It is Dr. Ward’s.')}S.batt=Math.min(100,S.batt+30);gain('statement');doc('statement',()=>{hud();grab()})});
ho('desk','O',-11.6,.95,5.2,[1.9,.45,.9],()=>S.step==='c5_board'&&'Lay out the evidence',board);
// laboratory
ho('fridge','L',5.5,1.1,3,[.85,1.9,.8],()=>S.step==='c2_log'&&'Log the specimens',()=>panel(`<h2>Specimen log</h2><div class="paper">24-116   blood        E. Ward     22 Dec  19:12\n24-117   blood        D. Mercer   today   ${clock()}\n24-117   hair         D. Mercer   today   ${clock()}\n24-117   scar margin  D. Mercer   today   ${clock()}\n24-118   blood        <b>D. Mercer   today   03:33</b></div><p style="margin-top:14px">The last line was there before you picked up the pen. There is no case 24-118. It is your handwriting.</p><div class="row"><button class="main" data-a="ok">Shelve the specimens</button><button data-a="cut">Strike the line through, initial it</button></div>`,{ok(){fin(0)},cut(){fin(1)}},{noClose:1}));
function fin(c){if(!c)S.ent++;closePanel();gain('custody');Snd.metal({x:4,z:-6},.4);go('c2_micro')}
ho('micro','L',1.2,1.2,4.5,[.35,.6,.5],()=>S.step==='c2_micro'&&!has('margin')&&'Use the microscope',micro);
ho('labpc','L',2.3,1.2,4.6,[.65,.6,.4],()=>S.step==='c3_lab'&&'Read results',labs);
ho('battL','L',-1,1,7.6,[1.7,.35,.5],()=>ch()===4&&!S.f.b2&&'Take batteries from the counter',()=>{S.f.b2=1;S.batt=Math.min(100,S.batt+40);Snd.click();toast('Batteries')});
// evidence room
for(const[k,x,y,z]of[['61',-6.55,1.31,2.5],['74',-7.25,.8,2.5],['89',-6.55,1.31,4.1]])ho('b'+k,'E',x,y,z,[.36,.32,.5],()=>!has('c'+k)&&S.step==='c3_files'&&'Take box '+DOC['c'+k][0].slice(5),()=>{gain('c'+k);sync();hud();doc('c'+k,()=>{if(['c61','c74','c89'].every(has))go('c3_pat');grab()})});
ho('b58','E',-6.95,1.31,2.62,[.75,.4,.5],()=>has('c61')&&!has('ledger')&&ch()===4&&'Reach behind the 1961 box',()=>{if(!has('statement')&&!S.f.key)return toast('Only dust, and another box behind it. No time for this now.');gain('ledger');Snd.sting(.25);sync();doc('ledger',()=>{hud();grab()})});
ho('etab','E',-4.9,.95,5.9,[1.5,.4,.7],()=>S.step==='c3_pat'&&'Compare the three files',pattern);
// security desk
ho('cctv','R',-9.6,1.3,-3.6,[1.2,.7,.5],()=>{if(ch()===4&&past('c4_gen'))return S.power.includes('cctv')?'Watch the cameras':'Cameras have no power';return S.step==='c3_cctv'?'Play the intake recording':ch()<4&&S.step!=='c1_ppe'?'Watch the cameras':null},()=>{
  if(S.step==='c3_cctv')return cameras([{k:'R',b:'Recording, intake',time:'23:48:02',note:'Officer Bennett arrives with the gurney. The sheet on it is flat.',on(){W3.gurR.visible=true;W3.gurBody.visible=false;W3.gurFlat.visible=true;W3.bennett.visible=true}},{k:'A',b:'Live, autopsy room',note:'You are standing at the table. You are also here, watching.',on(){W3.dan.visible=true;W3.ward.visible=false;tFear=.8;Snd.sting(.3);S.f.dop=1}}],{async done(){if(!S.f.dop){toast('There is a second feed.');return}gain('cctv');await say([[D,'There was nobody on that gurney.'],[D,'My photographs. I need to look at what I actually took.']]);gain('photo');S.f.changed=1;toast('The photographs in your casebook have changed',6);go('c3_ward')}});
  if(ch()===4){if(!S.power.includes('cctv'))return toast('No signal. The camera circuit is off.');return cameras(['C','A','K','L'].map(k=>({k,note:k==='K'&&S.step==='c4_cam'?'Dr. Ward, facing the drawers. He does not move.':k==='A'?'The table is empty.':'',on(){if(k==='K'){tv.saw=1}}})),{done(){if(S.f.sawW||S.step!=='c4_cam')return grab();if(tvSaw){S.f.sawW=1;go('c4_draw')}grab()}})}
  cameras(['C','A','K','L'].map(k=>({k})))});
let tvSaw=false;{const f=setCam;setCam=i=>{f(i);if(tv.list[i].k==='K'&&ch()===4)tvSaw=true}}
// cold storage
ho('d9','K',2.75,.48,-6.1,[1.25,.72,.4],()=>S.f.d9?null:S.step==='c4_draw'?'Open drawer 9':'Drawer 9',async()=>{if(S.step!=='c4_draw'){Snd.locked({x:2.75,z:-6});return toast('Frozen shut. No case number on it.')}
  Snd.metal({x:2.75,z:-6},.5);S.f.d9=1;S.f.key=1;W3.drawers[9].position.z=-5.35;tFear=.7;await wait(CFG.fast?.1:.9);await say([[D,'Empty. No. A tag, a pager and a small key.'],[D,'“R. Alder. 14 November 1958.” The pager is his. It says 03:33.'],[D,'He was standing here on the camera. Exactly here.'],[D,'The key fits a desk. And he told me to read three files, but the shelf had a gap behind them.']]);gain('tag');go('c4_find')});
ho('kgur','K',6.9,1,-2.1,[2,.3,.7],()=>ch()===4&&!S.f.b3&&'Take batteries from the gurney',()=>{S.f.b3=1;S.batt=Math.min(100,S.batt+30);Snd.click();toast('Batteries')});
// generator
ho('gen','G',12.6,1.35,6.3,[1,1.3,.4],()=>S.step==='c4_gen'&&'Start the generator',()=>{let n=0,prime=0,msg='';const show=()=>panel(`<h2>Generator</h2><p class="dim">The start procedure is on the yellow sign beside the panel.</p><div class="pick"><button data-a="a" data-v="0" class="${n>0?'on':''}">Fit main fuse</button><button data-a="a" data-v="2" class="${n>2?'on':''}">Prime pump, gauge ${prime} of 4</button><button data-a="a" data-v="1" class="${n>1?'on':''}">Open fuel valve</button><button data-a="a" data-v="3">Start</button></div><p class="red" style="margin-top:10px">${msg}</p>`,{a(v){v=+v;msg='';if(v<n)return;if(v>n){msg=['There is no fuse in the holder.','The pump is dry. The valve is still shut.','The engine coughs and dies. The gauge is not full.'][n];Snd.noise(null,{g:.4,f:200,t:.6});return show()}Snd.click();if(v===2){prime++;Snd.noise(null,{g:.25,f:500,t:.2});if(prime<4)return show()}n++;if(n<4)return show();closePanel();Snd.bang(null,.6);go('c4_pow').then(()=>say([[D,'Running. It can carry two circuits, no more.'],[D,'Without refrigeration the specimens will be ruined in about five minutes, and they are the only proof I collected myself.']]))}},{small:1,x:'Step back'});show()});
ho('pow','G',7.4,1.4,6.3,[1.2,1.4,.4],()=>ch()===4&&past('c4_gen')&&'Set emergency circuits',()=>{let msg='';const T={door:'Unlocks the staff office and the evidence room.',cctv:'Live cameras at the security desk.',cold:'Keeps the specimens usable.',hall:'White light in the corridor. It listens less closely there.',lab:'Lights in the laboratory.'};const show=()=>panel(`<h2>Emergency circuits</h2><p class="dim">Two at a time. You can come back and change them.</p><div class="fields">${Object.keys(PWR).map(k=>`<div><span><b>${PWR[k]}</b><br>${T[k]}</span><button data-a="t" data-v="${k}" class="${S.power.includes(k)?'main':''}">${S.power.includes(k)?'On':'Off'}</button></div>`).join('')}</div><p class="red" style="margin-top:10px">${msg}</p>`,{t(v){msg='';if(S.power.includes(v))S.power=S.power.filter(q=>q!==v);else if(S.power.length>1)msg='The breaker trips. Switch something off first.';else S.power.push(v);Snd.click();Snd.bang(null,.15);sync();hud();show()}},{small:1,close(){if(S.step==='c4_pow'&&S.power.length)go('c4_cam').then(()=>{if(!S.power.includes('cctv'))toast('The cameras at reception need power to be any use')});save();grab()}});show()});
// entering the autopsy room ends chapter 4
async function toFive(){busy=true;Snd.sting(.3);await wait(.2);busy=false;await go('c5_board');P.x=-3;P.z=-2.6;P.yaw=0;await say([[D,'The power is back. Nobody touched the panel.'],[D,'And she is on the table again, with the sheet drawn up. As if she had never left.'],[D,'It is still 04:45. I can finish this. Lay it all out at the office desk, then write it down.']])}

// ---------- casebook ----------
function book(tab='ev'){if(!started||busy)return;Snd.paper();const T={ev:'Evidence',ph:'Photographs',doc:'Documents',map:'Map'};const show=()=>{let h='';
   if(tab==='ev')h=S.ev.length?`<div class="ev">${S.ev.map(e=>`<article><b>${EV[e][0]}</b><p>${EV[e][1]}</p><p class="dim">${EV[e][2]}</p></article>`).join('')}</div>`:'<p>Nothing recorded yet. Findings you sign for are kept here.</p>';
   if(tab==='ph')h=Object.keys(S.photos).length?`<div class="shots">${Object.keys(S.photos).map(k=>`<button data-a="big" data-v="${k}"><canvas data-k="${k}"></canvas><span>${phName(k)}, ${clock(S.photos[k])}</span></button>`).join('')}</div>`:'<p>No photographs yet.</p>';
   if(tab==='doc')h=S.docs.length?`<div class="pick">${S.docs.map(k=>`<button data-a="doc" data-v="${k}">${DOC[k][0]}</button>`).join('')}</div>`:'<p>No documents yet.</p>';
   if(tab==='map')h=map();
   panel(`<h2>Casebook</h2><p class="dim">${clock()}. ${ROOMS[STEPS[S.step][0]].name}: ${$('objText').textContent}</p><div class="tabs">${Object.keys(T).map(k=>`<button data-a="tab" data-v="${k}" class="${tab===k?'on':''}">${T[k]}</button>`).join('')}</div>${h}`,{tab(v){tab=v;show()},
     doc(k){panel(`<h2>${DOC[k][0]}</h2>${paper(k)}<div class="row"><button data-a="back">Back to casebook</button></div>`,{back:show})},
     big(k){panel(`<h2>${phName(k)}</h2><canvas id="shot" style="width:100%;max-height:66vh;object-fit:contain;background:#000"></canvas><p class="dim" style="margin-top:10px">Taken ${clock(S.photos[k])}. ${S.f.changed&&(k==='face'||k==='wrists')?'This is not the picture you took.':''}</p><div class="row"><button data-a="back">Back to casebook</button></div>`,{back:show});ART[phArt(k)]($('shot'),S.f.changed)}});
   $('sheet').querySelectorAll('canvas[data-k]').forEach(c=>ART[phArt(c.dataset.k)](c,S.f.changed))};show()}
const phSite=k=>EXAM.external.sites[k]||EXAM.internal.sites[k],phName=k=>phSite(k)[0],phArt=k=>phSite(k)[1];
function map(){const o=STEPS[S.step][0];return`<svg id="map" viewBox="-14.4 -9 28.8 17.6" role="img" aria-label="Map of the facility">${Object.values(ROOMS).map(r=>{const w=r.x[1]-r.x[0],h=r.z[1]-r.z[0],n=r.name.split(' and ').length>1?['Reception','and intake']:w<6.4&&r.name.includes(' ')?r.name.split(' '):[r.name];return`<rect x="${r.x[0]}" y="${r.z[0]}" width="${w}" height="${h}" fill="${r.id===o?'#5a1f1b':'#161d1f'}" stroke="#7d8884" stroke-width=".09"/>${n.map((t,i)=>`<text x="${(r.x[0]+r.x[1])/2}" y="${r.id==='C'?.25:(r.z[0]+r.z[1])/2+i*.85}" text-anchor="middle" font-size=".68" fill="#dfe3e0">${t}</text>`).join('')}`}).join('')}${Object.values(doors).map(d=>`<rect x="${d.box[0]}" y="${d.box[1]-.08}" width="${Math.max(.2,d.box[2]-d.box[0])}" height="${Math.max(.2,d.box[3]-d.box[1])}" fill="${d.locked?'#c8372d':'#dfe3e0'}"/>`).join('')}<g transform="translate(${P.x},${P.z}) rotate(${-P.yaw*180/Math.PI})"><path d="M0-.6L.4.45L0 .2L-.4.45Z" fill="#fff"/></g></svg><p class="dim">You are the white arrow. The current objective is in the red room. Locked doors are red.</p>`}

// ---------- settings ----------
function settings(ingame){const r=(k,l,a,b)=>`<label class="set"><span>${l}</span><input type="range" id="s-${k}" data-k="${k}" min="${a}" max="${b}" step=".05" value="${CFG[k]}"></label>`,c=(k,l)=>`<label class="set"><span>${l}</span><input type="checkbox" id="s-${k}" data-k="${k}" ${CFG[k]?'checked':''}></label>`;
  panel(`<h2>${ingame?'Paused':'Settings and controls'}</h2>${r('sens','Look sensitivity',.3,2.5)}${r('vol','Volume',0,1)}${r('bright','Brightness',.6,2)}${c('calm','Reduce flashing, shaking and sudden sights')}${c('story','Story mode: nothing pursues you')}${c('low','Low graphics, for slower devices')}
   <h3>Controls</h3><div class="keys"><b>W A S D</b><span>Walk. Hold Shift to run, which is loud</span><b>Mouse</b><span>Look. Drag if the pointer is not captured, or use the arrow keys</span><b>E, click</b><span>Use what is under the dot</span><b>F</b><span>Torch, once you have it</span><b>C</b><span>Crouch, slow and quiet</span><b>Tab, J</b><span>Casebook and map</span><b>Esc</b><span>Pause</span></div>${ingame?'<div class="row"><button data-a="quit">Save and return to title</button></div>':''}`,{quit(){closePanel();save();toTitle()}},{small:1,x:ingame?'Resume':'Close'});
  $('sheet').querySelectorAll('input').forEach(i=>i.addEventListener('input',()=>{CFG[i.dataset.k]=i.type==='checkbox'?i.checked:+i.value;saveCfg();Snd.vol();if(i.dataset.k==='low')resize()}))}

// ---------- endings ----------
const END={official:['The Official Report','The county accepts it without a question. One page, one signature, one more file for the shelf.\n\nThey never find Elias Ward.\n\nAt 05:10 the intake bell rings. Bennett is at the shutter, gray in the face. “Male, sixties, no name on him,” he says. “He is still warm.”\n\nThe tag says 24-118. The temperature is thirty-one degrees, and holding.'],
 truth:{full:['The Truth','Ruth Alder, 26, records clerk. Incised wounds of the torso, inflicted in life. Homicide.\n\nYou attach the ledger, the slide, the weights, four false certificates and your name. You read it aloud, because someone should.\n\nThe thermometer on the counter clicks. 30.9. Then 30.8.\n\nBehind you, in cold storage, someone is knocking from the inside of drawer 9. Elias Ward is alive. He is holding Lowell Crane’s watch.\n\nEleven families from Tallow Road are called that week. When the sheet is lifted there is nothing under it but an ink-stained glove.'],
  spoiled:['The Truth','Ruth Alder, 26, records clerk. Incised wounds of the torso, inflicted in life. Homicide.\n\nThe specimens spoiled in the dark, so your slide cannot be retested, and the county’s lawyers say so for eleven months. The ledger outlasts them.\n\nAt 04:58 that morning the thermometer clicked down to 30.9. Behind drawer 9, somebody began to knock. Elias Ward was alive.\n\nThe Tallow Road wells are dug up in the spring. Her name goes on the first stone.'],
  open:['The Truth','Undetermined, further inquiry required. You mean every word of it, and you attach everything you could not explain.\n\nIt is the first honest page in her file.\n\nThe thermometer clicks. 30.9. Then 30.8. From drawer 9 comes a slow, tired knocking, and Elias Ward is alive.\n\nIt takes the state two years to say what happened to Ruth Alder. But the file is open, and nobody has been able to close it since.']},
 final:{hand:['The Final Examination','You put down the pen and take her hand. It closes.\n\n“Somebody should stay,” you say, and you are not sure which of you said it.\n\nThe lamp is very bright from here. Two people lean into the light with clean gloves. You try to tell them that you can hear every word.'],
  false:['The Final Examination','You sign. The ink takes a long time to dry.\n\nSome of what you wrote was not true. Not much of it. Enough.\n\nThe lines around your wrists darken to the width of a strap. The lamp is very bright from here. Two people lean into the light with clean gloves.'],
  unproven:['The Final Examination','You name her, and you name what was done, and you cannot prove a line of it. The one record that could is still behind a shelf in the evidence room.\n\nShe has waited since 1958 for someone to finish the examination. You did not finish it.\n\nThe lamp is very bright from here. Two people lean into the light with clean gloves.']}};
async function ending(k,v){busy=true;frozen=true;$('hud').hidden=true;const T=k==='official'?END.official:END[k][v],eye=new THREE.PerspectiveCamera(60,innerWidth/innerHeight,.05,40);view.cam=eye;const fast=CFG.fast;
  W3.ward.visible=false;W3.hand.visible=false;let run=true,t0=now;
  if(k==='official'){W3.gurR.visible=W3.bennett.visible=W3.gurBody.visible=true;W3.gurFlat.visible=false;ROOMS.R.red=0;ROOMS.R.power=.6;eye.position.set(-9.2,1.62,-4.7);eye.lookAt(-11.3,1,-6.1);Snd.bell({x:P.x,z:P.z})}
  else if(k==='truth'){for(const r in ROOMS){ROOMS[r].red=0;ROOMS[r].power=1;ROOMS[r].flick=0}W3.body.visible=false;W3.flat.visible=true;W3.wardReal.visible=true;lamp.intensity=1.25;lamp.shadow.needsUpdate=true;Snd.set('dread',0);eye.position.set(-5.2,1.75,-3.2);eye.lookAt(-2.5,.8,-5.2)}
  else{W3.body.visible=false;W3.flat.visible=false;ROOMS.A.power=.2;lamp.intensity=.6;eye.fov=74;eye.updateProjectionMatrix();eye.position.set(-3.55,1.06,-5);eye.up.set(-1,0,0);eye.lookAt(-3.05,2.45,-5);W3.ward.visible=true;W3.ward.position.set(-3.3,0,-5.74);W3.dan.visible=true;W3.dan.position.set(-3.3,0,-4.26);W3.dan.traverse(q=>q.layers.enable(0));W3.ward.rotation.x=.2;W3.dan.rotation.order='YXZ';W3.dan.rotation.x=.2;for(const g of[W3.ward,W3.dan]){const R=g.userData.person;R.o0=R.o0||{...R.o};R.o.look=0;R.pp=R.o.nod=.62;R.yy=0;R.o.lids=.05}scene.add(eye);eye.add(torch,torch.target);torch.angle=1.15;view.fill=.42;Snd.sting(.35);let n=6;const b=setInterval(()=>{Snd.beat(.5*n/6);if(--n<1)clearInterval(b)},1100)}
  const dolly=()=>{if(!run)return;if(k!=='final'&&!CFG.calm)eye.position.y-=.0006;requestAnimationFrame(dolly)};dolly();
  await wait(fast?.3:5.5);const c=$('card');c.style.opacity=0;c.hidden=false;$('cardB').textContent=T[0];$('cardA').textContent=k==='truth'&&v!=='full'?'A different road to the same page':'';$('cardC').textContent=T[1];
  const left={truth:v==='full'?'You found the fullest ending. Two others remain.':'Other endings remain, including a fuller truth.',official:'Two other endings remain.',final:'Two other endings remain.'}[k];
  c.insertAdjacentHTML('beforeend',`<div class="endx" style="display:grid;gap:10px;justify-items:center"><small>${left} Notes accepted: ${S.good} of ${S.asked}.</small><button id="eRep">Return to the final report</button><button id="eTit">Return to title</button></div>`);
  await wait(.05);c.style.opacity=.94;const out=f=>{run=false;c.querySelector('.endx').remove();c.hidden=true;c.style.opacity=1;view.cam=null;W3.ward.rotation.x=W3.dan.rotation.x=0;for(const g of[W3.ward,W3.dan]){const R=g.userData.person;if(R.o0){R.o.look=R.o0.look;R.o.nod=R.o0.nod;R.o.lids=R.o0.lids;R.o0=0}}if(view.fill){view.fill=0;torch.angle=.5;cam.add(torch,torch.target);scene.remove(eye)}W3.ward.position.set(-2.9,0,-5.95);W3.dan.position.set(-2.9,0,-4.1);W3.dan.traverse(q=>q.layers.set(1));busy=false;frozen=false;sync();hud();f()};
  $('eRep').onclick=()=>out(()=>{$('hud').hidden=false;P.x=-3;P.z=-3.6;P.yaw=0;P.pitch=-.3;grab()});$('eTit').onclick=()=>out(toTitle);$('eRep').focus()}

// ---------- input ----------
let aim=null;
canLook=()=>started&&!frozen&&!busy||!$('talk').hidden&&$('panel').hidden;
onUse=()=>{if(!$('talk').hidden){talkStep&&talkStep();return}if(started&&!frozen&&!busy&&aim){Snd.click();aim.act()}};
const light=()=>{if(started&&S.torch){P.light=!P.light;Snd.click()}},crouch=()=>{P.quiet=!P.quiet;toast(P.quiet?'Crouching':'Standing',1)};
onKey=e=>{if(!started)return;const c=e.code;if(!$('talk').hidden){if(/^(Digit|Numpad)[1-4]$/.test(c)&&choose)choose(+c.slice(-1)-1);else if(/KeyE|Space|Enter/.test(c)&&e.target.tagName!=='BUTTON')onUse();return}
  if(c==='Escape'){if(tv)return closeCams();if(!$('panel').hidden)return $('sheet').querySelector('[data-a=_x]')?closePanel():0;if(!busy&&!locked())settings(1);return}
  if(!$('panel').hidden){if((c==='Tab'||c==='KeyJ')&&$('sheet').querySelector('h2').textContent==='Casebook'&&c==='KeyJ')closePanel();return}
  if(tv||frozen||busy)return;if(c==='KeyE')onUse();if(c==='KeyF')light();if(c==='KeyC')crouch();if(c==='Tab'||c==='KeyJ')book();if(c==='KeyM')book('map')};
onLost=()=>{if(started&&!frozen&&!busy&&$('panel').hidden&&!tv&&$('title').hidden)settings(1)};
$('tUse').onclick=()=>onUse();$('tLight').onclick=light;$('tQuiet').onclick=crouch;$('tBook').onclick=()=>{if(!frozen)book()};$('tMenu').onclick=()=>{if(!frozen)settings(1)};
$('panel').addEventListener('click',e=>{if(e.target===$('panel')&&$('sheet').querySelector('[data-a=_x]'))closePanel()});

// ---------- start ----------
function begin(s,isNew){S=Object.assign(fresh(),s);if(!STEPS[S.step])S.step='c1_phone';S.warm=S.warm||0;[P.x,P.z,P.yaw]=S.p;P.pitch=0;P.light=ch()===4;for(const k in doors){doors[k].want=doors[k].open=0}G.on=false;Snd.on();$('title').hidden=true;$('hud').hidden=false;frozen=false;started=true;sync();hud();grab();
  S.f.ph=0;if(S.step==='c1_phone')ringing();
  if(isNew){chapter('c1').then(()=>{toast(isTouch?'Left thumb walks, right thumb looks':'WASD to walk, mouse to look, E to use',7);save()})}}
function toTitle(){started=false;P.quiet=false;$('hud').hidden=true;$('title').hidden=false;const s=readSave();$('bCont').hidden=!(s&&STEPS[s.step]);if(!$('bCont').hidden)$('bCont').textContent='Continue, '+CH[s.step.slice(0,2)][1];
  const k=S;S=fresh();S.step='c1_exam';sync();S=k;W3.ward.visible=false;fear=tFear=0;if(locked())document.exitPointerLock()}
$('bNew').onclick=()=>{const s=readSave();if(s&&STEPS[s.step]&&s.step!=='c1_ppe')return panel('<h2>Start again?</h2><p>This replaces your saved shift.</p><div class="row"><button class="main" data-a="y">Start a new shift</button></div>',{y(){closePanel();begin({},1)}},{small:1,x:'Keep my save'});begin({},1)};
$('bCont').onclick=()=>{const s=readSave();if(s)begin(s)};$('bSet').onclick=()=>settings(0);
const hs=window.claude&&window.claude.hot;if(hs&&hs.snapshot)hs.snapshot(()=>started?(save(),S):null);
if(hs&&hs.ready)hs.ready(d=>{if(d&&STEPS[d.step]){try{localStorage.setItem('tle-save',JSON.stringify(d))}catch(e){}toTitle()}});
toTitle();

// ---------- loop ----------
let last=performance.now(),hudT=0,beatT=0,ghostly=0;
function frame(t){requestAnimationFrame(frame);const dt=Math.min(.05,(t-last)/1000);last=t;now+=dt;tick(dt)}
function tick(dt){tFear=Math.max(0,tFear-dt*.35);
  if(started){if(!busy||frozen)movePlayer(busy?0:dt);moveDoors(dt);ghost(dt);W3.fig.userData.person.moving=ch()===4&&G.on?(G.mode==='hunt'?1.7:.9):0;
    if(!frozen&&!busy){S.min+=dt/40;const c=STEPS[S.step];if(ch()===4&&past('c4_pow')&&!S.power.includes('cold')&&!S.f.spoiled){S.warm+=dt;if(S.warm>300){S.f.spoiled=1;toast('The specimens are spoiled',5)}}
      if(P.light&&S.torch){S.batt=Math.max(0,S.batt-dt*.28)}if(S.step==='c4_find'&&(has('statement')||has('ledger'))&&P.room==='A'&&P.z<-1.8)toFive();
      if(ch()>=2&&ch()<4&&Math.random()<dt/38){const a=rnd()*6.3,p={x:P.x+Math.cos(a)*7,z:P.z+Math.sin(a)*7};[()=>Snd.metal(p,.12),()=>Snd.door(p),()=>{for(let i=0;i<4;i++)setTimeout(()=>Snd.bare({x:p.x+i*.6,z:p.z}),i*560)},()=>Snd.breath(p,.12)][rnd(4)|0]()}}
    aim=frozen||busy?null:pickHot();$('dot').className=aim?'on':'';$('prompt').innerHTML=aim?(isTouch?'':'<kbd>E</kbd>')+esc(aim.text):'';
    hudT-=dt;if(hudT<0){hudT=.4;$('clock').textContent=clock();$('batt').hidden=!S.torch;$('battFill').style.width=S.batt+'%';hud()}
    if(tv)$('camTime').textContent=tv.time||clock()+':'+String(now%60|0).padStart(2,'0');
    W3.cone.material.opacity=tv?.012:.028*clamp((Math.hypot(P.x+2.9,P.z+5)-1.6)/2.5);
    let k=P.light&&S.torch&&!tv?(S.batt>0?1.15*clamp(.45+S.batt/40):.28):0;if(tFear>.55&&!CFG.calm&&Math.sin(now*47)*Math.sin(now*13)>.55)k*=.25;if(view.fill)k=view.fill;torch.intensity=lerp(torch.intensity,k,.5);
    if(fear>.35){beatT-=dt;if(beatT<0){beatT=1.25-fear*.6;Snd.beat(fear*.5)}}Snd.set('fridge',P.room==='K'&&(ch()<4||S.power.includes('cold'))?.07:.008);Snd.set('buzz',ROOMS[P.room].red?0:.006+ROOMS[P.room].flick*.012)}
  else{W3.cone.material.opacity=.028;const a=now*.05;torch.intensity=0;const w=innerWidth<innerHeight;cam.position.set(-1.0+Math.sin(a)*.25,1.62,-2.75+Math.cos(a)*.1);if(w)cam.position.z=-2;cam.lookAt(w?-2.9:-4.1,w?1.05:1.2,-5.4)}
  fear=lerp(fear,tFear,1-Math.exp(-dt*4));$('hurt').style.opacity=clamp(fear*.9);People.tick(dt);lightRooms(now);draw(now,fear)}
requestAnimationFrame(frame);
