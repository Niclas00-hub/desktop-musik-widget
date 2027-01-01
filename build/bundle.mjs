// Packt src/ in die kleine Update-Datei: node build/bundle.mjs <src> <ziel>
import fs from 'node:fs'; import path from 'node:path'; import zlib from 'node:zlib';
const [src, out] = process.argv.slice(2), files = {};
(function walk(d) { for (const e of fs.readdirSync(path.join(src, d), { withFileTypes: true }).sort((a, b) => a.name < b.name ? -1 : 1)) { const p = d ? d + '/' + e.name : e.name; e.isDirectory() ? walk(p) : files[p] = fs.readFileSync(path.join(src, p)).toString('base64'); } })('');
const pkg = JSON.parse(fs.readFileSync(path.join(src, 'package.json')));
fs.writeFileSync(out, zlib.gzipSync(JSON.stringify({ version: pkg.version, minElectron: pkg.minElectron, files }), { level: 9 }));
console.log(pkg.version, Object.keys(files).length, 'Dateien', fs.statSync(out).size, 'Bytes');
