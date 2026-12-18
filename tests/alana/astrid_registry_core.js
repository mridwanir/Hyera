// HYERA Core v0.4.0 Astrid Fase 1 — logika keputusan "Hyera Tool - Astrid Registry".
// Fungsi murni: decide(i, ctx) -> objek hasil. Sumber yang sama disalin ke Code node "Decide".
// Aturan: tanpa kurung kurawal ganda di berkas ini (aturan-pengembangan.md 6.3).
// >>> NODE-START
const b64 = (o) => Buffer.from(JSON.stringify(o), 'utf8').toString('base64');
const asJson = (v, d) => {
  if (typeof v === 'string') { try { return JSON.parse(v); } catch (e) { return d; } }
  return v === null || v === undefined ? d : v;
};
const clean = (v) => (v === undefined || v === null ? '' : String(v).replace(/^=+/, '').trim());
const lc = (s) => clean(s).toLowerCase();
const respond = (status, pesan, extra) => Object.assign({ route: 'respond', status: status, pesan: pesan }, extra || {});
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const SLUG_RE = /^[a-z0-9][a-z0-9-]{0,39}$/;
const isDate = (s) => {
  const m = /^([0-9]{4})-([0-9]{2})-([0-9]{2})$/.exec(s);
  if (!m) return false;
  const d = new Date(Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3])));
  return d.getUTCFullYear() === Number(m[1]) && d.getUTCMonth() === Number(m[2]) - 1 && d.getUTCDate() === Number(m[3]);
};
const q = (s) => '"' + String(s) + '"';
const CLEAR = '-';

const WRITE_OPS = ['add_project', 'update_project', 'add_item', 'update_item', 'mark_done', 'archive', 'confirm'];
const READ_OPS = ['list_projects', 'list_items'];
const PSTATUS = ['active', 'blocked', 'done', 'archived'];
const ISTATUS = ['open', 'blocked', 'done', 'archived'];
const AGREE = ['ya', 'iya', 'iyaa', 'yaa', 'yes', 'y', 'ok', 'oke', 'okay', 'okey', 'setuju', 'lanjut', 'lanjutkan', 'gas', 'boleh', 'benar', 'betul', 'sip'];
const CANCEL = ['batal', 'batalkan', 'tidak', 'nggak', 'ngga', 'gak', 'ga', 'enggak', 'engga', 'jangan', 'cancel', 'no', 'stop'];

function decide(i, ctx) {
  const mode = lc(i.mode);
  const op = lc(i.op);
  if (!ctx || ctx.error || ctx.projects === undefined) {
    return respond('error', 'Data registry GAGAL dibaca. Jangan menyimpulkan registry kosong; sampaikan bahwa data proyek belum berhasil dimuat.');
  }
  const projects = asJson(ctx.projects, []);
  const items = asJson(ctx.items, []);
  const pById = {};
  projects.forEach((p) => { pById[p.project_id] = p; });
  const iById = {};
  items.forEach((t) => { iById[t.item_id] = t; });
  const ref = (t) => String(t.item_id).slice(0, 8);

  // ---- hasil turunan ----
  const blockedReason = (t) => {
    const p = pById[t.project_id];
    if (t.status === 'blocked') return 'status terblokir';
    if (p && p.status === 'blocked') return 'proyek terblokir' + (p.blocker_text ? ': ' + p.blocker_text : '');
    if (t.blocked_by && iById[t.blocked_by] && ['done', 'archived'].indexOf(iById[t.blocked_by].status) < 0) {
      return 'menunggu ' + q(iById[t.blocked_by].title);
    }
    return '';
  };
  const itemView = (t) => {
    const p = pById[t.project_id] || {};
    const why = ['open', 'blocked'].indexOf(t.status) >= 0 ? blockedReason(t) : '';
    return {
      ref: ref(t), proyek: p.slug || '?', jenis: t.kind, judul: t.title,
      tenggat: t.due_date || null, prioritas: t.priority || null, status: t.status,
      terblokir: why || null, task_ref: t.task_ref || null,
      estimasi_menit: t.est || null, estimasi: t.est ? t.est + ' mnt' : 'estimasi belum ada'
    };
  };

  // ---- resolver ----
  const findProject = (qry) => {
    const s = lc(qry);
    if (!s) return { err: 'Proyek belum disebut.' };
    const live = projects.filter((p) => p.status !== 'archived');
    let hit = live.filter((p) => p.slug === s);
    if (!hit.length) hit = live.filter((p) => lc(p.name) === s);
    if (!hit.length) hit = live.filter((p) => p.slug.indexOf(s) >= 0 || lc(p.name).indexOf(s) >= 0);
    if (hit.length === 1) return { p: hit[0] };
    if (!hit.length) return { err: 'Proyek ' + q(qry) + ' tidak ditemukan di registry.' };
    return { err: 'Proyek ' + q(qry) + ' cocok dengan lebih dari satu: ' + hit.map((p) => p.slug).join(', ') + '. Tanyakan yang mana.', ambiguous: true };
  };
  const findItem = (qry, projectId) => {
    const s = lc(qry);
    if (!s) return { err: 'Item belum disebut.' };
    const pool = items.filter((t) => t.status !== 'archived' && (!projectId || t.project_id === projectId));
    let hit = pool.filter((t) => UUID_RE.test(s) ? t.item_id === s : (/^[0-9a-f]{8}$/.test(s) && ref(t) === s));
    if (!hit.length) hit = pool.filter((t) => lc(t.title) === s);
    if (!hit.length) hit = pool.filter((t) => lc(t.title).indexOf(s) >= 0);
    if (hit.length === 1) return { t: hit[0] };
    if (!hit.length) return { err: 'Item ' + q(qry) + ' tidak ditemukan di registry.' };
    return { err: 'Item ' + q(qry) + ' cocok dengan lebih dari satu: ' + hit.slice(0, 5).map((t) => '[' + ref(t) + '] ' + t.title).join(' | ') + '. Tanyakan yang mana.', ambiguous: true };
  };
  const clarify = (r) => respond(r.ambiguous ? 'needs_clarification' : 'invalid', r.err);

  // ---- BACA (R0) ----
  if (READ_OPS.indexOf(op) >= 0) {
    if (op === 'list_projects') {
      const list = projects.filter((p) => p.status !== 'archived').map((p) => {
        const mine = items.filter((t) => t.project_id === p.project_id);
        return {
          slug: p.slug, nama: p.name, prioritas: p.priority, status: p.status, tujuan: p.goal_text || null,
          blocker: p.blocker_text || null, bukti: p.evidence_ref || null,
          item_aktif: mine.filter((t) => ['open', 'blocked'].indexOf(t.status) >= 0).length,
          item_selesai: mine.filter((t) => t.status === 'done').length
        };
      });
      return respond('ok', list.length ? list.length + ' proyek terbaca lengkap.' : 'Registry terbaca dan memang belum berisi proyek.', { jumlah: list.length, proyek: list });
    }
    let pid = '';
    if (clean(i.project)) {
      const r = findProject(i.project);
      if (r.err) return clarify(r);
      pid = r.p.project_id;
    }
    const showAll = lc(i.include_done) === 'true';
    const view = items.filter((t) => (!pid || t.project_id === pid) && (showAll ? t.status !== 'archived' : ['open', 'blocked'].indexOf(t.status) >= 0))
      .map(itemView);
    return respond('ok', view.length ? view.length + ' item terbaca lengkap.' : 'Registry terbaca dan memang tidak ada item yang cocok.', { jumlah: view.length, item: view });
  }

  // ---- TULIS: hanya mode write ----
  if (mode !== 'write') return respond('invalid', 'Operasi ' + (op || '(kosong)') + ' tidak tersedia pada alat baca.');
  if (WRITE_OPS.indexOf(op) < 0) return respond('invalid', 'Operasi registry tidak dikenal: ' + (op || '(kosong)') + '. Pilihan: ' + WRITE_OPS.join(', ') + '.');

  let sourceRef = clean(i.source_ref);
  if (!/^(tg|test|exec):[A-Za-z0-9:._-]+$/.test(sourceRef)) sourceRef = 'exec:' + (i.execution_id || 'x');
  const mChat = sourceRef.match(/^tg:(-?[0-9]+):/);
  const chatId = mChat ? mChat[1] : '-1';
  const userText = clean(i.user_text).slice(0, 4000);

  // ---- KONFIRMASI (id berasal dari ikatan sistem, bukan dari model) ----
  if (op === 'confirm') {
    const p = asJson(ctx.bound_pending, null);
    if (!p || !p.confirmation_id) return respond('invalid', 'Tidak ada konfirmasi registry yang terikat ke pesan ini. Tidak ada yang dijalankan.', { balasan: 'Tidak ada perubahan registry yang sedang menunggu konfirmasi.' });
    const LBL = { executed: 'sudah dijalankan sebelumnya', cancelled: 'sudah dibatalkan sebelumnya', expired: 'sudah kedaluwarsa', failed: 'gagal sebelumnya' };
    if (p.status !== 'awaiting') return respond('already_' + p.status, 'Konfirmasi ini ' + (LBL[p.status] || p.status) + '; tidak ada yang dijalankan ulang.', { balasan: 'Konfirmasi ini ' + (LBL[p.status] || p.status) + '; tidak ada yang dijalankan ulang.' });
    if (String(p.chat_id) !== String(chatId) && chatId !== '-1') return respond('invalid', 'Konfirmasi ini bukan milik percakapan ini.', { balasan: 'Konfirmasi ini bukan milik percakapan ini; tidak ada yang dijalankan.' });
    const tokens = lc(userText).normalize('NFKD').replace(/[^a-z0-9 ]/g, ' ').replace(/ +/g, ' ').trim().split(' ').filter(Boolean);
    const short = tokens.length > 0 && tokens.length <= 4;
    const isCancel = short && tokens.some((t) => CANCEL.indexOf(t) >= 0);
    const isAgree = short && !isCancel && tokens.every((t) => AGREE.indexOf(t) >= 0);
    const expired = p.expired === true || p.expired === 't' || p.expired === 'true';
    if (expired) {
      return { route: 'confirm_close', status: 'expired', confirmation_id: p.confirmation_id, close_encoded: b64({ confirmation_id: p.confirmation_id, source_ref: sourceRef, status: 'expired' }), balasan: 'Konfirmasi sudah kedaluwarsa; registry tidak diubah.' };
    }
    if (isCancel) {
      return { route: 'confirm_close', status: 'cancelled', confirmation_id: p.confirmation_id, close_encoded: b64({ confirmation_id: p.confirmation_id, source_ref: sourceRef, status: 'cancelled' }), balasan: 'Dibatalkan; registry tidak diubah.' };
    }
    if (!isAgree) {
      return respond('needs_clarification', 'Belum jelas apakah user menyetujui atau membatalkan. Minta user menjawab singkat "ya" atau "batal".', { confirmation_id: p.confirmation_id, balasan: 'Belum jelas, balas "ya" untuk menjalankan atau "batal" untuk membatalkan.' });
    }
    if (!p.telegram_message_id) return respond('invalid', 'Pratinjau konfirmasi belum terkirim ke user; tidak dijalankan.', { balasan: 'Pratinjau belum terkirim, jadi belum ada yang dijalankan.' });
    if (p.payload_hash !== p.items_hash) return respond('invalid', 'Payload konfirmasi berubah setelah pratinjau; tidak dijalankan.', { balasan: 'Isi konfirmasi berubah setelah pratinjau, jadi tidak dijalankan.' });
    const pl = asJson(p.payload, {});
    const first = (Array.isArray(pl.items) ? pl.items[0] : null) || {};
    if (!first.change || !first.change.op) return respond('invalid', 'Payload konfirmasi kosong.', { balasan: 'Isi konfirmasi kosong, tidak dijalankan.' });
    return {
      route: 'confirm_claim', confirmation_id: p.confirmation_id, label: first.label || 'perubahan registry',
      apply_encoded: b64({ change: first.change, confirmation_id: p.confirmation_id, source_ref: sourceRef })
    };
  }

  // ---- usulan perubahan (menahan konfirmasi) ----
  const ex = asJson(ctx.existing_pending, null);
  if (ex && ex.confirmation_id) {
    return respond('blocked_existing_pending', 'Satu rencana konfirmasi sudah tertahan untuk pesan ini (' + ex.action_type + '). Selesaikan atau batalkan dulu.');
  }

  const set = {};
  const parts = [];
  const err = (m) => respond('invalid', m);
  const prio = (v) => { const n = Number(clean(v)); return Number.isInteger(n) && n >= 1 && n <= 3 ? n : null; };
  let change = null;
  let label = '';

  const bad = [];
  const readCommon = (kind) => {
    // kind: 'project' atau 'item'. Mengisi set dari kolom input; isi '-' berarti hapus nilai.
    if (clean(i.name) && kind === 'project') {
      if (clean(i.name).length > 120) bad.push('nama maks 120 karakter');
      else set.name = clean(i.name);
    }
    if (clean(i.goal_text) && kind === 'project') {
      if (clean(i.goal_text).length > 500) bad.push('tujuan maks 500 karakter');
      else set.goal_text = clean(i.goal_text) === CLEAR ? null : clean(i.goal_text);
    }
    if (clean(i.blocker_text) && kind === 'project') {
      if (clean(i.blocker_text).length > 300) bad.push('blocker maks 300 karakter');
      else set.blocker_text = clean(i.blocker_text) === CLEAR ? null : clean(i.blocker_text);
    }
    if (clean(i.evidence_ref) && kind === 'project') set.evidence_ref = clean(i.evidence_ref) === CLEAR ? null : clean(i.evidence_ref).slice(0, 200);
    if (clean(i.priority)) {
      const n = prio(i.priority);
      if (n === null) bad.push('prioritas harus 1, 2, atau 3'); else set.priority = n;
    }
    if (clean(i.status)) {
      const s = lc(i.status);
      if ((kind === 'project' ? PSTATUS : ISTATUS).indexOf(s) < 0) bad.push('status tidak valid (' + (kind === 'project' ? PSTATUS : ISTATUS).join('/') + ')'); else set.status = s;
    }
    if (kind === 'item') {
      if (clean(i.title)) {
        if (clean(i.title).length > 160) bad.push('judul maks 160 karakter'); else set.title = clean(i.title);
      }
      if (clean(i.due_date)) {
        if (clean(i.due_date) === CLEAR) set.due_date = null;
        else if (!isDate(clean(i.due_date))) bad.push('tenggat harus YYYY-MM-DD yang valid'); else set.due_date = clean(i.due_date);
      }
      if (clean(i.estimated_minutes)) {
        if (clean(i.estimated_minutes) === CLEAR) set.estimated_minutes = null;
        else {
          const n = Number(clean(i.estimated_minutes));
          if (!Number.isInteger(n) || n < 1 || n > 480) bad.push('estimasi 1 sampai 480 menit'); else set.estimated_minutes = n;
        }
      }
      if (clean(i.task_ref)) {
        if (clean(i.task_ref) === CLEAR) set.task_ref = null;
        else if (clean(i.task_ref).length > 200) bad.push('task_ref terlalu panjang');
        else {
          const dup = items.find((t) => t.task_ref === clean(i.task_ref) && t.status !== 'archived');
          set.task_ref = clean(i.task_ref);
          set.__dup_task = dup ? dup.item_id : '';
        }
      }
    }
  };

  const slugify = (s) => lc(s).normalize('NFKD').replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 40);

  if (op === 'add_project') {
    if (!clean(i.name)) return err('Nama proyek wajib diisi.');
    readCommon('project');
    const slug = lc(i.slug) || slugify(i.name);
    if (!SLUG_RE.test(slug)) bad.push('slug harus huruf kecil/angka/strip, maks 40 karakter');
    if (projects.some((p) => p.slug === slug)) bad.push('slug ' + q(slug) + ' sudah dipakai');
    if (bad.length) return err('Tidak bisa menambah proyek: ' + bad.join('; ') + '.');
    change = { op: 'add_project', slug: slug, name: set.name, goal_text: set.goal_text || '', priority: set.priority || 2 };
    label = 'Tambah proyek ' + q(set.name) + ' (prioritas ' + (set.priority || 2) + ')' + (set.goal_text ? ' · tujuan: ' + set.goal_text : '');
  } else if (op === 'update_project' || ((op === 'mark_done' || op === 'archive') && !clean(i.item))) {
    const r = findProject(i.project);
    if (r.err) return clarify(r);
    const p = r.p;
    if (op === 'mark_done') set.status = 'done';
    else if (op === 'archive') set.status = 'archived';
    else readCommon('project');
    if (bad.length) return err('Tidak bisa mengubah proyek: ' + bad.join('; ') + '.');
    delete set.__dup_task;
    const diffs = [];
    const lbl = { name: 'nama', goal_text: 'tujuan', blocker_text: 'blocker', evidence_ref: 'bukti', priority: 'prioritas', status: 'status' };
    Object.keys(set).forEach((k) => {
      const before = p[k] === null || p[k] === undefined || p[k] === '' ? '(kosong)' : String(p[k]);
      const after = set[k] === null ? '(kosong)' : String(set[k]);
      if (before !== after) diffs.push(lbl[k] + ' ' + before + ' → ' + after);
      else delete set[k];
    });
    if (!Object.keys(set).length) return respond('already_updated', 'Tidak ada perubahan: nilainya sudah sama.');
    change = { op: 'update_project', project_id: p.project_id, set: set };
    label = (op === 'mark_done' ? 'Tandai proyek selesai: ' : (op === 'archive' ? 'Arsipkan proyek: ' : 'Ubah proyek ')) + q(p.name) + (op === 'update_project' ? ' · ' + diffs.join(' · ') : ' · Tidak mengubah task Google');
  } else if (op === 'add_item') {
    const r = findProject(i.project);
    if (r.err) return clarify(r);
    const p = r.p;
    if (p.status === 'archived') return err('Proyek sudah diarsipkan.');
    const kind = lc(i.kind) || 'next_action';
    if (['milestone', 'next_action'].indexOf(kind) < 0) bad.push('jenis harus milestone atau next_action');
    if (!clean(i.title)) bad.push('judul wajib');
    readCommon('item');
    if (set.status && ['open', 'blocked'].indexOf(set.status) < 0) bad.push('item baru hanya boleh open atau blocked');
    if (set.__dup_task) bad.push('task_ref itu sudah tertaut ke item lain');
    let blockerItem = null;
    if (clean(i.blocked_by) && clean(i.blocked_by) !== CLEAR) {
      const b = findItem(i.blocked_by, p.project_id);
      if (b.err) return clarify(b);
      blockerItem = b.t;
    }
    const dupTitle = items.find((t) => t.project_id === p.project_id && t.status !== 'archived' && lc(t.title) === lc(set.title || ''));
    if (dupTitle) bad.push('sudah ada item berjudul sama di proyek ini [' + ref(dupTitle) + ']');
    if (bad.length) return err('Tidak bisa menambah item: ' + bad.join('; ') + '.');
    change = {
      op: 'add_item', project_id: p.project_id, kind: kind, title: set.title, due_date: set.due_date || '',
      priority: set.priority || '', status: set.status || 'open', blocked_by: blockerItem ? blockerItem.item_id : '',
      task_ref: set.task_ref || '', estimated_minutes: set.estimated_minutes || ''
    };
    label = 'Tambah ' + (kind === 'milestone' ? 'milestone' : 'next action') + ' ' + q(set.title) + ' di proyek ' + q(p.name)
      + (set.due_date ? ' · tenggat ' + set.due_date : '') + (set.estimated_minutes ? ' · estimasi ' + set.estimated_minutes + ' mnt' : '')
      + (blockerItem ? ' · menunggu ' + q(blockerItem.title) : '') + (set.status === 'blocked' ? ' · terblokir' : '')
      + (set.task_ref ? ' · tertaut ke task Google' : '');
  } else {
    // update_item, atau mark_done / archive dengan item
    const pr = clean(i.project) ? findProject(i.project) : { p: null };
    if (pr.err) return clarify(pr);
    const r = findItem(i.item, pr.p ? pr.p.project_id : '');
    if (r.err) return clarify(r);
    const t = r.t;
    const p = pById[t.project_id] || {};
    if (op === 'mark_done') set.status = 'done';
    else if (op === 'archive') set.status = 'archived';
    else readCommon('item');
    if (op === 'update_item') delete set.title;
    if (op === 'update_item' && clean(i.new_title)) {
      if (clean(i.new_title).length > 160) bad.push('judul maks 160 karakter'); else set.title = clean(i.new_title);
    }
    if (op === 'update_item' && clean(i.blocked_by)) {
      if (clean(i.blocked_by) === CLEAR) set.blocked_by_item_id = null;
      else {
        const b = findItem(i.blocked_by, t.project_id);
        if (b.err) return clarify(b);
        let cur = b.t;
        let guard = 0;
        while (cur && guard < 20) {
          if (cur.item_id === t.item_id) { bad.push('rantai blocker melingkar'); break; }
          cur = cur.blocked_by ? iById[cur.blocked_by] : null;
          guard += 1;
        }
        if (!bad.length) set.blocked_by_item_id = b.t.item_id;
      }
    }
    if (set.__dup_task && set.__dup_task !== t.item_id) bad.push('task_ref itu sudah tertaut ke item lain');
    delete set.__dup_task;
    if (bad.length) return err('Tidak bisa mengubah item: ' + bad.join('; ') + '.');
    if (op === 'mark_done' && t.status === 'done') return respond('already_done', 'Item itu sudah selesai; tidak ada yang diubah.');
    const diffs = [];
    const lbl = { title: 'judul', due_date: 'tenggat', priority: 'prioritas', status: 'status', task_ref: 'tautan task', estimated_minutes: 'estimasi', blocked_by_item_id: 'menunggu' };
    const cur = { title: t.title, due_date: t.due_date, priority: t.priority, status: t.status, task_ref: t.task_ref ? 'task Google' : null, estimated_minutes: t.est, blocked_by_item_id: t.blocked_by ? (iById[t.blocked_by] ? iById[t.blocked_by].title : '?') : null };
    Object.keys(set).forEach((k) => {
      const beforeRaw = cur[k];
      const before = beforeRaw === null || beforeRaw === undefined || beforeRaw === '' ? '(kosong)' : String(beforeRaw);
      let after = set[k] === null ? '(kosong)' : String(set[k]);
      if (k === 'task_ref' && set[k] !== null) after = 'task Google';
      if (k === 'blocked_by_item_id' && set[k] !== null) after = iById[set[k]] ? iById[set[k]].title : '?';
      if (k === 'task_ref' && set[k] !== null && t.task_ref === set[k]) { delete set[k]; return; }
      if (before !== after || k === 'blocked_by_item_id') diffs.push(lbl[k] + ' ' + before + ' → ' + after);
      if (before === after && k !== 'blocked_by_item_id') delete set[k];
    });
    if (!Object.keys(set).length) return respond('already_updated', 'Tidak ada perubahan: nilainya sudah sama.');
    change = { op: 'update_item', item_id: t.item_id, set: set };
    label = (op === 'mark_done' ? 'Tandai selesai: ' : (op === 'archive' ? 'Arsipkan: ' : 'Ubah ')) + q(t.title) + ' (proyek ' + (p.name || '?') + ')'
      + (op === 'update_item' ? ' · ' + diffs.join(' · ') : (op === 'mark_done' ? ' · Tidak menutup proyek dan tidak mengubah task Google' : ''));
  }

  const item = { label: label, change: change };
  return {
    route: 'hold', source_ref: sourceRef, label: label,
    hold_encoded: b64({ source_ref: sourceRef, chat_id: chatId, item: item })
  };
}
// <<< NODE-END
module.exports = { decide: decide };
