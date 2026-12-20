const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// `4 Mar 2027` (waktu lokal). Tanpa paket intl.
String formatDate(DateTime t) {
  final l = t.toLocal();
  return '${l.day} ${_months[l.month - 1]} ${l.year}';
}

/// `4 Mar` (waktu lokal, tanpa tahun) untuk keterangan ringkas.
String formatDateShort(DateTime t) {
  final l = t.toLocal();
  return '${l.day} ${_months[l.month - 1]}';
}

/// `15 menit` / `30 detik` untuk pesan Retry-After.
String formatWait(Duration d) {
  if (d.inMinutes >= 1) return '${(d.inSeconds / 60).ceil()} menit';
  return '${d.inSeconds} detik';
}
