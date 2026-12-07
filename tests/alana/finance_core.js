'use strict';

const crypto = require('crypto');

const ALLOWED_SHEETS = ['Transactions', 'Transactions_test'];
const ALLOWED_UPDATE_FIELDS = ['Tanggal', 'Tipe', 'Kategori', 'Nominal', 'Keterangan', 'Akun'];

const SEED_CATEGORIES = [
  { kind: 'category', tipe: 'Both', name: 'Makan & Minum', aliases: ['jajan', 'makan', 'minum', 'kopi', 'snack', 'sarapan', 'makan siang', 'makan malam'], status: 'active' },
  { kind: 'category', tipe: 'Both', name: 'Transportasi', aliases: ['ojol', 'gojek', 'grab', 'bensin', 'parkir', 'tol', 'transum'], status: 'active' },
  { kind: 'category', tipe: 'Both', name: 'Tagihan & Utilitas', aliases: ['listrik', 'pln', 'air', 'pdam', 'internet', 'wifi', 'pulsa', 'paket data', 'tagihan'], status: 'active' },
  { kind: 'category', tipe: 'Both', name: 'Belanja', aliases: ['shopping', 'kebutuhan', 'groceries', 'minimarket', 'supermarket'], status: 'active' },
  { kind: 'category', tipe: 'Both', name: 'Hiburan', aliases: ['nonton', 'bioskop', 'game', 'musik', 'streaming'], status: 'active' },
  { kind: 'category', tipe: 'Both', name: 'Operasional Project', aliases: ['server', 'domain', 'vps', 'cloud', 'tools', 'operasional'], status: 'active' },
  { kind: 'category', tipe: 'Both', name: 'Gaji & Freelance', aliases: ['gaji', 'salary', 'freelance', 'fee', 'bonus', 'pendapatan'], status: 'active' },
  { kind: 'category', tipe: 'Both', name: 'Lainnya', aliases: [], status: 'active' },
];

const SEED_ACCOUNTS = [
  'Cash', 'QRIS BJB', 'QRIS Jago', 'Bank Jago', 'Bank Saqu', 'Qris Bank Saqu', 'Gopay', 'Dana', 'Qris Dana', 'Qris Gopay',
].map(name => ({ kind: 'account', tipe: 'Expense', name, aliases: [], status: 'active' })).concat([
  'Bank BJB', 'Bank Jago', 'Bibit Reksadana', 'Bibit Saham', 'Crypto',
].map(name => ({ kind: 'account', tipe: 'Income', name, aliases: [], status: 'active' })));

function norm(s) {
  return String(s == null ? '' : s).toLowerCase().replace(/[^a-z0-9]/g, '');
}

function canonSpaces(s) {
  return String(s == null ? '' : s)
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function normalizeCategoryName(raw) {
  const cleaned = String(raw == null ? '' : raw)
    .replace(/\s*&\s*/g, ' & ')
    .replace(/\s+/g, ' ')
    .trim();
  if (!cleaned) return '';
  return cleaned
    .split(' ')
    .map(w => (w === '&' ? '&' : w.charAt(0).toUpperCase() + w.slice(1).toLowerCase()))
    .join(' ');
}

function validateNewCategoryName(raw, activeCategories) {
  const name = normalizeCategoryName(raw);
  if (name.length < 2 || name.length > 40) {
    return { valid: false, name, error: 'Nama kategori harus 2-40 karakter.' };
  }
  if (!/^[A-Za-z0-9 &]+$/.test(name)) {
    return { valid: false, name, error: 'Nama kategori hanya boleh berisi huruf, angka, spasi, dan &.' };
  }
  if (!/[A-Za-z0-9]/.test(name)) {
    return { valid: false, name, error: 'Nama kategori tidak valid.' };
  }
  const nName = norm(name);
  const list = Array.isArray(activeCategories) ? activeCategories : [];
  for (const cat of list) {
    if (cat.status && cat.status !== 'active') continue;
    if (norm(cat.name) === nName) {
      return { valid: false, name, error: 'Kategori "' + cat.name + '" sudah ada di kamus.' };
    }
    const aliases = Array.isArray(cat.aliases) ? cat.aliases : [];
    for (const a of aliases) {
      if (norm(a) === nName) {
        return { valid: false, name, error: 'Nama "' + name + '" sudah terdaftar sebagai alias dari "' + cat.name + '".' };
      }
    }
  }
  return { valid: true, name, error: null };
}

function parseTipe(raw) {
  const t = norm(raw);
  if (['expense', 'pengeluaran', 'keluar'].includes(t)) return 'Expense';
  if (['income', 'pemasukan', 'masuk'].includes(t)) return 'Income';
  return null;
}

function parseNominal(rawN) {
  let nominal = null;
  if (typeof rawN === 'number') {
    nominal = Math.round(rawN);
  } else {
    let s = String(rawN == null ? '' : rawN).trim().toLowerCase().replace(/^rp\.?\s*/, '').replace(/\s+/g, '');
    let mult = 1;
    const suf = s.match(/^(.*?)(rb|ribu|k|jt|juta)$/);
    if (suf) {
      s = suf[1];
      mult = /^(jt|juta)$/.test(suf[2]) ? 1000000 : 1000;
    }
    if (/^\d{1,3}([.,]\d{3})+$/.test(s)) {
      nominal = parseInt(s.replace(/[.,]/g, ''), 10) * mult;
    } else if (/^\d+([.,]\d+)?$/.test(s)) {
      nominal = Math.round(parseFloat(s.replace(',', '.')) * mult);
    }
  }
  if (!Number.isSafeInteger(nominal) || nominal <= 0 || nominal > 1e12) {
    return null;
  }
  return nominal;
}

function isValidIsoDate(s) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return false;
  const parts = s.split('-').map(Number);
  const d = new Date(Date.UTC(parts[0], parts[1] - 1, parts[2]));
  return d.getUTCFullYear() === parts[0] && d.getUTCMonth() === parts[1] - 1 && d.getUTCDate() === parts[2];
}

// v0.3.5 (F-ALANA-36): "Lainnya" hanya diterima bila user sendiri menyebutnya
// ("lainnya", "lain-lain", "lain lain", "lain2"). Bila model memilih Lainnya
// sendiri, transaksi ditahan dan user ditanya (BL-FIN-01).
function mentionsLainnya(userText) {
  return /(^|[^a-z])lain(nya|\s*-?\s*lain|2)?([^a-z]|$)/.test(String(userText == null ? '' : userText).toLowerCase());
}

function matchCategory(rawKategori, tipe, dictCategories, opts) {
  const r = matchCategoryRaw(rawKategori, tipe, dictCategories);
  const hasUserText = opts && typeof opts.userText === 'string';
  if (hasUserText && r.ok && r.matched && norm(r.category) === 'lainnya' && !mentionsLainnya(opts.userText)) {
    return { ok: true, matched: false, proposed: '', options: r.options, match_type: null, guard: 'lainnya_unrequested' };
  }
  return r;
}

function matchCategoryRaw(rawKategori, tipe, dictCategories) {
  if (!Array.isArray(dictCategories) || dictCategories.length === 0) {
    return { ok: false, error: 'Kamus kategori gagal dibaca atau kosong.' };
  }
  const eligible = dictCategories.filter(c =>
    (!c.status || c.status === 'active') &&
    (c.kind === 'category' || !c.kind) &&
    (!tipe || c.tipe === 'Both' || c.tipe === tipe)
  );
  const raw = String(rawKategori == null ? '' : rawKategori).trim();
  const nRaw = norm(raw);
  const options = eligible.map(c => c.name);

  if (!nRaw) {
    return { ok: true, matched: false, proposed: '', options, match_type: null };
  }

  const exact = eligible.find(c => norm(c.name) === nRaw);
  if (exact) {
    return { ok: true, matched: true, category: exact.name, options, match_type: 'exact' };
  }

  const byAlias = eligible.find(c =>
    Array.isArray(c.aliases) && c.aliases.some(a => norm(a) === nRaw)
  );
  if (byAlias) {
    return { ok: true, matched: true, category: byAlias.name, options, match_type: 'alias' };
  }

  const fuzzy = fuzzyCategory(raw, eligible);
  if (fuzzy) {
    return { ok: true, matched: true, category: fuzzy.name, options, match_type: 'fuzzy' };
  }

  return {
    ok: true,
    matched: false,
    proposed: normalizeCategoryName(raw),
    options,
    match_type: null,
  };
}

// v0.3.5 (F-ALANA-32): nama kategori karangan model yang hampir sama
// ("Makanan & Minuman") dipetakan ke kategori resmi ("Makan & Minum") bila
// tepat satu kandidat cocok. Kata imbuhan -an dipotong di kedua sisi; kata
// umum transaksi diabaikan; "Lainnya" tidak pernah dipilih lewat jalur ini.
const CAT_STOPWORDS = ['dan', 'and', 'untuk', 'biaya', 'pengeluaran', 'pemasukan', 'beli', 'bayar', 'pembayaran', 'kategori'];

function stemCatWord(w) {
  return w.length > 5 && w.slice(-2) === 'an' ? w.slice(0, -2) : w;
}

function catTokens(s) {
  return canonSpaces(s).split(' ')
    .filter(w => w && CAT_STOPWORDS.indexOf(w) < 0)
    .map(stemCatWord);
}

function fuzzyCategory(raw, eligible) {
  const rt = catTokens(raw);
  if (rt.length === 0) return null;
  const hits = eligible.filter(c => {
    if (norm(c.name) === 'lainnya') return false;
    const pool = catTokens(c.name);
    (Array.isArray(c.aliases) ? c.aliases : []).forEach(a => catTokens(a).forEach(t => pool.push(t)));
    return rt.every(t => pool.indexOf(t) >= 0);
  });
  return hits.length === 1 ? hits[0] : null;
}

function matchAccount(rawAkun, tipe, dictAccounts, opts) {
  const allowUmumFallback = !opts || opts.allowUmumFallback !== false;
  if (!Array.isArray(dictAccounts) || dictAccounts.length === 0) {
    return { ok: false, error: 'Kamus akun gagal dibaca atau kosong.' };
  }
  const pool = dictAccounts.filter(a =>
    (!a.status || a.status === 'active') &&
    (a.kind === 'account' || !a.kind) &&
    (!tipe || a.tipe === 'Both' || a.tipe === tipe)
  );
  const raw = String(rawAkun == null ? '' : rawAkun).trim();
  const nRaw = norm(raw);
  const validNames = pool.map(a => a.name);

  if (!raw || nRaw === 'umum') {
    return { ok: true, matched: true, account: 'Umum', fallback: false, valid_accounts: validNames };
  }

  const exact = pool.find(a => norm(a.name) === nRaw)
    || pool.find(a => Array.isArray(a.aliases) && a.aliases.some(al => norm(al) === nRaw));
  if (exact) {
    return { ok: true, matched: true, account: exact.name, fallback: false, valid_accounts: validNames };
  }

  if (allowUmumFallback) {
    return {
      ok: true,
      matched: false,
      account: 'Umum',
      fallback: true,
      note: 'Akun "' + raw + '" tidak ada di daftar baku ' + (tipe || '') + ', dicatat sebagai Umum.',
      valid_accounts: validNames,
    };
  }

  return {
    ok: true,
    matched: false,
    account: null,
    fallback: false,
    error: 'Akun "' + raw + '" tidak valid untuk ' + (tipe || 'transaksi') + '. Pilih salah satu: ' + validNames.join(', ') + ', atau Umum.',
    valid_accounts: validNames,
  };
}

function damerauLevenshtein(a, b) {
  const d = Array.from({ length: a.length + 1 }, () => Array(b.length + 1).fill(0));
  for (let x = 0; x <= a.length; x++) d[x][0] = x;
  for (let y = 0; y <= b.length; y++) d[0][y] = y;
  for (let x = 1; x <= a.length; x++) {
    for (let y = 1; y <= b.length; y++) {
      const cost = a[x - 1] === b[y - 1] ? 0 : 1;
      d[x][y] = Math.min(d[x - 1][y] + 1, d[x][y - 1] + 1, d[x - 1][y - 1] + cost);
      if (x > 1 && y > 1 && a[x - 1] === b[y - 2] && a[x - 2] === b[y - 1]) {
        d[x][y] = Math.min(d[x][y], d[x - 2][y - 2] + 1);
      }
    }
  }
  return d[a.length][b.length];
}

function parseCategoryChoice(userText, proposed, options) {
  const raw = String(userText == null ? '' : userText).trim();
  const c = canonSpaces(raw);
  const tokens = c ? c.split(' ') : [];
  const opts = Array.isArray(options) ? options : [];

  const CANCEL_WORDS = ['batal', 'cancel', 'tidak', 'nggak', 'gak', 'ga jadi', 'jangan', 'ndak', 'ora'];
  const AGREE_WORDS = ['ya', 'iya', 'yes', 'ok', 'oke', 'gas', 'lanjut', 'setuju', 'betul', 'bener', 'boleh'];
  const CREATE_PHRASES = ['buat baru', 'bikin baru', 'buat kategori baru', 'bikin kategori baru', 'buat', 'bikin', 'tambah baru'];

  if (!c) return { decision: 'clarify' };

  // Safe direction wins if cancel appears
  if (CANCEL_WORDS.some(w => (' ' + c + ' ').includes(' ' + w + ' '))) {
    return { decision: 'cancel' };
  }

  // Number selection: "yang 1", "nomor 2", "no 3", "pilih 1", or standalone "1"
  const numMatch = c.match(/^(?:yang|yg|nomor|no|pilih|pilihan|opsi)?\s*(\d+)$/);
  if (numMatch) {
    const idx = parseInt(numMatch[1], 10);
    if (idx >= 1 && idx <= opts.length) {
      return { decision: 'pick_existing', category: opts[idx - 1], index: idx };
    }
    return { decision: 'clarify' };
  }

  // Explicit "buat baru" or agree words
  // (v0.3.6: tanpa usulan kategori, "ya"/"buat baru" tidak bisa membuat apa pun; lanjut ke pencocokan opsi.)
  if (proposed && (CREATE_PHRASES.some(p => (' ' + c + ' ').includes(' ' + p + ' ')) ||
      AGREE_WORDS.some(w => tokens.includes(w)))) {
    return { decision: 'create_new', category: proposed };
  }

  // Match against existing options (exact norm, substring after stripping filler, or light fuzzy)
  const stripped = c
    .replace(/^(masukkan|masukin|masuk|gabung|gabungin|pilih|pakai|pake)\s+(ke\s+)?/i, '')
    .trim();
  const nRaw = norm(raw);
  const nStripped = norm(stripped);

  for (let k = 0; k < opts.length; k++) {
    const opt = opts[k];
    const nOpt = norm(opt);
    if (nRaw === nOpt || nStripped === nOpt) {
      return { decision: 'pick_existing', category: opt, index: k + 1 };
    }
  }

  // Fuzzy match on stripped tokens (>= 4 chars, dist <= 1)
  if (nStripped.length >= 4) {
    let best = null;
    let bestDist = 99;
    for (let k = 0; k < opts.length; k++) {
      const opt = opts[k];
      const nOpt = norm(opt);
      if (Math.abs(nOpt.length - nStripped.length) <= 2) {
        const dist = damerauLevenshtein(nStripped, nOpt);
        const maxD = nOpt.length <= 6 ? 1 : 2;
        if (dist <= maxD && dist < bestDist) {
          bestDist = dist;
          best = { decision: 'pick_existing', category: opt, index: k + 1 };
        }
      }
    }
    if (best) return best;
  }

  // v0.3.6 F-ALANA-39: nama kategori di dalam kalimat ("ini masuk ke kategori pendidikan",
  // "masukin ke belanja aja"). Usulan baru menang bila disebut; opsi lama hanya bila tepat satu.
  const padded = ' ' + c + ' ';
  const hasPhrase = name => {
    const p = canonSpaces(name);
    return Boolean(p) && padded.includes(' ' + p + ' ');
  };
  if (proposed && hasPhrase(proposed) && !opts.some(o => norm(o) === norm(proposed))) {
    return { decision: 'create_new', category: proposed };
  }
  const optHits = [];
  opts.forEach((o, k) => { if (hasPhrase(o)) optHits.push({ o, k }); });
  if (optHits.length === 1) {
    return { decision: 'pick_existing', category: optHits[0].o, index: optHits[0].k + 1 };
  }

  return { decision: 'clarify' };
}

// v0.3.6 F-ALANA-39: balasan (reply Telegram) ke pertanyaan kategori/konfirmasi dianggap
// jawaban konfirmasi meski model tidak meneruskan confirmation_id. Teks yang memuat angka
// diperlakukan sebagai transaksi baru (nominal), bukan jawaban.
function shouldAdoptBoundConfirmation(userText, pendingRow) {
  if (!pendingRow || !pendingRow.confirmation_id) return false;
  if (pendingRow.bound_via !== 'reply') return false;
  if (pendingRow.action_type !== 'log_cashflow' && pendingRow.action_type !== 'log_cashflow_category') return false;
  if (pendingRow.status && pendingRow.status !== 'awaiting') return false;
  return !/\d/.test(String(userText == null ? '' : userText));
}

function normalizeRowForFingerprint(row) {
  const r = row || {};
  return {
    Tanggal: String(r.Tanggal == null ? '' : r.Tanggal).trim(),
    Tipe: String(r.Tipe == null ? '' : r.Tipe).trim(),
    Kategori: String(r.Kategori == null ? '' : r.Kategori).trim(),
    Nominal: String(parseNominal(r.Nominal) || r.Nominal || '').trim(),
    Keterangan: String(r.Keterangan == null ? '' : r.Keterangan).replace(/\s+/g, ' ').trim(),
    Akun: String(r.Akun == null ? '' : r.Akun).trim(),
  };
}

function computeRowFingerprint(row) {
  const n = normalizeRowForFingerprint(row);
  const mat = [n.Tanggal, n.Tipe, n.Kategori, n.Nominal, n.Keterangan, n.Akun].join('|');
  return crypto.createHash('sha256').update(mat, 'utf8').digest('hex').slice(0, 16);
}

function matchesFingerprint(row, expectedFingerprint) {
  return computeRowFingerprint(row) === String(expectedFingerprint || '');
}

function validateUpdateChanges(changes, currentRow, dictCategories, dictAccounts, todayWib) {
  if (!changes || typeof changes !== 'object' || Array.isArray(changes)) {
    return { status: 'invalid', pesan: 'changes harus berupa objek.' };
  }
  const keys = Object.keys(changes).filter(k => changes[k] !== undefined && changes[k] !== null && String(changes[k]).trim() !== '');
  if (keys.length === 0) {
    return { status: 'invalid', pesan: 'Tidak ada field perubahan yang diberikan.' };
  }
  const badKeys = keys.filter(k => !ALLOWED_UPDATE_FIELDS.includes(k));
  if (badKeys.length > 0) {
    return { status: 'invalid', pesan: 'Field tidak diizinkan untuk diubah: ' + badKeys.join(', ') };
  }

  const before = normalizeRowForFingerprint(currentRow);
  const after = { ...before };

  // Tipe first so Akun & Kategori validate against effective Tipe
  if (changes.Tipe !== undefined) {
    const t = parseTipe(changes.Tipe);
    if (!t) return { status: 'invalid', pesan: 'Tipe tidak valid: "' + changes.Tipe + '". Gunakan Expense atau Income.' };
    after.Tipe = t;
  }

  if (changes.Tanggal !== undefined) {
    const tgl = String(changes.Tanggal).trim() || todayWib;
    if (!isValidIsoDate(tgl)) {
      return { status: 'invalid', pesan: 'Tanggal tidak valid ("' + tgl + '"); gunakan YYYY-MM-DD.' };
    }
    after.Tanggal = tgl;
  }

  if (changes.Nominal !== undefined) {
    const nom = parseNominal(changes.Nominal);
    if (!nom) {
      return { status: 'invalid', pesan: 'Nominal tidak valid ("' + changes.Nominal + '"); isi bilangan bulat rupiah > 0.' };
    }
    after.Nominal = String(nom);
  }

  if (changes.Keterangan !== undefined) {
    const ket = String(changes.Keterangan).replace(/\s+/g, ' ').trim().slice(0, 200);
    if (!ket) return { status: 'invalid', pesan: 'Keterangan tidak boleh kosong.' };
    after.Keterangan = ket;
  }

  if (changes.Kategori !== undefined) {
    const catRes = matchCategory(changes.Kategori, after.Tipe, dictCategories);
    if (!catRes.ok) return { status: 'error', pesan: catRes.error };
    if (!catRes.matched) {
      return {
        status: 'unknown_category',
        proposed: catRes.proposed,
        options: catRes.options,
        pesan: 'Kategori "' + catRes.proposed + '" belum ada di kamus.',
      };
    }
    after.Kategori = catRes.category;
  }

  if (changes.Akun !== undefined) {
    const accRes = matchAccount(changes.Akun, after.Tipe, dictAccounts, { allowUmumFallback: false });
    if (!accRes.ok) return { status: 'error', pesan: accRes.error };
    if (!accRes.matched) {
      return {
        status: 'invalid',
        pesan: accRes.error,
        valid_accounts: accRes.valid_accounts,
      };
    }
    after.Akun = accRes.account;
  }

  const changedFields = ALLOWED_UPDATE_FIELDS.filter(f => String(before[f]) !== String(after[f]));
  if (changedFields.length === 0) {
    return { status: 'no_change', pesan: 'Nilai baru sama dengan nilai yang sudah tercatat; tidak ada yang diubah.' };
  }

  return { status: 'ok', before, after, changed_fields: changedFields };
}

function formatRupiah(n) {
  const num = parseInt(n, 10);
  if (!Number.isFinite(num)) return String(n);
  return 'Rp' + num.toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.');
}

function formatBeforeAfterPreview(operation, beforeRow, afterRow, rowNumber) {
  const b = normalizeRowForFingerprint(beforeRow);
  const header = b.Tanggal + ' — ' + b.Keterangan + ' (' + formatRupiah(b.Nominal) + ')';
  if (operation === 'delete') {
    return 'Hapus transaksi (baris ' + rowNumber + '): ' + header + ' [' + b.Tipe + ' | ' + b.Kategori + ' | ' + b.Akun + ']\nBalas ya / batal.';
  }
  const a = normalizeRowForFingerprint(afterRow);
  const diffs = ALLOWED_UPDATE_FIELDS
    .filter(f => String(b[f]) !== String(a[f]))
    .map(f => f + ': ' + (f === 'Nominal' ? formatRupiah(b[f]) + ' -> ' + formatRupiah(a[f]) : b[f] + ' -> ' + a[f]));
  return 'Ubah transaksi ' + header + ':\n' + diffs.join('\n') + '\nBalas ya / batal.';
}

module.exports = {
  ALLOWED_SHEETS,
  ALLOWED_UPDATE_FIELDS,
  SEED_CATEGORIES,
  SEED_ACCOUNTS,
  norm,
  canonSpaces,
  normalizeCategoryName,
  validateNewCategoryName,
  parseTipe,
  parseNominal,
  isValidIsoDate,
  matchCategory,
  mentionsLainnya,
  shouldAdoptBoundConfirmation,
  matchAccount,
  damerauLevenshtein,
  parseCategoryChoice,
  normalizeRowForFingerprint,
  computeRowFingerprint,
  matchesFingerprint,
  validateUpdateChanges,
  formatBeforeAfterPreview,
};
