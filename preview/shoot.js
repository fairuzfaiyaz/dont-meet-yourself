const {chromium}=require('playwright');const http=require('http'),fs=require('fs'),path=require('path');
const V={store1:[[-32,6,24],[10,3,-10]],store2:[[-28,5,-7],[0,4.5,-7.5]],counter:[[2,6,12],[1,5,30]],arcade:[[24,6,7],[40,4,-1]],storetop:[[0,13,-28],[0,2,10]],
hall:[[175,6,0],[215,5,0]],recep:[[172,6,10],[161,5,-2]],hallN:[[166,6,-25],[205,5,-24]],room:[[186,7,-6],[177,3,-16]],roomB:[[177,6,-14],[190,4,-9]],lift:[[231,6,14],[241,5,-1]],room3:[[212,6,-9],[227,5,-9]],hallS:[[200,6,29],[236,4,22]],break1:[[0,7,101],[0,5,77]],break2:[[8,7,80],[-8,3,102]],breakdoor:[[4,6,90],[18,5,86]]};
(async()=>{const srv=http.createServer((q,s)=>{const f=path.join(__dirname,decodeURI(q.url.split('?')[0]));if(!fs.existsSync(f)){s.writeHead(404);return s.end()}s.writeHead(200,{'content-type':f.endsWith('.html')?'text/html':f.endsWith('.js')?'text/javascript':'application/json'});fs.createReadStream(f).pipe(s)}).listen(8123);
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--no-sandbox']});const p=await b.newPage({viewport:{width:1000,height:600}});p.on('console',m=>console.log(m.text().slice(0,300)));p.on('pageerror',e=>console.log(String(e)));
await p.goto('http://127.0.0.1:8123/page.html');await p.waitForFunction('window.ready',null,{timeout:25000});
const names=process.argv.slice(2);for(const n of names.length?names:Object.keys(V)){await p.evaluate(v=>shot(...v),V[n]);await p.locator('canvas').screenshot({path:`out_${n}.png`})}
await b.close();srv.close()})();
