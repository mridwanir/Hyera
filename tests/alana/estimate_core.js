// HYERA Core v0.4.0 F-ALANA-79 — inti estimate_write: rencana penulisan estimasi per task Google.
// JavaScript murni (tanpa require di blok node) supaya bisa disalin ke Code node n8n. Tanpa kurung kurawal ganda.
// >>> NODE-START
const EST_MIN = 1;
const EST_MAX = 480;
const EST_MAX_TASKS = 10;
const EST_UNDO_HINT = 'Ketik "batal estimasi" untuk membatalkan.';

function estParseRefs(raw) {
  const seen = {};
  const out = [];
  String(raw === undefined || raw === null ? '' : raw).split(/[\n,;|]+/).forEach((x) => {
    const r = x.trim();
    if (r && r.length <= 200 && !seen[r]) { seen[r] = true; out.push(r); }
  });
  return out;
}

function estParseMinutes(raw) {
  const s = String(raw === undefined || raw === null ? '' : raw).trim().replace(',', '.');
  if (!/^[0-9]+(\.[0-9]+)?$/.test(s)) return null;
  const v = Math.round(Number(s));
  return v >= EST_MIN && v <= EST_MAX ? v : null;
}

function estSplitTotal(total, n) {
  let base = Math.round(total / n / 5) * 5;
  let last = total - base * (n - 1);
  if (base < 5 || last < 1) {
    base = Math.floor(total / n);
    last = total - base * (n - 1);
  }
  const out = [];
  for (let k = 0; k < n - 1; k += 1) out.push(base);
  out.push(last);
  return out;
}

function estFmt(m) {
  if (m >= 60 && m % 60 === 0) return (m / 60) + ' jam';
  if (m > 60) return Math.floor(m / 60) + ' j ' + (m % 60) + ' mnt';
  return m + ' menit';
}

// input: { action: 'set'|'cancel'|'', task_refs, minutes, mode: 'each'|'total'|'', tasks: [{id,title}] | null (null = daftar gagal dimuat) }
// output: { status, mode_sql: 'write'|'cancel'|'none', rows: [{task_ref,title,minutes}], text }
function planEstimate(input) {
  const i = input || {};
  const action = String(i.action || '').trim().toLowerCase();
  const none = (status, text) => ({ status: status, mode_sql: 'none', rows: [], text: text });
  if (action === 'cancel' || action === 'batal') return { status: 'cancel', mode_sql: 'cancel', rows: [], text: '' };
  const refs = estParseRefs(i.task_refs);
  if (!refs.length) return none('invalid', 'Tugas yang dimaksud belum jelas, jadi tidak ada estimasi yang disimpan. Sebutkan tugasnya (atau nomornya dari daftar terakhir).');
  if (refs.length > EST_MAX_TASKS) return none('invalid', 'Terlalu banyak tugas sekaligus (maksimal ' + EST_MAX_TASKS + '). Tidak ada estimasi yang disimpan.');
  const minutes = estParseMinutes(i.minutes);
  if (minutes === null) return none('invalid', 'Estimasi harus berupa angka menit antara ' + EST_MIN + ' dan ' + EST_MAX + '. Tidak ada estimasi yang disimpan.');
  if (!Array.isArray(i.tasks)) return none('source_error', 'Daftar tugas belum berhasil dimuat, jadi saya tidak bisa memastikan tugasnya. Tidak ada estimasi yang disimpan; coba lagi sebentar.');
  const byId = {};
  i.tasks.forEach((t) => { if (t && t.id) byId[t.id] = String(t.title || '(tanpa judul)'); });
  const unknown = refs.filter((r) => byId[r] === undefined);
  if (unknown.length) return none('not_found', 'Ada tugas yang tidak ditemukan di daftar tugas aktif (mungkin sudah selesai), jadi tidak ada estimasi yang disimpan.');
  const mode = String(i.mode || '').trim().toLowerCase();
  const titles = refs.map((r) => byId[r]);
  if (refs.length > 1 && mode !== 'each' && mode !== 'total') {
    return { status: 'needs_clarification', mode_sql: 'none', rows: [], text: 'Estimasi ' + estFmt(minutes) + ' itu untuk masing-masing tugas atau total untuk semuanya?\n' + titles.map((x) => '- ' + x).join('\n') + '\nBelum ada yang disimpan.' };
  }
  let mins;
  if (refs.length === 1 || mode === 'each') mins = refs.map(() => minutes);
  else mins = estSplitTotal(minutes, refs.length);
  if (mins.some((m) => m < EST_MIN || m > EST_MAX)) return none('invalid', 'Hasil pembagian di luar batas ' + EST_MIN + '-' + EST_MAX + ' menit per tugas. Tidak ada estimasi yang disimpan.');
  const rows = refs.map((r, k) => ({ task_ref: r, title: titles[k], minutes: mins[k] }));
  const head = refs.length > 1 && mode === 'total' ? 'Estimasi total ' + estFmt(minutes) + ' saya bagi ke ' + refs.length + ' tugas:' : (refs.length > 1 ? 'Estimasi masing-masing ' + estFmt(minutes) + ':' : 'Estimasi tersimpan:');
  return { status: 'write', mode_sql: 'write', rows: rows, text: head + '\n' + rows.map((r) => '- ' + r.title + ': ' + estFmt(r.minutes)).join('\n') + '\nEstimasi ini dipakai untuk rencana dan saran blok waktu. ' + EST_UNDO_HINT };
}

// hasil SQL pembatalan -> teks. res: { deleted: [task_ref], restored: [{task_ref, minutes}] }; titleOf: id -> judul
function estCancelText(res, titleOf) {
  const r = res || {};
  const del = Array.isArray(r.deleted) ? r.deleted : [];
  const rev = Array.isArray(r.restored) ? r.restored : [];
  if (!del.length && !rev.length) return 'Tidak ada penulisan estimasi baru yang bisa dibatalkan (hanya yang ditulis dalam 2 jam terakhir).';
  const nm = (id) => (titleOf && titleOf[id]) || 'tugas';
  const lines = del.map((id) => '- ' + nm(id) + ': estimasi dihapus').concat(rev.map((x) => '- ' + nm(x.task_ref) + ': dikembalikan ke ' + estFmt(x.minutes)));
  return 'Estimasi terakhir dibatalkan:\n' + lines.join('\n');
}
// <<< NODE-END

module.exports = { planEstimate, estCancelText, estParseRefs, estParseMinutes, estSplitTotal, estFmt };
