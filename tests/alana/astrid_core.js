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
const DEFAULT_CAP = { work_start: '09:00', work_end: '17:00', work_days: [1, 2, 3, 4, 5], max_focus_min: 240, buffer_pct: 25, break_start: '12:00', break_end: '13:00', block_min: 60, block_max: 90, transition_min: 10 };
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
const ceil15 = (m) => Math.ceil(m / 15) * 15;
const clock = (m) => pad2(Math.floor(m / 60)) + ':' + pad2(m % 60);

// Bagian C: saran blok waktu. Murni, tanpa efek samping, tidak menulis kalender, tidak menyimpan apa pun.
// Hanya tugas siap (tidak terblokir) yang masuk antrean; blok hanya di celah kosong dalam jendela kerja.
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
  const gaps = [];
  let cur = from;
  busy.forEach((b) => {
    if (b[0] > cur) gaps.push([cur, b[0]]);
    cur = Math.max(cur, b[1]);
  });
  if (cur < we) gaps.push([cur, we]);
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
  let remaining = capacity.usable_min;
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
  return { blocks: out, total_min: total, unallocated: left, partial: partial, gaps: gaps.length };
}

function blocksText(res, usable) {
  const lines = res.blocks.map((b) => '- ' + b.start + '-' + b.end + ' ' + b.items.map((x) => x.title).join(' + ') + (b.unknown_estimate ? ' (estimasi belum ada)' : ''));
  const parts = [lines.join(NL), 'Total saran: ' + dur(res.total_min) + ' dari kapasitas ' + dur(usable) + '. Ini saran, bukan jadwal; belum ditulis ke kalender.'];
  if (res.blocks.some((b) => b.unknown_estimate)) parts.push('Blok berlabel "estimasi belum ada" hanya ruang kerja yang disisihkan, bukan perkiraan durasi.');
  if (res.unallocated.length) {
    const dues = res.unallocated.map((x) => x.due).filter((d) => d).sort();
    parts.push(res.unallocated.length + ' tugas belum mendapat alokasi' + (dues.length ? '; tenggatnya ' + tgl(dues[0]) : '') + '. Mau tinjau ulang rencana?');
  }
  if (res.partial.length) parts.push(res.partial.length + ' tugas baru sebagian teralokasi: ' + res.partial.map((x) => x.title).join(', ') + '.');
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
  if (cSt !== 'error') {
    asJson(i.calendar.list, []).forEach((e) => {
      if (!e || !e.summary || e.status === 'cancelled') return;
      const st = e.start || {};
      const en = e.end || {};
      let label = 'Seharian';
      if (st.dateTime) {
        const s = Date.parse(st.dateTime);
        if (isNaN(s)) return;
        const sp = wib(s);
        label = pad2(Math.floor(sp.min / 60)) + ':' + pad2(sp.min % 60);
        const eMs = en.dateTime ? Date.parse(en.dateTime) : s;
        if (e.transparency !== 'transparent' && !isNaN(eMs)) busyIv.push([Math.round((s - np.day0) / 60000), Math.round((eMs - np.day0) / 60000)]);
      }
      events.push({ summary: str(e.summary), time: label, location: e.location ? str(e.location) : '' });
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

  const cands = [];
  if (tSt !== 'error') {
    openTasks.forEach((t) => {
      const it = linked[t.id] || null;
      const proj = it ? pById[it.project_id] : null;
      cands.push({ title: t.title, due: t.due || (it && isIsoDate(str(it.due_date)) ? it.due_date : ''), task_id: t.id, item: it, proj: proj, est: it && it.est ? Number(it.est) : null, google: true });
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
  const isWorkday = settings.work_days.indexOf(np.dow) >= 0;
  let capacity = null;
  let capacityNote = '';
  if (!isWorkday) capacityNote = 'bukan_hari_kerja';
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
  if (i.blocks) {
    if (!isWorkday) { blocksNote = 'bukan_hari_kerja'; blocksBlock = COPY.hari_libur; }
    else if (!capacity) blocksNote = 'kalender_gagal';
    else if (!ready.length) { blocksNote = 'tanpa_tugas'; blocksBlock = COPY.tanpa_tugas; }
    else {
      timeBlocks = suggestBlocks(ready, capacity, settings, busyIv);
      if (!timeBlocks.blocks.length) { blocksNote = 'tanpa_celah'; blocksBlock = COPY.tanpa_celah; }
      else blocksBlock = blocksText(timeBlocks, capacity.usable_min);
    }
  }

  // ---- teks ----
  const H = (s) => '**' + s + '**';
  const blocks = [];
  const failures = [];
  if (manual) blocks.push(String.fromCodePoint(0x1F9EA) + ' UJI tampilan (bukan briefing sungguhan)');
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
  return {
    ok: true,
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
    counts: { events: events.length, open_tasks: openTasks.length, overdue: overdueTasks.length, today: todayTasks.length, blocked: blocked.length, ready: ready.length },
    text: blocks.join(NL + NL)
  };
}
// <<< NODE-END

if (typeof module !== 'undefined') module.exports = { buildPlan: buildPlan, suggestBlocks: suggestBlocks, computeCapacity: computeCapacity, COPY: COPY };
