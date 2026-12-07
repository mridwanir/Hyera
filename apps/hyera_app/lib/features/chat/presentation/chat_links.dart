import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Membuka tautan di aplikasi eksternal (browser/Drive). `true` bila
/// berhasil. Abstraksi ini di-override di test (F-APP-20).
typedef LinkOpener = Future<bool> Function(Uri uri);

Future<bool> _launchExternal(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

final linkOpenerProvider = Provider<LinkOpener>((ref) => _launchExternal);

/// Pesan singkat bila tautan gagal dibuka.
const linkOpenFailedText = 'Tautan tidak bisa dibuka.';

/// Potongan teks: biasa, atau tautan `https` yang valid.
@immutable
class TextChunk {
  const TextChunk.text(this.text) : uri = null;
  const TextChunk.link(this.text, Uri this.uri);

  final String text;
  final Uri? uri;

  bool get isLink => uri != null;
}

// Kandidat diawali `https://` (huruf besar/kecil bebas) sampai spasi.
final _candidate = RegExp(r'https://[^\s<>"]+', caseSensitive: false);

// Tanda baca di akhir kalimat bukan bagian tautan.
const _trailing = '.,;:!?\'"';

/// Memecah [text] menjadi teks biasa dan tautan. Hanya skema `https` dengan
/// host yang dijadikan tautan; `http`, `intent`, `file`, `javascript`, dan
/// lainnya tetap teks biasa. Tautan dengan kredensial (`user@host`) ditolak.
List<TextChunk> splitLinks(String text) {
  final chunks = <TextChunk>[];
  var cursor = 0;
  for (final m in _candidate.allMatches(text)) {
    var raw = m.group(0)!;
    // Buang tanda baca penutup, juga kurung tutup yang tidak berpasangan.
    while (raw.isNotEmpty) {
      final last = raw[raw.length - 1];
      if (_trailing.contains(last)) {
        raw = raw.substring(0, raw.length - 1);
      } else if (last == ')' &&
          ')'.allMatches(raw).length > '('.allMatches(raw).length) {
        raw = raw.substring(0, raw.length - 1);
      } else {
        break;
      }
    }
    final uri = Uri.tryParse(raw);
    final valid =
        uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
    if (!valid) continue;
    if (m.start > cursor) {
      chunks.add(TextChunk.text(text.substring(cursor, m.start)));
    }
    chunks.add(TextChunk.link(raw, uri));
    cursor = m.start + raw.length;
  }
  if (cursor < text.length) chunks.add(TextChunk.text(text.substring(cursor)));
  return chunks;
}

/// Teks jawaban HYERA dengan tautan `https` yang bisa diketuk (F-APP-20).
/// Teks tetap bisa dipilih lewat `SelectionArea` induk.
class LinkifiedText extends ConsumerStatefulWidget {
  const LinkifiedText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  ConsumerState<LinkifiedText> createState() => _LinkifiedTextState();
}

class _LinkifiedTextState extends ConsumerState<LinkifiedText> {
  final _recognizers = <TapGestureRecognizer>[];

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  Future<void> _open(Uri uri) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ok = await ref.read(linkOpenerProvider)(uri);
    if (!ok && mounted) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(linkOpenFailedText)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final chunks = splitLinks(widget.text);
    if (!chunks.any((c) => c.isLink)) {
      return Text(widget.text, style: widget.style);
    }
    _disposeRecognizers();
    final linkStyle = TextStyle(
      color: Theme.of(context).colorScheme.primary,
      decoration: TextDecoration.underline,
      decorationColor: Theme.of(context).colorScheme.primary,
    );
    final spans = <InlineSpan>[];
    for (final c in chunks) {
      if (!c.isLink) {
        spans.add(TextSpan(text: c.text));
        continue;
      }
      final recognizer = TapGestureRecognizer()..onTap = () => _open(c.uri!);
      _recognizers.add(recognizer);
      spans.add(
        TextSpan(
          text: c.text,
          style: linkStyle,
          semanticsLabel: 'Tautan ${c.text}',
          recognizer: recognizer,
        ),
      );
    }
    return Text.rich(TextSpan(children: spans), style: widget.style);
  }
}
