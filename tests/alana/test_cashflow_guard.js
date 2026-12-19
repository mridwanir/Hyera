'use strict';
// Menjalankan kode asli node "Validate Input" Log Cashflow (hasil patch Fase 2) dengan stub n8n.
const assert = require('assert');
const g = require('./build_cashflow_guard.js');

const dict = [
  { kind: 'category', name: 'Makan & Minum', tipe: 'Both', aliases: [] },
  { kind: 'category', name: 'Transportasi', tipe: 'Both', aliases: ['bensin'] },
  { kind: 'category', name: 'Lainnya', tipe: 'Both', aliases: [] },
  { kind: 'account', name: 'Cash', tipe: 'Both', aliases: [] }
];
function run(code, i, gate) {
  const f = new Function('$input', '$', '$execution', '$now', 'DateTime', 'Buffer', 'btoa', 'unescape', code);
  const nodes = { 'Confirmation Gate': { gate_route: gate || 'direct' }, 'Load Guard & Context': { finance_dict: dict } };
  const dollar = function (n) { return { first: function () { return { json: nodes[n] }; } }; };
  const now = { setZone: function () { return { toFormat: function () { return '2026-12-19'; } }; } };
  const DT = { fromISO: function () { return { isValid: true }; } };
  return f({ first: function () { return { json: i }; } }, dollar, { id: '1' }, now, DT, Buffer, null, null)[0].json;
}
function base(over) { return Object.assign({ tipe: 'Expense', nominal: '45000', kategori: 'Makan & Minum', keterangan: 'Makan siang', akun: 'Cash', source_ref: 'test:g', sheet_name: 'Transactions_test', user_text: 'makan siang 45rb' }, over); }
let n = 0;
function t(name, f) { f(); n++; console.log('PASS ' + name); }

t('cashflow biasa lolos (valid, tidak ada galat guard)', function () {
  const r = run(g.patched, base());
  assert.strictEqual(r.valid, true, JSON.stringify(r.errors));
  assert.strictEqual(r.investment_block, false);
});
['Dividen BBCA masuk', 'jual 2 lot BBRI', 'beli ETH 0.1', 'tukar ETH ke BTC', 'catat 3 lot saham'].forEach(function (txt) {
  t('investasi diblokir: ' + txt, function () {
    const r = run(g.patched, base({ tipe: 'Income', kategori: 'Investasi', keterangan: txt, user_text: txt }));
    assert.strictEqual(r.valid, false);
    assert.ok(r.errors.join(' ').indexOf('transaksi investasi') >= 0, JSON.stringify(r.errors));
    assert.strictEqual(r.investment_block, true);
    assert.ok(/SEGERA panggil alat Log Investment/.test(r.errors.join(' ')) && /JANGAN meminta konfirmasi/.test(r.errors.join(' ')));
  });
});
['beli kopi 20rb', 'bensin motor 30rb', 'jual barang bekas 100rb', 'bayar kursus saham 500rb'].forEach(function (txt) {
  t('cashflow lolos: ' + txt, function () {
    const r = run(g.patched, base({ keterangan: txt, user_text: txt, kategori: 'Transportasi' }));
    assert.strictEqual(r.valid, true, JSON.stringify(r.errors));
  });
});
t('jalur confirm_claim tidak diblokir guard', function () {
  const r = run(g.patched, base({ keterangan: 'jual 2 lot BBRI', user_text: 'ya', category_resolved: true, resolved_category: 'Makan & Minum' }), 'confirm_claim');
  assert.strictEqual(r.valid, true, JSON.stringify(r.errors));
});
t('Respond Invalid: blok investasi tidak memakai kalimat tanya-ke-user', function () {
  const v = run(g.patched, base({ keterangan: 'dividen BBCA', user_text: 'dividen bbca 70rb' }));
  const f = new Function('$', g.respInvalid);
  const mk = function (x) { return function () { return { first: function () { return { json: x }; } }; }; };
  const out = f(mk(v))[0].json;
  assert.strictEqual(out.status, 'invalid');
  assert.ok(out.pesan.indexOf('Tanyakan ke user bagian yang kurang') < 0 && /Log Investment/.test(out.pesan));
  const v2 = run(g.patched, base({ nominal: 'abc' }));
  assert.ok(/Tanyakan ke user bagian yang kurang/.test(f(mk(v2))[0].json.pesan));
});
console.log(n + ' tests passed');
