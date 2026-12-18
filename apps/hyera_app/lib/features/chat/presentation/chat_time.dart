/// Jam bubble W1: `HH.mm` waktu lokal HP (mis. "09.05").
String formatClock(DateTime time) {
  final t = time.toLocal();
  return '${t.hour.toString().padLeft(2, '0')}.'
      '${t.minute.toString().padLeft(2, '0')}';
}

/// Label semantik jam: "pukul 09.05".
String clockSemantics(DateTime time) => 'pukul ${formatClock(time)}';

const _weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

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

/// Hari kalender (tanpa jam) di zona waktu HP.
DateTime dayOf(DateTime time) {
  final t = time.toLocal();
  return DateTime(t.year, t.month, t.day);
}

/// Dua waktu jatuh di hari kalender yang sama (zona waktu HP).
bool sameDay(DateTime a, DateTime b) => dayOf(a) == dayOf(b);

/// Pemisah hari W2: "Hari ini", "Kemarin", nama hari untuk 2–6 hari lalu,
/// selain itu "14 Des 2026" (tahun ditulis bila beda dari tahun berjalan).
String dayLabel(DateTime time, DateTime now) {
  final day = dayOf(time);
  final today = dayOf(now);
  // Selisih hari kalender; DateTime lokal dengan pergeseran DST dibulatkan.
  final diff = (today.difference(day).inHours / 24).round();
  if (diff <= 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  if (diff <= 6) return _weekdays[day.weekday - 1];
  final base = '${day.day} ${_months[day.month - 1]}';
  return day.year == today.year ? base : '$base ${day.year}';
}
