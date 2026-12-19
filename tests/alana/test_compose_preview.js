const assert = require('assert');
const { composePreview } = require('./compose_preview.js');
let n = 0;
const t = (name, f) => { try { f(); n += 1; } catch (e) { console.log('GAGAL: ' + name + '\n' + e.message); process.exitCode = 1; } };
const NOW = Date.parse('2026-12-19T09:00:00+07:00');
const ev = (s, a, b) => ({ summary: s, start: '2026-12-19T' + a + ':00+07:00', end: '2026-12-19T' + b + ':00+07:00', key: 'k', label: 'Event Calendar: ' + s + ' (2026-12-19T' + a + ':00+07:00)' });
t('jadwal hari ini: judul, satu baris per item, tanpa ISO', () => {
  const r = composePreview([{ action_type: 'create_calendar_event', label: 'x', items: [ev('Tugas B', '10:10', '11:10'), ev('Tugas A', '09:00', '10:00')] }], NOW, 'm');
  assert.strictEqual(r.output, 'Aku jadwalkan hari ini (Sabtu, 19 Des):\n• 09.00–10.00 Tugas A\n• 10.10–11.10 Tugas B\n\nBalas ya untuk memasukkan ke kalender, atau batal.');
  assert.ok(!/T\d\d:\d\d|\+07/.test(r.output));
});
t('besok dan tanggal lain dipisah per hari', () => {
  const i2 = { summary: 'Z', start: '2026-12-20T08:00:00+07:00', end: '2026-12-20T09:00:00+07:00' };
  const i3 = { summary: 'Y', start: '2026-12-22T08:00:00+07:00', end: '2026-12-22T09:00:00+07:00' };
  const r = composePreview([{ action_type: 'create_calendar_event', items: [i3, i2] }], NOW, '');
  assert.ok(r.output.indexOf('Aku jadwalkan besok (Minggu, 20 Des):\n• 08.00–09.00 Z') === 0, r.output);
  assert.ok(r.output.indexOf('Aku jadwalkan Selasa, 22 Des:\n• 08.00–09.00 Y') > 0, r.output);
});
t('ubah jam dan hapus', () => {
  const rows = [{ action_type: 'update_calendar_event', items: [{ change: { action: 'move', summary: 'Rapat', old: { start: '2026-12-19T13:00:00+07:00', end: '2026-12-19T14:00:00+07:00' }, new: { start: '2026-12-19T15:00:00+07:00', end: '2026-12-19T16:00:00+07:00' } } }, { change: { action: 'delete', summary: 'Blok lama', old: { start: '2026-12-19T10:00:00+07:00', end: '2026-12-19T11:00:00+07:00' } } }] }];
  const r = composePreview(rows, NOW, '');
  assert.ok(r.output.indexOf('Aku ubah kalender hari ini (Sabtu, 19 Des):\n• Hapus Blok lama (10.00–11.00)\n• Rapat: 13.00–14.00 jadi 15.00–16.00') === 0, r.output);
  assert.ok(/Balas ya untuk menjalankan, atau batal\./.test(r.output));
});
t('tugas dan jenis lain tetap tampil', () => {
  const r = composePreview([{ action_type: 'create_task', label: 'Buat Task: Beli kabel (tenggat 2026-12-21)' }, { action_type: 'log_cashflow', label: 'Catat pengeluaran 20000' }], NOW, '');
  assert.ok(r.output.indexOf('Aku ubah daftar tugas:\n• Buat Task: Beli kabel (tenggat 2026-12-21)') === 0, r.output);
  assert.ok(r.output.indexOf('Ini menunggu konfirmasi kamu:\n- Catat pengeluaran 20000') > 0, r.output);
});
t('tanpa baris: pakai jawaban model', () => { assert.strictEqual(composePreview([], NOW, 'halo').output, 'halo'); });
t('item tanpa data lengkap jatuh ke label', () => {
  const r = composePreview([{ action_type: 'create_calendar_event', label: 'Event Calendar: X (iso)', items: [] }], NOW, '');
  assert.ok(r.output.indexOf('- Event Calendar: X (iso)') > 0, r.output);
});
t('items berupa string JSON', () => {
  const r = composePreview([{ action_type: 'create_calendar_event', items: JSON.stringify([ev('S', '09:00', '10:00')]) }], NOW, '');
  assert.ok(r.output.indexOf('• 09.00–10.00 S') > 0);
});
console.log(n + '/7 lulus');
