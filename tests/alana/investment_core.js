'use strict';
// Core v0.3.13: logika murni jurnal investasi (validasi catat, ID, baris tulis, FIFO, query baca).
// Disalin ke node Code Hyera Tool - Investment Query / Log Investment; ubah di sini dulu, uji, lalu salin.

const MIN_ROW = { 'Crypto Beli': 2, 'Crypto Jual': 85, 'Saham Beli': 2, 'Saham Jual': 8, 'Saham Dividen': 11 };
const ID_PREFIX = { buy_crypto: 'BELI-', buy_stock: 'SBELI-', dividend: 'SDIV-', sell_crypto: 'JUAL-', sell_stock: 'SJUAL-' };
const SHEET_OF = { buy_crypto: 'Crypto Beli', buy_stock: 'Saham Beli', dividend: 'Saham Dividen', sell_crypto: 'Crypto Jual', sell_stock: 'Saham Jual' };
const LAST_COL = { buy_crypto: 'F', buy_stock: 'F', dividend: 'E' };

function normTicker(s) {
  return String(s == null ? '' : s).toUpperCase().replace(/[^A-Z0-9]/g, '');
}

function toNum(v) {
  if (typeof v === 'number') return isFinite(v) ? v : null;
  const s = String(v == null ? '' : v).trim().split(' ').join('');
  if (!/^-?[0-9]+([.][0-9]+)?$/.test(s)) return null;
  const n = Number(s);
  return isFinite(n) ? n : null;
}

function todayWib(nowMs) {
  const d = new Date((nowMs == null ? Date.now() : nowMs) + 7 * 3600 * 1000);
  return d.toISOString().slice(0, 10);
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

// colA: nilai kolom A dari baris 1 (indeks 0 = header). Mengembalikan nomor ID berikutnya.
function nextId(colA, prefix) {
  let max = 0;
  (colA || []).forEach(function (v) {
    const s = String(v == null ? '' : v).trim();
    if (s.indexOf(prefix) === 0 && /^[0-9]+$/.test(s.slice(prefix.length))) max = Math.max(max, Number(s.slice(prefix.length)));
  });
  const n = max + 1;
  return prefix + (n < 10 ? '00' : n < 100 ? '0' : '') + n;
}

// Baris tulis = baris sesudah baris terakhir yang kolom A-nya terisi, tidak di atas baris awal formula.
function targetRow(colA, minRow) {
  let last = 1;
  (colA || []).forEach(function (v, i) {
    if (String(v == null ? '' : v).trim() !== '') last = i + 1;
  });
  return Math.max(last + 1, minRow);
}

function round(n, d) {
  const f = Math.pow(10, d);
  return Math.round((n + Number.EPSILON) * f) / f;
}

// aksi: buy_crypto | buy_stock | dividend. ctx: { today, known_tickers (array ticker pada sheet Beli yang sesuai) }
function validateLog(aksi, i, ctx) {
  const errors = [];
  const notes = [];
  if (!ID_PREFIX[aksi] || !LAST_COL[aksi]) return { valid: false, errors: ['Aksi tidak dikenal: ' + aksi + '.'], notes: notes };
  const ticker = normTicker(i.ticker);
  if (!ticker) errors.push('Ticker wajib diisi.');
  const tanggal = String(i.tanggal == null ? '' : i.tanggal).trim() || ctx.today;
  if (!validIsoDate(tanggal)) errors.push('Tanggal harus YYYY-MM-DD yang valid.');
  const jumlah = toNum(i.jumlah);
  const harga = toNum(i.harga);
  const total = i.total === '' || i.total == null ? null : toNum(i.total);
  const known = (ctx.known_tickers || []).indexOf(ticker) >= 0;

  if (aksi === 'dividend') {
    const lot = jumlah;
    const per = toNum(i.dividen_per_lembar);
    if (lot === null || lot <= 0 || Math.floor(lot) !== lot) errors.push('Jumlah lot harus bilangan bulat positif.');
    if (per === null || per <= 0) errors.push('Dividen per lembar harus angka positif.');
    if (ticker && !known) errors.push('Ticker ' + ticker + ' belum pernah dibeli di Saham Beli; dividen tidak dicatat.');
    return { valid: errors.length === 0, errors: errors, notes: notes, aksi: aksi, sheet: SHEET_OF[aksi], ticker: ticker,
      values: errors.length ? null : [tanggal, ticker, lot, per] };
  }

  if (jumlah === null || jumlah <= 0) errors.push(aksi === 'buy_stock' ? 'Jumlah lot harus angka positif.' : 'Jumlah koin harus angka positif.');
  if (aksi === 'buy_stock' && jumlah !== null && Math.floor(jumlah) !== jumlah) errors.push('Jumlah lot harus bilangan bulat.');
  if (harga === null || harga <= 0) errors.push('Harga beli harus angka positif.');
  if (i.total != null && i.total !== '' && (total === null || total <= 0)) errors.push('Total harus angka positif bila disebut.');
  if (errors.length) return { valid: false, errors: errors, notes: notes };
  let tot = total;
  if (tot === null) tot = aksi === 'buy_stock' ? Math.round(harga * jumlah * 100) : round(harga * jumlah, 2);
  else notes.push('Total memakai angka dari user.');
  if (!known) notes.push('Ticker ' + ticker + ' belum pernah ada di ' + SHEET_OF[aksi] + '; dicatat sebagai pembelian pertama.');
  return { valid: true, errors: errors, notes: notes, aksi: aksi, sheet: SHEET_OF[aksi], ticker: ticker,
    values: [tanggal, ticker, harga, jumlah, tot] };
}

// Susun baris tulis: id + values. Mengembalikan rentang A{n}:{last}{n} dan nilai baris.
function planWrite(aksi, colA, valid, plannedId) {
  const sheet = SHEET_OF[aksi];
  const id = plannedId || nextId(colA, ID_PREFIX[aksi]);
  const row = targetRow(colA, MIN_ROW[sheet]);
  return { id: id, row: row, sheet: sheet, range: "'" + sheet + "'!A" + row + ':' + LAST_COL[aksi] + row, values: [id].concat(valid.values) };
}

// openLots: [{id_beli, tanggal(ISO), sisa}] untuk satu ticker; qty > 0. Satuan terkecil 1e-8 agar tidak ada selisih pembulatan.
function allocateFifo(openLots, qty) {
  const U = 1e8;
  let need = Math.round(qty * U);
  const lots = (openLots || []).slice().sort(function (a, b) {
    return a.tanggal < b.tanggal ? -1 : a.tanggal > b.tanggal ? 1 : (a.id_beli < b.id_beli ? -1 : a.id_beli > b.id_beli ? 1 : 0);
  });
  const allocations = [];
  lots.forEach(function (l) {
    if (need <= 0) return;
    const have = Math.round(l.sisa * U);
    if (have <= 0) return;
    const take = Math.min(have, need);
    allocations.push({ id_beli: l.id_beli, qty: take / U });
    need -= take;
  });
  return { allocations: allocations, kurang: need / U };
}

const NUM = function (v) { return typeof v === 'number' && isFinite(v); };

// sheets: { 'Crypto Beli': rows[], ... } nilai UNFORMATTED (baris 1 = header). Mengembalikan {status, ...}.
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

module.exports = { MIN_ROW, ID_PREFIX, SHEET_OF, LAST_COL, normTicker, toNum, todayWib, serialToIso, validIsoDate, nextId, targetRow, validateLog, planWrite, allocateFifo, queryInvestment };
