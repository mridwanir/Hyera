/// Geometri visual Finance (app-v0.4.2, FV-01): **satu-satunya berkas** yang
/// mengubah string desimal dari server menjadi rasio untuk menggambar.
///
/// Aturan (design/finance-visualization-extension.md §2):
/// - Rasio hanya dipakai untuk panjang batang, sudut donat, dan posisi titik
///   nol. Rasio dibungkus [VisualRatio] yang nilainya privat di berkas ini,
///   sehingga widget lain hanya meneruskannya ke widget gambar di sini dan
///   tidak punya jalur ke teks atau label semantik.
/// - `null`, rusak, atau tidak terbaca → `null` (tidak digambar, tidak pernah
///   0). Nol aktual → rasio 0 (track kosong). Negatif → `null` untuk V1/V2/V3/V6.
/// - Tidak pernah NaN, tak hingga, atau di luar 0..1, termasuk untuk domain
///   nol dan angka dengan ratusan digit.
/// - Saat tersamar pemanggil memakai widget `.placeholder`: bentuk tetap,
///   tanpa rasio, tanpa warna untung/rugi, tanpa arah.
/// - Tanpa animasi: setiap perubahan langsung menggambar bentuk akhirnya.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/decimal_format.dart';

// --- Tipe pembungkus --------------------------------------------------------

/// Rasio 0..1 untuk menggambar. Nilainya hanya terbaca di berkas ini.
@immutable
final class VisualRatio {
  const VisualRatio._(this._v);

  final double _v;

  /// Hanya untuk test unit helper. Tidak boleh dipakai di `lib/`.
  @visibleForTesting
  double get valueForTest => _v;

  @override
  bool operator ==(Object other) => other is VisualRatio && other._v == _v;

  @override
  int get hashCode => _v.hashCode;

  /// Sengaja tidak memuat nilai.
  @override
  String toString() => 'VisualRatio';
}

/// Rasio bertanda untuk V4: panjang dari magnitudo, arah dari tanda.
@immutable
final class DivergentRatio {
  const DivergentRatio._(this.magnitude, this.negative);

  final VisualRatio magnitude;

  /// `true` bila nilai negatif sungguhan (`-0` bukan negatif).
  final bool negative;
}

/// Dua segmen donat (bagian dari total server). Tidak ada segmen penyeimbang.
@immutable
final class DonutShares {
  const DonutShares._(this.first, this.second);

  final VisualRatio first;
  final VisualRatio second;
}

// --- Angka berskala (tanpa overflow) ---------------------------------------

/// Nilai = `m` × 10^`e` dengan `m` dalam [0,1; 1) (15 digit pertama), atau nol.
/// Dipakai agar angka sangat besar tidak menjadi tak hingga.
final class _Scaled {
  const _Scaled(this.m, this.e);

  static const zero = _Scaled(0, 0);

  final double m;
  final int e;

  bool get isZero => m == 0;

  int compareTo(_Scaled o) {
    if (isZero || o.isZero) return isZero == o.isZero ? 0 : (isZero ? -1 : 1);
    return e != o.e ? e.compareTo(o.e) : m.compareTo(o.m);
  }
}

_Scaled _scaledOf(DecimalText d) {
  final fraction = d.fraction ?? '';
  var digits = '${d.integer}$fraction';
  final lead = digits.length - digits.replaceFirst(RegExp('^0+'), '').length;
  digits = digits.substring(lead);
  if (digits.isEmpty) return _Scaled.zero;
  final head = digits.length > 15 ? digits.substring(0, 15) : digits;
  final m = double.tryParse('0.$head');
  if (m == null || !m.isFinite || m <= 0) return _Scaled.zero;
  return _Scaled(m, d.integer.length - lead);
}

/// `a / b` dijepit ke 0..1. Domain nol → 0, tidak pernah NaN/tak hingga.
double _ratio(_Scaled a, _Scaled b) {
  if (a.isZero) return 0;
  if (b.isZero) return 1;
  final diff = a.e - b.e;
  if (diff > 1) return 1;
  if (diff < -400) return 0;
  final r = a.m / b.m * math.pow(10, diff);
  if (r.isNaN) return 0;
  return math.max(0.0, math.min(1.0, r));
}

/// Nilai non-negatif valid, atau `null` (null, rusak, negatif).
_Scaled? _nonNegative(String? s) {
  if (s == null) return null;
  final d = DecimalText.tryParse(s);
  if (d == null || d.isNegative) return null;
  return _scaledOf(d);
}

/// Domain skala: nilai terbesar dari sekumpulan nilai valid.
@immutable
final class VisualDomain {
  const VisualDomain._(this._max);

  final _Scaled _max;

  /// Terbesar dari nilai non-negatif yang valid; `null` bila tidak ada.
  static VisualDomain? maxOf(Iterable<String?> amounts) {
    _Scaled? best;
    for (final a in amounts) {
      final v = _nonNegative(a);
      if (v != null && (best == null || v.compareTo(best) > 0)) best = v;
    }
    return best == null ? null : VisualDomain._(best);
  }

  /// Magnitudo terbesar dari persen bertanda yang valid (V4, per halaman).
  static VisualDomain? maxAbsOf(Iterable<String?> percents) {
    _Scaled? best;
    for (final p in percents) {
      final d = p == null ? null : DecimalText.tryParse(p);
      if (d == null) continue;
      final v = _scaledOf(d);
      if (best == null || v.compareTo(best) > 0) best = v;
    }
    return best == null ? null : VisualDomain._(best);
  }
}

/// API geometri. Semua keluaran `null` berarti "jangan menggambar".
abstract final class VisualScale {
  /// V1/V2/V6: [amount] terhadap [domain]. Negatif/rusak/null → `null`.
  static VisualRatio? ratio(String? amount, VisualDomain? domain) {
    final v = _nonNegative(amount);
    if (v == null || domain == null) return null;
    return VisualRatio._(_ratio(v, domain._max));
  }

  /// V4: persen bertanda. Magnitudo → panjang, tanda → arah.
  static DivergentRatio? divergent(String? percent, VisualDomain? domain) {
    if (percent == null || domain == null) return null;
    final d = DecimalText.tryParse(percent);
    if (d == null) return null;
    return DivergentRatio._(
      VisualRatio._(_ratio(_scaledOf(d), domain._max)),
      d.isNegative,
    );
  }

  /// V3: bagian dua kelompok terhadap total **dari server**. Tidak ada
  /// penjumlahan kelompok dan tidak ada segmen penyeimbang.
  ///
  /// `null` bila salah satu nilai null/rusak/negatif, atau bila data tidak
  /// konsisten (total nol tetapi kelompok tidak nol, atau kelompok melebihi
  /// total) sehingga donat akan menyesatkan.
  static DonutShares? donut({
    required String? first,
    required String? second,
    required String? total,
  }) {
    final a = _nonNegative(first);
    final b = _nonNegative(second);
    final t = _nonNegative(total);
    if (a == null || b == null || t == null) return null;
    if (t.isZero) {
      return a.isZero && b.isZero
          ? const DonutShares._(VisualRatio._(0), VisualRatio._(0))
          : null;
    }
    final ra = _ratio(a, t);
    final rb = _ratio(b, t);
    if (ra + rb > 1.001) return null;
    return DonutShares._(VisualRatio._(ra), VisualRatio._(rb));
  }
}

// --- Widget gambar ----------------------------------------------------------

/// Tinggi batang (dp) menurut peran.
enum BarSize {
  /// V1: Pemasukan/Pengeluaran (10–12 dp).
  summary(12),

  /// V2: per kategori (6–8 dp).
  category(8),

  /// V4: batang hasil divergen (8–12 dp).
  divergent(10),

  /// V6: mini-batang kartu Home (5–7 dp).
  mini(6);

  const BarSize(this._height);

  final double _height;
}

/// Panjang placeholder tersamar: sama untuk semua batang, tidak dari data.
const double _placeholderFraction = 0.6;

Color _trackColor(BuildContext context) =>
    Theme.of(context).colorScheme.surfaceContainerHighest;

Color _neutralColor(BuildContext context) =>
    Theme.of(context).colorScheme.outline.withValues(alpha: 0.5);

/// Batang horizontal dengan track. Grafik hanya menggandakan teks, jadi
/// dikeluarkan dari pohon semantik (nilai dibaca dari teks di sebelahnya).
class RatioBar extends StatelessWidget {
  /// [ratio] `null` → hanya track (tanpa batang, bukan nol).
  const RatioBar({
    super.key,
    required this.ratio,
    required this.color,
    this.size = BarSize.summary,
  }) : _placeholder = false;

  /// Tersamar: batang netral dengan panjang tetap.
  const RatioBar.placeholder({super.key, this.size = BarSize.summary})
    : ratio = null,
      color = null,
      _placeholder = true;

  final VisualRatio? ratio;
  final Color? color;
  final BarSize size;
  final bool _placeholder;

  @override
  Widget build(BuildContext context) {
    final fill = _placeholder ? _neutralColor(context) : color;
    final fraction = _placeholder ? _placeholderFraction : ratio?._v;
    return ExcludeSemantics(
      child: SizedBox(
        height: size._height,
        width: double.infinity,
        child: CustomPaint(
          painter: _BarPainter(
            track: _trackColor(context),
            fill: fill,
            fraction: fraction,
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter({
    required this.track,
    required this.fill,
    required this.fraction,
  });

  final Color track;
  final Color? fill;
  final double? fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = track,
    );
    final f = fraction;
    final c = fill;
    if (f == null || c == null || !f.isFinite || f <= 0) return;
    // Nilai kecil tetap terlihat sebagai titik selebar tinggi batang.
    final width = math.min(size.width, math.max(size.width * f, size.height));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, width, size.height), radius),
      Paint()..color = c,
    );
  }

  @override
  bool shouldRepaint(_BarPainter o) =>
      o.track != track || o.fill != fill || o.fraction != fraction;
}

/// Donat dua segmen (V3). Ukuran tetap: diameter 176 dp, cincin 20 dp.
class DonutRing extends StatelessWidget {
  const DonutRing({
    super.key,
    required DonutShares this.shares,
    required Color this.firstColor,
    required Color this.secondColor,
  }) : _placeholder = false;

  /// Tersamar: cincin netral utuh.
  const DonutRing.placeholder({super.key})
    : shares = null,
      firstColor = null,
      secondColor = null,
      _placeholder = true;

  final DonutShares? shares;
  final Color? firstColor;
  final Color? secondColor;
  final bool _placeholder;

  static const double _diameter = 176;
  static const double _stroke = 20;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: _diameter,
        child: CustomPaint(
          painter: _DonutPainter(
            track: _trackColor(context),
            neutral: _placeholder ? _neutralColor(context) : null,
            first: shares?.first._v,
            second: shares?.second._v,
            firstColor: firstColor,
            secondColor: secondColor,
            stroke: _stroke,
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.track,
    required this.neutral,
    required this.first,
    required this.second,
    required this.firstColor,
    required this.secondColor,
    required this.stroke,
  });

  final Color track;
  final Color? neutral;
  final double? first;
  final double? second;
  final Color? firstColor;
  final Color? secondColor;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    Paint ring(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, ring(neutral ?? track));
    if (neutral != null) return;
    var start = -math.pi / 2;
    void segment(double? share, Color? color) {
      if (share == null || color == null || !share.isFinite || share <= 0) {
        return;
      }
      // Satu segmen penuh digambar sebagai lingkaran utuh.
      final sweep = share >= 0.9999 ? math.pi * 2 : share * math.pi * 2;
      canvas.drawArc(rect, start, sweep, false, ring(color));
      start += sweep;
    }

    segment(first, firstColor);
    segment(second, secondColor);
  }

  @override
  bool shouldRepaint(_DonutPainter o) =>
      o.track != track ||
      o.neutral != neutral ||
      o.first != first ||
      o.second != second ||
      o.firstColor != firstColor ||
      o.secondColor != secondColor;
}

/// Batang divergen (V4): titik nol di tengah, positif ke kanan, negatif ke
/// kiri. Skala dari [VisualDomain.maxAbsOf] per halaman.
class DivergentBar extends StatelessWidget {
  const DivergentBar({
    super.key,
    required this.value,
    required this.positiveColor,
    required this.negativeColor,
  }) : _placeholder = false;

  /// Tersamar: batang netral simetris di sekitar titik nol, tanpa arah.
  const DivergentBar.placeholder({super.key})
    : value = null,
      positiveColor = null,
      negativeColor = null,
      _placeholder = true;

  final DivergentRatio? value;
  final Color? positiveColor;
  final Color? negativeColor;
  final bool _placeholder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = value;
    return ExcludeSemantics(
      child: SizedBox(
        height: BarSize.divergent._height,
        width: double.infinity,
        child: CustomPaint(
          painter: _DivergentPainter(
            track: _trackColor(context),
            axis: scheme.outline,
            neutral: _placeholder ? _neutralColor(context) : null,
            fraction: v?.magnitude._v,
            negative: v?.negative ?? false,
            fill: v == null
                ? null
                : (v.negative ? negativeColor : positiveColor),
          ),
        ),
      ),
    );
  }
}

class _DivergentPainter extends CustomPainter {
  const _DivergentPainter({
    required this.track,
    required this.axis,
    required this.neutral,
    required this.fraction,
    required this.negative,
    required this.fill,
  });

  final Color track;
  final Color axis;
  final Color? neutral;
  final double? fraction;
  final bool negative;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final radius = Radius.circular(h / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = track,
    );
    final mid = size.width / 2;
    final half = mid;
    if (neutral != null) {
      // Bentuk tetap dan simetris: tidak menunjukkan arah maupun proporsi.
      final len = half * _placeholderFraction * 0.5;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(mid - len, 0, mid + len, h),
          radius,
        ),
        Paint()..color = neutral!,
      );
    } else {
      final f = fraction;
      final c = fill;
      if (f != null && c != null && f.isFinite && f > 0) {
        final len = math.min(half, math.max(half * f, h / 2));
        final rect = negative
            ? Rect.fromLTRB(mid - len, 0, mid, h)
            : Rect.fromLTRB(mid, 0, mid + len, h);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, radius),
          Paint()..color = c,
        );
      }
    }
    // Titik nol.
    canvas.drawRect(
      Rect.fromLTWH(mid - 0.75, 0, 1.5, h),
      Paint()..color = axis,
    );
  }

  @override
  bool shouldRepaint(_DivergentPainter o) =>
      o.track != track ||
      o.axis != axis ||
      o.neutral != neutral ||
      o.fraction != fraction ||
      o.negative != negative ||
      o.fill != fill;
}
