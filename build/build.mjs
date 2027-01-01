// Baut die beiden Dateien eines Releases: das ganze Programm als ZIP und die kleine Update-Datei
// Aufruf: UPDATE_REPO=name/projekt node build/build.mjs
import fs from 'node:fs'; import crypto from 'node:crypto'; import { execFileSync as run } from 'node:child_process';
import * as R from 'resedit';
const ELECTRON = '45.8.2', SHA = '995589212d0daceb6e37e828dcc565765c343aba9bf2b7acbc4f912c8b1be3b3';
const repo = process.env.UPDATE_REPO || process.env.GITHUB_REPOSITORY; if (!repo) throw new Error('UPDATE_REPO fehlt');
const NAME = 'Spotify Widget', out = `dist/${NAME}`, zip = `electron-${ELECTRON}.zip`;
fs.rmSync('dist', { recursive: true, force: true }); fs.mkdirSync(out, { recursive: true });
if (!fs.existsSync(zip)) run('curl', ['-fsSL', '-o', zip, `https://github.com/electron/electron/releases/download/v${ELECTRON}/electron-v${ELECTRON}-win32-x64.zip`]);
if (crypto.createHash('sha256').update(fs.readFileSync(zip)).digest('hex') !== SHA) throw new Error('Prüfsumme von Electron stimmt nicht');
run('unzip', ['-q', zip, '-d', out]);
fs.rmSync(`${out}/resources/default_app.asar`, { force: true }); fs.renameSync(`${out}/LICENSE`, `${out}/LICENSE.electron.txt`);
for (const f of fs.readdirSync(`${out}/locales`)) if (!['de.pak', 'en-US.pak'].includes(f)) fs.rmSync(`${out}/locales/${f}`);
fs.cpSync('src', `${out}/resources/app`, { recursive: true });
const pj = `${out}/resources/app/package.json`, pkg = JSON.parse(fs.readFileSync(pj)); pkg.updateRepo = repo; fs.writeFileSync(pj, JSON.stringify(pkg, null, 2));
fs.copyFileSync('build/LIESMICH.txt', `${out}/LIESMICH.txt`);

// Symbol und Angaben in die EXE schreiben
const exe = R.NtExecutable.from(fs.readFileSync(`${out}/electron.exe`)), res = R.NtExecutableResource.from(exe), ico = R.Data.IconFile.from(fs.readFileSync('build/icon.ico'));
for (const x of R.Resource.IconGroupEntry.fromEntries(res.entries)) R.Resource.IconGroupEntry.replaceIconsForResource(res.entries, x.id, x.lang, ico.icons.map(i => i.data));
const v = R.Resource.VersionInfo.fromEntries(res.entries)[0], l = v.getAllLanguagesForStringValues()[0], n = pkg.version.split('.').map(Number);
v.setStringValues(l, { FileDescription: NAME, ProductName: NAME, OriginalFilename: `${NAME}.exe`, InternalName: NAME }); v.setFileVersion(...n, 0, l.lang); v.setProductVersion(...n, 0, l.lang); v.outputToResourceEntries(res.entries);
res.outputResource(exe); fs.writeFileSync(`${out}/${NAME}.exe`, Buffer.from(exe.generate())); fs.rmSync(`${out}/electron.exe`);

run('node', ['build/bundle.mjs', `${out}/resources/app`, 'dist/widget-update.json.gz'], { stdio: 'inherit' });
run('zip', ['-9qr', 'Spotify-Widget-Windows.zip', NAME], { cwd: 'dist' });
// Text für das Release: der oberste Abschnitt aus CHANGELOG.md
const m = new RegExp(`^## ${pkg.version.replaceAll('.', '\\.')}\\n([\\s\\S]*?)(?=^## |$(?![\\s\\S]))`, 'm').exec(fs.readFileSync('CHANGELOG.md', 'utf8')); fs.writeFileSync('dist/notes.md', (m ? m[1] : '').trim() + '\n');
console.log('Fertig: Version', pkg.version);
