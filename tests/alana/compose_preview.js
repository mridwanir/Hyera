// F-ALANA-89: teks pratinjau konfirmasi deterministik yang ramah dibaca (dipakai node "Compose Preview Reply" di PA).
// NODE-START
const DAYS = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
const MONS = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const toWib = (iso) => { const ms = Date.parse(iso); if (isNaN(ms)) return null; const d = new Date(ms + 7 * 3600000); const p = (n) => (n < 10 ? '0' : '') + n; return { date: d.toISOString().slice(0, 10), t: p(d.getUTCHours()) + '.' + p(d.getUTCMinutes()), dow: d.getUTCDay(), day: d.getUTCDate(), mon: d.getUTCMonth(), ms: ms }; };
function composePreview(rows, nowMs, modelOut) {
  const list = (rows || []).filter((r) => r && r.action_type && (r.label || (r.items && r.items.length)));
  if (!list.length) return { output: modelOut };
  const today = toWib(new Date(nowMs).toISOString()).date;
  const dayLbl = (w) => {
    const diff = Math.round((Date.parse(w.date + 'T00:00:00Z') - Date.parse(today + 'T00:00:00Z')) / 86400000);
    const base = DAYS[w.dow] + ', ' + w.day + ' ' + MONS[w.mon];
    return diff === 0 ? 'hari ini (' + base + ')' : (diff === 1 ? 'besok (' + base + ')' : base);
  };
  const asItems = (r) => { let it = r.items; if (typeof it === 'string') { try { it = JSON.parse(it); } catch (e) { it = []; } } return Array.isArray(it) ? it : []; };
  const create = {};
  const move = {};
  const taskLines = [];
  const other = [];
  const seen = {};
  const addOther = (l) => { const t = String(l).trim(); if (t && !seen[t]) { seen[t] = 1; other.push('- ' + t); } };
  list.forEach((r) => {
    const items = asItems(r);
    if (r.action_type === 'create_calendar_event') {
      let ok = false;
      items.forEach((it) => { const a = toWib(it.start); const b = toWib(it.end); if (it && it.summary && a) { ok = true; const k = a.date; (create[k] = create[k] || { w: a, rows: [] }).rows.push({ ms: a.ms, line: '• ' + a.t + (b ? '–' + b.t : '') + ' ' + String(it.summary).trim() }); } });
      if (!ok) String(r.label || '').split('; ').forEach(addOther);
    } else if (r.action_type === 'update_calendar_event') {
      let ok = false;
      items.forEach((it) => {
        const c = it && it.change; if (!c || !c.summary) return;
        const o = toWib(c.old && c.old.start); const oe = toWib(c.old && c.old.end);
        if (!o || !oe) return;
        ok = true;
        const k = o.date;
        const g = (move[k] = move[k] || { w: o, rows: [] });
        if (c.action === 'delete') g.rows.push({ ms: o.ms, line: '• Hapus ' + c.summary + ' (' + o.t + '–' + oe.t + ')' });
        else { const n = toWib(c.new && c.new.start); const ne = toWib(c.new && c.new.end); if (n && ne) g.rows.push({ ms: o.ms, line: '• ' + c.summary + ': ' + o.t + '–' + oe.t + ' jadi ' + (n.date === o.date ? '' : DAYS[n.dow] + ', ' + n.day + ' ' + MONS[n.mon] + ' ') + n.t + '–' + ne.t }); }
      });
      if (!ok) String(r.label || '').split('; ').forEach(addOther);
    } else if (r.action_type === 'create_task' || r.action_type === 'update_task_batch' || r.action_type === 'update_task_single') {
      String(r.label || '').split('; ').forEach((l) => { const t = l.trim(); if (t && !seen[t]) { seen[t] = 1; taskLines.push('• ' + t); } });
    } else {
      String(r.label || '').split('; ').forEach(addOther);
    }
  });
  const parts = [];
  Object.keys(create).sort().forEach((k) => { const g = create[k]; g.rows.sort((x, y) => x.ms - y.ms); parts.push('Aku jadwalkan ' + dayLbl(g.w) + ':\n' + g.rows.map((x) => x.line).join('\n')); });
  Object.keys(move).sort().forEach((k) => { const g = move[k]; g.rows.sort((x, y) => x.ms - y.ms); parts.push('Aku ubah kalender ' + dayLbl(g.w) + ':\n' + g.rows.map((x) => x.line).join('\n')); });
  if (taskLines.length) parts.push('Aku ubah daftar tugas:\n' + taskLines.join('\n'));
  if (other.length) parts.push((other.length > 1 ? 'Ada ' + other.length + ' perubahan yang menunggu konfirmasi kamu:' : 'Ini menunggu konfirmasi kamu:') + '\n' + other.join('\n'));
  const onlyCreate = Object.keys(move).length === 0 && !taskLines.length && !other.length;
  const tail = onlyCreate ? 'Balas ya untuk memasukkan ke kalender, atau batal.' : 'Balas ya untuk menjalankan, atau batal. Belum ada yang diubah.';
  return { output: parts.join('\n\n') + '\n\n' + tail, preview_by_system: true, model_output: modelOut };
}
// NODE-END
module.exports = { composePreview };
