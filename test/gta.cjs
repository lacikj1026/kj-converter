// Converts the made-up GTA V files from test/gta/make.py in every direction: gta.cjs <folder with them>
const { _electron } = require('playwright-core'), fs = require('fs'), os = require('os'), path = require('path');
(async () => {
  const inp = path.resolve(process.argv[2]), dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kj-')), out = path.join(dir, 'KJ converter');
  const dev = process.env.KJ_APP, app = await _electron.launch({ executablePath: path.resolve(dev || 'dist/win-unpacked/KJConverter.exe'), args: process.env.KJ_ARGS ? process.env.KJ_ARGS.split(' ') : [] });
  await app.evaluate(({ app }, d) => app.setPath('desktop', d), dir);
  const w = await app.firstWindow();
  const convert = async (file, target) => {
    await w.setInputFiles('#file', file); await w.waitForSelector('#list li'); await w.selectOption('#list select', target); await w.click('#run');
    await w.waitForFunction(() => /Show|Retry/.test(document.querySelector('#list .act').textContent), null, { timeout: 180000 });
    const s = await w.textContent('#list .st'); await w.click('#clear'); console.log(path.basename(file), '->', target, '|', s); return s;
  };
  const good = async (f, t, made) => { const s = await convert(f, t); const p = path.join(out, made); if (!/^Saved/.test(s) || !fs.existsSync(p)) throw new Error('missing ' + made); return p; };
  const bad = async (f, t, text) => { const s = await convert(f, t); if (!s.includes(text)) throw new Error('expected: ' + text); };
  for (const [n, k, tex] of [['paint', 'ytd', 'red'], ['car', 'yft', 'paint'], ['parts', 'ydd', 'face'], ['prop', 'ydr', 'skin']]) {
    const bin = await good(path.join(inp, `${n}.${k}.xml`), k, `${n}.${k}`);
    const x = await good(bin, 'xml', `${n}.${k}.xml`);
    if (!fs.existsSync(path.join(out, n, tex + '.dds'))) throw new Error('texture not saved next to the XML');
    const again = await good(x, k, `${n} (2).${k}`);
    if (!fs.readFileSync(bin).equals(fs.readFileSync(again))) throw new Error(n + ' changed in a round trip');
  }
  await good(path.join(out, 'car.yft'), 'ydd', 'car.ydd'); await good(path.join(out, 'car.yft'), 'ydr', 'car.ydr'); await good(path.join(out, 'car.ydd'), 'ytd', 'car.ytd');
  await good(path.join(out, 'paint.ytd'), 'png', path.join('paint-png', 'red.png'));
  await bad(path.join(inp, 'locked.yft'), 'xml', 'escrow'); await bad(path.join(inp, 'lost.ytd.xml'), 'ytd', 'missing: gone.dds'); await bad(path.join(inp, 'bare.yft.xml'), 'ytd', 'no textures');
  await app.close(); console.log('All good.'); process.exit(0);
})().catch(e => { console.error(e); process.exit(1); });
