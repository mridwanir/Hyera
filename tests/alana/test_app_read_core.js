'use strict';
// Uji unit proyeksi Hyera App Read (CORE-APPREAD-01). Fixture sintetis (ticker DEMO*, angka fiktif); tanpa data nyata.
const assert = require('assert');
const crypto = require('crypto');
const core = require('./app_read_core');

let passed = 0;
function test(name, fn) { fn(); passed += 1; console.log('PASS ' + name); }

const NOW = Date.parse('2026-12-19T10:00:00Z');
const ctx = { nowMs: NOW, hashFn: function (s) { return crypto.createHash('sha256').update(s).digest('hex'); } };
const RID = '11111111-2222-3333-4444-555555555555';
const REF1 = 'aaaaaaaa-0000-4000-8000-000000000001';
const REF2 = 'aaaaaaaa-0000-4000-8000-000000000002';
const REF3 = 'aaaaaaaa-0000-4000-8000-000000000003';

function req(op, params) {
  const r = core.validateRequest({ op: op, params: params, request_id: RID }, { todayIso: '2026-12-19', execMode: 'production' });
  assert.ok(r.ok, JSON.stringify(r));
  return r;
}

// ---- format angka ----
test('idrMoney: bulat half-up, nol tanpa tanda minus, null bila bukan angka', () => {
  assert.deepStrictEqual(core.idrMoney(1234.5), { amount: '1235', currency: 'IDR', scale: 0 });
  assert.strictEqual(core.idrMoney(-0.2).amount, '0');
  assert.strictEqual(core.idrMoney(-150).amount, '-150');
  assert.strictEqual(core.idrMoney(null), null);
  assert.strictEqual(core.idrMoney('12'), null);
});
test('usdMoney: 2 desimal, -0.00 menjadi 0.00', () => {
  assert.deepStrictEqual(core.usdMoney(12.3), { amount: '12.30', currency: 'USD', scale: 2 });
  assert.strictEqual(core.usdMoney(-0.001).amount, '0.00');
});
test('qtyStr: 8 desimal tanpa noise, lot bulat, nol aktual "0"', () => {
  assert.strictEqual(core.qtyStr(0.30000000000000004), '0.3');
  assert.strictEqual(core.qtyStr(0.12345678), '0.12345678');
  assert.strictEqual(core.qtyStr(10), '10');
  assert.strictEqual(core.qtyStr(0), '0');
  assert.strictEqual(core.qtyStr(-0), '0');
  assert.strictEqual(core.qtyStr(null), null);
});
test('pctStr: pecahan sheet menjadi persen 2 desimal', () => {
  assert.strictEqual(core.pctStr(-0.05), '-5.00');
  assert.strictEqual(core.pctStr(0.0523), '5.23');
  assert.strictEqual(core.pctStr(0), '0.00');
  assert.strictEqual(core.pctStr(-0.00001), '0.00');
  assert.strictEqual(core.pctStr(undefined), null);
});

// ---- periode & kesegaran ----
test('periodRange: bulan ini, bulan lalu, lintas tahun, Februari kabisat', () => {
  assert.deepStrictEqual(core.periodRange('this_month', '2026-12-19'), { from: '2026-12-01', to: '2026-12-31' });
  assert.deepStrictEqual(core.periodRange('last_month', '2026-12-19'), { from: '2026-11-01', to: '2026-11-30' });
  assert.deepStrictEqual(core.periodRange('last_month', '2027-01-05'), { from: '2026-12-01', to: '2026-12-31' });
  assert.deepStrictEqual(core.periodRange('this_month', '2028-02-10'), { from: '2028-02-01', to: '2028-02-29' });
});
test('wibToday: lewat tengah malam WIB sebelum UTC', () => {
  assert.strictEqual(core.wibToday(Date.parse('2026-12-18T18:30:00Z')), '2026-12-19');
});
test('freshness: kripto > 60 menit stale, kurs > 24 jam stale, saham > 1 hari bursa stale, tanpa waktu unknown', () => {
  const t = (iso) => Date.parse(iso);
  const now = t('2026-12-16T10:00:00Z'); // Rabu
  assert.strictEqual(core.freshnessOf({ need_crypto: true, crypto_prices: '2026-12-16T09:30:00Z' }, now), 'fresh');
  assert.strictEqual(core.freshnessOf({ need_crypto: true, crypto_prices: '2026-12-16T08:30:00Z' }, now), 'stale');
  assert.strictEqual(core.freshnessOf({ need_fx: true, fx: '2026-12-15T11:00:00Z' }, now), 'fresh');
  assert.strictEqual(core.freshnessOf({ need_fx: true, fx: '2026-12-15T09:00:00Z' }, now), 'stale');
  assert.strictEqual(core.freshnessOf({ need_stock: true, stock_prices: '2026-12-15T10:00:00Z' }, now), 'fresh');
  assert.strictEqual(core.freshnessOf({ need_stock: true, stock_prices: '2026-12-14T10:00:00Z' }, now), 'stale');
  assert.strictEqual(core.freshnessOf({ need_stock: true, stock_prices: null }, now), 'unknown');
  assert.strictEqual(core.freshnessOf({ need_crypto: true, need_fx: true, crypto_prices: '2026-12-16T09:55:00Z', fx: null }, now), 'unknown');
  // akhir pekan: harga Jumat masih segar pada hari Senin pagi (1 hari bursa)
  assert.strictEqual(core.freshnessOf({ need_stock: true, stock_prices: '2026-12-18T10:00:00Z' }, t('2026-12-21T01:00:00Z')), 'fresh');
});

// ---- verifikasi HMAC ----
const SECRET = 'x'.repeat(40);
function sign(ts, raw, secret) { return 'v1=' + crypto.createHmac('sha256', secret || SECRET).update(ts + '.').update(raw).digest('hex'); }
test('verifySignature: sah, tanda tangan salah, kedaluwarsa, timestamp rusak, secret pendek, badan kosong/besar', () => {
  const raw = Buffer.from(JSON.stringify({ op: 'finance.portfolio', params: {}, request_id: RID }));
  const now = 1797700000;
  const ok = core.verifySignature(raw, { 'x-hyera-timestamp': String(now), 'x-hyera-signature': sign(String(now), raw) }, SECRET, now, crypto);
  assert.deepStrictEqual(ok, { ok: true, reason: null });
  assert.strictEqual(core.verifySignature(raw, { 'x-hyera-timestamp': String(now), 'x-hyera-signature': sign(String(now), raw, 'y'.repeat(40)) }, SECRET, now, crypto).reason, 'bad_signature');
  assert.strictEqual(core.verifySignature(raw, { 'x-hyera-timestamp': String(now), 'x-hyera-signature': 'v1=' }, SECRET, now, crypto).reason, 'bad_signature');
  assert.strictEqual(core.verifySignature(raw, { 'x-hyera-timestamp': String(now - 301), 'x-hyera-signature': sign(String(now - 301), raw) }, SECRET, now, crypto).reason, 'stale_timestamp');
  assert.strictEqual(core.verifySignature(raw, { 'x-hyera-timestamp': String(now + 301), 'x-hyera-signature': sign(String(now + 301), raw) }, SECRET, now, crypto).reason, 'stale_timestamp');
  assert.strictEqual(core.verifySignature(raw, { 'x-hyera-timestamp': String(now - 300), 'x-hyera-signature': sign(String(now - 300), raw) }, SECRET, now, crypto).ok, true);
  assert.strictEqual(core.verifySignature(raw, { 'x-hyera-timestamp': 'abc', 'x-hyera-signature': 'v1=00' }, SECRET, now, crypto).reason, 'bad_timestamp');
  assert.strictEqual(core.verifySignature(raw, { 'x-hyera-timestamp': String(now), 'x-hyera-signature': sign(String(now), raw) }, 'pendek', now, crypto).reason, 'secret_missing');
  assert.strictEqual(core.verifySignature(Buffer.alloc(0), { 'x-hyera-timestamp': String(now), 'x-hyera-signature': 'v1=00' }, SECRET, now, crypto).reason, 'bad_body_size');
  assert.strictEqual(core.verifySignature(Buffer.alloc(9000, 97), { 'x-hyera-timestamp': String(now), 'x-hyera-signature': 'v1=00' }, SECRET, now, crypto).reason, 'bad_body_size');
  // badan diubah setelah ditandatangani
  const tampered = Buffer.from(JSON.stringify({ op: 'finance.summary', params: { period: 'this_month' }, request_id: RID }));
  assert.strictEqual(core.verifySignature(tampered, { 'x-hyera-timestamp': String(now), 'x-hyera-signature': sign(String(now), raw) }, SECRET, now, crypto).reason, 'bad_signature');
});

// ---- validasi permintaan ----
test('validateRequest: tiap op sah dengan nilai bawaan', () => {
  const s = req('finance.summary', { period: 'last_month' });
  assert.strictEqual(s.route, 'cashflow'); assert.strictEqual(s.date_from, '2026-11-01'); assert.strictEqual(s.date_to, '2026-11-30'); assert.strictEqual(s.sheet_name, 'Transactions');
  const t = req('finance.transactions', { period: 'this_month' });
  assert.deepStrictEqual(t.params, { period: 'this_month', offset: 0, limit: 30 });
  assert.strictEqual(req('finance.transaction', { ref: REF1.toUpperCase() }).params.ref, REF1);
  assert.strictEqual(req('finance.portfolio', {}).route, 'portfolio');
  assert.strictEqual(req('finance.portfolio', undefined).route, 'portfolio');
});
test('validateRequest: op/params salah -> invalid_request', () => {
  const v = (b) => core.validateRequest(b, { todayIso: '2026-12-19', execMode: 'production' });
  const code = (r) => { assert.strictEqual(r.ok, false); assert.strictEqual(r.route, 'invalid'); return r.error.code; };
  assert.strictEqual(code(v({ op: 'finance.hapus', params: {}, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.summary', params: { period: 'next_year' }, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.summary', params: {}, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.summary', params: { period: 'this_month', x: 1 }, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.transactions', params: { period: 'this_month', limit: 101 }, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.transactions', params: { period: 'this_month', limit: 0 }, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.transactions', params: { period: 'this_month', offset: -1 }, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.transactions', params: { period: 'this_month', offset: '1' }, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.transaction', params: { ref: 'bukan-uuid' }, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.portfolio', params: { x: 1 }, request_id: RID })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.portfolio', params: {}, request_id: 'x' })), 'invalid_request');
  assert.strictEqual(code(v({ op: 'finance.portfolio', params: {}, request_id: RID, extra: 1 })), 'invalid_request');
  assert.strictEqual(code(v(null)), 'invalid_request');
  assert.strictEqual(code(v([])), 'invalid_request');
});
test('validateRequest: _sheet uji hanya di luar produksi', () => {
  const b = { op: 'finance.summary', params: { period: 'this_month', _sheet: 'Transactions_test' }, request_id: RID };
  assert.strictEqual(core.validateRequest(b, { todayIso: '2026-12-19', execMode: 'manual' }).sheet_name, 'Transactions_test');
  assert.strictEqual(core.validateRequest(b, { todayIso: '2026-12-19', execMode: 'production' }).ok, false);
});

// ---- cashflow ----
function cf(rows, over) {
  const inc = rows.filter((r) => r.tipe === 'income').reduce((a, r) => a + r.nominal, 0);
  const exp = rows.filter((r) => r.tipe === 'expense').reduce((a, r) => a + r.nominal, 0);
  return Object.assign({ status: 'ok', jumlah_transaksi: rows.length, export_raw: { jumlah: rows.length, terpotong: false, total_expense: exp, total_income: inc, rows: rows } }, over || {});
}
const ROWS = [
  { tanggal: '2026-12-02', tipe: 'expense', kategori: 'Makan', akun: 'Dompet', keterangan: 'DEMO makan siang', nominal: 25000, ref: REF1, row_number: 2 },
  { tanggal: '2026-12-05', tipe: 'income', kategori: 'Gaji', akun: 'Bank', keterangan: 'DEMO gaji', nominal: 1000000, ref: REF2, row_number: 3 },
  { tanggal: '2026-12-05', tipe: 'expense', kategori: 'Makan', akun: 'Dompet', keterangan: 'DEMO kopi', nominal: 18500, ref: REF3, row_number: 4 }
];
test('summary ok: income/expense/net bertanda, by_category, count, amplop lengkap', () => {
  const r = core.project(req('finance.summary', { period: 'this_month' }), { cashflow: cf(ROWS) }, ctx);
  const e = r.envelope;
  assert.strictEqual(r.http_status, 200);
  assert.strictEqual(e.schema_version, 'finance.summary/1');
  assert.strictEqual(e.status, 'ok'); assert.strictEqual(e.freshness, 'fresh'); assert.strictEqual(e.safe_error, null);
  assert.deepStrictEqual(e.partial_reasons, []);
  assert.strictEqual(e.generated_at, '2026-12-19T10:00:00.000Z');
  assert.strictEqual(e.source_as_of.cashflow, '2026-12-19T10:00:00.000Z');
  assert.match(e.revision, /^[0-9a-f]{16}$/);
  assert.deepStrictEqual(e.payload.period, { from: '2026-12-01', to: '2026-12-31' });
  assert.deepStrictEqual(e.payload.income, { amount: '1000000', currency: 'IDR', scale: 0 });
  assert.strictEqual(e.payload.expense.amount, '43500');
  assert.strictEqual(e.payload.net.amount, '956500');
  assert.strictEqual(e.payload.transaction_count, 3);
  assert.deepStrictEqual(e.payload.by_category.map((c) => c.name), ['Gaji', 'Makan']);
  assert.strictEqual(e.payload.by_category[1].income.amount, '0'); // nol aktual, bukan null
  assert.strictEqual(e.payload.by_category[1].expense.amount, '43500');
});
test('summary: net negatif bertanda; revision stabil untuk isi sama dan berubah bila isi berubah', () => {
  const a = core.project(req('finance.summary', { period: 'this_month' }), { cashflow: cf([ROWS[0]]) }, ctx).envelope;
  assert.strictEqual(a.payload.net.amount, '-25000');
  const a2 = core.project(req('finance.summary', { period: 'this_month' }), { cashflow: cf([ROWS[0]]) }, ctx).envelope;
  assert.strictEqual(a.revision, a2.revision);
  const b = core.project(req('finance.summary', { period: 'this_month' }), { cashflow: cf([Object.assign({}, ROWS[0], { nominal: 25001 })]) }, ctx).envelope;
  assert.notStrictEqual(a.revision, b.revision);
});
test('summary empty: data lengkap tanpa transaksi = empty dengan nol "0"', () => {
  const e = core.project(req('finance.summary', { period: 'last_month' }), { cashflow: cf([]) }, ctx).envelope;
  assert.strictEqual(e.status, 'empty');
  assert.strictEqual(e.payload.income.amount, '0'); assert.strictEqual(e.payload.net.amount, '0'); assert.strictEqual(e.payload.transaction_count, 0);
});
test('summary partial: baris dilewati sumber -> partial rows_skipped', () => {
  const e = core.project(req('finance.summary', { period: 'this_month' }), { cashflow: cf(ROWS, { status: 'partial' }) }, ctx).envelope;
  assert.strictEqual(e.status, 'partial'); assert.deepStrictEqual(e.partial_reasons, ['rows_skipped']);
});
test('cashflow error/empty_source/invalid/kosong/ekspor hilang -> error tanpa angka', () => {
  ['error', 'empty_source'].forEach((st) => {
    const e = core.project(req('finance.summary', { period: 'this_month' }), { cashflow: { status: st, pesan: 'Rp999 JANGAN bocor' } }, ctx).envelope;
    assert.strictEqual(e.status, 'error'); assert.strictEqual(e.payload, null); assert.strictEqual(e.revision, '');
    assert.strictEqual(e.safe_error.code, 'read_unavailable');
    assert.ok(!/[0-9]/.test(e.safe_error.message));
    assert.ok(!JSON.stringify(e).includes('999'));
  });
  assert.strictEqual(core.project(req('finance.summary', { period: 'this_month' }), { cashflow: { status: 'invalid' } }, ctx).envelope.safe_error.code, 'invalid_request');
  assert.strictEqual(core.project(req('finance.summary', { period: 'this_month' }), { cashflow: null }, ctx).envelope.status, 'error');
  assert.strictEqual(core.project(req('finance.summary', { period: 'this_month' }), { cashflow: { error: { message: 'x' } } }, ctx).envelope.status, 'error');
  assert.strictEqual(core.project(req('finance.summary', { period: 'this_month' }), { cashflow: { status: 'ok' } }, ctx).envelope.status, 'error');
});
test('transactions (addendum SUP-02): urutan stabil tanggal turun lalu ref; halaman 1/2/terakhir; limit dihormati; revision sama antarhalaman', () => {
  const many = [];
  for (let i = 1; i <= 7; i++) many.push({ tanggal: ['2026-12-05', '2026-12-05', '2026-12-05', '2026-12-03', '2026-12-02', '2026-12-01', '2026-12-01'][i - 1], tipe: 'expense', kategori: 'K', akun: 'A', keterangan: 'DEMO ' + i, nominal: 1000 * i, ref: 'aaaaaaaa-0000-4000-8000-00000000000' + (8 - i), row_number: i + 1 });
  const page = (off, lim, rows) => core.project(req('finance.transactions', { period: 'this_month', offset: off, limit: lim }), { cashflow: cf(rows || many) }, ctx).envelope;
  const p1 = page(0, 3); const p2 = page(3, 3); const p3 = page(6, 3);
  assert.strictEqual(p1.payload.items.length, 3); assert.strictEqual(p2.payload.items.length, 3); assert.strictEqual(p3.payload.items.length, 1);
  assert.strictEqual(p1.payload.next_offset, 3); assert.strictEqual(p2.payload.next_offset, 6); assert.strictEqual(p3.payload.next_offset, null);
  const all = p1.payload.items.concat(p2.payload.items, p3.payload.items);
  assert.deepStrictEqual(all.map((i) => i.date), ['2026-12-05', '2026-12-05', '2026-12-05', '2026-12-03', '2026-12-02', '2026-12-01', '2026-12-01']);
  assert.deepStrictEqual(all.map((i) => i.date), all.map((i) => i.date).slice().sort().reverse());
  const same = all.filter((i) => i.date === '2026-12-05').map((i) => i.ref);
  assert.deepStrictEqual(same, same.slice().sort()); // ref naik dalam tanggal yang sama
  assert.strictEqual(new Set(all.map((i) => i.ref)).size, 7); // tanpa duplikat/lompat antarhalaman
  assert.strictEqual(p1.revision, p2.revision); assert.strictEqual(p2.revision, p3.revision);
  assert.deepStrictEqual(Object.keys(p1.payload).sort(), ['items', 'next_offset', 'period', 'total']);
  // limit 1 dan limit besar dihormati; offset di luar jangkauan -> kosong, next null
  assert.strictEqual(page(0, 1).payload.items.length, 1); assert.strictEqual(page(0, 100).payload.items.length, 7); assert.strictEqual(page(0, 100).payload.next_offset, null);
  assert.deepStrictEqual(page(50, 10).payload.items, []);
  // urutan sama antar panggilan (stabil) walau baris sumber diacak
  const shuffled = many.slice().reverse();
  assert.deepStrictEqual(page(0, 100, shuffled).payload.items.map((i) => i.ref), page(0, 100).payload.items.map((i) => i.ref));
  assert.strictEqual(page(0, 3, shuffled).revision, p1.revision);
  // revision berubah: transaksi baru, transaksi dikoreksi (nominal/kategori), transaksi dihapus; sama bila fixture sama
  const added = many.concat([{ tanggal: '2026-12-06', tipe: 'expense', kategori: 'K', akun: 'A', keterangan: 'baru', nominal: 5, ref: 'cccccccc-0000-4000-8000-000000000001', row_number: 9 }]);
  assert.notStrictEqual(page(0, 3, added).revision, p1.revision);
  const fixed = many.map((r, i) => (i === 0 ? Object.assign({}, r, { nominal: r.nominal + 1 }) : r));
  assert.notStrictEqual(page(0, 3, fixed).revision, p1.revision);
  const recat = many.map((r, i) => (i === 6 ? Object.assign({}, r, { kategori: 'Z' }) : r));
  assert.notStrictEqual(page(0, 3, recat).revision, p1.revision); // koreksi di baris yang tidak ada di halaman 1 pun mengubah revision
  assert.notStrictEqual(page(0, 3, many.slice(1)).revision, p1.revision);
  assert.strictEqual(page(0, 3, many.map((r) => Object.assign({}, r))).revision, p1.revision);
});
test('transactions: ref hilang -> partial ref_missing; kosong -> empty', () => {
  const e = core.project(req('finance.transactions', { period: 'this_month' }), { cashflow: cf([Object.assign({}, ROWS[0], { ref: null })]) }, ctx).envelope;
  assert.strictEqual(e.status, 'partial'); assert.deepStrictEqual(e.partial_reasons, ['ref_missing']); assert.strictEqual(e.payload.items[0].ref, null);
  assert.strictEqual(core.project(req('finance.transactions', { period: 'this_month' }), { cashflow: cf([]) }, ctx).envelope.status, 'empty');
});
test('transaction: ketemu = item; tidak ada = 404 not_found tanpa angka', () => {
  const ok = core.project(req('finance.transaction', { ref: REF2 }), { cashflow: cf(ROWS) }, ctx);
  assert.strictEqual(ok.http_status, 200); assert.strictEqual(ok.envelope.payload.description, 'DEMO gaji'); assert.strictEqual(ok.envelope.payload.amount.amount, '1000000');
  const nf = core.project(req('finance.transaction', { ref: 'bbbbbbbb-0000-4000-8000-000000000009' }), { cashflow: cf(ROWS) }, ctx);
  assert.strictEqual(nf.http_status, 404); assert.strictEqual(nf.envelope.status, 'error'); assert.strictEqual(nf.envelope.safe_error.code, 'not_found');
});
test('project: permintaan tidak valid -> 200 amplop error invalid_request', () => {
  const r = core.project(core.validateRequest({ op: 'finance.summary', params: { period: 'x' }, request_id: RID }, { todayIso: '2026-12-19', execMode: 'production' }), {}, ctx);
  assert.strictEqual(r.http_status, 200); assert.strictEqual(r.envelope.status, 'error'); assert.strictEqual(r.envelope.safe_error.code, 'invalid_request');
  assert.strictEqual(core.project(null, {}, ctx).envelope.safe_error.code, 'invalid_request');
});

// ---- portofolio ----
function metr(label, s, c, t) { return { metrik: label, saham: s, crypto: c, total: t }; }
function summary(over) {
  return Object.assign({
    status: 'ok', mode: 'summary',
    ringkasan: [
      metr('Modal aktif', 1000000, 2000000, 3000000), metr('Nilai sekarang', 1100000, 2400000, 3500000),
      metr('Untung/rugi belum terealisasi', 100000, 400000, 500000), metr('Untung/rugi terealisasi', 50000, 30000, 80000),
      metr('Dividen', 20000, 0, 20000), metr('Total hasil', 170000, 430000, 600000), { metrik: 'Kurs USD/IDR', saham: 16000 }
    ],
    kurs_usd_idr: 16000,
    crypto: [
      { ticker: 'DEMOA', sisa_koin: 0.30000000000000004, modal_aktif_usd: 100, avg_buy_usd: 50, harga_usd: 80, nilai_usd: 160, pnl_usd: 60, nilai_idr: 1280000, pnl_persen: 0.6 },
      { ticker: 'DEMOB', sisa_koin: 5, modal_aktif_usd: 25, avg_buy_usd: 5, harga_usd: 40, nilai_usd: 70, pnl_usd: 45, nilai_idr: 1120000, pnl_persen: 1.8 }
    ],
    saham: [{ ticker: 'DEMOS', sisa_lot: 10, modal_aktif_idr: 1000000, avg_buy_idr: 1000, harga_idr: 1100, nilai_idr: 1100000, pnl_idr: 100000, pnl_persen: 0.1 }]
  }, over || {});
}
const DIV = { status: 'ok', mode: 'dividends', jumlah: 1, total_idr: 20000, per_ticker: [{ ticker: 'DEMOS', total_idr: 20000 }], transaksi: [{ id: 'SDIV-001', tanggal: '2026-11-10', ticker: 'DEMOS', lot: 10, per_lembar: 20, total: 20000 }] };
const RLZ = { status: 'ok', mode: 'realized', per_ticker: [], jumlah_penjualan: 2, total_terealisasi_sheet: { saham_idr: 50000, crypto_idr: 30000, total_idr: 80000 },
  transaksi: [{ jenis: 'saham', id: 'SJUAL-001', tanggal: '2026-10-01', ticker: 'DEMOS', jumlah: 5, pnl: 50000 }, { jenis: 'crypto', id: 'JUAL-001', tanggal: '2026-10-05', ticker: 'DEMOA', jumlah: 0.1, pnl: 20, pnl_idr: 30000 }] };

test('portfolio ok: angka sheet apa adanya, Money/qty/persen sesuai format, coverage penuh', () => {
  const r = core.project(req('finance.portfolio', {}), { summary: summary(), dividends: DIV, realized: RLZ }, ctx);
  const e = r.envelope; const p = e.payload;
  assert.strictEqual(e.schema_version, 'finance.portfolio/1');
  assert.strictEqual(e.status, 'ok'); assert.deepStrictEqual(e.partial_reasons, []);
  assert.strictEqual(e.freshness, 'unknown'); // sheet tanpa waktu harga/kurs
  assert.deepStrictEqual(e.source_as_of.prices, null);
  assert.deepStrictEqual(p.coverage, { total_positions: 3, valued_positions: 3, measured: false });
  assert.strictEqual(p.overview.total.value_now.amount, '3500000');
  assert.strictEqual(p.overview.stocks.cost_active.amount, '1000000');
  assert.strictEqual(p.overview.crypto.total_return.amount, '430000');
  assert.strictEqual(p.overview.total.total_return.amount, '600000');
  assert.deepStrictEqual(p.fx, { pair: 'USD/IDR', rate: '16000', as_of: null });
  assert.strictEqual(p.crypto[0].quantity, '0.3');
  assert.deepStrictEqual(p.crypto[0].avg_price_usd, { amount: '50.00', currency: 'USD', scale: 2 });
  assert.strictEqual(p.crypto[0].pnl_pct, '60.00');
  assert.strictEqual(p.stocks[0].lots, '10'); assert.strictEqual(p.stocks[0].pnl_pct, '10.00'); assert.strictEqual(p.stocks[0].price.amount, '1100');
  assert.strictEqual(p.dividends.total.amount, '20000'); assert.strictEqual(p.dividends.items[0].lots, '10'); assert.strictEqual(p.dividends.items_truncated, false);
  assert.strictEqual(p.realized.total.amount, '80000');
  assert.deepStrictEqual(p.realized.items.map((i) => [i.asset_type, i.pnl.amount, i.quantity]), [['crypto', '30000', '0.1'], ['stock', '50000', '5']]);
});
test('portfolio partial: koin tanpa harga -> null (bukan 0), price_missing, coverage, agregat hanya posisi ternilai', () => {
  const s = summary();
  s.crypto.push({ ticker: 'DEMOC', sisa_koin: 7, modal_aktif_usd: 10, avg_buy_usd: 1.5, harga_usd: '', nilai_usd: 0, pnl_usd: -10, nilai_idr: 0, pnl_persen: -1 });
  const e = core.project(req('finance.portfolio', {}), { summary: s, dividends: DIV, realized: RLZ }, ctx).envelope;
  const p = e.payload;
  assert.strictEqual(e.status, 'partial'); assert.deepStrictEqual(e.partial_reasons, ['price_missing']);
  assert.deepStrictEqual(p.coverage, { total_positions: 4, valued_positions: 3, measured: true });
  const c = p.crypto[2];
  assert.strictEqual(c.price_usd, null); assert.strictEqual(c.value_idr, null); assert.strictEqual(c.pnl_pct, null);
  assert.strictEqual(c.quantity, '7'); // kuantitas tetap tampil
  // agregat kripto = hanya DEMOA + DEMOB (1280000 + 1120000), bukan nilai sheet
  assert.strictEqual(p.overview.crypto.value_now.amount, '2400000');
  assert.strictEqual(p.overview.crypto.cost_active.amount, String((100 + 25) * 16000));
  assert.strictEqual(p.overview.crypto.unrealized.amount, String((60 + 45) * 16000));
  assert.strictEqual(p.overview.stocks.value_now.amount, '1100000'); // saham lengkap = angka sheet
  assert.strictEqual(p.overview.total.value_now.amount, '3500000');
  assert.strictEqual(p.overview.crypto.dividends.amount, '0'); // nol aktual
});
test('portfolio partial: nilai crypto parsial TIDAK memakai nol dari sheet', () => {
  const s = summary();
  s.ringkasan[1] = metr('Nilai sekarang', 1100000, 1280000, 2380000); // sheet menghitung koin tanpa harga = 0
  s.crypto = [s.crypto[0], { ticker: 'DEMOC', sisa_koin: 7, modal_aktif_usd: 10, avg_buy_usd: 1.5, harga_usd: '', nilai_usd: 0, pnl_usd: -10, nilai_idr: 0, pnl_persen: -1 }];
  const p = core.project(req('finance.portfolio', {}), { summary: s, dividends: DIV, realized: RLZ }, ctx).envelope.payload;
  assert.strictEqual(p.crypto[1].value_idr, null);
  assert.strictEqual(p.overview.crypto.value_now.amount, '1280000');
  assert.strictEqual(p.coverage.measured, true);
});
test('portfolio: kurs hilang -> fx rate null, kripto tak ternilai, fx_missing', () => {
  const s = summary({ kurs_usd_idr: '' });
  const e = core.project(req('finance.portfolio', {}), { summary: s, dividends: DIV, realized: RLZ }, ctx).envelope;
  assert.strictEqual(e.payload.fx.rate, null);
  assert.ok(e.partial_reasons.indexOf('fx_missing') >= 0);
  assert.strictEqual(e.payload.crypto[0].value_idr, null);
  assert.strictEqual(e.payload.overview.crypto.cost_active, null);
});
test('portfolio: bagian dividen/realisasi gagal -> null + section_failed, bagian lain tetap', () => {
  const e = core.project(req('finance.portfolio', {}), { summary: summary(), dividends: { error: { message: 'x' } }, realized: { status: 'error', mode: 'realized', pesan: 'gagal' } }, ctx).envelope;
  assert.strictEqual(e.status, 'partial');
  assert.deepStrictEqual(e.partial_reasons, ['section_failed:dividends', 'section_failed:realized']);
  assert.strictEqual(e.payload.dividends, null); assert.strictEqual(e.payload.realized, null);
  assert.strictEqual(e.payload.stocks.length, 1);
});
test('portfolio: summary gagal -> error tanpa angka', () => {
  ['error', 'invalid'].forEach((st) => {
    const e = core.project(req('finance.portfolio', {}), { summary: { status: st, pesan: 'Rp123456 bocor' }, dividends: DIV, realized: RLZ }, ctx).envelope;
    assert.strictEqual(e.status, 'error'); assert.strictEqual(e.payload, null); assert.ok(!JSON.stringify(e).includes('123456'));
  });
  assert.strictEqual(core.project(req('finance.portfolio', {}), { summary: undefined }, ctx).envelope.status, 'error');
});
test('portfolio: baris dilewati sumber -> rows_skipped; empty hanya bila benar-benar kosong', () => {
  const e1 = core.project(req('finance.portfolio', {}), { summary: summary({ status: 'partial' }), dividends: DIV, realized: RLZ }, ctx).envelope;
  assert.strictEqual(e1.status, 'partial'); assert.deepStrictEqual(e1.partial_reasons, ['rows_skipped']);
  const zeroSum = summary({ saham: [], crypto: [], ringkasan: [metr('Modal aktif', 0, 0, 0), metr('Nilai sekarang', 0, 0, 0), metr('Untung/rugi belum terealisasi', 0, 0, 0), metr('Untung/rugi terealisasi', 0, 0, 0), metr('Dividen', 0, 0, 0), metr('Total hasil', 0, 0, 0)] });
  const e2 = core.project(req('finance.portfolio', {}), { summary: zeroSum, dividends: { status: 'ok', jumlah: 0, total_idr: 0, per_ticker: [], transaksi: [] }, realized: { status: 'ok', jumlah_penjualan: 0, total_terealisasi_sheet: { total_idr: 0 }, transaksi: [] } }, ctx).envelope;
  assert.strictEqual(e2.status, 'empty'); assert.strictEqual(e2.payload.overview.total.value_now.amount, '0');
});
test('portfolio: item dividen/realisasi terpotong ditandai items_truncated', () => {
  const many = Object.assign({}, DIV, { jumlah: 80 });
  const p = core.project(req('finance.portfolio', {}), { summary: summary(), dividends: many, realized: RLZ }, ctx).envelope.payload;
  assert.strictEqual(p.dividends.items_truncated, true); assert.strictEqual(p.dividends.items_total, 80);
});
test('revision portfolio berubah bila angka berubah', () => {
  const a = core.project(req('finance.portfolio', {}), { summary: summary(), dividends: DIV, realized: RLZ }, ctx).envelope.revision;
  const s2 = summary(); s2.saham[0].harga_idr = 1101; s2.saham[0].nilai_idr = 1101000;
  const b = core.project(req('finance.portfolio', {}), { summary: s2, dividends: DIV, realized: RLZ }, ctx).envelope.revision;
  assert.notStrictEqual(a, b);
});
test('Money selalu string desimal + currency + scale; tidak ada Number di amount', () => {
  const walk = (v) => { if (v && typeof v === 'object') { if ('amount' in v && 'currency' in v) { assert.strictEqual(typeof v.amount, 'string'); assert.ok(/^-?[0-9]+(\.[0-9]+)?$/.test(v.amount)); assert.ok(v.currency === 'IDR' || v.currency === 'USD'); assert.strictEqual(typeof v.scale, 'number'); } Object.keys(v).forEach((k) => walk(v[k])); } };
  walk(core.project(req('finance.portfolio', {}), { summary: summary(), dividends: DIV, realized: RLZ }, ctx).envelope);
  walk(core.project(req('finance.summary', { period: 'this_month' }), { cashflow: cf(ROWS) }, ctx).envelope);
});

console.log('\n' + passed + ' tes lulus');
