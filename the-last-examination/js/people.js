'use strict';
// Skinned people. Bodies, skins, hair and clothes: MakeHuman community assets, released CC0. See README.
const People={list:[],mats:{},geo:{},tex:{}};
{
const b64=s=>{const b=atob(s),a=new Uint8Array(b.length);for(let i=0;i<a.length;i++)a[i]=b.charCodeAt(i);return a.buffer};
const load=who=>{if(People.geo[who])return People.geo[who];const D=PEOPLE[who],buf=b64(D.bin),out={bones:D.bones,cfg:D.cfg,parts:[]};
  for(const e of D.parts){const n=e.n,g=new THREE.BufferGeometry(),P=new Float32Array(n*3),q=new Uint16Array(buf,e.o,n*3);for(let i=0;i<n*3;i++)P[i]=e.lo[i%3]+q[i]/65535*e.sp[i%3];let o=e.o+n*6;
    const at=(k,a,s,z)=>g.setAttribute(k,new THREE.BufferAttribute(a,s,z));at('position',P,3);at('normal',new Int16Array(buf,o,n*3),3,true);o+=n*6;at('uv',new Uint16Array(buf,o,n*2),2,true);o+=n*4;at('skinIndex',new Uint8Array(buf,o,n*4),4);o+=n*4;at('skinWeight',new Uint8Array(buf,o,n*4),4,true);
    g.setIndex(new THREE.BufferAttribute(new Uint16Array(buf,e.i,e.c),1));
    if(e.mc!==undefined){const m=new Float32Array(n*3),ix=new Uint16Array(buf,e.mi,e.mc),d=new DataView(buf,e.mi+e.mc*2);for(let i=0;i<e.mc;i++)for(let k=0;k<3;k++)m[ix[i]*3+k]=d.getInt16((i*3+k)*2,true)/100000;g.morphAttributes.position=[new THREE.BufferAttribute(m,3)];g.morphTargetsRelative=true}
    g.boundingSphere=new THREE.Sphere(new V3(0,.9,0),1.6);out.parts.push([e.name,g])}
  delete D.bin;return People.geo[who]=out};
const tex=(who,k,linear)=>People.tex[who+k]||(People.tex[who+k]=(()=>{const i=new Image(),t=new THREE.Texture(i);t.encoding=linear?THREE.LinearEncoding:THREE.sRGBEncoding;t.anisotropy=8;i.onload=()=>t.needsUpdate=true;i.src=PEOPLE[who].tex[k];return t})());
const mat=(who,part,room)=>{if(part==='arm')part='skin';const id=who+part+room;if(People.mats[id])return People.mats[id];const t=k=>tex(who,k),dead=who==='ruth';
  const o={skin:()=>({map:t('skin'),bumpMap:t('skin'),bumpScale:.0011,roughness:dead?.5:.58,color:dead?0xb9c4c4:0xd2c8c2,flesh:dead?.35:1}),eye:()=>({map:t('eye'),roughness:.12,color:dead?0x9aa0a0:0xb9b6b2}),
    cornea:()=>({color:0xffffff,roughness:.03,transparent:true,opacity:.1,depthWrite:false}),
    brow:()=>({map:t('brow'),roughness:.8,transparent:true,depthWrite:false,side:2,color:who==='ward'?0x9a9691:0x5a4a40,polygonOffset:true,polygonOffsetFactor:-2}),lash:()=>({map:t('lash'),roughness:.9,transparent:true,depthWrite:false,side:2,color:0x222222}),
    hair:()=>({map:t('hair'),normalMap:tex(who,'hairN',1),normalScale:new THREE.Vector2(.9,.9),roughness:dead?.55:.72,alphaTest:.4,side:2}),scrub:()=>({color:who==='ward'?0x24403d:0x2a3c47,normalMap:tex(who,'scrubN',1),normalScale:new THREE.Vector2(1.5,1.5),roughness:.93,side:2}),
    cap:()=>({color:0x2a4a46,roughness:.95,side:2,map:W3.capT,bumpMap:W3.capT,bumpScale:.003,alphaTest:.5}),mask:()=>({color:0x7f979c,roughness:.9,side:2,map:W3.pleat,bumpMap:W3.pleat,bumpScale:.003,alphaTest:.5}),glove:()=>({color:0x2b3a5c,roughness:.38}),shoe:()=>({map:t('shoe'),roughness:.55}),suit:()=>({map:t('suit'),normalMap:tex(who,'suitN',1),normalScale:new THREE.Vector2(.9,.9),roughness:.85,side:2}),
    gown:()=>({color:0x7f817b,roughness:.95,side:2,map:W3.stain,bumpMap:W3.weave,bumpScale:.002})}[part]();
  const flesh=o.flesh;delete o.flesh;const m=litMat(room,Object.assign({skinning:true,morphTargets:part==='skin'||part==='lash'},o),flesh);return People.mats[id]=m};
const X=new V3(1,0,0),qa=new THREE.Quaternion(),qb=new THREE.Quaternion(),va=new V3(),vb=new V3();
People.make=(who,room,o={})=>{const G=load(who),g=new THREE.Group(),bones=[],B={};
  G.bones.forEach(([n,p,x,y,z])=>{const b=new THREE.Bone();b.name=n;b.userData.rest=new V3(x,y,z);const par=p<0?null:bones[p];b.position.set(x,y,z);if(par){b.position.sub(par.userData.rest);par.add(b)}else g.add(b);bones.push(b);B[n]=b});
  g.updateMatrixWorld(true);const sk=new THREE.Skeleton(bones);const me=[];for(const[n,geo]of G.parts){const m=new THREE.SkinnedMesh(geo,mat(who,n,room));m.bind(sk,new THREE.Matrix4());m.frustumCulled=false;m.visible=n!=='arm';m.castShadow=!['brow','lash','eye','cornea'].includes(n);m.receiveShadow=true;if(n==='brow')m.renderOrder=2;if(n==='lash')m.renderOrder=3;g.add(m);me.push([m,n])}
  const R={who,g,B,me,room,blink:rnd(3),talk:0,o,t:rnd(9),step:0,moving:0};g.userData.person=R;
  // aim a limb: turn bone so that its child lies along dir, in the person's own space
  R.aim=(b,c,x,y,z)=>{b=B[b];c=B[c];va.copy(c.userData.rest).sub(b.userData.rest).normalize();vb.set(x,y,z).normalize();qa.setFromUnitVectors(va,vb);qb.identity();for(let p=b.parent;p&&p.isBone;p=p.parent)qb.premultiply(p.quaternion);b.quaternion.copy(qb.invert()).multiply(qa)};
  R.room=room;R.setRoom=r=>{if(r===R.room)return;R.room=r;me.forEach(([m,n])=>m.material=mat(who,n,r));(R.extra||[]).forEach(([m,n])=>m.material=W3.mat(n,r))};
  const both=f=>{f('.L',1);f('.R',-1)},curl=(a,th=.4)=>both((s,k)=>{for(let f=2;f<=5;f++)for(let j=1;j<=3;j++)B[`finger${f}-${j}${s}`].quaternion.setFromAxisAngle(X.set(.25*k*0+0,0,-k).normalize(),-a*(j===1?.7:1)*(1+(f-3)*.12));B['finger1-2'+s].rotation.set(0,k*-th,0)});
  R.curl=curl;R.pose=p=>{both((s,k)=>{if(p==='table'){R.aim('upperarm01'+s,'lowerarm01'+s,k*.26,-.9,.32);R.aim('lowerarm01'+s,'wrist'+s,-k*.1,-.52,.85);R.aim('wrist'+s,'finger3-1'+s,-k*.12,-.42,.9)}
     else if(p==='hold'){R.aim('upperarm01'+s,'lowerarm01'+s,k*.24,-.95,.16);R.aim('lowerarm01'+s,'wrist'+s,-k*.42,-.3,.86);R.aim('wrist'+s,'finger3-1'+s,-k*.75,-.35,.55)}
     else{const w=p==='limp'?.12:.2;R.aim('upperarm01'+s,'lowerarm01'+s,k*w,-1,p==='limp'?.0:.03);R.aim('lowerarm01'+s,'wrist'+s,k*(w*.6),-1,.13);R.aim('wrist'+s,'finger3-1'+s,k*.04,-1,.12)}});curl(p==='limp'?.22:p==='hold'?.5:.34)};
  R.pose(o.pose||'stand');R.base={head:B.head.quaternion.clone()};
  R.gait=ph=>{const s=Math.sin(ph);both((k,m)=>{const a=s*m*.3;R.aim('upperleg01'+k,'lowerleg01'+k,m*.02,-1,a);R.aim('lowerleg01'+k,'foot'+k,m*.02,-1,Math.min(0,a)-.16*Math.max(0,Math.cos(ph)*-m)-.03)});g.position.y=-.012+Math.abs(Math.cos(ph))*.012};
  g.userData.head=B.neck01;g.traverse(m=>{});scene.add(g);People.list.push(R);return g};
const tmp=new V3();
People.tick=dt=>{for(const R of People.list){const{g,B,o}=R;if(!g.visible)continue;R.t+=dt;const br=Math.sin(R.t*1.5);if(!o.still){B.spine01.rotation.x=br*.012;B['clavicle.L'].rotation.z=br*.01;B['clavicle.R'].rotation.z=-br*.01;
    let y=0,p=o.nod||0;if(o.look){tmp.set(P.x-g.position.x,0,P.z-g.position.z);const d=tmp.length();y=Math.atan2(tmp.x,tmp.z)-g.rotation.y;y=Math.atan2(Math.sin(y),Math.cos(y));if(d<4.5&&Math.abs(y)<1.5&&(P.room===R.room)){p=.02;y=clamp(y,-1,1)}else y=0}
    R.yy=lerp(R.yy||0,y,1-Math.exp(-dt*3));R.pp=lerp(R.pp===undefined?p:R.pp,p,1-Math.exp(-dt*3));const sway=Math.sin(R.t*.43)*.02;B.neck02.rotation.set(R.pp*.4,R.yy*.4,sway);B.head.rotation.set(R.pp*.6+Math.sin(R.t*.7)*.012,R.yy*.45,0);
    const ex=R.yy*.12+Math.sin(R.t*.9)*Math.sin(R.t*2.3)*.05;B['eye.L'].rotation.y=B['eye.R'].rotation.y=ex;B['eye.L'].rotation.x=B['eye.R'].rotation.x=(o.nod?-.0:0);
    R.blink-=dt;if(R.blink<-.16)R.blink=rnd(2,5.5);const bl=R.blink<0?Math.sin(clamp(-R.blink/.16)*Math.PI):0;R.me.forEach(([m,n])=>{if(m.morphTargetInfluences)m.morphTargetInfluences[0]=Math.max(bl,o.lids===undefined?.1:o.lids)});
    R.talk=Math.max(0,R.talk-dt);B.jaw.rotation.x=lerp(B.jaw.rotation.x,R.talk?Math.max(0,Math.sin(R.t*17)*Math.sin(R.t*6.1))*.13:0,.4)}
  if(R.moving>0){R.step+=dt*R.moving*4.4;R.gait(R.step)}}};
}
