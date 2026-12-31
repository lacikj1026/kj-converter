// CodeWalker.Core (by dexyfex) reads and writes GTA V files. It is not part of this program:
// it is downloaded from nuget.org the first time a GTA V file is converted, and checked against these hashes.
const path=require('path'),fsp=require('fs').promises,zlib=require('zlib'),{createHash}=require('crypto');
const PACKAGES=[
  ['codewalker.core','1.0.3','CodeWalker.Core.dll','3de63d8e6e0589e28b1c5d6ce269ddd02a92103c87d0ef3ecdb86c3be8414660'],
  ['sharpdx','4.2.0','SharpDX.dll','117126040200faaa118f1312ad5a5b1e7d067c90abf6e726f18b6d1635216fc3'],
  ['sharpdx.mathematics','4.2.0','SharpDX.Mathematics.dll','cb107f2b73c7982a31a7f9dd2e74c1c262f7b79e8b40344053a22f2ad8f1d594']];
// a .nupkg is a zip: find the netstandard (or closest) build of the dll
function pick(b,dll){
  let e=b.length-22;while(e>=0&&b.readUInt32LE(e)!==0x06054b50)e--;if(e<0)throw new Error('damaged package');
  let o=b.readUInt32LE(e+16);const found={};
  for(let n=b.readUInt16LE(e+10);n--;){const nl=b.readUInt16LE(o+28),name=b.toString('utf8',o+46,o+46+nl).replace(/\\/g,'/');
    if(name.startsWith('lib/')&&name.endsWith('/'+dll))found[name.split('/')[1].toLowerCase()]=[b.readUInt16LE(o+10),b.readUInt32LE(o+20),b.readUInt32LE(o+42)];
    o+=46+nl+b.readUInt16LE(o+30)+b.readUInt16LE(o+32)}
  const f=found['net45']||found['netstandard2.0']||found['netstandard1.1'];if(!f)throw new Error(dll+' not found');
  const s=f[2]+30+b.readUInt16LE(f[2]+26)+b.readUInt16LE(f[2]+28),d=b.subarray(s,s+f[1]);return f[0]===8?zlib.inflateRawSync(d):d}
module.exports=async(base,fetch)=>{
  const dir=path.join(base,'gta-library-1.0.3'),ok=path.join(dir,'complete');
  if(await fsp.stat(ok).catch(()=>0))return dir;
  await fsp.mkdir(dir,{recursive:true});
  for(const[id,v,dll,sha]of PACKAGES){
    const r=await fetch(`https://api.nuget.org/v3-flatcontainer/${id}/${v}/${id}.${v}.nupkg`);if(!r.ok)throw new Error('HTTP '+r.status);
    const b=Buffer.from(await r.arrayBuffer()),h=createHash('sha256').update(b).digest('hex');
    if(h!==sha)throw new Error(`unexpected content in ${id} (${h})`);
    await fsp.writeFile(path.join(dir,dll),pick(b,dll))}
  await fsp.writeFile(ok,'');return dir};
