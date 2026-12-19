// ALYA-025-02 + ALANA v0.3.1 (BL-FIN-01): validasi + kamus kategori/akun dari Postgres (fail-closed).
const i = $input.first().json;
const g = $('Confirmation Gate').first().json || {};
const ctx = $('Load Guard & Context').first().json || {};
const errors = [];
const notes = [];
const SHEETS = ['Transactions', 'Transactions_test'];
const norm = s => String(s ?? '').toLowerCase().replace(/[^a-z0-9]/g, '');

// v0.3.5 F-ALANA-32: nama kategori yang hampir sama dipetakan ke kategori resmi bila tepat satu kandidat (sinkron dengan tests/alana/finance_core.js).
const CAT_STOPWORDS = ['dan', 'and', 'untuk', 'biaya', 'pengeluaran', 'pemasukan', 'beli', 'bayar', 'pembayaran', 'kategori'];
const catCanon = s => String(s ?? '').toLowerCase().replace(/[^a-z0-9\s]/g, ' ').replace(/\s+/g, ' ').trim();
const stemCatWord = w => (w.length > 5 && w.slice(-2) === 'an' ? w.slice(0, -2) : w);
const catTokens = s => catCanon(s).split(' ').filter(w => w && CAT_STOPWORDS.indexOf(w) < 0).map(stemCatWord);
const fuzzyCategory = (raw, pool) => {
  const rt = catTokens(raw);
  if (rt.length === 0) return null;
  const hits = pool.filter(c => {
    if (norm(c.name) === 'lainnya') return false;
    const toks = catTokens(c.name);
    (Array.isArray(c.aliases) ? c.aliases : []).forEach(a => catTokens(a).forEach(t => toks.push(t)));
    return rt.every(t => toks.indexOf(t) >= 0);
  });
  return hits.length === 1 ? hits[0] : null;
};
const normalizeCatName = raw => {
  const cleaned = String(raw ?? '').replace(/\s*&\s*/g, ' & ').replace(/\s+/g, ' ').trim();
  if (!cleaned) return '';
  return cleaned.split(' ').map(w => (w === '&' ? '&' : w.charAt(0).toUpperCase() + w.slice(1).toLowerCase())).join(' ');
};
// v0.3.5 F-ALANA-36: Lainnya hanya diterima bila user sendiri menyebutnya (sinkron dengan tests/alana/finance_core.js).
const mentionsLainnya = s => /(^|[^a-z])lain(nya|\s*-?\s*lain|2)?([^a-z]|$)/.test(String(s ?? '').toLowerCase());

let dict = ctx.finance_dict;
if (typeof dict === 'string') { try { dict = JSON.parse(dict); } catch (e) { dict = null; } }
if (!Array.isArray(dict) || dict.length === 0) {
  return [{ json: {
    valid: false,
    dict_error: true,
    errors: ['Kamus kategori/akun gagal dibaca atau kosong; transaksi tidak dicatat (fail-closed).'],
    notes: [],
    payload: null,
    sheet_name: String(i.sheet_name ?? '').trim() || 'Transactions',
    source_ref: String(i.source_ref ?? '').trim() || ('exec:' + $execution.id),
    source_ref_fallback: true,
    item_no: 1,
    encoded: ''
  } }];
}

// Tipe
const t = norm(i.tipe);
let tipe = null;
if (['expense', 'pengeluaran', 'keluar'].includes(t)) tipe = 'Expense';
else if (['income', 'pemasukan', 'masuk'].includes(t)) tipe = 'Income';
else errors.push('Tipe tidak valid ("' + (i.tipe ?? '') + '"); isi Expense atau Income.');

// Nominal -> bilangan bulat rupiah
let nominal = null;
const rawN = i.nominal;
if (typeof rawN === 'number') {
  nominal = Math.round(rawN);
} else {
  let s = String(rawN ?? '').trim().toLowerCase().replace(/^rp\.?\s*/, '').replace(/\s+/g, '');
  let mult = 1;
  const suf = s.match(/^(.*?)(rb|ribu|k|jt|juta)$/);
  if (suf) { s = suf[1]; mult = /^(jt|juta)$/.test(suf[2]) ? 1000000 : 1000; }
  if (/^\d{1,3}([.,]\d{3})+$/.test(s)) nominal = parseInt(s.replace(/[.,]/g, ''), 10) * mult;
  else if (/^\d+([.,]\d+)?$/.test(s)) nominal = Math.round(parseFloat(s.replace(',', '.')) * mult);
}
if (!Number.isSafeInteger(nominal) || nominal <= 0 || nominal > 1e12) {
  errors.push('Nominal tidak valid ("' + (rawN ?? '') + '"); isi bilangan bulat rupiah > 0.');
  nominal = null;
}

// Tanggal (WIB)
const today = $now.setZone('Asia/Jakarta').toFormat('yyyy-MM-dd');
const tanggal = String(i.tanggal ?? '').trim() || today;
if (!/^\d{4}-\d{2}-\d{2}$/.test(tanggal) || !DateTime.fromISO(tanggal).isValid) {
  errors.push('Tanggal tidak valid ("' + tanggal + '"); format YYYY-MM-DD.');
}

// Akun dari kamus per tipe; selain itu Umum
const accPool = dict.filter(d => d && d.kind === 'account' && (!tipe || d.tipe === 'Both' || d.tipe === tipe));
const rawAkun = String(i.akun ?? '').trim();
const accHit = accPool.find(a => norm(a.name) === norm(rawAkun)) || accPool.find(a => Array.isArray(a.aliases) && a.aliases.some(al => norm(al) === norm(rawAkun)));
const akun = (!rawAkun || norm(rawAkun) === 'umum') ? 'Umum' : (accHit ? accHit.name : 'Umum');
if (rawAkun && akun === 'Umum' && norm(rawAkun) !== 'umum') {
  notes.push('Akun "' + rawAkun + '" tidak ada di daftar baku ' + (tipe || '') + ', dicatat sebagai Umum.');
}

// Kategori dari kamus (tanpa silent fallback ke Lainnya)
const catPool = dict.filter(d => d && d.kind === 'category' && (!tipe || d.tipe === 'Both' || d.tipe === tipe));
const catOptions = catPool.map(c => c.name);
const rawKat = String(i.kategori ?? '').trim();
const nKat = norm(rawKat);
let kategori = '';
let unknownCategory = false;
let proposedCategory = '';

if (g.gate_route === 'confirm_claim' && i.category_resolved === true && i.resolved_category) {
  kategori = String(i.resolved_category).trim();
} else if (!nKat) {
  unknownCategory = true;
  proposedCategory = '';
  kategori = 'Belum dipilih';
} else {
  const exactCat = catPool.find(c => norm(c.name) === nKat);
  const aliasCat = !exactCat ? catPool.find(c => Array.isArray(c.aliases) && c.aliases.some(al => norm(al) === nKat)) : null;
  if (exactCat) {
    kategori = exactCat.name;
  } else if (aliasCat) {
    kategori = aliasCat.name;
  } else if (fuzzyCategory(rawKat, catPool)) {
    kategori = fuzzyCategory(rawKat, catPool).name;
    notes.push('Kategori "' + rawKat + '" dicatat sebagai "' + kategori + '" (kategori resmi terdekat).');
  } else {
    unknownCategory = true;
    proposedCategory = normalizeCatName(rawKat);
    kategori = proposedCategory;
  }
}

if (!unknownCategory && g.gate_route !== 'confirm_claim' && norm(kategori) === 'lainnya' && !mentionsLainnya(i.user_text)) {
  unknownCategory = true;
  proposedCategory = '';
  kategori = 'Belum dipilih';
  notes.push('Kategori Lainnya dipilih tanpa disebut user; ditanyakan dulu (F-ALANA-36).');
}

// Keterangan
let keterangan = String(i.keterangan ?? '').replace(/\s+/g, ' ').trim().slice(0, 200);
if (!keterangan) keterangan = kategori || 'Transaksi';

// Urutan transaksi identik dalam pesan yang sama
let itemNo = parseInt(i.item_no, 10);
if (!Number.isInteger(itemNo) || itemNo < 1) itemNo = 1;

// Sumber event (diisi workflow, bukan AI)
let sourceRef = String(i.source_ref ?? '').trim();
let sourceRefFallback = false;
if (!/^(tg|test):[A-Za-z0-9:._-]+$/.test(sourceRef)) {
  sourceRef = 'exec:' + $execution.id;
  sourceRefFallback = true;
}

// Sheet tujuan (allowlist)
const sheetName = String(i.sheet_name ?? '').trim() || 'Transactions';
if (!SHEETS.includes(sheetName)) errors.push('Sheet tujuan tidak diizinkan: ' + sheetName);

// v0.3.13 Fase 2: penjaga investasi, hanya pola kuat (dividen; beli/jual/tukar + ticker; angka + lot). Sinkron dengan tests/alana/investment_write_core.js (cashflowGuard).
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
const guardHit = g.gate_route === 'confirm_claim' ? { block: false } : cashflowGuard([i.keterangan, i.kategori, i.user_text].join(' '));
if (guardHit.block) errors.push('Ini transaksi investasi (saham, kripto, atau dividen), bukan cashflow; TIDAK dicatat sebagai cashflow dan jangan memilih kategori cashflow lain. SEGERA panggil alat Log Investment dengan aksi yang sesuai (dividend, buy_stock, buy_crypto, sell_stock, sell_crypto, atau swap_crypto) memakai data yang sama; JANGAN meminta konfirmasi ke user karena sistem yang menahan konfirmasi, dan JANGAN menyatakan sudah atau belum tercatat sebelum Log Investment menjawab.');
const payload = { Tanggal: tanggal, Tipe: tipe, Kategori: kategori, Nominal: nominal === null ? null : String(nominal), Keterangan: keterangan, Akun: akun };
const keyMaterial = ['log_cashflow', sheetName, sourceRef, tanggal, tipe, nominal, akun, norm(keterangan), itemNo].join('|');
const envelope = JSON.stringify({ key_material: keyMaterial, source_ref: sourceRef, item_no: itemNo, payload });
const encoded = typeof Buffer !== 'undefined'
  ? Buffer.from(envelope, 'utf8').toString('base64')
  : btoa(unescape(encodeURIComponent(envelope)));

return [{ json: {
  valid: errors.length === 0,
  dict_error: false,
  investment_block: guardHit.block === true,
  errors,
  notes,
  unknown_category: unknownCategory,
  proposed_category: proposedCategory,
  category_options: catOptions,
  payload,
  sheet_name: sheetName,
  source_ref: sourceRef,
  source_ref_fallback: sourceRefFallback,
  item_no: itemNo,
  encoded
} }];