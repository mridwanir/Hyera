// Uji buildStatus() Astrid: fixture sintetis + oracle terpisah dari git lokal dan docs/status.md (bukan mesin yang diuji).
const assert = require('assert');
const fs = require('fs');
const path = require('path');
const cp = require('child_process');
const { buildStatus, parseStatusMd } = require('./astrid_status_core.js');

let n = 0;
const t = (name, fn) => { try { fn(); n += 1; } catch (e) { console.log('GAGAL: ' + name); throw e; } };
const text = (r, topik) => r.fakta.filter((f) => !topik || f.topik === topik).map((f) => f.teks).join('\n');

// ---------- fixture sintetis ----------
const MD = [
  '## Sedang berjalan', '', '| Komponen | Versi | Status | Dokumen |', '| :--- | :--- | :--- | :--- |',
  '| Core | `v2.0.0` | Sedang disusun | [x](y.md) |', '| Gateway | — | Tidak ada pekerjaan aktif | — |', '',
  '## Core (n8n, tag `vX.Y.Z`)', '', '| Versi | Isi | Status | Tag → commit | Tanggal | Dokumen bukti |', '| :--- | :--- | :--- | :--- | :--- | :--- |',
  '| `v1.1.0` | Dua | RELEASED | `v1.1.0` → `bbbbbbb` | 2026-02-02 | [a](b) |',
  '| `v1.0.1` | Satu koma satu | VERIFIED (tanpa tag) | — | 2026-01-15 | [a](b) |',
  '| `v1.0.0` | Satu | RELEASED | `v1.0.0` → `aaaaaaa` | 2026-01-01 | [a](b) |', '',
  '## Gateway (`services/gateway/`, tag `gateway-vX.Y.Z`)', '', '| Versi | Isi | Status | Tag → commit | Tanggal | Dokumen bukti |', '| :--- | :--- | :--- | :--- | :--- | :--- |',
  '| `gateway-v0.2.0` | G | RELEASED | `gateway-v0.2.0` → `ccccccc` | 2026-02-03 | [a](b) |', '',
  '## App (`apps/x/`, tag `app-vX.Y.Z`)', '', '| Versi | Isi | Status | Tag → commit | Tanggal | Dokumen bukti |', '| :--- | :--- | :--- | :--- | :--- | :--- |',
  '| `app-v0.5.0` | A | RELEASED | `app-v0.5.0` → `ddddddd` | 2026-02-04 | [a](b) |', '',
  '## Matrix kompatibilitas', '', '| App | Build Android | Gateway | Core | Kontrak API | `text_chat` | Bukti |', '| :--- | :---: | :--- | :--- | :--- | :---: | :--- |',
  '| `app-v0.5.0` | 12 | `gateway-v0.2.0` | `v1.1.0` | `/api/v1` | ✅ | uji |', ''
].join('\n');
const TAGS = [
  { name: 'v1.0.0', commit: { sha: 'aaaaaaa1111111111111111111111111111111aa' } },
  { name: 'v1.1.0', commit: { sha: 'bbbbbbb2222222222222222222222222222222bb' } },
  { name: 'v1.10.0', commit: { sha: 'eeeeeee3333333333333333333333333333333ee' } },
  { name: 'gateway-v0.2.0', commit: { sha: 'ccccccc4444444444444444444444444444444cc' } },
  { name: 'app-v0.5.0', commit: { sha: 'ddddddd5555555555555555555555555555555dd' } }
];
const okIn = (md, tags) => ({ tags: { status: 'ok', list: tags || TAGS }, statusMd: { status: 'ok', text: md === undefined ? MD : md } });

t('tag terakhir memakai urutan versi, bukan urutan huruf (v1.10.0 > v1.1.0)', () => {
  const r = buildStatus(okIn(MD.replace('| `v1.0.0`', '| `v1.0.0`')));
  assert.ok(text(r, 'core').indexOf('Tag Core terakhir: v1.10.0 -> eeeeeee') === 0, text(r, 'core'));
});
t('tag di GitHub tanpa baris RELEASED dilaporkan sebagai ketidaksesuaian', () => {
  const r = buildStatus(okIn());
  assert.ok(r.ketidaksesuaian.some((m) => m.indexOf('v1.10.0') >= 0 && m.indexOf('tidak mencatatnya sebagai RELEASED') >= 0), JSON.stringify(r.ketidaksesuaian));
});
t('tanpa tag tambahan dan data selaras: tidak ada ketidaksesuaian', () => {
  const r = buildStatus(okIn(MD, TAGS.filter((x) => x.name !== 'v1.10.0')));
  assert.deepStrictEqual(r.ketidaksesuaian, []);
  assert.ok(text(r, 'ketidaksesuaian').indexOf('Tidak ada ketidaksesuaian') === 0);
  assert.strictEqual(r.status, 'ok');
});
t('RELEASED di status.md tetapi tag tidak ada di GitHub', () => {
  const r = buildStatus(okIn(MD, TAGS.filter((x) => x.name !== 'v1.0.0' && x.name !== 'v1.10.0')));
  assert.ok(r.ketidaksesuaian.some((m) => m.indexOf('v1.0.0') >= 0 && m.indexOf('tidak ada di GitHub') >= 0));
});
t('commit di status.md berbeda dengan tag GitHub', () => {
  const r = buildStatus(okIn(MD.replace('`v1.0.0` → `aaaaaaa`', '`v1.0.0` → `9999999`'), TAGS.filter((x) => x.name !== 'v1.10.0')));
  assert.ok(r.ketidaksesuaian.some((m) => m.indexOf('9999999') >= 0 && m.indexOf('aaaaaaa') >= 0), JSON.stringify(r.ketidaksesuaian));
});
t('VERIFIED tanpa tag disebut apa adanya', () => {
  const r = buildStatus(okIn());
  assert.ok(text(r, 'core').indexOf('Core v1.0.1: VERIFIED tanpa tag') >= 0);
});
t('baris matriks dan tanggal untuk tag App terakhir', () => {
  const r = buildStatus(okIn());
  const m = text(r, 'matrix');
  assert.ok(m.indexOf('app-v0.5.0 (build 12) dengan gateway-v0.2.0 dan Core v1.1.0') >= 0, m);
  assert.ok(m.indexOf('Tanggal app-v0.5.0: 2026-02-04') >= 0, m);
});
t('versi workflow live selalu tidak diketahui', () => {
  const r = buildStatus(okIn());
  assert.ok(text(r, 'workflow_live').indexOf('tidak diketahui; pembacaan langsung belum tersedia') >= 0);
});
t('tag GitHub tidak terbaca: tidak menebak, status partial', () => {
  const r = buildStatus({ tags: { status: 'error' }, statusMd: { status: 'ok', text: MD } });
  assert.strictEqual(r.status, 'partial');
  assert.ok(text(r, 'core').indexOf('Tag Core terakhir: tidak diketahui') === 0);
  assert.ok(text(r, 'ketidaksesuaian').indexOf('tidak diketahui') >= 0);
  assert.ok(!/fe4b35a|aaaaaaa/.test(text(r, 'core').split('\n')[0]));
});
t('status.md tidak terbaca: tidak menebak status rilis', () => {
  const r = buildStatus({ tags: { status: 'ok', list: TAGS }, statusMd: { status: 'error' } });
  assert.strictEqual(r.status, 'partial');
  assert.ok(text(r, 'berjalan').indexOf('tidak diketahui') >= 0);
  assert.ok(r.tidak_diketahui.indexOf('core_status') >= 0);
});
t('status.md kosong dianggap tidak terbaca', () => {
  const r = buildStatus({ tags: { status: 'ok', list: TAGS }, statusMd: { status: 'ok', text: '   ' } });
  assert.strictEqual(r.status, 'partial');
});
t('kedua sumber gagal: semua tidak diketahui', () => {
  const r = buildStatus({});
  assert.strictEqual(r.status, 'error');
  assert.ok(r.fakta.every((f) => f.topik === 'workflow_live' || f.teks.indexOf('tidak diketahui') >= 0 || f.teks.indexOf('tidak terbaca') >= 0));
});
t('setiap fakta membawa rujukan sumber', () => {
  const r = buildStatus(okIn());
  r.fakta.forEach((f) => assert.ok(/tag GitHub|status\.md|pembacaan langsung|tidak terbaca/.test(f.teks), f.teks));
});
t('tidak ada kurung kurawal ganda di hasil', () => {
  assert.ok(JSON.stringify(buildStatus(okIn()).fakta).indexOf('{{') < 0);
});

// ---------- oracle: 10 pertanyaan dari git lokal + status.md (kode terpisah dari mesin) ----------
const root = path.resolve(__dirname, '..', '..');
const git = (a) => cp.execSync('git ' + a, { cwd: root }).toString().trim();
let haveGit = true;
try { git('rev-parse --git-dir'); } catch (e) { haveGit = false; }
const mdFile = path.join(root, 'docs', 'status.md');
if (haveGit && fs.existsSync(mdFile) && git('tag').length) {
  const realMd = fs.readFileSync(mdFile, 'utf8');
  const names = git('tag').split('\n').filter((x) => x);
  const realTags = names.map((nm) => ({ name: nm, commit: { sha: git('rev-list -n1 ' + nm) } }));
  const lastOf = (re) => names.filter((x) => re.test(x)).sort((a, b) => {
    const pa = a.match(/[0-9]+/g).map(Number);
    const pb = b.match(/[0-9]+/g).map(Number);
    for (let k = 0; k < 3; k += 1) { if ((pa[k] || 0) !== (pb[k] || 0)) return (pa[k] || 0) - (pb[k] || 0); }
    return 0;
  }).pop();
  const lines = realMd.split('\n');
  const rowStarting = (prefix) => lines.find((l) => l.indexOf(prefix) === 0) || '';
  const r = buildStatus({ tags: { status: 'ok', list: realTags }, statusMd: { status: 'ok', text: realMd } });

  t('Q1 tag Core terakhir dan commit', () => {
    const tag = lastOf(/^v[0-9]+[.][0-9]+[.][0-9]+$/);
    assert.ok(text(r, 'core').indexOf(tag + ' -> ' + git('rev-list -n1 ' + tag).slice(0, 7)) >= 0);
  });
  t('Q2 tag Gateway terakhir', () => {
    const tag = lastOf(/^gateway-v/);
    assert.ok(text(r, 'gateway').indexOf(tag + ' -> ' + git('rev-list -n1 ' + tag).slice(0, 7)) >= 0);
  });
  t('Q3 tag App terakhir', () => {
    const tag = lastOf(/^app-v/);
    assert.ok(text(r, 'app').indexOf(tag + ' -> ' + git('rev-list -n1 ' + tag).slice(0, 7)) >= 0);
  });
  t('Q4 v0.3.12 RELEASED dan tanggalnya', () => {
    const row = rowStarting('| `v0.3.12`');
    assert.ok(row.indexOf('| RELEASED |') >= 0);
    const date = row.match(/[0-9]{4}-[0-9]{2}-[0-9]{2}/)[0];
    assert.ok(text(r, 'core').indexOf('status RELEASED, tanggal ' + date + ' (status.md baris Core v0.3.12)') >= 0);
    assert.ok(r.rilis_menurut_status_md.indexOf('v0.3.12 -> ' + row.match(/`v0.3.12` → `([0-9a-f]+)`/)[1].slice(0, 7) + ' RELEASED ' + date) >= 0);
  });
  t('Q5 baris Core di Sedang berjalan', () => {
    const row = lines.find((l) => l.indexOf('| Core |') === 0);
    const status = row.split('|')[3].trim().slice(0, 60);
    const first = status.replace(/[`]/g, '').slice(0, 40);
    assert.ok(text(r, 'berjalan').indexOf('Sedang berjalan: Core') >= 0 && text(r, 'berjalan').indexOf(first) >= 0, first);
  });
  t('Q6 versi Core VERIFIED tanpa tag', () => {
    const verified = lines.filter((l) => l.indexOf('| `v0.') === 0 && l.indexOf('VERIFIED') >= 0).map((l) => l.split('|')[1].replace(/[`]/g, '').trim());
    assert.ok(verified.length > 0);
    verified.forEach((v) => assert.ok(text(r, 'core').indexOf('Core ' + v + ': VERIFIED tanpa tag') >= 0, v));
  });
  t('Q7 Gateway live menurut status.md versus tag', () => {
    const row = lines.find((l) => l.indexOf('| Gateway |') === 0);
    assert.ok(row.indexOf('live') >= 0);
    assert.ok(text(r, 'berjalan').indexOf('Sedang berjalan: Gateway') >= 0 && text(r, 'berjalan').indexOf('live') >= 0);
    assert.ok(text(r, 'gateway').indexOf(lastOf(/^gateway-v/)) >= 0);
  });
  t('Q8 kompatibilitas App dan Core menurut matriks', () => {
    const tag = lastOf(/^app-v/);
    const row = rowStarting('| `' + tag + '`') && lines.filter((l) => l.indexOf('| `' + tag + '` | ') === 0 && l.split('|')[3].indexOf('gateway-v') >= 0)[0];
    const c = row.split('|').map((x) => x.replace(/[`]/g, '').trim());
    assert.ok(text(r, 'matrix').indexOf(tag + ' (build ' + c[2] + ') dengan ' + c[3] + ' dan Core ' + c[4]) >= 0, text(r, 'matrix'));
  });
  t('Q9 tanggal App terbaru', () => {
    const tag = lastOf(/^app-v/);
    const row = lines.filter((l) => l.indexOf('| `' + tag + '` | ') === 0 && l.split('|')[3].indexOf('gateway-v') < 0)[0];
    const date = row.match(/[0-9]{4}-[0-9]{2}-[0-9]{2}/)[0];
    assert.ok(text(r, 'matrix').indexOf('Tanggal ' + tag + ': ' + date) >= 0 || text(r, 'app').indexOf(date) >= 0, tag + ' ' + date);
  });
  t('Q10 ketidaksesuaian: data nyata selaras; salinan sintetis yang diubah terdeteksi', () => {
    assert.deepStrictEqual(r.ketidaksesuaian, []);
    const broken = realMd.replace('`v0.3.12` → `fe4b35a`', '`v0.3.12` → `0000000`');
    const r2 = buildStatus({ tags: { status: 'ok', list: realTags }, statusMd: { status: 'ok', text: broken } });
    assert.ok(r2.ketidaksesuaian.length === 1 && r2.ketidaksesuaian[0].indexOf('0000000') >= 0, JSON.stringify(r2.ketidaksesuaian));
    const r3 = buildStatus({ tags: { status: 'ok', list: realTags.concat([{ name: 'v9.9.9', commit: { sha: '1234567890abcdef' } }]) }, statusMd: { status: 'ok', text: realMd } });
    assert.ok(r3.ketidaksesuaian.some((m) => m.indexOf('v9.9.9') >= 0));
  });
} else {
  console.log('(oracle git dilewati: git atau status.md tidak tersedia)');
}

console.log(n + '/' + n + ' lulus');
