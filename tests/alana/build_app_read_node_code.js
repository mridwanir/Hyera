'use strict';
// Menyusun kode node "Verify Request" dan "Project Envelope" (workflow Hyera App Read) dari app_read_core.js
// (bagian antara NODE-BEGIN dan NODE-END; sumber yang diuji unit).
// Pakai: node tests/alana/build_app_read_node_code.js [folder_keluaran]   (bawaan: docs/app/golive/)
const fs = require('fs');
const path = require('path');

const src = fs.readFileSync(path.join(__dirname, 'app_read_core.js'), 'utf8');
function blocks(kind) {
  const out = [];
  const re = new RegExp('// @' + kind + '\\n([\\s\\S]*?)// @end', 'g');
  let m;
  while ((m = re.exec(src)) !== null) out.push(m[1].trim());
  if (!out.length) throw new Error('blok tidak ditemukan: ' + kind);
  return out.join('\n');
}
const shared = blocks('shared');
const coreVerify = shared + '\n' + blocks('verify');
const coreProject = shared + '\n' + blocks('project');

const header = '// Hyera App Read (CORE-APPREAD-01, CNO-015). Disusun dari tests/alana/app_read_core.js; JANGAN diedit tangan.';

const verify = [
  header,
  '// Lapis 1 (Header Auth Bearer) ditegakkan node webhook. Ini lapis 2: HMAC-SHA256 atas body mentah (timestamp + "." + raw_body, maks 300 detik),',
  '// lalu validasi {op, params, request_id}. Butuh env n8n NODE_FUNCTION_ALLOW_BUILTIN=crypto dan HYERA_APP_HMAC_SECRET (sama dengan GATEWAY_N8N_HMAC_SECRET).',
  coreVerify,
  "const item = $input.first();",
  "const j = (item && item.json) || {};",
  "const h = j.headers || {};",
  "const execMode = $execution.mode === 'production' ? 'production' : 'test';",
  "let nodeCrypto;",
  "try { nodeCrypto = require('crypto'); } catch (e) { return [{ json: { valid: false, reason: 'crypto_unavailable' } }]; }",
  "let raw = null;",
  "try { raw = await this.helpers.getBinaryDataBuffer(0, 'data'); } catch (e) { raw = null; }",
  "// Hanya di luar produksi (uji manual lewat MCP tidak membawa badan mentah): rekonstruksi dari body JSON. Produksi tidak pernah memakai jalur ini.",
  "if (!raw && execMode !== 'production' && j.body && typeof j.body === 'object') raw = Buffer.from(JSON.stringify(j.body), 'utf8');",
  "const sig = verifySignature(raw, h, String($env.HYERA_APP_HMAC_SECRET || ''), Math.floor(Date.now() / 1000), nodeCrypto);",
  "if (!sig.ok) return [{ json: { valid: false, reason: sig.reason } }];",
  "let body = null;",
  "try { body = JSON.parse(raw.toString('utf8')); } catch (e) { body = null; }",
  "const req = validateRequest(body, { todayIso: wibToday(Date.now()), execMode: execMode });",
  "return [{ json: Object.assign({ valid: true }, req) }];"
].join('\n');

const project = [
  header,
  '// Satu node proyeksi: hasil tool baca (Cashflow Query export_mode, Investment Query summary/dividends/realized) -> ReadEnvelope. Tanpa LLM, tanpa tulis.',
  coreProject,
  "const req = $('Verify Request').first().json;",
  "const pick = function (name) { try { const it = $(name).first(); return it ? it.json : null; } catch (e) { return null; } };",
  "const results = { cashflow: pick('Call Cashflow Query'), summary: pick('Call Investment Summary'), dividends: pick('Call Investment Dividends'), realized: pick('Call Investment Realized') };",
  "const nodeCrypto = require('crypto');",
  "const hashFn = function (s) { return nodeCrypto.createHash('sha256').update(s).digest('hex'); };",
  "const out = project(req, results, { nowMs: Date.now(), hashFn: hashFn });",
  "return [{ json: { http_status: out.http_status, envelope: out.envelope } }];"
].join('\n');

const dir = process.argv[2] || path.join(__dirname, '..', '..', 'docs', 'app', 'golive');
fs.mkdirSync(dir, { recursive: true });
fs.writeFileSync(path.join(dir, 'hyera_app_read_verify_node.js'), verify + '\n', 'utf8');
fs.writeFileSync(path.join(dir, 'hyera_app_read_project_node.js'), project + '\n', 'utf8');
console.log('ditulis: ' + dir + ' (verify ' + verify.length + ' karakter, project ' + project.length + ' karakter)');
