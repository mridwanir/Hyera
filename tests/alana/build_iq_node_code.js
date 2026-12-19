'use strict';
// Menyusun kode node "Query Investment" (workflow Hyera Tool - Investment Query) dari investment_core.js (sumber yang diuji unit).
// Pakai: node tests/alana/build_iq_node_code.js [berkas_keluaran]   (bawaan: docs/alana/golive/investment_query_node_fase2h.js)
const fs = require('fs');
const path = require('path');
const core = fs.readFileSync(path.join(__dirname, 'investment_core.js'), 'utf8');
function fn(src, name) {
  const start = src.indexOf('function ' + name + '(');
  if (start < 0) throw new Error('fungsi tidak ada: ' + name);
  let i = src.indexOf('{', start); let depth = 0;
  for (; i < src.length; i++) { if (src[i] === '{') depth++; else if (src[i] === '}') { depth--; if (depth === 0) { i++; break; } } }
  return src.slice(start, i);
}
const wrapper = [
  "const i = $('When Executed by Another Workflow').first().json || {};",
  "const mode = String(i.mode || 'summary').trim().toLowerCase();",
  "const raw = $input.first().json || {};",
  "if (raw.error || !Array.isArray(raw.valueRanges)) {",
  "  return [{ json: { status: 'error', mode: mode, pesan: 'Sheet investasi gagal dibaca. JANGAN menyebut angka dan JANGAN bilang tidak ada transaksi; sampaikan bahwa data belum bisa dibaca.' } }];",
  "}",
  "const sheets = {};",
  "raw.valueRanges.forEach(function (vr) {",
  "  const m = String(vr.range || '').match(/^'?([^'!]+)'?!/);",
  "  if (m) sheets[m[1]] = vr.values || [];",
  "});",
  "const need = ['Crypto Beli', 'Crypto Jual', 'Saham Beli', 'Saham Jual', 'Saham Dividen', 'Portofolio Total', 'CryptoPortofolio', 'Portofolio Saham'];",
  "const missing = need.filter(function (n) { return !sheets[n] || sheets[n].length === 0; });",
  "if (missing.length) {",
  "  return [{ json: { status: 'error', mode: mode, pesan: 'Sheet tidak terbaca: ' + missing.join(', ') + '. JANGAN menyebut angka.' } }];",
  "}",
  "return [{ json: queryInvestment(mode, { ticker: i.ticker, jenis: i.jenis, date_from: i.date_from, date_to: i.date_to }, sheets) }];"
].join('\n');
const code = [
  '// v0.3.13 I1 + F2H (F-ALANA-99/107: rupiah bulat): tool baca investasi R0, tanpa LLM. Sinkron dengan tests/alana/investment_core.js (queryInvestment).',
  ['normTicker', 'serialToIso', 'validIsoDate', 'round'].map(function (n) { return fn(core, n); }).join('\n'),
  "const NUM = function (v) { return typeof v === 'number' && isFinite(v); };",
  fn(core, 'queryInvestment'),
  wrapper
].join('\n');
const out = process.argv[2] || path.join(__dirname, '..', '..', 'docs', 'alana', 'golive', 'investment_query_node_fase2h.js');
fs.writeFileSync(out, code + '\n');
console.log('node code Query Investment: ' + code.length + ' byte -> ' + out);
