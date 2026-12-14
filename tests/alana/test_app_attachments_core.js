// Uji lokal app_attachments_core.js (v0.3.12). Jalankan: node tests/alana/test_app_attachments_core.js
// Semua id, nama, dan teks sintetis.
'use strict';
const A = require('./app_attachments_core.js');

let pass = 0, fail = 0;
function t(name, fn) {
  try { fn(); pass++; console.log('PASS ' + name); } catch (e) { fail++; console.log('FAIL ' + name + ': ' + e.message); }
}
function eq(a, b, m) { const x = JSON.stringify(a), y = JSON.stringify(b); if (x !== y) throw new Error((m || '') + ' ' + x + ' !== ' + y); }
function ok(v, m) { if (!v) throw new Error(m || 'assert'); }

const id = (n) => '00000000-0000-4000-8000-00000000000' + n;
const att = (n, kind, extra) => Object.assign({ upload_id: id(n), kind, mime: kind === 'image' ? 'image/png' : 'application/pdf', name: 'uji' + n + (kind === 'image' ? '.png' : '.pdf'), size: 1000, sha256: 'a'.repeat(64) }, extra || {});
const turn = (atts, text) => ({ origin: 'app', chat_id: 999, source_ref: 'tg:999:app-x', clean_text: text || '', has_untrusted_doc: false, drive_user_text: text || '', attachments: atts });

t('tanpa lampiran atau kosong diterima', () => {
  eq(A.validateAttachments(undefined).attachments, []);
  ok(A.validateAttachments([]).ok);
});
t('1 dokumen, 5 gambar, 1 audio diterima', () => {
  ok(A.validateAttachments([att(1, 'pdf')]).ok);
  ok(A.validateAttachments([1, 2, 3, 4, 5].map((n) => att(n, 'image'))).ok);
  ok(A.validateAttachments([att(1, 'audio', { mime: 'audio/mp4' })]).ok);
});
t('6 gambar, campuran, 2 dokumen, id ganda ditolak', () => {
  eq(A.validateAttachments([1, 2, 3, 4, 5, 6].map((n) => att(n, 'image'))).reason, 'attachments_count');
  eq(A.validateAttachments([att(1, 'image'), att(2, 'pdf')]).reason, 'attachments_mix');
  eq(A.validateAttachments([att(1, 'pdf'), att(2, 'pdf')]).reason, 'attachments_mix');
  eq(A.validateAttachments([att(1, 'image'), att(1, 'image')]).reason, 'attachment_id');
});
t('bentuk tidak sah ditolak', () => {
  eq(A.validateAttachments('x').reason, 'attachments_shape');
  eq(A.validateAttachments([att(1, 'pdf', { url: 'http://x' })]).reason, 'attachment_field');
  eq(A.validateAttachments([att(1, 'video')]).reason, 'attachment_kind');
  eq(A.validateAttachments([att(1, 'pdf', { size: 20971521 })]).reason, 'attachment_size');
  eq(A.validateAttachments([att(1, 'pdf', { upload_id: '../x' })]).reason, 'attachment_id');
  eq(A.validateAttachments([att(1, 'pdf', { name: '' })]).reason, 'attachment_name');
  ok(A.validateAttachments([att(1, 'pdf', { sha256: null })]).ok);
});
t('source_ref unik: pertama tanpa akhiran, berikutnya -2..-5', () => {
  const s = A.splitAttachments(turn([1, 2, 3, 4, 5].map((n) => att(n, 'image'))));
  eq(s.map((x) => x.source_ref), ['tg:999:app-x', 'tg:999:app-x-2', 'tg:999:app-x-3', 'tg:999:app-x-4', 'tg:999:app-x-5']);
  eq(s[0].file_id, 'app:' + id(1));
  eq(s[0].effective_session_key, 'session:personal:999');
});
t('nama tanpa ekstensi dilengkapi dari mime', () => {
  eq(A.withExtension('foto', 'image/jpeg'), 'foto.jpg');
  eq(A.withExtension('data.CSV', 'text/csv'), 'data.CSV');
  eq(A.withExtension('v1.2 catatan', 'text/csv'), 'v1.2 catatan.csv');
});
t('dokumen diproses: stub, untrusted, caption jadi drive_user_text', () => {
  const tn = turn([att(1, 'pdf')], 'ringkas ya');
  const m = A.mergeResults(tn, A.splitAttachments(tn), [{ status: 'processed', stub_text: '[DOKUMEN]\narsip_drive: GAGAL tersimpan di Hyera/telegram.' }]);
  ok(m.app_any_ok && m.has_untrusted_doc);
  ok(m.clean_text.includes('Hyera/app') && !m.clean_text.includes('Hyera/telegram'));
  eq(m.drive_user_text, 'ringkas ya');
  eq(m.upload_ids, [id(1)]);
  ok(!('attachments' in m));
});
t('satu berkas ditolak: pesan apa adanya, tanpa "Telegram"', () => {
  const tn = turn([att(1, 'pdf')]);
  const m = A.mergeResults(tn, A.splitAttachments(tn), [{ status: 'download_failed', user_message: 'Dokumen gagal diunduh dari Telegram. Coba lagi.' }]);
  ok(!m.app_any_ok);
  eq(m.app_reject_text, 'Dokumen gagal diunduh dari aplikasi. Coba lagi.');
});
t('album sebagian gagal: yang berhasil diteruskan, yang gagal disebut', () => {
  const tn = turn([att(1, 'image'), att(2, 'image')]);
  const m = A.mergeResults(tn, A.splitAttachments(tn), [{ status: 'processed', stub_text: 'STUB1' }, { error: 'x' }]);
  ok(m.app_any_ok && m.clean_text.includes('STUB1') && m.clean_text.includes('uji2.png'));
});
t('album semua gagal', () => {
  const tn = turn([att(1, 'image'), att(2, 'image')]);
  const m = A.mergeResults(tn, A.splitAttachments(tn), [{}, {}]);
  ok(!m.app_any_ok && m.app_reject_text.split('\n').length === 2);
});
t('audio: transkrip jadi teks, tidak untrusted', () => {
  const tn = turn([att(1, 'audio', { mime: 'audio/mp4', name: 'suara' })]);
  const m = A.mergeResults(tn, A.splitAttachments(tn), [{ text: ' catat kopi ' }]);
  eq([m.clean_text, m.app_transcript, m.drive_user_text, m.has_untrusted_doc], ['catat kopi', 'catat kopi', 'catat kopi', false]);
});
t('audio gagal ditranskripsi: ditolak jujur', () => {
  const tn = turn([att(1, 'audio')]);
  const m = A.mergeResults(tn, A.splitAttachments(tn), [{ error: 'x' }]);
  ok(!m.app_any_ok && m.app_reject_text.length > 0 && m.app_transcript === '');
});

console.log('\n' + pass + ' lulus, ' + fail + ' gagal');
process.exit(fail ? 1 : 0);
