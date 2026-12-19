'use strict';
// Menghasilkan kode SDK (create_workflow_from_code) dan operasi koneksi untuk salinan draf Log Investment v2.1
// dari JSON versi v2 + kode node hasil build_node_code.js. Pakai: node gen_v2_sdk.js <v2_version.json> <dir_kode> <dir_keluaran>
const fs = require('fs');
const path = require('path');
const j = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const codeDir = process.argv[3];
const out = process.argv[4];
const rd = function (n) { return fs.readFileSync(path.join(codeDir, n), 'utf8'); };

function str(s) {
  if (/[\\`]/.test(s) || s.indexOf('${') >= 0) throw new Error('string tak aman: ' + s.slice(0, 60));
  if (s.indexOf("'") < 0 && s.indexOf('\n') < 0) return "'" + s + "'";
  return '`' + s + '`';
}
function ser(v) {
  if (v === null) return 'null';
  if (typeof v === 'string') return str(v);
  if (typeof v === 'number' || typeof v === 'boolean') return String(v);
  if (Array.isArray(v)) return '[' + v.map(ser).join(', ') + ']';
  return '{' + Object.keys(v).map(function (k) { return (/^[A-Za-z_][A-Za-z0-9_]*$/.test(k) ? k : "'" + k + "'") + ': ' + ser(v[k]); }).join(', ') + '}';
}
const nodes = j.nodes.map(function (n) { return JSON.parse(JSON.stringify(n)); });
function get(name) { return nodes.filter(function (n) { return n.name === name; })[0]; }
// perubahan v2.1
get('Target Sheet').parameters.assignments.assignments[0].value = 'GANTI_UJI';
get('When Executed by Another Workflow').parameters.workflowInputs.values.push({ name: 'biaya_ke', type: 'string' });
const rs = get('Read Sheets').parameters;
rs.url = rs.url.replace('%27Crypto%20Jual%27!A:A', '%27Crypto%20Jual%27!A:G').replace('%27Saham%20Jual%27!A:A', '%27Saham%20Jual%27!A:G').replace('%27Saham%20Dividen%27!A:A', '%27Saham%20Dividen%27!A:E');
if (rs.url.indexOf('Jual%27!A:G') < 0) throw new Error('url tidak berubah');
get('Prepare').parameters.jsCode = rd('prepare.js');
get('Decide').parameters.jsCode = rd('decide.js');
get('Verify Rows').parameters.jsCode = rd('verify.js');
get('Build Dup Hold').parameters.jsCode = rd('duphold.js');
get('Respond Recorded').parameters.jsCode = rd('respond_recorded.js'); // salin dari docs/alana/golive/log_investment_respond_recorded_fase2e.js
const lines = ["import { workflow, node, trigger } from '@n8n/workflow-sdk';", ''];
const vars = {};
nodes.forEach(function (n, k) {
  const v = 'n' + (k + 1);
  vars[n.name] = v;
  const cfg = { name: n.name, parameters: n.parameters };
  if (n.onError) cfg.onError = n.onError;
  if (n.alwaysOutputData) cfg.alwaysOutputData = true;
  const isTrig = n.type === 'n8n-nodes-base.executeWorkflowTrigger';
  lines.push('const ' + v + ' = ' + (isTrig ? 'trigger' : 'node') + '({ type: ' + str(n.type) + ', version: ' + n.typeVersion + ', config: ' + ser(cfg) + ', output: [{ x: 1 }] });');
});
lines.push('');
lines.push("export default workflow('v21uji', 'Hyera Tool - Log Investment v2.1 (UJI)')");
nodes.forEach(function (n, k) { lines.push('  .add(' + vars[n.name] + ')'); });
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, 'sdk.ts'), lines.join('\n') + ';\n');
// koneksi
const ops = [];
Object.keys(j.connections).forEach(function (src) {
  const m = j.connections[src].main || [];
  m.forEach(function (outs, idx) {
    (outs || []).forEach(function (c) {
      const op = { type: 'addConnection', source: src, target: c.node };
      if (idx > 0) op.sourceIndex = idx;
      ops.push(op);
    });
  });
});
fs.writeFileSync(path.join(out, 'conns.json'), JSON.stringify(ops));
console.log(nodes.length + ' node, ' + ops.length + ' koneksi, sdk ' + lines.join('\n').length + ' byte');
