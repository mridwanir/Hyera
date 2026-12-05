'use strict';
// HYERA Core v0.3.4 (Alana) — logika deterministik Google Drive "Hyera".
// JavaScript murni (tanpa require) supaya bisa disalin apa adanya ke Code node n8n.
// Jangan menulis dua kurung kurawal berurutan di file ini (aturan Code node n8n).

const DRIVE_LIMITS = {
  MAX_BYTES: 10 * 1024 * 1024,   // D4: 10 MB
  MAX_PAGES: 50,                 // D4: 50 halaman
  MAX_CHARS: 60000,              // D4: 60.000 karakter
  PAGE_CHARS: 4000,              // satu "halaman" teks Docs/txt
  MAX_RESULTS: 10,               // D4: hasil cari maks 10
  MAX_DEPTH: 10,                 // D4: kedalaman folder maks 10
  SEARCH_PARENT_CHUNK: 40        // jumlah folder per klausa "in parents"
};

const FOLDER_MIME = 'application/vnd.google-apps.folder';

// ---------- 1. Id Drive dari teks / URL ----------
const ID_CHARS = '[A-Za-z0-9_-]';
const URL_ID_PATTERNS = [
  new RegExp('/d/(' + ID_CHARS + '{20,100})', 'g'),
  new RegExp('/folders/(' + ID_CHARS + '{20,100})', 'g'),
  new RegExp('[?&]id=(' + ID_CHARS + '{20,100})', 'g')
];

function isPlausibleRawId(tok) {
  return /^[A-Za-z0-9_-]{25,100}$/.test(tok) && /[0-9]/.test(tok) && /[A-Za-z]/.test(tok);
}

function extractDriveIds(text) {
  const s = String(text == null ? '' : text);
  const out = [];
  const add = (id) => { if (id && out.indexOf(id) < 0) out.push(id); };
  for (const re of URL_ID_PATTERNS) {
    re.lastIndex = 0;
    let m;
    while ((m = re.exec(s)) !== null) add(m[1]);
  }
  // Id mentah: token berdiri sendiri (bukan bagian URL yang sudah ditangkap).
  const noUrls = s.replace(/https?:\/\/\S+/g, ' ');
  for (const tok of noUrls.split(/[\s"'<>()\[\],;]+/)) {
    if (isPlausibleRawId(tok)) add(tok);
  }
  return out;
}

function idInUserText(id, userText) {
  return Boolean(id) && extractDriveIds(userText).indexOf(String(id)) >= 0;
}

function isValidFileRef(ref) {
  return /^f_[a-z0-9]{6,16}$/.test(String(ref || ''));
}

function makeFileRef(randomFn) {
  const rnd = typeof randomFn === 'function' ? randomFn : Math.random;
  let s = '';
  while (s.length < 8) s += Math.floor(rnd() * 36).toString(36);
  return 'f_' + s.slice(0, 8);
}

// D11: file lama yang dibagikan lewat link bisa butuh resourcekey (parameter di URL).
function extractResourceKey(url) {
  const m = /[?&]resourcekey=([A-Za-z0-9_-]{1,100})/i.exec(String(url || ''));
  return m ? m[1] : '';
}

// Sumber read_drive_file (§3.1). Model boleh memberi file_ref atau URL/id;
// id hanya diterima bila muncul persis di teks pesan user giliran ini.
function resolveReadSource(input) {
  const i = input || {};
  const ref = String(i.file_ref || '').trim();
  const url = String(i.drive_url || '').trim();
  if (ref) {
    if (!isValidFileRef(ref)) return { ok: false, status: 'not_allowed', reason: 'invalid_file_ref' };
    return { ok: true, kind: 'file_ref', file_ref: ref };
  }
  if (url) {
    const ids = extractDriveIds(url);
    if (!ids.length) return { ok: false, status: 'not_allowed', reason: 'no_drive_id' };
    const id = ids[0];
    if (!idInUserText(id, i.user_text)) return { ok: false, status: 'not_allowed', reason: 'id_not_in_user_text' };
    return { ok: true, kind: 'drive_id', drive_file_id: id, resource_key: extractResourceKey(url) };
  }
  return { ok: false, status: 'invalid', reason: 'missing_source' };
}

// ---------- 2. Pohon folder Hyera ----------
// folders: [{ id, name?, parents: [] }] (semua folder yang bisa dilihat credential, tanpa nama di luar Hyera).
function buildHyeraTree(rootId, folders, maxDepth) {
  const limit = Number.isFinite(maxDepth) ? maxDepth : DRIVE_LIMITS.MAX_DEPTH;
  const children = Object.create(null);
  const names = Object.create(null);
  for (const f of folders || []) {
    if (!f || !f.id) continue;
    if (f.name) names[f.id] = f.name;
    for (const p of f.parents || []) {
      (children[p] = children[p] || []).push(f.id);
    }
  }
  const nodes = Object.create(null);
  nodes[rootId] = { depth: 0, parent: null, name: 'Hyera' };
  const queue = [rootId];
  const tooDeep = [];
  let cycles = 0;
  while (queue.length) {
    const cur = queue.shift();
    const d = nodes[cur].depth;
    for (const kid of children[cur] || []) {
      if (nodes[kid]) { cycles++; continue; }
      if (d + 1 > limit) { if (tooDeep.indexOf(kid) < 0) tooDeep.push(kid); continue; }
      nodes[kid] = { depth: d + 1, parent: cur, name: names[kid] || null };
      queue.push(kid);
    }
  }
  return { root: rootId, nodes, too_deep: tooDeep, cycles };
}

function treeIds(tree) {
  return Object.keys(tree.nodes);
}

function folderPath(tree, folderId) {
  const parts = [];
  let cur = folderId;
  let guard = 0;
  while (cur && tree.nodes[cur] && guard++ < 20) {
    parts.unshift(tree.nodes[cur].name || '?');
    cur = tree.nodes[cur].parent;
  }
  return parts.join('/');
}

function isUnder(tree, folderId, ancestorId) {
  let cur = folderId;
  let guard = 0;
  while (cur && tree.nodes[cur] && guard++ < 20) {
    if (cur === ancestorId) return true;
    cur = tree.nodes[cur].parent;
  }
  return false;
}

function subtreeIds(tree, ancestorId) {
  return treeIds(tree).filter((id) => isUnder(tree, id, ancestorId));
}

// Cek leluhur file (§3.1): salah satu parent harus folder di pohon Hyera.
function checkAncestry(meta, tree) {
  const m = meta || {};
  if (!m.id) return { allowed: false, status: 'not_found', reason: 'no_metadata' };
  if (m.trashed) return { allowed: false, status: 'not_found', reason: 'trashed' };
  if (m.id === tree.root) return { allowed: true, status: 'ok', folder_id: m.id };
  const parents = Array.isArray(m.parents) ? m.parents : [];
  const hit = parents.find((p) => tree.nodes[p]);
  if (!hit) {
    const deep = parents.some((p) => tree.too_deep.indexOf(p) >= 0);
    return { allowed: false, status: 'not_allowed', reason: deep ? 'depth_exceeded' : 'outside_hyera' };
  }
  return { allowed: true, status: 'ok', folder_id: hit };
}

// D11: file di luar Hyera boleh dibaca HANYA bila URL/id-nya ditempel user giliran ini
// dan file itu milik orang lain yang dibagikan ke owner (ownedByMe === false).
// File milik owner sendiri di luar Hyera tetap ditolak (DRV-08).
function classifyReadAccess(meta, tree, sourceKind) {
  const a = checkAncestry(meta, tree);
  if (a.allowed) return { allowed: true, mode: 'hyera', status: 'ok', folder_id: a.folder_id };
  if (a.reason !== 'outside_hyera') return a;
  const m = meta || {};
  if (sourceKind !== 'drive_id') return { allowed: false, status: 'not_allowed', reason: 'outside_hyera' };
  if (m.ownedByMe === false) return { allowed: true, mode: 'shared', status: 'ok', folder_id: null };
  return { allowed: false, status: 'not_allowed', reason: m.ownedByMe === true ? 'own_file_outside_hyera' : 'outside_hyera' };
}

// ---------- 3. Jenis file (D3) ----------
const GOOGLE = 'application/vnd.google-apps.';
const XLSX_MIME = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

function extOf(name) {
  const m = String(name || '').toLowerCase().match(/\.([a-z0-9]{1,8})$/);
  return m ? m[1] : '';
}

function mimeToKind(mimeType, name) {
  const mime = String(mimeType || '').toLowerCase();
  const ext = extOf(name);
  if (mime === FOLDER_MIME) return { supported: false, reason: 'folder' };
  if (mime === GOOGLE + 'document') return { supported: true, doc_kind: 'drive_doc', route: 'text', export_mime: 'text/plain', label: 'Google Docs' };
  if (mime === GOOGLE + 'spreadsheet') return { supported: true, doc_kind: 'drive_sheet', route: 'spreadsheet', export_mime: XLSX_MIME, file_ext: 'xlsx', label: 'Google Sheets' };
  if (mime === GOOGLE + 'presentation') return { supported: true, doc_kind: 'drive_slides', route: 'pdf', export_mime: 'application/pdf', file_ext: 'pdf', label: 'Google Slides' };
  if (mime.indexOf(GOOGLE) === 0) return { supported: false, reason: 'google_type_unsupported' };
  if (/macroenabled/.test(mime) || ['xlsm', 'xltm', 'docm', 'pptm', 'xlam'].indexOf(ext) >= 0) return { supported: false, reason: 'macro' };
  if (mime === 'application/pdf' || ext === 'pdf') return { supported: true, doc_kind: 'drive_pdf', route: 'pdf', label: 'PDF' };
  if (mime === XLSX_MIME || mime === 'application/vnd.ms-excel' || mime === 'text/csv' || ['xlsx', 'xls', 'csv'].indexOf(ext) >= 0) {
    return { supported: true, doc_kind: 'drive_sheet', route: 'spreadsheet', label: ext ? ext.toUpperCase() : 'Spreadsheet' };
  }
  if (mime === 'text/plain' || mime === 'text/markdown' || ['txt', 'md'].indexOf(ext) >= 0) return { supported: true, doc_kind: 'drive_text', route: 'text', label: 'Teks' };
  if (['image/jpeg', 'image/png', 'image/webp'].indexOf(mime) >= 0 || ['jpg', 'jpeg', 'png', 'webp'].indexOf(ext) >= 0) return { supported: true, doc_kind: 'drive_image', route: 'image', label: 'Gambar' };
  if (/^(video|audio)\//.test(mime)) return { supported: false, reason: 'media' };
  if (/zip|compressed|x-rar|x-7z|x-tar/.test(mime) || ['zip', 'rar', '7z', 'tar', 'gz'].indexOf(ext) >= 0) return { supported: false, reason: 'archive' };
  return { supported: false, reason: 'unknown_type' };
}

function checkSize(sizeBytes) {
  if (sizeBytes === undefined || sizeBytes === null || sizeBytes === '') return { ok: true, known: false };
  const n = Number(sizeBytes);
  if (!Number.isFinite(n) || n < 0) return { ok: true, known: false };
  return n > DRIVE_LIMITS.MAX_BYTES ? { ok: false, status: 'too_large', bytes: n } : { ok: true, known: true, bytes: n };
}

// ---------- 4. Kode HTTP -> status §3.2 ----------
function httpToStatus(statusCode, body) {
  const code = Number(statusCode || 0);
  if (code >= 200 && code < 300) return 'ok';
  if (code === 404) return 'not_found';
  if (code === 403) {
    const reason = (((body || {}).error || {}).errors || [])[0];
    const r = reason && reason.reason;
    if (r === 'notFound') return 'not_found';
    return 'access_error';
  }
  return 'access_error'; // 0/timeout, 401, 429, 5xx, 4xx lain: jangan pernah dibilang kosong
}

// ---------- 5. Teks Docs/txt -> halaman ----------
function splitTextPages(text, opts) {
  const o = Object.assign({ pageChars: DRIVE_LIMITS.PAGE_CHARS, maxPages: DRIVE_LIMITS.MAX_PAGES, maxChars: DRIVE_LIMITS.MAX_CHARS }, opts || {});
  let t = String(text == null ? '' : text).replace(/\r\n?/g, '\n').replace(/^﻿/, '');
  const totalChars = t.length;
  let truncatedChars = false;
  if (t.length > o.maxChars) { t = t.slice(0, o.maxChars); truncatedChars = true; }
  const pages = [];
  let rest = t;
  while (rest.length) {
    let cut = rest.length;
    if (rest.length > o.pageChars) {
      const win = rest.slice(0, o.pageChars);
      const para = win.lastIndexOf('\n\n');
      const line = win.lastIndexOf('\n');
      cut = para > o.pageChars * 0.5 ? para + 2 : (line > o.pageChars * 0.5 ? line + 1 : o.pageChars);
    }
    pages.push(rest.slice(0, cut));
    rest = rest.slice(cut);
  }
  const totalPages = pages.length;
  const kept = pages.slice(0, o.maxPages).map((p, k) => ({ page_no: k + 1, text: p, char_count: p.length }));
  const nonWs = t.replace(/\s+/g, '').length;
  return {
    pages: kept,
    page_count: totalPages,
    pages_processed: kept.length,
    extracted_chars: kept.reduce((a, p) => a + p.char_count, 0),
    truncated_pages: totalPages > kept.length,
    truncated_chars: truncatedChars,
    total_chars: totalChars,
    empty: nonWs < 10
  };
}

// ---------- 6. Arsip Telegram (§4) ----------
function wibParts(date) {
  const d = date instanceof Date ? date : new Date(date);
  const w = new Date(d.getTime() + 7 * 3600 * 1000);
  const y = w.getUTCFullYear();
  const m = String(w.getUTCMonth() + 1).padStart(2, '0');
  const day = String(w.getUTCDate()).padStart(2, '0');
  return { y: String(y), ym: y + '-' + m, ymd: y + '-' + m + '-' + day };
}

function safeFileName(name, fallback) {
  let s = String(name == null ? '' : name).replace(/^.*[\\/]/, '');
  s = s.normalize ? s.normalize('NFKC') : s;
  s = s.replace(/[\u0000-\u001f\u007f]/g, '').replace(/[^A-Za-z0-9 ._()\-]/g, '_').replace(/\s+/g, ' ').replace(/_+/g, '_').trim();
  s = s.replace(/^[.\s]+/, '');
  if (!s) s = fallback || 'file';
  const ext = extOf(s);
  if (s.length > 80) {
    const base = ext ? s.slice(0, s.length - ext.length - 1) : s;
    s = base.slice(0, ext ? 79 - ext.length : 80).trim() + (ext ? '.' + ext : '');
  }
  return s;
}

function archiveName(date, sha256, fileName) {
  const p = wibParts(date);
  const sha = String(sha256 || '').toLowerCase().replace(/[^0-9a-f]/g, '').slice(0, 8) || 'nosha000';
  return p.ymd + '_' + sha + '_' + safeFileName(fileName, 'file');
}

function archiveMonth(date) {
  return wibParts(date).ym;
}

// ---------- 7. Simpan & rapikan (§4.1) ----------
const SAVE_VERBS = ['simpan', 'simpankan', 'simpen', 'simpenin', 'save', 'arsipkan', 'arsipin', 'disimpan', 'disimpen'];
const MOVE_VERBS = ['pindahkan', 'pindahin', 'pindah', 'dipindah', 'dipindahkan', 'masukkan', 'masukin'];
const SAVE_PHRASES = ['taruh di drive', 'taruh ke drive', 'taro di drive', 'masukin drive', 'masukkan ke drive'];
const NEGATIONS = ['jangan', 'gak usah', 'ga usah', 'nggak usah', 'tidak usah', 'tak usah', 'gausah', 'batal'];

function normText(s) {
  return String(s == null ? '' : s).toLowerCase().replace(/[^a-z0-9\s?]/g, ' ').replace(/\s+/g, ' ').trim();
}

// Niat simpan dicek kode dari TEKS USER giliran ini (bukan isi dokumen, bukan argumen model).
function detectSaveIntent(userText) {
  const t = normText(userText);
  if (!t) return { intent: null };
  const tokens = t.replace(/\?/g, ' ').split(' ').filter(Boolean);
  const padded = ' ' + tokens.join(' ') + ' ';
  let intent = null;
  let verb = null;
  for (const p of SAVE_PHRASES) if (padded.indexOf(' ' + p + ' ') >= 0) { intent = 'save'; verb = p; break; }
  if (!intent) {
    const idx = tokens.findIndex((w) => SAVE_VERBS.indexOf(w) >= 0);
    const mdx = tokens.findIndex((w) => MOVE_VERBS.indexOf(w) >= 0);
    if (mdx >= 0 && (idx < 0 || mdx < idx)) { intent = 'move'; verb = tokens[mdx]; }
    else if (idx >= 0) { intent = 'save'; verb = tokens[idx]; }
  }
  if (!intent) return { intent: null };
  const vpos = padded.indexOf(' ' + verb + ' ');
  const before = padded.slice(Math.max(0, vpos - 14), vpos + 1);
  if (NEGATIONS.some((n) => before.indexOf(' ' + n + ' ') >= 0)) return { intent: null, negated: true };
  // Pertanyaan status ("sudah disimpan?", "apakah tersimpan?") bukan perintah.
  if (/\?\s*$/.test(t) && /\b(sudah|udah|apakah|belum|blm|udh)\b/.test(t)) return { intent: null, question: true };
  if (intent === 'move' && !/\b(ke|jadi|sebagai)\b/.test(t)) return { intent: null, reason: 'move_without_target' };
  return { intent, verb };
}

function categoryIndex(categories) {
  const out = [];
  for (const c of categories || []) {
    if (!c || c.enabled === false) continue;
    const words = [String(c.name).toLowerCase()].concat((c.keywords || []).map((k) => String(k).toLowerCase()));
    out.push({ name: c.name, words });
  }
  return out;
}

function findCategoryWords(text, idx) {
  const t = ' ' + normText(text).replace(/\?/g, ' ') + ' ';
  const hits = [];
  for (const c of idx) {
    if (c.words.some((w) => w && t.indexOf(' ' + w + ' ') >= 0)) hits.push(c.name);
  }
  return hits;
}

// Kategori yang DISEBUT user: penanda eksplisit ("sebagai X", "ke X", "kategori X", "jadi X")
// menang; bila tidak ada, satu-satunya kategori yang disebut di teks user.
function detectUserCategory(userText, categories) {
  const idx = categoryIndex(categories);
  const t = normText(userText).replace(/\?/g, ' ');
  const m = t.match(/\b(?:sebagai|ke|kategori|folder|jadi|masuk)\s+(?:folder\s+|kategori\s+)?([a-z]+(?:\s[a-z]+)?)/g) || [];
  for (const seg of m) {
    const tail = seg.replace(/^(sebagai|ke|kategori|folder|jadi|masuk)\s+(folder\s+|kategori\s+)?/, '');
    const hits = findCategoryWords(tail, idx);
    if (hits.length === 1) return { category: hits[0], explicit: true };
  }
  const all = findCategoryWords(t, idx).filter((n) => n !== 'Lainnya');
  if (all.length === 1) return { category: all[0], explicit: false };
  if (/\b(lainnya|lain lain)\b/.test(t)) return { category: 'Lainnya', explicit: true };
  return { category: null };
}

function chooseCategory(o) {
  const cats = (o && o.categories) || [];
  const names = cats.filter((c) => c && c.enabled !== false).map((c) => c.name);
  const u = detectUserCategory(o && o.userText, cats);
  if (u.category && names.indexOf(u.category) >= 0) return { category: u.category, source: 'user', guessed: false };
  const mc = String((o && o.modelCategory) || '').trim().toLowerCase();
  const conf = Number(o && o.modelConfidence);
  const hit = names.find((n) => n.toLowerCase() === mc);
  if (hit && Number.isFinite(conf) && conf >= 0.7) return { category: hit, source: 'model', guessed: true };
  return { category: names.indexOf('Lainnya') >= 0 ? 'Lainnya' : (names[names.length - 1] || 'Lainnya'), source: 'fallback', guessed: true, reason: hit ? 'low_confidence' : (mc ? 'not_in_list' : 'no_category') };
}

function safeTitle(title, fallbackName) {
  let s = String(title == null ? '' : title).trim();
  if (!s) {
    s = String(fallbackName || '').replace(/^.*[\\/]/, '');
    s = s.replace(/\.[A-Za-z0-9]{1,8}$/, '');
    s = s.replace(/^\d{4}-\d{2}-\d{2}_[0-9a-f]{8}_/, '');
    // Nama hasil simpan sebelumnya (YYYY-MM-DD_Kategori_Judul): jangan menumpuk awalan.
    s = s.replace(/^\d{4}-\d{2}-\d{2}_[A-Za-z]{3,20}_/, '');
  }
  s = s.replace(/[\u0000-\u001f\u007f]/g, '').replace(/[^A-Za-z0-9 ()\-]/g, ' ').replace(/\s+/g, ' ').trim();
  if (s.length > 60) s = s.slice(0, 60).trim();
  return s || 'Dokumen';
}

function buildSaveName(date, category, title, originalName) {
  const ext = extOf(originalName);
  return wibParts(date).ymd + '_' + category + '_' + safeTitle(title, originalName) + (ext ? '.' + ext : '');
}

function resolveNameCollision(name, existingNames) {
  const taken = new Set((existingNames || []).map((n) => String(n)));
  if (!taken.has(name)) return name;
  const ext = extOf(name);
  const base = ext ? name.slice(0, name.length - ext.length - 1) : name;
  for (let k = 2; k < 100; k++) {
    const cand = base + '-' + k + (ext ? '.' + ext : '');
    if (!taken.has(cand)) return cand;
  }
  return base + '-' + Date.now() + (ext ? '.' + ext : '');
}

// Pindah hanya dari Hyera/telegram ke Hyera/Arsip, atau antar folder Hyera/Arsip.
function checkMoveAllowed(currentParents, tree, telegramId, arsipId) {
  const ps = Array.isArray(currentParents) ? currentParents : [];
  if (ps.length !== 1) return { allowed: false, reason: 'multi_or_no_parent' };
  const p = ps[0];
  if (isUnder(tree, p, telegramId)) return { allowed: true, from: 'telegram' };
  if (isUnder(tree, p, arsipId)) return { allowed: true, from: 'arsip' };
  return { allowed: false, reason: 'outside_save_scope' };
}

// D11: target simpan. File Telegram/Arsip dipindah seperti biasa. File orang lain di luar Hyera
// (ownedByMe === false) TIDAK dipindah: dibuat shortcut di Arsip; bila shortcut ke file itu sudah
// ada di Arsip, shortcut itu yang dipakai (dipindah/diganti nama), tidak dibuat ganda.
const SHORTCUT_MIME = 'application/vnd.google-apps.shortcut';
function planSaveTarget(meta, tree, telegramId, arsipId, shortcuts) {
  const m = meta || {};
  const mv = checkMoveAllowed(m.parents, tree, telegramId, arsipId);
  if (mv.allowed) return { mode: 'move', id: m.id, from: mv.from, old_parent: m.parents[0], old_name: m.name || '' };
  const ps = Array.isArray(m.parents) ? m.parents : [];
  const insideHyera = ps.some((p) => tree.nodes[p]) || m.id === tree.root;
  if (insideHyera || m.ownedByMe !== false) return { mode: 'reject', reason: mv.reason || 'outside_save_scope' };
  const hit = (shortcuts || []).find((f) => f && f.shortcutDetails && f.shortcutDetails.targetId === m.id &&
    Array.isArray(f.parents) && f.parents.length === 1 && isUnder(tree, f.parents[0], arsipId));
  if (hit) return { mode: 'move', id: hit.id, from: 'arsip', old_parent: hit.parents[0], old_name: hit.name || '', target_id: m.id, existing_shortcut: true };
  return { mode: 'shortcut', target_id: m.id, from: 'shared', old_name: m.name || '' };
}

// ---------- 8. Pencarian ----------
function escapeQ(s) {
  return String(s == null ? '' : s).replace(/\\/g, '\\\\').replace(/'/g, "\\'");
}

function buildSearchQueries(o) {
  const ids = (o && o.folderIds) || [];
  const chunk = (o && o.chunk) || DRIVE_LIMITS.SEARCH_PARENT_CHUNK;
  const terms = [];
  terms.push('trashed = false');
  const q = String((o && o.query) || '').trim().slice(0, 100);
  if (q) terms.push("(name contains '" + escapeQ(q) + "' or fullText contains '" + escapeQ(q) + "')");
  if (o && o.modifiedSinceIso) terms.push("modifiedTime > '" + escapeQ(o.modifiedSinceIso) + "'");
  const out = [];
  for (let k = 0; k < ids.length; k += chunk) {
    const part = ids.slice(k, k + chunk).map((id) => "'" + escapeQ(id) + "' in parents").join(' or ');
    out.push(terms.concat(['(' + part + ')']).join(' and '));
  }
  return out;
}

const ALLOWED_META = ['id', 'name', 'mimeType', 'modifiedTime', 'parents', 'webViewLink', 'size', 'trashed'];
function sanitizeFileMeta(f) {
  const o = {};
  for (const k of ALLOWED_META) if (f && f[k] !== undefined) o[k] = f[k];
  return o;
}

// F-ALANA-27: webViewLink membawa query (mis. ouid = id akun pemilik). Keluaran tool hanya memuat path link.
function cleanLink(u) {
  const m = /^https:\/\/(?:docs|drive)\.google\.com\/[^?#\s]*/.exec(String(u || ''));
  return m ? m[0] : '';
}

function kindLabel(mimeType, name) {
  if (mimeType === FOLDER_MIME) return 'Folder';
  const k = mimeToKind(mimeType, name);
  if (k.supported) return k.label;
  return 'File lain';
}

function rankSearchResults(files, tree, limit) {
  const max = Math.min(Number(limit) || DRIVE_LIMITS.MAX_RESULTS, DRIVE_LIMITS.MAX_RESULTS);
  const seen = new Set();
  const rows = [];
  for (const raw of files || []) {
    const f = sanitizeFileMeta(raw);
    if (!f.id || seen.has(f.id) || f.trashed) continue;
    const parent = (f.parents || []).find((p) => tree.nodes[p]);
    if (!parent) continue; // filter leluhur di kode
    seen.add(f.id);
    rows.push({
      drive_file_id: f.id,
      name: f.name || '(tanpa nama)',
      mime_type: f.mimeType || '',
      kind: kindLabel(f.mimeType, f.name),
      modified_time: f.modifiedTime || null,
      folder_path: folderPath(tree, parent),
      web_link: cleanLink(f.webViewLink)
    });
  }
  rows.sort((a, b) => String(b.modified_time || '').localeCompare(String(a.modified_time || '')));
  return { total: rows.length, results: rows.slice(0, max), truncated: rows.length > max };
}

// Folder lingkup pencarian (DRV-11 "folder _uji"): nama folder di pohon Hyera.
function resolveScopeFolder(tree, folderName) {
  const want = String(folderName || '').trim().toLowerCase().replace(/^hyera\//, '');
  if (!want) return { ok: true, folder_id: tree.root };
  const hits = treeIds(tree).filter((id) => {
    const n = String(tree.nodes[id].name || '').toLowerCase();
    return n === want || folderPath(tree, id).toLowerCase() === 'hyera/' + want;
  });
  if (hits.length === 1) return { ok: true, folder_id: hits[0] };
  if (hits.length > 1) return { ok: false, status: 'ambiguous_folder', count: hits.length };
  return { ok: false, status: 'no_results', reason: 'folder_not_found' };
}

const api = {
  DRIVE_LIMITS, FOLDER_MIME, extractDriveIds, idInUserText, isValidFileRef, makeFileRef, resolveReadSource,
  buildHyeraTree, treeIds, folderPath, isUnder, subtreeIds, checkAncestry, extOf, mimeToKind, checkSize,
  httpToStatus, splitTextPages, wibParts, safeFileName, archiveName, archiveMonth, detectSaveIntent,
  detectUserCategory, chooseCategory, safeTitle, buildSaveName, resolveNameCollision, checkMoveAllowed,
  escapeQ, buildSearchQueries, sanitizeFileMeta, cleanLink, kindLabel, rankSearchResults, resolveScopeFolder,
  extractResourceKey, classifyReadAccess, SHORTCUT_MIME, planSaveTarget
};
if (typeof module !== 'undefined' && module.exports) module.exports = api;
