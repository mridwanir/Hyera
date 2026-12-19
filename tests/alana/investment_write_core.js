'use strict';
// Core v0.3.13 Fase 2: jual FIFO, tukar koin, pratinjau konfirmasi, cek duplikat, verifikasi baca-ulang, penjaga cashflow.
// Disalin ke node Code "Prepare" / "Verify Rows" Hyera Tool - Log Investment v2 (lihat build_prepare_code.js).
// Tanpa backslash, backtick, atau template literal supaya aman dipakai di node Code.
/*REQ*/const { MIN_ROW, ID_PREFIX, SHEET_OF, normTicker, toNum, todayWib, validIsoDate, nextId, targetRow, validateLog, allocateFifo } = require('./investment_core.js');

const NL = String.fromCharCode(10);
const CONF_TYPES = ['log_investment', 'investment_sell'];
const AKSI_OK = ['buy_crypto', 'buy_stock', 'dividend', 'sell_crypto', 'sell_stock', 'swap_crypto', 'delete_entry', 'correct_entry'];
const ENTRY_SHEET = { BELI: 'Crypto Beli', SBELI: 'Saham Beli', JUAL: 'Crypto Jual', SJUAL: 'Saham Jual', SDIV: 'Saham Dividen' };
const ARROW = ' ' + String.fromCharCode(8594) + ' ';
const DEL_INTENT = /(hapus|dihapus|menghapus|hapuskan|batalkan|dibatalkan|koreksi|dikoreksi|mengoreksi|salah catat|salah input|salah ketik|harusnya|seharusnya|ralat|ganti jadi|diganti jadi|ubah jadi|diubah jadi)/;
const COLS = {
  'Crypto Beli': ['ID_Beli', 'Tanggal_Beli', 'Ticker', 'Harga_Beli_USD', 'Jumlah_Koin_Beli', 'Total_Modal_USD', 'Jumlah_Koin_Terjual', 'Sisa_Koin', 'Status_Posisi', 'Sisa_Modal_Usd'],
  'Saham Beli': ['ID_Beli', 'Tanggal_Beli', 'Ticker', 'Harga_Beli_IDR', 'Lot_Beli', 'Total_Modal_IDR', 'Lot_Terjual', 'Sisa_Lot', 'Status_Posisi', 'Sisa_Modal_IDR'],
  'Saham Dividen': ['ID_Dividen', 'Tanggal_Cair', 'Ticker', 'Jumlah_Lot', 'Dividen_Per_Lembar_IDR', 'Total_Dividen_IDR'],
  'Crypto Jual': ['ID_Jual', 'Tanggal_Jual', 'ID_Beli', 'Ticker', 'Jumlah_Koin_Jual', 'Harga_Jual_USD', 'Total_Terima_USD', 'Modal_USD', 'Kolom_I', 'PnL_USD', 'PnL_Persen', 'Kurs_IDR', 'PnL_IDR'],
  'Saham Jual': ['ID_Jual', 'Tanggal_Jual', 'ID_Beli', 'Ticker', 'Lot_Jual', 'Harga_Jual_IDR', 'Total_Terima_IDR', 'Modal_IDR', 'Kolom_I', 'PnL_IDR', 'PnL_Persen']
};
const FORMULA_IDX = { 'Crypto Beli': [6, 7, 8, 9], 'Saham Beli': [6, 7, 8, 9], 'Saham Dividen': [5], 'Crypto Jual': [3, 7, 8, 9, 10, 12], 'Saham Jual': [3, 7, 8, 9, 10] };
const READ_LAST = { 'Crypto Beli': 'J', 'Saham Beli': 'J', 'Saham Dividen': 'F', 'Crypto Jual': 'M', 'Saham Jual': 'K' };

function round(n, d) { const f = Math.pow(10, d); return Math.round((n + Number.EPSILON) * f) / f; }
function colAOf(rows) { return (rows || []).map(function (r) { return r && r[0] != null ? String(r[0]) : ''; }); }
function q(sheet) { return "'" + sheet + "'!"; }
function dot(s) { return String(s).split('').reverse().join('').replace(/([0-9]{3})(?=[0-9])/g, '$1.').split('').reverse().join(''); }
function idr(n) { const r = Math.round(n); return (r < 0 ? '-Rp' : 'Rp') + dot(String(Math.abs(r))); }
function idrDec(n) {
  const r = round(n, 2);
  if (Math.round(r) === r) return idr(r);
  const f = String(Math.round((r - Math.floor(r)) * 100));
  return 'Rp' + dot(String(Math.floor(r))) + ',' + (f.length < 2 ? '0' + f : f).replace(/0$/, '');
}
function usd(n) { return round(n, 2) + ' USD'; }
function coin(n) { return String(round(n, 8)); }

// k ID berurutan dari nomor terbesar yang ada.
function idSeq(colA, prefix, k) {
  const out = [];
  let cur = nextId(colA, prefix);
  for (let n = 0; n < k; n++) {
    out.push(cur);
    const num = Number(cur.slice(prefix.length)) + 1;
    cur = prefix + (num < 10 ? '00' : num < 100 ? '0' : '') + num;
  }
  return out;
}

// Lot terbuka satu ticker dari baris sheet Beli (baris 1 = header). Kolom: 0 ID, 1 tanggal, 2 ticker, 7 sisa, 8 status.
function openLotsOf(rows, ticker, serialToIsoFn) {
  const lots = [];
  (rows || []).slice(1).forEach(function (r) {
    if (!r || String(r[0] == null ? '' : r[0]).trim() === '') return;
    if (normTicker(r[2]) !== ticker) return;
    const sisa = typeof r[7] === 'number' ? r[7] : toNum(r[7]);
    if (sisa === null || sisa <= 0) return;
    if (r[8] !== 'Open' && r[8] !== 'Partial') return;
    let tgl = r[1];
    if (typeof tgl === 'number') tgl = new Date(Date.UTC(1899, 11, 30) + Math.floor(tgl) * 86400000).toISOString().slice(0, 10);
    lots.push({ id_beli: String(r[0]), tanggal: String(tgl), sisa: sisa });
  });
  return lots;
}

function rowObj(sheet, id, row, writes, extra) {
  const o = { sheet: sheet, id: id, row: row, writes: writes, check: q(sheet) + 'A' + row + ':A' + row, readback: q(sheet) + 'A' + row + ':' + READ_LAST[sheet] + row };
  return Object.assign(o, extra || {});
}

function buyRow(sheet, id, row, values, last) {
  return rowObj(sheet, id, row, [{ range: q(sheet) + 'A' + row + ':' + last + row, values: [[id].concat(values)] }]);
}

function sellRow(isCrypto, id, row, tanggal, idBeli, qty, harga, total, kurs) {
  const sheet = isCrypto ? 'Crypto Jual' : 'Saham Jual';
  const w = [{ range: q(sheet) + 'A' + row + ':C' + row, values: [[id, tanggal, idBeli]] }, { range: q(sheet) + 'E' + row + ':G' + row, values: [[qty, harga, total]] }];
  if (isCrypto) w.push({ range: q(sheet) + 'L' + row + ':L' + row, values: [[kurs]] });
  return rowObj(sheet, id, row, w);
}

// req: {aksi,tanggal,ticker,harga,jumlah,total,dividen_per_lembar,koin_ke,jumlah_ke,biaya}; sheets: nama -> baris; ctx: {today, kurs}
function buildPlan(req, sheets, ctx) {
  const aksi = String(req.aksi || '').trim().toLowerCase();
  const notes = [];
  if (AKSI_OK.indexOf(aksi) < 0) return { valid: false, errors: ['Aksi tidak dikenal: ' + aksi + '. Pakai buy_crypto, buy_stock, dividend, sell_crypto, sell_stock, swap_crypto, delete_entry, atau correct_entry.'], notes: notes };
  if (aksi === 'delete_entry' || aksi === 'correct_entry') return buildEntryPlan(req, sheets, ctx);
  const tanggal = String(req.tanggal == null ? '' : req.tanggal).trim() || ctx.today;
  const ticker = normTicker(req.ticker);
  const known = function (sheet) { return (sheets[sheet] || []).slice(1).map(function (r) { return normTicker(r && r[2]); }).filter(Boolean); };

  if (aksi === 'buy_crypto' || aksi === 'buy_stock' || aksi === 'dividend') {
    const belSheet = aksi === 'buy_crypto' ? 'Crypto Beli' : 'Saham Beli';
    const v = validateLog(aksi, req, { today: ctx.today, known_tickers: known(belSheet) });
    if (!v.valid) return { valid: false, errors: v.errors, notes: v.notes };
    const sheet = SHEET_OF[aksi];
    const colA = colAOf(sheets[sheet]);
    const id = nextId(colA, ID_PREFIX[aksi]);
    const row = targetRow(colA, MIN_ROW[sheet]);
    const last = aksi === 'dividend' ? 'E' : 'F';
    const vals = v.values;
    let label;
    if (aksi === 'buy_crypto') label = 'Beli ' + coin(vals[3]) + ' ' + v.ticker + ' @ ' + vals[2] + ' USD, total ' + usd(vals[4]);
    else if (aksi === 'buy_stock') label = 'Beli saham ' + v.ticker + ' ' + vals[3] + ' lot @ ' + idr(vals[2]) + ' per lembar, total ' + idr(vals[4]);
    else label = 'Dividen ' + v.ticker + ' ' + vals[2] + ' lot x ' + idrDec(vals[3]) + ' per lembar = ' + idr(vals[2] * 100 * vals[3]);
    return { valid: true, errors: [], notes: v.notes, aksi: aksi, tanggal: vals[0], kind: 'log_investment', values: vals, sheet: sheet, rows: [buyRow(sheet, id, row, vals.slice(0), last)],
      label: label, preview: label + ' (tanggal ' + vals[0] + ', sheet ' + sheet + ')', sig: null };
  }

  const errors = [];
  if (!ticker) errors.push('Ticker wajib diisi.');
  if (!validIsoDate(tanggal)) errors.push('Tanggal harus YYYY-MM-DD yang valid.');
  const qty = toNum(req.jumlah);
  const harga = toNum(req.harga);
  const total = req.total === '' || req.total == null ? null : toNum(req.total);
  const isSwap = aksi === 'swap_crypto';
  const isCrypto = aksi === 'sell_crypto' || isSwap;
  const stockSell = aksi === 'sell_stock';
  if (qty === null || qty <= 0) errors.push(stockSell ? 'Jumlah lot harus angka positif.' : 'Jumlah koin harus angka positif.');
  if (stockSell && qty !== null && Math.floor(qty) !== qty) errors.push('Jumlah lot harus bilangan bulat.');
  if (harga === null || harga <= 0) errors.push(isSwap ? 'Harga USD koin asal wajib dari user atau screenshot; tanyakan, jangan pakai harga hari ini.' : 'Harga jual harus angka positif.');
  if (req.total != null && req.total !== '' && (total === null || total <= 0)) errors.push('Total harus angka positif bila disebut.');
  let koinKe = '';
  let jumlahKe = null;
  let biaya = 0;
  let biayaKe = 0;
  if (isSwap) {
    koinKe = normTicker(req.koin_ke);
    jumlahKe = toNum(req.jumlah_ke);
    const b = req.biaya === '' || req.biaya == null ? 0 : toNum(req.biaya);
    if (!koinKe) errors.push('Koin tujuan wajib diisi.');
    if (koinKe && koinKe === ticker) errors.push('Koin asal dan tujuan tidak boleh sama.');
    if (jumlahKe === null || jumlahKe <= 0) errors.push('Jumlah koin tujuan harus angka positif.');
    if (b === null || b < 0) errors.push('Biaya harus angka nol atau positif (dalam koin asal).'); else biaya = b;
    const bk = req.biaya_ke === '' || req.biaya_ke == null ? 0 : toNum(req.biaya_ke);
    if (bk === null || bk < 0) errors.push('Biaya koin tujuan harus angka nol atau positif.'); else biayaKe = bk;
    if (total !== null) errors.push('Tukar koin tidak memakai total; sebut harga USD koin asal.');
  }
  if (isCrypto && !(ctx.kurs > 0)) errors.push('Kurs USDIDR tidak terbaca dari market_price; penjualan crypto tidak diproses.');
  if (errors.length) return { valid: false, errors: errors, notes: notes };

  const beliSheet = isCrypto ? 'Crypto Beli' : 'Saham Beli';
  const jualSheet = isCrypto ? 'Crypto Jual' : 'Saham Jual';
  const sellQty = round(qty + biaya, 8);
  const lots = openLotsOf(sheets[beliSheet], ticker);
  const have = round(lots.reduce(function (s, l) { return s + l.sisa; }, 0), 8);
  if (!lots.length) return { valid: false, errors: ['Tidak ada posisi terbuka ' + ticker + ' di ' + beliSheet + '; tidak dijual.'], notes: notes };
  const fifo = allocateFifo(lots, sellQty);
  if (fifo.kurang > 0) return { valid: false, errors: ['Jumlah jual ' + coin(sellQty) + ' ' + ticker + ' melebihi sisa ' + coin(have) + '; tidak ada yang ditulis.'], notes: notes };

  const colAJ = colAOf(sheets[jualSheet]);
  const ids = idSeq(colAJ, ID_PREFIX[aksi === 'sell_stock' ? 'sell_stock' : 'sell_crypto'], fifo.allocations.length);
  const row0 = targetRow(colAJ, MIN_ROW[jualSheet]);
  const rows = [];
  const lines = [];
  let accTotal = 0;
  fifo.allocations.forEach(function (a, k) {
    let t;
    if (total !== null && !isSwap) t = k === fifo.allocations.length - 1 ? round(total - accTotal, 2) : round(total * a.qty / sellQty, 2);
    else t = isCrypto ? round(a.qty * harga, 2) : Math.round(a.qty * harga * 100);
    accTotal = round(accTotal + t, 2);
    rows.push(sellRow(isCrypto, ids[k], row0 + k, tanggal, a.id_beli, a.qty, harga, t, ctx.kurs));
    lines.push('- ' + ids[k] + ' dari ' + a.id_beli + ': ' + coin(a.qty) + (isCrypto ? ' ' + ticker + ', ' + usd(t) : ' lot, ' + idr(t)));
  });
  let label;
  let sheetsTouched = [jualSheet];
  if (isSwap) {
    const totUsd = round(qty * harga, 2);
    const hargaKe = round(totUsd / jumlahKe, 8);
    const colAB = colAOf(sheets['Crypto Beli']);
    const idB = nextId(colAB, 'BELI-');
    const rowB = targetRow(colAB, MIN_ROW['Crypto Beli']);
    const bv = [tanggal, koinKe, hargaKe, jumlahKe, totUsd];
    rows.push(buyRow('Crypto Beli', idB, rowB, bv, 'F'));
    lines.push('- Beli ' + coin(jumlahKe) + ' ' + koinKe + ' @ ' + hargaKe + ' USD, total ' + usd(totUsd) + ' (ID baru ' + idB + ')');
    if (!known('Crypto Beli').some(function (t) { return t === koinKe; })) notes.push('Koin ' + koinKe + ' belum pernah ada di Crypto Beli; dicatat sebagai pembelian pertama.');
    if (biaya > 0) notes.push('Biaya ' + coin(biaya) + ' ' + ticker + ' ikut terjual (tidak menambah modal ' + koinKe + ').');
    if (biayaKe > 0) notes.push('Biaya ' + coin(biayaKe) + ' ' + koinKe + ' sudah terpotong dari jumlah diterima; jumlah dan modal ' + koinKe + ' memakai jumlah bersih.');
    sheetsTouched = [jualSheet, 'Crypto Beli'];
    label = 'Tukar ' + coin(qty) + ' ' + ticker + ' menjadi ' + coin(jumlahKe) + ' ' + koinKe + ' (harga ' + ticker + ' ' + harga + ' USD' + (biaya > 0 ? ', biaya ' + coin(biaya) + ' ' + ticker : '') + (biayaKe > 0 ? ', biaya ' + coin(biayaKe) + ' ' + koinKe + ' sudah terpotong dari jumlah diterima' : '') + ')';
  } else {
    label = 'Jual ' + coin(qty) + (isCrypto ? ' ' + ticker + ' @ ' + harga + ' USD' : ' lot ' + ticker + ' @ ' + idr(harga) + ' per lembar') + ' (' + fifo.allocations.length + ' baris, FIFO)';
  }
  const sig = JSON.stringify({ a: fifo.allocations.map(function (a) { return [a.id_beli, a.qty]; }), k: ctx.kurs || 0 });
  return { valid: true, errors: [], notes: notes, aksi: aksi, tanggal: tanggal, kind: 'investment_sell', values: null, sheet: jualSheet, sheets: sheetsTouched, rows: rows,
    label: label, preview: label + '. Rincian:' + NL + lines.join(NL), sig: sig };
}

function serialIso(v) {
  if (typeof v === 'string' && /^[0-9]{4}-[0-9]{2}-[0-9]{2}/.test(v)) return v.slice(0, 10);
  const n = Number(v);
  if (!isFinite(n) || n < 20000 || n > 80000) return null;
  return new Date(Date.UTC(1899, 11, 30) + Math.floor(n) * 86400000).toISOString().slice(0, 10);
}

// Cari baris jurnal yang sama (ticker + tanggal + jumlah), tanpa batas waktu. F-ALANA-100.
function findJournalDup(req, plan, sheets) {
  const aksi = req.aksi;
  const ticker = normTicker(req.ticker);
  let sheet; let ti; let qi; let qty;
  if (aksi === 'dividend') { sheet = 'Saham Dividen'; ti = 2; qi = 3; qty = toNum(req.jumlah); }
  else if (aksi === 'buy_crypto') { sheet = 'Crypto Beli'; ti = 2; qi = 4; qty = toNum(req.jumlah); }
  else if (aksi === 'buy_stock') { sheet = 'Saham Beli'; ti = 2; qi = 4; qty = toNum(req.jumlah); }
  else if (plan.rows && plan.rows[0] && plan.rows[0].writes && plan.rows[0].writes[1]) { sheet = plan.sheet; ti = 3; qi = 4; qty = plan.rows[0].writes[1].values[0][0]; }
  else return null;
  const rows = sheets[sheet] || [];
  for (let k = rows.length - 1; k >= 1; k--) {
    const r = rows[k];
    if (!r || String(r[0] == null ? '' : r[0]).trim() === '') continue;
    if (normTicker(r[ti]) !== ticker) continue;
    if (serialIso(r[1]) !== plan.tanggal) continue;
    const rq = typeof r[qi] === 'number' ? r[qi] : toNum(r[qi]);
    if (rq === null || qty === null || Math.abs(rq - qty) > 1e-9) continue;
    return { id: String(r[0]), sheet: sheet, row: k + 1 };
  }
  return null;
}

const COINS = ['BTC', 'ETH', 'BNB', 'PAXG', 'SOL', 'XRP', 'DOGE', 'USDT'];
const SWAP_WORDS = ['pake', 'pakai', 'memakai', 'menggunakan', 'tukar', 'ditukar', 'menukar', 'swap', 'convert', 'konversi'];
// Niat tukar koin: kata tukar/pakai + koin lain selain ticker. F-ALANA-102.
function swapIntent(text, ticker, knownCoins) {
  const toks = String(text == null ? '' : text).toLowerCase().replace(/[^a-z0-9]+/g, ' ').split(' ').filter(Boolean);
  const set = {};
  toks.forEach(function (x) { set[x] = true; });
  if (!SWAP_WORDS.some(function (w) { return set[w]; })) return false;
  const tk = String(ticker == null ? '' : ticker).toLowerCase();
  return COINS.concat(knownCoins || []).map(function (c) { return String(c).toLowerCase(); }).some(function (c) { return c && c !== tk && set[c]; });
}

function rowOfEntry(sheets, sheet, id) {
  const rows = sheets[sheet] || [];
  for (let k = 1; k < rows.length; k++) {
    if (rows[k] && String(rows[k][0] == null ? '' : rows[k][0]).trim() === id) return { r: rows[k], row: k + 1 };
  }
  return null;
}
function entryKind(sheet) { return sheet === 'Saham Dividen' ? 'dividen' : sheet.indexOf('Beli') > 0 ? 'beli' : 'jual'; }
function entryDesc(sheet, r) {
  const k = entryKind(sheet);
  const tgl = serialIso(r[1]) || String(r[1]);
  if (k === 'beli') return tgl + ' ' + normTicker(r[2]) + ' jumlah ' + r[4] + ' harga ' + r[3] + ' total ' + r[5];
  if (k === 'dividen') return tgl + ' ' + normTicker(r[2]) + ' ' + r[3] + ' lot x ' + r[4] + ' per lembar';
  return tgl + ' ' + normTicker(r[3]) + ' jumlah ' + r[4] + ' harga ' + r[5] + ' (dari ' + r[2] + ')';
}
function findEntries(req, sheets) {
  const jenis = String(req.jenis_entri == null ? '' : req.jenis_entri).trim().toLowerCase();
  const names = jenis === 'beli' ? ['Crypto Beli', 'Saham Beli'] : jenis === 'jual' ? ['Crypto Jual', 'Saham Jual'] : jenis === 'dividen' ? ['Saham Dividen'] : ['Crypto Beli', 'Saham Beli', 'Crypto Jual', 'Saham Jual', 'Saham Dividen'];
  const ticker = normTicker(req.ticker);
  const tgl = String(req.tanggal == null ? '' : req.tanggal).trim();
  const qty = req.jumlah === '' || req.jumlah == null ? null : toNum(req.jumlah);
  const out = [];
  names.forEach(function (sheet) {
    const rows = sheets[sheet] || [];
    const ti = entryKind(sheet) === 'jual' ? 3 : 2;
    const qi = entryKind(sheet) === 'dividen' ? 3 : 4;
    for (let k = 1; k < rows.length; k++) {
      const r = rows[k];
      if (!r || String(r[0] == null ? '' : r[0]).trim() === '') continue;
      if (normTicker(r[ti]) !== ticker) continue;
      if (tgl && serialIso(r[1]) !== tgl) continue;
      if (qty !== null) { const rq = typeof r[qi] === 'number' ? r[qi] : toNum(r[qi]); if (rq === null || Math.abs(rq - qty) > 1e-9) continue; }
      out.push({ sheet: sheet, id: String(r[0]).trim(), row: k + 1, r: r });
    }
  });
  return out;
}
function buildEntryPlan(req, sheets, ctx) {
  const aksi = String(req.aksi || '').trim().toLowerCase();
  const fail = function (m) { return { valid: false, errors: [m], notes: [] }; };
  const id0 = String(req.entry_id == null ? '' : req.entry_id).trim().toUpperCase();
  let hit = null;
  if (id0) {
    const m = id0.match(/^(BELI|SBELI|JUAL|SJUAL|SDIV)-[0-9]+$/);
    if (!m) return fail('ID ' + id0 + ' tidak dikenal. Format: BELI-001, SBELI-001, JUAL-001, SJUAL-001, atau SDIV-001.');
    const sheet = ENTRY_SHEET[m[1]];
    const f = rowOfEntry(sheets, sheet, id0);
    if (!f) return fail('ID ' + id0 + ' tidak ditemukan di ' + sheet + '.');
    hit = { sheet: sheet, id: id0, row: f.row, r: f.r };
  } else {
    if (!normTicker(req.ticker)) return fail('Sebut ID baris (mis. SBELI-006) atau ticker beserta tanggal/jumlah dan jenis (beli, jual, atau dividen).');
    const list = findEntries(req, sheets);
    if (list.length === 0) return fail('Tidak ada baris jurnal yang cocok dengan ticker, tanggal, jumlah, dan jenis yang disebut.');
    if (list.length > 1) return fail('Ada ' + list.length + ' baris yang cocok: ' + list.slice(0, 6).map(function (x) { return x.id + ' (' + x.sheet + ' baris ' + x.row + ')'; }).join('; ') + '. Sebut ID yang dimaksud.');
    hit = list[0];
  }
  const sheet = hit.sheet; const r = hit.r; const id = hit.id; const row = hit.row;
  const kind = entryKind(sheet);
  const where = id + ' (' + sheet + ' baris ' + row + ')';
  if (kind === 'beli') {
    const jualSheet = sheet === 'Crypto Beli' ? 'Crypto Jual' : 'Saham Jual';
    const refs = (sheets[jualSheet] || []).slice(1).filter(function (x) { return x && String(x[2] == null ? '' : x[2]).trim() === id; }).map(function (x) { return String(x[0]); });
    const sold = typeof r[6] === 'number' ? r[6] : toNum(r[6]);
    if (refs.length || (sold !== null && sold > 0)) return fail('Baris beli ' + where + ' sudah punya penjualan' + (refs.length ? ' (' + refs.join(', ') + ')' : '') + '; tidak diubah atau dihapus. Hapus dulu penjualannya, baru baris beli ini.');
  }
  const cols = { 'Crypto Beli': 'F', 'Saham Beli': 'F', 'Saham Dividen': 'E' };
  const sig = JSON.stringify([sheet, id, row, r.slice(0, kind === 'jual' ? 7 : kind === 'beli' ? 6 : 5)]);
  const notes = [];
  const q0 = q(sheet);
  if (aksi === 'delete_entry') {
    let writes;
    if (kind === 'jual') {
      writes = [{ range: q0 + 'A' + row + ':C' + row, values: [['', '', '']] }, { range: q0 + 'E' + row + ':G' + row, values: [['', '', '']] }];
      if (sheet === 'Crypto Jual') writes.push({ range: q0 + 'L' + row + ':L' + row, values: [['']] });
      notes.push('Lot beli asal ' + r[2] + ' kembali otomatis (rumus), tidak perlu diubah manual.');
    } else {
      const n = kind === 'beli' ? 6 : 5;
      writes = [{ range: q0 + 'A' + row + ':' + cols[sheet] + row, values: [new Array(n).fill('')] }];
    }
    const label = 'HAPUS ' + where + ': ' + entryDesc(sheet, r);
    return { valid: true, errors: [], notes: notes, aksi: aksi, tanggal: ctx.today, kind: 'investment_sell', values: null, sheet: sheet, sheets: [sheet],
      rows: [rowObj(sheet, id, row, writes, { op: 'delete' })], label: label, preview: label + '. Hanya kolom input yang dikosongkan; kolom rumus tidak disentuh.' + (notes.length ? ' ' + notes.join(' ') : ''), sig: sig };
  }
  let ch;
  try { ch = JSON.parse(String(req.perubahan == null ? '' : req.perubahan).split("'").join('"')); } catch (e) { ch = null; }
  if (!ch || typeof ch !== 'object' || Array.isArray(ch) || !Object.keys(ch).length) return fail('Perubahan wajib berupa JSON berisi kolom yang diubah, mis. {"harga":"1200"}.');
  const allowed = kind === 'beli' ? ['tanggal', 'ticker', 'harga', 'jumlah', 'total'] : kind === 'dividen' ? ['tanggal', 'ticker', 'jumlah', 'dividen_per_lembar'] : ['tanggal', 'harga'];
  const bad = Object.keys(ch).filter(function (k) { return allowed.indexOf(k) < 0; });
  if (bad.length) return fail('Kolom ' + bad.join(', ') + ' tidak bisa dikoreksi untuk baris ' + kind + '. Boleh: ' + allowed.join(', ') + (kind === 'jual' ? '. Untuk jumlah atau ticker penjualan: hapus lalu catat ulang.' : '.'));
  const isStock = sheet.indexOf('Saham') === 0;
  const num = function (k, intOnly) {
    const v = toNum(ch[k]);
    if (v === null || v <= 0 || (intOnly && Math.floor(v) !== v)) return null;
    return v;
  };
  const errs = [];
  if (ch.tanggal !== undefined && !validIsoDate(String(ch.tanggal))) errs.push('Tanggal harus YYYY-MM-DD yang valid.');
  if (ch.ticker !== undefined && !normTicker(ch.ticker)) errs.push('Ticker tidak valid.');
  ['harga', 'total', 'dividen_per_lembar'].forEach(function (k) { if (ch[k] !== undefined && num(k) === null) errs.push(k + ' harus angka positif.'); });
  if (ch.jumlah !== undefined && num('jumlah', isStock) === null) errs.push(isStock ? 'jumlah lot harus bilangan bulat positif.' : 'jumlah harus angka positif.');
  if (errs.length) return fail(errs.join(' '));
  const iso = serialIso(r[1]);
  const diffs = [];
  const chg = function (nm, a, b) { if (String(a) !== String(b)) diffs.push(nm + ' ' + a + ARROW + b); };
  let writes; let expect;
  if (kind === 'beli') {
    const nt = ch.tanggal !== undefined ? String(ch.tanggal) : iso;
    const nk = ch.ticker !== undefined ? normTicker(ch.ticker) : normTicker(r[2]);
    const nh = ch.harga !== undefined ? num('harga') : r[3];
    const nj = ch.jumlah !== undefined ? num('jumlah', isStock) : r[4];
    let ntot = r[5];
    if (ch.total !== undefined) ntot = num('total');
    else if (ch.harga !== undefined || ch.jumlah !== undefined) ntot = isStock ? Math.round(nh * nj * 100) : round(nh * nj, 2);
    chg('tanggal', iso, nt); chg('ticker', normTicker(r[2]), nk); chg('harga', r[3], nh); chg('jumlah', r[4], nj); chg('total', r[5], ntot);
    writes = [{ range: q0 + 'A' + row + ':F' + row, values: [[id, nt, nk, nh, nj, ntot]] }];
    expect = { cols: [[1, nt], [2, nk], [3, nh], [4, nj], [5, ntot]] };
  } else if (kind === 'dividen') {
    const nt = ch.tanggal !== undefined ? String(ch.tanggal) : iso;
    const nk = ch.ticker !== undefined ? normTicker(ch.ticker) : normTicker(r[2]);
    const nj = ch.jumlah !== undefined ? num('jumlah', true) : r[3];
    const np = ch.dividen_per_lembar !== undefined ? num('dividen_per_lembar') : r[4];
    chg('tanggal', iso, nt); chg('ticker', normTicker(r[2]), nk); chg('lot', r[3], nj); chg('per lembar', r[4], np);
    writes = [{ range: q0 + 'A' + row + ':E' + row, values: [[id, nt, nk, nj, np]] }];
    expect = { cols: [[1, nt], [2, nk], [3, nj], [4, np]] };
  } else {
    const nt = ch.tanggal !== undefined ? String(ch.tanggal) : iso;
    const nh = ch.harga !== undefined ? num('harga') : r[5];
    const qty = typeof r[4] === 'number' ? r[4] : toNum(r[4]);
    const ntot = ch.harga !== undefined ? (sheet === 'Crypto Jual' ? round(qty * nh, 2) : Math.round(qty * nh * 100)) : r[6];
    chg('tanggal', iso, nt); chg('harga', r[5], nh); chg('total', r[6], ntot);
    writes = [{ range: q0 + 'B' + row + ':B' + row, values: [[nt]] }, { range: q0 + 'E' + row + ':G' + row, values: [[qty, nh, ntot]] }];
    expect = { cols: [[1, nt], [5, nh], [6, ntot]] };
  }
  if (!diffs.length) return fail('Tidak ada perubahan: nilai baru sama dengan yang sudah tercatat di ' + where + '.');
  const label = 'KOREKSI ' + where + ': ' + diffs.join('; ');
  return { valid: true, errors: [], notes: notes, aksi: aksi, tanggal: ctx.today, kind: 'investment_sell', values: null, sheet: sheet, sheets: [sheet],
    rows: [rowObj(sheet, id, row, writes, { op: 'correct', expect: expect })], label: label, preview: label + '. Sebelumnya: ' + entryDesc(sheet, r) + '. Hanya kolom input yang diubah; kolom rumus tidak disentuh.', sig: sig };
}
function replyKind(text) {
  const t = String(text == null ? '' : text).replace(/^=+/, '').trim().toLowerCase().replace(/[.!,~?]+$/g, '').split(' ').filter(Boolean).join(' ');
  const AGREE = ['ya', 'iya', 'iyaa', 'yaa', 'yes', 'y', 'ok', 'oke', 'okay', 'okey', 'setuju', 'lanjut', 'lanjutkan', 'gas', 'boleh', 'benar', 'betul', 'sip', 'ya catat', 'ya lanjut', 'iya catat'];
  const CANCEL = ['batal', 'batalkan', 'tidak', 'tidak jadi', 'nggak', 'ngga', 'gak', 'ga', 'enggak', 'engga', 'jangan', 'gak jadi', 'nggak jadi', 'cancel', 'no'];
  if (AGREE.indexOf(t) >= 0) return 'agree';
  if (CANCEL.indexOf(t) >= 0) return 'cancel';
  return 'unclear';
}

function b64(o) { return Buffer.from(JSON.stringify(o), 'utf8').toString('base64'); }
function respond(status, pesan, extra) { return Object.assign({ route: 'respond', result: Object.assign({ status: status, pesan: pesan }, extra || {}) }); }

function sheetsFromRaw(raw) {
  const sheets = {};
  (raw.valueRanges || []).forEach(function (vr) {
    const s = String(vr.range || '');
    const a = s.indexOf('!');
    let name = a >= 0 ? s.slice(0, a) : s;
    if (name.charAt(0) === "'" && name.charAt(name.length - 1) === "'") name = name.slice(1, -1);
    sheets[name] = vr.values || [];
  });
  return sheets;
}

function kursOf(sheets) {
  const hit = (sheets['market_price'] || []).filter(function (r) { return r && normTicker(r[0]) === 'USDIDR'; })[0];
  const n = hit ? toNum(hit[3]) : null;
  return n > 0 ? n : null;
}

// inp: {i: input trigger, raw: hasil batchGet, pending: {pending_row, existing_pending} | null, nowMs, execId}
function prepareStep(inp) {
  const i = inp.i || {};
  const now = inp.nowMs == null ? Date.now() : inp.nowMs;
  let sourceRef = String(i.source_ref == null ? '' : i.source_ref).trim();
  if (!/^(tg|test):[A-Za-z0-9:._-]+$/.test(sourceRef)) sourceRef = 'exec:' + (inp.execId || '0');
  let itemNo = parseInt(i.item_no, 10);
  if (!(itemNo >= 1)) itemNo = 1;
  const raw = inp.raw || {};
  if (raw.error || !Array.isArray(raw.valueRanges)) return respond('error', 'Sheet investasi gagal dibaca; tidak ada yang dicatat. Jangan klaim berhasil.');
  const sheets = sheetsFromRaw(raw);
  const missing = ['Crypto Beli', 'Saham Beli', 'Saham Dividen', 'Crypto Jual', 'Saham Jual'].filter(function (n) { return !sheets[n] || sheets[n].length === 0; });
  if (missing.length) return respond('error', 'Sheet tidak terbaca: ' + missing.join(', ') + '; tidak ada yang dicatat. Jangan klaim berhasil.');
  const ctx = { today: todayWib(now), kurs: kursOf(sheets) };
  const mChat = sourceRef.match(/^tg:(-?[0-9]+):/);
  const chatId = mChat ? mChat[1] : '-1';
  const colA = {};
  ['Crypto Beli', 'Crypto Jual', 'Saham Beli', 'Saham Jual', 'Saham Dividen'].forEach(function (n) { colA[n] = colAOf(sheets[n]); });
  const base = { source_ref: sourceRef, item_no: itemNo, col_a: colA };

  const confRaw = String(i.confirmation_id == null ? '' : i.confirmation_id).trim().toLowerCase();
  if (confRaw) {
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/.test(confRaw)) return respond('invalid', 'confirmation_id tidak valid.');
    let p = inp.pending && inp.pending.pending_row;
    if (typeof p === 'string') { try { p = JSON.parse(p); } catch (e) { p = null; } }
    if (!p || !p.confirmation_id) return respond('invalid', 'Konfirmasi tidak ditemukan.');
    if (CONF_TYPES.indexOf(p.action_type) < 0) return respond('invalid', 'confirmation_id ini bukan untuk Log Investment (action_type=' + p.action_type + ').');
    if (String(p.chat_id) !== chatId && chatId !== '-1') return respond('invalid', 'Konfirmasi ini bukan milik percakapan ini.');
    const resume = p.status === 'executed';
    if (!resume && p.status !== 'awaiting') return respond('already_' + p.status, 'Konfirmasi ini sudah ' + p.status + '; tidak dijalankan ulang.');
    const items = p.payload && Array.isArray(p.payload.items) ? p.payload.items : [];
    const item = items[0];
    if (!item || !item.req) return respond('invalid', 'Isi konfirmasi tidak lengkap; tidak dijalankan.');
    if (!resume) {
      if (p.expired === true || p.expired === 't') return respond('expired', 'Konfirmasi sudah kedaluwarsa; minta user mengulang transaksinya.');
      if (!(p.bound === true || p.bound === 't')) return respond('invalid', 'Preview konfirmasi belum terkirim ke user.');
      if (p.payload_hash !== p.items_hash) return respond('invalid', 'Isi konfirmasi berubah setelah preview; tidak dijalankan.');
      const dec = replyKind(i.user_text);
      if (dec === 'cancel') return { route: 'cancel', confirmation_id: p.confirmation_id, result: { status: 'cancelled', pesan: 'Dibatalkan; tidak ada yang dicatat.' } };
      if (dec !== 'agree') return respond('needs_clarification', 'Balasan belum jelas. Minta user membalas ya untuk mencatat atau batal.');
    }
    let plan = buildPlan(item.req, sheets, { today: ctx.today, kurs: item.kurs });
    if (!resume) {
      if (!plan.valid) return respond('invalid', 'Data berubah sejak pratinjau: ' + plan.errors.join(' ') + ' Tidak ada yang ditulis; minta user mengulang.');
      if (item.sig && plan.sig !== item.sig) return respond('stale', 'Posisi lot berubah sejak pratinjau; tidak ada yang ditulis. Minta user mengulang transaksinya.');
    } else if (!plan.valid) plan = null;
    const km = ['log_investment', 'confirmed', p.confirmation_id].join('|');
    return Object.assign(base, { route: p.status === 'awaiting' ? 'execute' : 'resume', confirmation_id: p.confirmation_id, aksi: item.req.aksi, plan: plan,
      encoded: b64({ key_material: km, source_ref: sourceRef, item_no: 1, payload: { aksi: item.req.aksi, confirmation_id: p.confirmation_id } }) });
  }

  const aksi = String(i.aksi == null ? '' : i.aksi).trim().toLowerCase();
  const req = { aksi: aksi, tanggal: i.tanggal, ticker: i.ticker, harga: i.harga, jumlah: i.jumlah, total: i.total, dividen_per_lembar: i.dividen_per_lembar, koin_ke: i.koin_ke, jumlah_ke: i.jumlah_ke, biaya: i.biaya };
  req.biaya_ke = i.biaya_ke;
  req.entry_id = i.entry_id; req.perubahan = i.perubahan; req.jenis_entri = i.jenis_entri;
  const isEntry = aksi === 'delete_entry' || aksi === 'correct_entry';
  if (!isEntry && DEL_INTENT.test(String(i.user_text == null ? '' : i.user_text).toLowerCase())) {
    return respond('invalid', 'Ini permintaan hapus atau koreksi transaksi yang sudah tercatat, bukan transaksi baru; TIDAK dicatat. Panggil Log Investment lagi dengan aksi delete_entry (hapus) atau correct_entry (koreksi; perubahan = JSON string kolom yang diubah, contoh {"jumlah":"22"}). Isi entry_id bila diketahui; bila tidak, isi ticker, tanggal, jumlah, dan jenis_entri (beli, jual, atau dividen); bila ragu panggil Investment Query mode history dulu. JANGAN menjual atau membeli untuk menghapus atau mengoreksi.');
  }
  if ((aksi === 'buy_crypto' || aksi === 'sell_crypto') && swapIntent(i.user_text, normTicker(i.ticker), (sheets['Crypto Beli'] || []).slice(1).map(function (r) { return normTicker(r && r[2]); }).filter(Boolean))) {
    return respond('invalid', 'Ini tukar koin (swap), bukan beli atau jual biasa; TIDAK dicatat. Panggil Log Investment lagi dengan aksi swap_crypto: ticker = koin yang dipakai/dilepas, jumlah = koin yang dipakai, koin_ke = koin yang diterima, jumlah_ke = koin yang diterima, harga = harga USD koin yang dipakai DARI user atau screenshot (tanyakan bila tidak ada), biaya = biaya dalam koin yang dipakai, biaya_ke = biaya dalam koin yang diterima bila dipotong dari jumlah diterima.');
  }
  const plan = buildPlan(req, sheets, ctx);
  if (!plan.valid && isEntry) return respond('invalid', 'Hapus/koreksi tidak dilakukan: ' + plan.errors.join(' '));
  if (!plan.valid) return respond('invalid', 'Transaksi investasi tidak dicatat: ' + plan.errors.join(' ') + ' Tanyakan ke user bagian yang kurang, jangan menebak.');
  if (!isEntry) req.tanggal = plan.tanggal;
  const jd = isEntry ? null : findJournalDup(req, plan, sheets);
  const dupPre = jd ? 'Sudah tercatat (ID ' + jd.id + ', ' + jd.sheet + ' baris ' + jd.row + '). Catat lagi sebagai transaksi baru? (ya/batal)' + NL : '';
  const held = i.has_untrusted_doc === true || plan.kind === 'investment_sell' || isEntry || !!jd;
  const item = { label: plan.label, preview: plan.preview, req: req, kurs: ctx.kurs, sig: plan.sig };
  if (held) {
    const why = i.has_untrusted_doc === true && plan.kind === 'log_investment' && !jd ? 'Transaksi dibaca dari dokumen/gambar; periksa dulu. ' : '';
    return Object.assign(base, { route: 'hold', aksi: aksi, plan: plan, hold: { source_ref: sourceRef, action_type: plan.kind, chat_id: chatId, item: Object.assign({}, item, { preview: dupPre + why + plan.preview }), kind: plan.kind }, preview: dupPre + why + plan.preview });
  }
  const vals = plan.values;
  const km = ['log_investment', aksi, sourceRef, vals.join('|'), itemNo].join('|');
  return Object.assign(base, { route: 'dup_check', aksi: aksi, plan: plan, dup_values: JSON.stringify(vals),
    hold_dup: { source_ref: sourceRef, action_type: 'log_investment', chat_id: chatId, item: item, kind: 'log_investment' },
    encoded: b64({ key_material: km, source_ref: sourceRef, item_no: itemNo, payload: { aksi: aksi, sheet: plan.sheet, values: vals } }) });
}

function holdEncoded(hold) { return b64(hold); }
function dupText(menit, preview) { return 'Ini sama dengan catatan ' + menit + ' menit lalu. Catat lagi sebagai transaksi baru? (ya/batal)' + NL + preview; }

// Keputusan jalur tulis dari hasil Claim Action. prev = payload action_log sebelumnya; v = hasil prepareStep.
function decideRoute(claim, v, nowMs) {
  const c = claim || {};
  let route;
  if (!c.action_id) route = 'busy';
  else if (c.is_new === true || c.is_new === 't' || c.is_new === 'true') route = 'write';
  else if (c.status === 'succeeded') route = 'duplicate';
  else if (c.error) route = 'reconcile';
  else route = ((nowMs - new Date(c.created_at).getTime()) / 1000) < 60 ? 'busy' : 'reconcile';
  const prev = c.payload && typeof c.payload === 'object' ? c.payload : {};
  let plan = v.plan;
  if (route === 'reconcile') {
    const pp = prev.plan;
    if (pp && Array.isArray(pp.rows) && pp.rows.length && pp.rows[0].op) { route = 'write'; plan = pp; }
    else if (pp && Array.isArray(pp.rows) && pp.rows.length) {
      const found = pp.rows.filter(function (r) { return (v.col_a[r.sheet] || []).indexOf(r.id) >= 0; }).length;
      if (found === pp.rows.length) { route = 'recovered'; plan = pp; }
      else if (found === 0) { route = 'write'; plan = pp; }
      else route = 'partial';
    } else route = 'write';
  }
  if (route === 'write' && !plan) route = 'noplan';
  return { route: route, plan: plan };
}

// vranges: valueRanges hasil batchGet urut sama dengan plan.rows (readback).
function verifyRows(plan, vranges) {
  const out = []; const warn = [];
  for (let k = 0; k < plan.rows.length; k++) {
    const r = plan.rows[k];
    const row = vranges && vranges[k] && vranges[k].values && vranges[k].values[0];
    if (r.op === 'delete') {
      if (row && String(row[0] == null ? '' : row[0]).trim() !== '') return { ok: false, alasan: 'baca-ulang ' + r.id + ': baris belum kosong' };
      const b0 = { sheet: r.sheet, baris_ke: r.row, dihapus: true }; b0[COLS[r.sheet][0]] = r.id;
      out.push(b0);
      continue;
    }
    if (r.op === 'correct' && row && String(row[0]) === r.id) {
      const bad = (r.expect.cols || []).filter(function (e) {
        const a = row[e[0]]; const b = e[1];
        if (e[0] === 1) return serialIso(a) !== String(b);
        if (typeof b === 'number') return !(typeof a === 'number' && Math.abs(a - b) < 1e-6);
        return String(a) !== String(b);
      });
      if (bad.length) return { ok: false, alasan: 'baca-ulang ' + r.id + ': nilai koreksi belum sesuai' };
    }
    if (!row || String(row[0]) !== r.id) return { ok: false, alasan: 'baca-ulang ' + r.id + ' tidak cocok dengan baris yang ditulis' };
    const names = COLS[r.sheet];
    const baris = { sheet: r.sheet, baris_ke: r.row };
    names.forEach(function (n, j) { baris[n] = row[j] === undefined ? null : row[j]; });
    if (typeof row[1] === 'number') baris[names[1]] = new Date(Date.UTC(1899, 11, 30) + Math.floor(row[1]) * 86400000).toISOString().slice(0, 10);
    else warn.push(r.id + ': tanggal tersimpan sebagai teks, bukan tanggal.');
    const miss = FORMULA_IDX[r.sheet].filter(function (j) { return row[j] === undefined || row[j] === ''; });
    if (miss.length) warn.push(r.id + ': kolom formula belum terisi (' + miss.map(function (j) { return names[j]; }).join(', ') + ').');
    out.push(baris);
  }
  return { ok: true, baris: out, warn: warn };
}

// Penjaga Log Cashflow: transaksi investasi tidak boleh dicatat sebagai cashflow. Hanya pola kuat.
const INVEST_TICKERS = ['BTC', 'ETH', 'BNB', 'PAXG', 'SOL', 'XRP', 'DOGE', 'USDT', 'BBCA', 'BMRI', 'BBRI', 'TLKM', 'ASII', 'GOTO', 'ANTM'];
function cashflowGuard(text, extraTickers) {
  const toks = String(text == null ? '' : text).toLowerCase().replace(/[^a-z0-9]+/g, ' ').split(' ').filter(Boolean);
  const set = {};
  toks.forEach(function (t) { set[t] = true; });
  if (set['dividen'] || set['deviden']) return { block: true, alasan: 'dividen' };
  const tickers = INVEST_TICKERS.concat(extraTickers || []).map(function (t) { return t.toLowerCase(); });
  const hasTicker = tickers.some(function (t) { return set[t]; });
  const trade = ['beli', 'membeli', 'jual', 'menjual', 'tukar', 'swap', 'convert'].some(function (w) { return set[w]; });
  if (hasTicker && trade) return { block: true, alasan: 'beli/jual/tukar ' + 'ticker' };
  for (let k = 1; k < toks.length; k++) if (toks[k] === 'lot' && /^[0-9]+$/.test(toks[k - 1])) return { block: true, alasan: 'lot' };
  return { block: false };
}

/*EXP*/module.exports = { findJournalDup, swapIntent, serialIso, buildPlan, prepareStep, replyKind, decideRoute, verifyRows, cashflowGuard, holdEncoded, dupText, idSeq, openLotsOf, idr, idrDec, sheetsFromRaw, kursOf, COLS };
