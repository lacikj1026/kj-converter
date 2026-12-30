const {contextBridge,ipcRenderer:r,webUtils}=require('electron');
contextBridge.exposeInMainWorld('app',{
  pathOf:f=>{try{return webUtils.getPathForFile(f)}catch{return''}},
  ff:o=>r.invoke('ff',o),office:o=>r.invoke('office',o),gta:o=>r.invoke('gta',o),readTmp:p=>r.invoke('readTmp',p),save:o=>r.invoke('save',o),
  stop:()=>r.invoke('stop'),show:p=>r.invoke('show',p),openDir:d=>r.invoke('openDir',d),pickDir:()=>r.invoke('pickDir'),info:()=>r.invoke('info'),checkUpdate:()=>r.invoke('checkUpdate'),update:()=>r.invoke('update'),
  onUpdating:cb=>r.on('updating',(_,p)=>cb(p)),
  onProgress:cb=>r.on('progress',(_,p)=>cb(p))});
