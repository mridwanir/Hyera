import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../attachments/attachment_models.dart';
import 'voice_models.dart';
import 'voice_player.dart';

const _touch = BoxConstraints(
  minWidth: AppSizes.minTouchTarget,
  minHeight: AppSizes.minTouchTarget,
);

/// Gelombang dari amplitudo **nyata**; tanpa data tidak menggambar apa pun.
class _Waveform extends StatelessWidget {
  const _Waveform({required this.levels, required this.color});

  final List<double> levels;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 24,
      child: CustomPaint(
        painter: _WavePainter(levels, color),
        size: const Size.fromHeight(24),
      ),
    ),
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.levels, this.color);

  final List<double> levels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (levels.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const gap = 6.0;
    final count = (size.width / gap).floor().clamp(1, levels.length);
    final shown = levels.sublist(levels.length - count);
    final mid = size.height / 2;
    for (var i = 0; i < shown.length; i++) {
      final h = 3 + shown[i] * (size.height - 3);
      final x = size.width - (shown.length - i) * gap + gap / 2;
      canvas.drawLine(Offset(x, mid - h / 2), Offset(x, mid + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.levels != levels || old.color != color;
}

/// `VoiceRecorderBar` (D9): menggantikan baris kotak tulis saat merekam.
/// Titik `error` + "Merekam" + `m:ss / 2:00`; ✕ Batal; ■ Selesai. Status
/// berupa teks, bukan warna saja. Skala teks besar: tombol pindah ke baris
/// kedua.
class VoiceRecorderBar extends StatelessWidget {
  const VoiceRecorderBar({
    super.key,
    required this.elapsedMs,
    required this.levels,
    required this.warned,
    required this.onCancel,
    required this.onFinish,
  });

  final int elapsedMs;
  final List<double> levels;
  final bool warned;
  final VoidCallback onCancel;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 14 * 1.3;
    final cancel = Semantics(
      button: true,
      label: VoiceCopy.cancel,
      excludeSemantics: true,
      child: IconButton(
        constraints: _touch,
        onPressed: onCancel,
        icon: const HyeraIcon(HyeraIcons.close),
      ),
    );
    final finish = Semantics(
      button: true,
      label: VoiceCopy.finish,
      excludeSemantics: true,
      child: IconButton.filled(
        constraints: _touch,
        onPressed: onFinish,
        icon: const HyeraIcon(HyeraIcons.stop),
      ),
    );
    final status = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: scheme.error,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: SanctuarySpacing.xs),
        Semantics(
          label: VoiceCopy.recordingSemantics(elapsedMs),
          excludeSemantics: true,
          child: Text(
            '${VoiceCopy.recording} ${VoiceCopy.timer(elapsedMs)}',
            maxLines: 1,
            softWrap: false,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SanctuaryRadius.composer),
        border: Border.all(color: scheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SanctuarySpacing.xs,
          vertical: SanctuarySpacing.xxs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (largeText) ...[
              Padding(
                padding: const EdgeInsets.all(SanctuarySpacing.xs),
                child: status,
              ),
              if (levels.isNotEmpty)
                _Waveform(levels: levels, color: scheme.primary),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [cancel, finish],
              ),
            ] else
              Row(
                children: [
                  cancel,
                  Flexible(child: status),
                  const SizedBox(width: SanctuarySpacing.xs),
                  Expanded(
                    child: levels.isEmpty
                        ? const SizedBox.shrink()
                        : _Waveform(levels: levels, color: scheme.primary),
                  ),
                  const SizedBox(width: SanctuarySpacing.xs),
                  finish,
                ],
              ),
            if (warned)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: SanctuarySpacing.xs,
                    bottom: SanctuarySpacing.xxs,
                  ),
                  child: Text(
                    VoiceCopy.tenSecondsLeft,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Memuat dan memutar satu berkas lokal; dipakai Dengar ulang dan bubble.
class _PlaybackController {
  _PlaybackController(this._factory, this.path);

  final VoicePlayer Function() _factory;
  final String path;
  VoicePlayer? _player;
  final position = ValueNotifier<Duration>(Duration.zero);
  final playing = ValueNotifier<bool>(false);
  final failed = ValueNotifier<bool>(false);
  Duration? length;
  final _subs = <StreamSubscription<Object?>>[];
  bool _disposed = false;

  Future<void> toggle() async {
    if (failed.value) return;
    try {
      final p = _player ?? await _open();
      if (p == null || _disposed) return;
      if (playing.value) {
        await p.pause();
      } else {
        await p.play();
      }
    } on Object {
      if (!_disposed) failed.value = true;
    }
  }

  Future<VoicePlayer?> _open() async {
    final p = _factory();
    _player = p;
    try {
      length = await p.load(path);
    } on Object {
      failed.value = true;
      return null;
    }
    _subs
      ..add(p.position.listen((d) => position.value = d))
      ..add(p.playing.listen((v) => playing.value = v))
      ..add(
        p.completed.listen((done) {
          if (!done) return;
          unawaited(p.pause());
          unawaited(p.seek(Duration.zero));
          position.value = Duration.zero;
          playing.value = false;
        }),
      );
    return p;
  }

  Future<void> seek(Duration to) async {
    final p = _player ?? await _open();
    if (p == null) return;
    await p.seek(to);
    position.value = to;
  }

  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    unawaited(_player?.dispose());
    position.dispose();
    playing.dispose();
    failed.dispose();
  }
}

/// `VoiceReviewBar` (D9 Dengar ulang): putar/jeda, bilah posisi, durasi,
/// Hapus, **Kirim**. Semua 48 dp, tanpa gestur tahan. Back tidak membuang.
class VoiceReviewBar extends ConsumerStatefulWidget {
  const VoiceReviewBar({
    super.key,
    required this.draft,
    required this.onDelete,
    required this.onSend,
    this.notice,
    this.canSend = true,
  });

  final VoiceDraft draft;
  final String? notice;
  final bool canSend;
  final VoidCallback onDelete;
  final VoidCallback onSend;

  @override
  ConsumerState<VoiceReviewBar> createState() => _VoiceReviewBarState();
}

class _VoiceReviewBarState extends ConsumerState<VoiceReviewBar> {
  late _PlaybackController _play;

  @override
  void initState() {
    super.initState();
    _play = _PlaybackController(
      ref.read(voicePlayerFactoryProvider),
      widget.draft.path,
    );
  }

  @override
  void didUpdateWidget(VoiceReviewBar old) {
    super.didUpdateWidget(old);
    if (old.draft.path != widget.draft.path) {
      _play.dispose();
      _play = _PlaybackController(
        ref.read(voicePlayerFactoryProvider),
        widget.draft.path,
      );
    }
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = widget.draft.durationMs;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SanctuaryRadius.composer),
        border: Border.all(color: scheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SanctuarySpacing.xs,
          vertical: SanctuarySpacing.xxs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.notice != null)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SanctuarySpacing.xs,
                    SanctuarySpacing.xs,
                    SanctuarySpacing.xs,
                    0,
                  ),
                  child: Text(
                    widget.notice!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: _play.playing,
                  builder: (_, playing, _) => Semantics(
                    button: true,
                    label: playing ? VoiceCopy.pause : VoiceCopy.play,
                    excludeSemantics: true,
                    child: IconButton(
                      constraints: _touch,
                      onPressed: () => unawaited(_play.toggle()),
                      icon: HyeraIcon(
                        playing ? HyeraIcons.pause : HyeraIcons.play,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder<Duration>(
                    valueListenable: _play.position,
                    builder: (_, pos, _) {
                      final value = total <= 0
                          ? 0.0
                          : (pos.inMilliseconds / total).clamp(0.0, 1.0);
                      return Semantics(
                        label:
                            '${formatVoiceDuration(pos.inMilliseconds)} dari '
                            '${formatVoiceDuration(total)}',
                        child: Slider(
                          value: value.toDouble(),
                          onChanged: (v) => unawaited(
                            _play.seek(
                              Duration(milliseconds: (v * total).round()),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                ExcludeSemantics(
                  child: Text(
                    formatVoiceDuration(total),
                    style: theme.textTheme.labelMedium,
                  ),
                ),
                Semantics(
                  button: true,
                  label: VoiceCopy.delete,
                  excludeSemantics: true,
                  child: IconButton(
                    constraints: _touch,
                    onPressed: widget.onDelete,
                    icon: const HyeraIcon(HyeraIcons.trash),
                  ),
                ),
                Semantics(
                  button: true,
                  label: VoiceCopy.send,
                  excludeSemantics: true,
                  child: IconButton.filled(
                    constraints: _touch,
                    onPressed: widget.canSend ? widget.onSend : null,
                    icon: const HyeraIcon(HyeraIcons.send),
                  ),
                ),
              ],
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _play.failed,
              builder: (_, failed, _) => failed
                  ? Padding(
                      padding: const EdgeInsets.only(
                        left: SanctuarySpacing.xs,
                        bottom: SanctuarySpacing.xxs,
                      ),
                      child: Text(
                        VoiceCopy.unavailablePlayback,
                        style: theme.textTheme.labelSmall,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SanctuarySpacing.xs,
                0,
                SanctuarySpacing.xs,
                SanctuarySpacing.xxs,
              ),
              child: Text(
                VoiceCopy.privacy,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Isi bubble voice note (`VoiceNoteBubble`, D9): ikon mic + durasi + putar
/// (hanya selama salinan lokal ada), transkrip di bawah bila server
/// mengembalikannya (bisa disalin). Dari riwayat: "Voice note · m:ss" tanpa
/// putar. Dipasang di dalam `UserBubble` sebagai isi lampiran.
class VoiceNoteBubble extends ConsumerStatefulWidget {
  const VoiceNoteBubble({super.key, required this.attachment, this.progress});

  final ChatAttachment attachment;

  /// Unggah berjalan: bilah byte nyata di bawah (sama dengan lampiran lain).
  final Widget? progress;

  @override
  ConsumerState<VoiceNoteBubble> createState() => _VoiceNoteBubbleState();
}

class _VoiceNoteBubbleState extends ConsumerState<VoiceNoteBubble> {
  _PlaybackController? _play;

  String? get _path {
    final p = widget.attachment.localPath;
    return p != null && File(p).existsSync() ? p : null;
  }

  @override
  void dispose() {
    _play?.dispose();
    super.dispose();
  }

  _PlaybackController _controller(String path) =>
      _play ??= _PlaybackController(ref.read(voicePlayerFactoryProvider), path);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    final a = widget.attachment;
    final path = _path;
    final transcript = a.transcript?.trim();
    return Semantics(
      container: true,
      label: VoiceCopy.bubbleSemantics(a.durationMs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (path != null)
                ValueListenableBuilder<bool>(
                  valueListenable: _controller(path).playing,
                  builder: (_, playing, _) => Semantics(
                    button: true,
                    label: playing ? VoiceCopy.pause : VoiceCopy.play,
                    excludeSemantics: true,
                    child: IconButton(
                      constraints: _touch,
                      color: color,
                      onPressed: () => unawaited(_controller(path).toggle()),
                      icon: HyeraIcon(
                        playing ? HyeraIcons.pause : HyeraIcons.play,
                      ),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: SanctuarySpacing.xs),
                  child: HyeraIcon(HyeraIcons.mic, size: 24, color: color),
                ),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    VoiceCopy.bubbleTitle(a.durationMs),
                    style: theme.textTheme.bodyMedium?.copyWith(color: color),
                  ),
                ),
              ),
            ],
          ),
          if (transcript != null && transcript.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    VoiceCopy.transcript(transcript),
                    style: theme.textTheme.bodyMedium?.copyWith(color: color),
                  ),
                ),
                IconButton(
                  constraints: _touch,
                  color: color,
                  tooltip: VoiceCopy.copyTranscript,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: transcript));
                    if (!context.mounted) return;
                    ScaffoldMessenger.maybeOf(context)
                      ?..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(VoiceCopy.transcriptCopied),
                        ),
                      );
                  },
                  icon: const HyeraIcon(HyeraIcons.copy),
                ),
              ],
            ),
          if (widget.progress != null) widget.progress!,
        ],
      ),
    );
  }
}

Future<T?> _showVoiceSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SanctuaryRadius.large),
        ),
      ),
      builder: builder,
    );

/// Penjelasan singkat sebelum dialog izin sistem (D9 "Izin pertama").
/// `true` = Lanjut ke dialog sistem; menutup dengan cara apa pun = batal
/// (kembali ke kotak tulis).
Future<bool> showMicExplainSheet(BuildContext context) async {
  final go = await _showVoiceSheet<bool>(context, (ctx) {
    final theme = Theme.of(ctx);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SanctuarySpacing.screen,
          0,
          SanctuarySpacing.screen,
          SanctuarySpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                VoiceCopy.explainTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: SanctuarySpacing.xs),
            Text(VoiceCopy.explainBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: SanctuarySpacing.md),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(VoiceCopy.explainContinue),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
              ),
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(VoiceCopy.cancel),
            ),
          ],
        ),
      ),
    );
  });
  return go ?? false;
}

/// Izin mikrofon ditolak permanen: sheet "Buka Pengaturan HP". Bila sisi
/// native belum bisa membuka Pengaturan, jalur manual ditampilkan.
Future<void> showMicSettingsSheet(
  BuildContext context, {
  required Future<bool> Function() onOpen,
}) => _showVoiceSheet<void>(context, (ctx) {
  final theme = Theme.of(ctx);
  var manual = false;
  return SafeArea(
    top: false,
    child: StatefulBuilder(
      builder: (ctx, setInner) => Padding(
        padding: const EdgeInsets.fromLTRB(
          SanctuarySpacing.screen,
          0,
          SanctuarySpacing.screen,
          SanctuarySpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                VoiceCopy.settingsTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: SanctuarySpacing.xs),
            Text(VoiceCopy.settingsBody, style: theme.textTheme.bodyMedium),
            if (manual) ...[
              const SizedBox(height: SanctuarySpacing.xs),
              Text(VoiceCopy.settingsManual, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: SanctuarySpacing.md),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
              ),
              onPressed: () async {
                final opened = await onOpen();
                if (opened) {
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } else {
                  setInner(() => manual = true);
                }
              },
              child: const Text(VoiceCopy.settingsOpen),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizes.minTouchTarget),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(VoiceCopy.cancel),
            ),
          ],
        ),
      ),
    ),
  );
});
