(async()=>{const{b,p}=await require('./lib.js')();
// logic stepped deterministically, so slow software rendering does not matter
console.log(JSON.stringify(await p.evaluate(async()=>{draw=()=>{};requestAnimationFrame=()=>0;const out={};CFG.fast=true;CFG.story=false;Math.random=(s=>()=>(s=(s*16807)%2147483647)/2147483647)(42);
 const st=()=>{begin(Object.assign(fresh(),{step:'c4_cam',torch:true,power:['cctv','door']}));P.x=0;P.z=0;P.yaw=-1.57;out.f=frozen;for(let i=0;i<5;i++)tick(.03);G.x=-5;G.z=0;G.cool=0;G.path=[]};
 const sim=(sec,f)=>{let c=0,min=99;for(let t=0;t<sec;t+=.03){f&&f(t);tick(.03);min=Math.min(min,Math.hypot(G.x-P.x,G.z-P.z));if(busy){c=t;break}}return{caught:c.toFixed(1),min:min.toFixed(2),mode:G.mode}};
 const oc=caught;let n=0;st();G.path=[[12,0]];out.stillInPath=sim(12);busy=false;frozen=false;
 st();P.z=.9;P.x=2;G.path=[[12,0]];out.stillAside=sim(14);busy=false;
 st();out.walkCircle=sim(14,t=>{keys.KeyW=Math.floor(t*2)%2===0;keys.KeyS=!keys.KeyW});keys.KeyW=keys.KeyS=false;return out})));
await p.reload();await p.waitForTimeout(600);
// real keyboard: start, walk to the gown, press E
console.log(JSON.stringify(await p.evaluate(()=>{CFG.fast=true;return 1})));await p.click('#bNew');await p.waitForTimeout(1500);await p.evaluate(()=>{P.x=9.6;P.z=-2.3;P.yaw=1.57;P.pitch=-.1});const x0=await p.evaluate(()=>P.x);await p.keyboard.down('KeyW');await p.waitForTimeout(700);await p.keyboard.up('KeyW');await p.waitForTimeout(300);
console.log('walk',x0,await p.evaluate(()=>[P.x,$('prompt').textContent,locked()]));await p.keyboard.press('KeyE');await p.waitForTimeout(800);console.log(await p.evaluate(()=>S.step));await p.waitForTimeout(1500);await p.keyboard.press('KeyE');await p.keyboard.press('KeyE');await p.waitForTimeout(400);await p.keyboard.press('KeyJ');await p.waitForTimeout(300);console.log(await p.evaluate(()=>$('sheet').textContent.slice(0,40)));await p.keyboard.press('Escape');await p.waitForTimeout(200);console.log('closed',await p.evaluate(()=>$('panel').hidden));
await b.close()})()
