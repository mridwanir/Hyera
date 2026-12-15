/// Copy dan data karangan Mode contoh. Sengaja jelas fiktif ("… Contoh",
/// rupiah berpola). Folder `features/demo/` tidak diimpor data layer.
abstract final class SampleCopy {
  static const toggle = 'Tampilkan data contoh';
  static const toggleHelp =
      'Data karangan untuk melihat susunan layar. Chat tidak terpengaruh.';
  static const banner = 'Mode contoh — kartu di layar ini karangan.';
  static const off = 'Matikan';
  static const tag = 'Contoh';
  static const noAction = 'Ini contoh. Tidak ada yang berubah.';
}

/// Ritme cadangan Home (`screen-specifications.md` §Logika state Home).
enum SampleHomeState {
  morning(
    'Ini gambaran pagimu.',
    'Alur hari ini',
    '2 prioritas · Rapat Contoh 10.00',
    ('Prioritas', 'Susun Laporan Contoh'),
    ('Berikutnya', '10.00 Rapat Contoh'),
  ),
  working(
    'Kerjakan satu hal dulu.',
    'Prioritas hari ini',
    'Belum ada blok fokus aktif, jadi tanpa timer.',
    ('Progres tugas', '1 dari 3 selesai'),
    ('Berikutnya', '14.00 Jeda'),
  ),
  evening(
    'Waktunya menutup hari.',
    'Refleksi hari ini',
    'Apa yang berjalan baik hari ini?',
    ('Selesai', '2 tugas contoh'),
    ('Besok', '09.00 Rapat Contoh'),
  ),
  resting(
    'Besok sudah terlihat.',
    'Gambaran besok',
    'Agenda pertama 09.00.',
    ('Belum selesai', '1 tugas contoh'),
    ('Agenda pertama', '09.00 Rapat Contoh'),
  );

  const SampleHomeState(
    this.subtitle,
    this.title,
    this.body,
    this.first,
    this.second,
  );

  static SampleHomeState forHour(int hour) {
    if (hour >= 5 && hour < 11) return morning;
    if (hour >= 11 && hour < 17) return working;
    if (hour >= 17 && hour < 22) return evening;
    return resting;
  }

  final String subtitle;
  final String title;
  final String body;
  final (String, String) first;
  final (String, String) second;
}
