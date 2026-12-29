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

  // Kartu Keuangan di Home (app-v0.4.1).
  static const homeNet = 'Selisih bulan ini';
  static const homePortfolio = 'Portofolio';
  static const homeFailed = 'Belum bisa dimuat';
  static const homeEmpty = 'Belum ada catatan bulan ini';
  static const homeOpen = 'Buka Finance';
  // V6 (app-v0.4.2): mini-batang di kartu Home.
  static const flowIn = 'Masuk';
  static const flowOut = 'Keluar';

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
  static const valueNow = 'Nilai';
  static const valueUnavailable = 'Nilai belum tersedia';
  static const unrealized = 'Belum terealisasi';
  static const realized = 'Terealisasi';
  static const costActive = 'Modal';
  static const dividends = 'Dividen';
  static const totalReturn = 'Hasil';
  static const stocks = 'Saham';
  static const crypto = 'Kripto';
  static const priceMissing = 'Harga belum ada';
  static const positionsPartial = 'Sebagian posisi belum ada harga';
  static const positionsPartialDetail =
      'Nilai yang ditampilkan hanya mencakup posisi yang dapat dinilai.';
  static const priceStale = 'Harga belum diperbarui';
  static const priceTime = 'Harga per';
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
  static const fxUnavailable = 'Kurs belum tersedia.';
  static const avgBuy = 'Rata-rata';
  static const priceNow = 'Harga';
  static const lotsLeft = 'Lot';
  static const coinsLeft = 'Koin';
  static const profitLoss = 'Hasil';
  // V4 (app-v0.4.2).
  static const scaleNote =
      'Panjang batang memakai skala yang sama dalam halaman ini.';
  static const resultUnavailable = 'Hasil belum tersedia';
  // V3 (app-v0.4.2): legenda donat Saham/Kripto.
  static const allocation = 'Saham dan Kripto';
  // Semantik pembaca layar untuk tanda (makna tidak hanya dari warna).
  static const plus = 'plus';
  static const minus = 'minus';
  static const discussInChat = 'Bahas di Chat';
  static const perShare = 'Per lembar';
  static const total = 'Total';
  static const totalTab = 'Total';

  // Pager S08b (aksesibilitas).
  static const nextCard = 'Halaman berikutnya';
  static const previousCard = 'Halaman sebelumnya';
  static String cardOf(String title, int n, int total) =>
      '$title, halaman $n dari $total';
  static String openCard(String title) => 'Buka $title';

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
