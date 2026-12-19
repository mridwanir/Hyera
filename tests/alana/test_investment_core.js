'use strict';

const assert = require('assert');
const core = require('./investment_core');

let passed = 0;
function test(name, fn) { fn(); passed += 1; console.log('PASS ' + name); }

// Fixture sintetis (bukan data nyata)
const colBeli = ['ID_Beli', 'BELI-001', 'BELI-002', 'BELI-010'];
const ctx = { today: '2026-12-19', known_tickers: ['ETH'] };

test('nextId: nomor terbesar + 1, 3 digit, abaikan awalan lain', () => {
  assert.strictEqual(core.nextId(colBeli, 'BELI-'), 'BELI-011');
  assert.strictEqual(core.nextId(['ID_Beli'], 'SBELI-'), 'SBELI-001');
  assert.strictEqual(core.nextId(['x', 'SBELI-099'], 'SBELI-'), 'SBELI-100');
  assert.strictEqual(core.nextId(['BELI-1000'], 'BELI-'), 'BELI-1001');
  assert.strictEqual(core.nextId(['SBELI-005'], 'BELI-'), 'BELI-001');
});

test('targetRow: sesudah baris terakhir kolom A, tidak di atas baris awal formula', () => {
  assert.strictEqual(core.targetRow(['h', 'a', 'b'], 2), 4);
  assert.strictEqual(core.targetRow(['h'], 2), 2);
  const a = ['h']; for (let i = 0; i < 83; i++) a.push('JUAL-' + i);
  assert.strictEqual(core.targetRow(a, 85), 85);
  assert.strictEqual(core.targetRow(['h', 'a'], 85), 85);
  assert.strictEqual(core.targetRow(['h', 'a', '', 'c', ''], 2), 5);
});

test('validateLog buy_crypto: total dihitung, ticker huruf besar, tanggal bawaan hari ini', () => {
  const r = core.validateLog('buy_crypto', { ticker: ' eth ', harga: '2000', jumlah: '0.01' }, ctx);
  assert.strictEqual(r.valid, true);
  assert.deepStrictEqual(r.values, ['2026-12-19', 'ETH', 2000, 0.01, 20]);
  assert.strictEqual(r.notes.length, 0);
});

test('validateLog buy_crypto: total sendiri dipakai; ticker baru dicatat di notes', () => {
  const r = core.validateLog('buy_crypto', { ticker: 'btc', harga: 50000, jumlah: 0.001, total: 51, tanggal: '2026-12-01' }, ctx);
  assert.strictEqual(r.valid, true);
  assert.strictEqual(r.values[4], 51);
  assert.ok(r.notes.some(n => /BTC belum pernah/.test(n)));
});

test('validateLog buy_stock: total = harga x lot x 100, lot bulat', () => {
  const r = core.validateLog('buy_stock', { ticker: 'bbca', harga: 6000, jumlah: 2 }, { today: '2026-12-19', known_tickers: ['BBCA'] });
  assert.strictEqual(r.valid, true);
  assert.deepStrictEqual(r.values, ['2026-12-19', 'BBCA', 6000, 2, 1200000]);
  assert.strictEqual(core.validateLog('buy_stock', { ticker: 'BBCA', harga: 6000, jumlah: 1.5 }, ctx).valid, false);
});

test('validateLog: input tak valid ditolak dengan alasan', () => {
  assert.strictEqual(core.validateLog('buy_crypto', { ticker: '', harga: 1, jumlah: 1 }, ctx).valid, false);
  assert.strictEqual(core.validateLog('buy_crypto', { ticker: 'ETH', harga: 'abc', jumlah: 1 }, ctx).valid, false);
  assert.strictEqual(core.validateLog('buy_crypto', { ticker: 'ETH', harga: 1, jumlah: -1 }, ctx).valid, false);
  assert.strictEqual(core.validateLog('buy_crypto', { ticker: 'ETH', harga: 1, jumlah: 1, tanggal: '2026-02-30' }, ctx).valid, false);
  assert.strictEqual(core.validateLog('buy_crypto', { ticker: 'ETH', harga: 1, jumlah: 1, total: 0 }, ctx).valid, false);
  assert.strictEqual(core.validateLog('jual_semua', {}, ctx).valid, false);
});

test('validateLog dividend: ticker harus pernah dibeli, lot bulat', () => {
  const c = { today: '2026-12-19', known_tickers: ['BBCA'] };
  const ok = core.validateLog('dividend', { ticker: 'bbca', jumlah: 2, dividen_per_lembar: 55 }, c);
  assert.strictEqual(ok.valid, true);
  assert.deepStrictEqual(ok.values, ['2026-12-19', 'BBCA', 2, 55]);
  assert.strictEqual(core.validateLog('dividend', { ticker: 'XXXX', jumlah: 2, dividen_per_lembar: 55 }, c).valid, false);
  assert.strictEqual(core.validateLog('dividend', { ticker: 'BBCA', jumlah: 1.5, dividen_per_lembar: 55 }, c).valid, false);
  assert.strictEqual(core.validateLog('dividend', { ticker: 'BBCA', jumlah: 1, dividen_per_lembar: 0 }, c).valid, false);
});

test('planWrite: rentang eksplisit hanya kolom input; ID dan baris benar', () => {
  const v = core.validateLog('buy_crypto', { ticker: 'ETH', harga: 2000, jumlah: 0.01 }, ctx);
  const p = core.planWrite('buy_crypto', colBeli, v);
  assert.strictEqual(p.id, 'BELI-011');
  assert.strictEqual(p.row, 5);
  assert.strictEqual(p.range, "'Crypto Beli'!A5:F5");
  assert.strictEqual(p.values.length, 6);
  const d = core.planWrite('dividend', ['h'], core.validateLog('dividend', { ticker: 'BBCA', jumlah: 1, dividen_per_lembar: 10 }, { today: '2026-12-19', known_tickers: ['BBCA'] }));
  assert.strictEqual(d.range, "'Saham Dividen'!A11:E11");
  assert.strictEqual(d.id, 'SDIV-001');
  const again = core.planWrite('buy_crypto', colBeli, v, 'BELI-099');
  assert.strictEqual(again.id, 'BELI-099');
});

test('allocateFifo: lot tertua dulu, melintasi lot, tie tanggal pakai ID, kurang dilaporkan', () => {
  const lots = [{ id_beli: 'BELI-002', tanggal: '2026-02-01', sisa: 0.5 }, { id_beli: 'BELI-001', tanggal: '2026-01-01', sisa: 0.3 }, { id_beli: 'BELI-003', tanggal: '2026-02-01', sisa: 1 }];
  const r = core.allocateFifo(lots, 0.7);
  assert.deepStrictEqual(r.allocations, [{ id_beli: 'BELI-001', qty: 0.3 }, { id_beli: 'BELI-002', qty: 0.4 }]);
  assert.strictEqual(r.kurang, 0);
  assert.strictEqual(core.allocateFifo(lots, 5).kurang, 3.2);
  assert.deepStrictEqual(core.allocateFifo([{ id_beli: 'A', tanggal: '2026-01-01', sisa: 0.1 }, { id_beli: 'B', tanggal: '2026-01-02', sisa: 0.2 }], 0.3).allocations.map(a => a.qty), [0.1, 0.2]);
});

const fx = {
  'Crypto Beli': [['h'], ['BELI-001', 45873, 'ETH', 2000, 0.01, 20, 0, 0.01, 'Open', 20], ['BELI-002', 45899, 'ETH', 2100, 0.02, 42, 0.02, 0, 'Closed', 0], ['BELI-003', 'x', 'BTC', 1, 1, 1]],
  'Crypto Jual': [['h'], ['JUAL-001', 45950, 'BELI-002', 'ETH', 0.02, 2500, 50, 42, 51, 8, 0.19, 16500, 132000]],
  'Saham Beli': [['h'], ['SBELI-001', 45915, 'BBCA', 6000, 2, 1200000, 0, 2, 'Open', 1200000]],
  'Saham Jual': [['h']],
  'Saham Dividen': [['h'], ['SDIV-001', 46013, 'BBCA', 2, 55, 11000]],
  'Portofolio Total': [['Metrik', 'Saham', 'Crypto', 'Total'], ['Modal aktif', 1, 2, 3], ['Nilai sekarang', 1, 2, 3], ['Untung/rugi belum terealisasi', 0, 0, 0], ['Untung/rugi terealisasi', 10, 20, 30], ['Dividen', 11000, 0, 11000], ['Total hasil', 1, 2, 3], ['Kurs USD/IDR', 16500]],
  'CryptoPortofolio': [['Total'], [], ['Ticker'], ['ETH', 0.01, 20, 2000, 2200, 22, 2, 363000, 0.1]],
  'Portofolio Saham': [['TOTAL'], ['Ticker'], ['BBCA', 2, 1200000, 6000, 6500, 1300000, 100000, 0.08]]
};

test('queryInvestment positions: hanya Open/Partial; baris rusak dihitung, status partial', () => {
  const r = core.queryInvestment('positions', { ticker: 'eth' }, fx);
  assert.strictEqual(r.status, 'partial');
  assert.strictEqual(r.statusData.baris_dilewati, 1);
  assert.strictEqual(r.posisi.length, 1);
  assert.strictEqual(r.posisi[0].lot_terbuka[0].id, 'BELI-001');
  assert.strictEqual(r.posisi[0].sisa, 0.01);
});

test('queryInvestment summary: angka apa adanya dari sheet', () => {
  const r = core.queryInvestment('summary', {}, fx);
  assert.strictEqual(r.status, 'ok');
  assert.strictEqual(r.kurs_usd_idr, 16500);
  assert.strictEqual(r.ringkasan.length, 7);
  assert.strictEqual(r.crypto[0].nilai_idr, 363000);
  assert.strictEqual(r.saham[0].ticker, 'BBCA');
  assert.strictEqual(core.queryInvestment('summary', {}, { 'Portofolio Total': [] }).status, 'error');
});

test('queryInvestment summary: rupiah dibulatkan, kurs/persen/USD tidak (F-ALANA-107)', () => {
  const f2 = Object.assign({}, fx, {
    'Portofolio Total': [['Metrik', 'Saham', 'Crypto', 'Total'], ['Nilai sekarang', 1000000.4, 30000000.52, 31000000.52], ['Untung/rugi persen', 0.0834, 0.1, 0.0912], ['Kurs USD/IDR', 16500.5]],
    'CryptoPortofolio': [['Total'], [], ['Ticker'], ['ETH', 0.01, 20.123, 2000, 2200, 22.456, 2.5, 363000.7, 0.1]],
    'Portofolio Saham': [['TOTAL'], ['Ticker'], ['BBCA', 2, 1200000.6, 6000.4, 6500.2, 1300000.5, 100000.49, 0.0833]]
  });
  const r = core.queryInvestment('summary', {}, f2);
  assert.strictEqual(r.ringkasan[0].total, 31000001);
  assert.strictEqual(r.ringkasan[0].crypto, 30000001);
  assert.strictEqual(r.ringkasan[1].total, 0.0912);
  assert.strictEqual(r.ringkasan[2].saham, 16500.5);
  assert.strictEqual(r.crypto[0].nilai_idr, 363001);
  assert.strictEqual(r.crypto[0].nilai_usd, 22.456);
  assert.strictEqual(r.saham[0].nilai_idr, 1300001);
  assert.strictEqual(r.saham[0].pnl_persen, 0.0833);
});

test('queryInvestment history/realized/dividends: filter ticker dan tanggal', () => {
  const h = core.queryInvestment('history', { ticker: 'ETH' }, { 'Crypto Beli': fx['Crypto Beli'].slice(0, 3), 'Crypto Jual': fx['Crypto Jual'] });
  assert.strictEqual(h.status, 'ok');
  assert.strictEqual(h.jumlah_transaksi, 3);
  assert.strictEqual(h.transaksi[0].tipe, 'jual');
  const rl = core.queryInvestment('realized', { jenis: 'crypto' }, fx);
  assert.strictEqual(rl.per_ticker[0].pnl_asli, 8);
  assert.strictEqual(rl.per_ticker[0].pnl_idr, 132000);
  assert.strictEqual(rl.total_terealisasi_sheet.total_idr, 30);
  const dv = core.queryInvestment('dividends', { ticker: 'BBCA', date_from: '2025-12-01', date_to: '2025-12-31' }, fx);
  assert.strictEqual(dv.total_idr, 11000);
  assert.strictEqual(core.queryInvestment('history', { date_from: '19-12-2026' }, fx).status, 'invalid');
  assert.strictEqual(core.queryInvestment('apa', {}, fx).status, 'invalid');
});

test('serialToIso dan todayWib', () => {
  assert.strictEqual(core.serialToIso(45873), '2025-08-04');
  assert.strictEqual(core.serialToIso('2026-12-19'), '2026-12-19');
  assert.strictEqual(core.serialToIso('abc'), null);
  assert.strictEqual(core.todayWib(Date.UTC(2026, 11, 19, 20, 0, 0)), '2026-12-20');
});

console.log('\n' + passed + ' tests passed');
