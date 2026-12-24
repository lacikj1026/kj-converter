// Telepítő készítése NSIS-szel (https://nsis.sourceforge.io)
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
const exe = process.env.MAKENSIS || ['C:\\Program Files (x86)\\NSIS\\makensis.exe', 'C:\\Program Files\\NSIS\\makensis.exe'].find(p => fs.existsSync(p)) || 'makensis';
execFileSync(exe, ['-INPUTCHARSET', 'UTF8', '-V2', 'installer.nsi'], { cwd: 'build', stdio: 'inherit' });
console.log('Kész: dist/KJ-converter-telepito.exe');
