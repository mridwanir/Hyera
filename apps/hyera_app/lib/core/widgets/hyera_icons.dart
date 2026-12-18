import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Satu ikon garis pada kanvas 24×24, ditulis sebagai data path SVG.
@immutable
class HyeraIconData {
  const HyeraIconData(this.name, this.path, {this.strokeWidth = 2});

  final String name;
  final String path;
  final double strokeWidth;

  @override
  String toString() => 'HyeraIconData($name)';
}

/// Ikon HYERA. Path disalin apa adanya dari prototype
/// (`docs/app/design/references/`): v0.2 (`app-design-v1.1`) diutamakan,
/// `prototype.html` untuk ikon yang hanya ada di sana. Lingkaran dan kotak
/// SVG ditulis ulang sebagai path.
abstract final class HyeraIcons {
  // Navigasi (prototype v0.2, garis 1,8).
  static const home = HyeraIconData(
    'home',
    'M3 10 12 3l9 7v10h-6v-6H9v6H3z',
    strokeWidth: 1.8,
  );
  static const chat = HyeraIconData(
    'chat',
    'M21 11a9 9 0 0 1-9 9H4l2-5a9 9 0 1 1 15-4z',
    strokeWidth: 1.8,
  );
  static const settings = HyeraIconData(
    'settings',
    'M8.5 12a3.5 3.5 0 1 0 7 0a3.5 3.5 0 1 0-7 0'
        'M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9 7 7M17 17l2.1 2.1'
        'M4.9 19.1 7 17M17 7l2.1-2.1',
    strokeWidth: 1.8,
  );

  // Aksi dan status (prototype v0.2).
  static const send = HyeraIconData('send', 'M4 12h15M12 5l7 7-7 7');
  static const back = HyeraIconData('back', 'M19 12H5M12 5l-7 7 7 7');
  static const down = HyeraIconData('down', 'M12 5v14M5 12l7 7 7-7');
  static const clock = HyeraIconData(
    'clock',
    'M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M12 7v5l3 2',
  );
  static const check = HyeraIconData('check', 'M5 12.5l4.5 4.5L19 7.5');
  static const spin = HyeraIconData(
    'spin',
    'M20 12a8 8 0 1 1-2.3-5.6M20 4v4h-4',
  );
  static const alert = HyeraIconData(
    'alert',
    'M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M12 7.5v5.5M12 16.5v.01',
  );
  static const help = HyeraIconData(
    'help',
    'M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0'
        'M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.6.3-1 .9-1 1.6v.3M12 17v.01',
  );
  static const stopped = HyeraIconData(
    'stopped',
    'M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M8 16 16 8',
  );
  static const retry = HyeraIconData(
    'retry',
    'M4 12a8 8 0 1 0 2.3-5.6M4 4v4h4',
  );
  static const copy = HyeraIconData(
    'copy',
    'M10 8h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-8a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2z'
        'M16 8V5a1 1 0 0 0-1-1H5a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1h3',
  );
  static const reply = HyeraIconData(
    'reply',
    'M10 8 5 12l5 4M5 12h9a5 5 0 0 1 5 5v2',
  );
  static const select = HyeraIconData(
    'select',
    'M5 6h14M5 12h10M5 18h7M17 15v6M15 17h4',
  );
  static const doc = HyeraIconData(
    'doc',
    'M14 3H7a1 1 0 0 0-1 1v16a1 1 0 0 0 1 1h10a1 1 0 0 0 1-1V7zM14 3v4h4',
  );
  static const history = HyeraIconData(
    'history',
    'M4 12a8 8 0 1 0 2.3-5.6M4 4v4h4M12 8v4l3 2',
  );
  static const edit = HyeraIconData('edit', 'M4 20h4L19 9l-4-4L4 16z');
  static const stop = HyeraIconData(
    'stop',
    'M9 7h6a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2z',
  );
  static const close = HyeraIconData('close', 'M6 6l12 12M18 6 6 18');

  // `prototype-v2.0.html` (Slice A: lampiran).
  static const plus = HyeraIconData('plus', 'M12 5v14M5 12h14');
  static const camera = HyeraIconData(
    'camera',
    'M4 8h3l2-3h6l2 3h3v11H4zM8.5 13a3.5 3.5 0 1 0 7 0a3.5 3.5 0 1 0-7 0',
  );
  static const image = HyeraIconData(
    'image',
    'M4 5h16v14H4zM4 16l5-5 5 5 3-3 3 3M15 9h.01',
  );

  // app-v0.3.2: voice note (D9) dan kotak tulis W4. Digambar sendiri dengan
  // gaya garis yang sama (kanvas 24×24, garis 2).
  static const mic = HyeraIconData(
    'mic',
    'M9 5a3 3 0 0 1 6 0v6a3 3 0 0 1-6 0zM5 11a7 7 0 0 0 14 0M12 18v3',
  );
  static const play = HyeraIconData('play', 'M8 5v14l11-7z');
  static const pause = HyeraIconData('pause', 'M8 5v14M16 5v14');
  static const trash = HyeraIconData(
    'trash',
    'M5 7h14M9 7V4h6v3M7 7l1 13h8l1-13',
  );
  static const attach = HyeraIconData(
    'attach',
    'M20 11l-8 8a5 5 0 0 1-7-7l9-9a3.5 3.5 0 0 1 5 5l-9 9a2 2 0 0 1-3-3l8-8',
  );

  // Hanya ada di `prototype.html` (v1.0, garis 1,8).
  static const spark = HyeraIconData(
    'spark',
    'M12 2q2 8 10 10-8 2-10 10Q10 14 2 12q8-2 10-10z',
    strokeWidth: 1.8,
  );
  static const phone = HyeraIconData(
    'phone',
    'M7 2h10v20H7zM10 18h4',
    strokeWidth: 1.8,
  );
  static const scan = HyeraIconData(
    'scan',
    'M3 8V3h5M16 3h5v5M21 16v5h-5M8 21H3v-5M4 12h16',
    strokeWidth: 1.8,
  );

  // Tidak ada padanannya di prototype: digambar baru dengan gaya garis sama.
  static const logout = HyeraIconData(
    'logout',
    'M10 4H5v16h5M9 12h11M16 8l4 4-4 4',
    strokeWidth: 1.8,
  );
  static const storage = HyeraIconData(
    'storage',
    'M4 5h16v6H4zM4 13h16v6H4zM8 8v.01M8 16v.01',
    strokeWidth: 1.8,
  );
  static const flask = HyeraIconData(
    'flask',
    'M9 3h6M10 3v6l-5 10a1.5 1.5 0 0 0 1.3 2h11.4a1.5 1.5 0 0 0 1.3-2L14 9V3'
        'M7.5 15h9',
    strokeWidth: 1.8,
  );
  static const keyboard = HyeraIconData(
    'keyboard',
    'M3 6h18v12H3zM7 10v.01M11 10v.01M15 10v.01M17 10v.01M8 14h8',
    strokeWidth: 1.8,
  );
  static const inbox = HyeraIconData(
    'inbox',
    'M4 4h16v16H4zM4 14h5l1 2h4l1-2h5',
    strokeWidth: 1.8,
  );
  static const cloudDone = HyeraIconData(
    'cloudDone',
    'M7 19a5 5 0 0 1-.5-10A6 6 0 0 1 18 10a4.5 4.5 0 0 1-.5 9z'
        'M9 14l2 2 4-4',
    strokeWidth: 1.8,
  );

  static const menu = HyeraIconData('menu', 'M4 7h16M4 12h16M4 17h16');
  static const planner = HyeraIconData(
    'planner',
    'M5 5h14v15H5zM5 10h14M9 3v4M15 3v4M9 15l2 2 4-4',
    strokeWidth: 1.8,
  );
  static const activity = HyeraIconData(
    'activity',
    'M5 20v-6M12 20V5M19 20v-10',
    strokeWidth: 1.8,
  );
  static const more = HyeraIconData(
    'more',
    'M5 12h.01M12 12h.01M19 12h.01',
    strokeWidth: 3,
  );

  static const List<HyeraIconData> values = [
    home, chat, settings, send, back, down, clock, check, spin, alert, help,
    stopped, retry, copy, reply, select, doc, history, edit, stop, close, plus,
    camera, image, spark,
    phone,
    scan,
    logout,
    storage,
    flask,
    keyboard,
    inbox,
    cloudDone,
    menu,
    planner,
    activity,
    more,
    mic,
    play,
    pause,
    trash,
    attach, //
  ];
}

/// Pengganti [Icon] untuk [HyeraIcons]; ukuran dan warna mengikuti
/// [IconTheme] sehingga tombol, `ListTile`, dan keadaan nonaktif tetap sama.
class HyeraIcon extends StatelessWidget {
  const HyeraIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final HyeraIconData icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    final paint = color ?? theme.color ?? const Color(0xFF000000);
    final box = SizedBox.square(
      dimension: side,
      child: Center(
        child: CustomPaint(
          size: Size.square(side),
          painter: _HyeraIconPainter(icon, paint),
        ),
      ),
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: box);
    return Semantics(
      label: label,
      child: ExcludeSemantics(child: box),
    );
  }
}

class _HyeraIconPainter extends CustomPainter {
  _HyeraIconPainter(this.icon, this.color);

  final HyeraIconData icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      parseIconPath(icon.path),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = icon.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_HyeraIconPainter old) =>
      old.icon != icon || old.color != color;
}

final _tokens = RegExp(r'[A-Za-z]|-?(?:\d*\.\d+|\d+)');

/// Membaca data path SVG. Hanya perintah yang dipakai [HyeraIcons]
/// (M L H V C Q A Z, absolut dan relatif); perintah lain melempar galat.
@visibleForTesting
Path parseIconPath(String data) {
  final tokens = [for (final m in _tokens.allMatches(data)) m[0]!];
  final path = Path();
  var i = 0;
  var command = '';
  var current = Offset.zero;
  var start = Offset.zero;
  double number() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (double.tryParse(tokens[i]) == null) command = tokens[i++];
    final upper = command.toUpperCase();
    final origin = command == upper ? Offset.zero : current;
    Offset point() {
      final x = number();
      return origin + Offset(x, number());
    }

    switch (upper) {
      case 'M':
        current = start = point();
        path.moveTo(current.dx, current.dy);
        // Pasangan angka sesudah M adalah garis (aturan SVG).
        command = command == 'M' ? 'L' : 'l';
      case 'L':
        current = point();
        path.lineTo(current.dx, current.dy);
      case 'H':
        current = Offset(origin.dx + number(), current.dy);
        path.lineTo(current.dx, current.dy);
      case 'V':
        current = Offset(current.dx, origin.dy + number());
        path.lineTo(current.dx, current.dy);
      case 'C':
        final a = point();
        final b = point();
        current = point();
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, current.dx, current.dy);
      case 'Q':
        final a = point();
        current = point();
        path.quadraticBezierTo(a.dx, a.dy, current.dx, current.dy);
      case 'A':
        final radius = Radius.elliptical(number(), number());
        final rotation = number() * math.pi / 180;
        final largeArc = number() != 0;
        final clockwise = number() != 0;
        current = point();
        path.arcToPoint(
          current,
          radius: radius,
          rotation: rotation,
          largeArc: largeArc,
          clockwise: clockwise,
        );
      case 'Z':
        path.close();
        current = start;
      default:
        throw FormatException('Perintah path tidak didukung: $command', data);
    }
  }
  return path;
}
