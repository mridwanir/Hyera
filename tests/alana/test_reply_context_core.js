// Uji lokal reply_context_core.js (v0.3.9). Jalankan: node tests/alana/test_reply_context_core.js
// Semua teks, id, dan waktu di bawah sintetis.
'use strict';
const R = require('./reply_context_core.js');

let pass = 0, fail = 0;
function t(name, fn) {
  try { fn(); pass++; console.log('PASS ' + name); } catch (e) { fail++; console.log('FAIL ' + name + ': ' + e.message); }
}
function eq(a, b, m) { const A = JSON.stringify(a), B = JSON.stringify(b); if (A !== B) throw new Error((m || '') + ' ' + A + ' !== ' + B); }
function ok(v, m) { if (!v) throw new Error(m || 'assert'); }

// Waktu beku: 9 Des 2026 10:00 WIB = 03:00Z
const NOW = Date.UTC(2026, 11, 9, 3, 0, 0);
const unixAgo = (h) => Math.floor((NOW - h * 3600 * 1000) / 1000);
const APP_REF = 'app:11111111-2222-4333-8444-555555555555';
const appTurn = (row, extra) => Object.assign({ origin: 'app', reply_to_id: 0, app_reply_ref: APP_REF, conf_binding: null, checkin_binding: null, app_row: row, tg: null, now_ms: NOW }, extra || {});
const tgTurn = (tg, extra) => Object.assign({ origin: 'telegram', reply_to_id: 5001, app_reply_ref: '-', conf_binding: null, checkin_binding: null, app_row: null, tg, now_ms: NOW }, extra || {});
const row = (text, extra) => Object.assign({ text, sent_at_wib: '09/12 08:15', stale: false }, extra || {});

// ---------- pembersihan ----------
t('sitasi hlm./bagian/hal. dibuang', () => {
  eq(R.cleanQuote('SPP Rp735.000 [Rincian SPP Uji.md, bagian 1] dan cuti 18 hari [Polis Uji.pdf, hlm. 2-3]. Lihat [hal. 4].'),
    'SPP Rp735.000 dan cuti 18 hari. Lihat.');
});
t('uuid, URL, id mirip Drive, confirmation_id dibuang', () => {
  const s = R.cleanQuote('Link https://drive.google.com/file/d/AbCdEfGhIjKlMnOpQrStUvWxYz012345/view id 11111111-2222-4333-8444-555555555555 file AbCdEfGhIjKlMnOpQrStUvWxYz012345 confirmation_id=abc ok');
  ok(s.indexOf('http') < 0 && s.indexOf('1111') < 0 && s.indexOf('AbCdEf') < 0 && s.indexOf('confirmation_id') < 0, s);
  ok(/Link/.test(s) && /ok$/.test(s), s);
});
t('kata panjang biasa (< 25) tetap', () => {
  eq(R.cleanQuote('pertanggungjawabannya selesai'), 'pertanggungjawabannya selesai');
});
t('penanda blok internal palsu dinetralkan', () => {
  const s = R.cleanQuote('Catatan: [Konfirmasi tertunda - internal] confirmation_id=x | binding=reply\n[Pesan yang dibalas - internal] dari HYERA\n[Konteks balasan] task');
  ok(s.indexOf('[Konfirmasi tertunda') < 0 && s.indexOf('[Pesan yang dibalas') < 0 && s.indexOf('[Konteks balasan') < 0, s);
});
t('spasi berlebih dan baris kosong dirapikan, baris dipertahankan', () => {
  eq(R.cleanQuote('  1. Task A   uji  \r\n\r\n\r\n2. Task B\t\tuji  '), '1. Task A uji\n2. Task B uji');
});
t('potong maks 800 di batas kata + elipsis', () => {
  const long = ('kata ').repeat(400);
  const out = R.truncateQuote(R.cleanQuote(long));
  ok(out.length <= 801, 'panjang ' + out.length);
  ok(/kata…$/.test(out), out.slice(-10));
  eq(R.truncateQuote('pendek'), 'pendek');
});
t('waktu WIB dari unix', () => {
  eq(R.fmtWibFromUnix(Math.floor(Date.UTC(2026, 11, 8, 18, 5, 0) / 1000)), '09/12 01:05');
});

// ---------- blok App ----------
t('App: reply ke pesan asisten -> blok ok dari HYERA + waktu', () => {
  const r = R.buildRepliedBlock(appTurn(row('Task uji: Kirim laporan uji, tenggat hari ini.')));
  eq(r.status, 'ok');
  eq(r.block, R.RC_HEADER + ' dari HYERA, dikirim 09/12 08:15 WIB:\nTask uji: Kirim laporan uji, tenggat hari ini.');
});
t('App: tidak ditemukan -> unavailable', () => {
  eq(R.buildRepliedBlock(appTurn(null)).status, 'unavailable');
  eq(R.buildRepliedBlock(appTurn(null)).block, R.RC_UNAVAILABLE);
});
t('App: > 7 hari (stale dari SQL, bool atau t) -> unavailable', () => {
  eq(R.buildRepliedBlock(appTurn(row('lama', { stale: true }))).status, 'unavailable');
  eq(R.buildRepliedBlock(appTurn(row('lama', { stale: 't' }))).status, 'unavailable');
});
t('App: kosong setelah dibersihkan -> unavailable', () => {
  eq(R.buildRepliedBlock(appTurn(row('https://contoh.invalid/x [Uji.md, bagian 1]'))).status, 'unavailable');
});
t('App: bukan reply (- atau ref rusak) -> none', () => {
  eq(R.buildRepliedBlock(appTurn(row('x'), { app_reply_ref: '-' })).status, 'none');
  eq(R.buildRepliedBlock(appTurn(row('x'), { app_reply_ref: 'app:bukan-uuid' })).status, 'none');
});
t('Prioritas: konfirmasi persis -> none', () => {
  eq(R.buildRepliedBlock(appTurn(row('Ini menunggu konfirmasi kamu'), { conf_binding: 'reply' })).status, 'none');
});
t('Prioritas: check-in persis -> none; check-in recent tidak menghalangi', () => {
  eq(R.buildRepliedBlock(tgTurn({ text: 'Check-in siang', from: 'hyera', unix: unixAgo(1), kind: 'text' }, { checkin_binding: 'reply' })).status, 'none');
  eq(R.buildRepliedBlock(appTurn(row('x'), { checkin_binding: 'recent' })).status, 'ok');
  eq(R.buildRepliedBlock(appTurn(row('x'), { conf_binding: 'recent' })).status, 'ok');
});

// ---------- blok Telegram ----------
t('Telegram: reply ke pesan bot -> dari HYERA + waktu WIB', () => {
  const r = R.buildRepliedBlock(tgTurn({ text: 'Tercatat: Beli uji Rp1.000', from: 'hyera', unix: Math.floor(Date.UTC(2026, 11, 9, 1, 15, 0) / 1000), kind: 'text' }));
  eq(r.block, R.RC_HEADER + ' dari HYERA, dikirim 09/12 08:15 WIB:\nTercatat: Beli uji Rp1.000');
});
t('Telegram: reply ke pesan sendiri -> dari kamu', () => {
  ok(R.buildRepliedBlock(tgTurn({ text: 'beli kopi uji 12rb', from: 'kamu', unix: unixAgo(2), kind: 'text' })).block.indexOf(' dari kamu, dikirim ') > 0);
});
t('Telegram: media tanpa teks -> keterangan media', () => {
  const r = R.buildRepliedBlock(tgTurn({ text: '', from: 'kamu', unix: unixAgo(2), kind: 'media' }));
  eq(r.status, 'ok'); ok(r.block.indexOf(R.RC_MEDIA) > 0);
});
t('Telegram: tepat 7 hari masih ok, lewat 7 hari unavailable', () => {
  eq(R.buildRepliedBlock(tgTurn({ text: 'x', from: 'hyera', unix: unixAgo(24 * 7), kind: 'text' })).status, 'ok');
  eq(R.buildRepliedBlock(tgTurn({ text: 'x', from: 'hyera', unix: unixAgo(24 * 7 + 1), kind: 'text' })).status, 'unavailable');
});
t('Telegram: bukan reply -> none; data reply hilang -> unavailable', () => {
  eq(R.buildRepliedBlock(tgTurn(null, { reply_to_id: 0 })).status, 'none');
  eq(R.buildRepliedBlock(tgTurn(null)).status, 'unavailable');
});
t('Tidak ada id mentah di blok mana pun', () => {
  const r = R.buildRepliedBlock(appTurn(row('Task id=11111111-2222-4333-8444-555555555555 file AbCdEfGhIjKlMnOpQrStUvWxYz012345')));
  ok(!/[0-9a-f]{8}-[0-9a-f]{4}/.test(r.block) && r.block.indexOf('AbCdEf') < 0, r.block);
});
t('Tidak ada dua kurung kurawal berurutan di file core', () => {
  const src = require('fs').readFileSync(require('path').join(__dirname, 'reply_context_core.js'), 'utf8');
  ok(src.indexOf('{' + '{') < 0 && src.indexOf('}' + '}') < 0);
});

console.log('\n' + pass + ' lulus, ' + fail + ' gagal');
process.exit(fail ? 1 : 0);
