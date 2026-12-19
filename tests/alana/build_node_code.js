'use strict';
// Menyusun kode node Code Hyera Tool - Log Investment v2 dari investment_core.js + investment_write_core.js
// (sumber yang diuji unit). Pakai: node tests/alana/build_node_code.js <folder_keluaran>
const fs = require('fs');
const path = require('path');

const core = fs.readFileSync(path.join(__dirname, 'investment_core.js'), 'utf8');
const wc = fs.readFileSync(path.join(__dirname, 'investment_write_core.js'), 'utf8');

function fn(src, name) {
  const start = src.indexOf('function ' + name + '(');
  if (start < 0) throw new Error('fungsi tidak ada: ' + name);
  let i = src.indexOf('{', start); let depth = 0;
  for (; i < src.length; i++) { if (src[i] === '{') depth++; else if (src[i] === '}') { depth--; if (depth === 0) { i++; break; } } }
  return src.slice(start, i);
}
function line(src, prefix) {
  const l = src.split('\n').filter(function (x) { return x.indexOf(prefix) === 0; })[0];
  if (!l) throw new Error('baris tidak ada: ' + prefix);
  return l;
}

const prepare = [
  '// v0.3.13 Fase 2 Prepare. Sumber: tests/alana/investment_core.js + investment_write_core.js (diuji unit).',
  line(core, 'const MIN_ROW'), line(core, 'const ID_PREFIX'), line(core, 'const SHEET_OF'), line(core, 'const LAST_COL'),
  'const NL = String.fromCharCode(10);', line(wc, 'const CONF_TYPES'), line(wc, 'const AKSI_OK'), line(wc, 'const READ_LAST'), line(wc, 'const ENTRY_SHEET'), line(wc, 'const ARROW'), line(wc, 'const DEL_INTENT'), line(wc, 'const COINS'), line(wc, 'const SWAP_WORDS'),
  ['normTicker', 'toNum', 'todayWib', 'validIsoDate', 'nextId', 'targetRow', 'round', 'validateLog', 'allocateFifo'].map(function (n) { return fn(core, n); }).join('\n'),
  ['colAOf', 'q', 'dot', 'idr', 'idrDec', 'usd', 'coin', 'idSeq', 'openLotsOf', 'serialIso', 'findJournalDup', 'rowOfEntry', 'entryKind', 'entryDesc', 'findEntries', 'buildEntryPlan', 'swapIntent', 'rowObj', 'buyRow', 'sellRow', 'buildPlan', 'replyKind', 'b64', 'respond', 'sheetsFromRaw', 'kursOf', 'prepareStep'].map(function (n) { return fn(wc, n); }).join('\n'),
  "const out = prepareStep({ i: $('When Executed by Another Workflow').first().json || {}, raw: $('Read Sheets').first().json || {}, pending: $input.first().json || {}, nowMs: Date.now(), execId: $execution.id });",
  "if (out.hold) out.hold_encoded = b64(out.hold);",
  "return [{ json: out }];"
].join('\n');

const decide = [
  '// v0.3.13 Fase 2 Decide. Sumber: investment_write_core.js (decideRoute).',
  fn(wc, 'decideRoute'),
  "const v = $('Prepare').first().json;",
  "const c = $input.first().json || {};",
  "const d = decideRoute(c, v, Date.now());",
  "const plan = d.plan;",
  "const enc = function (key) { return plan ? plan.rows.map(function (r) { return 'ranges=' + encodeURIComponent(r[key]); }).join('&') : ''; };",
  "const body = plan ? JSON.stringify({ valueInputOption: 'USER_ENTERED', data: plan.rows.reduce(function (a, r) { return a.concat(r.writes); }, []) }) : '';",
  "return [{ json: Object.assign({}, v, { route: d.route, action_id: c.action_id || null, plan: plan, check_qs: enc('check'), readback_qs: enc('readback'), write_body: body, plan_json: plan ? JSON.stringify(plan) : '' }) }];"
].join('\n');

const verify = [
  '// v0.3.13 Fase 2 Verify Rows. Sumber: investment_write_core.js (verifyRows).',
  line(wc, 'const COLS'), '', ''
].join('\n');

function constBlock(src, name) {
  const s = src.indexOf('const ' + name + ' =');
  const e = src.indexOf('};', s) + 2;
  return src.slice(s, e);
}
const verifyFull = [
  '// v0.3.13 Fase 2 Verify Rows. Sumber: investment_write_core.js (verifyRows).',
  constBlock(wc, 'COLS'), constBlock(wc, 'FORMULA_IDX'), fn(wc, 'serialIso'), fn(wc, 'verifyRows'),
  "const d = $('Decide').first().json;",
  "const r = $input.first().json || {};",
  "if (r.error || !Array.isArray(r.valueRanges)) return [{ json: { ok: false, alasan: 'baca-ulang gagal' } }];",
  "const v = verifyRows(d.plan, r.valueRanges);",
  "return [{ json: v.ok ? { ok: true, baris: v.baris, warn: v.warn } : { ok: false, alasan: v.alasan } }];"
].join('\n');

const dupHold = [
  '// v0.3.13 Fase 2 Build Dup Hold. Sumber: investment_write_core.js (dupText, holdEncoded).',
  'const NL = String.fromCharCode(10);', fn(wc, 'b64'), fn(wc, 'dupText'),
  "const p = $('Prepare').first().json;",
  "const d = $input.first().json || {};",
  "const hold = p.hold_dup;",
  "hold.item.label = 'Transaksi serupa: ' + hold.item.label;",
  "hold.item.preview = dupText(d.menit, hold.item.preview);",
  "return [{ json: { hold_encoded: b64(hold) } }];"
].join('\n');

const outDir = process.argv[2];
if (outDir) {
  fs.mkdirSync(outDir, { recursive: true });
  fs.writeFileSync(path.join(outDir, 'prepare.js'), prepare);
  fs.writeFileSync(path.join(outDir, 'decide.js'), decide);
  fs.writeFileSync(path.join(outDir, 'verify.js'), verifyFull);
  fs.writeFileSync(path.join(outDir, 'duphold.js'), dupHold);
}
module.exports = { prepare, decide, verify: verifyFull, dupHold };
if (!outDir) console.log('ok');
