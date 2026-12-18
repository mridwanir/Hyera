// Uji planEstimate() F-ALANA-79 (sintetis, tanpa model/database).
const assert = require('assert');
const { planEstimate, estCancelText, estSplitTotal, estParseMinutes, estParseRefs } = require('./estimate_core.js');
let n = 0;
const t = (name, fn) => { try { fn(); n += 1; } catch (e) { console.log('GAGAL: ' + name); throw e; } };
const T = [{ id: 'a1', title: 'Siapkan materi' }, { id: 'b2', title: 'Review proposal' }, { id: 'c3', title: 'Kirim laporan' }];

t('satu tugas: tulis, mode kosong boleh', () => {
  const r = planEstimate({ task_refs: 'a1', minutes: '90', mode: '', tasks: T });
  assert.strictEqual(r.status, 'write'); assert.strictEqual(r.rows.length, 1); assert.strictEqual(r.rows[0].minutes, 90);
  assert.ok(r.text.indexOf('Siapkan materi: 1 j 30 mnt') >= 0 && r.text.indexOf('batal estimasi') >= 0);
});
t('banyak tugas satu angka tanpa mode -> needs_clarification, tidak menulis', () => {
  const r = planEstimate({ task_refs: 'a1,b2', minutes: '90', mode: '', tasks: T });
  assert.strictEqual(r.status, 'needs_clarification'); assert.strictEqual(r.mode_sql, 'none'); assert.strictEqual(r.rows.length, 0);
  assert.ok(r.text.indexOf('masing-masing tugas atau total') >= 0 && r.text.indexOf('Belum ada yang disimpan') >= 0);
});
t('each: tiap tugas sama', () => {
  const r = planEstimate({ task_refs: 'a1;b2', minutes: '90', mode: 'each', tasks: T });
  assert.deepStrictEqual(r.rows.map((x) => x.minutes), [90, 90]);
});
t('total: 90 untuk 2 tugas -> 45 + 45', () => {
  const r = planEstimate({ task_refs: 'a1,b2', minutes: '90', mode: 'total', tasks: T });
  assert.deepStrictEqual(r.rows.map((x) => x.minutes), [45, 45]);
  assert.ok(r.text.indexOf('Estimasi total 1 j 30 mnt saya bagi ke 2 tugas') >= 0);
});
t('total ganjil: sisa ke tugas terakhir, jumlah tetap sama', () => {
  const r = planEstimate({ task_refs: 'a1,b2,c3', minutes: '100', mode: 'total', tasks: T });
  assert.deepStrictEqual(r.rows.map((x) => x.minutes), [35, 35, 30]);
  assert.strictEqual(r.rows.reduce((s, x) => s + x.minutes, 0), 100);
});
t('total kecil: tetap jumlah sama dan >= 1', () => {
  assert.deepStrictEqual(estSplitTotal(10, 3), [3, 3, 4]);
  assert.deepStrictEqual(estSplitTotal(2, 3).reduce((a, b) => a + b, 0), 2);
  const r = planEstimate({ task_refs: 'a1,b2,c3', minutes: '2', mode: 'total', tasks: T });
  assert.strictEqual(r.status, 'invalid');
});
t('batas menit dan format', () => {
  assert.strictEqual(estParseMinutes('0'), null); assert.strictEqual(estParseMinutes('481'), null);
  assert.strictEqual(estParseMinutes('480'), 480); assert.strictEqual(estParseMinutes('1,5'), 2);
  assert.strictEqual(estParseMinutes('abc'), null); assert.strictEqual(estParseMinutes(''), null);
  assert.strictEqual(planEstimate({ task_refs: 'a1', minutes: '600', tasks: T }).status, 'invalid');
});
t('tanpa tugas / id tidak dikenal / daftar gagal / terlalu banyak -> tidak menulis', () => {
  assert.strictEqual(planEstimate({ task_refs: '', minutes: '30', tasks: T }).status, 'invalid');
  assert.strictEqual(planEstimate({ task_refs: 'zz', minutes: '30', tasks: T }).status, 'not_found');
  assert.strictEqual(planEstimate({ task_refs: 'a1,zz', minutes: '30', mode: 'each', tasks: T }).mode_sql, 'none');
  assert.strictEqual(planEstimate({ task_refs: 'a1', minutes: '30', tasks: null }).status, 'source_error');
  const many = Array.from({ length: 11 }, (_, k) => 'x' + k).join(',');
  assert.strictEqual(planEstimate({ task_refs: many, minutes: '30', mode: 'each', tasks: T }).status, 'invalid');
});
t('id dobel dirapikan; pemisah campur', () => {
  assert.deepStrictEqual(estParseRefs(' a1 ,a1\nb2|c3; '), ['a1', 'b2', 'c3']);
  assert.strictEqual(planEstimate({ task_refs: 'a1,a1', minutes: '30', tasks: T }).rows.length, 1);
});
t('cancel: mode_sql cancel; teks hasil', () => {
  assert.strictEqual(planEstimate({ action: 'cancel' }).mode_sql, 'cancel');
  const x = estCancelText({ deleted: ['a1'], restored: [{ task_ref: 'b2', minutes: 45 }] }, { a1: 'Siapkan materi', b2: 'Review proposal' });
  assert.ok(x.indexOf('Siapkan materi: estimasi dihapus') >= 0 && x.indexOf('Review proposal: dikembalikan ke 45 menit') >= 0);
  assert.ok(estCancelText({ deleted: [], restored: [] }, {}).indexOf('Tidak ada') === 0);
});
t('tanpa kurung kurawal ganda di blok node', () => {
  const src = require('fs').readFileSync(__dirname + '/estimate_core.js', 'utf8');
  const blk = src.slice(src.indexOf('// >>> NODE-START'), src.indexOf('// <<< NODE-END'));
  assert.ok(blk.indexOf('{' + '{') < 0 && blk.indexOf('}' + '}') < 0);
});
console.log(n + '/' + n + ' lulus');
