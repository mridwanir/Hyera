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
const DEFAULT_CAP = { work_start: '09:00', work_end: '17:00', work_days: [1, 2, 3, 4, 5], max_focus_min: 240, buffer_pct: 25, break_start: '12:00', break_end: '13:00', block_min: 60, block_max: 90, transition_min: 10, evening_start: '19:00', evening_end: '21:00', evening_max_min: 120, lookahead_days: 7 };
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
function adjustEvents(rawList, ov, ignore, today) {
  const info = { status: '', applied: [], matches: [], note: '' };
  const ig = (ignore || []).map((x) => x.toLowerCase());
  const list = rawList.filter((e) => e && e.summary && e.status !== 'cancelled').map((e) => {
    const c = Object.assign({}, e);
    c.__hyera = isHyeraBlock(e);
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
    info.applied.push({ summary: str(target.summary), from: from, to: 'batal' });
  } else {
    const ns = mulai !== null ? d0 + mulai * 60000 : s0;
    const ne = selesai !== null ? d0 + selesai * 60000 : (mulai !== null ? ns + (e0 - s0) : e0);
    if (ne <= ns) { info.status = 'invalid_time'; return { list: list, info: info }; }
    target.start = { dateTime: isoWib(ns) };
    target.end = { dateTime: isoWib(ne) };
    info.status = 'applied';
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
// Kapasitas per tanggal untuk rentang yang diminta. Event reallocatable (blok HYERA / diabaikan) tidak dihitung sibuk.
function rangeCapacity(cfg, np, today, list, dates, workDates, calOk) {
  return dates.map((date) => {
    const d0 = Date.parse(date + 'T00:00:00+07:00');
    const dow = wib(d0 + 3600000).dow;
    const hol = holidayName(cfg, date, workDates);
    const isWork = cfg.work_days.indexOf(dow) >= 0 && !hol;
    const row = { date: date, label: DAY_ID[dow] + ', ' + tgl(date), is_workday: isWork, holiday: hol, reason: '', usable_min: 0, free_min: 0, busy_min: 0, agenda: [], events: [], allocated_blocks: [] };
    const busy = [];
    if (calOk) {
      list.forEach((e) => {
        const s = evStart(e);
        const en = evEnd(e);
        if (isNaN(s) || isNaN(en) || en <= d0 || s >= d0 + DAY_MS) return;
        const re = !!(e.__hyera || e.__ignored);
        const tr = e.transparency === 'transparent';
        row.events.push({ id: str(e.id), summary: str(e.summary), start: clockOf(Math.max(s, d0)), end: en >= d0 + DAY_MS ? '24:00' : clockOf(en), hyera_block: !!e.__hyera, ignored: !!e.__ignored, shared: !!e.__shared, can_modify: !e.__shared, can_delete: !!e.__hyera && !e.__shared });
        if (e.__hyera) row.allocated_blocks.push({ id: str(e.id), summary: str(e.summary), start: clockOf(Math.max(s, d0)), end: en >= d0 + DAY_MS ? '24:00' : clockOf(en) });
        row.agenda.push(clockOf(Math.max(s, d0)) + ' ' + str(e.summary) + (e.__hyera ? ' (blok tugas HYERA, bisa ditata ulang)' : '') + (e.__ignored && !e.__hyera ? ' (diabaikan atas permintaan owner)' : ''));
        if (!re && !tr) busy.push([Math.round((Math.max(s, d0) - d0) / 60000), Math.round((Math.min(en, d0 + DAY_MS) - d0) / 60000)]);
      });
    }
    if (!isWork) {
      row.reason = hol ? 'libur: ' + hol : 'akhir pekan (bukan hari kerja)';
      return row;
    }
    if (!calOk) { row.reason = 'kalender_gagal'; row.usable_min = null; return row; }
    const cap = computeCapacity(cfg, date === today ? np.min : 0, busy);
    row.usable_min = cap.usable_min;
    row.free_min = cap.free_min;
    row.busy_min = cap.busy_min;
    if (date === today) row.reason = 'sisa hari ini (dihitung dari jam sekarang)';
    return row;
  });
}
function rangeText(rows, cfg, rng) {
  const lines = ['**Kapasitas kerja per tanggal** (dihitung dari kalender dan jam kerja; belum ada yang dijadwalkan atau ditulis ke kalender)'];
  rows.forEach((r) => {
    let l = '- ' + r.label + ': ';
    if (r.reason === 'kalender_gagal') l += 'kalender belum berhasil dimuat, kapasitas tidak bisa dihitung';
    else if (!r.is_workday) l += r.reason + '; tidak ada kapasitas kerja';
    else l += 'kapasitas fokus ' + dur(r.usable_min) + (r.reason ? ' (' + r.reason + ')' : '');
    if (r.agenda.length) l += '. Agenda: ' + r.agenda.join('; ');
    lines.push(l);
  });
  if (rows.some((r) => r.holiday)) lines.push('Tanggal libur dihitung tanpa kapasitas kerja kecuali owner menyatakan tetap bekerja.');
  if (rows.some((r) => r.date > HOLIDAY_COVER_END)) lines.push('Catatan: daftar libur nasional hanya mencakup sampai ' + tgl(HOLIDAY_COVER_END) + ' 2027; tanggal sesudahnya dihitung sebagai hari kerja biasa.');
  return lines.join(NL);
}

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

// Kapasitas fokus (astrid.md 7): jendela kerja dikurangi gabungan acara berjam + istirahat, lalu buffer dan batas harian.
function computeCapacity(cap, nowMin, dayEvents) {
  const ws = hm(cap.work_start, 540);
  const we = hm(cap.work_end, 1020);
  const from = Math.min(Math.max(ws, nowMin), we);
  const busyRaw = dayEvents.map((e) => [Math.max(e[0], from), Math.min(e[1], we)]);
  busyRaw.push([Math.max(hm(cap.break_start, 720), from), Math.min(hm(cap.break_end, 780), we)]);
  const busy = mergeIntervals(busyRaw);
  const busyMin = busy.reduce((a, x) => a + (x[1] - x[0]), 0);
  const freeMin = Math.max(0, we - from - busyMin);
  const usable = Math.min(Number(cap.max_focus_min) || 240, Math.floor(freeMin * (1 - (Number(cap.buffer_pct) || 0) / 100)));
  return { window: cap.work_start + '-' + cap.work_end, from_min: from, busy_min: busyMin, free_min: freeMin, usable_min: usable, buffer_pct: Number(cap.buffer_pct) || 0, past_window: nowMin >= we };
}

const MIN_BLOCK = 30;
const MIN_NEXT_DAY = 60;
const ceil15 = (m) => Math.ceil(m / 15) * 15;
const clock = (m) => pad2(Math.floor(m / 60)) + ':' + pad2(m % 60);

// Bagian C: saran blok waktu. Murni, tanpa efek samping, tidak menulis kalender, tidak menyimpan apa pun.
// Hanya tugas siap (tidak terblokir) yang masuk antrean; blok hanya di celah kosong dalam jendela kerja.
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

// Mengisi celah dengan antrean tugas (dipakai jam kerja dan slot malam). Mengubah queue (sisa tertinggal di sana).
function packGaps(queue, gaps, remaining0, bmin, bmax, trans) {
  let remaining = remaining0;
  const out = [];
  const touched = {};
  gaps.forEach((g) => {
    let c = g[0];
    while (queue.length && remaining >= MIN_BLOCK && c + MIN_BLOCK <= g[1]) {
      const first = queue.shift();
      const items = [first];
      let need = first.known ? first.est : bmin;
      if (first.known && need < bmin) {
        while (queue.length && queue[0].known && queue[0].est < bmin && need < bmin && need + queue[0].est <= bmax) {
          const nx = queue.shift();
          items.push(nx);
          need += nx.est;
        }
      }
      need = Math.max(need, MIN_BLOCK);
      const len = Math.min(need, remaining, g[1] - c);
      if (len < MIN_BLOCK) { queue.unshift.apply(queue, items); break; }
      const unknown = items.some((x) => !x.known);
      out.push({ start: clock(c), end: clock(c + len), minutes: len, unknown_estimate: unknown, items: items.map((x) => ({ title: x.title, task_id: x.r.task_id, item_id: x.r.item_id })) });
      items.forEach((x) => { touched[x.key] = true; });
      if (len < need && items.length === 1 && first.known) {
        queue.unshift({ r: first.r, title: first.title, est: need - len, known: true, key: first.key });
      }
      remaining -= len;
      c += len + trans;
    }
  });
  return { out: out, touched: touched };
}

function suggestBlocks(ready, capacity, cfg, busyIv) {
  const ws = hm(cfg.work_start, 540);
  const we = hm(cfg.work_end, 1020);
  const bmin = Number(cfg.block_min) || 60;
  const bmax = Math.max(bmin, Number(cfg.block_max) || 90);
  const tr = Number(cfg.transition_min);
  const trans = isNaN(tr) ? 10 : tr;
  const from = Math.max(ws, ceil15(capacity.from_min));
  const busyRaw = busyIv.map((e) => [Math.max(e[0], from), Math.min(e[1], we)]);
  busyRaw.push([Math.max(hm(cfg.break_start, 720), from), Math.min(hm(cfg.break_end, 780), we)]);
  const busy = mergeIntervals(busyRaw);
  const gaps = gapsOf(from, we, busy);
  const queue = [];
  ready.forEach((r) => {
    const est = r.est ? Number(r.est) : 0;
    if (est > bmax) {
      const n = Math.ceil(est / bmax);
      const part = Math.round(est / n);
      for (let k = 1; k <= n; k += 1) queue.push({ r: r, title: r.title + ' (bagian ' + k + '/' + n + ')', est: k < n ? part : est - part * (n - 1), known: true, key: r.title });
    } else {
      queue.push({ r: r, title: r.title, est: est, known: est > 0, key: r.title });
    }
  });
  const packed = packGaps(queue, gaps, capacity.usable_min, bmin, bmax, trans);
  const out = packed.out;
  const touched = packed.touched;
  const left = [];
  const partial = [];
  const seen = {};
  queue.forEach((q) => {
    if (seen[q.key]) return;
    seen[q.key] = true;
    if (touched[q.key]) partial.push({ title: q.key, due: q.r.due });
    else left.push({ title: q.key, due: q.r.due });
  });
  const total = out.reduce((a, b) => a + b.minutes, 0);
  return { blocks: out, total_min: total, unallocated: left, partial: partial, gaps: gaps.length, rest: queue };
}

// F-ALANA-80 (a): slot opsional di luar jam kerja (jendela evening_*), tidak menabrak acara, di luar kapasitas resmi.
function suggestEvening(rest, cfg, busyIv, nowMin) {
  const es = hm(cfg.evening_start, 1140);
  const ee = hm(cfg.evening_end, 1260);
  const cap = Number(cfg.evening_max_min);
  const maxMin = isNaN(cap) ? 120 : Math.max(0, cap);
  const bmin = Number(cfg.block_min) || 60;
  const bmax = Math.max(bmin, Number(cfg.block_max) || 90);
  const tr = Number(cfg.transition_min);
  const trans = isNaN(tr) ? 10 : tr;
  if (nowMin >= ee) return { blocks: [], note: 'lewat' };
  const from = Math.max(es, ceil15(nowMin));
  const busy = mergeIntervals(busyIv.map((e) => [Math.max(e[0], from), Math.min(e[1], ee)]));
  const gaps = gapsOf(from, ee, busy);
  const queue = rest.map((q) => ({ r: q.r, title: q.title, est: q.est, known: q.known, key: q.key }));
  const packed = packGaps(queue, gaps, maxMin, bmin, bmax, trans);
  return { blocks: packed.out, note: packed.out.length ? '' : 'penuh' };
}

// F-ALANA-80 (b): hari berikutnya (maks lookahead_days) yang punya kapasitas. Hari kerja dulu, Sabtu opsi tambahan.
function nextCapacityDays(cfg, np, futureEvents, workDates) {
  const look = Math.min(14, Math.max(1, Number(cfg.lookahead_days) || 7));
  const workDays = [];
  let saturday = null;
  for (let k = 1; k <= look; k += 1) {
    const d0 = np.day0 + k * DAY_MS;
    const dp = wib(d0 + 3600000);
    const busy = [];
    futureEvents.forEach((e) => {
      if (e.e <= d0 || e.s >= d0 + DAY_MS) return;
      busy.push([Math.round((e.s - d0) / 60000), Math.round((e.e - d0) / 60000)]);
    });
    if (holidayName(cfg, dp.date, workDates)) continue;
    const cap = computeCapacity(cfg, 0, busy);
    if (cap.usable_min < MIN_NEXT_DAY) continue;
    const isWork = cfg.work_days.indexOf(dp.dow) >= 0;
    const row = { date: dp.date, label: DAY_ID[dp.dow] + ', ' + tgl(dp.date), usable_min: cap.usable_min, saturday: !isWork && dp.dow === 6 };
    if (isWork) { if (workDays.length < 2) workDays.push(row); }
    else if (row.saturday && !saturday) saturday = row;
  }
  return { work_days: workDays, saturday: saturday };
}

function remainderText(res, evening, nextDays, usable, nowMin, cfg) {
  const seen = {};
  const left = [];
  res.rest.forEach((q) => {
    if (seen[q.key]) return;
    seen[q.key] = true;
    left.push({ title: q.key, due: q.r.due });
  });
  if (!left.length) return '';
  const dues = left.map((x) => x.due).filter((d) => d).sort();
  const lines = [];
  lines.push('Sisa ' + left.length + ' tugas belum mendapat alokasi di jam kerja: ' + left.map((x) => x.title).join(', ') + (dues.length ? '; tenggat terdekat ' + tgl(dues[0]) : '') + '.');
  lines.push('Pilihan untuk sisa tugas:');
  const es = cfg.evening_start || '19:00';
  const ee = cfg.evening_end || '21:00';
  if (evening.blocks.length) {
    lines.push('(a) Opsional, di luar jam kerja (jendela ' + es + '-' + ee + ', di luar kapasitas ' + dur(usable) + '):');
    evening.blocks.forEach((b) => lines.push('- ' + b.start + '-' + b.end + ' ' + b.items.map((x) => x.title).join(' + ') + ' (opsional, di luar jam kerja)' + (b.unknown_estimate ? ' (estimasi belum ada)' : '')));
  } else if (evening.note === 'lewat') {
    lines.push('(a) Slot malam tidak tersedia: jendela ' + es + '-' + ee + ' sudah lewat.');
  } else {
    lines.push('(a) Slot malam tidak tersedia: jendela ' + es + '-' + ee + ' terisi agenda.');
  }
  const dayLines = nextDays.work_days.map((d) => '- ' + d.label + ': kapasitas fokus ' + dur(d.usable_min));
  if (nextDays.saturday) dayLines.push('- ' + nextDays.saturday.label + ': kapasitas fokus ' + dur(nextDays.saturday.usable_min) + ' (opsi tambahan, di luar hari kerja resmi)');
  if (dayLines.length) {
    lines.push('(b) Geser ke hari berikutnya yang punya kapasitas:');
    dayLines.forEach((l) => lines.push(l));
    const first = nextDays.work_days.length ? nextDays.work_days[0].date : (nextDays.saturday ? nextDays.saturday.date : '');
    const early = dues.length && first && dues[0] < first;
    if (early) lines.push('Perhatian: tenggat ' + tgl(dues[0]) + ' lebih awal dari hari yang ditawarkan.');
  } else {
    lines.push('(b) Belum ada hari dengan kapasitas dalam ' + (Number(cfg.lookahead_days) || 7) + ' hari ke depan.');
  }
  lines.push('Mau pilih (a) atau (b)? Belum ada yang ditulis ke kalender.');
  return lines.join(NL);
}

function blocksText(res, usable, rem) {
  const lines = res.blocks.map((b) => '- ' + b.start + '-' + b.end + ' ' + b.items.map((x) => x.title).join(' + ') + (b.unknown_estimate ? ' (estimasi belum ada)' : ''));
  const parts = [lines.join(NL), 'Total saran: ' + dur(res.total_min) + ' dari kapasitas ' + dur(usable) + '. Ini saran, bukan jadwal; belum ditulis ke kalender.'];
  if (res.blocks.some((b) => b.unknown_estimate)) parts.push('Blok berlabel "estimasi belum ada" hanya ruang kerja yang disisihkan, bukan perkiraan durasi.');
  if (res.partial.length) parts.push(res.partial.length + ' tugas baru sebagian teralokasi: ' + res.partial.map((x) => x.title).join(', ') + '.');
  if (rem) parts.push(rem);
  return '**Saran blok waktu (saran, bukan jadwal)**' + NL + parts.join(NL);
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
  const events = [];
  const busyIv = [];
  const futureEv = [];
  const eventsDetail = [];
  const allocatedBlocks = [];
  const workDates = listOf(i.kerja_tetap);
  const ov = i.override || null;
  const adj = adjustEvents(cSt === 'error' ? [] : asJson(i.calendar.list, []), ov, listOf(i.abaikan_event), today);
  if (cSt !== 'error') {
    adj.list.forEach((e) => {
      const re = !!(e.__hyera || e.__ignored);
      const st = e.start || {};
      const en = e.end || {};
      let label = 'Seharian';
      if (st.dateTime) {
        const s = Date.parse(st.dateTime);
        if (isNaN(s)) return;
        const eMs = en.dateTime ? Date.parse(en.dateTime) : s;
        if (s >= np.day0 + DAY_MS) {
          if (e.transparency !== 'transparent' && !re && !isNaN(eMs) && eMs > s) futureEv.push({ s: s, e: eMs });
          return;
        }
        if (eMs <= np.day0 && eMs > s) return;
        const sp = wib(s);
        label = pad2(Math.floor(sp.min / 60)) + ':' + pad2(sp.min % 60);
        if (e.transparency !== 'transparent' && !re && !isNaN(eMs)) {
          busyIv.push([Math.round((s - np.day0) / 60000), Math.round((eMs - np.day0) / 60000)]);
          if (eMs > np.day0 + DAY_MS) futureEv.push({ s: s, e: eMs });
        }
        const endLbl = isNaN(eMs) ? '' : (eMs >= np.day0 + DAY_MS ? '24:00' : clockOf(eMs));
        eventsDetail.push({ id: str(e.id), summary: str(e.summary), start: label, end: endLbl, hyera_block: !!e.__hyera, ignored: !!e.__ignored, shared: !!e.__shared, can_modify: !e.__shared, can_delete: !!e.__hyera && !e.__shared });
        if (e.__hyera) allocatedBlocks.push({ id: str(e.id), summary: str(e.summary), start: label, end: endLbl });
      } else if (st.date && (dateOnly(st.date) > today || (en.date && dateOnly(en.date) <= today))) {
        return;
      }
      events.push({ summary: str(e.summary) + (e.__hyera ? ' (blok tugas HYERA, bisa ditata ulang)' : (e.__ignored ? ' (diabaikan atas permintaan owner)' : '')), time: label, location: e.location ? str(e.location) : '' });
    });
    events.sort((a, b) => a.time.localeCompare(b.time));
  }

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

  // ---- kapasitas ----
  const holToday = holidayName(settings, today, workDates);
  const isWorkday = settings.work_days.indexOf(np.dow) >= 0 && !holToday;
  let capacity = null;
  let capacityNote = '';
  if (holToday) capacityNote = 'hari_libur';
  else if (!isWorkday) capacityNote = 'bukan_hari_kerja';
  else if (cSt === 'error') capacityNote = 'kalender_gagal';
  else capacity = computeCapacity(settings, np.min, busyIv);

  let allocated = 0;
  const overflow = [];
  let unknownEst = 0;
  if (capacity) {
    priorities.forEach((p) => {
      if (!p.est) { unknownEst += 1; return; }
      if (allocated + p.est <= capacity.usable_min) allocated += p.est;
      else overflow.push(p);
    });
    capacity.focus_min = allocated;
    capacity.unknown_estimate = unknownEst;
    capacity.overflow = overflow.length;
  }

  let timeBlocks = null;
  let blocksNote = '';
  let blocksBlock = '';
  let eveningRes = null;
  let nextDays = null;
  let remText = '';
  if (i.blocks) {
    if (!isWorkday) { blocksNote = holToday ? 'hari_libur' : 'bukan_hari_kerja'; blocksBlock = holToday ? 'Hari ini libur (' + holToday + '), jadi saya tidak menyarankan blok waktu.' : COPY.hari_libur; }
    else if (!capacity) blocksNote = 'kalender_gagal';
    else if (!ready.length) { blocksNote = 'tanpa_tugas'; blocksBlock = COPY.tanpa_tugas; }
    else {
      timeBlocks = suggestBlocks(ready, capacity, settings, busyIv);
      if (timeBlocks.rest.length) {
        eveningRes = suggestEvening(timeBlocks.rest, settings, busyIv, np.min);
        nextDays = nextCapacityDays(settings, np, futureEv, workDates);
        remText = remainderText(timeBlocks, eveningRes, nextDays, capacity.usable_min, np.min, settings);
      }
      if (!timeBlocks.blocks.length) { blocksNote = 'tanpa_celah'; blocksBlock = COPY.tanpa_celah + (remText ? NL + remText : ''); }
      else blocksBlock = blocksText(timeBlocks, capacity.usable_min, remText);
    }
  }

  // ---- teks ----
  const H = (s) => '**' + s + '**';
  const blocks = [];
  const failures = [];
  if (manual) blocks.push(String.fromCodePoint(0x1F9EA) + ' UJI tampilan (bukan briefing sungguhan)');
  const ovText = overrideText(adj.info, ov);
  if (ovText) blocks.push(ovText);
  const allFail = tSt === 'error' && cSt === 'error' && rSt === 'error';
  const empty = !allFail && tSt !== 'error' && cSt !== 'error' && rSt !== 'error' && !events.length && !openTasks.length && !cands.length;
  if (allFail) {
    blocks.push(COPY.semua);
  } else if (empty) {
    blocks.push(COPY.kosong);
  } else {
    if (cSt !== 'error') {
      blocks.push(H('Agenda ' + dayLabel) + NL + (events.length ? events.map((e) => '- ' + e.time + ' ' + e.summary + (e.location ? ' (' + e.location + ')' : '')).join(NL) : 'Kalender hari ini kosong.'));
    }
    if (tSt !== 'error') {
      if (overdueTasks.length) blocks.push(H('Terlambat') + NL + overdueTasks.map((t) => '- ' + t.title + ' (tenggat ' + tgl(t.due) + ')').join(NL));
      if (todayTasks.length) blocks.push(H('Jatuh tempo hari ini') + NL + todayTasks.map((t) => '- ' + t.title).join(NL));
      if (priorities.length) {
        const lines = priorities.map((p, k) => (k + 1) + '. ' + p.title + ' ' + DASH + ' ' + p.reason + (capacity && !p.est ? '; estimasi belum ada' : ''));
        const extra = [];
        if (capacity) {
          if (overflow.length) {
            const dues = overflow.map((p) => p.due).filter((d) => d).sort();
            extra.push('Saran fokus: ' + dur(allocated) + ' dari kapasitas ' + dur(capacity.usable_min) + '. ' + overflow.length + ' tugas belum mendapat alokasi' + (dues.length ? '; tenggatnya ' + tgl(dues[0]) : '') + '. Mau tinjau ulang rencana?');
          } else if (allocated > 0) {
            extra.push('Saran fokus: ' + dur(allocated) + ' dari kapasitas ' + dur(capacity.usable_min) + '.');
          } else {
            extra.push('Kapasitas fokus hari ini: ' + dur(capacity.usable_min) + (capacity.usable_min === 0 ? ' (jadwal penuh atau jam kerja sudah lewat).' : '.'));
          }
          if (unknownEst) extra.push(COPY.durasi);
        }
        priorities.forEach((p) => {
          if (!p.unblock || extra.length > 4) return;
          blocked.filter((b) => b.reason === 'menunggu ' + p.title).slice(0, 1).forEach((b) => {
            extra.push(b.title + ' masih menunggu ' + p.title + '. ' + p.title + ' bisa menjadi fokus berikutnya.');
          });
        });
        blocks.push(H('Saran fokus') + NL + lines.concat(extra).join(NL));
      } else if (blocked.length) {
        blocks.push(H('Saran fokus') + NL + blocked[0].title + ' ' + blocked[0].reason + '. Belum ada pekerjaan siap dikerjakan dari daftar ini.');
      } else if (openTasks.length === 0 && !events.length) {
        blocks.push(COPY.kosong);
      } else {
        blocks.push(H('Saran fokus') + NL + 'Tidak ada tugas terbuka yang perlu diprioritaskan hari ini.');
      }
      if (blocked.length) {
        const shown = blocked.slice(0, MAX_BLOCKED_SHOWN);
        const more = blocked.length - shown.length;
        blocks.push(H('Terblokir') + NL + shown.map((b) => '- ' + b.title + ': ' + b.reason).join(NL) + (more > 0 ? NL + '- dan ' + more + ' lainnya' : ''));
      }
      if (blocksBlock) blocks.push(blocksBlock);
      blocks.push('Ringkasan: ' + openTasks.length + ' tugas terbuka, ' + overdueTasks.length + ' terlambat, ' + blocked.length + ' terblokir.');
    }
    if (tSt === 'error') failures.push(COPY.tasks);
    if (cSt === 'error' && tSt !== 'error') failures.push(COPY.kalender);
    if (cSt === 'error' && tSt === 'error') failures.push('Data kalender juga belum berhasil dimuat.');
    if (rSt === 'error' && tSt !== 'error') failures.push(COPY.registry);
    if (tasksPartial) failures.push(COPY.sebagian);
    failures.forEach((f) => blocks.push(f));
  }
  const rng = parseRange(i, today);
  let rangeOut = null;
  let finalText = blocks.join(NL + NL);
  if (rng) {
    if (rng.status !== 'ok') {
      rangeOut = { status: 'invalid', message: rng.message, days: [] };
      finalText = 'Kapasitas per tanggal TIDAK dihitung: ' + rng.message + ' Jangan menyebut kapasitas untuk tanggal itu.';
    } else {
      const rows = rangeCapacity(settings, np, today, adj.list, rng.dates, workDates, cSt !== 'error');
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
    holiday_today: holToday,
    today: today,
    day_name: DAY_ID[np.dow],
    day_label: dayLabel,
    is_workday: isWorkday,
    statuses: statuses,
    capacity: capacity,
    capacity_note: capacityNote,
    priorities: priorities,
    blocked: blocked.map((b) => ({ title: b.title, reason: b.reason })),
    time_blocks: timeBlocks ? timeBlocks.blocks : null,
    blocks_note: blocksNote,
    evening_blocks: eveningRes ? eveningRes.blocks : null,
    next_days: nextDays,
    counts: { events: events.length, open_tasks: openTasks.length, overdue: overdueTasks.length, today: todayTasks.length, blocked: blocked.length, ready: ready.length },
    text: finalText
  };
}
// <<< NODE-END

if (typeof module !== 'undefined') module.exports = { buildPlan: buildPlan, holidayName: holidayName, HOLIDAYS: HOLIDAYS, adjustEvents: adjustEvents, suggestBlocks: suggestBlocks, suggestEvening: suggestEvening, nextCapacityDays: nextCapacityDays, computeCapacity: computeCapacity, COPY: COPY };
