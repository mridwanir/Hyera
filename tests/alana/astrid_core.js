// HYERA Core v0.4.0 Astrid Fase 2 — mesin rencana harian (Bagian B). Fungsi murni: buildPlan(i).
// Dipakai satu kali oleh dua pemanggil: "Hyera Tool - Astrid Plan" (tool daily_plan) dan Morning Briefing.
// Sumber yang sama disalin ke Code node. Tanpa Luxon, tanpa jam sistem: waktu datang dari i.now (ISO).
// Aturan: tanpa kurung kurawal ganda di berkas ini (aturan-pengembangan.md 6.3), tanpa backslash di regex.
// >>> NODE-START
const DAY_ID = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
const MON_ID = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const WIB_MS = 7 * 3600000;
const DAY_MS = 86400000;
const NL = String.fromCharCode(10);
const DASH = String.fromCharCode(0x2014);
// Tahap E (18 Des 2026): jam kantor 08.00-16.00, jeda 10 menit, blok bawaan 60 menit, estimasi > split_over_min dipecah jadi sesi <= block_max, 240 menit terjadwal = peringatan padat (bukan larangan).
const DEFAULT_CAP = { work_start: '08:00', work_end: '16:00', work_days: [1, 2, 3, 4, 5], max_focus_min: 240, break_start: '12:00', break_end: '13:00', block_min: 60, block_max: 90, split_over_min: 120, transition_min: 10, evening_start: '19:00', evening_end: '21:00', evening_max_min: 120, lookahead_days: 7 };
const MAX_PRIORITIES = 3;
const MAX_BLOCKED_SHOWN = 5;
const MILESTONE_DAYS = 7;
const TASK_CAP = 1000;

const COPY = {
  kosong: 'Belum ada komitmen tercatat hari ini. Mau kita susun fokus?',
  tasks: 'Data tugas belum berhasil dimuat. Agenda yang tersedia tetap bisa dilihat, tetapi prioritas tugas belum dapat dipastikan.',
  kalender: 'Data kalender belum berhasil dimuat. Berikut prioritas dari data tugas yang tersedia; saran blok waktu belum bisa dibuat.',
  registry: 'Data proyek belum berhasil dimuat. Prioritas berikut hanya berdasarkan data tugas yang tersedia.',
  semua: 'Data hari ini belum berhasil dimuat. Saya belum bisa menyusun rekomendasi yang andal.',
  durasi: 'Durasi tugas ini belum diketahui. Total waktu fokus belum mencakup tugas tersebut.',
  sebagian: 'Daftar tugas sangat panjang, hanya sebagian yang terbaca. Prioritas mungkin tidak lengkap.',
  hari_libur: 'Hari ini bukan hari kerja, jadi saya tidak menyarankan blok waktu.',
  tanpa_celah: 'Tidak ada celah kosong yang cukup untuk blok fokus hari ini (jadwal penuh atau jam kerja sudah lewat).',
  tanpa_tugas: 'Tidak ada tugas siap untuk dijadwalkan sebagai blok waktu.'
};

// F-ALANA-83: libur nasional dan cuti bersama (SKB 3 Menteri). 2026: SKB 1497/2/5 Tahun 2025 (ditetapkan 19 Sep 2025).
// 2027: SKB Menag 1205, Menaker 3, MenPANRB 2 Tahun 2026 (ditandatangani 15 Sep 2026). Sumber: setneg.go.id dan kemenkopmk.go.id.
// Diperbarui manual setiap tahun (pengingat di Weekly Review Desember). Pengaturan Astrid boleh menambah/mengganti lewat settings.holidays.
const HOLIDAY_COVER_END = '2027-12-31';
const HOLIDAYS = {
  '2026-01-01': 'Tahun Baru 2026 Masehi', '2026-01-16': 'Isra Mikraj', '2026-02-16': 'Cuti bersama Imlek', '2026-02-17': 'Tahun Baru Imlek',
  '2026-03-18': 'Cuti bersama Nyepi', '2026-03-19': 'Hari Suci Nyepi', '2026-03-20': 'Cuti bersama Idulfitri', '2026-03-21': 'Idulfitri', '2026-03-22': 'Idulfitri',
  '2026-03-23': 'Cuti bersama Idulfitri', '2026-03-24': 'Cuti bersama Idulfitri', '2026-04-03': 'Wafat Yesus Kristus', '2026-04-05': 'Paskah',
  '2026-05-01': 'Hari Buruh', '2026-05-14': 'Kenaikan Yesus Kristus', '2026-05-15': 'Cuti bersama Kenaikan Yesus Kristus', '2026-05-27': 'Iduladha',
  '2026-05-28': 'Cuti bersama Iduladha', '2026-05-31': 'Waisak', '2026-06-01': 'Hari Lahir Pancasila', '2026-06-16': 'Tahun Baru Islam',
  '2026-08-17': 'Hari Kemerdekaan', '2026-08-25': 'Maulid Nabi', '2026-12-24': 'Cuti bersama Natal', '2026-12-25': 'Natal',
  '2027-01-01': 'Tahun Baru 2027 Masehi', '2027-01-05': 'Isra Mikraj', '2027-02-05': 'Cuti bersama Imlek', '2027-02-06': 'Tahun Baru Imlek',
  '2027-03-08': 'Hari Suci Nyepi', '2027-03-09': 'Cuti bersama Idulfitri', '2027-03-10': 'Idulfitri', '2027-03-11': 'Idulfitri', '2027-03-12': 'Cuti bersama Idulfitri',
  '2027-03-15': 'Cuti bersama Idulfitri', '2027-03-25': 'Cuti bersama Wafat Yesus Kristus', '2027-03-26': 'Wafat Yesus Kristus', '2027-03-28': 'Paskah',
  '2027-05-01': 'Hari Buruh', '2027-05-06': 'Kenaikan Yesus Kristus', '2027-05-17': 'Iduladha', '2027-05-18': 'Cuti bersama Iduladha',
  '2027-05-19': 'Cuti bersama Waisak', '2027-05-20': 'Waisak', '2027-06-01': 'Hari Lahir Pancasila', '2027-06-06': 'Tahun Baru Islam',
  '2027-08-15': 'Maulid Nabi', '2027-08-17': 'Hari Kemerdekaan', '2027-12-24': 'Cuti bersama Natal', '2027-12-25': 'Natal', '2027-12-26': 'Isra Mikraj'
};
const MAX_RANGE_DAYS = 14;
const MAX_AHEAD_DAYS = 366;

const asJson = (v, d) => {
  if (typeof v === 'string') { try { return JSON.parse(v); } catch (e) { return d; } }
  return v === null || v === undefined ? d : v;
};
const str = (v) => (v === undefined || v === null ? '' : String(v));
const pad2 = (n) => (n < 10 ? '0' : '') + n;
const dateOnly = (v) => str(v).slice(0, 10);
const isIsoDate = (s) => /^[0-9]{4}-[0-9]{2}-[0-9]{2}$/.test(s) && !isNaN(Date.parse(s));
const daysBetween = (a, b) => Math.round((Date.parse(a) - Date.parse(b)) / DAY_MS);
const tgl = (d) => {
  const s = dateOnly(d);
  if (!isIsoDate(s)) return str(d);
  return Number(s.slice(8, 10)) + ' ' + MON_ID[Number(s.slice(5, 7)) - 1];
};
const wib = (ms) => {
  const d = new Date(ms + WIB_MS);
  return { date: d.toISOString().slice(0, 10), dow: d.getUTCDay(), min: d.getUTCHours() * 60 + d.getUTCMinutes(), day0: Math.floor((ms + WIB_MS) / DAY_MS) * DAY_MS - WIB_MS };
};
const hm = (s, d) => {
  const m = /^([0-9]{1,2}):([0-9]{2})$/.exec(str(s));
  return m ? Number(m[1]) * 60 + Number(m[2]) : d;
};
const dur = (min) => {
  const m = Math.max(0, Math.round(min));
  const h = Math.floor(m / 60);
  const r = m % 60;
  if (h && r) return h + ' j ' + r + ' mnt';
  if (h) return h + ' j';
  return r + ' mnt';
};
const liveStatus = (s) => s === 'open' || s === 'blocked';
const srcStatus = (s) => (s && (s.status === 'ok' || s.status === 'partial') ? s.status : 'error');

// F-ALANA-83: nama libur pada tanggal ISO ('' bila hari biasa). workDates = tanggal yang owner nyatakan tetap kerja.
function holidayName(cfg, date, workDates) {
  if (workDates && workDates.indexOf(date) >= 0) return '';
  const extra = cfg && cfg.holidays && typeof cfg.holidays === 'object' && !Array.isArray(cfg.holidays) ? cfg.holidays : {};
  return extra[date] || HOLIDAYS[date] || '';
}
const evStart = (e) => (e && e.start && e.start.dateTime ? Date.parse(e.start.dateTime) : NaN);
const evEnd = (e) => (e && e.end && e.end.dateTime ? Date.parse(e.end.dateTime) : NaN);
const isoWib = (ms) => new Date(ms + WIB_MS).toISOString().slice(0, 19) + '+07:00';
const clockOf = (ms) => { const p = wib(ms); return pad2(Math.floor(p.min / 60)) + ':' + pad2(p.min % 60); };
// F-ALANA-82: blok tugas buatan HYERA dikenali dari penanda (extendedProperties atau awal deskripsi).
function isHyeraBlock(e) {
  const ep = e && e.extendedProperties && e.extendedProperties.private ? e.extendedProperties.private : null;
  if (ep && String(ep.hyera_block) === '1') return true;
  return str(e && e.description).indexOf('[HYERA-BLOK]') === 0;
}
// Event milik owner saja: ada peserta lain atau penyelenggara bukan owner = tidak boleh diubah/dihapus oleh HYERA.
function isSharedEvent(e) {
  const att = e && Array.isArray(e.attendees) ? e.attendees : [];
  if (att.some((a) => a && !a.self && !a.resource)) return true;
  return !!(e && e.organizer && e.organizer.self === false);
}
const listOf = (v) => (Array.isArray(v) ? v : str(v).split(',')).map((x) => str(x).trim()).filter((x) => x);
// F-ALANA-81 + 82: penyesuaian agenda sementara (tidak menulis kalender) dan event yang boleh ditata ulang.
// ov = { ref, mulai, selesai, batal, date }; ignore = daftar id atau judul persis yang dianggap bukan agenda sibuk.
// ctx (opsional, F-ALANA-85): { refs: id event dari log aksi, done: kunci judul task selesai, open: kunci judul task terbuka }.
function adjustEvents(rawList, ov, ignore, today, ctx) {
  const info = { status: '', applied: [], matches: [], note: '' };
  const ig = (ignore || []).map((x) => x.toLowerCase());
  const cx = ctx || {};
  const refs = cx.refs || [];
  const doneK = cx.done || {};
  const openK = cx.open || {};
  const list = rawList.filter((e) => e && e.summary && e.status !== 'cancelled').map((e) => {
    const c = Object.assign({}, e);
    const marked = isHyeraBlock(e) || (refs.length > 0 && !isSharedEvent(e) && refHit(refs, e.id));
    const cand = !marked && !isSharedEvent(e) && !!(e.start && e.start.dateTime) && !!cx.titles && !!cx.titles[exactKey(e.summary)];
    c.__hyera = marked || cand;
    c.__cand = cand;
    c.__stale = c.__hyera && !!doneK[blockKey(e.summary)] && !openK[blockKey(e.summary)];
    c.__ignored = ig.length > 0 && (ig.indexOf(str(e.id).toLowerCase()) >= 0 || ig.indexOf(str(e.summary).trim().toLowerCase()) >= 0);
    c.__shared = isSharedEvent(e);
    return c;
  });
  if (!ov || !str(ov.ref).trim()) return { list: list, info: info };
  const ref = str(ov.ref).trim().toLowerCase();
  const date = isIsoDate(str(ov.date)) ? str(ov.date) : today;
  const d0 = Date.parse(date + 'T00:00:00+07:00');
  const hit = list.filter((e) => {
    const s = evStart(e);
    const en = evEnd(e);
    if (isNaN(s) || isNaN(en) || en <= d0 || s >= d0 + DAY_MS) return false;
    return str(e.id).toLowerCase() === ref || str(e.summary).toLowerCase().indexOf(ref) >= 0;
  });
  info.matches = hit.map((e) => str(e.summary));
  const mm = (v) => { const m = /^([0-9]{1,2}):([0-9]{2})$/.exec(str(v).trim()); return m && Number(m[1]) < 24 && Number(m[2]) < 60 ? Number(m[1]) * 60 + Number(m[2]) : -1; };
  const batal = str(ov.batal) === 'true';
  const mulai = str(ov.mulai).trim() ? mm(ov.mulai) : null;
  const selesai = str(ov.selesai).trim() ? mm(ov.selesai) : null;
  if (!hit.length) { info.status = 'not_found'; return { list: list, info: info }; }
  const exact = hit.filter((e) => str(e.id).toLowerCase() === ref);
  if (hit.length > 1 && exact.length !== 1) { info.status = 'ambiguous'; return { list: list, info: info }; }
  const target = exact.length === 1 ? exact[0] : hit[0];
  if (!batal && mulai === null && selesai === null) { info.status = 'no_change'; return { list: list, info: info }; }
  if (mulai === -1 || selesai === -1) { info.status = 'invalid_time'; return { list: list, info: info }; }
  const s0 = evStart(target);
  const e0 = evEnd(target);
  const from = clockOf(s0) + '-' + clockOf(e0);
  if (batal) {
    target.status = 'cancelled';
    info.status = 'applied';
    info.kind = 'batal';
    info.target = { id: str(target.id), summary: str(target.summary), shared: isSharedEvent(target), date: date, old_s: Math.round((s0 - d0) / 60000), old_e: Math.round((e0 - d0) / 60000) };
    info.applied.push({ summary: str(target.summary), from: from, to: 'batal' });
  } else {
    const ns = mulai !== null ? d0 + mulai * 60000 : s0;
    const ne = selesai !== null ? d0 + selesai * 60000 : (mulai !== null ? ns + (e0 - s0) : e0);
    if (ne <= ns) { info.status = 'invalid_time'; return { list: list, info: info }; }
    target.start = { dateTime: isoWib(ns) };
    target.end = { dateTime: isoWib(ne) };
    info.status = 'applied';
    info.kind = 'move';
    info.target = { id: str(target.id), summary: str(target.summary), shared: isSharedEvent(target), date: date, old_s: Math.round((s0 - d0) / 60000), old_e: Math.round((e0 - d0) / 60000), new_s: Math.round((ns - d0) / 60000), new_e: Math.round((ne - d0) / 60000) };
    info.applied.push({ summary: str(target.summary), from: from, to: clockOf(ns) + '-' + clockOf(ne) });
  }
  return { list: list.filter((e) => e.status !== 'cancelled'), info: info };
}
function overrideText(info, ov) {
  if (!info || !info.status) return '';
  if (info.status === 'applied') {
    const a = info.applied[0];
    return 'Rencana ini memakai perubahan agenda dari owner (kalender belum diubah): ' + a.summary + ' ' + (a.to === 'batal' ? 'dianggap batal (semula ' + a.from + ')' : 'jadi ' + a.to + ' (semula ' + a.from + ')') + '.';
  }
  if (info.status === 'not_found') return 'Event "' + str(ov.ref) + '" tidak ditemukan pada tanggal itu, jadi perubahan agenda TIDAK dipakai; rencana memakai kalender apa adanya.';
  if (info.status === 'ambiguous') return 'Ada beberapa event yang cocok dengan "' + str(ov.ref) + '" (' + info.matches.join('; ') + '), jadi perubahan agenda TIDAK dipakai. Tanyakan event yang dimaksud.';
  if (info.status === 'invalid_time') return 'Jam perubahan agenda tidak valid (format HH:MM, selesai harus setelah mulai), jadi perubahan TIDAK dipakai.';
  return 'Perubahan agenda tidak lengkap (sebutkan jam mulai/selesai baru atau batal), jadi tidak dipakai.';
}
// F-ALANA-83: tanggal yang diminta. Maks 14 hari, tidak boleh lampau.
function parseRange(i, today) {
  const one = str(i.tanggal).trim();
  const from = one || str(i.dari).trim();
  const to = one || str(i.sampai).trim() || from;
  if (!from) return null;
  if (!isIsoDate(from) || !isIsoDate(to)) return { status: 'invalid', message: 'Format tanggal harus YYYY-MM-DD.' };
  if (to < from) return { status: 'invalid', message: 'Tanggal akhir lebih awal dari tanggal awal.' };
  if (from < today) return { status: 'invalid', message: 'Tanggal yang diminta sudah lewat; kapasitas hanya dihitung untuk hari ini dan seterusnya.' };
  const n = daysBetween(to, from) + 1;
  if (n > MAX_RANGE_DAYS) return { status: 'invalid', message: 'Rentang maksimal ' + MAX_RANGE_DAYS + ' hari; kamu meminta ' + n + ' hari.' };
  if (daysBetween(to, today) > MAX_AHEAD_DAYS) return { status: 'invalid', message: 'Tanggal terlalu jauh ke depan.' };
  const dates = [];
  for (let k = 0; k < n; k += 1) dates.push(new Date(Date.parse(from) + k * DAY_MS).toISOString().slice(0, 10));
  return { status: 'ok', dates: dates };
}
// ===== Tahap E: linimasa tunggal (astrid.md 12). Satu fungsi hitung untuk hari ini, rentang, hari berikutnya, Sabtu. =====
const EN_DASH = String.fromCharCode(0x2013);
const MIN_FREE = 15;
const MIN_PLACE = 15;
const MAX_OFFERS = 5;
const ceil5 = (m) => Math.ceil(m / 5) * 5;
const ceil15 = (m) => Math.ceil(m / 15) * 15;
const clock = (m) => pad2(Math.floor(m / 60)) + ':' + pad2(m % 60);
const isoAt = (date, m) => date + 'T' + clock(m) + ':00+07:00';
const tm = (m) => pad2(Math.floor(m / 60)) + '.' + pad2(m % 60);
const span = (a, b) => tm(a) + EN_DASH + tm(b);

function mergeIntervals(list) {
  const sorted = list.filter((x) => x[1] > x[0]).sort((a, b) => a[0] - b[0]);
  const out = [];
  sorted.forEach((x) => {
    const last = out[out.length - 1];
    if (last && x[0] <= last[1]) last[1] = Math.max(last[1], x[1]);
    else out.push([x[0], x[1]]);
  });
  return out;
}
function gapsOf(from, to, busy) {
  const gaps = [];
  let cur = from;
  busy.forEach((b) => {
    if (b[0] > cur) gaps.push([cur, Math.min(b[0], to)]);
    cur = Math.max(cur, b[1]);
  });
  if (cur < to) gaps.push([cur, to]);
  return gaps.filter((g) => g[1] > g[0]);
}

// Kunci judul untuk mencocokkan blok HYERA dengan task (awalan "Blok:" dan akhiran "(bagian k/n)" dibuang).
function blockKey(t) {
  let s = str(t).toLowerCase().trim();
  ['[hyera-blok]', 'blok tugas:', 'blok:'].forEach((p) => { if (s.indexOf(p) === 0) s = s.slice(p.length).trim(); });
  const m = / [(]bagian [0-9]+[/][0-9]+[)]$/.exec(s);
  if (m) s = s.slice(0, m.index);
  return s.split(' ').filter((x) => x).join(' ');
}
// F-ALANA-85: id event hasil create_calendar_event di log aksi (referensi bisa memuat id).
function exactKey(t) {
  let s = str(t).toLowerCase().trim();
  const m = / [(]bagian [0-9]+[/][0-9]+[)]$/.exec(s);
  if (m) s = s.slice(0, m.index);
  return s.split(' ').filter((x) => x).join(' ');
}
function refHit(refs, id) {
  const x = str(id);
  if (!x || x.length < 8) return false;
  return refs.some((r) => r === x || r.indexOf(x) >= 0);
}

// Event satu tanggal -> menit sejak 00.00 WIB. Event seharian ikut sebagai item tanpa jam.
function dayEvents(list, date) {
  const d0 = Date.parse(date + 'T00:00:00+07:00');
  const out = [];
  list.forEach((e) => {
    const st = e.start || {};
    const en = e.end || {};
    const base = { id: str(e.id), summary: str(e.summary), location: e.location ? str(e.location) : '', hyera: !!e.__hyera, cand: !!e.__cand, stale: !!e.__stale, ignored: !!e.__ignored, shared: !!e.__shared, transparent: e.transparency === 'transparent' };
    if (st.dateTime) {
      const s = Date.parse(st.dateTime);
      const eMs = en.dateTime ? Date.parse(en.dateTime) : s;
      if (isNaN(s) || isNaN(eMs) || eMs <= s || eMs <= d0 || s >= d0 + DAY_MS) return;
      out.push(Object.assign({}, base, { allday: false, s: Math.round((Math.max(s, d0) - d0) / 60000), e: Math.round((Math.min(eMs, d0 + DAY_MS) - d0) / 60000) }));
    } else if (st.date) {
      const sd = dateOnly(st.date);
      const ed = en.date ? dateOnly(en.date) : '';
      if (sd <= date && (ed ? ed > date : sd === date)) out.push(Object.assign({}, base, { allday: true, s: -1, e: -1 }));
    }
  });
  return out.sort((a, b) => a.s - b.s);
}

// Satu task = satu blok. Durasi = estimasi, atau block_min bila belum ada; estimasi > split_over_min dipecah jadi sesi <= block_max.
function buildQueue(ready, cfg, today) {
  const bmin = Number(cfg.block_min) || 60;
  const bmax = Math.max(bmin, Number(cfg.block_max) || 90);
  const split = Number(cfg.split_over_min) || 120;
  return ready.map((r) => {
    const est = r.est ? Number(r.est) : 0;
    const known = est > 0;
    let parts = [];
    if (!known) parts = [bmin];
    else if (est > split) {
      const n = Math.ceil(est / bmax);
      const part = Math.round(est / n);
      for (let k = 1; k <= n; k += 1) parts.push(k < n ? part : est - part * (n - 1));
    } else parts = [Math.max(est, MIN_PLACE)];
    return { title: r.title, task_id: r.task_id, item_id: r.item_id, due: r.due, urgent: !!r.due && r.due <= today, est: known ? est : 0, known: known, sessions: parts.map((m, k) => ({ m: m, k: k + 1 })), n: parts.length };
  });
}

// Menaruh antrean ke celah. slots = [{a, b}] (menit), diubah di tempat. Mengembalikan penempatan dan sisa.
function placeQueue(queue, slots, trans) {
  const placed = [];
  const left = [];
  queue.forEach((q) => {
    const rest = [];
    q.sessions.forEach((ss) => {
      const slot = slots.find((sl) => ceil5(sl.a) + ss.m <= sl.b);
      if (!slot) { rest.push(ss); return; }
      const st = ceil5(slot.a);
      placed.push({ q: q, start: st, end: st + ss.m, minutes: ss.m, k: ss.k, n: q.n });
      slot.a = st + ss.m + trans;
    });
    if (rest.length) left.push(Object.assign({}, q, { sessions: rest }));
  });
  placed.sort((a, b) => a.start - b.start);
  return { placed: placed, left: left };
}

// Linimasa satu hari. nowMin = 0 untuk hari mendatang. opts: nofree (libur/Minggu), evening (malam hanya untuk sisa yang tenggatnya hari ini/terlambat).
function dayTimeline(cfg, nowMin, evs, queue, opts) {
  const o = opts || {};
  const ws = hm(cfg.work_start, 480);
  const we = hm(cfg.work_end, 960);
  const bs = hm(cfg.break_start, 720);
  const be = hm(cfg.break_end, 780);
  const tr = Number(cfg.transition_min);
  const trans = isNaN(tr) ? 10 : tr;
  const padatMin = Number(cfg.max_focus_min) || 240;
  const from = nowMin > ws ? Math.min(ceil15(nowMin), we) : ws;
  const items = [];
  const evBusy = [];
  const sched = [];
  evs.forEach((e) => {
    if (e.allday) { items.push({ type: 'seharian', id: e.id, label: e.summary, s: -1, start: '', end: '' }); return; }
    const type = e.hyera ? (e.stale ? 'blok_selesai' : 'blok') : 'event';
    items.push({ type: type, id: e.id, label: e.summary, location: e.location, s: e.s, start: clock(e.s), end: e.e >= 1440 ? '24:00' : clock(e.e), ignored: e.ignored, shared: e.shared, hyera_block: e.hyera, candidate: e.cand, can_modify: !e.shared, can_delete: e.hyera && !e.shared });
    if (e.stale || e.ignored || e.transparent) return;
    sched.push([Math.max(e.s, ws), Math.min(e.e, we)]);
    evBusy.push([Math.max(e.s, from), Math.min(e.e, we)]);
  });
  const evMerged = mergeIntervals(evBusy);
  const allBusy = evMerged.slice();
  if (Math.min(be, we) > Math.max(bs, from)) allBusy.push([Math.max(bs, from), Math.min(be, we)]);
  const merged = mergeIntervals(allBusy);
  const gaps = gapsOf(from, we, merged);
  const schedMin = mergeIntervals(sched).reduce((a, x) => a + (x[1] - x[0]), 0);
  const free = o.nofree ? [] : gaps.filter((g) => g[1] - g[0] >= MIN_FREE).map((g) => ({ s: g[0], start: clock(g[0]), end: clock(g[1]), minutes: g[1] - g[0] }));
  free.forEach((f) => { items.push({ type: 'kosong', id: '', label: 'kosong', s: f.s, start: f.start, end: f.end }); });
  items.sort((a, b) => a.s - b.s);
  let offers = [];
  let left = queue.slice();
  if (!o.nofree && queue.length) {
    const slots = gaps.map((g) => ({ a: g[0] + (evMerged.some((b) => b[1] === g[0]) ? trans : 0), b: g[1] - (evMerged.some((b) => b[0] === g[1]) ? trans : 0) }));
    const res = placeQueue(queue, slots, trans);
    offers = res.placed;
    left = res.left;
    if (o.evening && left.length) {
      const es = hm(cfg.evening_start, 1140);
      const ee = hm(cfg.evening_end, 1260);
      const cap = Number(cfg.evening_max_min);
      const maxMin = isNaN(cap) ? 120 : Math.max(0, cap);
      if (nowMin < ee) {
        const efrom = Math.max(es, ceil15(nowMin));
        const eb = mergeIntervals(evs.filter((e) => !e.allday && !e.stale && !e.ignored && !e.transparent).map((e) => [Math.max(e.s, efrom), Math.min(e.e, ee)]));
        const eg = gapsOf(efrom, ee, eb).map((g) => ({ a: g[0] + (eb.some((b) => b[1] === g[0]) ? trans : 0), b: g[1] - (eb.some((b) => b[0] === g[1]) ? trans : 0) }));
        const er = placeQueue(left.filter((q) => q.urgent), eg, trans);
        let used = 0;
        const keep = [];
        er.placed.forEach((p) => { if (used + p.minutes <= maxMin) { used += p.minutes; keep.push(Object.assign({}, p, { evening: true })); } });
        offers = offers.concat(keep);
        if (keep.length) {
          const doneK = {};
          keep.forEach((p) => { doneK[p.q.title + '#' + p.k] = true; });
          left = left.map((q) => Object.assign({}, q, { sessions: q.sessions.filter((ss) => !doneK[q.title + '#' + ss.k]) })).filter((q) => q.sessions.length);
        }
      }
    }
  }
  const freeMin = gaps.reduce((a, g) => a + (g[1] - g[0]), 0);
  return { window: cfg.work_start + '-' + cfg.work_end, ws: ws, we: we, from: from, items: items, free: free, free_min: o.nofree ? 0 : freeMin, scheduled_min: schedMin, padat: schedMin >= padatMin, past_window: nowMin >= we, offers: offers, left: left };
}

// Sisa antrean ke hari kerja berikutnya (maks lookahead_days), tiap hari memakai dayTimeline yang sama.
function placeAcrossDays(queue, cfg, np, evOn, workDates) {
  const look = Math.min(14, Math.max(1, Number(cfg.lookahead_days) || 7));
  const out = [];
  let pending = queue.slice();
  for (let k = 1; k <= look && pending.length; k += 1) {
    const dp = wib(np.day0 + k * DAY_MS + 3600000);
    if (holidayName(cfg, dp.date, workDates) || cfg.work_days.indexOf(dp.dow) < 0) continue;
    const tl = dayTimeline(cfg, 0, evOn(dp.date), pending, {});
    tl.offers.forEach((p) => { out.push(Object.assign({}, p, { date: dp.date, label: DAY_ID[dp.dow] + ' ' + tgl(dp.date), days_ahead: k })); });
    pending = tl.left;
  }
  return { offers: out, unplaced: pending };
}
// F-ALANA-84: Sabtu terdekat sebagai opsi tambahan, dihitung dengan dayTimeline yang sama.
function saturdayOption(cfg, np, evOn, workDates) {
  const look = Math.min(14, Math.max(1, Number(cfg.lookahead_days) || 7));
  for (let k = 0; k <= look; k += 1) {
    const dp = wib(np.day0 + k * DAY_MS + 3600000);
    if (dp.dow !== 6 || holidayName(cfg, dp.date, workDates)) continue;
    if (k === 0) return null;
    const tl = dayTimeline(cfg, 0, evOn(dp.date), [], {});
    return { date: dp.date, label: DAY_ID[6] + ' ' + tgl(dp.date), free: tl.free, free_min: tl.free_min };
  }
  return null;
}

// Baris teks linimasa (dipakai hari ini dan rentang).
function tlLines(tl) {
  return tl.items.map((it) => {
    if (it.type === 'seharian') return '- Seharian: ' + it.label;
    const t = tm(hm(it.start, 0)) + EN_DASH + (it.end === '24:00' ? '24.00' : tm(hm(it.end, 0)));
    if (it.type === 'kosong') return '- ' + t + ' kosong';
    if (it.type === 'blok') return '- ' + t + ' ' + it.label + (it.candidate ? ' (diduga blok tugas)' : ' (blok tugas)');
    if (it.type === 'blok_selesai') return '- ' + t + ' ' + it.label + (it.candidate ? ' (diduga blok tugas, tugasnya sudah selesai)' : ' (blok tugas, tugasnya sudah selesai)');
    return '- ' + t + ' ' + it.label + (it.location ? ' (' + it.location + ')' : '') + (it.ignored ? ' (diabaikan atas permintaan owner)' : '');
  });
}

// Kerangka hari untuk rentang: libur = nol; Sabtu/Minggu = hanya bila diminta, dengan perhitungan yang sama.
function impactOf(info, adjList, cfg, np, today, workDates) {
  const t = info && info.target;
  if (!t || info.kind !== 'move') return null;
  const evs = dayEvents(adjList, t.date);
  const live = (e) => !e.allday && !e.stale && !e.ignored && !e.transparent && e.id !== t.id;
  const hit = evs.filter((e) => live(e) && e.s < t.new_e && e.e > t.new_s);
  const hitBlocks = hit.filter((e) => e.hyera);
  const others = hit.filter((e) => !e.hyera);
  const q = hitBlocks.map((e) => ({ title: e.summary, task_id: '', item_id: '', due: '', urgent: false, est: e.e - e.s, known: true, n: 1, sessions: [{ m: e.e - e.s, k: 1 }] }));
  const rest = evs.filter((e) => hitBlocks.indexOf(e) < 0);
  const nowMin = t.date === today ? np.min : 0;
  const tl = dayTimeline(cfg, nowMin, rest, q, {});
  const where = {};
  tl.offers.forEach((p) => { where[p.q.title + '#' + p.k] = Object.assign({}, p, { date: t.date, label: DAY_ID[wib(Date.parse(t.date + 'T12:00:00+07:00')).dow] + ' ' + tgl(t.date) }); });
  let later = { offers: [], unplaced: [] };
  if (tl.left.length) {
    const base = wib(Date.parse(t.date + 'T00:00:00+07:00') + 3600000);
    later = placeAcrossDays(tl.left, cfg, base, (d) => dayEvents(adjList, d), workDates);
    later.offers.forEach((p) => { where[p.q.title + '#' + p.k] = p; });
  }
  const blocks = hitBlocks.map((e) => {
    const w = where[e.summary + '#1'] || null;
    return { id: e.id, summary: e.summary, start: clock(e.s), end: clock(e.e), candidate: !!e.cand, proposal: w ? { date: w.date, label: w.label, start: tm(w.start), end: tm(w.end), start_iso: isoAt(w.date, w.start), end_iso: isoAt(w.date, w.end) } : null };
  });
  const actions = [];
  if (!t.shared) actions.push({ action: 'move', event_id: t.id, summary: t.summary, start_iso: isoAt(t.date, t.new_s), end_iso: isoAt(t.date, t.new_e) });
  blocks.forEach((b) => { if (b.proposal) actions.push({ action: 'move', event_id: b.id, summary: b.summary, start_iso: b.proposal.start_iso, end_iso: b.proposal.end_iso }); });
  return {
    date: t.date,
    event: { id: t.id, summary: t.summary, from: span(t.old_s, t.old_e), to: span(t.new_s, t.new_e), shared: t.shared },
    blocks: blocks,
    conflicts: others.map((e) => ({ id: e.id, summary: e.summary, start: clock(e.s), end: clock(e.e), shared: e.shared })),
    actions: actions
  };
}
function impactText(im, today) {
  const lines = [H0('Dampak perubahan')];
  const day = im.date === today ? '' : tgl(im.date) + ' ';
  if (!im.blocks.length && !im.conflicts.length) lines.push('Tidak ada blok tugas atau acara lain yang bertabrakan.');
  im.blocks.forEach((b) => {
    const when = b.proposal ? 'usul geser ke ' + (b.proposal.date === im.date ? '' : b.proposal.label + ' ') + span(hm(b.proposal.start.replace('.', ':'), 0), hm(b.proposal.end.replace('.', ':'), 0)) : 'belum ada jam kosong dalam beberapa hari ke depan';
    lines.push('- Blok "' + b.summary + '" (' + day + span(hm(b.start, 0), hm(b.end, 0)) + ') bertabrakan; ' + when + '.');
  });
  im.conflicts.forEach((c) => { lines.push('- Bertabrakan dengan acara lain: ' + c.summary + ' (' + day + span(hm(c.start, 0), hm(c.end, 0)) + ')' + (c.shared ? ', punya peserta lain' : '') + '. Periksa dulu.'); });
  if (im.event.shared) lines.push('Event "' + im.event.summary + '" punya peserta lain, jadi tidak kuubah di Calendar; hanya rencana yang disesuaikan.');
  else lines.push('Mau aku ubah juga event "' + im.event.summary + '" di Calendar jadi ' + im.event.to + (im.actions.length > 1 ? ' dan geser blok di atas' : '') + '? Balas ya. Belum ada yang diubah di Calendar.');
  return lines.join(NL);
}
const H0 = (s) => '**' + s + '**';
function rangeRows(cfg, np, today, list, dates, workDates, calOk) {
  return dates.map((date) => {
    const d0 = Date.parse(date + 'T00:00:00+07:00');
    const dow = wib(d0 + 3600000).dow;
    const hol = holidayName(cfg, date, workDates);
    const isWork = cfg.work_days.indexOf(dow) >= 0 && !hol;
    const row = { date: date, label: DAY_ID[dow] + ', ' + tgl(date), is_workday: isWork, holiday: hol, optional: !isWork && !hol, reason: '', usable_min: 0, free_min: 0, busy_min: 0, padat: false, items: [], free: [], agenda: [], events: [], allocated_blocks: [], stale_blocks: [] };
    if (!calOk) { row.reason = 'kalender_gagal'; row.usable_min = null; row.free_min = null; return row; }
    const evs = dayEvents(list, date);
    const tl = dayTimeline(cfg, date === today ? np.min : 0, evs, [], { nofree: !!hol });
    row.items = tl.items;
    row.free = tl.free;
    row.free_min = tl.free_min;
    row.usable_min = tl.free_min;
    row.busy_min = tl.scheduled_min;
    row.padat = tl.padat;
    evs.forEach((e) => {
      if (e.allday) return;
      const en = e.e >= 1440 ? '24:00' : clock(e.e);
      row.events.push({ id: e.id, summary: e.summary, start: clock(e.s), end: en, hyera_block: e.hyera, candidate: e.cand, stale: e.stale, ignored: e.ignored, shared: e.shared, can_modify: !e.shared, can_delete: e.hyera && !e.shared });
      if (e.hyera && !e.stale) row.allocated_blocks.push({ id: e.id, summary: e.summary, start: clock(e.s), end: en });
      if (e.hyera && e.stale) row.stale_blocks.push({ id: e.id, summary: e.summary, start: clock(e.s), end: en });
    });
    row.agenda = tlLines(tl);
    if (hol) row.reason = 'libur: ' + hol;
    else if (dow === 6) row.reason = 'Sabtu, di luar hari kerja (opsi tambahan)';
    else if (dow === 0) row.reason = 'Minggu, di luar hari kerja (hanya karena diminta)';
    else if (date === today) row.reason = 'sisa hari ini (dari jam sekarang)';
    return row;
  });
}
function rangeText(rows, cfg, rng) {
  const lines = [];
  rows.forEach((r) => {
    lines.push('**' + r.label + '**' + (r.reason && r.reason !== 'kalender_gagal' ? ' (' + r.reason + ')' : ''));
    if (r.reason === 'kalender_gagal') { lines.push('Kalender belum berhasil dimuat, jam kosong tidak bisa dihitung.'); return; }
    if (r.holiday) { if (r.agenda.length) r.agenda.forEach((l) => lines.push(l)); else lines.push('Libur, tidak ada jam kerja.'); return; }
    if (!r.agenda.length) { lines.push('- ' + tm(hm(cfg.work_start, 480)) + EN_DASH + tm(hm(cfg.work_end, 960)) + ' kosong'); } else r.agenda.forEach((l) => lines.push(l));
    if (r.padat) lines.push('Hari ini sudah padat.');
  });
  lines.push('Belum ada yang dijadwalkan atau ditulis ke kalender.');
  if (rows.some((r) => r.date > HOLIDAY_COVER_END)) lines.push('Catatan: daftar libur nasional hanya mencakup sampai ' + tgl(HOLIDAY_COVER_END) + ' 2027; tanggal sesudahnya dihitung sebagai hari kerja biasa.');
  return lines.join(NL);
}


function buildPlan(i) {
  const nowMs = Date.parse(i.now);
  if (isNaN(nowMs)) return { ok: false, error: 'waktu_tidak_valid', text: COPY.semua };
  const np = wib(nowMs);
  const today = np.date;
  const dayLabel = DAY_ID[np.dow] + ', ' + tgl(today);
  const manual = !!i.manual;
  const settings = Object.assign({}, DEFAULT_CAP, asJson(i.settings, {}) || {});

  const tSt = srcStatus(i.tasks);
  const cSt = srcStatus(i.calendar);
  const rSt = srcStatus(i.registry);
  const statuses = { tasks: tSt, calendar: cSt, registry: rSt };

  // ---- tugas Google (hanya yang terbuka, tanpa duplikat) ----
  const seen = {};
  const openTasks = [];
  (tSt === 'error' ? [] : asJson(i.tasks.list, [])).forEach((t) => {
    if (!t || !t.title || t.status !== 'needsAction') return;
    const k = t.id || t.title;
    if (seen[k]) return;
    seen[k] = true;
    openTasks.push({ id: t.id || '', title: str(t.title), due: dateOnly(t.due) });
  });
  const byDue = (a, b) => (a.due || '9999').localeCompare(b.due || '9999');
  const tasksPartial = tSt === 'partial' || (tSt === 'ok' && asJson(i.tasks.list, []).length >= TASK_CAP);

  // ---- kalender ----
  const workDates = listOf(i.kerja_tetap);
  const ov = i.override || null;
  const refs = listOf(i.hyera_refs);
  const doneK = {};
  const openK = {};
  const titleK = {};
  (tSt === 'error' ? [] : asJson(i.tasks.list, [])).forEach((t) => {
    if (!t || !t.title) return;
    titleK[exactKey(t.title)] = true;
    if (t.status === 'completed') doneK[blockKey(t.title)] = true;
    else if (t.status === 'needsAction') openK[blockKey(t.title)] = true;
  });
  const adj = adjustEvents(cSt === 'error' ? [] : asJson(i.calendar.list, []), ov, listOf(i.abaikan_event), today, { refs: refs, done: doneK, open: openK, titles: titleK });
  const evOn = (date) => dayEvents(adj.list, date);
  const calOk = cSt !== 'error';
  const evsToday = calOk ? evOn(today) : [];
  const eventsDetail = [];
  const allocatedBlocks = [];
  evsToday.forEach((e) => {
    if (e.allday) return;
    const endLbl = e.e >= 1440 ? '24:00' : clock(e.e);
    eventsDetail.push({ id: e.id, summary: e.summary, start: clock(e.s), end: endLbl, hyera_block: e.hyera, candidate: e.cand, stale: e.stale, ignored: e.ignored, shared: e.shared, can_modify: !e.shared, can_delete: e.hyera && !e.shared });
    if (e.hyera && !e.stale) allocatedBlocks.push({ id: e.id, summary: e.summary, start: clock(e.s), end: endLbl });
  });
  const staleBlocks = [];
  adj.list.forEach((e) => {
    if (!e.__stale || !(evEnd(e) > nowMs)) return;
    staleBlocks.push({ id: str(e.id), summary: str(e.summary), date: wib(evStart(e)).date, start: clockOf(evStart(e)), end: clockOf(evEnd(e)), candidate: !!e.__cand });
  });

  // ---- registry ----
  const projects = rSt === 'error' ? [] : asJson(i.registry.projects, []);
  const items = rSt === 'error' ? [] : asJson(i.registry.items, []);
  const pById = {};
  projects.forEach((p) => { pById[p.project_id] = p; });
  const iById = {};
  items.forEach((it) => { iById[it.item_id] = it; });
  const projLive = (p) => !!p && (p.status === 'active' || p.status === 'blocked');
  const linked = {};
  items.forEach((it) => { if (it.kind === 'next_action' && it.task_ref && liveStatus(it.status) && projLive(pById[it.project_id])) linked[it.task_ref] = it; });
  const milestoneOf = {};
  items.forEach((it) => {
    if (it.kind !== 'milestone' || !liveStatus(it.status) || !isIsoDate(str(it.due_date)) || !projLive(pById[it.project_id])) return;
    const d = daysBetween(it.due_date, today);
    if (d < 0 || d > MILESTONE_DAYS) return;
    const cur = milestoneOf[it.project_id];
    if (!cur || it.due_date < cur.due_date) milestoneOf[it.project_id] = it;
  });

  const blockInfo = (it, proj) => {
    if (it && it.status === 'blocked') return 'ditandai terblokir';
    if (proj && proj.status === 'blocked') return 'terblokir karena proyek ' + proj.name + ' terblokir' + (proj.blocker_text ? ': ' + proj.blocker_text : '');
    const b = it && it.blocked_by ? iById[it.blocked_by] : null;
    if (b && liveStatus(b.status)) return 'menunggu ' + b.title;
    return '';
  };

  // F-ALANA-79: estimasi per task Google (hyera_task_estimates). Registry (item.est) menang bila keduanya ada.
  const estMap = asJson(i.estimates, {});
  const estOf = (id) => { const v = estMap && typeof estMap === 'object' && !Array.isArray(estMap) ? Number(estMap[id]) : 0; return v >= 1 && v <= 480 ? v : null; };
  const cands = [];
  if (tSt !== 'error') {
    openTasks.forEach((t) => {
      const it = linked[t.id] || null;
      const proj = it ? pById[it.project_id] : null;
      cands.push({ title: t.title, due: t.due || (it && isIsoDate(str(it.due_date)) ? it.due_date : ''), task_id: t.id, item: it, proj: proj, est: it && it.est ? Number(it.est) : estOf(t.id), google: true });
    });
    items.forEach((it) => {
      if (it.kind !== 'next_action' || !liveStatus(it.status) || it.task_ref) return;
      const proj = pById[it.project_id];
      if (!projLive(proj)) return;
      cands.push({ title: str(it.title), due: isIsoDate(str(it.due_date)) ? it.due_date : '', task_id: '', item: it, proj: proj, est: it.est ? Number(it.est) : null, google: false });
    });
  }
  const unblockerIds = {};
  items.forEach((it) => {
    if (it.kind === 'next_action' && liveStatus(it.status) && projLive(pById[it.project_id]) && it.blocked_by && blockInfo(it, pById[it.project_id])) unblockerIds[it.blocked_by] = true;
  });

  const ready = [];
  const blocked = [];
  cands.forEach((c) => {
    const why = blockInfo(c.item, c.proj);
    if (why) { blocked.push({ title: c.title, reason: why, blocker_item: c.item && c.item.blocked_by ? c.item.blocked_by : '' }); return; }
    let tier = 5;
    let reason = '';
    if (c.due && c.due < today) { tier = 1; const n = daysBetween(today, c.due); reason = 'terlambat ' + n + ' hari (tenggat ' + tgl(c.due) + ')'; }
    else if (c.due && c.due === today) { tier = 2; reason = 'tenggat hari ini'; }
    else if (c.proj && milestoneOf[c.proj.project_id]) { const m = milestoneOf[c.proj.project_id]; tier = 3; reason = 'milestone "' + m.title + '" proyek ' + c.proj.name + ' tenggat ' + tgl(m.due_date); }
    else if (c.proj) { tier = 4; reason = 'proyek ' + c.proj.name + ' prioritas ' + c.proj.priority; }
    else { reason = c.due ? 'tenggat ' + tgl(c.due) : 'tanpa tenggat'; }
    if (tier === 4 && c.due) reason += '; tenggat ' + tgl(c.due);
    const unblock = !!(c.item && unblockerIds[c.item.item_id]);
    ready.push({ title: c.title, due: c.due, tier: tier, reason: reason, unblock: unblock, est: c.est, task_id: c.task_id, item_id: c.item ? c.item.item_id : '', project: c.proj ? c.proj.name : '', pprio: c.proj ? Number(c.proj.priority) : 9, iprio: c.item && c.item.priority ? Number(c.item.priority) : 9 });
  });
  ready.sort((a, b) => (a.tier - b.tier) || ((a.unblock ? 0 : 1) - (b.unblock ? 0 : 1)) || (a.due || '9999').localeCompare(b.due || '9999') || (a.pprio - b.pprio) || (a.iprio - b.iprio) || a.title.localeCompare(b.title));

  const priorities = ready.slice(0, MAX_PRIORITIES).map((r) => ({ title: r.title, tier: r.tier, reason: r.unblock ? r.reason + '; membuka tugas yang terblokir' : r.reason, due: r.due, est: r.est, task_id: r.task_id, item_id: r.item_id, project: r.project, unblock: r.unblock }));
  const overdueTasks = openTasks.filter((t) => t.due && t.due < today).sort(byDue);
  const todayTasks = openTasks.filter((t) => t.due === today);

  // ---- linimasa (satu sumber hitung) ----
  const holToday = holidayName(settings, today, workDates);
  const isWorkday = settings.work_days.indexOf(np.dow) >= 0 && !holToday;
  const dayType = holToday ? 'libur' : (isWorkday ? 'kerja' : (np.dow === 6 ? 'sabtu' : 'akhir_pekan'));
  const activeKeys = {};
  adj.list.forEach((e) => { if (e.__hyera && !e.__stale && evEnd(e) > nowMs) activeKeys[blockKey(e.summary)] = true; });
  const unsched = ready.filter((r) => !activeKeys[blockKey(r.title)]);
  // F-ALANA-86: saran slot dan pratinjau HANYA bila owner memintanya (blok=true, tanggal_jadwal, atau urutan). Pertanyaan agenda = linimasa saja.
  // F-ALANA-87: tanggal_jadwal (termasuk Sabtu/Minggu/libur bila owner yang meminta) dan urutan prioritas owner dipakai apa adanya.
  const tgtRaw = str(i.tanggal_jadwal).trim();
  const tgtOk = isIsoDate(tgtRaw) && tgtRaw >= today && daysBetween(tgtRaw, today) <= MAX_AHEAD_DAYS;
  const tgtBad = !!tgtRaw && !tgtOk;
  const ordRaw = str(i.urutan);
  const ordList = (/[;|\n]/.test(ordRaw) ? ordRaw.split(/[;|\n]+/) : ordRaw.split(',')).map((x) => x.trim()).filter((x) => x);
  const wantOffers = !!i.blocks || tgtOk || ordList.length > 0;
  const normT = (v) => str(v).toLowerCase().split(/[^a-z0-9]+/).filter((x) => x).join(' ');
  let pick = unsched.slice(0, MAX_OFFERS);
  const orderMiss = [];
  if (ordList.length) {
    pick = [];
    ordList.slice(0, 8).forEach((nm) => {
      const n = normT(nm);
      const pool = unsched.filter((r) => pick.indexOf(r) < 0);
      const hit = n ? (pool.find((r) => normT(r.title) === n) || pool.find((r) => normT(r.title).indexOf(n) >= 0 || (normT(r.title).length >= 3 && n.indexOf(normT(r.title)) >= 0))) : null;
      if (hit) pick.push(hit); else orderMiss.push(nm);
    });
  }
  // Hari ini bukan hari kerja dan owner tidak menyebut hari: tanyakan dulu (hari ini atau hari kerja berikutnya), jangan langsung ke Senin.
  const askDay = wantOffers && !tgtOk && dayType !== 'kerja';
  const offerQueue = (wantOffers && !askDay) ? buildQueue(pick, settings, today) : [];
  let tl = null;
  let across = { offers: [], unplaced: [] };
  let satOpt = null;
  let tgtRes = null;
  if (calOk) {
    tl = dayTimeline(settings, (dayType === 'kerja' || dayType === 'sabtu') ? np.min : 0, evsToday, (dayType === 'kerja' && !tgtOk) ? offerQueue : [], { nofree: dayType === 'libur' || dayType === 'akhir_pekan', evening: dayType === 'kerja' && !tgtOk });
    const rest = tgtOk ? [] : (dayType === 'kerja' ? tl.left : offerQueue);
    if (rest.length) {
      across = placeAcrossDays(rest, settings, np, evOn, workDates);
      satOpt = saturdayOption(settings, np, evOn, workDates);
    }
    if (tgtOk && offerQueue.length) {
      const tp = wib(Date.parse(tgtRaw + 'T12:00:00+07:00'));
      const tlT = dayTimeline(settings, tgtRaw === today ? np.min : 0, evOn(tgtRaw), offerQueue, {});
      const nonwork = settings.work_days.indexOf(tp.dow) < 0 || !!holidayName(settings, tgtRaw, workDates);
      tgtRes = { date: tgtRaw, label: DAY_ID[tp.dow] + ' ' + tgl(tgtRaw), offers: tlT.offers, left: tlT.left, nonwork: nonwork };
    }
  }
  const impact = calOk ? impactOf(adj.info, adj.list, settings, np, today, workDates) : null;
  const capacity = tl ? { window: tl.window, from_min: tl.from, busy_min: tl.scheduled_min, free_min: tl.free_min, usable_min: tl.free_min, padat: tl.padat, past_window: tl.past_window } : null;
  const capacityNote = holToday ? 'hari_libur' : (!isWorkday ? 'bukan_hari_kerja' : (!calOk ? 'kalender_gagal' : ''));
  const toBlock = (p) => ({ start: clock(p.start), end: clock(p.end), minutes: p.minutes, unknown_estimate: !p.q.known, items: [{ title: p.q.title + (p.n > 1 ? ' (bagian ' + p.k + '/' + p.n + ')' : ''), task_id: p.q.task_id, item_id: p.q.item_id }] });
  const offersToday = tl ? tl.offers : [];
  const timeBlocks = offersToday.filter((p) => !p.evening).map(toBlock);
  const eveningBlocks = offersToday.filter((p) => p.evening).map(toBlock);
  const allOffers = tgtRes ? tgtRes.offers.map((p) => Object.assign({ date: tgtRes.date, label: tgtRes.label }, p)) : offersToday.map((p) => Object.assign({ date: today, label: 'hari ini' }, p)).concat(across.offers);
  const unscheduledOut = (!wantOffers ? [] : (ordList.length ? pick : unsched.slice(0, 20))).map((r) => {
    const mine = allOffers.filter((p) => p.q.title === r.title).map((p) => ({ date: p.date, label: p.label, start: tm(p.start), end: tm(p.end), start_iso: isoAt(p.date, p.start), end_iso: isoAt(p.date, p.end), event_title: p.q.title + (p.n > 1 ? ' (bagian ' + p.k + '/' + p.n + ')' : ''), minutes: p.minutes, session: p.n > 1 ? p.k + '/' + p.n : '', evening: !!p.evening }));
    return { title: r.title, task_id: r.task_id, item_id: r.item_id, est: r.est, est_known: !!r.est, offers: mine };
  });

  // ---- teks ----
  const H = (s) => '**' + s + '**';
  const blocks = [];
  const failures = [];
  if (manual) blocks.push(String.fromCodePoint(0x1F9EA) + ' UJI tampilan (bukan briefing sungguhan)');
  const ovText = overrideText(adj.info, ov);
  if (ovText) blocks.push(ovText);
  const allFail = tSt === 'error' && cSt === 'error' && rSt === 'error';
  const empty = !allFail && tSt !== 'error' && cSt !== 'error' && rSt !== 'error' && !evsToday.length && !openTasks.length && !cands.length;
  if (allFail) {
    blocks.push(COPY.semua);
  } else if (empty) {
    blocks.push(COPY.kosong);
  } else {
    if (calOk) {
      const head = [H(dayLabel)];
      if (dayType === 'libur') head.push('Hari ini libur (' + holToday + ').');
      else if (dayType === 'akhir_pekan') head.push('Akhir pekan, bukan hari kerja.');
      else if (dayType === 'sabtu') head.push('Sabtu, di luar hari kerja (opsi tambahan).');
      const lines = tlLines(tl);
      if (tl.past_window && dayType === 'kerja') lines.push('Jam kantor hari ini sudah lewat.');
      if (!lines.length && dayType !== 'kerja') lines.push('Tidak ada acara.');
      if (tl.padat && dayType === 'kerja') lines.push('Hari ini sudah padat (' + dur(tl.scheduled_min) + ' terjadwal).');
      blocks.push(head.concat(lines).join(NL));
      if (impact) blocks.push(impactText(impact, today));
    }
    if (tSt !== 'error') {
      if (overdueTasks.length) blocks.push(H('Terlambat') + NL + overdueTasks.map((t) => '- ' + t.title + ' (tenggat ' + tgl(t.due) + ')').join(NL));
      if (todayTasks.length) blocks.push(H('Jatuh tempo hari ini') + NL + todayTasks.map((t) => '- ' + t.title).join(NL));
      if (priorities.length) {
        const lines = priorities.map((p, k) => (k + 1) + '. ' + p.title + ' ' + DASH + ' ' + p.reason);
        priorities.forEach((p) => {
          if (!p.unblock || lines.length > 4) return;
          blocked.filter((b) => b.reason === 'menunggu ' + p.title).slice(0, 1).forEach((b) => {
            lines.push(b.title + ' masih menunggu ' + p.title + '. ' + p.title + ' bisa menjadi fokus berikutnya.');
          });
        });
        blocks.push(H('Prioritas') + NL + lines.join(NL));
      } else if (blocked.length) {
        blocks.push(H('Prioritas') + NL + blocked[0].title + ' ' + blocked[0].reason + '. Belum ada pekerjaan siap dikerjakan dari daftar ini.');
      } else if (openTasks.length === 0 && !evsToday.length) {
        blocks.push(COPY.kosong);
      } else {
        blocks.push(H('Prioritas') + NL + 'Tidak ada tugas terbuka yang perlu diprioritaskan hari ini.');
      }
      if (blocked.length) {
        const shown = blocked.slice(0, MAX_BLOCKED_SHOWN);
        const more = blocked.length - shown.length;
        blocks.push(H('Terblokir') + NL + shown.map((b) => '- ' + b.title + ': ' + b.reason).join(NL) + (more > 0 ? NL + '- dan ' + more + ' lainnya' : ''));
      }
      if (calOk && wantOffers && tgtRes) {
        const ol = tgtRes.offers.map((p) => '- ' + p.q.title + (p.n > 1 ? ' (bagian ' + p.k + '/' + p.n + ')' : '') + ': ' + span(p.start, p.end) + (!p.q.known ? ' (estimasi belum ada, dipakai ' + p.minutes + ' menit)' : ''));
        const tail = [];
        if (tgtRes.left.length) {
          const names = tgtRes.left.map((q) => q.title).join(', ');
          tgtRes.left.forEach((q) => { ol.push('- ' + q.title + ': belum muat di ' + tgtRes.label); });
          tail.push('Belum muat di ' + tgtRes.label + ': ' + names + '. Mau dipindah ke hari kerja berikutnya atau dipadatkan?');
        }
        if (orderMiss.length) tail.push('Tidak ketemu atau sudah punya blok: ' + orderMiss.join(', ') + '.');
        if (tgtRes.nonwork) tail.push(tgtRes.label + ' bukan hari kerja; dijadwalkan atas permintaanmu.');
        tail.push('Belum ada yang ditulis ke kalender.');
        blocks.push(H('Jadwal ' + tgtRes.label) + NL + ol.concat(tail).join(NL));
      } else if (calOk && askDay && (unsched.length || orderMiss.length)) {
        let nextWd = '';
        for (let k = 1; k <= 14 && !nextWd; k += 1) {
          const dp = wib(np.day0 + k * DAY_MS + 3600000);
          if (!holidayName(settings, dp.date, workDates) && settings.work_days.indexOf(dp.dow) >= 0) nextWd = DAY_ID[dp.dow] + ' ' + tgl(dp.date);
        }
        const ask = ['Hari ini ' + DAY_ID[np.dow] + ' bukan hari kerja. Mau dijadwalkan hari ini atau ' + (nextWd || 'hari kerja berikutnya') + '? Sebut saja harinya' + (ordList.length ? '; urutan darimu kupakai' : '') + '.'];
        if (orderMiss.length) ask.unshift('Tidak ketemu atau sudah punya blok: ' + orderMiss.join(', ') + '.');
        ask.push('Belum ada yang ditulis ke kalender.');
        blocks.push(H('Mau dijadwalkan kapan?') + NL + ask.join(NL));
      } else if (calOk && wantOffers && (unsched.length || orderMiss.length)) {
        const offerLine = (p) => {
          const when = p.date === today ? 'hari ini' : (p.days_ahead === 1 ? 'besok (' + p.label + ')' : p.label);
          return '- ' + p.q.title + (p.n > 1 ? ' (bagian ' + p.k + '/' + p.n + ')' : '') + ': ' + when + ' ' + span(p.start, p.end) + (p.evening ? ' (di luar jam kerja)' : '') + (!p.q.known ? ' (estimasi belum ada, dipakai ' + p.minutes + ' menit)' : '');
        };
        const ol = allOffers.map(offerLine);
        across.unplaced.forEach((q) => { ol.push('- ' + q.title + ': belum ada jam kosong dalam ' + (Number(settings.lookahead_days) || 7) + ' hari ke depan'); });
        if (unsched.length > MAX_OFFERS) ol.push('- dan ' + (unsched.length - MAX_OFFERS) + ' task lain belum dijadwalkan');
        const tail = ['Mau aku jadwalkan? Balas ya untuk semuanya, atau sebut yang mau dijadwalkan. Belum ada yang ditulis ke kalender.'];
        if (orderMiss.length) tail.unshift('Tidak ketemu atau sudah punya blok: ' + orderMiss.join(', ') + '.');
        if (satOpt) tail.unshift('Opsi tambahan: ' + satOpt.label + ' (di luar hari kerja)' + (satOpt.free.length ? ' kosong ' + satOpt.free.map((f) => span(hm(f.start, 0), hm(f.end, 0))).join(', ') : ' penuh') + '.');
        blocks.push(H('Belum dijadwalkan') + NL + ol.concat(tail).join(NL));
      }
      if (staleBlocks.length && !i.briefing) {
        blocks.push(staleBlocks.slice(0, 3).map((b) => {
          const w = tgl(b.date) + ' ' + span(hm(b.start, 0), hm(b.end, 0));
          if (b.candidate) return 'Event "' + b.summary + '" (' + w + ') judulnya sama dengan tugas yang sudah selesai, kemungkinan blok lama. Mau dihapus dari kalender?';
          return 'Blok "' + b.summary + '" (' + w + ') tugasnya sudah selesai. Mau dihapus dari kalender?';
        }).join(NL));
      }
      blocks.push('Ringkasan: ' + openTasks.length + ' tugas terbuka, ' + overdueTasks.length + ' terlambat, ' + blocked.length + ' terblokir.');
    }
    if (tSt === 'error') failures.push(COPY.tasks);
    if (cSt === 'error' && tSt !== 'error') failures.push(COPY.kalender);
    if (cSt === 'error' && tSt === 'error') failures.push('Data kalender juga belum berhasil dimuat.');
    if (rSt === 'error' && tSt !== 'error') failures.push(COPY.registry);
    if (tasksPartial) failures.push(COPY.sebagian);
    if (tgtBad) failures.push('Tanggal jadwal tidak dipakai: harus hari ini atau sesudahnya (YYYY-MM-DD, maksimal ' + MAX_AHEAD_DAYS + ' hari ke depan).');
    failures.forEach((f) => blocks.push(f));
  }
  const rng = parseRange(i, today);
  let rangeOut = null;
  let finalText = blocks.join(NL + NL);
  if (rng) {
    if (rng.status !== 'ok') {
      rangeOut = { status: 'invalid', message: rng.message, days: [] };
      finalText = 'Jam kosong per tanggal TIDAK dihitung: ' + rng.message + ' Jangan menyebut jam kosong untuk tanggal itu.';
    } else {
      const rows = rangeRows(settings, np, today, adj.list, rng.dates, workDates, calOk);
      rangeOut = { status: 'ok', days: rows };
      finalText = (ovText ? ovText + NL + NL : '') + rangeText(rows, settings, rng);
    }
  }
  return {
    ok: true,
    mode: rng ? 'range' : 'day',
    range: rangeOut,
    override: ov ? { status: adj.info.status || 'none', applied: adj.info.applied, matches: adj.info.matches } : null,
    events_detail: eventsDetail,
    allocated_blocks: allocatedBlocks,
    stale_blocks: staleBlocks,
    holiday_today: holToday,
    today: today,
    day_name: DAY_ID[np.dow],
    day_label: dayLabel,
    is_workday: isWorkday,
    day_type: dayType,
    statuses: statuses,
    timeline: tl ? { items: tl.items, free: tl.free, free_min: tl.free_min, scheduled_min: tl.scheduled_min, padat: tl.padat, window: tl.window } : null,
    unscheduled: unscheduledOut,
    offers_requested: wantOffers,
    ask_day: askDay,
    schedule_target: tgtRes ? { date: tgtRes.date, label: tgtRes.label, nonwork: tgtRes.nonwork, placed: tgtRes.offers.length, unplaced: tgtRes.left.map((q) => q.title) } : null,
    order_unmatched: orderMiss,
    impact: impact,
    saturday_option: satOpt,
    capacity: capacity,
    capacity_note: capacityNote,
    priorities: priorities,
    blocked: blocked.map((b) => ({ title: b.title, reason: b.reason })),
    time_blocks: calOk ? timeBlocks : null,
    blocks_note: '',
    evening_blocks: calOk ? eveningBlocks : null,
    next_days: calOk ? { offers: across.offers.map((p) => ({ date: p.date, label: p.label, start: tm(p.start), end: tm(p.end), title: p.q.title })), saturday: satOpt } : null,
    counts: { events: evsToday.length, open_tasks: openTasks.length, overdue: overdueTasks.length, today: todayTasks.length, blocked: blocked.length, ready: ready.length },
    text: finalText
  };
}
// <<< NODE-END

if (typeof module !== 'undefined') module.exports = { buildPlan: buildPlan, holidayName: holidayName, HOLIDAYS: HOLIDAYS, adjustEvents: adjustEvents, dayTimeline: dayTimeline, dayEvents: dayEvents, buildQueue: buildQueue, placeAcrossDays: placeAcrossDays, blockKey: blockKey, exactKey: exactKey, impactOf: impactOf, COPY: COPY };
