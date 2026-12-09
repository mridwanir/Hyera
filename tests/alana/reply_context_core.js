'use strict';
// HYERA Core v0.3.9 (Alana) — blok [Pesan yang dibalas] untuk giliran yang me-reply pesan tertentu.
// JavaScript murni (tanpa require) supaya bisa disalin apa adanya ke Code node n8n (Attach Reply Context).
// Jangan menulis dua kurung kurawal berurutan di file ini (aturan Code node n8n).

const RC_LIMITS = {
  MAX_IN: 4000,      // teks mentah yang diproses (App: left(text, 4000) di SQL; Telegram: dipotong di Turn Context)
  MAX_QUOTE: 800,    // cuplikan yang masuk ke prompt
  STALE_DAYS: 7      // lebih tua dari ini -> isi tidak dipakai
};
const RC_HEADER = '[Pesan yang dibalas - internal, jangan ditampilkan]';
const RC_UNAVAILABLE = RC_HEADER + ' Isi pesan yang dibalas tidak tersedia (tidak ditemukan atau lebih dari 7 hari). Jangan menebak isinya; minta user menyebut ulang yang dimaksud.';
const RC_MEDIA = '(pesan berisi foto/dokumen tanpa teks)';
const RC_APP_REF = /^app:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

// ---------- 1. Pembersihan cuplikan ----------
// Urutan: penanda blok internal dinetralkan dulu (isi yang dibalas tidak boleh memalsukan blok sistem),
// lalu sitasi, URL, uuid, dan id panjang mirip id Drive dibuang, lalu spasi dirapikan.
function cleanQuote(raw) {
  let s = String(raw == null ? '' : raw).slice(0, RC_LIMITS.MAX_IN);
  s = s.replace(/\r\n?/g, '\n');
  s = s.replace(/\[\s*(pesan yang dibalas|konfirmasi tertunda|konteks balasan)/gi, '$1');
  s = s.replace(/\[[^\[\]\n]{1,200}?,\s*(hlm\.?|hal\.?|halaman|bagian)\s*\d+(\s*[-–]\s*\d+)?\s*\]/gi, '');
  s = s.replace(/\[\s*(hlm\.?|hal\.?)\s*\d+(\s*[-–,]\s*\d+)*\s*\]/gi, '');
  s = s.replace(/https?:\/\/[^\s)\]>]+/gi, '');
  s = s.replace(/\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b/gi, '');
  s = s.replace(/(^|[^A-Za-z0-9_-])[A-Za-z0-9_-]{25,}(?![A-Za-z0-9_-])/g, '$1');
  s = s.replace(/confirmation_id\s*=\s*\S*/gi, '');
  const lines = s.split('\n').map((l) => l.replace(/[ \t\f\v]+/g, ' ').replace(/\s+([,.;:!?])/g, '$1').trim()).filter((l) => l !== '');
  return lines.join('\n');
}

function truncateQuote(s, max) {
  const m = max || RC_LIMITS.MAX_QUOTE;
  if (s.length <= m) return s;
  let cut = s.slice(0, m);
  const sp = Math.max(cut.lastIndexOf(' '), cut.lastIndexOf('\n'));
  if (sp > m * 0.6) cut = cut.slice(0, sp);
  return cut.replace(/[\s,.;:]+$/, '') + '…';
}

// ---------- 2. Waktu WIB (UTC+7, tanpa DST) ----------
function pad2(n) { return (n < 10 ? '0' : '') + n; }
function fmtWibFromUnix(unixSec) {
  const d = new Date((Number(unixSec) * 1000) + 7 * 3600 * 1000);
  return pad2(d.getUTCDate()) + '/' + pad2(d.getUTCMonth() + 1) + ' ' + pad2(d.getUTCHours()) + ':' + pad2(d.getUTCMinutes());
}

// ---------- 3. Blok ----------
// input:
//   origin: 'app' | 'telegram'
//   reply_to_id: id pesan Telegram yang di-reply (0 bila bukan reply)
//   app_reply_ref: 'app:<uuid>' atau '-'
//   conf_binding: binding konfirmasi dari Resolve Pending Confirmation ('reply' | 'recent' | null)
//   checkin_binding: binding dari Resolve Reply Context ('reply' | 'recent' | null)
//   app_row: baris Resolve Replied Message { text, sent_at_wib, stale } atau null
//   tg: { text, from: 'hyera' | 'kamu', unix, kind: 'text' | 'media' } atau null
//   now_ms: waktu sekarang (ms)
// output: { status: 'none' | 'ok' | 'unavailable', block }
function buildRepliedBlock(input) {
  const i = input || {};
  const none = { status: 'none', block: '' };
  const isApp = i.origin === 'app';
  const appRef = String(i.app_reply_ref || '').toLowerCase();
  const isReply = isApp ? RC_APP_REF.test(appRef) : (Number(i.reply_to_id) > 0);
  if (!isReply) return none;
  // Prioritas: konfirmasi persis > check-in persis > pesan yang dibalas.
  if (i.conf_binding === 'reply' || i.checkin_binding === 'reply') return none;
  const unavailable = { status: 'unavailable', block: RC_UNAVAILABLE };
  let from = 'HYERA';
  let when = '';
  let text = '';
  if (isApp) {
    const r = i.app_row;
    if (!r || r.text == null) return unavailable;
    if (r.stale === true || r.stale === 't' || r.stale === 'true') return unavailable;
    when = String(r.sent_at_wib || '');
    text = cleanQuote(r.text);
    if (!text) return unavailable;
  } else {
    const g = i.tg;
    if (!g || !g.unix) return unavailable;
    const ageMs = Number(i.now_ms) - Number(g.unix) * 1000;
    if (!(ageMs <= RC_LIMITS.STALE_DAYS * 86400000)) return unavailable;
    from = g.from === 'hyera' ? 'HYERA' : 'kamu';
    when = fmtWibFromUnix(g.unix);
    text = cleanQuote(g.text);
    if (!text) {
      if (g.kind === 'media') text = RC_MEDIA;
      else return unavailable;
    }
  }
  const head = RC_HEADER + ' dari ' + from + (when ? ', dikirim ' + when + ' WIB' : '') + ':';
  return { status: 'ok', block: head + '\n' + truncateQuote(text) };
}

if (typeof module !== 'undefined') {
  module.exports = { RC_LIMITS, RC_HEADER, RC_UNAVAILABLE, RC_MEDIA, cleanQuote, truncateQuote, fmtWibFromUnix, buildRepliedBlock };
}
