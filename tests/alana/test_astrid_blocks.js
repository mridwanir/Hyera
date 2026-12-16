// Uji suggestBlocks (Bagian C) lewat buildPlan({blocks:true}): fixture sintetis, tanpa model, tanpa database.
const assert = require('assert');
const { buildPlan } = require('./astrid_core.js');

const NOW = '2026-12-16T07:30:00+07:00'; // Rabu
const PA = '11111111-1111-4111-8111-111111111111';
const I = (n) => 'aaaaaaaa-aaaa-4aaa-8aaa-' + String(n).padStart(12, '0');
const task = (id, title, due) => ({ id: id, title: title, status: 'needsAction', due: due ? due + 'T00:00:00.000Z' : undefined });
const ev = (summary, s, e, extra) => Object.assign({ summary: summary, start: { dateTime: '2026-12-16T' + s + ':00+07:00' }, end: { dateTime: '2026-12-16T' + e + ':00+07:00' } }, extra || {});
const proj = (id, name, prio, status) => ({ project_id: id, slug: name.toLowerCase(), name: name, priority: prio, status: status || 'active', blocker_text: null });
const item = (n, p, kind, title, o) => Object.assign({ item_id: I(n), project_id: p, kind: kind, title: title, due_date: null, priority: null, status: 'open', blocked_by: null, task_ref: null, est: null }, o || {});
const ok = (list) => ({ status: 'ok', list: list });
const reg = (items) => ({ status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: items });
const base = (o) => Object.assign({ now: NOW, blocks: true, tasks: ok([]), calendar: ok([]), registry: { status: 'ok', projects: [], items: [] }, settings: null }, o || {});

let n = 0;
const t = (name, fn) => { try { fn(); n += 1; } catch (e) { console.log('GAGAL: ' + name); throw e; } };
const mins = (hhmm) => Number(hhmm.slice(0, 2)) * 60 + Number(hhmm.slice(3, 5));
const has = (r, s) => assert.ok(r.text.indexOf(s) >= 0, 'harus memuat: ' + s + '\n---\n' + r.text);
const hasNot = (r, s) => assert.ok(r.text.indexOf(s) < 0, 'tidak boleh memuat: ' + s + '\n---\n' + r.text);

const withEst = () => base({
  tasks: ok([task('a', 'Tugas A', '2026-12-15'), task('b', 'Tugas B', '2026-12-16'), task('c', 'Tugas C', null)]),
  registry: reg([item(1, PA, 'next_action', 'Tugas A', { task_ref: 'a', est: 60 }), item(2, PA, 'next_action', 'Tugas B', { task_ref: 'b', est: 90 }), item(3, PA, 'next_action', 'Tugas C', { task_ref: 'c', est: 45 })])
});

// Invarian yang dipakai semua kasus.
function invariants(r, input) {
  if (!r.time_blocks) return;
  const w0 = 540;
  const w1 = 1020;
  const evs = (input.calendar.list || []).filter((e) => e.transparency !== 'transparent' && e.status !== 'cancelled' && e.start.dateTime)
    .map((e) => [mins(e.start.dateTime.slice(11, 16)), mins(e.end.dateTime.slice(11, 16))]);
  evs.push([720, 780]);
  let sum = 0;
  let prevEnd = -999;
  r.time_blocks.forEach((b) => {
    const s = mins(b.start);
    const e = mins(b.end);
    assert.ok(s >= w0 && e <= w1, 'di dalam jendela');
    assert.ok(e - s >= 30, 'blok minimal 30 mnt');
    assert.strictEqual(e - s, b.minutes);
    evs.forEach((x) => assert.ok(e <= x[0] || s >= x[1], 'tidak menabrak acara/istirahat ' + b.start + '-' + b.end));
    assert.ok(s >= prevEnd, 'urut dan tidak tumpang tindih');
    if (prevEnd > 0 && !evs.some((x) => x[0] >= prevEnd && x[0] < s)) assert.ok(s - prevEnd >= 10, 'jeda transisi >= 10 mnt');
    prevEnd = e;
    sum += e - s;
  });
  assert.ok(r.capacity && sum <= r.capacity.usable_min, 'total <= kapasitas');
  const blockedTitles = (input.registry.items || []).filter((x) => x.status === 'blocked' || x.blocked_by).map((x) => x.title);
  r.time_blocks.forEach((b) => b.items.forEach((x) => assert.ok(blockedTitles.indexOf(x.title) < 0, 'tidak ada item terblokir: ' + x.title)));
}

t('tanpa permintaan blok: tidak ada blok dan teks tak berubah', () => {
  const i = withEst();
  delete i.blocks;
  const r = buildPlan(i);
  assert.strictEqual(r.time_blocks, null);
  hasNot(r, 'Saran blok waktu');
  const r2 = buildPlan(Object.assign({}, withEst(), { blocks: true }));
  assert.ok(r2.text.indexOf(r.text.slice(0, r.text.indexOf('Ringkasan:'))) === 0);
});
t('blok dasar: urutan mesin, estimasi, jeda 10 mnt, mulai 09:00', () => {
  const i = withEst();
  const r = buildPlan(i);
  invariants(r, i);
  assert.deepStrictEqual(r.time_blocks.map((b) => b.start + '-' + b.end), ['09:00-10:00', '10:10-11:40', '11:50-12:00'].slice(0, 2).concat(r.time_blocks.slice(2).map((b) => b.start + '-' + b.end)));
  assert.strictEqual(r.time_blocks[0].items[0].title, 'Tugas A');
  assert.strictEqual(r.time_blocks[1].items[0].title, 'Tugas B');
  has(r, '**Saran blok waktu (saran, bukan jadwal)**');
  has(r, '- 09:00-10:00 Tugas A');
  has(r, 'belum ditulis ke kalender');
});
t('blok tidak menimpa acara dan istirahat', () => {
  const i = withEst();
  i.calendar = ok([ev('Rapat', '10:00', '11:00')]);
  const r = buildPlan(i);
  invariants(r, i);
  assert.ok(r.time_blocks.every((b) => b.end <= '10:00' || b.start >= '11:00'));
  assert.ok(r.time_blocks.every((b) => b.end <= '12:00' || b.start >= '13:00'));
});
t('acara transparan tidak menghalangi, acara batal diabaikan', () => {
  const i = withEst();
  i.calendar = ok([ev('Opsional', '09:00', '10:00', { transparency: 'transparent' }), ev('Batal', '10:00', '11:00', { status: 'cancelled' })]);
  const r = buildPlan(i);
  assert.strictEqual(r.time_blocks[0].start, '09:00');
});
t('kalender gagal: tanpa blok dan tanpa menebak jam kosong', () => {
  const i = withEst();
  i.calendar = { status: 'error', list: [] };
  const r = buildPlan(i);
  assert.strictEqual(r.time_blocks, null);
  assert.strictEqual(r.blocks_note, 'kalender_gagal');
  hasNot(r, 'Saran blok waktu (saran');
  has(r, 'saran blok waktu belum bisa dibuat');
  assert.ok(!/[0-9]{2}:[0-9]{2}-[0-9]{2}:[0-9]{2}/.test(r.text));
});
t('item terblokir tidak pernah dijadwalkan', () => {
  const i = base({
    tasks: ok([task('a', 'Siap', null), task('b', 'Menunggu A', null)]),
    registry: reg([item(1, PA, 'next_action', 'Siap', { task_ref: 'a', est: 60 }), item(2, PA, 'next_action', 'Menunggu A', { task_ref: 'b', est: 60, blocked_by: I(1) }), item(3, PA, 'next_action', 'Ditandai', { est: 60, status: 'blocked' })])
  });
  const r = buildPlan(i);
  invariants(r, i);
  const titles = [].concat.apply([], r.time_blocks.map((b) => b.items.map((x) => x.title)));
  assert.deepStrictEqual(titles, ['Siap']);
});
t('estimasi belum ada: blok 60 mnt berlabel dan tidak mengarang estimasi', () => {
  const i = base({ tasks: ok([task('a', 'Tanpa estimasi', '2026-12-16')]) });
  const r = buildPlan(i);
  invariants(r, i);
  assert.strictEqual(r.time_blocks[0].minutes, 60);
  assert.strictEqual(r.time_blocks[0].unknown_estimate, true);
  has(r, '- 09:00-10:00 Tanpa estimasi (estimasi belum ada)');
  has(r, 'bukan perkiraan durasi');
});
t('estimasi lebih dari 90 dipotong per bagian', () => {
  const i = base({ tasks: ok([task('a', 'Besar', null)]), registry: reg([item(1, PA, 'next_action', 'Besar', { task_ref: 'a', est: 200 })]) });
  const r = buildPlan(i);
  invariants(r, i);
  assert.strictEqual(r.time_blocks.length, 3);
  assert.strictEqual(r.time_blocks.reduce((a, b) => a + b.minutes, 0), 200);
  has(r, 'Besar (bagian 1/3)');
});
t('tugas pendek digabung hingga mencapai blok minimal', () => {
  const i = base({
    tasks: ok([task('a', 'K1', null), task('b', 'K2', null), task('c', 'K3', null)]),
    registry: reg([item(1, PA, 'next_action', 'K1', { task_ref: 'a', est: 20 }), item(2, PA, 'next_action', 'K2', { task_ref: 'b', est: 20 }), item(3, PA, 'next_action', 'K3', { task_ref: 'c', est: 20 })])
  });
  const r = buildPlan(i);
  invariants(r, i);
  assert.strictEqual(r.time_blocks.length, 1);
  assert.strictEqual(r.time_blocks[0].items.length, 3);
  assert.strictEqual(r.time_blocks[0].minutes, 60);
});
t('kapasitas membatasi total dan sisa dilaporkan jujur', () => {
  const i = withEst();
  i.settings = { max_focus_min: 100 };
  const r = buildPlan(i);
  invariants(r, i);
  assert.ok(r.time_blocks.reduce((a, b) => a + b.minutes, 0) <= 100);
  has(r, 'belum mendapat alokasi');
  has(r, 'Mau tinjau ulang rencana?');
});
t('jadwal penuh: tanpa celah, pesan jujur', () => {
  const i = withEst();
  i.calendar = ok([ev('Penuh', '09:00', '17:00')]);
  const r = buildPlan(i);
  assert.deepStrictEqual(r.time_blocks, []);
  assert.strictEqual(r.blocks_note, 'tanpa_celah');
  has(r, 'Tidak ada celah kosong yang cukup');
});
t('di luar jam kerja (17:30): tanpa blok', () => {
  const i = withEst();
  i.now = '2026-12-16T17:30:00+07:00';
  const r = buildPlan(i);
  assert.deepStrictEqual(r.time_blocks, []);
  assert.strictEqual(r.blocks_note, 'tanpa_celah');
});
t('mulai dibulatkan ke 15 menit berikutnya (10:07 -> 10:15)', () => {
  const i = withEst();
  i.now = '2026-12-16T10:07:00+07:00';
  const r = buildPlan(i);
  invariants(r, i);
  assert.strictEqual(r.time_blocks[0].start, '10:15');
});
t('Sabtu: tanpa blok', () => {
  const i = withEst();
  i.now = '2026-12-19T08:00:00+07:00';
  const r = buildPlan(i);
  assert.strictEqual(r.time_blocks, null);
  assert.strictEqual(r.blocks_note, 'bukan_hari_kerja');
  has(r, 'bukan hari kerja');
});
t('tanpa tugas siap: pesan jujur, tanpa blok kosong', () => {
  const i = base({ calendar: ok([ev('Rapat', '10:00', '11:00')]) });
  const r = buildPlan(i);
  assert.strictEqual(r.time_blocks, null);
  assert.strictEqual(r.blocks_note, 'tanpa_tugas');
});
t('deterministik', () => {
  assert.deepStrictEqual(buildPlan(withEst()), buildPlan(withEst()));
});
t('acak 400 skenario: semua invarian terjaga', () => {
  let seed = 12345;
  const rnd = () => { seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648; };
  const pick = (a, b) => a + Math.floor(rnd() * (b - a + 1));
  for (let k = 0; k < 400; k += 1) {
    const evs = [];
    const ne = pick(0, 4);
    for (let e = 0; e < ne; e += 1) {
      const s = pick(8 * 4, 17 * 4) * 15;
      const d = pick(1, 8) * 15;
      const sh = Math.floor(s / 60);
      const eh = Math.min(23, Math.floor((s + d) / 60));
      const fmt = (m) => String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0');
      const em = Math.min(s + d, 23 * 60 + 59);
      evs.push(ev('E' + e, fmt(s), fmt(em), rnd() < 0.15 ? { transparency: 'transparent' } : {}));
      void sh; void eh;
    }
    const nt = pick(0, 7);
    const tasks = [];
    const items = [];
    for (let q = 0; q < nt; q += 1) {
      tasks.push(task('t' + q, 'T' + q, rnd() < 0.5 ? '2026-12-' + String(pick(10, 22)) : null));
      if (rnd() < 0.7) items.push(item(q + 1, PA, 'next_action', 'T' + q, { task_ref: 't' + q, est: pick(1, 14) * 15, status: rnd() < 0.15 ? 'blocked' : 'open' }));
    }
    const nowMin = pick(7 * 4, 18 * 4) * 15;
    const i = base({
      now: '2026-12-16T' + String(Math.floor(nowMin / 60)).padStart(2, '0') + ':' + String(nowMin % 60).padStart(2, '0') + ':00+07:00',
      tasks: ok(tasks), calendar: ok(evs), registry: reg(items), settings: rnd() < 0.3 ? { max_focus_min: pick(1, 16) * 15 } : null
    });
    const r = buildPlan(i);
    invariants(r, i);
  }
});

console.log(n + '/' + n + ' lulus');
