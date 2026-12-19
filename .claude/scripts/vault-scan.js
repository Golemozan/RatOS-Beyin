#!/usr/bin/env node
/**
 * RatOS vault health scanner — /vault-health skill'inin tarama motoru.
 *
 *   node .claude/scripts/vault-scan.js
 *
 * Broken wikilink, orphan not, eksik frontmatter ve context maliyeti (en buyuk
 * dosyalar) raporlar. Goz karari saymak yerine bunu calistir: sayilar gercek olsun.
 *
 * GOTCHAS (2026-07-27, bu script yazilirken canli olarak isirdi):
 *  - Obsidian wikilink'i UC sekilde cozer: duz basename [[Core]], yol formatli
 *    [[850-Echo/Core]], ve .md uzantili [[CLAUDE.md]]. Sadece basename'e bakan bir
 *    tarayici 17 kirik link raporladi; gercek sayi 8'di. Ucunu de dene.
 *  - Backtick icindeki `[[ornek]]` Obsidian'da link DEGIL, duz metin. Dokumantasyon
 *    dosyalari (CLAUDE.md) konvansiyon anlatirken bunu yazar. Ayiklanmazsa yanlis
 *    pozitif uretir.
 */
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
// .agents da .claude gibi arac dizini: icindeki .md'ler vault notu degil, skill
// dokumanidir. Atlanmazsa hallmark tek basina ~100 sahte "orphan + frontmatter yok"
// uretir ve raporu okunamaz hale getirir (2026-08-03'te tam olarak bu oldu).
const SKIP = new Set(['.git', 'node_modules', '.claude', '.agents', '.obsidian']);
// Yapisal dosyalar: hicbir yerden linklenmemeleri ve frontmatter'siz olmalari normal.
const STRUCTURAL = /(^|[\\\/])(README|CLAUDE|AGENTS)\.md$/i;
// Mem0'a senkronlanan veri dosyalari ve sablonlar: vault notu degil, frontmatter beklenmez.
const DATA_FILES = /(Context-Cards|tool-configs|Templates)[\\\/]/;

const files = [];
(function walk(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (SKIP.has(e.name)) continue;
    const p = path.join(dir, e.name);
    // Kendi .git'i olan alt dizin = bagimsiz proje deposu (or. garage-trader).
    // Vault'un notu degil, kendi dokumantasyonu var; buranin kurallari ona islemez.
    if (e.isDirectory() && fs.existsSync(path.join(p, '.git'))) continue;
    if (e.isDirectory()) walk(p);
    else if (e.name.endsWith('.md')) files.push(p);
  }
})(ROOT);

const byName = new Map();
for (const f of files) {
  const b = path.basename(f, '.md');
  if (!byName.has(b)) byName.set(b, []);
  byName.get(b).push(path.relative(ROOT, f));
}

// Inline kod ve fenced blok icindeki wikilink'ler link degil - once temizle.
const stripCode = (t) => t.replace(/```[\s\S]*?```/g, '').replace(/`[^`\n]*`/g, '');

const linkRe = /\[\[([^\]|#]+)(?:[|#][^\]]*)?\]\]/g;
const broken = [];
const linkedTargets = new Set();
const noFrontmatter = [];

for (const f of files) {
  const rel = path.relative(ROOT, f);
  const txt = fs.readFileSync(f, 'utf8');
  if (!txt.startsWith('---') && !STRUCTURAL.test(rel) && !DATA_FILES.test(rel)) noFrontmatter.push(rel);

  let m;
  const body = stripCode(txt);
  while ((m = linkRe.exec(body))) {
    const raw = m[1].trim();
    const stripped = raw.replace(/\.md$/i, '');
    const base = stripped.split('/').pop();
    if (byName.has(stripped)) linkedTargets.add(stripped);
    else if (fs.existsSync(path.join(ROOT, stripped + '.md'))) linkedTargets.add(base);
    else if (byName.has(base)) linkedTargets.add(base);
    else broken.push({ src: rel, target: raw });
  }
}

const orphans = [];
for (const [name, paths] of byName) {
  if (linkedTargets.has(name)) continue;
  for (const p of paths) if (!STRUCTURAL.test(p) && !DATA_FILES.test(p)) orphans.push(p);
}

const brokenByTarget = new Map();
for (const b of broken) {
  if (!brokenByTarget.has(b.target)) brokenByTarget.set(b.target, []);
  brokenByTarget.get(b.target).push(b.src);
}

const sizes = files.map(f => ({
  rel: path.relative(ROOT, f),
  lines: fs.readFileSync(f, 'utf8').split('\n').length,
  kb: Math.round(fs.statSync(f).size / 1024),
})).sort((a, b) => b.kb - a.kb);

const h = (s) => console.log('\n=== ' + s + ' ===');

console.log('RatOS vault taramasi — ' + files.length + ' .md dosyasi');

h('KIRIK LINKLER: ' + brokenByTarget.size + ' hedef / ' + broken.length + ' gecis');
if (!brokenByTarget.size) console.log('  (temiz)');
[...brokenByTarget.entries()].sort((a, b) => b[1].length - a[1].length)
  .forEach(([t, s]) => console.log(`  [[${t}]]  ${s.length}x  <- ${[...new Set(s)].slice(0, 3).join(', ')}`));

h('ORPHAN (hicbir yerden linklenmemis): ' + orphans.length);
if (!orphans.length) console.log('  (temiz)');
orphans.sort().forEach(o => console.log('  ' + o));

h('FRONTMATTER YOK: ' + noFrontmatter.length);
if (!noFrontmatter.length) console.log('  (temiz)');
noFrontmatter.sort().forEach(o => console.log('  ' + o));

h('EN BUYUK 10 (context maliyeti)');
sizes.slice(0, 10).forEach(s =>
  console.log(`  ${String(s.lines).padStart(5)} satir  ${String(s.kb).padStart(4)}KB  ${s.rel}`));

// Enjekte edilen satir sayisi, dosyanin tamami DEGIL — session-start.ps1 ikisini
// farkli okur: Last-Session.md birebir (45 satirda KESILIR), Threads.md ise sadece
// `## Active Threads` bolumu. Tum dosyayi olcmek Threads'te kalici yanlis alarm
// uretir: Closed Threads bolumu context'e hic girmez, buyumesi bedava. (2026-08-03)
const injectedLines = (rel) => {
  const txt = fs.readFileSync(path.join(ROOT, rel), 'utf8');
  const lines = txt.split(/\r?\n/);
  if (rel.includes('Last-Session')) return lines.length;
  let capture = false, n = 0;
  for (const l of lines) {
    if (/^## Active/.test(l)) { capture = true; continue; }
    if (/^## /.test(l) && capture) break;
    if (capture) n++;
  }
  return n;
};

const echo = sizes.filter(s => /850-Echo.(Threads|Last-Session)\.md$/.test(s.rel));
h('HAFIZA BUTCESI (her oturum context\'e enjekte edilir)');
echo.forEach(s => {
  const isLast = s.rel.includes('Last-Session');
  const cap = isLast ? 45 : 60;
  const n = injectedLines(s.rel);
  const scope = isLast ? 'birebir, tavani asinca KESILIR' : 'sadece Active bolumu';
  const flag = n > cap ? '  <-- SISMIS, sablona geri cek' : '  ok';
  console.log(`  ${String(n).padStart(5)}/${cap} satir enjekte (${scope})  ${s.rel}${flag}`);
  console.log(`        dosyanin tamami: ${s.lines} satir ${s.kb}KB`);
});
