const {chromium}=require('playwright');
module.exports=async(o={})=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist']});const c=await b.newContext(o.ctx||{viewport:{width:900,height:540}});const p=await c.newPage();p.errs=[];
p.on('pageerror',e=>{p.errs.push(e.message);console.log('ERR',e.stack.slice(0,500))});p.on('console',m=>{if((m.type()==='error'||process.env.V)&&!/ERR_FAILED/.test(m.text()))console.log('CON',m.text().slice(0,300))});
await p.route('**/*googleapis*/**',r=>r.abort());await p.goto('file://'+require('path').resolve(__dirname,'../../the-last-examination/index.html'));await p.waitForTimeout(700);p.S=__dirname;return{b,p}};
