const {app,BrowserWindow,ipcMain,dialog,shell,Menu,net}=require('electron');
const path=require('path'),fs=require('fs'),fsp=fs.promises,os=require('os'),{spawn,execFile}=require('child_process'),{pathToFileURL}=require('url'),{createHash}=require('crypto');
const win32=process.platform==='win32';
const FF=path.join(app.isPackaged?process.resourcesPath:path.join(__dirname,'..'),app.isPackaged?'bin':win32?'bin-win':'bin-linux',win32?'ffmpeg.exe':'ffmpeg');
const LO=(win32?[process.env.ProgramFiles,process.env['ProgramFiles(x86)']].filter(Boolean).map(p=>path.join(p,'LibreOffice','program','soffice.exe')):['/usr/bin/soffice']).find(p=>fs.existsSync(p));
let win,tmp,child=null,n=0;const saved=new Set;
const temp=ext=>path.join(tmp,`${++n}.${String(ext).replace(/[^a-z0-9]/gi,'')||'bin'}`);
const inTmp=p=>typeof p==='string'&&path.dirname(path.resolve(p))===tmp;
async function input(o){if(o.path)return{file:o.path,drop:false};const f=temp(o.e);await fsp.writeFile(f,o.data);return{file:f,drop:true}}
const size=f=>fsp.stat(f).then(s=>s.size,()=>0);
function handle(name,fn){ipcMain.handle(name,(ev,o)=>{if(ev.senderFrame!==win?.webContents.mainFrame)throw new Error('forbidden');return fn(o)})}
function run(exe,args,onErr){return new Promise(ok=>{let log='';const c=child=spawn(exe,args,{windowsHide:true,stdio:['ignore','ignore','pipe']});
  c.stderr.on('data',d=>{const s=d.toString();log=(log.slice(0,6000)+log.slice(6000).slice(-6000))+s;onErr?.(s,log)});
  c.on('error',e=>{child=null;ok({code:-1,log:String(e)})});c.on('close',code=>{child=null;ok({code,log})})})}
function kill(){const c=child;if(!c)return;if(win32)execFile('taskkill',['/pid',String(c.pid),'/t','/f'],{windowsHide:true},()=>{});else c.kill('SIGKILL')}

handle('ff',async o=>{const i=await input(o),out=o.ext?temp(o.ext):null;let dur=0;
  const r=await run(FF,['-hide_banner','-nostdin','-y','-i',i.file,...o.args,...(out?[out]:[])],(s,log)=>{
    if(!dur){const d=/Duration: (\d+):(\d+):([\d.]+)/.exec(log);if(d)dur=d[1]*3600+d[2]*60+ +d[3]}
    const t=[...s.matchAll(/time=(\d+):(\d+):([\d.]+)/g)].pop();if(t&&dur&&out)win?.webContents.send('progress',Math.min(1,(t[1]*3600+t[2]*60+ +t[3])/dur))});
  if(i.drop)fsp.rm(i.file,{force:true}).catch(()=>{});
  const sz=out&&r.code===0?await size(out):0;if(out&&!sz)fsp.rm(out,{force:true}).catch(()=>{});
  return{code:r.code,log:r.log,tmp:out,size:sz}});
handle('office',async o=>{const f=temp(o.e);if(o.path)await fsp.copyFile(o.path,f);else await fsp.writeFile(f,o.data);
  await run(LO,['-env:UserInstallation='+pathToFileURL(path.join(tmp,'lo')).href,'--headless','--norestore','--convert-to',o.ext,'--outdir',tmp,f]);
  fsp.rm(f,{force:true}).catch(()=>{});const out=f.replace(/[^.]+$/,o.ext);return{tmp:out,size:await size(out)}});
handle('readTmp',async p=>{if(!inTmp(p))throw new Error('forbidden');const b=await fsp.readFile(p);fsp.rm(p,{force:true}).catch(()=>{});return b});
const home=()=>path.join(app.getPath('desktop'),'KJ converter');
handle('openDir',async d=>{if(!d)await fsp.mkdir(d=home(),{recursive:true});if(!(await fsp.stat(d).catch(()=>null))?.isDirectory())return'The save folder no longer exists.';return shell.openPath(d)});
handle('save',async o=>{const dir=o.dest||home();
  let name=path.basename(String(o.name)).replace(/[<>:"/\\|?*\x00-\x1f]/g,'_');const e=/\.tar\.gz$/i.test(name)?name.slice(-7):path.extname(name),b=name.slice(0,name.length-e.length);
  try{if(!o.dest)await fsp.mkdir(dir,{recursive:true});for(let i=1;;i++){const p=path.join(dir,i===1?name:`${b} (${i})${e}`);
    try{if(o.tmp){if(!inTmp(o.tmp))throw new Error('forbidden');await fsp.copyFile(o.tmp,p,fs.constants.COPYFILE_EXCL);fsp.rm(o.tmp,{force:true}).catch(()=>{})}else await fsp.writeFile(p,o.data,{flag:'wx'});
      saved.add(p);return{path:p,name:path.basename(p),size:await size(p)}}
    catch(x){if(x.code!=='EEXIST')throw x}}}
  catch(x){return{error:({ENOSPC:'The disk is full.',EACCES:'Cannot save to this folder. Choose another location.',EPERM:'Cannot save to this folder. Choose another location.',ENOENT:'The save folder no longer exists.'})[x.code]||'Saving failed: '+x.message}}});
handle('stop',kill);handle('show',p=>{if(saved.has(p))shell.showItemInFolder(p)});
handle('pickDir',async()=>{const r=await dialog.showOpenDialog(win,{properties:['openDirectory','createDirectory'],title:'Where should converted files be saved?'});return r.canceled?'':r.filePaths[0]});
// Excel expects ; as the CSV separator where the decimal sign is a comma
const comma=()=>{try{return(1.5).toLocaleString(app.getSystemLocale()).includes(',')}catch{return false}};
handle('info',()=>({office:!!LO,sep:comma()?';':','}));

// ---- updates: asks GitHub for the latest release, downloads its setup and lets it take over ----
const REPO='lacikj1026/kj-converter',ASSET='KJ-converter-setup.exe';let upd=null;
const newer=(a,b)=>{a=a.split('.').map(Number);b=b.split('.').map(Number);for(let i=0;i<3;i++)if((a[i]||0)!==(b[i]||0))return(a[i]||0)>(b[i]||0);return false};
handle('checkUpdate',async()=>{try{
  const r=await net.fetch(`https://api.github.com/repos/${REPO}/releases/latest`,{headers:{Accept:'application/vnd.github+json'},signal:AbortSignal.timeout(15000)});if(!r.ok)return'';
  const j=await r.json(),v=String(j.tag_name).replace(/^v/,''),a=j.assets.find(x=>x.name===ASSET);
  if(!a||!/^\d+(\.\d+){1,2}$/.test(v)||!newer(v,app.getVersion())||!a.browser_download_url.startsWith(`https://github.com/${REPO}/releases/download/`))return'';
  upd={url:a.browser_download_url,size:a.size,digest:a.digest};return v}catch{return''}});
handle('update',async()=>{if(!upd)return'No update found.';
  try{const dir=path.join(app.getPath('temp'),'KJ converter update'),file=path.join(dir,ASSET);await fsp.rm(dir,{recursive:true,force:true});await fsp.mkdir(dir,{recursive:true});
    const r=await net.fetch(upd.url);if(!r.ok)throw new Error('HTTP '+r.status);
    const f=await fsp.open(file+'.part','w'),h=createHash('sha256');let got=0;
    try{for await(const c of r.body){await f.write(c);h.update(c);got+=c.length;win?.webContents.send('updating',got/upd.size)}}finally{await f.close()}
    if(got!==upd.size||(upd.digest&&upd.digest!=='sha256:'+h.digest('hex')))throw new Error('incomplete download');
    await fsp.rename(file+'.part',file);if(!win32)return'Downloaded.';
    spawn(file,['/update'],{detached:true,stdio:'ignore'}).unref();setTimeout(()=>app.quit(),300);return''}
  catch(x){return'The update could not be downloaded ('+x.message+').'}});

for(const s of['disable-background-networking','disable-component-update'])app.commandLine.appendSwitch(s);
if(!app.requestSingleInstanceLock())app.quit();else{
app.on('second-instance',()=>{if(win){if(win.isMinimized())win.restore();win.focus()}});
app.whenReady().then(()=>{tmp=fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(),'kj-converter-')));Menu.setApplicationMenu(null);
  win=new BrowserWindow({width:1180,height:820,minWidth:420,minHeight:520,title:'KJ converter',backgroundColor:'#0a0a0a',titleBarStyle:'hidden',titleBarOverlay:{color:'#0a0a0a',symbolColor:'#ffffff',height:43},show:false,icon:path.join(__dirname,'icon.png'),webPreferences:{preload:path.join(__dirname,'preload.js'),contextIsolation:true,sandbox:true,spellcheck:false,nodeIntegration:false}});
  win.once('ready-to-show',()=>win.show());win.webContents.on('will-navigate',e=>e.preventDefault());win.webContents.setWindowOpenHandler(()=>({action:'deny'}));
  win.on('closed',()=>{win=null});win.loadFile(path.join(__dirname,'index.html'))});
app.on('window-all-closed',()=>app.quit());
app.on('will-quit',()=>{kill();if(tmp)try{fs.rmSync(tmp,{recursive:true,force:true,maxRetries:3})}catch{}});}
