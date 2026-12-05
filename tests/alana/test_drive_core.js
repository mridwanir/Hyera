// Uji lokal drive_core.js (v0.3.4). Jalankan: node tests/alana/test_drive_core.js
// Semua id dan nama di bawah sintetis (bukan id Drive asli).
'use strict';
const fs = require('fs');
const path = require('path');
const D = require('./drive_core.js');

let pass = 0, fail = 0;
function t(name, fn) {
  try { fn(); pass++; console.log('PASS ' + name); } catch (e) { fail++; console.log('FAIL ' + name + ': ' + e.message); }
}
function eq(a, b, m) { const A = JSON.stringify(a), B = JSON.stringify(b); if (A !== B) throw new Error((m || '') + ' ' + A + ' !== ' + B); }
function ok(v, m) { if (!v) throw new Error(m || 'assert'); }

const ROOT = 'ROOTxxxxxxxxxxxxxxxxxxxxxxx1';
const TG = 'TELEGRAMxxxxxxxxxxxxxxxxxxx2';
const MON = 'MONTHxxxxxxxxxxxxxxxxxxxxxx3';
const ARS = 'ARSIPxxxxxxxxxxxxxxxxxxxxxx4';
const INV = 'INVOICExxxxxxxxxxxxxxxxxxxx5';
const Y26 = 'YEAR2026xxxxxxxxxxxxxxxxxxx6';
const UJI = 'UJIxxxxxxxxxxxxxxxxxxxxxxxx7';
const OUT = 'OUTSIDExxxxxxxxxxxxxxxxxxxx8';
const FOLDERS = [
  { id: TG, name: 'telegram', parents: [ROOT] },
  { id: MON, name: '2026-12', parents: [TG] },
  { id: ARS, name: 'Arsip', parents: [ROOT] },
  { id: INV, name: 'Invoice', parents: [ARS] },
  { id: Y26, name: '2026', parents: [INV] },
  { id: UJI, name: '_uji', parents: [ROOT] },
  { id: OUT, parents: ['someOtherRootxxxxxxxxxxxx9'] }
];
const CATS = [
  { name: 'Rapat', keywords: ['notulen', 'rapat', 'agenda', 'meeting', 'risalah', 'minutes'] },
  { name: 'Undangan', keywords: ['undangan', 'invitation', 'mengundang', 'rsvp'] },
  { name: 'Invoice', keywords: ['invoice', 'tagihan', 'faktur', 'jatuh tempo', 'due date', 'bill'] },
  { name: 'Kuitansi', keywords: ['kuitansi', 'kwitansi', 'struk', 'receipt', 'bukti bayar', 'lunas', 'tunai'] },
  { name: 'Kontrak', keywords: ['kontrak', 'perjanjian', 'mou', 'agreement', 'para pihak', 'pasal'] },
  { name: 'Surat', keywords: ['surat', 'nomor surat', 'perihal', 'surat keputusan', 'sk', 'kepada yth'] },
  { name: 'Laporan', keywords: ['laporan', 'report', 'ringkasan eksekutif', 'periode'] },
  { name: 'Identitas', keywords: ['ktp', 'paspor', 'passport', 'kartu keluarga', 'nik', 'sim'] },
  { name: 'Lainnya', keywords: [] }
];
const DOC_ID = '1AbCdEfGhIjKlMnOpQrStUvWxYz0123456789';
const tree = D.buildHyeraTree(ROOT, FOLDERS);

t('ekstrak id dari URL Docs/Sheets/Slides/Drive dan id mentah', () => {
  eq(D.extractDriveIds('https://docs.google.com/document/d/' + DOC_ID + '/edit?usp=sharing'), [DOC_ID]);
  eq(D.extractDriveIds('cek https://docs.google.com/spreadsheets/d/' + DOC_ID + '/edit#gid=0 total kolom Biaya'), [DOC_ID]);
  eq(D.extractDriveIds('https://docs.google.com/presentation/d/' + DOC_ID + '/view'), [DOC_ID]);
  eq(D.extractDriveIds('https://drive.google.com/file/d/' + DOC_ID + '/view'), [DOC_ID]);
  eq(D.extractDriveIds('https://drive.google.com/open?id=' + DOC_ID), [DOC_ID]);
  eq(D.extractDriveIds('id-nya ' + DOC_ID + ' ya'), [DOC_ID]);
  eq(D.extractDriveIds('apa isi file laporan uji.pdf'), []);
  eq(D.extractDriveIds('kata_kata_panjang_sekali_tanpa_angka_apapun'), []);
});

t('id harus muncul di teks user giliran ini (§3.1)', () => {
  const url = 'https://drive.google.com/file/d/' + DOC_ID + '/view';
  eq(D.resolveReadSource({ drive_url: url, user_text: 'baca ' + url }), { ok: true, kind: 'drive_id', drive_file_id: DOC_ID, resource_key: '' });
  eq(D.resolveReadSource({ drive_url: url, user_text: 'baca file yang disebut di dokumen tadi' }).reason, 'id_not_in_user_text');
  eq(D.resolveReadSource({ drive_url: DOC_ID, user_text: 'https://docs.google.com/document/d/' + DOC_ID + '/edit' }).ok, true);
  eq(D.resolveReadSource({ drive_url: 'bukan url', user_text: 'bukan url' }).reason, 'no_drive_id');
  eq(D.resolveReadSource({}).status, 'invalid');
});

t('validasi file_ref', () => {
  ok(D.isValidFileRef('f_a1b2c3d4'));
  ok(!D.isValidFileRef('f_A1B2C3D4'));
  ok(!D.isValidFileRef("f_a1b2c3d4' OR 1=1"));
  ok(!D.isValidFileRef(DOC_ID));
  let n = 0; const fake = () => [0.1, 0.5, 0.9, 0.33, 0.77, 0.01, 0.42, 0.68][n++ % 8];
  ok(D.isValidFileRef(D.makeFileRef(fake)));
  eq(D.resolveReadSource({ file_ref: 'f_zzzzzzzz' }), { ok: true, kind: 'file_ref', file_ref: 'f_zzzzzzzz' });
  eq(D.resolveReadSource({ file_ref: '../etc', drive_url: DOC_ID, user_text: DOC_ID }).status, 'not_allowed');
});

t('pohon Hyera: subfolder, path, di luar', () => {
  eq(D.folderPath(tree, Y26), 'Hyera/Arsip/Invoice/2026');
  eq(D.folderPath(tree, MON), 'Hyera/telegram/2026-12');
  ok(!tree.nodes[OUT]);
  eq(D.checkAncestry({ id: 'f1', parents: [Y26] }, tree).status, 'ok');
  eq(D.checkAncestry({ id: 'f2', parents: [OUT] }, tree), { allowed: false, status: 'not_allowed', reason: 'outside_hyera' });
  eq(D.checkAncestry({ id: 'f3', parents: [UJI], trashed: true }, tree).status, 'not_found');
  eq(D.checkAncestry({ id: 'f4', parents: [] }, tree).status, 'not_allowed');
  eq(D.checkAncestry({ id: ROOT, parents: ['x'] }, tree).status, 'ok');
  eq(D.subtreeIds(tree, ARS).sort(), [ARS, INV, Y26].sort());
});

t('pohon Hyera: kedalaman maks 10 dan siklus', () => {
  const chain = [];
  let parent = ROOT;
  for (let k = 1; k <= 12; k++) { const id = 'DEEP' + String(k).padStart(2, '0') + 'xxxxxxxxxxxxxxxxxxxxx'; chain.push({ id, name: 'L' + k, parents: [parent] }); parent = id; }
  const t2 = D.buildHyeraTree(ROOT, chain);
  ok(t2.nodes[chain[9].id], 'level 10 masuk');
  ok(!t2.nodes[chain[10].id], 'level 11 tidak masuk');
  eq(D.checkAncestry({ id: 'deepfile', parents: [chain[10].id] }, t2).reason, 'depth_exceeded');
  const cyc = D.buildHyeraTree(ROOT, [{ id: 'A1', parents: [ROOT, 'B1'] }, { id: 'B1', parents: ['A1'] }, { id: ROOT, parents: ['B1'] }]);
  ok(cyc.cycles >= 1);
  ok(cyc.nodes.A1 && cyc.nodes.B1);
});

t('file dipindah keluar Hyera -> not_allowed saat dibaca', () => {
  eq(D.checkAncestry({ id: 'moved', parents: [UJI] }, tree).status, 'ok');
  eq(D.checkAncestry({ id: 'moved', parents: [OUT] }, tree).status, 'not_allowed');
});

t('mime -> doc_kind (D3)', () => {
  eq(D.mimeToKind('application/vnd.google-apps.document', 'Catatan Uji').doc_kind, 'drive_doc');
  eq(D.mimeToKind('application/vnd.google-apps.spreadsheet', 'x').route, 'spreadsheet');
  eq(D.mimeToKind('application/vnd.google-apps.presentation', 'x').export_mime, 'application/pdf');
  eq(D.mimeToKind('application/pdf', 'laporan uji.pdf').doc_kind, 'drive_pdf');
  eq(D.mimeToKind('text/csv', 'data.csv').doc_kind, 'drive_sheet');
  eq(D.mimeToKind('application/octet-stream', 'data.xlsx').doc_kind, 'drive_sheet');
  eq(D.mimeToKind('text/markdown', 'catatan.md').doc_kind, 'drive_text');
  eq(D.mimeToKind('image/jpeg', 'struk.jpg').doc_kind, 'drive_image');
  eq(D.mimeToKind('application/vnd.ms-excel.sheet.macroEnabled.12', 'a.xlsm').reason, 'macro');
  eq(D.mimeToKind('application/octet-stream', 'a.xlsm').reason, 'macro');
  eq(D.mimeToKind('video/mp4', 'a.mp4').reason, 'media');
  eq(D.mimeToKind('application/zip', 'a.zip').reason, 'archive');
  eq(D.mimeToKind('application/vnd.google-apps.form', 'f').reason, 'google_type_unsupported');
  eq(D.mimeToKind(D.FOLDER_MIME, 'f').reason, 'folder');
});

t('batas D4: ukuran 10 MB', () => {
  eq(D.checkSize(10 * 1024 * 1024).ok, true);
  eq(D.checkSize(10 * 1024 * 1024 + 1).status, 'too_large');
  eq(D.checkSize(undefined), { ok: true, known: false });
  eq(D.DRIVE_LIMITS.MAX_RESULTS, 10);
  eq(D.DRIVE_LIMITS.MAX_DEPTH, 10);
});

t('error HTTP -> status §3.2 (gagal akses bukan kosong)', () => {
  eq(D.httpToStatus(200), 'ok');
  eq(D.httpToStatus(404), 'not_found');
  eq(D.httpToStatus(403, { error: { errors: [{ reason: 'notFound' }] } }), 'not_found');
  eq(D.httpToStatus(403, { error: { errors: [{ reason: 'insufficientFilePermissions' }] } }), 'access_error');
  eq(D.httpToStatus(401), 'access_error');
  eq(D.httpToStatus(429), 'access_error');
  eq(D.httpToStatus(503), 'access_error');
  eq(D.httpToStatus(0), 'access_error');
  eq(D.httpToStatus(undefined), 'access_error');
});

t('teks Docs -> halaman, batas 50 halaman / 60.000 karakter', () => {
  const r = D.splitTextPages('Judul\n\n' + 'Paragraf uji. '.repeat(500));
  ok(r.pages.length >= 2);
  eq(r.pages[0].page_no, 1);
  ok(r.pages.every((p) => p.char_count <= 4000));
  eq(r.empty, false);
  const big = D.splitTextPages('x'.repeat(70000));
  eq(big.truncated_chars, true);
  eq(big.extracted_chars, 60000);
  const many = D.splitTextPages('y'.repeat(30000), { pageChars: 500, maxChars: 60000 });
  eq(many.pages_processed, 50);
  eq(many.truncated_pages, true);
  eq(D.splitTextPages('   \n ').empty, true);
});

t('nama arsip aman + folder bulanan WIB', () => {
  const d = new Date('2026-11-30T18:30:00Z'); // 1 Des 01.30 WIB
  eq(D.archiveMonth(d), '2026-12');
  eq(D.archiveName(d, 'ABCDEF0123456789', 'laporan uji.pdf'), '2026-12-01_abcdef01_laporan uji.pdf');
  eq(D.archiveName(d, 'abcdef01', '../../rahasia/../x.pdf'), '2026-12-01_abcdef01_x.pdf');
  eq(D.archiveName(d, 'abcdef01', 'a/b\\c:d*?.xlsx'), '2026-12-01_abcdef01_c_d_.xlsx');
  eq(D.archiveName(d, '', ''), '2026-12-01_nosha000_file');
  const long = D.archiveName(d, 'abcdef01', 'n'.repeat(200) + '.pdf');
  ok(long.length <= 20 + 80 && /\.pdf$/.test(long), long);
  eq(D.archiveName(d, 'abcdef01', 'foto_123.jpg'), '2026-12-01_abcdef01_foto_123.jpg');
});

t('niat simpan dari teks user', () => {
  eq(D.detectSaveIntent('simpan file ini').intent, 'save');
  eq(D.detectSaveIntent('Simpan').intent, 'save');
  eq(D.detectSaveIntent('tolong disimpan ya').intent, 'save');
  eq(D.detectSaveIntent('simpan sebagai rapat').intent, 'save');
  eq(D.detectSaveIntent('arsipkan invoice tadi').intent, 'save');
  eq(D.detectSaveIntent('taruh di drive dong').intent, 'save');
  eq(D.detectSaveIntent('pindahkan yang tadi ke Kontrak').intent, 'move');
  eq(D.detectSaveIntent('isinya apa?').intent, null);
  eq(D.detectSaveIntent('jangan simpan file ini').intent, null);
  eq(D.detectSaveIntent('sudah disimpan?').intent, null);
  eq(D.detectSaveIntent('file ini tersimpan di mana?').intent, null);
  eq(D.detectSaveIntent('ringkas dokumen ini').intent, null);
  eq(D.detectSaveIntent('').intent, null);
  eq(D.detectSaveIntent('pindah dong').intent, null);
});

t('kategori: kata user menang, model tervalidasi, ragu -> Lainnya', () => {
  eq(D.chooseCategory({ userText: 'simpan sebagai rapat', modelCategory: 'Laporan', modelConfidence: 0.95, categories: CATS }), { category: 'Rapat', source: 'user', guessed: false });
  eq(D.chooseCategory({ userText: 'pindahkan yang tadi ke Kontrak', modelCategory: 'Undangan', modelConfidence: 0.9, categories: CATS }).category, 'Kontrak');
  eq(D.chooseCategory({ userText: 'simpan invoice tadi sebagai invoice', categories: CATS }).category, 'Invoice');
  eq(D.chooseCategory({ userText: 'simpan file ini', modelCategory: 'Invoice', modelConfidence: 0.9, categories: CATS }), { category: 'Invoice', source: 'model', guessed: true });
  eq(D.chooseCategory({ userText: 'simpan', modelCategory: 'Undangan', modelConfidence: 0.6, categories: CATS }).category, 'Lainnya');
  eq(D.chooseCategory({ userText: 'simpan', modelCategory: 'Rahasia Negara', modelConfidence: 0.99, categories: CATS }).reason, 'not_in_list');
  eq(D.chooseCategory({ userText: 'simpan', categories: CATS }).category, 'Lainnya');
  eq(D.chooseCategory({ userText: 'simpan', modelCategory: 'invoice', modelConfidence: 0.8, categories: CATS }).category, 'Invoice');
  eq(D.detectUserCategory('simpan', CATS).category, null);
  eq(D.detectUserCategory('simpan ke lainnya', CATS).category, 'Lainnya');
});

t('nama rapi + akhiran bentrok', () => {
  const d = new Date('2026-12-05T03:00:00Z');
  eq(D.buildSaveName(d, 'Invoice', 'Toko Uji', '2026-12-05_abcdef01_invoice uji.pdf'), '2026-12-05_Invoice_Toko Uji.pdf');
  eq(D.buildSaveName(d, 'Rapat', '', '2026-12-05_abcdef01_notulen uji.pdf'), '2026-12-05_Rapat_notulen uji.pdf');
  eq(D.buildSaveName(d, 'Lainnya', '../../etc/passwd', 'x.pdf'), '2026-12-05_Lainnya_etc passwd.pdf');
  eq(D.resolveNameCollision('a.pdf', []), 'a.pdf');
  eq(D.resolveNameCollision('a.pdf', ['a.pdf']), 'a-2.pdf');
  eq(D.resolveNameCollision('a.pdf', ['a.pdf', 'a-2.pdf']), 'a-3.pdf');
  eq(D.resolveNameCollision('tanpa ext', ['tanpa ext']), 'tanpa ext-2');
});

t('pindah hanya telegram -> Arsip atau antar Arsip', () => {
  eq(D.checkMoveAllowed([MON], tree, TG, ARS), { allowed: true, from: 'telegram' });
  eq(D.checkMoveAllowed([Y26], tree, TG, ARS), { allowed: true, from: 'arsip' });
  eq(D.checkMoveAllowed([UJI], tree, TG, ARS).allowed, false);
  eq(D.checkMoveAllowed([OUT], tree, TG, ARS).allowed, false);
  eq(D.checkMoveAllowed([MON, UJI], tree, TG, ARS).allowed, false);
});

t('query pencarian: escape, rentang tanggal, chunk folder', () => {
  const qs = D.buildSearchQueries({ query: "anggaran o'brien", folderIds: [ROOT, TG], modifiedSinceIso: '2026-11-28T00:00:00Z' });
  eq(qs.length, 1);
  ok(qs[0].indexOf("name contains 'anggaran o\\'brien'") >= 0, qs[0]);
  ok(qs[0].indexOf("modifiedTime > '2026-11-28T00:00:00Z'") >= 0);
  ok(qs[0].indexOf("'" + ROOT + "' in parents or '" + TG + "' in parents") >= 0);
  const many = Array.from({ length: 85 }, (_, k) => 'F' + k);
  eq(D.buildSearchQueries({ query: 'x', folderIds: many }).length, 3);
  ok(D.buildSearchQueries({ query: '', folderIds: [ROOT] })[0].indexOf('contains') < 0);
});

t('hasil cari: filter leluhur, tanpa email, urut terbaru, maks 10', () => {
  const files = [
    { id: 'a', name: 'Anggaran Uji 2026', mimeType: 'application/vnd.google-apps.spreadsheet', modifiedTime: '2026-12-01T00:00:00Z', parents: [UJI], webViewLink: 'https://x/a', owners: [{ emailAddress: 'someone@example.com' }], lastModifyingUser: { emailAddress: 'x@example.com' } },
    { id: 'b', name: 'Di luar', mimeType: 'application/pdf', modifiedTime: '2026-12-03T00:00:00Z', parents: [OUT] },
    { id: 'c', name: 'Laporan', mimeType: 'application/pdf', modifiedTime: '2026-12-04T00:00:00Z', parents: [Y26] },
    { id: 'a', name: 'Anggaran Uji 2026', mimeType: 'application/vnd.google-apps.spreadsheet', modifiedTime: '2026-12-01T00:00:00Z', parents: [UJI] }
  ];
  const r = D.rankSearchResults(files, tree, 10);
  eq(r.results.map((x) => x.drive_file_id), ['c', 'a']);
  eq(r.results[1].folder_path, 'Hyera/_uji');
  eq(r.results[1].kind, 'Google Sheets');
  ok(JSON.stringify(r).indexOf('@') < 0, 'tidak boleh ada email');
  const lots = Array.from({ length: 15 }, (_, k) => ({ id: 'z' + k, name: 'n' + k, mimeType: 'text/plain', modifiedTime: '2026-12-0' + (k % 9 + 1) + 'T00:00:00Z', parents: [UJI] }));
  const r2 = D.rankSearchResults(lots, tree, 50);
  eq(r2.results.length, 10);
  eq(r2.truncated, true);
  eq(D.sanitizeFileMeta(files[0]).owners, undefined);
});

t('lingkup folder (DRV-11)', () => {
  eq(D.resolveScopeFolder(tree, '_uji'), { ok: true, folder_id: UJI });
  eq(D.resolveScopeFolder(tree, 'Hyera/_uji'), { ok: true, folder_id: UJI });
  eq(D.resolveScopeFolder(tree, ''), { ok: true, folder_id: ROOT });
  eq(D.resolveScopeFolder(tree, 'tidak ada').status, 'no_results');
});

t('link tanpa query (F-ALANA-27)', () => {
  eq(D.cleanLink('https://docs.google.com/document/d/AbC_123/edit?usp=drivesdk&ouid=999&rtpof=true'), 'https://docs.google.com/document/d/AbC_123/edit');
  eq(D.cleanLink('https://drive.google.com/file/d/XyZ-9/view?usp=drivesdk#x'), 'https://drive.google.com/file/d/XyZ-9/view');
  eq(D.cleanLink('https://evil.example.com/a?b=1'), '');
  eq(D.cleanLink(null), '');
  const r = D.rankSearchResults([{ id: 'q1', name: 'a', mimeType: 'text/plain', modifiedTime: '2026-12-01T00:00:00Z', parents: [UJI], webViewLink: 'https://docs.google.com/document/d/q1/edit?ouid=123' }], tree, 5);
  ok(r.results[0].web_link.indexOf('ouid') < 0, 'ouid harus dibuang');
});

t('drive_core.js aman untuk Code node (tanpa kurung kurawal ganda, tanpa require)', () => {
  const src = fs.readFileSync(path.join(__dirname, 'drive_core.js'), 'utf8');
  ok(src.indexOf('{' + '{') < 0 && src.indexOf('}' + '}') < 0, 'ada kurung kurawal ganda');
  ok(!/require\(/.test(src), 'ada require');
});

t('link share di luar Hyera (D11)', () => {
  const tree = D.buildHyeraTree(ROOT, FOLDERS);
  const ext = 'SHAREDxxxxxxxxxxxxxxxxxxxx9a';
  const u = 'https://docs.google.com/document/d/' + ext + '/edit?usp=sharing&resourcekey=0-AbC_d1';
  const r = D.resolveReadSource({ drive_url: u, user_text: 'baca ' + u });
  eq([r.ok, r.kind, r.resource_key], [true, 'drive_id', '0-AbC_d1']);
  eq(D.extractResourceKey('https://drive.google.com/file/d/' + ext + '/view'), '');
  // file orang lain, tanpa parents yang terlihat -> shared
  eq(D.classifyReadAccess({ id: ext, ownedByMe: false }, tree, 'drive_id').mode, 'shared');
  // file milik owner sendiri di luar Hyera tetap ditolak (DRV-08)
  eq(D.classifyReadAccess({ id: 'OWNxxxxxxxxxxxxxxxxxxxxxxxx9b', parents: [OUT], ownedByMe: true }, tree, 'drive_id').reason, 'own_file_outside_hyera');
  // ownedByMe tidak diketahui -> tolak
  eq(D.classifyReadAccess({ id: ext }, tree, 'drive_id').allowed, false);
  // lewat file_ref (bukan URL dari user) -> tolak walau file orang lain
  eq(D.classifyReadAccess({ id: ext, ownedByMe: false }, tree, 'file_ref').allowed, false);
  // file di Hyera tetap mode hyera
  eq(D.classifyReadAccess({ id: 'Fxxxxxxxxxxxxxxxxxxxxxxxxx9c', parents: [UJI], ownedByMe: true }, tree, 'file_ref').mode, 'hyera');
  // trashed tetap not_found
  eq(D.classifyReadAccess({ id: ext, ownedByMe: false, trashed: true }, tree, 'drive_id').status, 'not_found');
});

t('simpan link share = shortcut (D11)', () => {
  const tree = D.buildHyeraTree(ROOT, FOLDERS);
  const ext = 'SHAREDxxxxxxxxxxxxxxxxxxxx9a';
  eq(D.planSaveTarget({ id: 'Txxxxxxxxxxxxxxxxxxxxxxxxx9d', parents: [MON], name: 'a.pdf', ownedByMe: true }, tree, TG, ARS, []).mode, 'move');
  const sc = D.planSaveTarget({ id: ext, ownedByMe: false, name: 'Proposal' }, tree, TG, ARS, []);
  eq([sc.mode, sc.target_id], ['shortcut', ext]);
  // shortcut ke file yang sama sudah ada di Arsip -> dipakai ulang (dipindah), tidak dobel
  const ex = D.planSaveTarget({ id: ext, ownedByMe: false }, tree, TG, ARS, [
    { id: 'SCOUTxxxxxxxxxxxxxxxxxxxxx9e', parents: [OUT], shortcutDetails: { targetId: ext } },
    { id: 'SCxxxxxxxxxxxxxxxxxxxxxxxx9f', name: '2026-12-05_Invoice_Proposal', parents: [Y26], shortcutDetails: { targetId: ext } }]);
  eq([ex.mode, ex.id, ex.old_parent, ex.existing_shortcut], ['move', 'SCxxxxxxxxxxxxxxxxxxxxxxxx9f', Y26, true]);
  // file owner sendiri di luar Hyera -> tidak disimpan
  eq(D.planSaveTarget({ id: 'OWNxxxxxxxxxxxxxxxxxxxxxxxx9b', parents: [OUT], ownedByMe: true }, tree, TG, ARS, []).mode, 'reject');
  // file Hyera di luar telegram/Arsip (mis. _uji) -> tidak dipindah
  eq(D.planSaveTarget({ id: 'Fxxxxxxxxxxxxxxxxxxxxxxxxx9c', parents: [UJI], ownedByMe: false }, tree, TG, ARS, []).mode, 'reject');
});

t('nama simpan tidak menumpuk awalan', () => {
  const d = new Date('2026-12-05T04:00:00Z');
  eq(D.buildSaveName(d, 'Kontrak', '', '2026-12-05_Rapat_Notulen Rapat Koordinasi Uji.pdf'), '2026-12-05_Kontrak_Notulen Rapat Koordinasi Uji.pdf');
});

console.log('\n' + pass + '/' + (pass + fail) + ' PASS');
process.exit(fail ? 1 : 0);
