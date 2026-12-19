'use strict';
// Hyera App Read (CORE-APPREAD-01, CNO-015): proyeksi ReadEnvelope untuk gateway-v0.4 (docs/app/gateway-v0.4-design.md §3-§5, §8).
// Sumber kebenaran logika node "Project Envelope" dan "Verify Request" di workflow Hyera App Read.
// Dibangun ke kode node oleh tests/alana/build_app_read_node_code.js (blok bertanda @shared/@verify/@project sampai @end).
// Tanpa LLM, tanpa tulis. Semua angka uang dibulatkan DI SINI (Core pemilik angka).

// @shared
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

// @end
// @project
// ---------- format angka (Core pemilik pembulatan) ----------
function idrMoney(v) {
  if (!isNum(v)) return null;
  const n = Math.round(v);
  return { amount: String(n === 0 ? 0 : n), currency: 'IDR', scale: 0 };
}
function usdMoney(v) {
  if (!isNum(v)) return null;
  let s = (Math.round((v + (v < 0 ? -1e-9 : 1e-9)) * 100) / 100).toFixed(2);
  if (/^-0\.00$/.test(s)) s = '0.00';
  return { amount: s, currency: 'USD', scale: 2 };
}
// Kuantitas apa adanya, dibulatkan 8 desimal untuk membuang noise floating-point; tanpa nol di belakang.
function qtyStr(v) {
  if (!isNum(v)) return null;
  let s = v.toFixed(8);
  if (s.indexOf('.') >= 0) s = s.replace(/0+$/, '').replace(/\.$/, '');
  return s === '-0' ? '0' : s;
}
// Pecahan sheet (0.0523) -> persen decimal string 2 desimal ("5.23").
function pctStr(fraction) {
  if (!isNum(fraction)) return null;
  let s = (fraction * 100).toFixed(2);
  if (s === '-0.00') s = '0.00';
  return s;
}
function rateStr(v) {
  if (!isNum(v)) return null;
  let s = v.toFixed(4).replace(/0+$/, '').replace(/\.$/, '');
  return s === '' ? '0' : s;
}

// @end
// @verify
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
// @end
// @project
// Hari bursa (Sen-Jum, tanpa kalender libur) di antara dua waktu (tanggal WIB).
function tradingDaysBetween(aMs, bMs) {
  let n = 0;
  const start = Date.UTC(1970, 0, 1) + Math.floor((aMs + 7 * 3600000) / 86400000) * 86400000;
  const end = Math.floor((bMs + 7 * 3600000) / 86400000) * 86400000;
  for (let t = start + 86400000; t <= end; t += 86400000) { const d = new Date(t).getUTCDay(); if (d !== 0 && d !== 6) n++; }
  return n;
}
// §6.2 desain: kripto >60 menit, kurs >24 jam, saham >1 hari bursa = stale; tanpa waktu = unknown.
function freshnessOf(times, nowMs) {
  const t = times || {};
  const parts = [];
  const ms = function (iso) { const x = iso ? Date.parse(iso) : NaN; return isNaN(x) ? null : x; };
  const c = ms(t.crypto_prices); const f = ms(t.fx); const s = ms(t.stock_prices);
  if (t.need_crypto) parts.push(c === null ? 'unknown' : (nowMs - c > 3600000 ? 'stale' : 'fresh'));
  if (t.need_fx) parts.push(f === null ? 'unknown' : (nowMs - f > 86400000 ? 'stale' : 'fresh'));
  if (t.need_stock) parts.push(s === null ? 'unknown' : (tradingDaysBetween(s, nowMs) > 1 ? 'stale' : 'fresh'));
  if (!parts.length) return 'fresh';
  if (parts.indexOf('unknown') >= 0) return 'unknown';
  return parts.indexOf('stale') >= 0 ? 'stale' : 'fresh';
}

// @end
// @verify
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

// @end
// @project
// ---------- amplop ----------
// hashFn(string) -> hex. Revisi = hash dasar revisi (payload, atau seluruh baris periode untuk transaksi).
function makeEnvelope(o) {
  const status = o.status;
  const payload = status === 'error' ? null : o.payload;
  let revision = '';
  if (status !== 'error') revision = o.hashFn(JSON.stringify(o.revisionBasis === undefined ? payload : o.revisionBasis)).slice(0, 16);
  return {
    schema_version: o.schema,
    generated_at: new Date(o.nowMs).toISOString(),
    source_as_of: o.sourceAsOf || {},
    freshness: o.freshness || 'unknown',
    status: status,
    partial_reasons: o.reasons || [],
    safe_error: status === 'error' ? { code: o.errorCode || 'read_unavailable', message: o.errorMessage || 'Data belum bisa dibaca. Coba lagi nanti.' } : null,
    revision: revision,
    payload: payload
  };
}
function errorResult(op, ctx, code, message, httpStatus) {
  return { http_status: httpStatus || 200, envelope: makeEnvelope({ schema: SCHEMA[op] || 'finance.error/1', nowMs: ctx.nowMs, status: 'error', errorCode: code, errorMessage: message, hashFn: ctx.hashFn, sourceAsOf: {}, freshness: 'unknown' }) };
}

// ---------- cashflow ----------
function cashflowRows(cf) {
  const raw = (cf && cf.export_raw && Array.isArray(cf.export_raw.rows)) ? cf.export_raw.rows : [];
  return raw.filter(function (r) { return r && isNum(r.nominal); }).map(function (r) {
    return { ref: r.ref ? String(r.ref).toLowerCase() : null, row_number: isNum(r.row_number) ? r.row_number : 0, date: r.tanggal, type: r.tipe, category: r.kategori, account: r.akun, description: r.keterangan, amount: r.nominal };
  });
}
function cashflowGate(cf, op, ctx) {
  if (!cf || cf.error || typeof cf.status !== 'string') return errorResult(op, ctx, 'read_unavailable', 'Data keuangan belum bisa dibaca. Coba lagi nanti.');
  if (cf.status === 'invalid') return errorResult(op, ctx, 'invalid_request', 'Permintaan tidak valid.');
  if (cf.status === 'error' || cf.status === 'empty_source') return errorResult(op, ctx, 'read_unavailable', 'Data keuangan belum bisa dibaca. Coba lagi nanti.');
  if (!cf.export_raw) return errorResult(op, ctx, 'read_unavailable', 'Data keuangan belum bisa dibaca. Coba lagi nanti.');
  return null;
}
function cashflowMeta(cf, ctx) {
  const reasons = [];
  if (cf.status === 'partial') reasons.push('rows_skipped');
  if (cf.export_raw && cf.export_raw.terpotong) reasons.push('rows_truncated');
  return { reasons: reasons, sourceAsOf: { cashflow: new Date(ctx.nowMs).toISOString() }, freshness: 'fresh' };
}
function projectSummary(req, cf, ctx) {
  const gate = cashflowGate(cf, req.op, ctx);
  if (gate) return gate;
  const rows = cashflowRows(cf);
  const meta = cashflowMeta(cf, ctx);
  const inc = cf.export_raw.total_income;
  const exp = cf.export_raw.total_expense;
  const cat = {};
  rows.forEach(function (r) {
    const c = cat[r.category] = cat[r.category] || { name: r.category, income: 0, expense: 0 };
    if (r.type === 'income') c.income += r.amount; else c.expense += r.amount;
  });
  const by = Object.keys(cat).map(function (k) { return cat[k]; }).sort(function (a, b) { return (b.income + b.expense) - (a.income + a.expense) || (a.name < b.name ? -1 : 1); })
    .map(function (c) { return { name: c.name, income: idrMoney(c.income), expense: idrMoney(c.expense) }; });
  const payload = { period: { from: req.date_from, to: req.date_to }, income: idrMoney(inc), expense: idrMoney(exp), net: idrMoney(inc - exp), by_category: by, transaction_count: cf.export_raw.jumlah };
  const empty = cf.export_raw.jumlah === 0 && cf.status === 'ok';
  return { http_status: 200, envelope: makeEnvelope({ schema: SCHEMA[req.op], nowMs: ctx.nowMs, status: empty ? 'empty' : (meta.reasons.length ? 'partial' : 'ok'), reasons: meta.reasons, sourceAsOf: meta.sourceAsOf, freshness: meta.freshness, payload: payload, hashFn: ctx.hashFn }) };
}
function itemOf(r) {
  return { ref: r.ref, date: r.date, type: r.type, category: r.category, account: r.account, description: r.description, amount: idrMoney(r.amount) };
}
function projectTransactions(req, cf, ctx) {
  const gate = cashflowGate(cf, req.op, ctx);
  if (gate) return gate;
  // Urutan stabil (addendum CNO-015-SUP-02): tanggal turun, lalu ref naik (ref kosong paling akhir), lalu nomor baris.
  const rows = cashflowRows(cf).sort(function (a, b) { return a.date < b.date ? 1 : a.date > b.date ? -1 : ((a.ref || '\uffff') < (b.ref || '\uffff') ? -1 : (a.ref || '\uffff') > (b.ref || '\uffff') ? 1 : (a.row_number - b.row_number)); });
  const meta = cashflowMeta(cf, ctx);
  if (rows.some(function (r) { return !r.ref; })) meta.reasons.push('ref_missing');
  const off = req.params.offset;
  const lim = req.params.limit;
  const page = rows.slice(off, off + lim).map(itemOf);
  const next = off + lim < rows.length ? off + lim : null;
  const payload = { period: { from: req.date_from, to: req.date_to }, items: page, next_offset: next, total: rows.length };
  const empty = rows.length === 0 && cf.status === 'ok';
  const basis = rows.map(function (r) { return [r.ref, r.date, r.type, r.category, r.account, r.description, r.amount]; });
  return { http_status: 200, envelope: makeEnvelope({ schema: SCHEMA[req.op], nowMs: ctx.nowMs, status: empty ? 'empty' : (meta.reasons.length ? 'partial' : 'ok'), reasons: meta.reasons, sourceAsOf: meta.sourceAsOf, freshness: meta.freshness, payload: payload, revisionBasis: basis, hashFn: ctx.hashFn }) };
}
function projectTransaction(req, cf, ctx) {
  const gate = cashflowGate(cf, req.op, ctx);
  if (gate) return gate;
  const hit = cashflowRows(cf).filter(function (r) { return r.ref === req.params.ref; })[0];
  if (!hit) return errorResult(req.op, ctx, 'not_found', 'Transaksi tidak ditemukan.', 404);
  const meta = cashflowMeta(cf, ctx);
  return { http_status: 200, envelope: makeEnvelope({ schema: SCHEMA[req.op], nowMs: ctx.nowMs, status: meta.reasons.length ? 'partial' : 'ok', reasons: meta.reasons, sourceAsOf: meta.sourceAsOf, freshness: meta.freshness, payload: itemOf(hit), hashFn: ctx.hashFn }) };
}

// ---------- portofolio ----------
function sectionOk(r) { return !!r && !r.error && (r.status === 'ok' || r.status === 'partial'); }
const METRIK = { cost_active: 'Modal aktif', value_now: 'Nilai sekarang', unrealized: 'Untung/rugi belum terealisasi', realized: 'Untung/rugi terealisasi', dividends: 'Dividen', total_return: 'Total hasil' };
function projectPortfolio(req, res, ctx) {
  const op = req.op;
  const sum = res && res.summary;
  if (!sectionOk(sum) || !Array.isArray(sum.ringkasan) || !Array.isArray(sum.saham) || !Array.isArray(sum.crypto)) {
    return errorResult(op, ctx, 'read_unavailable', 'Data portofolio belum bisa dibaca. Coba lagi nanti.');
  }
  const reasons = [];
  const rowsSkipped = function (r) { return r && r.status === 'partial'; };
  if (rowsSkipped(sum)) reasons.push('rows_skipped');
  const R = {};
  sum.ringkasan.forEach(function (r) { R[r.metrik] = r; });
  const fx = isNum(sum.kurs_usd_idr) && sum.kurs_usd_idr > 0 ? sum.kurs_usd_idr : null;
  // Posisi: ternilai hanya bila harga ada (angka > 0). Sheet menghitung koin tanpa harga sebagai 0: jadikan null.
  const stocks = sum.saham.map(function (s) {
    const ok = isNum(s.harga_idr) && s.harga_idr > 0 && isNum(s.nilai_idr);
    return { raw: s, ok: ok, out: { symbol: s.ticker, lots: qtyStr(s.sisa_lot), avg_price: idrMoney(s.avg_buy_idr), price: ok ? idrMoney(s.harga_idr) : null, value: ok ? idrMoney(s.nilai_idr) : null, pnl: ok ? idrMoney(s.pnl_idr) : null, pnl_pct: ok ? pctStr(s.pnl_persen) : null, price_as_of: null } };
  });
  const crypto = sum.crypto.map(function (c) {
    const ok = isNum(c.harga_usd) && c.harga_usd > 0 && isNum(c.nilai_idr) && fx !== null;
    return { raw: c, ok: ok, out: { symbol: c.ticker, quantity: qtyStr(c.sisa_koin), avg_price_usd: usdMoney(c.avg_buy_usd), price_usd: ok ? usdMoney(c.harga_usd) : null, value_idr: ok ? idrMoney(c.nilai_idr) : null, pnl_pct: ok ? pctStr(c.pnl_persen) : null, price_as_of: null } };
  });
  const sOk = stocks.filter(function (x) { return x.ok; });
  const cOk = crypto.filter(function (x) { return x.ok; });
  const totalPos = stocks.length + crypto.length;
  const valued = sOk.length + cOk.length;
  if (valued < totalPos) reasons.push('price_missing');
  if (fx === null && crypto.length) reasons.push('fx_missing');
  const sumOf = function (arr, f) { return arr.reduce(function (a, x) { return a + (isNum(f(x.raw)) ? f(x.raw) : 0); }, 0); };
  const sheetVal = function (metrik, seg) { return R[metrik] && isNum(R[metrik][seg]) ? R[metrik][seg] : null; };
  const stocksFull = sOk.length === stocks.length;
  const cryptoFull = cOk.length === crypto.length;
  // Segmen lengkap: angka sheet apa adanya (paritas dengan Chat). Segmen sebagian: dihitung dari posisi ternilai saja.
  const segStocks = {
    cost_active: stocksFull ? sheetVal(METRIK.cost_active, 'saham') : sumOf(sOk, function (x) { return x.modal_aktif_idr; }),
    value_now: stocksFull ? sheetVal(METRIK.value_now, 'saham') : sumOf(sOk, function (x) { return x.nilai_idr; }),
    unrealized: stocksFull ? sheetVal(METRIK.unrealized, 'saham') : sumOf(sOk, function (x) { return x.pnl_idr; })
  };
  const segCrypto = {
    cost_active: cryptoFull ? sheetVal(METRIK.cost_active, 'crypto') : (fx === null ? null : sumOf(cOk, function (x) { return x.modal_aktif_usd; }) * fx),
    value_now: cryptoFull ? sheetVal(METRIK.value_now, 'crypto') : sumOf(cOk, function (x) { return x.nilai_idr; }),
    unrealized: cryptoFull ? sheetVal(METRIK.unrealized, 'crypto') : (fx === null ? null : sumOf(cOk, function (x) { return x.pnl_usd; }) * fx)
  };
  const rzS = sheetVal(METRIK.realized, 'saham'); const rzC = sheetVal(METRIK.realized, 'crypto');
  const dvS = sheetVal(METRIK.dividends, 'saham'); const dvC = sheetVal(METRIK.dividends, 'crypto');
  const add = function (a, b) { return a === null || b === null ? null : a + b; };
  const seg = function (s, rz, dv, full, sheetTr) {
    const tr = full && sheetTr !== null ? sheetTr : add(add(s.unrealized, rz), dv);
    return { cost_active: idrMoney(s.cost_active), value_now: idrMoney(s.value_now), unrealized: idrMoney(s.unrealized), realized: idrMoney(rz), dividends: idrMoney(dv), total_return: idrMoney(tr) };
  };
  const overview = {
    stocks: seg(segStocks, rzS, dvS, stocksFull, sheetVal(METRIK.total_return, 'saham')),
    crypto: seg(segCrypto, rzC, dvC, cryptoFull, sheetVal(METRIK.total_return, 'crypto'))
  };
  const whole = stocksFull && cryptoFull;
  const tot = function (k) { return add(segStocks[k], segCrypto[k]); };
  const totalSegment = { cost_active: whole ? sheetVal(METRIK.cost_active, 'total') : tot('cost_active'), value_now: whole ? sheetVal(METRIK.value_now, 'total') : tot('value_now'), unrealized: whole ? sheetVal(METRIK.unrealized, 'total') : tot('unrealized') };
  overview.total = seg(totalSegment, add(rzS, rzC), add(dvS, dvC), whole, sheetVal(METRIK.total_return, 'total'));
  if (whole && sheetVal(METRIK.realized, 'total') !== null) overview.total.realized = idrMoney(sheetVal(METRIK.realized, 'total'));
  if (whole && sheetVal(METRIK.dividends, 'total') !== null) overview.total.dividends = idrMoney(sheetVal(METRIK.dividends, 'total'));

  // Bagian dividen dan realisasi: gagal -> null + section_failed (bagian lain tetap).
  let dividends = null;
  const dv = res.dividends;
  if (sectionOk(dv) && Array.isArray(dv.transaksi) && Array.isArray(dv.per_ticker)) {
    if (rowsSkipped(dv)) reasons.push('rows_skipped');
    dividends = {
      total: idrMoney(dv.total_idr),
      by_symbol: dv.per_ticker.map(function (t) { return { symbol: t.ticker, total: idrMoney(t.total_idr) }; }),
      items: dv.transaksi.slice().reverse().map(function (t) { return { date: t.tanggal, symbol: t.ticker, lots: qtyStr(t.lot), per_share: idrMoney(t.per_lembar), total: idrMoney(t.total) }; }),
      items_total: dv.jumlah,
      items_truncated: isNum(dv.jumlah) && dv.jumlah > dv.transaksi.length
    };
  } else reasons.push('section_failed:dividends');
  let realized = null;
  const rl = res.realized;
  if (sectionOk(rl) && Array.isArray(rl.transaksi) && rl.total_terealisasi_sheet) {
    if (rowsSkipped(rl)) reasons.push('rows_skipped');
    realized = {
      total: idrMoney(rl.total_terealisasi_sheet.total_idr),
      items: rl.transaksi.slice().reverse().map(function (t) { return { date: t.tanggal, symbol: t.ticker, asset_type: t.jenis === 'crypto' ? 'crypto' : 'stock', quantity: qtyStr(t.jumlah), pnl: idrMoney(t.jenis === 'crypto' ? t.pnl_idr : t.pnl) }; }),
      items_total: rl.jumlah_penjualan,
      items_truncated: isNum(rl.jumlah_penjualan) && rl.jumlah_penjualan > rl.transaksi.length
    };
  } else reasons.push('section_failed:realized');

  const payload = {
    overview: overview,
    coverage: { total_positions: totalPos, valued_positions: valued, measured: valued < totalPos },
    fx: { pair: 'USD/IDR', rate: rateStr(fx), as_of: null },
    stocks: stocks.map(function (x) { return x.out; }),
    crypto: crypto.map(function (x) { return x.out; }),
    dividends: dividends,
    realized: realized
  };
  const nowIso = new Date(ctx.nowMs).toISOString();
  const empty = totalPos === 0 && dividends && dividends.items.length === 0 && realized && realized.items.length === 0 && reasons.length === 0;
  const status = empty ? 'empty' : (reasons.length ? 'partial' : 'ok');
  // Sheet tidak menyimpan waktu harga/kurs: waktu = null, sehingga kesegaran = unknown (aturan §6.2).
  const freshness = freshnessOf({ need_crypto: crypto.length > 0, need_stock: stocks.length > 0, need_fx: crypto.length > 0, crypto_prices: null, stock_prices: null, fx: null }, ctx.nowMs);
  return { http_status: 200, envelope: makeEnvelope({ schema: SCHEMA[op], nowMs: ctx.nowMs, status: status, reasons: reasons, sourceAsOf: { journal: nowIso, prices: null, fx: null }, freshness: freshness, payload: payload, hashFn: ctx.hashFn }) };
}

// ---------- titik masuk proyeksi ----------
// req: hasil validateRequest (ok). results: { cashflow, summary, dividends, realized } (keluaran tool Query apa adanya).
function project(req, results, ctx) {
  if (!req || !req.ok) {
    const e = req && req.error ? req.error : { code: 'invalid_request', message: 'Permintaan tidak valid.' };
    return errorResult(req && req.op, ctx, e.code, e.message);
  }
  if (req.op === 'finance.summary') return projectSummary(req, results.cashflow, ctx);
  if (req.op === 'finance.transactions') return projectTransactions(req, results.cashflow, ctx);
  if (req.op === 'finance.transaction') return projectTransaction(req, results.cashflow, ctx);
  return projectPortfolio(req, results, ctx);
}
// @end

module.exports = { UUID_RE, OPS, SCHEMA, idrMoney, usdMoney, qtyStr, pctStr, rateStr, wibToday, periodRange, tradingDaysBetween, freshnessOf, verifySignature, validateRequest, makeEnvelope, project };
