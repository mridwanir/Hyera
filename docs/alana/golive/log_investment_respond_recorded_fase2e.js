const d = $('Decide').first().json;
const vr = $('Verify Rows').first().json;
const warn = (vr.warn || []).length > 0;
const notes = (d.plan && d.plan.notes ? d.plan.notes : []).concat(vr.warn || []);
// F-ALANA-105: baris Jual memuat ID_Beli (rujukan lot) DAN ID_Jual; ID baris itu sendiri didahulukan.
const idKey = function (b) { return b.ID_Jual || b.ID_Dividen || b.ID_Beli || ''; };
const verb = d.aksi === 'delete_entry' ? 'Dihapus: ' : d.aksi === 'correct_entry' ? 'Dikoreksi: ' : 'Tercatat: ';
const ringkas = (vr.baris || []).map(function (b) { return idKey(b) + ' di sheet ' + b.sheet + ' baris ' + b.baris_ke; }).join('; ');
const head = d.aksi === 'delete_entry' ? 'Baris jurnal dihapus (kolom input dikosongkan). ' : d.aksi === 'correct_entry' ? 'Baris jurnal dikoreksi. ' : 'Transaksi tercatat di sheet. ';
return [{ json: { status: warn ? 'partial' : 'recorded', aksi: d.aksi, ringkas: verb + ringkas, pesan: (d.route === 'recovered' ? 'Transaksi ternyata sudah tertulis di percobaan sebelumnya dan kini terverifikasi. ' : head) + (warn ? 'Ada peringatan; sampaikan apa adanya. ' : '') + 'Sebut ID dan baris dari field ringkas: ' + verb + ringkas + '. ' + notes.join(' '), tersimpan: vr.baris, ref: d.action_id } }];
