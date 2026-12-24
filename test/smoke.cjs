// Starts the packaged app and converts a few sample files.
const { _electron } = require('playwright-core'), fs = require('fs'), os = require('os'), path = require('path');
(async () => {
  const exe = process.argv[2], dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kj-'));
  const wav = Buffer.alloc(44 + 88200); wav.write('RIFF', 0); wav.writeUInt32LE(36 + 88200, 4); wav.write('WAVEfmt ', 8); wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22); wav.writeUInt32LE(44100, 24); wav.writeUInt32LE(88200, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(88200, 40);
  const src = { 'crème brûlée.wav': [wav, 'mp3'], 'naïve text.md': ['# Heading\n\nA **café** déjà vu', 'pdf'], 'table.csv': ['name;price\npear;5\n', 'xlsx'], 'drawing.svg': ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 9 9"><circle cx="4" cy="4" r="3"/></svg>', 'gif'] };
  for (const n in src) fs.writeFileSync(path.join(dir, n), src[n][0]);
  const app = await _electron.launch({ executablePath: path.resolve(exe || 'dist/win-unpacked/KJConverter.exe'), args: process.env.KJ_ARGS ? process.env.KJ_ARGS.split(' ') : [] });
  await app.evaluate(({ app }, d) => app.setPath('downloads', d), dir);
  const w = await app.firstWindow(), names = Object.keys(src);
  await w.setInputFiles('#file', names.map(n => path.join(dir, n)));
  const sel = await w.$$('#list select');
  for (let i = 0; i < sel.length; i++) await sel[i].selectOption(src[names[i]][1]);
  await w.click('#run');
  await w.waitForFunction(() => [...document.querySelectorAll('#list .act')].every(b => /Show file|Retry/.test(b.textContent)), null, { timeout: 120000 });
  const st = await w.$$eval('#list .st', x => x.map(e => e.textContent));
  await app.close(); console.log(st.join('\n'));
  for (const n of names) { const f = path.join(dir, 'KJ converter', n.replace(/\.\w+$/, '.' + src[n][1])); if (!fs.existsSync(f) || !fs.statSync(f).size) throw new Error('Missing: ' + f); }
  console.log('All good.');
})().catch(e => { console.error(e); process.exit(1); });
