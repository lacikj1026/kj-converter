// Letölti az FFmpeg-et (nem fér bele a GitHub 100 MB-os fájlkorlátjába), és ellenőrzi az ujjlenyomatát.
import fs from 'node:fs';
import zlib from 'node:zlib';
import crypto from 'node:crypto';
const platform = process.argv[2] || process.platform;
const files = {
  win32: ['bin-win/ffmpeg.exe', 'ffmpeg-win32-x64.gz', '04e1307997530f9cf2fe35cba2ca7e8875ca91da02f89d6c7243df819c94ad00'],
  linux: ['bin-linux/ffmpeg', 'ffmpeg-linux-x64.gz', 'e7e7fb30477f717e6f55f9180a70386c62677ef8a4d4d1a5d948f4098aa3eb99'],
};
if (!files[platform]) throw new Error('Nem támogatott rendszer: ' + platform);
const [out, name, sha] = files[platform];
const hash = b => crypto.createHash('sha256').update(b).digest('hex');
if (fs.existsSync(out) && hash(fs.readFileSync(out)) === sha) process.exit(0);
console.log('FFmpeg letöltése…');
const r = await fetch('https://github.com/eugeneware/ffmpeg-static/releases/download/b6.1.1/' + name);
if (!r.ok) throw new Error('Letöltési hiba: ' + r.status);
const bin = zlib.gunzipSync(Buffer.from(await r.arrayBuffer()));
if (hash(bin) !== sha) throw new Error('Az FFmpeg ujjlenyomata nem egyezik.');
fs.mkdirSync(out.split('/')[0], { recursive: true });
fs.writeFileSync(out, bin, { mode: 0o755 });
