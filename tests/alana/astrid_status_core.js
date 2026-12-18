// HYERA Core v0.4.0 Astrid Fase 2 — status proyek berbasis bukti (Bagian D). Fungsi murni: buildStatus(i).
// Sumber: tag Git (GitHub, hanya baca) dan docs/status.md. Setiap kalimat membawa rujukan; sumber tak terbaca = "tidak diketahui".
// Sumber yang sama disalin ke Code node "Hyera Tool - Astrid Project Status".
// Aturan: tanpa kurung kurawal ganda, tanpa backslash di regex.
// >>> NODE-START
const FAMILIES = [
  { key: 'core', label: 'Core', re: /^v[0-9]+[.][0-9]+[.][0-9]+$/, section: 'Core' },
  { key: 'gateway', label: 'Gateway', re: /^gateway-v[0-9]+[.][0-9]+[.][0-9]+$/, section: 'Gateway' },
  { key: 'app', label: 'App', re: /^app-v[0-9]+[.][0-9]+[.][0-9]+$/, section: 'App' },
  { key: 'desain', label: 'Desain App', re: /^app-design-v[0-9]+[.][0-9]+$/, section: 'Desain App' }
];
const NOT_KNOWN = 'tidak diketahui';
const asArr = (v) => {
  if (typeof v === 'string') { try { return JSON.parse(v); } catch (e) { return []; } }
  return Array.isArray(v) ? v : [];
};
const sv = (name) => {
  const m = /([0-9]+)[.]([0-9]+)(?:[.]([0-9]+))?$/.exec(name);
  return m ? [Number(m[1]), Number(m[2]), Number(m[3] || 0)] : [0, 0, 0];
};
const cmpV = (a, b) => {
  const x = sv(a);
  const y = sv(b);
  return (x[0] - y[0]) || (x[1] - y[1]) || (x[2] - y[2]);
};
const ARROW = String.fromCharCode(0x2192);
const stripLinks = (s) => {
  let t = String(s || '');
  let guard = 0;
  while (guard < 50) {
    guard += 1;
    const a = t.indexOf('[');
    if (a < 0) break;
    const b = t.indexOf(']', a);
    if (b < 0 || t.charAt(b + 1) !== '(') break;
    const c = t.indexOf(')', b);
    if (c < 0) break;
    t = t.slice(0, a) + t.slice(a + 1, b) + t.slice(c + 1);
  }
  return t;
};
const cell = (s) => stripLinks(s).split('`').join('').split(ARROW).join('->').trim();
const statusKey = (s) => {
  const m = /^(RELEASED|VERIFIED|ARCHIVED|SEDANG BERJALAN)/.exec(String(s || '').trim());
  return m ? m[1] : String(s || '').trim().slice(0, 30);
};

function parseStatusMd(text) {
  const out = { sections: {}, running: [], matrix: [], updated: '' };
  let sec = '';
  String(text || '').split(String.fromCharCode(10)).forEach((line) => {
    const h = /^##+ +(.+)$/.exec(line.trim());
    if (h) {
      const title = h[1].trim();
      if (/^Sedang berjalan/.test(title)) sec = 'running';
      else if (/^Core/.test(title)) sec = 'Core';
      else if (/^Gateway/.test(title)) sec = 'Gateway';
      else if (/^App /.test(title) || /^App$/.test(title)) sec = 'App';
      else if (/^Desain App/.test(title)) sec = 'Desain App';
      else if (/^Matrix/.test(title)) sec = 'matrix';
      else sec = '';
      return;
    }
    if (line.trim().indexOf('|') !== 0) return;
    const cells = line.trim().split('|').slice(1, -1).map((c) => c.trim());
    if (cells.length < 3 || /^:?-+:?$/.test(cells[0]) || cells[0] === 'Versi' || cells[0] === 'Komponen' || cells[0] === 'Atribut' || (sec === 'matrix' && cells[0] === 'App')) return;
    if (sec === 'running') out.running.push({ komponen: cell(cells[0]), versi: cell(cells[1]), status: cell(cells[2]) });
    else if (sec === 'matrix') out.matrix.push({ app: cell(cells[0]), build: cell(cells[1]), gateway: cell(cells[2]), core: cell(cells[3]), bukti: cell(cells[cells.length - 1]) });
    else if (sec) {
      const tagCell = cell(cells[3] || '');
      const tm = /^([^ ]+) *-> *([0-9a-f]{7,40})$/.exec(tagCell);
      (out.sections[sec] = out.sections[sec] || []).push({ versi: cell(cells[0]), isi: cell(cells[1]), status: cell(cells[2]), statusKey: statusKey(cell(cells[2])), tag: tm ? tm[1] : '', commit: tm ? tm[2] : '', tanggal: cell(cells[4] || '') });
    }
  });
  return out;
}

function buildStatus(i) {
  const tagSrc = i.tags && (i.tags.status === 'ok' || i.tags.status === 'partial') ? i.tags : null;
  const mdSrc = i.statusMd && i.statusMd.status === 'ok' && String(i.statusMd.text || '').trim() ? i.statusMd : null;
  const tags = tagSrc ? asArr(tagSrc.list).map((t) => ({ name: String(t.name || ''), sha: String((t.commit && t.commit.sha) || t.sha || '') })) : [];
  const md = mdSrc ? parseStatusMd(mdSrc.text) : null;
  const fakta = [];
  const mismatch = [];
  const unknown = [];
  const add = (topik, teks) => fakta.push({ topik: topik, teks: teks });
  const short = (s) => String(s || '').slice(0, 7);

  FAMILIES.forEach((f) => {
    const mine = tags.filter((t) => f.re.test(t.name)).sort((a, b) => cmpV(a.name, b.name));
    const last = mine.length ? mine[mine.length - 1] : null;
    const rows = md ? (md.sections[f.section] || []) : [];
    if (!tagSrc) {
      unknown.push(f.key);
      add(f.key, 'Tag ' + f.label + ' terakhir: ' + NOT_KNOWN + ' (daftar tag GitHub tidak terbaca).');
    } else if (!last) {
      add(f.key, 'Belum ada tag ' + f.label + ' (daftar tag GitHub terbaca, tidak ada yang cocok).');
    } else {
      const row = rows.find((r) => r.tag === last.name);
      add(f.key, 'Tag ' + f.label + ' terakhir: ' + last.name + ' -> ' + short(last.sha) + ' (tag GitHub)' + (row ? '; status ' + row.statusKey + (row.tanggal ? ', tanggal ' + row.tanggal : '') + ' (status.md baris ' + f.label + ' ' + row.versi + ')' : '') + '.');
    }
    if (md && tagSrc) {
      rows.forEach((r) => {
        if (r.statusKey !== 'RELEASED' || !r.tag) return;
        const t = mine.find((x) => x.name === r.tag);
        if (!t) mismatch.push('status.md baris ' + f.label + ' ' + r.versi + ' menyatakan RELEASED dengan tag ' + r.tag + ', tetapi tag itu tidak ada di GitHub.');
        else if (r.commit && t.sha.indexOf(r.commit) !== 0 && r.commit.indexOf(t.sha.slice(0, r.commit.length)) !== 0) mismatch.push('status.md baris ' + f.label + ' ' + r.versi + ' menyebut commit ' + short(r.commit) + ', tag GitHub ' + r.tag + ' menunjuk ' + short(t.sha) + '.');
      });
      mine.forEach((t) => {
        if (!rows.some((r) => r.tag === t.name && r.statusKey === 'RELEASED')) mismatch.push('Tag ' + t.name + ' ada di GitHub, tetapi status.md tidak mencatatnya sebagai RELEASED.');
      });
    }
    if (md) {
      rows.filter((r) => r.statusKey === 'VERIFIED' && !r.tag).forEach((r) => {
        add(f.key, f.label + ' ' + r.versi + ': VERIFIED tanpa tag (status.md baris ' + f.label + ').');
      });
    } else {
      unknown.push(f.key + '_status');
      add(f.key, 'Status rilis ' + f.label + ' menurut status.md: ' + NOT_KNOWN + ' (status.md tidak terbaca).');
    }
  });

  if (md) {
    md.running.forEach((r) => {
      const ket = r.status.length > 160 ? r.status.slice(0, 160) + '...' : r.status;
      const v = r.versi.length > 1 ? ' ' + r.versi : '';
      add('berjalan', 'Sedang berjalan: ' + r.komponen + v + ' - ' + ket + ' (status.md bagian Sedang berjalan).');
    });
    const apps = tags.filter((t) => FAMILIES[2].re.test(t.name)).sort((a, b) => cmpV(a.name, b.name));
    const lastApp = apps.length ? apps[apps.length - 1].name : '';
    const mrow = md.matrix.find((m) => m.app === lastApp);
    if (mrow) add('matrix', 'Kombinasi teruji terbaru: ' + mrow.app + ' (build ' + mrow.build + ') dengan ' + mrow.gateway + ' dan Core ' + mrow.core + ' (status.md matriks kompatibilitas).');
    else if (lastApp) add('matrix', 'Matriks kompatibilitas tidak memuat baris untuk ' + lastApp + ' (status.md).');
    const appRow = (md.sections.App || []).find((r) => r.tag === lastApp);
    if (appRow && appRow.tanggal) add('matrix', 'Tanggal ' + lastApp + ': ' + appRow.tanggal + ' (status.md baris App).');
  } else {
    unknown.push('berjalan');
    add('berjalan', 'Pekerjaan yang sedang berjalan: ' + NOT_KNOWN + ' (status.md tidak terbaca).');
  }

  if (tagSrc && md) {
    if (mismatch.length) mismatch.forEach((m) => add('ketidaksesuaian', m));
    else add('ketidaksesuaian', 'Tidak ada ketidaksesuaian antara tag GitHub dan status.md RELEASED.');
  } else {
    add('ketidaksesuaian', 'Kecocokan tag dan status.md: ' + NOT_KNOWN + ' (salah satu sumber tidak terbaca).');
  }
  add('workflow_live', 'Versi workflow n8n yang sedang live: ' + NOT_KNOWN + '; pembacaan langsung belum tersedia.');

  const rilis = [];
  if (md) FAMILIES.forEach((f) => (md.sections[f.section] || []).forEach((r) => { if (r.tag) rilis.push(r.tag + ' -> ' + short(r.commit) + ' ' + r.statusKey + ' ' + r.tanggal); }));
  const status = tagSrc && md ? 'ok' : (tagSrc || md ? 'partial' : 'error');
  return {
    ok: true,
    status: status,
    sumber: { tag_github: tagSrc ? 'terbaca' : 'tidak terbaca', status_md: md ? 'terbaca' : 'tidak terbaca' },
    jumlah_tag: tags.length,
    ketidaksesuaian: mismatch,
    tidak_diketahui: unknown,
    rilis_menurut_status_md: rilis,
    fakta: fakta
  };
}
// <<< NODE-END

if (typeof module !== 'undefined') module.exports = { buildStatus: buildStatus, parseStatusMd: parseStatusMd };
