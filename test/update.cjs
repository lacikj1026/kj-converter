// Pretends to be version 1.0.0, then uses the app's own Update button.
const { _electron } = require('playwright-core'), path = require('path');
(async () => {
  const app = await _electron.launch({ executablePath: path.resolve(process.argv[2] || 'dist/win-unpacked/KJConverter.exe'), args: process.env.KJ_ARGS ? process.env.KJ_ARGS.split(' ') : [] });
  const w = await app.firstWindow();
  await app.evaluate(({ app }) => { app.getVersion = () => '1.0.0'; });
  await w.reload(); await w.waitForSelector('#update:not([hidden])', { timeout: 30000 });
  console.log(await w.textContent('#update'));
  if (process.env.SHOT) await w.screenshot({ path: process.env.SHOT });
  const closed = new Promise(ok => app.process().on('exit', ok));
  await w.click('#update');
  if (process.platform === 'win32') await Promise.race([closed, new Promise((_, no) => setTimeout(async () => no(new Error('The app did not hand over to the setup. It shows: ' + await Promise.race([w.evaluate(() => document.getElementById('update').textContent + ' / ' + document.getElementById('sayh').textContent), new Promise(ok => setTimeout(ok, 5000, 'nothing'))]).catch(e => e.message))), 150000))]);
  else { await w.waitForFunction(() => /Downloaded/.test(document.getElementById('sayh').textContent), null, { timeout: 200000 }); await app.close(); }
  console.log('Update handed over.'); process.exit(0);
})().catch(e => { console.error(e); process.exit(1); });
