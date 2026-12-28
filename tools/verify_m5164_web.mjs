import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { readFile, mkdtemp } from 'node:fs/promises';
import { join, extname, resolve, sep } from 'node:path';
import { tmpdir } from 'node:os';
import { setTimeout as delay } from 'node:timers/promises';

const root = resolve(process.argv[2] ?? 'build/m5164/web-fixture');
const resultAttribute = process.argv[3] ?? 'data-m5164-result';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript',
  '.wasm': 'application/wasm', '.json': 'application/json', '.pdf': 'application/pdf' };
const server = createServer(async (request, response) => {
  try {
    const path = resolve(root, `.${new URL(request.url, 'http://localhost').pathname}`.replace(/\/$/, '/index.html'));
    if (!path.startsWith(root + sep)) throw new Error('outside test build');
    response.setHeader('Content-Type', types[extname(path)] ?? 'application/octet-stream');
    response.end(await readFile(path));
  } catch { response.statusCode = 404; response.end(); }
});
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
const profile = await mkdtemp(join(tmpdir(), 'skybee-m5164-oracle-'));
const chrome = spawn(process.env.CHROME_BIN ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  ['--headless=new', '--disable-gpu', '--no-first-run', '--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank'],
  { stdio: 'ignore', windowsHide: true });

let ws;
try {
  let port;
  for (let attempt=0; attempt<100; attempt++) {
    try { port = (await readFile(join(profile,'DevToolsActivePort'),'utf8')).split(/\r?\n/)[0]; break; }
    catch { await delay(100); }
  }
  if (!port) throw new Error('Local test browser did not start');
  const target=(await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find(target=>target.type==='page');
  ws=new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve,reject)=>{ws.addEventListener('open',resolve);ws.addEventListener('error',reject);});
  const pending=new Map();
  let nextId=1;
  ws.addEventListener('message',message=>{
    const data=JSON.parse(message.data);
    pending.get(data.id)?.(data);
    pending.delete(data.id);
  });
  const send=(method,params)=>new Promise(resolve=>{
    const id=nextId++;
    pending.set(id,resolve);
    ws.send(JSON.stringify({id,method,params}));
  });
  await send('Emulation.setDeviceMetricsOverride',{width:900,height:700,deviceScaleFactor:1,mobile:false});
  await send('Page.navigate',{url:`http://127.0.0.1:${server.address().port}/`});
  for(let attempt=0;attempt<300;attempt++) {
    await delay(1000);
    const answer=await send('Runtime.evaluate',{expression:`document.documentElement?.getAttribute(${JSON.stringify(resultAttribute)})`,returnByValue:true});
    const value=answer.result?.result?.value;
    if(value){
      const proof=JSON.parse(value);
      if(!proof.pass){console.log(value);process.exitCode=1;break;}
      const download=await mkdtemp(join(tmpdir(),'skybee-m5164-offline-'));
      if((await send('Browser.setDownloadBehavior',{behavior:'allow',downloadPath:download})).error)
        throw new Error('Cannot observe downloads in the fixture');
      if((await send('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0})).error)
        throw new Error('Could not take the fixture browser offline');
      await send('Input.dispatchMouseEvent',{type:'mousePressed',x:450,y:350,button:'left',clickCount:1});
      await send('Input.dispatchMouseEvent',{type:'mouseReleased',x:450,y:350,button:'left',clickCount:1});
      const expected=await readFile('assets/store_modes/skybee-store-modes-id.pdf');
      let bytes;
      for(let check=0;check<80;check++){
        try{bytes=await readFile(join(download,'skybee-store-modes-id.pdf'));break;}
        catch{await delay(125);}
      }
      proof.offlineDownloadMatches=bytes?.equals(expected)??false;
      proof.pass=proof.pass&&proof.offlineDownloadMatches;
      console.log(JSON.stringify(proof));process.exitCode=proof.pass?0:1;break;
    }
    if(attempt===299)throw new Error('Workspace fixture result absent');
  }
} finally {
  ws?.close();
  chrome.kill();
  server.close();
}
