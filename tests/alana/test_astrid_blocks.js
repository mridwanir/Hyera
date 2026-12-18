// Uji linimasa tunggal + tawaran jadwal Astrid (tahap E-a/E-b/E-c) lewat buildPlan: fixture sintetis, tanpa model, tanpa database.
// Menggantikan uji suggestBlocks lama (penggabungan task, pembulatan 15 mnt, opsi (a)/(b), kapasitas 75%): aturan itu dihapus oleh astrid.md 12.
const assert = require('assert');
const { buildPlan, dayTimeline, blockKey } = require('./astrid_core.js');

const D = String.fromCharCode(0x2013);
const NOW = '2026-12-16T07:30:00+07:00'; // Rabu
const PA = '11111111-1111-4111-8111-111111111111';
const I = (n) => 'aaaaaaaa-aaaa-4aaa-8aaa-' + String(n).padStart(12, '0');
const task = (id, title, due, status) => ({ id: id, title: title, status: status || 'needsAction', due: due ? due + 'T00:00:00.000Z' : undefined });
const evd = (date, summary, s, e, extra) => Object.assign({ id: 'ev-' + summary.replace(/ /g, '-') + '-' + s, summary: summary, start: { dateTime: date + 'T' + s + ':00+07:00' }, end: { dateTime: date + 'T' + e + ':00+07:00' } }, extra || {});
const ev = (summary, s, e, extra) => evd('2026-12-16', summary, s, e, extra);
const proj = (id, name, prio, status) => ({ project_id: id, slug: name.toLowerCase(), name: name, priority: prio, status: status || 'active', blocker_text: null });
const item = (n, p, kind, title, o) => Object.assign({ item_id: I(n), project_id: p, kind: kind, title: title, due_date: null, priority: null, status: 'open', blocked_by: null, task_ref: null, est: null }, o || {});
const ok = (list) => ({ status: 'ok', list: list });
const reg = (items) => ({ status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: items });
const base = (o) => Object.assign({ now: NOW, tasks: ok([]), calendar: ok([]), registry: { status: 'ok', projects: [], items: [] }, settings: null }, o || {});

let n = 0;
const t = (name, fn) => { try { fn(); n += 1; } catch (e) { console.log('GAGAL: ' + name); throw e; } };
const mins = (hhmm) => Number(hhmm.slice(0, 2)) * 60 + Number(hhmm.slice(3, 5));
const has = (r, s) => assert.ok(r.text.indexOf(s) >= 0, 'harus memuat: ' + s + '\n---\n' + r.text);
const hasNot = (r, s) => assert.ok(r.text.indexOf(s) < 0, 'tidak boleh memuat: ' + s + '\n---\n' + r.text);
const withEst = (list) => base({
  tasks: ok(list.map((x) => task(x[0], x[1], x[3] || null))),
  registry: reg(list.filter((x) => x[2]).map((x, k) => item(k + 1, PA, 'next_action', x[1], { task_ref: x[0], est: x[2] })))
});
const flat = (r) => (r.unscheduled || []).reduce((a, u) => a.concat(u.offers.map((o) => Object.assign({ title: u.title }, o))), []);

t('urutan mesin: satu task satu blok, jeda 10 menit, mulai 08.00', () => {
  const r = buildPlan(withEst([['a', 'Tugas A', 60], ['b', 'Tugas B', 30]]));
  const o = flat(r);
  assert.deepStrictEqual(o.map((x) => x.start + '-' + x.end), ['08.00-09.00', '09.10-09.40'].map((x) => x.replace('-', '-')).map((x) => x));
});
t('dua task pendek TIDAK digabung dalam satu blok', () => {
  const r = buildPlan(withEst([['a', 'Tugas A', 20], ['b', 'Tugas B', 20]]));
  const o = flat(r);
  assert.strictEqual(o.length, 2);
  assert.notStrictEqual(o[0].start, o[1].start);
  assert.strictEqual(o[0].minutes, 20);
});
t('blok tidak menimpa acara dan istirahat; jeda 10 menit dari acara', () => {
  const r = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { calendar: ok([ev('Rapat', '09:00', '10:00')]) }));
  const o = flat(r)[0];
  assert.strictEqual(o.start, '10.10');
  assert.strictEqual(o.end, '11.10');
  const lunch = buildPlan(Object.assign(withEst([['a', 'Tugas A', 90]]), { calendar: ok([ev('Rapat', '08:00', '11:00')]) }));
  assert.strictEqual(flat(lunch)[0].start, '13.00');
});
t('acara transparan tidak menghalangi, acara batal diabaikan', () => {
  const r = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { calendar: ok([ev('Info', '08:00', '12:00', { transparency: 'transparent' }), ev('Batal', '08:00', '12:00', { status: 'cancelled' })]) }));
  assert.strictEqual(flat(r)[0].start, '08.00');
});
t('kalender gagal: tanpa linimasa, tanpa tawaran, tanpa menebak jam kosong', () => {
  const r = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { calendar: { status: 'error', list: [] } }));
  assert.strictEqual(r.timeline, null);
  assert.strictEqual(r.unscheduled.length, 1);
  assert.strictEqual(r.unscheduled[0].offers.length, 0);
  hasNot(r, 'Belum dijadwalkan');
  hasNot(r, 'kosong');
});
t('item terblokir tidak pernah ditawarkan', () => {
  const r = buildPlan(base({ tasks: ok([task('a', 'Tugas A', null)]), registry: reg([item(1, PA, 'next_action', 'Tugas A', { task_ref: 'a', est: 60, status: 'blocked' })]) }));
  assert.strictEqual(r.unscheduled.length, 0);
  hasNot(r, 'Belum dijadwalkan');
});
t('estimasi belum ada: 60 menit dan diberi label', () => {
  const r = buildPlan(base({ tasks: ok([task('a', 'Tugas A', null)]) }));
  const o = flat(r)[0];
  assert.strictEqual(o.minutes, 60);
  has(r, '(estimasi belum ada, dipakai 60 menit)');
});
t('estimasi 120 tetap satu blok; > 120 dipecah jadi sesi <= 90 dengan jeda', () => {
  const a = flat(buildPlan(withEst([['a', 'Tugas A', 120]])));
  assert.strictEqual(a.length, 1);
  assert.strictEqual(a[0].minutes, 120);
  const b = flat(buildPlan(withEst([['a', 'Tugas A', 125]])));
  assert.deepStrictEqual(b.map((x) => x.minutes), [63, 62]);
  assert.strictEqual(b[0].start, '08.00');
  assert.strictEqual(b[1].start, '09.15');
  const c = flat(buildPlan(withEst([['a', 'Tugas A', 300]])));
  assert.strictEqual(c.length, 4);
  c.forEach((x) => assert.ok(x.minutes <= 90));
  assert.strictEqual(c.reduce((s, x) => s + x.minutes, 0), 300);
});
t('mulai dibulatkan ke 15 menit berikutnya (10:07 -> 10:15)', () => {
  const r = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { now: '2026-12-16T10:07:00+07:00' }));
  assert.strictEqual(flat(r)[0].start, '10.15');
});
t('di luar jam kerja (17:30): tidak ada jam kosong; tugas tidak mendesak besok', () => {
  const r = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { now: '2026-12-16T17:30:00+07:00' }));
  assert.strictEqual(r.capacity.free_min, 0);
  assert.strictEqual(flat(r)[0].label, 'Kamis 17 Des');
});
t('tugas mendesak (tenggat hari ini) ditawarkan malam hanya bila jam kantor tidak cukup', () => {
  const full = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60, '2026-12-16']]), { calendar: ok([ev('Pelatihan', '08:00', '16:00')]) }));
  assert.strictEqual(full.evening_blocks.length, 1);
  assert.strictEqual(full.evening_blocks[0].start, '19:00');
  const roomy = buildPlan(withEst([['a', 'Tugas A', 60, '2026-12-16']]));
  assert.strictEqual(roomy.evening_blocks.length, 0);
  const fri = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60, '2026-12-19']]), { now: '2026-12-19T07:30:00+07:00' }));
  assert.strictEqual(fri.evening_blocks.length, 0, 'Sabtu tidak ditawari malam');
});
t('tanpa tugas siap: tidak ada bagian Belum dijadwalkan', () => {
  const r = buildPlan(base({ calendar: ok([ev('Rapat', '10:00', '11:00')]) }));
  hasNot(r, 'Belum dijadwalkan');
  assert.strictEqual(r.unscheduled.length, 0);
});
t('deterministik', () => {
  const i = withEst([['a', 'Tugas A', 60], ['b', 'Tugas B', 200]]);
  assert.deepStrictEqual(buildPlan(i), buildPlan(i));
});

// ---- E-b / F-ALANA-84: satu sumber hitung untuk hari ini, rentang, hari berikutnya, Sabtu ----
t('F-ALANA-84: Sabtu sama di mode hari dan mode rentang (satu sumber hitung)', () => {
  const sat = evd('2026-12-19', 'Acara Sabtu', '10:00', '11:00');
  const day = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { now: '2026-12-18T07:30:00+07:00', calendar: ok([sat, evd('2026-12-18', 'Pelatihan', '08:00', '16:00')]) }));
  const rng = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { now: '2026-12-18T07:30:00+07:00', calendar: ok([sat]), tanggal: '2026-12-19' }));
  assert.ok(day.saturday_option, 'opsi Sabtu ada');
  assert.deepStrictEqual(day.saturday_option.free.map((f) => f.start + '-' + f.end), rng.range.days[0].free.map((f) => f.start + '-' + f.end));
  assert.strictEqual(day.saturday_option.free_min, rng.range.days[0].free_min);
  assert.strictEqual(rng.range.days[0].free_min, 360);
  has(rng, 'Sabtu, di luar hari kerja (opsi tambahan)');
  hasNot(rng, 'tidak ada kapasitas');
});
t('F-ALANA-84: Sabtu libur nasional tetap nol; Minggu hanya muncul bila diminta', () => {
  const sat = buildPlan(base({ now: '2026-12-18T07:30:00+07:00', dari: '2026-12-25', sampai: '2026-12-27' }));
  assert.strictEqual(sat.range.days[0].free_min, 0);
  assert.strictEqual(sat.range.days[1].optional, true);
  assert.strictEqual(sat.range.days[1].free_min, 420);
  assert.strictEqual(sat.range.days[2].free_min, 420);
  has(sat, 'Minggu, di luar hari kerja (hanya karena diminta)');
  const hari = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { now: '2026-12-18T07:30:00+07:00', calendar: ok([evd('2026-12-18', 'Pelatihan', '08:00', '16:00')]) }));
  assert.ok(hari.saturday_option);
  assert.strictEqual(hari.next_days.offers.every((o) => o.date !== '2026-12-19' && o.date !== '2026-12-20'), true);
});

// ---- E-c / F-ALANA-85: blok lama dikenali dari log aksi; blok task selesai tidak sibuk ----
const FRI = '2026-12-18T12:40:00+07:00';
const old1 = () => evd('2026-12-18', 'Uji APK HYERA v0.3.2: voice note', '20:10', '21:00', { id: 'logblok20260001' });
t('F-ALANA-85: blok lama tanpa penanda dikenali dari log aksi (hyera_refs) dan bisa dihapus', () => {
  const without = buildPlan(base({ now: FRI, calendar: ok([old1()]), tasks: ok([task('x', 'Uji APK HYERA v0.3.2: voice note', null)]) }));
  assert.strictEqual(without.events_detail[0].hyera_block, false);
  assert.strictEqual(without.events_detail[0].can_delete, false);
  const withLog = buildPlan(base({ now: FRI, calendar: ok([old1()]), tasks: ok([task('x', 'Uji APK HYERA v0.3.2: voice note', null)]), hyera_refs: ['logblok20260001'] }));
  assert.strictEqual(withLog.events_detail[0].hyera_block, true);
  assert.strictEqual(withLog.events_detail[0].can_delete, true);
  has(withLog, '(blok tugas)');
});
t('F-ALANA-85: blok yang tugasnya selesai tidak dihitung sibuk dan ditawarkan hapus', () => {
  const i = base({ now: FRI, calendar: ok([evd('2026-12-18', 'Pelatihan', '08:00', '16:00'), old1()]), tasks: ok([task('x', 'Uji APK HYERA v0.3.2: voice note', null, 'completed'), task('y', 'Tugas Y', '2026-12-18')]), hyera_refs: ['logblok20260001'] });
  const r = buildPlan(i);
  assert.strictEqual(r.stale_blocks.length, 1);
  assert.strictEqual(r.stale_blocks[0].id, 'logblok20260001');
  assert.strictEqual(r.allocated_blocks.length, 0);
  has(r, '(blok tugas, tugasnya sudah selesai)');
  has(r, 'Mau dihapus dari kalender?');
  // jendela malam kosong lagi: tugas mendesak Y ditawarkan malam
  assert.strictEqual(r.evening_blocks.length, 1);
  assert.strictEqual(r.evening_blocks[0].start, '19:00');
  assert.strictEqual(r.events_detail.find((x) => x.id === 'logblok20260001').stale, true);
});
t('F-ALANA-85: blok tetap aktif bila task dengan judul sama masih terbuka', () => {
  const r = buildPlan(base({ now: FRI, calendar: ok([old1()]), tasks: ok([task('x', 'Uji APK HYERA v0.3.2: voice note', null, 'completed'), task('x2', 'Uji APK HYERA v0.3.2: voice note', null)]), hyera_refs: ['logblok20260001'] }));
  assert.strictEqual(r.stale_blocks.length, 0);
  assert.strictEqual(r.allocated_blocks.length, 1);
  assert.strictEqual(r.unscheduled.length, 0, 'task yang sudah punya blok aktif tidak ditawarkan lagi');
});
t('F-ALANA-85: event ber-peserta tidak pernah dianggap blok HYERA walau id ada di log', () => {
  const shared = evd('2026-12-18', 'Rapat bersama', '14:00', '15:00', { id: 'logblok20260002', attendees: [{ self: true }, { email: 'lain' }] });
  const r = buildPlan(base({ now: FRI, calendar: ok([shared]), hyera_refs: ['logblok20260002'] }));
  assert.strictEqual(r.events_detail[0].hyera_block, false);
  assert.strictEqual(r.events_detail[0].can_modify, false);
});
t('blok yang sudah lewat tidak menutupi tugas yang masih terbuka', () => {
  const past = evd('2026-12-18', 'Tugas Z', '09:00', '10:00', { id: 'logblok20260003' });
  const r = buildPlan(base({ now: FRI, calendar: ok([past]), tasks: ok([task('z', 'Tugas Z', null)]), hyera_refs: ['logblok20260003'] }));
  assert.strictEqual(r.unscheduled.length, 1);
});
t('blockKey: awalan Blok: dan akhiran (bagian k/n) dibuang', () => {
  assert.strictEqual(blockKey('Blok: Tugas A'), 'tugas a');
  assert.strictEqual(blockKey('  Tugas   A (bagian 2/3)'), 'tugas a');
  assert.strictEqual(blockKey('[HYERA-BLOK] Tugas A'), 'tugas a');
});

// ---- peringatan padat bukan larangan ----
t('batas 4 jam = peringatan padat, bukan pemotong tawaran', () => {
  const r = buildPlan(Object.assign(withEst([['a', 'Tugas A', 60]]), { calendar: ok([ev('Rapat 1', '08:00', '12:00'), ev('Rapat 2', '13:00', '15:00')]) }));
  assert.strictEqual(r.capacity.padat, true);
  has(r, 'Hari ini sudah padat (6 j terjadwal).');
  assert.strictEqual(r.capacity.free_min, 60);
  assert.strictEqual(flat(r)[0].label, 'Kamis 17 Des', 'sisa 60 menit dikurangi jeda 10 menit tidak muat 60 menit');
  const roomy = buildPlan(Object.assign(withEst([['a', 'Tugas A', 30]]), { calendar: ok([ev('Rapat 1', '08:00', '12:00'), ev('Rapat 2', '13:00', '15:00')]) }));
  assert.strictEqual(flat(roomy)[0].start, '15.10');
  assert.strictEqual(flat(roomy)[0].label, 'hari ini');
});

// ---- acak: invarian ----
t('acak 400 skenario: tawaran tidak menabrak acara, istirahat, satu sama lain, dan tetap di jendela', () => {
  let seed = 12345;
  const rnd = () => { seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648; };
  const pick = (a, b) => a + Math.floor(rnd() * (b - a + 1));
  const fmt = (m) => String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0');
  for (let k = 0; k < 400; k += 1) {
    const evs = [];
    const ne = pick(0, 4);
    for (let e = 0; e < ne; e += 1) {
      const s = pick(7 * 4, 17 * 4) * 15;
      const d = pick(1, 8) * 15;
      evs.push(ev('E' + e, fmt(s), fmt(Math.min(s + d, 23 * 60 + 59)), rnd() < 0.15 ? { transparency: 'transparent' } : {}));
    }
    const nt = pick(0, 7);
    const tasks = [];
    const items = [];
    for (let q = 0; q < nt; q += 1) {
      tasks.push(task('t' + q, 'T' + q, rnd() < 0.5 ? '2026-12-' + String(pick(10, 22)) : null));
      if (rnd() < 0.7) items.push(item(q + 1, PA, 'next_action', 'T' + q, { task_ref: 't' + q, est: pick(1, 14) * 15, status: rnd() < 0.15 ? 'blocked' : 'open' }));
    }
    const nowMin = pick(7 * 4, 18 * 4) * 15;
    const input = base({ now: '2026-12-16T' + fmt(nowMin) + ':00+07:00', tasks: ok(tasks), calendar: ok(evs), registry: reg(items) });
    const r = buildPlan(input);
    const busy = evs.filter((e) => e.transparency !== 'transparent').map((e) => [mins(e.start.dateTime.slice(11, 16)), mins(e.end.dateTime.slice(11, 16))]);
    const today = (r.unscheduled || []).reduce((a, u) => a.concat(u.offers.filter((o) => o.date === '2026-12-16').map((o) => [mins(o.start.replace('.', ':')), mins(o.end.replace('.', ':')), o])), []);
    today.forEach((x) => {
      const office = x[0] >= 480 && x[1] <= 960;
      const night = x[2].evening && x[0] >= 1140 && x[1] <= 1260;
      assert.ok(office || night, 'di dalam jendela ' + x[0] + '-' + x[1]);
      assert.ok(x[0] >= Math.min(nowMin, 960) || night, 'tidak di masa lalu');
      busy.forEach((b) => assert.ok(x[1] <= b[0] || x[0] >= b[1], 'tidak menabrak acara'));
      if (office) assert.ok(x[1] <= 720 || x[0] >= 780, 'tidak menabrak istirahat');
    });
    for (let a = 0; a < today.length; a += 1) for (let b = a + 1; b < today.length; b += 1) assert.ok(today[a][1] <= today[b][0] || today[b][1] <= today[a][0], 'antar tawaran tidak tumpang tindih');
    (r.unscheduled || []).forEach((u) => u.offers.forEach((o) => assert.ok(o.minutes >= 15 && (o.minutes <= 90 || !o.session))));
    const tl = r.timeline;
    if (tl) assert.strictEqual(tl.free.reduce((s, f) => s + f.minutes, 0) <= tl.free_min + 0, true);
  }
});

console.log(n + '/' + n + ' lulus');
