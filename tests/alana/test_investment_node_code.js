'use strict';
// Uji asap: kode node hasil build dijalankan dengan stub n8n ($, $input, $execution) agar tidak ada identifier yang hilang.
const assert = require('assert');
const b = require('./build_node_code.js');

function run(code, stubs) {
  const f = new Function('$', '$input', '$execution', 'Buffer', 'encodeURIComponent', code);
  return f(function (name) { return { first: function () { return { json: stubs.nodes[name] }; } }; }, { first: function () { return { json: stubs.input }; } }, { id: '77' }, Buffer, encodeURIComponent);
}
const H = ['h'];
const raw = { valueRanges: [
  { range: "'Crypto Beli'!A1:J", values: [H, ['BELI-001', 46000, 'ETH', 2000, 0.5, 1000, 0, 0.5, 'Open', 1000]] },
  { range: "'Crypto Jual'!A1:A", values: [H, ['JUAL-001']] },
  { range: "'Saham Beli'!A1:J", values: [H, ['SBELI-001', 46000, 'BBCA', 9000, 3, 2700000, 0, 3, 'Open', 2700000]] },
  { range: "'Saham Jual'!A1:A", values: [H] },
  { range: "'Saham Dividen'!A1:A", values: [H] },
  { range: 'market_price!A1:D', values: [['t'], ['USDIDR', 'x', 'y', 16000]] }
] };
const trig = { aksi: 'sell_crypto', ticker: 'ETH', jumlah: '0.2', harga: '2100', source_ref: 'test:smoke' };
const nodes = { 'When Executed by Another Workflow': trig, 'Read Sheets': raw };

let passed = 0;
function test(n, f) { f(); passed++; console.log('PASS ' + n); }

test('Prepare (bundle) menahan jual dan memberi hold_encoded', () => {
  const r = run(b.prepare, { nodes: nodes, input: { pending_row: null } })[0].json;
  assert.strictEqual(r.route, 'hold'); assert.ok(r.hold_encoded.length > 50);
  const hold = JSON.parse(Buffer.from(r.hold_encoded, 'base64').toString('utf8'));
  assert.strictEqual(hold.action_type, 'investment_sell'); assert.strictEqual(hold.item.req.tanggal.length, 10);
});

test('Decide (bundle) menyusun query, body tulis, rencana', () => {
  const prep = run(b.prepare, { nodes: Object.assign({}, nodes, { 'When Executed by Another Workflow': Object.assign({}, trig, { aksi: 'buy_stock', ticker: 'BBRI', harga: '3000', jumlah: '1' }) }), input: {} })[0].json;
  assert.strictEqual(prep.route, 'dup_check');
  const d = run(b.decide, { nodes: { Prepare: prep }, input: { action_id: 'a1', is_new: true } })[0].json;
  assert.strictEqual(d.route, 'write'); assert.ok(d.check_qs.indexOf('ranges=') === 0); assert.ok(JSON.parse(d.write_body).data.length === 1);
  assert.ok(d.readback_qs.indexOf("'Saham%20Beli'!A") >= 0);
});

test('Verify Rows (bundle) dan Build Dup Hold (bundle) berjalan', () => {
  const plan = { rows: [{ sheet: 'Saham Beli', id: 'SBELI-002', row: 3 }] };
  const row = ['SBELI-002', 46100, 'BBRI', 3000, 1, 300000, 0, 1, 'Open', 300000];
  const v = run(b.verify, { nodes: { Decide: { plan: plan } }, input: { valueRanges: [{ values: [row] }] } })[0].json;
  assert.ok(v.ok); assert.strictEqual(v.warn.length, 0);
  const hold = { source_ref: 'test:x', action_type: 'log_investment', chat_id: '-1', item: { label: 'L', preview: 'P' }, kind: 'log_investment' };
  const h = run(b.dupHold, { nodes: { Prepare: { hold_dup: hold } }, input: { menit: 4 } })[0].json;
  const dec = JSON.parse(Buffer.from(h.hold_encoded, 'base64').toString('utf8'));
  assert.ok(dec.item.preview.indexOf('Ini sama dengan catatan 4 menit lalu.') === 0);
});

test('Respond Recorded: ringkas baris jual memakai ID_Jual, bukan ID_Beli rujukan (F-ALANA-105)', () => {
  const code = require('fs').readFileSync(require('path').join(__dirname, '../../docs/alana/golive/log_investment_respond_recorded_fase2e.js'), 'utf8');
  const baris = [
    { sheet: 'Crypto Jual', baris_ke: 87, ID_Jual: 'JUAL-086', ID_Beli: 'BELI-023' },
    { sheet: 'Crypto Beli', baris_ke: 101, ID_Beli: 'BELI-040' },
    { sheet: 'Saham Jual', baris_ke: 9, ID_Jual: 'SJUAL-009', ID_Beli: 'SBELI-050' },
    { sheet: 'Saham Dividen', baris_ke: 12, ID_Dividen: 'SDIV-012' }
  ];
  const r = run(code, { nodes: { Decide: { aksi: 'swap_crypto', plan: { notes: [] }, action_id: 'a1' }, 'Verify Rows': { baris: baris, warn: [] } }, input: {} })[0].json;
  assert.strictEqual(r.ringkas, 'Tercatat: JUAL-086 di sheet Crypto Jual baris 87; BELI-040 di sheet Crypto Beli baris 101; SJUAL-009 di sheet Saham Jual baris 9; SDIV-012 di sheet Saham Dividen baris 12');
  assert.ok(r.ringkas.indexOf('BELI-023') < 0 && r.ringkas.indexOf('SBELI-050') < 0);
});

console.log(passed + ' tests passed');
