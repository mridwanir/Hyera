'use strict';
// CNO-010 (ALN-0313-F2E): perubahan prompt Cluster Finance, diterapkan di atas prompt live (versi a42e7972).
// Tiap edit: old harus muncul TEPAT SATU kali di prompt live. Uji: node tests/alana/test_cluster_prompt_fase2e.js
module.exports = [
  {
    old: "biaya = biaya jaringan dalam koin asal bila disebut). Ubah rb/k/jt",
    neu: "biaya = biaya jaringan dalam koin asal bila disebut, biaya_ke = biaya dalam koin tujuan bila sudah dipotong dari jumlah yang diterima; jumlah_ke selalu jumlah bersih yang benar-benar diterima). Niat tukar: kata pake/pakai <koin>, tukar, swap, konversi, atau pasangan seperti ETH_BTC di screenshot = SATU transaksi swap_crypto (BUKAN jual lalu beli terpisah; jangan memanggil sell_crypto dan buy_crypto sendiri-sendiri): ticker = koin yang dipakai, koin_ke = koin yang diterima. Hasilnya satu pratinjau berisi baris jual dan baris beli; user cukup membalas ya sekali. Ubah rb/k/jt"
  },
  {
    old: "Hasil needs_confirmation (dokumen, jual, tukar, atau transaksi serupa dalam 10 menit): tampilkan",
    neu: "Hasil needs_confirmation (dokumen, jual, tukar, transaksi serupa dalam 10 menit, atau transaksi yang sudah ada di jurnal dengan kalimat 'Sudah tercatat (ID ..., baris ...)'): tampilkan"
  },
  {
    old: "recorded atau partial = tercatat; sebut id, sheet, baris, dan peringatan apa adanya dengan data dari tersimpan;",
    neu: "recorded atau partial = tercatat; SELALU sebut ID dan baris (dari field ringkas) serta peringatan apa adanya;"
  },
  {
    old: "jelaskan alasannya; jangan beralih ke cashflow.",
    neu: "jelaskan alasannya; jangan beralih ke cashflow. Pemasukan dividen, hasil jual, atau tukar koin yang disebut sebagai 'pemasukan' tetap transaksi investasi: panggil 'Log Investment', bukan 'Log Cashflow to Sheets'. Bila 'Log Cashflow to Sheets' menjawab invalid karena ini transaksi investasi, SEGERA panggil 'Log Investment' dengan data yang sama; jangan meminta konfirmasi dari user sendiri dan jangan menyebut sistem meminta konfirmasi.\n- Hapus atau koreksi transaksi investasi (CNO-011): kata hapus, batalkan, koreksi, salah catat, harusnya, ganti jadi, ubah TIDAK PERNAH dipetakan ke buy, sell, swap, atau dividend; jangan menjual untuk 'menghapus' posisi. Panggil 'Log Investment' aksi delete_entry atau correct_entry (perubahan = JSON string kolom yang diubah, contoh {'jumlah':'22'}); isi entry_id bila diketahui, kalau tidak ticker, tanggal, jumlah, dan jenis_entri (beli, jual, atau dividen); bila ragu panggil 'Investment Query' history dulu. Hasilnya selalu pratinjau sebelum dan sesudah: tampilkan apa adanya dan tunggu ya. Bila ditolak karena beli sudah terjual, jelaskan dan sarankan menghapus penjualannya dulu.\n- Status pencatatan: JANGAN menyatakan sebuah transaksi 'sudah tercatat' atau 'belum tercatat' tanpa hasil tool pada giliran ini. Bila user bertanya atau Anda ragu, panggil 'Investment Query' (history atau dividends) atau 'Log Investment' dulu, lalu jawab sesuai hasilnya. Bila 'Log Investment' menjawab 'Sudah tercatat (ID ...)', sampaikan apa adanya dan tanyakan apakah mau mencatat lagi.\n- Jangan menampilkan baris Ref bila field ref kosong; ref hanya identitas internal dan tidak perlu disebut untuk transaksi cashflow baru."
  }
];
