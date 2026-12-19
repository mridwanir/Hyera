'use strict';
// Menyusun kode node "Validate Input" Log Cashflow + penjaga investasi (Fase 2) dari workflows/hyera_tool_log_cashflow.json
// dan investment_write_core.js. Tidak menyentuh workflow live. Pakai: node tests/alana/build_cashflow_guard.js [berkas_keluaran]
const fs = require('fs');
const path = require('path');
const repo = path.join(__dirname, '..', '..');
const wf = JSON.parse(fs.readFileSync(path.join(repo, 'workflows', 'hyera_tool_log_cashflow.json'), 'utf8'));
const wc = fs.readFileSync(path.join(__dirname, 'investment_write_core.js'), 'utf8');

function block(src, startMark, endMark) {
  const s = src.indexOf(startMark);
  const e = src.indexOf(endMark, s);
  if (s < 0 || e < 0) throw new Error('penanda tidak ada: ' + startMark);
  return src.slice(s, e + endMark.length);
}
const tickers = block(wc, 'const INVEST_TICKERS', '];');
const fnSrc = block(wc, 'function cashflowGuard(', 'return { block: false };\n}');

const node = wf.nodes.filter(function (n) { return n.name === 'Validate Input'; })[0];
const code = node.parameters.jsCode;
const anchor = "const payload = { Tanggal: tanggal, Tipe: tipe, Kategori: kategori";
if (code.split(anchor).length !== 2) throw new Error('anchor tidak unik');
if (code.indexOf('cashflowGuard') >= 0) throw new Error('guard sudah ada');
const snippet = [
  '// v0.3.13 Fase 2: penjaga investasi, hanya pola kuat (dividen; beli/jual/tukar + ticker; angka + lot). Sinkron dengan tests/alana/investment_write_core.js (cashflowGuard).',
  tickers, fnSrc,
  "const guardHit = g.gate_route === 'confirm_claim' ? { block: false } : cashflowGuard([i.keterangan, i.kategori, i.user_text].join(' '));",
  "if (guardHit.block) errors.push('Ini transaksi investasi (saham, kripto, atau dividen), bukan cashflow; TIDAK dicatat sebagai cashflow dan jangan memilih kategori cashflow lain. SEGERA panggil alat Log Investment dengan aksi yang sesuai (dividend, buy_stock, buy_crypto, sell_stock, sell_crypto, atau swap_crypto) memakai data yang sama; JANGAN meminta konfirmasi ke user karena sistem yang menahan konfirmasi, dan JANGAN menyatakan sudah atau belum tercatat sebelum Log Investment menjawab.');",
  ''
].join('\n');
let patched = code.replace(anchor, function () { return snippet + anchor; });
const retA = '  dict_error: false,\n  errors,';
if (patched.split(retA).length !== 2) throw new Error('return anchor tidak unik');
patched = patched.replace(retA, function () { return '  dict_error: false,\n  investment_block: guardHit.block === true,\n  errors,'; });
const respInvalid = ["const v = $('Validate Input').first().json;", 'if (v.dict_error) {', '  return [{ json: {', "    status: 'error',", "    pesan: v.errors.join(' ')", '  } }];', '}', 'if (v.investment_block) {', "  return [{ json: { status: 'invalid', pesan: 'Transaksi tidak dicatat sebagai cashflow: ' + v.errors.join(' ') } }];", '}', 'return [{ json: {', "  status: 'invalid',", "  pesan: 'Transaksi tidak dicatat: ' + v.errors.join(' ') + ' Tanyakan ke user bagian yang kurang, jangan menebak.'", '} }];'].join('\n');
new Function('$input', '$', '$execution', '$now', 'DateTime', 'Buffer', 'btoa', 'unescape', patched);
if (process.argv[2]) fs.writeFileSync(process.argv[2], patched);
module.exports = { patched, snippet, respInvalid };
if (process.argv[3]) fs.writeFileSync(process.argv[3], respInvalid);
if (!process.argv[2]) console.log('ok ' + patched.length);
