// app-v0.4.2 FV-01 (FIN-QA-91/92): kontras dan jarak warna chartSecondary.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/theme/app_tokens.dart';

double _lin(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double _srgbLin(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

List<double> _lab(Color c) {
  final r = _srgbLin(c.r), g = _srgbLin(c.g), b = _srgbLin(c.b);
  final x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047;
  final y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
  final z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883;
  double f(double t) =>
      t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
}

/// ΔE CIE76.
double _deltaE(Color a, Color b) {
  final p = _lab(a), q = _lab(b);
  return math.sqrt(
    math.pow(p[0] - q[0], 2) +
        math.pow(p[1] - q[1], 2) +
        math.pow(p[2] - q[2], 2),
  );
}

double _hue(Color c) {
  final l = _lab(c);
  return (math.atan2(l[2], l[1]) * 180 / math.pi + 360) % 360;
}

void main() {
  for (final p in [SanctuaryPalette.light, SanctuaryPalette.dark]) {
    final name = p.brightness.name;
    group('chartSecondary $name', () {
      test('kontras ≥ 3:1 terhadap surface kartu dan track (91/92)', () {
        expect(
          _contrast(p.chartSecondary, p.surface),
          greaterThanOrEqualTo(3.0),
        );
        expect(
          _contrast(p.chartSecondary, p.surfaceElevated),
          greaterThanOrEqualTo(3.0),
        );
        // primary juga dipakai di batang yang sama.
        expect(_contrast(p.primary, p.surface), greaterThanOrEqualTo(3.0));
        expect(
          _contrast(p.primary, p.surfaceElevated),
          greaterThanOrEqualTo(3.0),
        );
      });

      test('cukup berbeda dari error dan primary (ΔE76 ≥ 25)', () {
        expect(_deltaE(p.chartSecondary, p.error), greaterThanOrEqualTo(25));
        expect(_deltaE(p.chartSecondary, p.primary), greaterThanOrEqualTo(25));
      });

      test('bukan warna token yang sudah ada', () {
        final existing = [
          p.background,
          p.surface,
          p.surfaceSubtle,
          p.surfaceElevated,
          p.text,
          p.textMuted,
          p.primary,
          p.accent,
          p.pink,
          p.border,
          p.outlineStrong,
          p.success,
          p.warning,
          p.error,
          p.info,
          p.cloud,
          p.sky,
          p.auroraMist,
          p.auroraBloom,
        ];
        expect(existing, isNot(contains(p.chartSecondary)));
      });
    });
  }

  test('nilai final: terang #A05C87, gelap #B96AAE (arah orchid)', () {
    expect(SanctuaryPalette.light.chartSecondary, const Color(0xFFA05C87));
    expect(SanctuaryPalette.dark.chartSecondary, const Color(0xFFB96AAE));
    expect(
      _hue(SanctuaryPalette.dark.chartSecondary),
      inInclusiveRange(300, 335),
    );
  });

  test('hijau/merah tidak dipakai sebagai warna kategori', () {
    for (final p in [SanctuaryPalette.light, SanctuaryPalette.dark]) {
      expect(p.chartSecondary, isNot(p.success));
      expect(p.chartSecondary, isNot(p.error));
    }
  });
}
