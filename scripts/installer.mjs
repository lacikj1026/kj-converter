// Builds the installer with NSIS (https://nsis.sourceforge.io)
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
const { version } = JSON.parse(fs.readFileSync('package.json', 'utf8'));
const exe = process.env.MAKENSIS || ['C:\\Program Files (x86)\\NSIS\\makensis.exe', 'C:\\Program Files\\NSIS\\makensis.exe'].find(p => fs.existsSync(p)) || 'makensis';
execFileSync(exe, ['-INPUTCHARSET', 'UTF8', '-V2', '-DVERSION=' + version, 'installer.nsi'], { cwd: 'build', stdio: 'inherit' });
console.log('Done: dist/KJ-converter-setup.exe');
