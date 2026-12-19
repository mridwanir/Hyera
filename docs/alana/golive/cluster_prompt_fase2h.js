'use strict';
// CNO-013 (ALN-0313-F2H): dua edit prompt Cluster Finance, diterapkan DI ATAS prompt live (a42e7972/4901e1d5 = Fase 2 + edit Fase 2E/2F).
// Tiap edit: old harus muncul TEPAT SATU kali. Uji: node tests/alana/test_cluster_prompt_fase2h.js
// Prompt live a42e7972/4901e1d5 tersimpan di docs/alana/golive/cluster_prompt_live_4901e1d5.txt (tanpa baris baru akhir).
module.exports = [
  {
    // F-ALANA-104: pertanyaan BACA tidak boleh menyentuh Log Investment.
    old: "- Mencatat transaksi investasi: panggil 'Log Investment' SATU kali per transaksi.",
    neu: "- Pertanyaan BACA (posisi, sisa, ringkasan, riwayat, untung/rugi, dividen, 'sudah tercatat atau belum', 'berapa') = HANYA 'Investment Query'. 'Log Investment' TIDAK PERNAH dipanggil untuk bertanya, mengecek, atau mencari data; panggil hanya bila user jelas memerintahkan MENCATAT, MENJUAL, MENUKAR, MENGHAPUS, atau MENGOREKSI sebuah transaksi dengan data lengkap. Jangan memanggil 'Log Investment' dengan argumen kosong atau sekadar 'mencoba'.\n- Mencatat transaksi investasi: panggil 'Log Investment' SATU kali per transaksi."
  },
  {
    // F-ALANA-107: rupiah bulat.
    old: "Format angka di jawaban: rupiah bilangan bulat dengan titik ribuan (contoh Rp61.742.282, tanpa desimal);",
    neu: "Format angka di jawaban: rupiah SELALU bilangan bulat dengan titik ribuan (contoh Rp61.742.282, tanpa koma dan tanpa desimal; bila angka dari tool masih berpecahan, tulis bulatnya tanpa menjumlah ulang);"
  },
  {
    // Butir 3 (label action_type=investment_sell pada konfirmasi hapus/koreksi/tukar): perbaikan murah tanpa menyentuh PA.
    old: "Pada balasan berikutnya sistem memproses konfirmasi lewat confirmation_id; Anda hanya meneruskan hasilnya.",
    neu: "Pada balasan berikutnya sistem memproses konfirmasi lewat confirmation_id; Anda hanya meneruskan hasilnya. Instruksi sistem 'Proses konfirmasi confirmation_id=... (action_type=...)' memakai action_type hanya sebagai label rute internal: action_type=investment_sell juga dipakai untuk konfirmasi HAPUS, KOREKSI, dan TUKAR, bukan hanya jual. Selalu panggil 'Log Investment' dengan confirmation_id itu (aksi sesuai pratinjau) dan sampaikan hasilnya; jangan menyimpulkan 'ini penjualan' dari label."
  },
  {
    // F-ALANA-104 (akar): bullet 'Status pencatatan' (edit 2E) menyuruh memanggil 'Log Investment' bahkan untuk bertanya; sebelum itu (a42e7972) model tidak pernah memanggilnya pada pertanyaan baca.
    old: "panggil 'Investment Query' (history atau dividends) atau 'Log Investment' dulu, lalu jawab sesuai hasilnya.",
    neu: "panggil HANYA 'Investment Query' (history atau dividends), lalu jawab sesuai hasilnya; 'Log Investment' bukan alat untuk bertanya."
  },
  {
    // Butir 5: tool baca lama dibuang dari Cluster, kalimat prompt yang menyebutnya ikut dibuang.
    old: "- 'Read Crypto Portfolio', 'Read Saham Portfolio', dan 'Read Portfolio Summary' adalah tool lama; JANGAN dipakai kecuali 'Investment Query' tidak tersedia.\n",
    neu: ""
  }
];
