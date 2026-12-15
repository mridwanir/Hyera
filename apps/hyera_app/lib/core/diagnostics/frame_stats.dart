// Alat ukur uji HP (app-v0.3.0 Fase 4). Profil rendering HWUI bawaan Android
// tidak mencatat frame Flutter, jadi waktunya dibaca dari engine.
// Mati secara bawaan: `--dart-define=HYERA_FRAME_STATS=true`.
import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

const frameStatsEnabled = bool.fromEnvironment('HYERA_FRAME_STATS');

/// Ringkasan frame terakhir. Satu frame "lewat" bila thread UI atau raster
/// melebihi anggaran 8,3 ms (120 Hz).
class FrameSummary {
  const FrameSummary({
    required this.count,
    required this.over,
    required this.uiP90,
    required this.rasterP90,
  });

  factory FrameSummary.of(Iterable<(double, double)> frames) {
    double p90(List<double> values) {
      if (values.isEmpty) return 0;
      values.sort();
      return values[((values.length - 1) * 0.9).round()];
    }

    return FrameSummary(
      count: frames.length,
      over: frames.where((f) => f.$1 > budgetMs || f.$2 > budgetMs).length,
      uiP90: p90([for (final f in frames) f.$1]),
      rasterP90: p90([for (final f in frames) f.$2]),
    );
  }

  static const budgetMs = 8.3;

  final int count;
  final int over;
  final double uiP90;
  final double rasterP90;

  String get label =>
      'UI ${uiP90.toStringAsFixed(1)} · raster ${rasterP90.toStringAsFixed(1)}'
      ' ms (p90)\nlewat 8,3 ms: $over/$count · ketuk = reset';
}

/// Kotak kecil di kiri bawah layar; 240 frame terakhir, diperbarui tiap detik.
class FrameStatsOverlay extends StatefulWidget {
  const FrameStatsOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<FrameStatsOverlay> createState() => _FrameStatsOverlayState();
}

class _FrameStatsOverlayState extends State<FrameStatsOverlay> {
  static const _window = 240;
  final _frames = ListQueue<(double, double)>();
  var _summary = FrameSummary.of(const []);
  var _fresh = 0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      // Frame untuk menggambar ulang kotak ini sendiri diabaikan.
      if (_fresh <= 2) return;
      _fresh = 0;
      setState(() => _summary = FrameSummary.of(_frames));
    });
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      _frames.add((
        t.buildDuration.inMicroseconds / 1000,
        t.rasterDuration.inMicroseconds / 1000,
      ));
      if (_frames.length > _window) _frames.removeFirst();
      _fresh++;
    }
  }

  void _reset() => setState(() {
    _frames.clear();
    _summary = FrameSummary.of(const []);
  });

  @override
  void dispose() {
    _timer.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned(
        // Kiri bawah, di atas kapsul nav: header Chat tetap bisa diketuk.
        bottom: MediaQuery.paddingOf(context).bottom + 96,
        left: 4,
        child: GestureDetector(
          onTap: _reset,
          child: ColoredBox(
            color: const Color(0xCC000000),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                _summary.label,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontSize: 11,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
