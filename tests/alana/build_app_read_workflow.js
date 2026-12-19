'use strict';
// Menyusun JSON workflow "Hyera App Read" (draf go-live, TIDAK aktif) dari kode node hasil build_app_read_node_code.js.
// Pakai: node tests/alana/build_app_read_node_code.js && node tests/alana/build_app_read_workflow.js
// Keluaran: docs/app/golive/hyera_app_read.json (impor lewat n8n; tetap nonaktif sampai owner mempublikasikan).
const fs = require('fs');
const path = require('path');
const dir = path.join(__dirname, '..', '..', 'docs', 'app', 'golive');
const verifyCode = fs.readFileSync(path.join(dir, 'hyera_app_read_verify_node.js'), 'utf8');
const projectCode = fs.readFileSync(path.join(dir, 'hyera_app_read_project_node.js'), 'utf8');

const CASHFLOW_ID = 'UdYsnj0M8MGS8iYq'; // Hyera Tool - Cashflow Query (live; butuh patch export_raw ref, lihat go-live)
const INVESTMENT_ID = 'mE3UzSjcvT1LGRdm'; // Hyera Tool - Investment Query (live)
const col = (n) => ({ id: n, displayName: n, required: false, defaultMatch: false, display: true, canBeUsedToMatch: true, type: n === 'export_mode' ? 'boolean' : 'string' });
const cond = (route) => ({ conditions: { options: { caseSensitive: true, leftValue: '', typeValidation: 'loose', version: 1 }, conditions: [{ leftValue: '={{ $json.route }}', operator: { type: 'string', operation: 'equals' }, rightValue: route }], combinator: 'and' } });
const exec = (name, id, value, schema, pos) => ({
  id: 'a1b2c3d4-0000-4000-8000-' + String(pos[0]).padStart(12, '0'), name, type: 'n8n-nodes-base.executeWorkflow', typeVersion: 1.2, position: pos, onError: 'continueRegularOutput',
  parameters: { mode: 'once', source: 'database', workflowId: { __rl: true, mode: 'id', value: id }, options: { waitForSubWorkflow: true }, workflowInputs: { mappingMode: 'defineBelow', matchingColumns: [], attemptToConvertTypes: false, convertFieldsToString: false, value, schema: schema.map(col) } }
});
const invSchema = ['mode', 'ticker', 'jenis', 'date_from', 'date_to'];
const inv = (name, mode, pos) => exec(name, INVESTMENT_ID, { mode, ticker: '', jenis: '', date_from: '', date_to: '' }, invSchema, pos);

const nodes = [
  { id: 'a1b2c3d4-0000-4000-8000-000000000001', name: 'App Read Webhook', type: 'n8n-nodes-base.webhook', typeVersion: 2.1, position: [0, 300], webhookId: 'c0a7e2b4-5d1f-4a9e-8f31-6b2d9c4e7a10',
    parameters: { httpMethod: 'POST', path: 'hyera-app-read', authentication: 'headerAuth', responseMode: 'responseNode', options: { rawBody: true } },
    credentials: { httpHeaderAuth: { id: '1kUZcDaJUvpYBAPu', name: 'Header Auth account' } } },
  { id: 'a1b2c3d4-0000-4000-8000-000000000002', name: 'Verify Request', type: 'n8n-nodes-base.code', typeVersion: 2, position: [224, 300], parameters: { mode: 'runOnceForAllItems', language: 'javaScript', jsCode: verifyCode } },
  { id: 'a1b2c3d4-0000-4000-8000-000000000003', name: 'Signature Valid?', type: 'n8n-nodes-base.switch', typeVersion: 3.2, position: [448, 300],
    parameters: { rules: { values: [{ conditions: { options: { caseSensitive: true, leftValue: '', typeValidation: 'loose', version: 1 }, conditions: [{ leftValue: '={{ $json.valid }}', operator: { type: 'boolean', operation: 'true', singleValue: true } }], combinator: 'and' } }] }, options: { fallbackOutput: 'extra', renameFallbackOutput: 'invalid' } } },
  { id: 'a1b2c3d4-0000-4000-8000-000000000004', name: 'Respond Unauthorized', type: 'n8n-nodes-base.respondToWebhook', typeVersion: 1.5, position: [672, 500],
    parameters: { respondWith: 'json', responseBody: '{"ok": false, "reason": "unauthorized"}', options: { responseCode: 401 } } },
  { id: 'a1b2c3d4-0000-4000-8000-000000000005', name: 'Route Op', type: 'n8n-nodes-base.switch', typeVersion: 3.2, position: [672, 200],
    parameters: { rules: { values: [Object.assign({ outputKey: 'cashflow' }, cond('cashflow')), Object.assign({ outputKey: 'portfolio' }, cond('portfolio'))] }, options: { fallbackOutput: 'extra', renameFallbackOutput: 'invalid' } } },
  exec('Call Cashflow Query', CASHFLOW_ID, { date_from: '={{ $json.date_from }}', date_to: '={{ $json.date_to }}', tipe: 'all', akun: '', kategori: '', search: '', sheet_name: '={{ $json.sheet_name }}', export_mode: '={{ true }}' },
    ['date_from', 'date_to', 'tipe', 'akun', 'kategori', 'search', 'sheet_name', 'export_mode'], [896, 100]),
  inv('Call Investment Summary', 'summary', [896, 300]),
  inv('Call Investment Dividends', 'dividends', [1120, 300]),
  inv('Call Investment Realized', 'realized', [1344, 300]),
  { id: 'a1b2c3d4-0000-4000-8000-000000000009', name: 'Project Envelope', type: 'n8n-nodes-base.code', typeVersion: 2, position: [1568, 300], parameters: { mode: 'runOnceForAllItems', language: 'javaScript', jsCode: projectCode } },
  { id: 'a1b2c3d4-0000-4000-8000-000000000010', name: 'Respond Envelope', type: 'n8n-nodes-base.respondToWebhook', typeVersion: 1.5, position: [1792, 300],
    parameters: { respondWith: 'text', responseBody: '={{ JSON.stringify($json.envelope) }}', options: { responseCode: '={{ $json.http_status }}', responseHeaders: { entries: [{ name: 'Content-Type', value: 'application/json' }, { name: 'Cache-Control', value: 'no-store' }] } } } }
];
const link = (to) => [[{ node: to, type: 'main', index: 0 }]];
const connections = {
  'App Read Webhook': { main: link('Verify Request') },
  'Verify Request': { main: link('Signature Valid?') },
  'Signature Valid?': { main: [[{ node: 'Route Op', type: 'main', index: 0 }], [{ node: 'Respond Unauthorized', type: 'main', index: 0 }]] },
  'Route Op': { main: [[{ node: 'Call Cashflow Query', type: 'main', index: 0 }], [{ node: 'Call Investment Summary', type: 'main', index: 0 }], [{ node: 'Project Envelope', type: 'main', index: 0 }]] },
  'Call Cashflow Query': { main: link('Project Envelope') },
  'Call Investment Summary': { main: link('Call Investment Dividends') },
  'Call Investment Dividends': { main: link('Call Investment Realized') },
  'Call Investment Realized': { main: link('Project Envelope') },
  'Project Envelope': { main: link('Respond Envelope') }
};
const wf = {
  name: 'Hyera App Read',
  nodes, connections,
  active: false,
  settings: { executionOrder: 'v1', timezone: 'Asia/Jakarta', executionTimeout: 30, saveDataSuccessExecution: 'none', saveDataErrorExecution: 'none', saveManualExecutions: false, saveExecutionProgress: false, availableInMCP: false },
  meta: { note: 'CORE-APPREAD-01 (CNO-015). Draf go-live: nonaktif. Lihat docs/app/golive/app-read-golive.md. Sumber kode node: tests/alana/app_read_core.js.' }
};
fs.writeFileSync(path.join(dir, 'hyera_app_read.json'), JSON.stringify(wf, null, 2) + '\n', 'utf8');
console.log('ditulis hyera_app_read.json (' + nodes.length + ' node)');
