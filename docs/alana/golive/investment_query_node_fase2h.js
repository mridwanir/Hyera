// v0.3.13 I1 + F2H (F-ALANA-99/107: rupiah bulat): tool baca investasi R0, tanpa LLM. Sinkron dengan tests/alana/investment_core.js (queryInvestment).
function normTicker(s) {
  return String(s == null ? '' : s).toUpperCase().replace(/[^A-Z0-9]/g, '');
}
function serialToIso(v) {
  if (typeof v === 'string' && /^[0-9]{4}-[0-9]{2}-[0-9]{2}/.test(v)) return v.slice(0, 10);
  const n = Number(v);
  if (!isFinite(n) || n < 20000 || n > 80000) return null;
  return new Date(Date.UTC(1899, 11, 30) + Math.floor(n) * 86400000).toISOString().slice(0, 10);
}
function validIsoDate(s) {
  if (!/^[0-9]{4}-[0-9]{2}-[0-9]{2}$/.test(s)) return false;
  const d = new Date(s + 'T00:00:00Z');
  return !isNaN(d.getTime()) && d.toISOString().slice(0, 10) === s;
}
function round(n, d) {
  const f = Math.pow(10, d);
  return Math.round((n + Number.EPSILON) * f) / f;
}
const NUM = function (v) { return typeof v === 'number' && isFinite(v); };
function queryInvestment(mode, p, sheets) {
  p = p || {};
  const ticker = p.ticker ? normTicker(p.ticker) : '';
  const jenis = String(p.jenis || '').toLowerCase();
  const from = p.date_from || '';
  const to = p.date_to || '';
  let skipped = 0;
  const inRange = function (d) { return d && (!from || d >= from) && (!to || d <= to); };
  const want = function (kind) { return !jenis || jenis === kind; };
  const sel = function (t) { return !ticker || t === ticker; };

  function buys(sheet, kind) {
    const out = [];
    (sheets[sheet] || []).slice(1).forEach(function (r) {
      if (!r || String(r[0] == null ? '' : r[0]).trim() === '') return;
      const d = serialToIso(r[1]);
      if (!d || !NUM(r[4]) || !NUM(r[5]) || !r[2]) { skipped++; return; }
      out.push({ jenis: kind, id: r[0], tanggal: d, ticker: normTicker(r[2]), harga: r[3], jumlah: r[4], total: r[5], terjual: r[6], sisa: r[7], status: r[8], sisa_modal: r[9] });
    });
    return out;
  }
  function sells(sheet, kind) {
    const out = [];
    (sheets[sheet] || []).slice(1).forEach(function (r) {
      if (!r || String(r[0] == null ? '' : r[0]).trim() === '') return;
      const d = serialToIso(r[1]);
      if (!d || !NUM(r[4]) || !NUM(r[6]) || !r[3]) { skipped++; return; }
      const o = { jenis: kind, id: r[0], tanggal: d, id_beli: r[2], ticker: normTicker(r[3]), jumlah: r[4], harga: r[5], total: r[6], modal: r[7], pnl: r[9], pnl_persen: r[10] };
      if (kind === 'crypto') { o.kurs_idr = r[11]; o.pnl_idr = r[12]; }
      out.push(o);
    });
    return out;
  }
  function divs() {
    const out = [];
    (sheets['Saham Dividen'] || []).slice(1).forEach(function (r) {
      if (!r || String(r[0] == null ? '' : r[0]).trim() === '') return;
      const d = serialToIso(r[1]);
      if (!d || !NUM(r[3]) || !NUM(r[5]) || !r[2]) { skipped++; return; }
      out.push({ id: r[0], tanggal: d, ticker: normTicker(r[2]), lot: r[3], per_lembar: r[4], total: r[5] });
    });
    return out;
  }
  const done = function (data) {
    const st = skipped > 0 ? 'partial' : 'ok';
    return Object.assign({ status: st, mode: mode, statusData: { baris_dilewati: skipped },
      pesan: st === 'partial' ? 'Sebagian baris tidak terbaca (' + skipped + '); sebut angka dengan peringatan.' : 'Data dibaca dari sheet; angka dari formula sheet.' }, data);
  };

  if (['summary', 'positions', 'history', 'realized', 'dividends'].indexOf(mode) < 0) return { status: 'invalid', mode: mode, pesan: 'Mode harus summary, positions, history, realized, atau dividends.' };
  if ((from && !validIsoDate(from)) || (to && !validIsoDate(to))) return { status: 'invalid', mode: mode, pesan: 'Tanggal harus YYYY-MM-DD.' };

  if (mode === 'summary') {
    const pt = sheets['Portofolio Total'] || [];
    const cp = sheets['CryptoPortofolio'] || [];
    const ps = sheets['Portofolio Saham'] || [];
    if (!pt.length) return { status: 'error', mode: mode, pesan: 'Portofolio Total tidak terbaca; jangan menyebut angka.' };
    // F-ALANA-107: rupiah selalu bulat (formula sheet bisa menghasilkan pecahan, mis. 12345678,52); baris kurs/persen tidak dibulatkan.
    const rp = function (v) { return NUM(v) ? Math.round(v) : v; };
    const ringkas = pt.slice(1).filter(function (r) { return r && r[0]; }).map(function (r) { const raw = /kurs|persen|%/i.test(String(r[0])); const f = raw ? function (v) { return v; } : rp; return { metrik: r[0], saham: f(r[1]), crypto: f(r[2]), total: f(r[3]) }; });
    const kurs = (pt[7] || [])[1];
    const crypto = [];
    cp.slice(3).forEach(function (r) {
      if (!r || !r[0]) return;
      if (!NUM(r[1])) { skipped++; return; }
      crypto.push({ ticker: r[0], sisa_koin: r[1], modal_aktif_usd: r[2], avg_buy_usd: r[3], harga_usd: r[4], nilai_usd: r[5], pnl_usd: r[6], nilai_idr: rp(r[7]), pnl_persen: r[8] });
    });
    const saham = [];
    ps.slice(2).forEach(function (r) {
      if (!r || !r[0]) return;
      if (!NUM(r[1])) { skipped++; return; }
      saham.push({ ticker: r[0], sisa_lot: r[1], modal_aktif_idr: rp(r[2]), avg_buy_idr: rp(r[3]), harga_idr: rp(r[4]), nilai_idr: rp(r[5]), pnl_idr: rp(r[6]), pnl_persen: r[7] });
    });
    return done({ ringkasan: ringkas, kurs_usd_idr: kurs, crypto: ticker ? crypto.filter(function (x) { return x.ticker === ticker; }) : crypto, saham: ticker ? saham.filter(function (x) { return x.ticker === ticker; }) : saham });
  }
  if (mode === 'positions') {
    const lots = [];
    if (want('crypto')) buys('Crypto Beli', 'crypto').forEach(function (b) { lots.push(b); });
    if (want('saham')) buys('Saham Beli', 'saham').forEach(function (b) { lots.push(b); });
    const open = lots.filter(function (b) { return sel(b.ticker) && (b.status === 'Open' || b.status === 'Partial'); });
    const per = {};
    open.forEach(function (b) {
      const k = b.jenis + ':' + b.ticker;
      per[k] = per[k] || { jenis: b.jenis, ticker: b.ticker, lot_terbuka: [], sisa: 0 };
      per[k].lot_terbuka.push({ id: b.id, tanggal: b.tanggal, sisa: b.sisa, status: b.status, sisa_modal: b.sisa_modal });
      per[k].sisa = round(per[k].sisa + (NUM(b.sisa) ? b.sisa : 0), 8);
    });
    return done({ posisi: Object.keys(per).map(function (k) { return per[k]; }) });
  }
  if (mode === 'history') {
    let rows = [];
    if (want('crypto')) { rows = rows.concat(buys('Crypto Beli', 'crypto').map(function (b) { return Object.assign({ tipe: 'beli' }, b); })); rows = rows.concat(sells('Crypto Jual', 'crypto').map(function (b) { return Object.assign({ tipe: 'jual' }, b); })); }
    if (want('saham')) { rows = rows.concat(buys('Saham Beli', 'saham').map(function (b) { return Object.assign({ tipe: 'beli' }, b); })); rows = rows.concat(sells('Saham Jual', 'saham').map(function (b) { return Object.assign({ tipe: 'jual' }, b); })); }
    rows = rows.filter(function (r) { return sel(r.ticker) && (!(from || to) || inRange(r.tanggal)); });
    rows.sort(function (a, b) { return a.tanggal < b.tanggal ? 1 : a.tanggal > b.tanggal ? -1 : (a.id < b.id ? 1 : -1); });
    return done({ jumlah_transaksi: rows.length, transaksi: rows.slice(0, 50) });
  }
  if (mode === 'realized') {
    let rows = [];
    if (want('crypto')) rows = rows.concat(sells('Crypto Jual', 'crypto'));
    if (want('saham')) rows = rows.concat(sells('Saham Jual', 'saham'));
    rows = rows.filter(function (r) { return sel(r.ticker) && (!(from || to) || inRange(r.tanggal)); });
    const per = {};
    rows.forEach(function (r) {
      const k = r.jenis + ':' + r.ticker;
      per[k] = per[k] || { jenis: r.jenis, ticker: r.ticker, n: 0, pnl_asli: 0, pnl_idr: 0 };
      per[k].n++;
      per[k].pnl_asli = round(per[k].pnl_asli + (NUM(r.pnl) ? r.pnl : 0), 4);
      per[k].pnl_idr = Math.round(per[k].pnl_idr + (r.jenis === 'crypto' ? (NUM(r.pnl_idr) ? r.pnl_idr : 0) : (NUM(r.pnl) ? r.pnl : 0)));
    });
    const t = (sheets['Portofolio Total'] || [])[4] || [];
    return done({ per_ticker: Object.keys(per).map(function (k) { return per[k]; }), jumlah_penjualan: rows.length,
      total_terealisasi_sheet: ticker || from || to ? undefined : { saham_idr: t[1], crypto_idr: t[2], total_idr: t[3] },
      transaksi: rows.slice(-50), catatan: 'pnl_asli: USD untuk crypto, IDR untuk saham; pnl_idr: IDR.' });
  }
  const dv = divs().filter(function (r) { return sel(r.ticker) && (!(from || to) || inRange(r.tanggal)); });
  const perT = {};
  dv.forEach(function (r) { perT[r.ticker] = (perT[r.ticker] || 0) + r.total; });
  return done({ jumlah: dv.length, total_idr: Math.round(dv.reduce(function (s, r) { return s + r.total; }, 0)),
    per_ticker: Object.keys(perT).map(function (k) { return { ticker: k, total_idr: Math.round(perT[k]) }; }), transaksi: dv.slice(-50) });
}
const i = $('When Executed by Another Workflow').first().json || {};
const mode = String(i.mode || 'summary').trim().toLowerCase();
const raw = $input.first().json || {};
if (raw.error || !Array.isArray(raw.valueRanges)) {
  return [{ json: { status: 'error', mode: mode, pesan: 'Sheet investasi gagal dibaca. JANGAN menyebut angka dan JANGAN bilang tidak ada transaksi; sampaikan bahwa data belum bisa dibaca.' } }];
}
const sheets = {};
raw.valueRanges.forEach(function (vr) {
  const m = String(vr.range || '').match(/^'?([^'!]+)'?!/);
  if (m) sheets[m[1]] = vr.values || [];
});
const need = ['Crypto Beli', 'Crypto Jual', 'Saham Beli', 'Saham Jual', 'Saham Dividen', 'Portofolio Total', 'CryptoPortofolio', 'Portofolio Saham'];
const missing = need.filter(function (n) { return !sheets[n] || sheets[n].length === 0; });
if (missing.length) {
  return [{ json: { status: 'error', mode: mode, pesan: 'Sheet tidak terbaca: ' + missing.join(', ') + '. JANGAN menyebut angka.' } }];
}
return [{ json: queryInvestment(mode, { ticker: i.ticker, jenis: i.jenis, date_from: i.date_from, date_to: i.date_to }, sheets) }];
