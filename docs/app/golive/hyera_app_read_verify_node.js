// Hyera App Read (CORE-APPREAD-01, CNO-015). Disusun dari tests/alana/app_read_core.js; JANGAN diedit tangan.
// Lapis 1 (Header Auth Bearer) ditegakkan node webhook. Ini lapis 2: HMAC-SHA256 atas body mentah (timestamp + "." + raw_body, maks 300 detik),
// lalu validasi {op, params, request_id}. Butuh env n8n NODE_FUNCTION_ALLOW_BUILTIN=crypto dan HYERA_APP_HMAC_SECRET (sama dengan GATEWAY_N8N_HMAC_SECRET).
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const OPS = ['finance.summary', 'finance.transactions', 'finance.transaction', 'finance.portfolio'];
const PERIODS = ['this_month', 'last_month'];
const MAX_SKEW_S = 300;
const MAX_BODY = 8192;
const SCHEMA = {
  'finance.summary': 'finance.summary/1',
  'finance.transactions': 'finance.transactions/1',
  'finance.transaction': 'finance.transaction/1',
  'finance.portfolio': 'finance.portfolio/1'
};

function isNum(v) { return typeof v === 'number' && isFinite(v); }
// ---------- waktu ----------
function wibToday(nowMs) {
  return new Date(nowMs + 7 * 3600000).toISOString().slice(0, 10);
}
function periodRange(period, todayIso) {
  const y = Number(todayIso.slice(0, 4));
  const m = Number(todayIso.slice(5, 7));
  let yy = y;
  let mm = m;
  if (period === 'last_month') { mm = m - 1; if (mm === 0) { mm = 12; yy = y - 1; } }
  const pad = function (n) { return n < 10 ? '0' + n : String(n); };
  const last = new Date(Date.UTC(yy, mm, 0)).getUTCDate();
  return { from: yy + '-' + pad(mm) + '-01', to: yy + '-' + pad(mm) + '-' + pad(last) };
}
// ---------- verifikasi permintaan (lapis 2: HMAC) ----------
// rawBuf: Buffer badan mentah; headers huruf kecil; crypto: modul crypto (disuntik agar bisa diuji).
function verifySignature(rawBuf, headers, secret, nowSec, crypto) {
  const h = headers || {};
  if (String(secret || '').length < 32) return { ok: false, reason: 'secret_missing' };
  const ts = String(h['x-hyera-timestamp'] || '');
  const sig = String(h['x-hyera-signature'] || '');
  if (!/^[0-9]{9,12}$/.test(ts)) return { ok: false, reason: 'bad_timestamp' };
  if (Math.abs(nowSec - Number(ts)) > MAX_SKEW_S) return { ok: false, reason: 'stale_timestamp' };
  if (!rawBuf || !rawBuf.length || rawBuf.length > MAX_BODY) return { ok: false, reason: 'bad_body_size' };
  const expected = Buffer.from('v1=' + crypto.createHmac('sha256', secret).update(ts + '.').update(rawBuf).digest('hex'), 'utf8');
  const given = Buffer.from(sig, 'utf8');
  if (given.length !== expected.length || !crypto.timingSafeEqual(given, expected)) return { ok: false, reason: 'bad_signature' };
  return { ok: true, reason: null };
}

// ---------- validasi badan: {op, params, request_id} ----------
// ctx: { todayIso, execMode }. params._sheet (uji saja, hanya bila execMode != 'production').
function validateRequest(body, ctx) {
  const bad = function (message) { return { ok: false, route: 'invalid', error: { code: 'invalid_request', message: message } }; };
  if (!body || typeof body !== 'object' || Array.isArray(body)) return bad('Permintaan tidak valid.');
  if (Object.keys(body).some(function (k) { return ['op', 'params', 'request_id'].indexOf(k) < 0; })) return bad('Permintaan tidak valid.');
  const rid = String(body.request_id || '').toLowerCase();
  if (!UUID_RE.test(rid)) return bad('Permintaan tidak valid.');
  const op = body.op;
  if (OPS.indexOf(op) < 0) return { ok: false, route: 'invalid', request_id: rid, error: { code: 'invalid_request', message: 'Operasi tidak dikenal.' } };
  const p = body.params === undefined || body.params === null ? {} : body.params;
  if (typeof p !== 'object' || Array.isArray(p)) return Object.assign(bad('Parameter tidak valid.'), { request_id: rid, op: op });
  const allowed = { 'finance.summary': ['period'], 'finance.transactions': ['period', 'offset', 'limit'], 'finance.transaction': ['ref'], 'finance.portfolio': [] }[op];
  const test = ctx && ctx.execMode !== 'production';
  const extra = Object.keys(p).filter(function (k) { return allowed.indexOf(k) < 0 && !(test && k === '_sheet'); });
  const fail = function (message) { return Object.assign(bad(message), { request_id: rid, op: op }); };
  if (extra.length) return fail('Parameter tidak dikenal.');
  const out = { ok: true, op: op, request_id: rid, params: {}, route: 'cashflow', date_from: '', date_to: '', sheet_name: test && p._sheet === 'Transactions_test' ? 'Transactions_test' : 'Transactions' };
  if (op === 'finance.portfolio') { out.route = 'portfolio'; return out; }
  if (op === 'finance.transaction') {
    const ref = String(p.ref || '').toLowerCase();
    if (!UUID_RE.test(ref)) return fail('Referensi transaksi tidak valid.');
    out.params = { ref: ref };
    return out;
  }
  if (PERIODS.indexOf(p.period) < 0) return fail('Periode tidak valid.');
  const range = periodRange(p.period, ctx.todayIso);
  out.date_from = range.from; out.date_to = range.to;
  out.params = { period: p.period };
  if (op === 'finance.transactions') {
    const off = p.offset === undefined ? 0 : p.offset;
    const lim = p.limit === undefined ? 30 : p.limit;
    if (!Number.isInteger(off) || off < 0 || off > 100000) return fail('Offset tidak valid.');
    if (!Number.isInteger(lim) || lim < 1 || lim > 100) return fail('Batas halaman tidak valid.');
    out.params.offset = off; out.params.limit = lim;
  }
  return out;
}
const item = $input.first();
const j = (item && item.json) || {};
const h = j.headers || {};
const execMode = $execution.mode === 'production' ? 'production' : 'test';
let nodeCrypto;
try { nodeCrypto = require('crypto'); } catch (e) { return [{ json: { valid: false, reason: 'crypto_unavailable' } }]; }
let raw = null;
try { raw = await this.helpers.getBinaryDataBuffer(0, 'data'); } catch (e) { raw = null; }
// Hanya di luar produksi (uji manual lewat MCP tidak membawa badan mentah): rekonstruksi dari body JSON. Produksi tidak pernah memakai jalur ini.
if (!raw && execMode !== 'production' && j.body && typeof j.body === 'object') raw = Buffer.from(JSON.stringify(j.body), 'utf8');
const sig = verifySignature(raw, h, String($env.HYERA_APP_HMAC_SECRET || ''), Math.floor(Date.now() / 1000), nodeCrypto);
if (!sig.ok) return [{ json: { valid: false, reason: sig.reason } }];
let body = null;
try { body = JSON.parse(raw.toString('utf8')); } catch (e) { body = null; }
const req = validateRequest(body, { todayIso: wibToday(Date.now()), execMode: execMode });
return [{ json: Object.assign({ valid: true }, req) }];
