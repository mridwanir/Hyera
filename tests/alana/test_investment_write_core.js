'use strict';
const assert = require('assert');
const w = require('./investment_write_core');

let passed = 0;
function test(name, fn) { fn(); passed += 1; console.log('PASS ' + name); }

// Fixture sintetis (bukan data nyata). Tanggal serial: 46000 = 2025-12-09.
const H = ['h'];
function sheetsFx() {
  return {
    'Crypto Beli': [H, ['BELI-001', 46000, 'ETH', 2000, 0.5, 1000, 0.1, 0.4, 'Partial', 800], ['BELI-002', 46010, 'ETH', 2200, 0.3, 660, 0, 0.3, 'Open', 660], ['BELI-003', 46005, 'BTC', 90000, 0.01, 900, 0.01, 0, 'Closed', 0]],
    'Crypto Jual': [H, ['JUAL-001']],
    'Saham Beli': [H, ['SBELI-001', 46000, 'BBCA', 9000, 3, 2700000, 1, 2, 'Partial', 1800000], ['SBELI-002', 46020, 'BBCA', 9500, 2, 1900000, 0, 2, 'Open', 1900000]],
    'Saham Jual': [H, ['SJUAL-001']],
    'Saham Dividen': [H, ['SDIV-001']],
    'market_price': [['t', 'n', 'k', 'harga'], ['BBCA', 'x', 'y', 5975], ['USDIDR', 'x', 'y', 16000]]
  };
}
const ctx = { today: '2026-12-19', kurs: 16000 };

test('buy_crypto: ID berikutnya, baris, label', () => {
  const p = w.buildPlan({ aksi: 'buy_crypto', ticker: 'eth', harga: '1900', jumlah: '0.02' }, sheetsFx(), ctx);
  assert.ok(p.valid); assert.strictEqual(p.kind, 'log_investment');
  assert.strictEqual(p.rows[0].id, 'BELI-004'); assert.strictEqual(p.rows[0].row, 5);
  assert.deepStrictEqual(p.rows[0].writes[0].values[0], ['BELI-004', '2026-12-19', 'ETH', 1900, 0.02, 38]);
  assert.strictEqual(p.rows[0].writes[0].range, "'Crypto Beli'!A5:F5");
});

test('sell_crypto: FIFO lintas lot, satu baris per lot, rentang input A:C, E:G, L', () => {
  const p = w.buildPlan({ aksi: 'sell_crypto', ticker: 'ETH', jumlah: '0.5', harga: '2100' }, sheetsFx(), ctx);
  assert.ok(p.valid); assert.strictEqual(p.kind, 'investment_sell');
  assert.strictEqual(p.rows.length, 2);
  assert.strictEqual(p.rows[0].id, 'JUAL-002'); assert.strictEqual(p.rows[0].row, 85);
  assert.deepStrictEqual(p.rows[0].writes[0].values[0], ['JUAL-002', '2026-12-19', 'BELI-001']);
  assert.deepStrictEqual(p.rows[0].writes[1].values[0], [0.4, 2100, 840]);
  assert.deepStrictEqual(p.rows[0].writes[2].values[0], [16000]);
  assert.deepStrictEqual(p.rows[1].writes[0].values[0], ['JUAL-003', '2026-12-19', 'BELI-002']);
  assert.deepStrictEqual(p.rows[1].writes[1].values[0], [0.1, 2100, 210]);
  assert.strictEqual(p.rows[1].row, 86);
  assert.ok(p.preview.indexOf('BELI-001') > 0 && p.preview.indexOf('2 baris') > 0);
  assert.ok(p.sig.indexOf('BELI-002') > 0);
});

test('sell_crypto: melebihi sisa, tanpa posisi, tanpa kurs ditolak', () => {
  assert.ok(/melebihi sisa 0.7/.test(w.buildPlan({ aksi: 'sell_crypto', ticker: 'ETH', jumlah: '0.8', harga: '2100' }, sheetsFx(), ctx).errors[0]));
  assert.ok(/Tidak ada posisi terbuka/.test(w.buildPlan({ aksi: 'sell_crypto', ticker: 'BTC', jumlah: '0.01', harga: '1' }, sheetsFx(), ctx).errors[0]));
  assert.ok(/Kurs USDIDR/.test(w.buildPlan({ aksi: 'sell_crypto', ticker: 'ETH', jumlah: '0.1', harga: '1' }, sheetsFx(), { today: '2026-12-19', kurs: null }).errors.join(' ')));
});

test('sell_crypto: total dari user dibagi proporsional dan jumlahnya persis', () => {
  const p = w.buildPlan({ aksi: 'sell_crypto', ticker: 'ETH', jumlah: '0.5', harga: '2100', total: '1049.99' }, sheetsFx(), ctx);
  const s = p.rows.reduce(function (a, r) { return a + r.writes[1].values[0][2]; }, 0);
  assert.strictEqual(Math.round(s * 100) / 100, 1049.99);
});

test('sell_stock: lot bulat, total = harga x lot x 100, tanpa kolom kurs', () => {
  const p = w.buildPlan({ aksi: 'sell_stock', ticker: 'BBCA', jumlah: '3', harga: '10000' }, sheetsFx(), ctx);
  assert.ok(p.valid); assert.strictEqual(p.rows.length, 2);
  assert.deepStrictEqual(p.rows[0].writes[1].values[0], [2, 10000, 2000000]);
  assert.deepStrictEqual(p.rows[1].writes[1].values[0], [1, 10000, 1000000]);
  assert.strictEqual(p.rows[0].writes.length, 2); assert.strictEqual(p.rows[0].id, 'SJUAL-002'); assert.strictEqual(p.rows[0].row, 8);
  assert.ok(w.buildPlan({ aksi: 'sell_stock', ticker: 'BBCA', jumlah: '1.5', harga: '1' }, sheetsFx(), ctx).errors.length > 0);
});

test('swap_crypto: jual koin asal FIFO + beli koin tujuan, biaya ikut terjual', () => {
  const p = w.buildPlan({ aksi: 'swap_crypto', ticker: 'ETH', jumlah: '0.3', biaya: '0.01', harga: '1500', koin_ke: 'btc', jumlah_ke: '0.005' }, sheetsFx(), ctx);
  assert.ok(p.valid, JSON.stringify(p.errors)); assert.strictEqual(p.kind, 'investment_sell');
  assert.strictEqual(p.rows.length, 2);
  assert.deepStrictEqual(p.rows[0].writes[1].values[0], [0.31, 1500, 465]);
  const buy = p.rows[p.rows.length - 1];
  assert.strictEqual(buy.sheet, 'Crypto Beli'); assert.strictEqual(buy.id, 'BELI-004');
  assert.deepStrictEqual(buy.writes[0].values[0], ['BELI-004', '2026-12-19', 'BTC', 90000, 0.005, 450]);
  assert.ok(p.notes.join(' ').indexOf('Biaya 0.01 ETH') >= 0);
  assert.ok(p.sheets.indexOf('Crypto Beli') >= 0);
});

test('swap_crypto: harga asal wajib, koin sama ditolak, jumlah_ke wajib', () => {
  assert.ok(/wajib dari user/.test(w.buildPlan({ aksi: 'swap_crypto', ticker: 'ETH', jumlah: '0.1', koin_ke: 'BTC', jumlah_ke: '0.001' }, sheetsFx(), ctx).errors.join(' ')));
  assert.ok(/tidak boleh sama/.test(w.buildPlan({ aksi: 'swap_crypto', ticker: 'ETH', jumlah: '0.1', harga: '1', koin_ke: 'ETH', jumlah_ke: '1' }, sheetsFx(), ctx).errors.join(' ')));
  assert.ok(w.buildPlan({ aksi: 'swap_crypto', ticker: 'ETH', jumlah: '0.1', harga: '1', koin_ke: 'BTC' }, sheetsFx(), ctx).errors.length > 0);
});

function raw(sh) { return { valueRanges: Object.keys(sh).map(function (n) { return { range: "'" + n + "'!A1:Z", values: sh[n] }; }) }; }
const NOW = Date.UTC(2026, 11, 19, 5, 0, 0);

test('prepareStep: beli dari teks -> dup_check; encoded memuat kunci log_investment seperti v1', () => {
  const r = w.prepareStep({ i: { aksi: 'buy_stock', ticker: 'bbri', harga: '3000', jumlah: '1', source_ref: 'tg:1:9' }, raw: raw(sheetsFx()), nowMs: NOW });
  assert.strictEqual(r.route, 'dup_check'); assert.strictEqual(r.dup_values, '["2026-12-19","BBRI",3000,1,300000]');
  const env = JSON.parse(Buffer.from(r.encoded, 'base64').toString('utf8'));
  assert.strictEqual(env.key_material, 'log_investment|buy_stock|tg:1:9|2026-12-19|BBRI|3000|1|300000|1');
  assert.strictEqual(r.hold_dup.chat_id, '1');
});

test('prepareStep: dokumen tidak tepercaya dan jual/tukar -> hold, bukan blokir', () => {
  const a = w.prepareStep({ i: { aksi: 'dividend', ticker: 'BBCA', jumlah: '1', dividen_per_lembar: '5', has_untrusted_doc: true, source_ref: 'test:a' }, raw: raw(sheetsFx()), nowMs: NOW });
  assert.strictEqual(a.route, 'hold'); assert.strictEqual(a.hold.action_type, 'log_investment'); assert.ok(a.preview.indexOf('dokumen') > 0);
  const b = w.prepareStep({ i: { aksi: 'sell_stock', ticker: 'BBCA', jumlah: '1', harga: '10000', source_ref: 'test:b' }, raw: raw(sheetsFx()), nowMs: NOW });
  assert.strictEqual(b.route, 'hold'); assert.strictEqual(b.hold.action_type, 'investment_sell'); assert.ok(b.hold.item.sig);
  assert.strictEqual(b.hold.item.req.tanggal, '2026-12-19');
});

test('prepareStep: input tidak valid -> respond invalid; sumber gagal -> error', () => {
  const a = w.prepareStep({ i: { aksi: 'buy_crypto', ticker: 'ETH', harga: 'abc', jumlah: '1' }, raw: raw(sheetsFx()), nowMs: NOW });
  assert.strictEqual(a.route, 'respond'); assert.strictEqual(a.result.status, 'invalid');
  assert.strictEqual(w.prepareStep({ i: { aksi: 'buy_crypto' }, raw: { error: { message: 'x' } }, nowMs: NOW }).result.status, 'error');
});

function pending(over) {
  const held = w.prepareStep({ i: { aksi: 'sell_crypto', ticker: 'ETH', jumlah: '0.5', harga: '2100', source_ref: 'test:p' }, raw: raw(sheetsFx()), nowMs: NOW }).hold;
  const row = Object.assign({ confirmation_id: '11111111-2222-3333-4444-555555555555', chat_id: '-1', action_type: 'investment_sell', status: 'awaiting', bound: true, expired: false,
    payload: { items: [held.item] }, payload_hash: 'h', items_hash: 'h' }, over || {});
  return { pending_row: row };
}
const CONF = '11111111-2222-3333-4444-555555555555';

test('prepareStep konfirmasi: ya -> execute dengan rencana sama; kunci berasal dari confirmation_id', () => {
  const r = w.prepareStep({ i: { confirmation_id: CONF, user_text: 'Ya', source_ref: 'test:q' }, raw: raw(sheetsFx()), pending: pending(), nowMs: NOW });
  assert.strictEqual(r.route, 'execute'); assert.strictEqual(r.plan.rows.length, 2);
  assert.strictEqual(JSON.parse(Buffer.from(r.encoded, 'base64').toString('utf8')).key_material, 'log_investment|confirmed|' + CONF);
});

test('prepareStep konfirmasi: batal, tidak jelas, kedaluwarsa, belum terkirim, hash beda, salah jenis', () => {
  const t = function (text, p) { return w.prepareStep({ i: { confirmation_id: CONF, user_text: text }, raw: raw(sheetsFx()), pending: p || pending(), nowMs: NOW }); };
  assert.strictEqual(t('batal').route, 'cancel');
  assert.strictEqual(t('hmm').result.status, 'needs_clarification');
  assert.strictEqual(t('ya', pending({ expired: true })).result.status, 'expired');
  assert.strictEqual(t('ya', pending({ bound: false })).result.status, 'invalid');
  assert.strictEqual(t('ya', pending({ items_hash: 'z' })).result.status, 'invalid');
  assert.strictEqual(t('ya', pending({ action_type: 'log_cashflow' })).result.status, 'invalid');
  assert.strictEqual(t('ya', pending({ status: 'cancelled' })).result.status, 'already_cancelled');
});

test('prepareStep konfirmasi: lot berubah sejak pratinjau -> stale / invalid; resume tetap lanjut', () => {
  const sh = sheetsFx(); sh['Crypto Beli'][1][7] = 0.2;
  const r = w.prepareStep({ i: { confirmation_id: CONF, user_text: 'ya' }, raw: raw(sh), pending: pending(), nowMs: NOW });
  assert.strictEqual(r.result.status, 'stale');
  const sh2 = sheetsFx(); sh2['Crypto Beli'][1][7] = 0; sh2['Crypto Beli'][2][7] = 0;
  assert.strictEqual(w.prepareStep({ i: { confirmation_id: CONF, user_text: 'ya' }, raw: raw(sh2), pending: pending(), nowMs: NOW }).result.status, 'invalid');
  const res = w.prepareStep({ i: { confirmation_id: CONF, user_text: 'ya' }, raw: raw(sh2), pending: pending({ status: 'executed' }), nowMs: NOW });
  assert.strictEqual(res.route, 'resume'); assert.strictEqual(res.plan, null);
});

test('decideRoute: baru, duplikat, sibuk, rekonsiliasi (semua/sebagian/tidak ada)', () => {
  const plan = { rows: [{ sheet: 'Crypto Jual', id: 'JUAL-002' }, { sheet: 'Crypto Beli', id: 'BELI-004' }] };
  const v = { plan: { rows: [{ sheet: 'Crypto Jual', id: 'JUAL-009' }] }, col_a: { 'Crypto Jual': ['h', 'JUAL-001'], 'Crypto Beli': ['h'] } };
  assert.strictEqual(w.decideRoute({ action_id: 'a', is_new: true }, v, NOW).route, 'write');
  assert.strictEqual(w.decideRoute({ action_id: 'a', is_new: false, status: 'succeeded' }, v, NOW).route, 'duplicate');
  assert.strictEqual(w.decideRoute({ action_id: 'a', is_new: false, status: 'pending', created_at: new Date(NOW - 10000).toISOString() }, v, NOW).route, 'busy');
  const rec = { action_id: 'a', is_new: false, status: 'pending', error: 'write_failed', payload: { plan: plan } };
  assert.strictEqual(w.decideRoute(rec, Object.assign({}, v, { col_a: { 'Crypto Jual': ['h', 'JUAL-002'], 'Crypto Beli': ['h', 'BELI-004'] } }), NOW).route, 'recovered');
  assert.strictEqual(w.decideRoute(rec, Object.assign({}, v, { col_a: { 'Crypto Jual': ['h', 'JUAL-002'], 'Crypto Beli': ['h'] } }), NOW).route, 'partial');
  const none = w.decideRoute(rec, v, NOW); assert.strictEqual(none.route, 'write'); assert.strictEqual(none.plan.rows[0].id, 'JUAL-002');
});

test('verifyRows: cocok, peringatan formula/tanggal teks, tidak cocok', () => {
  const plan = { rows: [{ sheet: 'Crypto Jual', id: 'JUAL-002', row: 85 }] };
  const okRow = ['JUAL-002', 46010, 'BELI-001', 'ETH', 0.4, 2100, 840, 800, 1, 40, 0.05, 16000, 640000];
  const a = w.verifyRows(plan, [{ values: [okRow] }]);
  assert.ok(a.ok); assert.strictEqual(a.baris[0].Tanggal_Jual, '2025-12-19'); assert.strictEqual(a.warn.length, 0);
  const b = w.verifyRows(plan, [{ values: [['JUAL-002', '2026-12-19', 'BELI-001', '', 0.4, 2100, 840, '', '', '', '', 16000, '']] }]);
  assert.ok(b.ok); assert.strictEqual(b.warn.length, 2);
  assert.strictEqual(w.verifyRows(plan, [{ values: [['JUAL-009']] }]).ok, false);
});

test('cashflowGuard: pola kuat diblokir, cashflow biasa lolos', () => {
  ['Dividen BBCA 1 lot cair', 'catat deviden masuk', 'beli ETH 0.1 koin', 'jual BBCA 2 lot', 'tukar ETH ke BTC', '3 lot saham', 'Catat pendapatan 5 lot beras'].forEach(function (t) { assert.ok(w.cashflowGuard(t).block, t); });
  ['Makan siang 45rb', 'beli kopi 20rb', 'bayar kursus saham 500rb', 'bensin motor', 'jual barang bekas 100rb', 'gaji bulan ini 5jt'].forEach(function (t) { assert.ok(!w.cashflowGuard(t).block, t); });
});

test('replyKind dan format rupiah', () => {
  assert.strictEqual(w.replyKind('Ya.'), 'agree'); assert.strictEqual(w.replyKind('  batal!! '), 'cancel'); assert.strictEqual(w.replyKind('ya tapi ubah'), 'unclear');
  assert.strictEqual(w.idr(61742282.05304916), 'Rp61.742.282'); assert.strictEqual(w.idr(-8404992.72), '-Rp8.404.993'); assert.strictEqual(w.idr(950), 'Rp950');
});

test('idrDec: desimal per lembar tidak dibulatkan', () => {
  assert.strictEqual(w.idrDec(12.5), 'Rp12,5'); assert.strictEqual(w.idrDec(1250), 'Rp1.250'); assert.strictEqual(w.idrDec(12.25), 'Rp12,25');
  const p = w.buildPlan({ aksi: 'dividend', ticker: 'BBCA', jumlah: '1', dividen_per_lembar: '12.5' }, sheetsFx(), ctx);
  assert.ok(p.label.indexOf('Rp12,5 per lembar = Rp1.250') > 0, p.label);
});

test('dupText memuat kalimat yang disepakati', () => {
  assert.ok(w.dupText(3, 'x').indexOf('Ini sama dengan catatan 3 menit lalu. Catat lagi sebagai transaksi baru? (ya/batal)') === 0);
});

// ---- CNO-010 (F-ALANA-100/102)
function rawFx(extra) {
  const s = sheetsFx();
  Object.keys(extra || {}).forEach(function (k) { s[k] = extra[k]; });
  return { valueRanges: Object.keys(s).map(function (k) { return { range: "'" + k + "'!A:J", values: s[k] }; }) };
}

test('F-100: dividen sama di jurnal (ticker+tanggal+lot) di luar 10 menit -> ditahan dengan kalimat Sudah tercatat', () => {
  const raw = rawFx({ 'Saham Dividen': [H, ['SDIV-001', 46000, 'BBCA', 20, 35, 70000], ['SDIV-002', 46375, 'BBCA', 20, 35, 70000]] });
  const d = w.prepareStep({ i: { aksi: 'dividend', ticker: 'BBCA', jumlah: '20', dividen_per_lembar: '35', tanggal: '2026-12-19', source_ref: 'test:a', user_text: 'dividen bbca' }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
  // 46375 = 2026-12-19
  assert.strictEqual(w.serialIso(46375), '2026-12-19');
  assert.strictEqual(d.route, 'hold');
  assert.ok(/^Sudah tercatat \(ID SDIV-002, Saham Dividen baris 3\)\. Catat lagi sebagai transaksi baru\? \(ya\/batal\)/.test(d.preview), d.preview);
});

test('F-100: tanggal atau lot berbeda tidak dianggap sama; buy dan sell ikut dicek', () => {
  const raw = rawFx({ 'Saham Dividen': [H, ['SDIV-002', 46375, 'BBCA', 20, 35, 70000]] });
  const d = w.prepareStep({ i: { aksi: 'dividend', ticker: 'BBCA', jumlah: '10', dividen_per_lembar: '35', tanggal: '2026-12-19', source_ref: 'test:b' }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
  assert.strictEqual(d.route, 'dup_check');
  const d2 = w.prepareStep({ i: { aksi: 'dividend', ticker: 'BBCA', jumlah: '20', dividen_per_lembar: '35', tanggal: '2026-12-18', source_ref: 'test:b2' }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
  assert.strictEqual(d2.route, 'dup_check');
  const raw3 = rawFx({ 'Saham Beli': [H, ['SBELI-001', 46375, 'BBCA', 9000, 3, 2700000, 0, 3, 'Open', 2700000]] });
  const d3 = w.prepareStep({ i: { aksi: 'buy_stock', ticker: 'BBCA', jumlah: '3', harga: '9000', tanggal: '2026-12-19', source_ref: 'test:b3' }, raw: raw3, pending: null, nowMs: NOW, execId: '1' });
  assert.strictEqual(d3.route, 'hold'); assert.ok(/Sudah tercatat \(ID SBELI-001, Saham Beli baris 2\)/.test(d3.preview));
  const raw4 = rawFx({ 'Saham Jual': [H, ['SJUAL-001', 46375, 'SBELI-001', 'BBCA', 1, 10000, 1000000, 900000, 0, 0, 0]] });
  const d4 = w.prepareStep({ i: { aksi: 'sell_stock', ticker: 'BBCA', jumlah: '1', harga: '10000', tanggal: '2026-12-19', source_ref: 'test:b4' }, raw: raw4, pending: null, nowMs: NOW, execId: '1' });
  assert.strictEqual(d4.route, 'hold'); assert.ok(/^Sudah tercatat \(ID SJUAL-001, Saham Jual baris 2\)/.test(d4.preview));
});

test('F-102: beli/jual koin dengan kata pake/tukar + koin lain -> invalid, arahkan ke swap_crypto', () => {
  const raw = rawFx({});
  ['beli btc pake eth', 'Beli BTC pakai ETH dari screenshot ETH_BTC', 'tukar eth ke btc'].forEach(function (u) {
    const d = w.prepareStep({ i: { aksi: 'buy_crypto', ticker: 'BTC', jumlah: '0.001', harga: '90000', source_ref: 'test:c', user_text: u }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
    assert.strictEqual(d.route, 'respond', u); assert.strictEqual(d.result.status, 'invalid');
    assert.ok(/swap_crypto/.test(d.result.pesan) && /koin_ke/.test(d.result.pesan));
  });
  ['beli btc 0.001 harga 90000', 'beli btc pakai dana', 'beli btc lagi, eth turun'].forEach(function (u) {
    const d = w.prepareStep({ i: { aksi: 'buy_crypto', ticker: 'BTC', jumlah: '0.001', harga: '90000', source_ref: 'test:c2', user_text: u }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
    assert.notStrictEqual(d.route, 'respond', u);
  });
});

test('F-102: swap dengan biaya di koin tujuan (biaya_ke) tampil di pratinjau dan catatan', () => {
  const p = w.buildPlan({ aksi: 'swap_crypto', ticker: 'ETH', jumlah: '0.1', harga: '2000', koin_ke: 'BTC', jumlah_ke: '0.0021', biaya_ke: '0.00001' }, sheetsFx(), ctx);
  assert.ok(p.valid, JSON.stringify(p.errors));
  assert.strictEqual(p.rows.length, 2);
  assert.ok(/biaya 0.00001 BTC sudah terpotong/.test(p.label));
  assert.ok(p.notes.some(function (n) { return /jumlah bersih/.test(n); }));
  assert.ok(/Beli 0.0021 BTC/.test(p.preview));
  const bad = w.buildPlan({ aksi: 'swap_crypto', ticker: 'ETH', jumlah: '0.1', harga: '2000', koin_ke: 'BTC', jumlah_ke: '0.0021', biaya_ke: '-1' }, sheetsFx(), ctx);
  assert.ok(!bad.valid);
});

// ---- CNO-011 (F-ALANA-103): hapus / koreksi
function fxJ() {
  const s = sheetsFx();
  s['Saham Jual'] = [H, ['SJUAL-001', 46020, 'SBELI-001', 'BBCA', 1, 10000, 1000000, 900000, 0, 0, 0]];
  s['Saham Dividen'] = [H, ['SDIV-001', 46375, 'BBCA', 20, 35, 70000]];
  return s;
}
test('F-103: hapus baris beli tanpa penjualan -> plan kosongkan A:F, sig, pratinjau HAPUS', () => {
  const p = w.buildPlan({ aksi: 'delete_entry', entry_id: 'sbeli-002' }, fxJ(), ctx);
  assert.ok(p.valid, JSON.stringify(p.errors)); assert.strictEqual(p.kind, 'investment_sell');
  assert.strictEqual(p.rows[0].op, 'delete'); assert.strictEqual(p.rows[0].row, 3);
  assert.strictEqual(p.rows[0].writes[0].range, "'Saham Beli'!A3:F3");
  assert.deepStrictEqual(p.rows[0].writes[0].values[0], ['', '', '', '', '', '']);
  assert.ok(/^HAPUS SBELI-002 \(Saham Beli baris 3\)/.test(p.preview) && /kolom rumus tidak disentuh/.test(p.preview));
});
test('F-103: hapus beli yang sudah terjual ditolak (kolom Terjual atau rujukan di Jual)', () => {
  const a = w.buildPlan({ aksi: 'delete_entry', entry_id: 'SBELI-001' }, fxJ(), ctx);
  assert.ok(!a.valid && /sudah punya penjualan \(SJUAL-001\)/.test(a.errors[0]) && /Hapus dulu penjualannya/.test(a.errors[0]), a.errors[0]);
  const b = w.buildPlan({ aksi: 'correct_entry', entry_id: 'SBELI-001', perubahan: "{'harga':'1'}" }, fxJ(), ctx);
  assert.ok(!b.valid && /sudah punya penjualan/.test(b.errors[0]));
  const c = w.buildPlan({ aksi: 'delete_entry', entry_id: 'BELI-001' }, fxJ(), ctx);
  assert.ok(!c.valid, 'crypto lot Partial juga ditolak');
});
test('F-103: hapus baris jual -> kosongkan A:C dan E:G, catatan lot kembali', () => {
  const p = w.buildPlan({ aksi: 'delete_entry', entry_id: 'SJUAL-001' }, fxJ(), ctx);
  assert.ok(p.valid); assert.strictEqual(p.rows[0].writes.length, 2);
  assert.strictEqual(p.rows[0].writes[0].range, "'Saham Jual'!A2:C2"); assert.strictEqual(p.rows[0].writes[1].range, "'Saham Jual'!E2:G2");
  assert.ok(/kembali otomatis/.test(p.preview) && /SBELI-001/.test(p.preview));
  const sc = fxJ(); sc['Crypto Jual'] = [H, ['JUAL-001', 46020, 'BELI-001', 'ETH', 0.1, 2100, 210, 0, 0, 0, 0, 16000, 0]];
  const pc = w.buildPlan({ aksi: 'delete_entry', entry_id: 'JUAL-001' }, sc, ctx);
  assert.strictEqual(pc.rows[0].writes.length, 3); assert.strictEqual(pc.rows[0].writes[2].range, "'Crypto Jual'!L2:L2");
});
test('F-103: cari tanpa ID: ticker+jenis+jumlah; ambigu mencantumkan ID; tidak ada', () => {
  const ok = w.buildPlan({ aksi: 'delete_entry', ticker: 'BBCA', jenis_entri: 'beli', jumlah: '2' }, fxJ(), ctx);
  assert.ok(ok.valid && ok.rows[0].id === 'SBELI-002');
  const amb = w.buildPlan({ aksi: 'delete_entry', ticker: 'BBCA', jenis_entri: 'beli' }, fxJ(), ctx);
  assert.ok(!amb.valid && /SBELI-001/.test(amb.errors[0]) && /SBELI-002/.test(amb.errors[0]) && /Sebut ID/.test(amb.errors[0]));
  assert.ok(!w.buildPlan({ aksi: 'delete_entry', ticker: 'ZZZZ' }, fxJ(), ctx).valid);
  assert.ok(!w.buildPlan({ aksi: 'delete_entry' }, fxJ(), ctx).valid);
  assert.ok(!w.buildPlan({ aksi: 'delete_entry', entry_id: 'XYZ-1' }, fxJ(), ctx).valid);
  assert.ok(!w.buildPlan({ aksi: 'delete_entry', entry_id: 'SBELI-099' }, fxJ(), ctx).valid);
});
test('F-103: koreksi beli saham: jumlah 22 lot menghitung ulang total; pratinjau sebelum -> sesudah', () => {
  const p = w.buildPlan({ aksi: 'correct_entry', entry_id: 'SBELI-002', perubahan: "{'jumlah':'22'}" }, fxJ(), ctx);
  assert.ok(p.valid, JSON.stringify(p.errors));
  assert.deepStrictEqual(p.rows[0].writes[0].values[0], ['SBELI-002', '2026-01-02'.length ? w.serialIso(46020) : '', 'BBCA', 9500, 22, 20900000]);
  assert.ok(/jumlah 2 \u2192 22|jumlah 2 .* 22/.test(p.label) && /total 1900000 .* 20900000/.test(p.label));
  assert.ok(!w.buildPlan({ aksi: 'correct_entry', entry_id: 'SBELI-002', perubahan: "{'jumlah':'2.5'}" }, fxJ(), ctx).valid);
  assert.ok(!w.buildPlan({ aksi: 'correct_entry', entry_id: 'SBELI-002', perubahan: "{'jumlah':'2'}" }, fxJ(), ctx).valid, 'tanpa perubahan');
  assert.ok(!w.buildPlan({ aksi: 'correct_entry', entry_id: 'SBELI-002', perubahan: "{'sisa':'2'}" }, fxJ(), ctx).valid);
  assert.ok(!w.buildPlan({ aksi: 'correct_entry', entry_id: 'SBELI-002', perubahan: 'bukan json' }, fxJ(), ctx).valid);
});
test('F-103: koreksi dividen dan jual (harga -> total dihitung ulang)', () => {
  const d = w.buildPlan({ aksi: 'correct_entry', entry_id: 'SDIV-001', perubahan: '{"dividen_per_lembar":"40"}' }, fxJ(), ctx);
  assert.ok(d.valid); assert.strictEqual(d.rows[0].writes[0].range, "'Saham Dividen'!A2:E2"); assert.strictEqual(d.rows[0].writes[0].values[0][4], 40);
  const j = w.buildPlan({ aksi: 'correct_entry', entry_id: 'SJUAL-001', perubahan: '{"harga":"11000"}' }, fxJ(), ctx);
  assert.ok(j.valid); assert.deepStrictEqual(j.rows[0].writes[1].values[0], [1, 11000, 1100000]);
  assert.ok(!w.buildPlan({ aksi: 'correct_entry', entry_id: 'SJUAL-001', perubahan: '{"jumlah":"2"}' }, fxJ(), ctx).valid);
});
test('F-103: kalimat owner persis dengan aksi jual -> invalid, arahkan ke delete/correct (bukan jual)', () => {
  const raw = rawFx({ 'Saham Jual': fxJ()['Saham Jual'], 'Saham Dividen': fxJ()['Saham Dividen'] });
  ['bbri harusnya 22 lot, 1 lot yang dicatat kemarin itu hapus aja ya', 'koreksi pembelian bbca', 'salah catat tadi', 'ganti jadi 22 lot'].forEach(function (u) {
    ['sell_stock', 'buy_stock', 'dividend', 'swap_crypto', 'sell_crypto', 'buy_crypto'].forEach(function (a) {
      const d = w.prepareStep({ i: { aksi: a, ticker: 'BBCA', jumlah: '1', harga: '3000', source_ref: 'test:x', user_text: u }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
      assert.strictEqual(d.route, 'respond', a + ' ' + u); assert.strictEqual(d.result.status, 'invalid');
      assert.ok(/delete_entry/.test(d.result.pesan) && /JANGAN menjual atau membeli/.test(d.result.pesan));
    });
  });
  const ok = w.prepareStep({ i: { aksi: 'buy_stock', ticker: 'BBCA', jumlah: '1', harga: '3000', source_ref: 'test:y', user_text: 'beli bbca 1 lot' }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
  assert.notStrictEqual(ok.route, 'respond');
});
test('F-103: prepareStep delete/correct selalu ditahan (hold investment_sell); tidak cocok -> invalid', () => {
  const raw = rawFx({ 'Saham Jual': fxJ()['Saham Jual'], 'Saham Dividen': fxJ()['Saham Dividen'] });
  const d = w.prepareStep({ i: { aksi: 'delete_entry', entry_id: 'SBELI-002', source_ref: 'test:d', user_text: 'hapus sbeli-002' }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
  assert.strictEqual(d.route, 'hold'); assert.strictEqual(d.hold.action_type, 'investment_sell');
  assert.ok(/^HAPUS SBELI-002/.test(d.preview)); assert.strictEqual(d.hold.item.req.entry_id, 'SBELI-002');
  const e = w.prepareStep({ i: { aksi: 'delete_entry', entry_id: 'SBELI-001', source_ref: 'test:e', user_text: 'hapus' }, raw: raw, pending: null, nowMs: NOW, execId: '1' });
  assert.strictEqual(e.route, 'respond'); assert.ok(/sudah punya penjualan/.test(e.result.pesan));
});
test('F-103: verifyRows delete (blank) dan correct (nilai baru), decideRoute rekonsiliasi modify = tulis ulang', () => {
  const p = w.buildPlan({ aksi: 'delete_entry', entry_id: 'SBELI-002' }, fxJ(), ctx);
  assert.ok(w.verifyRows(p, [{ values: undefined }]).ok);
  assert.ok(!w.verifyRows(p, [{ values: [['SBELI-002', 46020]] }]).ok);
  const c = w.buildPlan({ aksi: 'correct_entry', entry_id: 'SBELI-002', perubahan: "{'harga':'9600'}" }, fxJ(), ctx);
  const rowOk = ['SBELI-002', 46020, 'BBCA', 9600, 2, 1920000, 0, 2, 'Open', 1920000];
  assert.ok(w.verifyRows(c, [{ values: [rowOk] }]).ok);
  const rowBad = rowOk.slice(); rowBad[3] = 9500;
  assert.ok(!w.verifyRows(c, [{ values: [rowBad] }]).ok);
  const dr = w.decideRoute({ action_id: 'a', is_new: false, status: 'pending', error: 'x', payload: { plan: p } }, { plan: p, col_a: {} }, Date.now());
  assert.strictEqual(dr.route, 'write');
});

console.log(passed + ' tests passed');
