// Uji decide() registry Astrid (fixture sintetis, tanpa model, tanpa database).
const assert = require('assert');
const { decide } = require('./astrid_registry_core.js');
const P1 = '11111111-1111-4111-8111-111111111111';
const P2 = '22222222-2222-4222-8222-222222222222';
const I1 = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const I2 = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
const I3 = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
const ctx = () => ({
  projects: [
    { project_id: P1, slug: 'proyek-a', name: 'Proyek A', priority: 1, status: 'active', goal_text: null, blocker_text: null, evidence_ref: null },
    { project_id: P2, slug: 'proyek-b', name: 'Proyek B', priority: 2, status: 'blocked', goal_text: null, blocker_text: 'menunggu vendor', evidence_ref: null }
  ],
  items: [
    { item_id: I1, project_id: P1, kind: 'next_action', title: 'Siapkan draf', due_date: '2026-12-20', priority: 1, status: 'open', blocked_by: null, task_ref: 'tref1', est: 45 },
    { item_id: I2, project_id: P1, kind: 'next_action', title: 'Kirim draf', due_date: null, priority: null, status: 'open', blocked_by: I1, task_ref: null, est: null },
    { item_id: I3, project_id: P2, kind: 'milestone', title: 'Rilis beta', due_date: '2026-12-30', priority: null, status: 'open', blocked_by: null, task_ref: null, est: null }
  ],
  existing_pending: null, bound_pending: null
});
const W = (o) => Object.assign({ mode: 'write', source_ref: 'tg:1:10', user_text: 'x' }, o);
let n = 0;
const t = (name, fn) => { fn(); n += 1; };

t('baca: gagal != kosong', () => {
  const r = decide({ mode: 'read', op: 'list_projects' }, { error: 'x' });
  assert.strictEqual(r.status, 'error');
});
t('baca: registry kosong terverifikasi', () => {
  const r = decide({ mode: 'read', op: 'list_projects' }, { projects: [], items: [] });
  assert.strictEqual(r.status, 'ok'); assert.strictEqual(r.jumlah, 0);
});
t('baca: item terblokir dan alasan', () => {
  const r = decide({ mode: 'read', op: 'list_items' }, ctx());
  assert.strictEqual(r.jumlah, 3);
  const kirim = r.item.find((x) => x.judul === 'Kirim draf');
  assert.ok(/menunggu "Siapkan draf"/.test(kirim.terblokir));
  assert.strictEqual(kirim.estimasi, 'estimasi belum ada');
  const rilis = r.item.find((x) => x.judul === 'Rilis beta');
  assert.ok(/proyek terblokir/.test(rilis.terblokir));
});
t('baca: alat baca menolak tulis', () => {
  assert.strictEqual(decide({ mode: 'read', op: 'add_project', name: 'X' }, ctx()).status, 'invalid');
});
t('tulis: add_project menahan konfirmasi', () => {
  const r = decide(W({ op: 'add_project', name: 'HYERA', priority: '1' }), ctx());
  assert.strictEqual(r.route, 'hold'); assert.ok(/Tambah proyek "HYERA"/.test(r.label));
});
t('tulis: slug duplikat ditolak', () => {
  assert.strictEqual(decide(W({ op: 'add_project', name: 'Proyek A' }), ctx()).status, 'invalid');
});
t('tulis: add_item validasi tanggal/estimasi', () => {
  assert.strictEqual(decide(W({ op: 'add_item', project: 'proyek-a', title: 'Baru', due_date: '2026-02-30' }), ctx()).status, 'invalid');
  assert.strictEqual(decide(W({ op: 'add_item', project: 'proyek-a', title: 'Baru', estimated_minutes: '999' }), ctx()).status, 'invalid');
  const ok = decide(W({ op: 'add_item', project: 'proyek-a', title: 'Baru', due_date: '2026-12-22', estimated_minutes: '30', blocked_by: 'siapkan' }), ctx());
  assert.strictEqual(ok.route, 'hold'); assert.ok(/menunggu "Siapkan draf"/.test(ok.label));
});
t('tulis: task_ref ganda ditolak', () => {
  assert.strictEqual(decide(W({ op: 'add_item', project: 'proyek-a', title: 'Baru', task_ref: 'tref1' }), ctx()).status, 'invalid');
});
t('tulis: judul sama ditolak', () => {
  assert.strictEqual(decide(W({ op: 'add_item', project: 'proyek-a', title: 'siapkan draf' }), ctx()).status, 'invalid');
});
t('tulis: item ambigu ditanyakan', () => {
  assert.strictEqual(decide(W({ op: 'mark_done', item: 'draf' }), ctx()).status, 'needs_clarification');
});
t('tulis: mark_done tidak menutup proyek dan tidak menyentuh task', () => {
  const r = decide(W({ op: 'mark_done', item: 'siapkan' }), ctx());
  assert.strictEqual(r.route, 'hold');
  assert.ok(/Tidak menutup proyek dan tidak mengubah task Google/.test(r.label));
  const pl = JSON.parse(Buffer.from(r.hold_encoded, 'base64').toString('utf8'));
  assert.deepStrictEqual(pl.item.change.set, { status: 'done' });
});
t('tulis: mark_done sudah selesai', () => {
  const c = ctx(); c.items[0].status = 'done';
  assert.strictEqual(decide(W({ op: 'mark_done', item: 'siapkan' }), c).status, 'already_done');
});
t('tulis: blocker melingkar ditolak', () => {
  assert.strictEqual(decide(W({ op: 'update_item', item: 'siapkan', blocked_by: 'kirim' }), ctx()).status, 'invalid');
});
t('tulis: hapus blocker dan tenggat dengan strip', () => {
  const r = decide(W({ op: 'update_item', item: 'kirim', blocked_by: '-' }), ctx());
  assert.strictEqual(r.route, 'hold');
  const r2 = decide(W({ op: 'update_item', item: 'siapkan', due_date: '-' }), ctx());
  const pl = JSON.parse(Buffer.from(r2.hold_encoded, 'base64').toString('utf8'));
  assert.strictEqual(pl.item.change.set.due_date, null);
});
t('tulis: archive proyek', () => {
  const r = decide(W({ op: 'archive', project: 'proyek-a' }), ctx());
  assert.strictEqual(r.route, 'hold'); assert.ok(/Arsipkan proyek/.test(r.label));
});
t('tulis: konfirmasi tertahan blokir usulan baru', () => {
  const c = ctx(); c.existing_pending = { confirmation_id: 'x', action_type: 'registry_write' };
  assert.strictEqual(decide(W({ op: 'add_project', name: 'Z' }), c).status, 'blocked_existing_pending');
});

// ---- konfirmasi ----
const item = { label: 'Tandai selesai: "Siapkan draf"', change: { op: 'update_item', item_id: I1, set: { status: 'done' } } };
const itemsJson = JSON.stringify([item]);
const crypto = require('crypto');
const hash = crypto.createHash('sha256').update(JSON.stringify([item])).digest('hex');
const bound = (o) => Object.assign({ confirmation_id: 'cccccccc-0000-4000-8000-000000000001', chat_id: '1', action_type: 'registry_write', payload: { items: [item] }, payload_hash: hash, items_hash: hash, status: 'awaiting', telegram_message_id: '55', expired: false }, o || {});
const C = (txt, b) => { const c = ctx(); c.bound_pending = b === undefined ? bound() : b; return decide(W({ op: 'confirm', user_text: txt }), c); };
t('konfirmasi: ya', () => { assert.strictEqual(C('ya').route, 'confirm_claim'); });
t('konfirmasi: ya lanjut', () => { assert.strictEqual(C('Ya, lanjut!').route, 'confirm_claim'); });
t('konfirmasi: batal menang', () => { assert.strictEqual(C('ya batal').status, 'cancelled'); });
t('konfirmasi: kalimat panjang tidak menyetujui', () => { assert.strictEqual(C('boleh tambah next action baru untuk proyek A dong').status, 'needs_clarification'); });
t('konfirmasi: tidak ada pending', () => { assert.strictEqual(C('ya', null).status, 'invalid'); });
t('konfirmasi: sudah dieksekusi', () => { assert.strictEqual(C('ya', bound({ status: 'executed' })).status, 'already_executed'); });
t('konfirmasi: kedaluwarsa', () => { assert.strictEqual(C('ya', bound({ expired: true })).status, 'expired'); });
t('konfirmasi: hash berubah', () => { assert.strictEqual(C('ya', bound({ items_hash: 'zzz' })).status, 'invalid'); });
t('konfirmasi: pratinjau belum terkirim', () => { assert.strictEqual(C('ya', bound({ telegram_message_id: null })).status, 'invalid'); });
t('konfirmasi: chat lain', () => { assert.strictEqual(C('ya', bound({ chat_id: '9' })).status, 'invalid'); });
console.log('astrid_registry_core: ' + n + '/' + n + ' lulus');
