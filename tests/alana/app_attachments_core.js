// HYERA Core v0.3.12 (Alana) - lampiran dari App (rancangan docs/alana/v0.3.12-design.md).
// JavaScript murni (tanpa require) supaya bisa disalin apa adanya ke Code node n8n:
//   validateDispatch -> Verify Request (App Intake); splitAttachments -> App Split Attachments (PA);
//   mergeResults -> App Merge Result (PA).
// Jangan menulis dua kurung kurawal berurutan di file ini (aturan Code node n8n).
'use strict';

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const ATT_KEYS = ['upload_id', 'kind', 'mime', 'name', 'size', 'sha256'];
const ATT_KINDS = ['pdf', 'spreadsheet', 'image', 'audio'];
const EXT_BY_MIME = {
  'application/pdf': 'pdf',
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
  'image/heic': 'heic',
  'text/csv': 'csv',
  'application/vnd.ms-excel': 'xls',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet': 'xlsx',
  'audio/mp4': 'm4a',
  'audio/ogg': 'ogg',
  'audio/mpeg': 'mp3',
  'audio/webm': 'webm'
};

// Lampiran dari dispatch gateway. Hasil: { ok, reason, attachments }.
function validateAttachments(raw) {
  const bad = (reason) => ({ ok: false, reason, attachments: [] });
  if (raw === undefined || raw === null) return { ok: true, reason: null, attachments: [] };
  if (!Array.isArray(raw)) return bad('attachments_shape');
  if (!raw.length) return { ok: true, reason: null, attachments: [] };
  if (raw.length > 5) return bad('attachments_count');
  const out = [];
  const seen = {};
  for (const a of raw) {
    if (!a || typeof a !== 'object' || Array.isArray(a)) return bad('attachment_shape');
    if (Object.keys(a).some((k) => ATT_KEYS.indexOf(k) < 0)) return bad('attachment_field');
    const id = String(a.upload_id || '').toLowerCase();
    if (!UUID_RE.test(id) || seen[id]) return bad('attachment_id');
    seen[id] = 1;
    if (ATT_KINDS.indexOf(a.kind) < 0) return bad('attachment_kind');
    const name = typeof a.name === 'string' ? a.name.trim() : '';
    if (!name || name.length > 200) return bad('attachment_name');
    const mime = typeof a.mime === 'string' ? a.mime.toLowerCase() : '';
    if (!mime || mime.length > 100) return bad('attachment_mime');
    if (!Number.isInteger(a.size) || a.size < 1 || a.size > 20971520) return bad('attachment_size');
    const sha = a.sha256 === null || a.sha256 === undefined ? '' : String(a.sha256).toLowerCase();
    if (sha && !/^[0-9a-f]{64}$/.test(sha)) return bad('attachment_sha');
    out.push({ upload_id: id, kind: a.kind, mime, name, size: a.size, sha256: sha });
  }
  if (out.length > 1 && out.some((a) => a.kind !== 'image')) return bad('attachments_mix');
  return { ok: true, reason: null, attachments: out };
}

// Nama berkas tanpa ekstensi ditolak validator gambar dan spreadsheet: tambahkan dari mime.
function withExtension(name, mime) {
  const n = String(name || 'berkas');
  if (/\.[A-Za-z0-9]{2,5}$/.test(n)) return n;
  const ext = EXT_BY_MIME[String(mime || '').toLowerCase()];
  return ext ? n + '.' + ext : n;
}

// Satu item per lampiran dengan field input sub-workflow ekstraksi.
// source_ref: lampiran pertama = source_ref giliran; berikutnya berakhiran -2 .. -5 (UNIQUE di hyera_document_logs).
function splitAttachments(turn) {
  const chat = turn.chat_id;
  return (turn.attachments || []).map((a, i) => ({
    upload_id: a.upload_id,
    kind: a.kind,
    source_ref: turn.source_ref + (i ? '-' + (i + 1) : ''),
    chat_id: chat,
    thread_id: 0,
    effective_session_key: 'session:personal:' + chat,
    file_id: 'app:' + a.upload_id,
    file_unique_id: a.sha256 || a.upload_id,
    file_name: withExtension(a.name, a.mime),
    mime_type: a.mime,
    file_size: a.size,
    caption: String(turn.clean_text || '').trim(),
    media_group_id: '',
    mode: 'file'
  }));
}

// Teks dari sub-workflow yang menyebut Telegram disesuaikan untuk berkas App.
function appWording(s) {
  return String(s || '')
    .split('dari Telegram').join('dari aplikasi')
    .split('Hyera/telegram').join('Hyera/app');
}

const GENERIC_FAIL = 'Maaf, berkas itu belum bisa diproses saat ini. Coba kirim ulang sebentar lagi ya.';

// turn = keluaran Normalize App Turn; items = hasil App Split Attachments; results = keluaran ekstraksi/transkripsi.
function mergeResults(turn, items, results) {
  const caption = String(turn.clean_text || '').trim();
  const kind = items.length ? items[0].kind : '';
  const base = Object.assign({}, turn, {
    upload_ids: items.map((x) => x.upload_id),
    app_any_ok: false,
    app_reject_text: '',
    app_transcript: ''
  });
  delete base.attachments;

  if (kind === 'audio') {
    const r = results[0] || {};
    const text = typeof r.text === 'string' ? r.text.trim() : '';
    if (!text) {
      base.app_reject_text = 'Maaf, pesan suaranya belum bisa kubaca. Coba rekam ulang sebentar lagi ya.';
      return base;
    }
    const full = caption ? caption + '\n' + text : text;
    base.app_any_ok = true;
    base.app_transcript = text.slice(0, 16000);
    base.clean_text = full;
    base.drive_user_text = full;
    base.has_untrusted_doc = false;
    return base;
  }

  const good = [];
  const rejected = [];
  items.forEach((it, i) => {
    const r = results[i] || {};
    if (r.status === 'processed' && r.stub_text) good.push(appWording(r.stub_text));
    else rejected.push(it.file_name + ': ' + appWording(r.user_message || GENERIC_FAIL));
  });
  if (!good.length) {
    base.app_reject_text = rejected.length === 1
      ? rejected[0].slice(items[0].file_name.length + 2)
      : rejected.join('\n');
    base.app_reject_text = base.app_reject_text || GENERIC_FAIL;
    return base;
  }
  if (rejected.length) {
    good.push('[BERKAS YANG TIDAK TERBACA - sebut ke user]\n' + rejected.join('\n'));
  }
  base.app_any_ok = true;
  base.clean_text = good.join('\n\n');
  base.drive_user_text = caption;
  base.has_untrusted_doc = true;
  return base;
}

module.exports = { validateAttachments, withExtension, splitAttachments, appWording, mergeResults };
