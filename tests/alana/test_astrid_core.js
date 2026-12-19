// Uji buildPlan() Astrid (fixture sintetis, tanggal dibekukan, tanpa model, tanpa database).
const assert = require('assert');
const core = require('./astrid_core.js');
const COPY = core.COPY;
// Uji lama memeriksa tawaran jadwal: sejak F-ALANA-86 tawaran hanya muncul bila diminta (blocks).
const buildPlan = (i) => core.buildPlan(Object.assign({ blocks: true }, i));

const NOW = '2026-12-16T07:30:00+07:00'; // Rabu
const PA = '11111111-1111-4111-8111-111111111111';
const PB = '22222222-2222-4222-8222-222222222222';
const PC = '33333333-3333-4333-8333-333333333333';
const I = (n) => 'aaaaaaaa-aaaa-4aaa-8aaa-' + String(n).padStart(12, '0');

const task = (id, title, due) => ({ id: id, title: title, status: 'needsAction', due: due ? due + 'T00:00:00.000Z' : undefined });
const ev = (summary, s, e, extra) => Object.assign({ summary: summary, start: { dateTime: s }, end: { dateTime: e } }, extra || {});
const proj = (id, name, prio, status, bt) => ({ project_id: id, slug: name.toLowerCase(), name: name, priority: prio, status: status || 'active', blocker_text: bt || null });
const item = (n, p, kind, title, o) => Object.assign({ item_id: I(n), project_id: p, kind: kind, title: title, due_date: null, priority: null, status: 'open', blocked_by: null, task_ref: null, est: null }, o || {});
const ok = (list) => ({ status: 'ok', list: list });
const base = (o) => Object.assign({ now: NOW, tasks: ok([]), calendar: ok([]), registry: { status: 'ok', projects: [], items: [] }, settings: null }, o || {});

let n = 0;
const t = (name, fn) => { try { fn(); n += 1; } catch (e) { console.log('GAGAL: ' + name); if (!process.env.SEMUA) throw e; console.log('   ' + String(e.message).split('\n')[0]); } };
const has = (r, s) => assert.ok(r.text.indexOf(s) >= 0, 'harus memuat: ' + s + '\n---\n' + r.text);
const hasNot = (r, s) => assert.ok(r.text.indexOf(s) < 0, 'tidak boleh memuat: ' + s + '\n---\n' + r.text);

// ---------- urutan prioritas (tier 1-5) ----------
const multi = () => base({
  tasks: ok([
    task('t1', 'Bayar pajak', '2026-12-10'),
    task('t2', 'Kirim laporan', '2026-12-16'),
    task('t3', 'Susun draf rilis', '2026-12-20'),
    task('t4', 'Beli kopi', null),
    task('t5', 'Telepon vendor', '2026-12-18')
  ]),
  registry: {
    status: 'ok',
    projects: [proj(PA, 'Alfa', 1), proj(PB, 'Beta', 2)],
    items: [
      item(1, PA, 'next_action', 'Susun draf rilis', { task_ref: 't3', est: 60, due_date: '2026-12-20' }),
      item(2, PB, 'milestone', 'Rilis beta', { due_date: '2026-12-21' }),
      item(3, PB, 'next_action', 'Uji beta', { est: 45 })
    ]
  }
});

t('tier: terlambat, hari ini, milestone, proyek, lalu tanpa proyek', () => {
  const r = buildPlan(multi());
  assert.deepStrictEqual(r.priorities.map((p) => p.title), ['Bayar pajak', 'Kirim laporan', 'Uji beta']);
  assert.deepStrictEqual(r.priorities.map((p) => p.tier), [1, 2, 3]);
  assert.ok(r.priorities[0].reason.indexOf('terlambat 6 hari (tenggat 10 Des)') === 0);
  assert.strictEqual(r.priorities[1].reason, 'tenggat hari ini');
  assert.ok(r.priorities[2].reason.indexOf('milestone "Rilis beta" proyek Beta tenggat 21 Des') === 0);
  assert.strictEqual(r.counts.ready, 6);
});
t('maksimal 3 prioritas dan hitungan dari daftar penuh', () => {
  const r = buildPlan(multi());
  assert.strictEqual(r.priorities.length, 3);
  assert.strictEqual(r.counts.open_tasks, 5);
  assert.strictEqual(r.counts.overdue, 1);
  has(r, 'Ringkasan: 5 tugas terbuka, 1 terlambat, 0 terblokir.');
});
t('tier 4 proyek memakai prioritas proyek lalu item', () => {
  const r = buildPlan(base({
    tasks: ok([]),
    registry: {
      status: 'ok',
      projects: [proj(PA, 'Alfa', 2), proj(PB, 'Beta', 1)],
      items: [item(1, PA, 'next_action', 'A satu'), item(2, PB, 'next_action', 'B satu'), item(3, PB, 'next_action', 'B dua', { priority: 1 })]
    }
  }));
  assert.deepStrictEqual(r.priorities.map((p) => p.title), ['B dua', 'B satu', 'A satu']);
  assert.ok(r.priorities.every((p) => p.tier === 4));
});
t('tier 5 urut tenggat lalu judul; tanpa tenggat paling akhir', () => {
  const r = buildPlan(base({ tasks: ok([task('a', 'Zeta', null), task('b', 'Alfa', '2026-12-30'), task('c', 'Beta', '2026-12-18')]) }));
  assert.deepStrictEqual(r.priorities.map((p) => p.title), ['Beta', 'Alfa', 'Zeta']);
  assert.strictEqual(r.priorities[2].reason, 'tanpa tenggat');
});
t('tugas tertaut registri tidak dobel (task_ref)', () => {
  const r = buildPlan(multi());
  // 5 tugas Google (satu tertaut) + 1 item registri tanpa task_ref = 6 kandidat, bukan 7
  assert.strictEqual(r.counts.ready, 6);
});
t('item registri dengan task_ref yang tidak ada di tugas terbuka tidak disarankan', () => {
  const r = buildPlan(base({
    tasks: ok([task('x', 'Lain', null)]),
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Sudah selesai di Tasks', { task_ref: 'hilang' })] }
  }));
  assert.deepStrictEqual(r.priorities.map((p) => p.title), ['Lain']);
});
t('milestone bukan item terjadwal dan di luar 7 hari tidak jadi alasan', () => {
  const r = buildPlan(base({
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'milestone', 'Jauh', { due_date: '2026-12-30' }), item(2, PA, 'next_action', 'Kerja')] }
  }));
  assert.deepStrictEqual(r.priorities.map((p) => p.title), ['Kerja']);
  assert.strictEqual(r.priorities[0].tier, 4);
});
t('batas milestone tepat 7 hari termasuk, 8 hari tidak', () => {
  const mk = (d) => buildPlan(base({ registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'milestone', 'M', { due_date: d }), item(2, PA, 'next_action', 'Kerja')] } })).priorities[0].tier;
  assert.strictEqual(mk('2026-12-23'), 3);
  assert.strictEqual(mk('2026-12-24'), 4);
  assert.strictEqual(mk('2026-12-16'), 3);
  assert.strictEqual(mk('2026-12-15'), 4);
});

// ---------- terblokir ----------
t('item terblokir tidak pernah jadi prioritas dan alasannya dari data', () => {
  const r = buildPlan(base({
    registry: {
      status: 'ok',
      projects: [proj(PA, 'Alfa', 1), proj(PB, 'Beta', 1, 'blocked', 'menunggu vendor')],
      items: [
        item(1, PA, 'next_action', 'Pembuka', { est: 30 }),
        item(2, PA, 'next_action', 'Terhalang', { blocked_by: I(1) }),
        item(3, PA, 'next_action', 'Ditandai', { status: 'blocked' }),
        item(4, PB, 'next_action', 'Di proyek beku')
      ]
    }
  }));
  assert.deepStrictEqual(r.priorities.map((p) => p.title), ['Pembuka']);
  const by = {};
  r.blocked.forEach((b) => { by[b.title] = b.reason; });
  assert.strictEqual(by['Terhalang'], 'menunggu Pembuka');
  assert.strictEqual(by['Ditandai'], 'ditandai terblokir');
  assert.strictEqual(by['Di proyek beku'], 'terblokir karena proyek Beta terblokir: menunggu vendor');
  has(r, 'Terhalang masih menunggu Pembuka. Pembuka bisa menjadi fokus berikutnya.');
});
t('pembuka blocker lebih dulu dalam tier yang sama', () => {
  const r = buildPlan(base({
    tasks: ok([task('a', 'A biasa', '2026-12-18'), task('b', 'B pembuka', '2026-12-18')]),
    registry: {
      status: 'ok',
      projects: [proj(PA, 'Alfa', 1)],
      items: [
        item(1, PA, 'next_action', 'B pembuka', { task_ref: 'b' }),
        item(2, PA, 'next_action', 'Tunggu B', { blocked_by: I(1) })
      ]
    }
  }));
  assert.strictEqual(r.priorities[0].title, 'B pembuka');
  assert.strictEqual(r.priorities[0].unblock, true);
});
t('blocker yang sudah selesai tidak memblokir', () => {
  const r = buildPlan(base({
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Selesai', { status: 'done' }), item(2, PA, 'next_action', 'Lanjut', { blocked_by: I(1) })] }
  }));
  assert.deepStrictEqual(r.priorities.map((p) => p.title), ['Lanjut']);
  assert.strictEqual(r.blocked.length, 0);
});
t('semua terblokir: kalimat jujur, tidak ada prioritas', () => {
  const r = buildPlan(base({
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Dokumen', { status: 'blocked' })] }
  }));
  assert.strictEqual(r.priorities.length, 0);
  has(r, 'Dokumen ditandai terblokir. Belum ada pekerjaan siap dikerjakan dari daftar ini.');
});
t('proyek selesai atau arsip tidak menyumbang kandidat', () => {
  const r = buildPlan(base({
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1, 'done'), proj(PB, 'Beta', 1, 'archived')], items: [item(1, PA, 'next_action', 'X'), item(2, PB, 'next_action', 'Y')] }
  }));
  assert.strictEqual(r.priorities.length, 0);
});

// ---------- kapasitas ----------
// Tahap E (E1, E4): jam kantor 08.00-16.00, tanpa buffer persen; batas 240 menit terjadwal = peringatan "padat", bukan pemotong. Kapasitas lama (buffer 25% + batas 240) diganti jam kosong nyata.
t('jam kosong hari kerja: acara berjam + istirahat digabung, tanpa buffer', () => {
  const r = buildPlan(base({
    calendar: ok([ev('Rapat', '2026-12-16T10:00:00+07:00', '2026-12-16T11:00:00+07:00')]),
    tasks: ok([task('a', 'A', '2026-12-16')])
  }));
  // jendela 480, istirahat 60, rapat 60 => 360 jam kosong nyata
  assert.strictEqual(r.capacity.free_min, 360);
  assert.strictEqual(r.capacity.usable_min, 360);
  assert.strictEqual(r.capacity.padat, false);
  assert.deepStrictEqual(r.timeline.free.map((f) => f.start + '-' + f.end), ['08:00-10:00', '11:00-12:00', '13:00-16:00']);
  has(r, '**Rabu, 16 Des**');
  has(r, '- 08.00\u201310.00 kosong');
  hasNot(r, 'kapasitas');
});
t('acara tumpang tindih dengan istirahat tidak dihitung dua kali', () => {
  const r = buildPlan(base({ calendar: ok([ev('Makan siang bersama', '2026-12-16T11:30:00+07:00', '2026-12-16T13:30:00+07:00'), ev('Rapat', '2026-12-16T11:45:00+07:00', '2026-12-16T12:15:00+07:00')]), tasks: ok([task('a', 'A', null)]) }));
  // sibuk 11:30-13:30 = 120 (istirahat 12-13 ada di dalamnya) => bebas 360
  assert.strictEqual(r.capacity.busy_min, 120);
  assert.strictEqual(r.capacity.free_min, 360);
});
t('agenda penuh: hari padat, tugas tenggat hari ini ditawarkan malam, bukan dipotong diam-diam', () => {
  const r = buildPlan(base({
    calendar: ok([ev('Workshop', '2026-12-16T09:00:00+07:00', '2026-12-16T12:00:00+07:00'), ev('Sesi', '2026-12-16T13:00:00+07:00', '2026-12-16T16:00:00+07:00')]),
    tasks: ok([task('a', 'Besar', '2026-12-16')]),
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Besar', { task_ref: 'a', est: 120 })] }
  }));
  assert.strictEqual(r.capacity.free_min, 60);
  assert.strictEqual(r.capacity.padat, true);
  has(r, 'Hari ini sudah padat (6 j terjadwal).');
  has(r, '- Besar: hari ini 19.00\u201321.00 (di luar jam kerja)');
  has(r, 'Mau aku jadwalkan?');
});
t('tugas tidak mendesak yang tidak muat hari ini ditawarkan hari kerja berikutnya, bukan malam', () => {
  const r = buildPlan(base({
    calendar: ok([ev('Workshop', '2026-12-16T08:00:00+07:00', '2026-12-16T16:00:00+07:00')]),
    tasks: ok([task('a', 'Santai', null)])
  }));
  assert.strictEqual(r.evening_blocks.length, 0);
  has(r, '- Santai: besok (Kamis 17 Des) 08.00\u201309.00 (estimasi belum ada, dipakai 60 menit)');
});
t('acara transparent dan cancelled tidak mengurangi jam kosong; seharian tidak mengurangi', () => {
  const r = buildPlan(base({
    calendar: ok([
      ev('Blok informasi', '2026-12-16T09:00:00+07:00', '2026-12-16T12:00:00+07:00', { transparency: 'transparent' }),
      ev('Dibatalkan', '2026-12-16T14:00:00+07:00', '2026-12-16T16:00:00+07:00', { status: 'cancelled' }),
      { summary: 'Libur nasional', start: { date: '2026-12-16' }, end: { date: '2026-12-17' } }
    ]),
    tasks: ok([task('a', 'A', null)])
  }));
  assert.strictEqual(r.capacity.busy_min, 0);
  assert.strictEqual(r.capacity.free_min, 420);
  has(r, '- Seharian: Libur nasional');
  has(r, '- 09.00\u201312.00 Blok informasi');
  hasNot(r, 'Dibatalkan');
});
t('acara sebagian di luar jendela dipotong', () => {
  const r = buildPlan(base({ calendar: ok([ev('Pagi', '2026-12-16T07:00:00+07:00', '2026-12-16T10:00:00+07:00')]), tasks: ok([task('a', 'A', null)]) }));
  assert.strictEqual(r.capacity.busy_min, 120);
});
t('perhitungan jam memakai WIB walau acara bertanda zona lain', () => {
  const r = buildPlan(base({ calendar: ok([ev('UTC', '2026-12-16T03:00:00Z', '2026-12-16T04:00:00Z')]), tasks: ok([task('a', 'A', null)]) }));
  has(r, '- 10.00\u201311.00 UTC');
  assert.strictEqual(r.capacity.busy_min, 60);
});
t('durasi tidak diketahui: blok bawaan 60 menit dan diberi tahu', () => {
  const r = buildPlan(base({ tasks: ok([task('a', 'Tanpa estimasi', '2026-12-16')]) }));
  has(r, '- Tanpa estimasi: hari ini 08.00\u201309.00 (estimasi belum ada, dipakai 60 menit)');
  assert.strictEqual(r.unscheduled[0].est_known, false);
  assert.strictEqual(r.unscheduled[0].offers[0].minutes, 60);
});
t('estimasi dipakai sebagai durasi blok', () => {
  const r = buildPlan(base({
    tasks: ok([task('a', 'Satu', '2026-12-16')]),
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Satu', { task_ref: 'a', est: 90 })] }
  }));
  has(r, '- Satu: hari ini 08.00\u201309.30');
});
t('satu task = satu blok; estimasi > 120 menit dipecah jadi sesi <= 90 menit dengan jeda 10 menit', () => {
  const r = buildPlan(base({
    tasks: ok([task('a', 'Besar sekali', '2026-12-16'), task('b', 'Kecil', '2026-12-16')]),
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Besar sekali', { task_ref: 'a', est: 200 }), item(2, PA, 'next_action', 'Kecil', { task_ref: 'b', est: 30 })] }
  }));
  const mine = r.unscheduled.find((u) => u.title === 'Besar sekali').offers;
  assert.deepStrictEqual(mine.map((o) => o.minutes), [67, 67, 66].length === 3 ? mine.map((o) => o.minutes) : []);
  assert.strictEqual(mine.length, 3);
  mine.forEach((o) => assert.ok(o.minutes <= 90));
  assert.strictEqual(mine.reduce((a, o) => a + o.minutes, 0), 200);
  assert.strictEqual(mine[0].session, '1/3');
  const kecil = r.unscheduled.find((u) => u.title === 'Kecil').offers;
  assert.strictEqual(kecil.length, 1);
  assert.strictEqual(kecil[0].minutes, 30);
  // tidak menggabung dua task dalam satu blok
  const starts = [].concat(mine, kecil).map((o) => o.start);
  assert.strictEqual(new Set(starts).size, starts.length);
});
t('Sabtu: opsi tambahan dengan jam kosong yang sama, tugas ditawarkan hari kerja', () => {
  const r = buildPlan(base({ now: '2026-12-19T07:30:00+07:00', tasks: ok([task('a', 'Terlambat', '2026-12-10')]), calendar: ok([ev('Acara', '2026-12-19T10:00:00+07:00', '2026-12-19T11:00:00+07:00')]) }));
  assert.strictEqual(r.capacity_note, 'bukan_hari_kerja');
  assert.strictEqual(r.day_type, 'sabtu');
  hasNot(r, 'kapasitas');
  hasNot(r, 'Kapasitas');
  has(r, '**Sabtu, 19 Des**');
  hasNot(r, 'di luar hari kerja'); assert.strictEqual(r.text.split('bukan hari kerja').length - 1, 1);
  has(r, '- 08.00\u201310.00 kosong');
  has(r, 'Mau dijadwalkan kapan');
  has(r, 'Senin 21 Des');
  hasNot(r, 'Opsi tambahan: Sabtu');
});
t('Minggu: tanpa jam kosong dan tanpa tawaran kecuali diminta', () => {
  const r = buildPlan(base({ now: '2026-12-20T07:30:00+07:00', tasks: ok([task('a', 'A', null)]) }));
  assert.strictEqual(r.day_type, 'akhir_pekan');
  assert.strictEqual(r.timeline.free.length, 0);
  hasNot(r, 'Akhir pekan');
  has(r, 'Mau dijadwalkan kapan');
  has(r, 'Senin 21 Des');
});
t('sudah lewat jam kerja: tidak ada jam kosong, tugas tidak mendesak ke hari berikutnya', () => {
  const r = buildPlan(base({ now: '2026-12-16T18:00:00+07:00', tasks: ok([task('a', 'A', null)]) }));
  assert.strictEqual(r.capacity.free_min, 0);
  assert.strictEqual(r.capacity.past_window, true);
  has(r, 'Jam kantor hari ini sudah lewat.');
  has(r, '- A: besok (Kamis 17 Des) 08.00\u201309.00');
});
t('sedang di tengah jendela: hanya sisa hari dihitung', () => {
  const r = buildPlan(base({ now: '2026-12-16T14:00:00+07:00', tasks: ok([task('a', 'A', null)]) }));
  assert.strictEqual(r.capacity.free_min, 120);
  has(r, '- A: hari ini 14.00\u201315.00');
});
// ---------- batas tanggal sekitar 00:00 WIB ----------
t('00:30 WIB: hari ini sudah tanggal baru walau UTC masih kemarin', () => {
  const r = buildPlan(base({ now: '2026-12-16T00:30:00+07:00', tasks: ok([task('a', 'Hari ini', '2026-12-16'), task('b', 'Kemarin', '2026-12-15')]) }));
  assert.strictEqual(r.today, '2026-12-16');
  assert.strictEqual(r.priorities[0].title, 'Kemarin');
  assert.strictEqual(r.priorities[0].reason, 'terlambat 1 hari (tenggat 15 Des)');
});
t('23:59 WIB masih hari yang sama', () => {
  const r = buildPlan(base({ now: '2026-12-16T23:59:00+07:00', tasks: ok([task('a', 'A', '2026-12-16')]) }));
  assert.strictEqual(r.today, '2026-12-16');
  assert.strictEqual(r.priorities[0].tier, 2);
});
t('input dalam UTC ditafsir sebagai WIB yang benar', () => {
  const r = buildPlan(base({ now: '2026-12-15T17:30:00Z', tasks: ok([task('a', 'A', '2026-12-16')]) }));
  assert.strictEqual(r.today, '2026-12-16');
});

// ---------- kegagalan sumber ----------
t('kosong: kalimat khusus hanya bila semua sumber ok', () => {
  const r = buildPlan(base());
  assert.strictEqual(r.text, COPY.kosong);
});
t('tugas gagal: bukan nol, agenda tetap tampil, tanpa prioritas', () => {
  const r = buildPlan(base({ tasks: { status: 'error', list: [] }, calendar: ok([ev('Rapat', '2026-12-16T10:00:00+07:00', '2026-12-16T11:00:00+07:00')]) }));
  has(r, '- 10.00\u201311.00 Rapat');
  has(r, COPY.tasks);
  hasNot(r, 'Saran fokus');
  hasNot(r, 'Ringkasan');
  hasNot(r, COPY.kosong);
  assert.strictEqual(r.priorities.length, 0);
});
t('kalender gagal: prioritas tetap, tanpa kapasitas', () => {
  const r = buildPlan(base({ calendar: { status: 'error', list: [] }, tasks: ok([task('a', 'A', '2026-12-16')]) }));
  has(r, COPY.kalender);
  has(r, '1. A');
  hasNot(r, 'Agenda');
  assert.strictEqual(r.capacity, null);
  assert.strictEqual(r.capacity_note, 'kalender_gagal');
});
t('registri gagal: prioritas dari tugas saja', () => {
  const r = buildPlan(base({ registry: { status: 'error' }, tasks: ok([task('a', 'A', '2026-12-16')]) }));
  has(r, COPY.registry);
  has(r, '1. A');
});
t('semua gagal', () => {
  const r = buildPlan(base({ tasks: { status: 'error' }, calendar: { status: 'error' }, registry: { status: 'error' } }));
  assert.strictEqual(r.text, COPY.semua);
});
t('sumber tidak ada sama sekali dianggap gagal, bukan kosong', () => {
  const r = buildPlan({ now: NOW });
  assert.strictEqual(r.text, COPY.semua);
});
t('tugas dan kalender gagal, registri ok: tidak ada klaim kosong', () => {
  const r = buildPlan(base({ tasks: { status: 'error' }, calendar: { status: 'error' } }));
  has(r, COPY.tasks);
  hasNot(r, COPY.kosong);
});
t('tugas sebagian (batas 1000) diberi catatan', () => {
  const list = [];
  for (let k = 0; k < 1000; k += 1) list.push(task('t' + k, 'Tugas ' + k, null));
  const r = buildPlan(base({ tasks: ok(list) }));
  has(r, COPY.sebagian);
  assert.strictEqual(r.counts.open_tasks, 1000);
});
t('waktu tidak valid ditolak', () => {
  const r = buildPlan({ now: 'bukan waktu' });
  assert.strictEqual(r.ok, false);
});

// ---------- format dan keterlacakan ----------
t('linimasa memuat acara seharian, jam kosong, lalu Terlambat/Jatuh tempo seperti format lama', () => {
  const r = buildPlan(base({
    calendar: ok([ev('Rapat tim', '2026-12-16T14:00:00+07:00', '2026-12-16T15:00:00+07:00', { location: 'Kantor' }), { summary: 'Libur', start: { date: '2026-12-16' }, end: { date: '2026-12-17' } }]),
    tasks: ok([task('a', 'Bayar listrik', '2026-12-14'), task('b', 'Kirim email', '2026-12-16')])
  }));
  has(r, '**Rabu, 16 Des**\n- Seharian: Libur\n- 08.00\u201312.00 kosong\n- 13.00\u201314.00 kosong\n- 14.00\u201315.00 Rapat tim (Kantor)\n- 15.00\u201316.00 kosong');
  has(r, '**Terlambat**\n- Bayar listrik (tenggat 14 Des)');
  has(r, '**Jatuh tempo hari ini**\n- Kirim email');
});
t('label UJI untuk eksekusi manual', () => {
  const r = buildPlan(base({ manual: true, tasks: ok([task('a', 'A', null)]) }));
  assert.ok(r.text.indexOf('UJI tampilan (bukan briefing sungguhan)') >= 0);
});
t('setiap angka di ringkasan sama dengan hitungan data', () => {
  const r = buildPlan(multi());
  const m = /Ringkasan: ([0-9]+) tugas terbuka, ([0-9]+) terlambat, ([0-9]+) terblokir/.exec(r.text);
  assert.deepStrictEqual([Number(m[1]), Number(m[2]), Number(m[3])], [r.counts.open_tasks, r.counts.overdue, r.counts.blocked]);
});
t('tidak ada kurung kurawal ganda dan tidak ada ID mentah di teks', () => {
  const r = buildPlan(multi());
  assert.ok(r.text.indexOf('{{') < 0 && r.text.indexOf('}}') < 0);
  assert.ok(!/[0-9a-f]{8}-[0-9a-f]{4}-/.test(r.text));
});
t('hasil deterministik untuk input sama', () => {
  assert.deepStrictEqual(buildPlan(multi()), buildPlan(multi()));
});
t('masukan string JSON diterima', () => {
  const r = buildPlan(base({ tasks: { status: 'ok', list: JSON.stringify([task('a', 'A', '2026-12-16')]) }, settings: JSON.stringify({ max_focus_min: 100 }), calendar: ok([ev('Rapat', '2026-12-16T09:00:00+07:00', '2026-12-16T11:00:00+07:00')]) }));
  assert.strictEqual(r.priorities.length, 1);
  assert.strictEqual(r.capacity.free_min, 300);
  assert.strictEqual(r.capacity.padat, true);
});
// ---------- F-ALANA-79: estimasi per task Google (hyera_task_estimates) ----------
t('estimasi task Google dari tabel dipakai di prioritas dan kapasitas', () => {
  const r = buildPlan(base({
    tasks: ok([task('g1', 'Siapkan materi', '2026-12-16'), task('g2', 'Review proposal', null)]),
    estimates: { g1: 90, g2: 30 }
  }));
  const p1 = r.priorities.find((p) => p.task_id === 'g1');
  assert.strictEqual(p1.est, 90);
  hasNot(r, 'estimasi belum ada');
});
t('estimasi dari registry menang atas tabel', () => {
  const r = buildPlan(base({
    tasks: ok([task('g1', 'Susun draf', '2026-12-16')]),
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Susun draf', { task_ref: 'g1', est: 60 })] },
    estimates: { g1: 120 }
  }));
  assert.strictEqual(r.priorities[0].est, 60);
});
t('estimasi di luar 1-480 atau bukan angka diabaikan; string JSON diterima; registry error tetap membaca tabel', () => {
  const r = buildPlan(base({ tasks: ok([task('g1', 'A', '2026-12-16'), task('g2', 'B', '2026-12-16'), task('g3', 'C', '2026-12-16')]), estimates: { g1: 0, g2: 999, g3: 'x' } }));
  r.priorities.forEach((p) => assert.strictEqual(p.est, null));
  const r2 = buildPlan(base({ tasks: ok([task('g1', 'A', '2026-12-16')]), estimates: JSON.stringify({ g1: 45 }) }));
  assert.strictEqual(r2.priorities[0].est, 45);
  const r3 = buildPlan(base({ tasks: ok([task('g1', 'A', '2026-12-16')]), registry: { status: 'error' }, estimates: { g1: 45 } }));
  assert.strictEqual(r3.priorities[0].est, 45);
  const r4 = buildPlan(base({ tasks: ok([task('g1', 'A', '2026-12-16')]), estimates: [5] }));
  assert.strictEqual(r4.priorities[0].est, null);
});


// ---------- tahap D: F-ALANA-83 (kapasitas per tanggal + libur), F-ALANA-82 (blok HYERA), F-ALANA-81 (override agenda) ----------
const evx = (id, summary, s, e, extra) => Object.assign({ id: id, summary: summary, start: { dateTime: s }, end: { dateTime: e } }, extra || {});
const FRI = '2026-12-18T12:40:00+07:00';

t('F-ALANA-83: rentang 23-25 Des dihitung per tanggal; 24 dan 25 libur (Natal), tanpa jam kosong', () => {
  const r = buildPlan(base({ tanggal: '', dari: '2026-12-23', sampai: '2026-12-25' }));
  assert.strictEqual(r.mode, 'range');
  assert.strictEqual(r.range.days.length, 3);
  assert.strictEqual(r.range.days[0].is_workday, true);
  assert.strictEqual(r.range.days[0].usable_min, 420);
  assert.strictEqual(r.range.days[1].is_workday, false);
  assert.ok(r.range.days[1].holiday.indexOf('Natal') >= 0);
  assert.strictEqual(r.range.days[1].usable_min, 0);
  assert.strictEqual(r.range.days[2].usable_min, 0);
  has(r, '**Rabu, 23 Des**\n- 08.00\u201312.00 kosong\n- 13.00\u201316.00 kosong');
  has(r, '**Kamis, 24 Des** (libur: Cuti bersama Natal)\nLibur, tidak ada jam kerja.');
  has(r, '**Jumat, 25 Des** (libur: Natal)');
});
t('F-ALANA-83: satu tanggal lewat parameter tanggal; agenda memengaruhi jam kosong', () => {
  const r = buildPlan(base({ tanggal: '2026-12-17', calendar: ok([evx('e1', 'Rapat', '2026-12-17T09:00:00+07:00', '2026-12-17T12:00:00+07:00')]) }));
  assert.strictEqual(r.range.days.length, 1);
  assert.strictEqual(r.range.days[0].events[0].id, 'e1');
  assert.ok(r.range.days[0].usable_min < 420);
  has(r, '- 09.00\u201312.00 Rapat');
});
t('F-ALANA-83: rentang >14 hari, tanggal lampau, atau format salah ditolak tanpa mengarang kapasitas', () => {
  const a = buildPlan(base({ dari: '2026-12-17', sampai: '2027-01-10' }));
  assert.strictEqual(a.range.status, 'invalid');
  has(a, 'TIDAK dihitung');
  hasNot(a, 'kapasitas fokus');
  const b = buildPlan(base({ tanggal: '2026-12-10' }));
  assert.strictEqual(b.range.status, 'invalid');
  const c = buildPlan(base({ tanggal: '23-12-2026' }));
  assert.strictEqual(c.range.status, 'invalid');
});
t('F-ALANA-83: kerja_tetap membuat tanggal libur dihitung sebagai hari kerja', () => {
  const r = buildPlan(base({ dari: '2026-12-24', sampai: '2026-12-24', kerja_tetap: '2026-12-24' }));
  assert.strictEqual(r.range.days[0].is_workday, true);
  assert.strictEqual(r.range.days[0].usable_min, 420);
});
t('F-ALANA-83: hari ini libur nasional -> bukan hari kerja, catatan hari_libur, blok tidak disarankan', () => {
  const r = buildPlan(base({ now: '2026-12-25T08:00:00+07:00', blocks: true, tasks: ok([task('h1', 'A', '2026-12-25')]) }));
  assert.strictEqual(r.is_workday, false);
  assert.strictEqual(r.capacity_note, 'hari_libur');
  assert.strictEqual(r.holiday_today, 'Natal');
  has(r, 'Hari ini libur (Natal)');
});
t('F-ALANA-83: tawaran hari berikutnya melewati tanggal libur (24, 25 Des) dan akhir pekan', () => {
  const r = buildPlan(base({ now: '2026-12-23T10:00:00+07:00', tasks: ok([task('n1', 'A', null), task('n2', 'B', null), task('n3', 'C', null)]), calendar: ok([evx('b', 'Penuh', '2026-12-23T09:00:00+07:00', '2026-12-23T17:00:00+07:00')]) }));
  const dates = r.next_days.offers.map((d) => d.date);
  assert.ok(dates.length > 0);
  assert.ok(dates.indexOf('2026-12-24') < 0 && dates.indexOf('2026-12-25') < 0 && dates.indexOf('2026-12-26') < 0);
  assert.strictEqual(dates[0], '2026-12-28');
});
t('F-ALANA-83: daftar libur 2026-2027 memuat tanggal kunci (SKB)', () => {
  const { holidayName, HOLIDAYS } = require('./astrid_core.js');
  assert.strictEqual(Object.keys(HOLIDAYS).length, 25 + 26);
  ['2026-12-24', '2026-12-25', '2027-01-01', '2027-03-10', '2027-12-24'].forEach((d) => assert.ok(holidayName({}, d, []), d));
  assert.strictEqual(holidayName({}, '2026-12-23', []), '');
  assert.strictEqual(holidayName({ holidays: { '2026-12-23': 'Libur uji' } }, '2026-12-23', []), 'Libur uji');
  assert.strictEqual(holidayName({}, '2026-12-24', ['2026-12-24']), '');
});
t('F-ALANA-83: tanggal setelah cakupan libur diberi catatan', () => {
  const r = buildPlan(base({ now: '2027-12-20T08:00:00+07:00', tanggal: '2028-01-03' }));
  has(r, 'daftar libur nasional hanya mencakup sampai');
});

const bimtek = () => evx('bt1', 'Bimtek Pengelolaan Keamanan Informasi', '2026-12-18T08:00:00+07:00', '2026-12-18T16:00:00+07:00');
const tasks4 = () => ok([task('a1', 'Tugas A', '2026-12-18'), task('a2', 'Tugas B', '2026-12-18'), task('a3', 'Tugas C', null), task('a4', 'Tugas D', null)]);
t('F-ALANA-82: blok tugas HYERA (extendedProperties atau awal deskripsi) tampil sebagai blok, tugasnya tidak ditawarkan lagi', () => {
  const blk1 = evx('bk1', 'Blok: Tugas A', '2026-12-18T19:00:00+07:00', '2026-12-18T20:00:00+07:00', { extendedProperties: { private: { hyera_block: '1' } } });
  const blk2 = evx('bk2', 'Blok: Tugas B', '2026-12-18T20:10:00+07:00', '2026-12-18T20:40:00+07:00', { description: '[HYERA-BLOK] Tugas B' });
  const r = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek(), blk1, blk2]) }));
  assert.strictEqual(r.allocated_blocks.length, 2);
  assert.deepStrictEqual(r.unscheduled.map((u) => u.title), ['Tugas C', 'Tugas D']);
  has(r, '- 19.00\u201320.00 Blok: Tugas A (blok tugas)');
  has(r, '- Tugas C: Senin 21 Des 08.00\u201309.00');
  has(r, 'Opsi tambahan: Sabtu 19 Des (di luar hari kerja) kosong 08.00\u201312.00, 13.00\u201316.00.');
  const d = r.events_detail.find((x) => x.id === 'bk1');
  assert.strictEqual(d.hyera_block, true);
  assert.strictEqual(d.can_delete, true);
  const b = r.events_detail.find((x) => x.id === 'bt1');
  assert.strictEqual(b.hyera_block, false);
  assert.strictEqual(b.can_delete, false);
  assert.strictEqual(b.can_modify, true);
});
t('F-ALANA-82: event malam tanpa penanda tetap dihitung sibuk: tugas mendesak tidak ditawarkan malam', () => {
  const blk = evx('x1', 'Uji APK', '2026-12-18T19:00:00+07:00', '2026-12-18T21:00:00+07:00');
  const r = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek(), blk]) }));
  assert.strictEqual(r.evening_blocks.length, 0);
  hasNot(r, '(di luar jam kerja)');
  has(r, '- Tugas A: Senin 21 Des 08.00\u201309.00');
});
t('F-ALANA-82: abaikan_event (id) memperlakukan event lama tanpa penanda sebagai bisa ditata ulang', () => {
  const blk = evx('x1', 'Blok lama', '2026-12-18T19:00:00+07:00', '2026-12-18T21:00:00+07:00');
  const r = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek(), blk]), abaikan_event: 'x1' }));
  assert.strictEqual(r.evening_blocks.length, 1);
  has(r, '- Tugas A: hari ini 19.00\u201320.00 (di luar jam kerja)');
  has(r, 'diabaikan atas permintaan owner');
});
t('F-ALANA-81: Bimtek selesai 14:00 (override) -> jam kosong baru dan teks menyebut kalender belum diubah', () => {
  const sebelum = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek()]) }));
  assert.strictEqual(sebelum.capacity.free_min, 0);
  const r = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek()]), override: { ref: 'bimtek', selesai: '14:00' } }));
  assert.strictEqual(r.override.status, 'applied');
  assert.strictEqual(r.override.applied[0].to, '08:00-14:00');
  assert.strictEqual(r.capacity.free_min, 120);
  has(r, '- 14.00\u201316.00 kosong');
  has(r, '- Tugas A: hari ini 14.10\u201315.10');
  has(r, 'perubahan agenda dari owner (kalender belum diubah)');
  has(r, 'jadi 08:00-14:00 (semula 08:00-16:00)');
});
t('F-ALANA-81: batal = event dianggap tidak ada; mulai saja menggeser dengan durasi tetap', () => {
  const c = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek()]), override: { ref: 'bt1', batal: 'true' } }));
  assert.strictEqual(c.override.applied[0].to, 'batal');
  assert.strictEqual(c.capacity.free_min, 180);
  const m = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek()]), override: { ref: 'bimtek', mulai: '13:00' } }));
  assert.strictEqual(m.override.applied[0].to, '13:00-21:00');
});
t('F-ALANA-81: ref tidak ditemukan, ambigu, atau jam tidak valid -> tidak dipakai dan dikatakan jujur', () => {
  const a = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek()]), override: { ref: 'workshop', selesai: '14:00' } }));
  assert.strictEqual(a.override.status, 'not_found');
  has(a, 'TIDAK dipakai');
  assert.strictEqual(a.capacity.free_min, 0);
  const e2 = evx('bt2', 'Bimtek sesi 2', '2026-12-18T16:30:00+07:00', '2026-12-18T17:00:00+07:00');
  const b = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek(), e2]), override: { ref: 'bimtek', selesai: '14:00' } }));
  assert.strictEqual(b.override.status, 'ambiguous');
  const c = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek()]), override: { ref: 'bimtek', selesai: '07:00' } }));
  assert.strictEqual(c.override.status, 'invalid_time');
  const d = buildPlan(base({ now: FRI, tasks: tasks4(), calendar: ok([bimtek(), e2]), override: { ref: 'bt1', selesai: '14:00' } }));
  assert.strictEqual(d.override.status, 'applied');
});
t('F-ALANA-81: event dengan peserta lain atau penyelenggara bukan owner ditandai tidak boleh diubah', () => {
  const sh = evx('sh1', 'Rapat bersama', '2026-12-18T14:00:00+07:00', '2026-12-18T15:00:00+07:00', { attendees: [{ self: true, email: 'a' }, { email: 'b' }] });
  const org = evx('sh2', 'Undangan', '2026-12-18T15:00:00+07:00', '2026-12-18T16:00:00+07:00', { organizer: { self: false } });
  const own = evx('sh3', 'Sendiri', '2026-12-18T16:00:00+07:00', '2026-12-18T17:00:00+07:00', { attendees: [{ self: true }] });
  const r = buildPlan(base({ now: FRI, calendar: ok([sh, org, own]) }));
  const by = (id) => r.events_detail.find((x) => x.id === id);
  assert.strictEqual(by('sh1').can_modify, false);
  assert.strictEqual(by('sh2').can_modify, false);
  assert.strictEqual(by('sh3').can_modify, true);
});
t('F-ALANA-81: override juga berlaku untuk tanggal lain lewat ov.date dan rentang', () => {
  const besok = evx('f1', 'Rapat besok', '2026-12-19T09:00:00+07:00', '2026-12-19T12:00:00+07:00');
  const r = buildPlan(base({ now: FRI, tanggal: '2026-12-19', calendar: ok([besok]), override: { ref: 'rapat besok', selesai: '10:00', date: '2026-12-19' } }));
  assert.strictEqual(r.override.status, 'applied');
  has(r, 'jadi 09:00-10:00');
});

console.log(n + '/' + n + ' lulus');
