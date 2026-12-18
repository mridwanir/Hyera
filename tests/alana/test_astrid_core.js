// Uji buildPlan() Astrid (fixture sintetis, tanggal dibekukan, tanpa model, tanpa database).
const assert = require('assert');
const { buildPlan, COPY } = require('./astrid_core.js');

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
const t = (name, fn) => { try { fn(); n += 1; } catch (e) { console.log('GAGAL: ' + name); throw e; } };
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
t('kapasitas hari kerja: acara berjam + istirahat digabung, buffer 25%, batas 240', () => {
  const r = buildPlan(base({
    calendar: ok([ev('Rapat', '2026-12-16T10:00:00+07:00', '2026-12-16T11:00:00+07:00')]),
    tasks: ok([task('a', 'A', '2026-12-16')])
  }));
  // jendela 480, istirahat 60, rapat 60 => 360 bebas; 75% = 270; batas 240
  assert.strictEqual(r.capacity.free_min, 360);
  assert.strictEqual(r.capacity.usable_min, 240);
});
t('acara tumpang tindih dengan istirahat tidak dihitung dua kali', () => {
  const r = buildPlan(base({ calendar: ok([ev('Makan siang bersama', '2026-12-16T11:30:00+07:00', '2026-12-16T13:30:00+07:00'), ev('Rapat', '2026-12-16T11:45:00+07:00', '2026-12-16T12:15:00+07:00')]), tasks: ok([task('a', 'A', null)]) }));
  // sibuk 11:30-13:30 = 120 (istirahat 12-13 ada di dalamnya) => bebas 360
  assert.strictEqual(r.capacity.busy_min, 120);
  assert.strictEqual(r.capacity.free_min, 360);
});
t('agenda penuh: kapasitas rendah dan tugas tak teralokasi disebut jujur', () => {
  const r = buildPlan(base({
    calendar: ok([ev('Workshop', '2026-12-16T09:00:00+07:00', '2026-12-16T12:00:00+07:00'), ev('Sesi', '2026-12-16T13:00:00+07:00', '2026-12-16T16:00:00+07:00')]),
    tasks: ok([task('a', 'Besar', '2026-12-16')]),
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Besar', { task_ref: 'a', est: 120 })] }
  }));
  // bebas = 480 - 60 (istirahat) - 360 (acara) + 0 = 60; 75% = 45
  assert.strictEqual(r.capacity.usable_min, 45);
  has(r, 'Saran fokus: 0 mnt dari kapasitas 45 mnt. 1 tugas belum mendapat alokasi; tenggatnya 16 Des. Mau tinjau ulang rencana?');
});
t('acara transparent dan cancelled tidak mengurangi kapasitas; seharian tidak mengurangi', () => {
  const r = buildPlan(base({
    calendar: ok([
      ev('Blok informasi', '2026-12-16T09:00:00+07:00', '2026-12-16T12:00:00+07:00', { transparency: 'transparent' }),
      ev('Dibatalkan', '2026-12-16T14:00:00+07:00', '2026-12-16T16:00:00+07:00', { status: 'cancelled' }),
      { summary: 'Libur nasional', start: { date: '2026-12-16' }, end: { date: '2026-12-17' } }
    ]),
    tasks: ok([task('a', 'A', null)])
  }));
  assert.strictEqual(r.capacity.busy_min, 60);
  has(r, '- Seharian Libur nasional');
  has(r, '- 09:00 Blok informasi');
  hasNot(r, 'Dibatalkan');
});
t('acara sebagian di luar jendela dipotong', () => {
  const r = buildPlan(base({ calendar: ok([ev('Pagi', '2026-12-16T07:00:00+07:00', '2026-12-16T10:00:00+07:00')]), tasks: ok([task('a', 'A', null)]) }));
  assert.strictEqual(r.capacity.busy_min, 120);
});
t('perhitungan jam memakai WIB walau acara bertanda zona lain', () => {
  const r = buildPlan(base({ calendar: ok([ev('UTC', '2026-12-16T03:00:00Z', '2026-12-16T04:00:00Z')]), tasks: ok([task('a', 'A', null)]) }));
  has(r, '- 10:00 UTC');
  assert.strictEqual(r.capacity.busy_min, 120);
});
t('durasi tidak diketahui tidak masuk total dan diberi tahu', () => {
  const r = buildPlan(base({ tasks: ok([task('a', 'Tanpa estimasi', '2026-12-16')]) }));
  has(r, 'estimasi belum ada');
  has(r, COPY.durasi);
  assert.strictEqual(r.capacity.focus_min, 0);
});
t('estimasi masuk total fokus', () => {
  const r = buildPlan(base({
    tasks: ok([task('a', 'Satu', '2026-12-16')]),
    registry: { status: 'ok', projects: [proj(PA, 'Alfa', 1)], items: [item(1, PA, 'next_action', 'Satu', { task_ref: 'a', est: 90 })] }
  }));
  has(r, 'Saran fokus: 1 j 30 mnt dari kapasitas 4 j.');
});
t('Sabtu: ringkas, tanpa kapasitas dan tanpa saran blok', () => {
  const r = buildPlan(base({ now: '2026-12-19T07:30:00+07:00', tasks: ok([task('a', 'Terlambat', '2026-12-10')]), calendar: ok([ev('Acara', '2026-12-19T10:00:00+07:00', '2026-12-19T11:00:00+07:00')]) }));
  assert.strictEqual(r.capacity, null);
  assert.strictEqual(r.capacity_note, 'bukan_hari_kerja');
  hasNot(r, 'kapasitas');
  hasNot(r, 'Kapasitas');
  hasNot(r, 'estimasi belum ada');
  has(r, '**Agenda Sabtu, 19 Des**');
});
t('Minggu juga tanpa kapasitas', () => {
  const r = buildPlan(base({ now: '2026-12-20T07:30:00+07:00', tasks: ok([task('a', 'A', null)]) }));
  assert.strictEqual(r.capacity, null);
});
t('sudah lewat jam kerja: kapasitas nol', () => {
  const r = buildPlan(base({ now: '2026-12-16T18:00:00+07:00', tasks: ok([task('a', 'A', null)]) }));
  assert.strictEqual(r.capacity.usable_min, 0);
});
t('sedang di tengah jendela: hanya sisa hari dihitung', () => {
  const r = buildPlan(base({ now: '2026-12-16T14:00:00+07:00', tasks: ok([task('a', 'A', null)]) }));
  assert.strictEqual(r.capacity.free_min, 180);
  assert.strictEqual(r.capacity.usable_min, 135);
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
  has(r, '- 10:00 Rapat');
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
t('bagian Agenda/Terlambat/Hari ini sama dengan format briefing lama', () => {
  const r = buildPlan(base({
    calendar: ok([ev('Rapat tim', '2026-12-16T14:00:00+07:00', '2026-12-16T15:00:00+07:00', { location: 'Kantor' }), { summary: 'Libur', start: { date: '2026-12-16' }, end: { date: '2026-12-17' } }]),
    tasks: ok([task('a', 'Bayar listrik', '2026-12-14'), task('b', 'Kirim email', '2026-12-16')])
  }));
  has(r, '**Agenda Rabu, 16 Des**\n- 14:00 Rapat tim (Kantor)\n- Seharian Libur');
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
  const r = buildPlan(base({ tasks: { status: 'ok', list: JSON.stringify([task('a', 'A', '2026-12-16')]) }, settings: JSON.stringify({ max_focus_min: 100 }) }));
  assert.strictEqual(r.priorities.length, 1);
  assert.strictEqual(r.capacity.usable_min, 100);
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

console.log(n + '/' + n + ' lulus');
