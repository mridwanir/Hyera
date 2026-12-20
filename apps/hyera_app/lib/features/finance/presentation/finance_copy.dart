/// Microcopy Finance (finance-portfolio-extension.md §8 dan §12).
abstract final class FinanceCopy {
  static const title = 'Finance';
  static const notActiveTitle = 'Finance belum aktif';
  static const notActiveBody =
      'Pemasukan, pengeluaran, dan transaksi akan tampil di sini setelah '
      'Finance diaktifkan.';

  // Privasi.
  static const show = 'Tampilkan angka';
  static const hide = 'Sembunyikan angka';
  static const hiddenValue = 'Nilai disembunyikan';
  static const hiddenHint =
      'Angka disembunyikan dan kembali tersembunyi saat App ke latar belakang.';

  // S08.
  static const summary = 'Ringkasan';
  static const income = 'Pemasukan';
  static const expense = 'Pengeluaran';
  static const net = 'Selisih';
  static const byCategory = 'Per kategori';
  static const transactions = 'Transaksi';
  static const unavailable = 'Belum tersedia';
  static const noTransactions = 'Belum ada transaksi di periode ini.';
  static const noSummary = 'Belum ada catatan di periode ini.';
  static const logViaChat = 'Catat lewat Chat';
  static const logViaChatHint =
      'Mencatat atau mengubah data tetap lewat Chat. Layar ini hanya membaca.';

  // Keadaan.
  static const partialTitle = 'Sebagian data belum tersedia.';
  static const partialBody = 'Data yang tersedia tetap ditampilkan.';
  static const retry = 'Coba lagi';
  static const summaryFailed = 'Ringkasan belum dapat dimuat';
  static const transactionsFailed = 'Transaksi belum dapat dimuat';
  static const portfolioFailed = 'Portofolio belum dapat dimuat';
  static const loading = 'Memuat…';

  // Muat ulang (A2).
  static const refreshing = 'Memperbarui data…';
  static const refreshUpdated = 'Data telah diperbarui.';
  static const refreshCached = 'Data sudah tersedia.';
  static const refreshLoaded = 'Data berhasil dimuat.';
  static const refreshRateLimited = 'Coba lagi sebentar lagi.';
  static const refreshFailed = 'Data belum dapat diperbarui.';

  // Paging transaksi (A3).
  static const loadMore = 'Muat lainnya';
  static const loadingMore = 'Memuat transaksi lainnya…';
  static const moreFailed = 'Transaksi lainnya belum dapat dimuat.';
  static const allShown = 'Semua transaksi telah ditampilkan.';
  static const staleReloading = 'Data transaksi berubah. Memuat ulang daftar…';
  static const staleReloaded = 'Daftar transaksi telah diperbarui.';
  static const staleFailed = 'Daftar transaksi belum dapat diperbarui.';

  // Portofolio.
  static const portfolio = 'Portofolio';
  static const portfolioDetail = 'Detail portofolio';
  static const viewDetail = 'Lihat detail';
  static const valueNow = 'Nilai sekarang';
  static const valueUnavailable = 'Nilai belum tersedia';
  static const unrealized = 'Belum terealisasi';
  static const realized = 'Terealisasi';
  static const costActive = 'Modal aktif';
  static const dividends = 'Dividen';
  static const totalReturn = 'Total hasil';
  static const stocks = 'Saham';
  static const crypto = 'Kripto';
  static const priceMissing = 'Harga belum ada';
  static const positionValueMissing = 'Nilai dan hasil posisi belum tersedia.';
  static const positionsPartial = 'Sebagian posisi belum dapat dinilai.';
  static const positionsPartialDetail =
      'Nilai yang ditampilkan hanya mencakup posisi yang dapat dinilai.';
  static const priceStale = 'Harga belum diperbarui';
  static const priceTime = 'Harga terakhir diperbarui';
  static const priceTimeUnknown = 'Waktu harga belum diketahui';
  static const allHistory = 'Seluruh riwayat';
  static const noPortfolio = 'Belum ada data portofolio';
  static const noStocks = 'Belum ada posisi saham';
  static const noCrypto = 'Belum ada posisi kripto';
  static const noDividends = 'Belum ada catatan dividen';
  static const noRealized = 'Belum ada hasil terealisasi';
  static const stocksFailed = 'Data saham belum dapat dimuat.';
  static const cryptoFailed = 'Data kripto belum dapat dimuat.';
  static const dividendsFailed = 'Data dividen belum dapat dimuat.';
  static const realizedFailed = 'Data hasil terealisasi belum dapat dimuat.';
  static const listTruncated = 'Daftar tidak lengkap.';
  static const fx = 'Kurs USD/IDR';
  static const fxHelp = 'Kurs yang digunakan dalam valuasi server.';
  static const fxUnavailable = 'Kurs belum tersedia.';
  static const avgBuy = 'Rata-rata beli';
  static const priceNow = 'Harga sekarang';
  static const lotsLeft = 'Sisa lot';
  static const coinsLeft = 'Sisa koin';
  static const profitLoss = 'Untung/rugi';
  static const profit = 'Untung';
  static const loss = 'Rugi';
  static const noProfitLoss = 'Tidak ada untung/rugi';
  static const discussInChat = 'Bahas di Chat';
  static const perShare = 'Per lembar';
  static const total = 'Total';

  // Detail transaksi (S08a).
  static const transactionDetail = 'Detail transaksi';
  static const incomeType = 'Pemasukan';
  static const expenseType = 'Pengeluaran';
  static const category = 'Kategori';
  static const account = 'Akun';
  static const description = 'Keterangan';
  static const date = 'Tanggal';
  static const amount = 'Jumlah';
  static const type = 'Jenis';
  static const transactionNotFound = 'Transaksi tidak ditemukan.';
  static const transactionFailed = 'Detail transaksi belum dapat dimuat.';
}
