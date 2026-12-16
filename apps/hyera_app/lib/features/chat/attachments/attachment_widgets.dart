import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/backend/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../voice/voice_widgets.dart';
import 'attachment_models.dart';

/// Copy D8/D10 (`localization-copy.json` blok `aurora`, ID).
abstract final class AttachCopy {
  static const add = 'Tambah lampiran';
  // W4: label ikon di dalam kolom tulis.
  static const attachFile = 'Lampirkan berkas';
  static const openCamera = 'Buka kamera';
  static const camera = 'Kamera';
  static const gallery = 'Galeri';
  static const files = 'Berkas';
  static String limits(int max, int mb) =>
      'Satu pesan: 1 dokumen, atau sampai $max foto, atau 1 audio. Maks $mb '
      'MB per berkas.';
  static const privacy =
      'Berkas dikirim ke server HYERA-mu setelah kamu menekan Kirim.';
  static const driveCopy = 'Salinannya disimpan di Drive Hyera.';
  static String remove(String file) => 'Hapus $file';
  static String semantics(String file, String type, String size) =>
      'Lampiran: $file, $type, $size';
  static const tooManyTitle = 'Terlalu banyak foto';
  static String tooManyBody(int max, int count) =>
      'Satu pesan paling banyak $max foto. Kamu memilih $count.';
  static String takeFirst(int n) => 'Ambil $n pertama';
  static const cancel = 'Batal';
  static const mixedTitle = 'Satu pesan hanya satu jenis';
  static const mixedBody =
      'Dokumen, foto, dan audio dikirim di pesan terpisah.';
  static const keep = 'Pertahankan';
  static const replace = 'Ganti lampiran';
  static const full = 'Sudah penuh. Hapus satu dulu.';
  static const permissionBlocked =
      'Izin ditolak. Buka Pengaturan HP untuk mengizinkannya.';
  static String uploading(int done, int count) =>
      'Mengunggah $done dari $count';
  static const uploadCancel = 'Batal';
  static const uploadCancelled = 'Tidak jadi dikirim.';
  static const uploadReturn = 'Kembalikan ke kotak tulis';
  static const returnBlocked = 'Kosongkan kotak tulis dulu.';
  static const rewriteNoAttachment =
      'Hanya teks yang disalin. Pilih lampiran lagi.';
  static const fileTypeGeneric = 'Berkas';

  // D10: berbagi dari aplikasi lain.
  static const sharePairFirst = 'Hubungkan HP dulu, lalu bagikan lagi.';
  static const shareNoFiles = 'Server belum menerima berkas. Gunakan Telegram.';
  static const shareDraftTitle = 'Kotak tulis sudah berisi';
  static const shareKeepDraft = 'Pertahankan draf';
  static const shareAppend = 'Tambahkan di bawah draf';
}

/// Ukuran berkas untuk tampilan: "1,2 MB", "340 KB", "12 B".
String formatBytes(int bytes) {
  String one(double v) {
    final s = v.toStringAsFixed(v >= 10 ? 0 : 1);
    return s.endsWith(',0') || s.endsWith('.0')
        ? s.substring(0, s.length - 2)
        : s.replaceAll('.', ',');
  }

  if (bytes >= 1024 * 1024) return '${one(bytes / (1024 * 1024))} MB';
  if (bytes >= 1024) return '${one(bytes / 1024)} KB';
  return '$bytes B';
}

/// Nama jenis untuk label dan pembaca layar.
String kindLabel(AttachmentKind kind) => switch (kind) {
  AttachmentKind.pdf => 'PDF',
  AttachmentKind.image => 'foto',
  AttachmentKind.spreadsheet => 'spreadsheet',
  AttachmentKind.audio => 'audio',
  AttachmentKind.other => 'berkas',
};

HyeraIconData kindIcon(AttachmentKind kind) => switch (kind) {
  AttachmentKind.image => HyeraIcons.image,
  _ => HyeraIcons.doc,
};

/// Memotong di tengah agar ekstensi tetap terbaca ("Laporan Bul….pdf").
String middleEllipsis(String name, {int max = 28}) {
  if (name.length <= max) return name;
  final dot = name.lastIndexOf('.');
  final ext = dot > 0 && name.length - dot <= 6 ? name.substring(dot) : '';
  final room = max - ext.length - 1;
  if (room < 4) return '${name.substring(0, max - 1)}…';
  return '${name.substring(0, room)}…$ext';
}

/// Pratinjau foto dari salinan lokal; HEIC atau gambar yang tak bisa
/// didekode memakai ikon gambar + nama (D8 "HEIC tanpa pratinjau").
class _Thumb extends StatelessWidget {
  const _Thumb({required this.path, required this.size});

  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Center(
      child: HyeraIcon(
        HyeraIcons.image,
        size: 28,
        color: scheme.onSurfaceVariant,
      ),
    );
    final p = path;
    final lower = p?.toLowerCase() ?? '';
    if (p == null || lower.endsWith('.heic') || lower.endsWith('.heif')) {
      return fallback;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(SanctuaryRadius.small),
      child: Image.file(
        File(p),
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 3).round(),
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// Baki lampiran di atas kotak tulis (D8): ikon jenis atau gambar, nama
/// (potong tengah), ukuran, ✕ per item. Tidak ada byte yang dikirim di sini.
class AttachmentTrayView extends StatelessWidget {
  const AttachmentTrayView({
    super.key,
    required this.items,
    required this.onRemove,
  });

  final List<PickedAttachment> items;
  final void Function(PickedAttachment) onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SanctuarySpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in items)
              _TrayItem(item: item, onRemove: () => onRemove(item)),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SanctuarySpacing.xs,
                vertical: SanctuarySpacing.xxs,
              ),
              child: Text(
                '${AttachCopy.privacy} ${AttachCopy.driveCopy}',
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

class _TrayItem extends StatelessWidget {
  const _TrayItem({required this.item, required this.onRemove});

  final PickedAttachment item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isImage = item.kind == AttachmentKind.image;
    return Semantics(
      container: true,
      label: AttachCopy.semantics(
        item.name,
        kindLabel(item.kind),
        formatBytes(item.size),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: isImage
                ? _Thumb(path: item.path, size: 56)
                : Center(
                    child: HyeraIcon(
                      kindIcon(item.kind),
                      size: 28,
                      color: scheme.primary,
                    ),
                  ),
          ),
          const SizedBox(width: SanctuarySpacing.xs),
          Expanded(
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    middleEllipsis(item.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    '${kindLabel(item.kind)} · ${formatBytes(item.size)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: AttachCopy.remove(item.name),
            constraints: const BoxConstraints(
              minWidth: AppSizes.minTouchTarget,
              minHeight: AppSizes.minTouchTarget,
            ),
            onPressed: onRemove,
            icon: const HyeraIcon(HyeraIcons.close),
          ),
        ],
      ),
    );
  }
}

/// Lampiran di dalam bubble pesan: thumbnail hanya selama salinan lokal ada,
/// selebihnya ikon jenis + nama + ukuran (riwayat: tanpa buka/unduh).
class BubbleAttachments extends StatelessWidget {
  const BubbleAttachments({
    super.key,
    required this.attachments,
    this.progress,
    this.onCancel,
  });

  final List<ChatAttachment> attachments;

  /// Unggah sedang berjalan: bilah byte nyata + "2 dari 3" + Batal.
  final UploadProgress? progress;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    final p = progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in attachments)
          if (isVoiceNote(a))
            Padding(
              padding: const EdgeInsets.only(bottom: SanctuarySpacing.xxs),
              child: VoiceNoteBubble(attachment: a),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: SanctuarySpacing.xxs),
              child: Semantics(
                container: true,
                label: AttachCopy.semantics(
                  a.name,
                  kindLabel(a.kind),
                  formatBytes(a.size),
                ),
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      if (a.kind == AttachmentKind.image && a.localPath != null)
                        _Thumb(path: a.localPath, size: 56)
                      else
                        HyeraIcon(kindIcon(a.kind), size: 24, color: color),
                      const SizedBox(width: SanctuarySpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              middleEllipsis(a.name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: color,
                              ),
                            ),
                            Text(
                              '${kindLabel(a.kind)} · ${formatBytes(a.size)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        if (p != null)
          Padding(
            padding: const EdgeInsets.only(top: SanctuarySpacing.xxs),
            child: Semantics(
              liveRegion: true,
              label: AttachCopy.uploading(p.current, p.count),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(
                    value: p.fraction,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: SanctuarySpacing.xxs),
                  ExcludeSemantics(
                    child: Text(
                      '${AttachCopy.uploading(p.current, p.count)} · '
                      '${(p.fraction * 100).round()}%',
                      style: theme.textTheme.labelSmall?.copyWith(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Lampiran yang tampil sebagai voice note (D9): rekaman mic App, atau audio
/// dari riwayat server (gateway tidak membedakan jenis pesan, §4.4c R14).
bool isVoiceNote(ChatAttachment a) =>
    a.kind == AttachmentKind.audio && (a.isVoice || a.uploadKey == null);

/// Pilihan di sheet tambah lampiran.
enum AttachSource { camera, gallery, files }

Future<T?> _showSheet<T>(BuildContext context, WidgetBuilder builder) =>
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

/// Sheet **Galeri · Berkas** (D8 + W4; kamera kini ikon sendiri di kolom
/// tulis). Izin diminta oleh pemilih saat dipilih, bukan di sini.
Future<AttachSource?> showAttachSheet(
  BuildContext context, {
  required UploadLimits limits,
}) => _showSheet<AttachSource>(context, (ctx) {
  final theme = Theme.of(ctx);
  Widget option(AttachSource s, HyeraIconData icon, String label) =>
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: ListTile(
          leading: HyeraIcon(icon, color: theme.colorScheme.primary),
          title: Text(label, style: theme.textTheme.bodyLarge),
          onTap: () => Navigator.of(ctx).pop(s),
        ),
      );
  return SafeArea(
    top: false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SanctuarySpacing.screen,
          ),
          child: Semantics(
            header: true,
            child: Text(AttachCopy.add, style: theme.textTheme.titleMedium),
          ),
        ),
        option(AttachSource.gallery, HyeraIcons.image, AttachCopy.gallery),
        option(AttachSource.files, HyeraIcons.doc, AttachCopy.files),
        Padding(
          padding: const EdgeInsets.all(SanctuarySpacing.screen),
          child: Text(
            AttachCopy.limits(
              limits.maxImagesPerMessage,
              limits.maxUploadBytes ~/ (1024 * 1024),
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
});

/// Sheet keputusan dua pilihan (D8: foto terlalu banyak, campuran jenis).
/// `true` = pilihan kedua (Ambil N pertama / Ganti lampiran); menutup dengan
/// cara apa pun = pilihan pertama yang tidak mengubah apa pun.
Future<bool> showAttachDecisionSheet(
  BuildContext context, {
  required String title,
  required String body,
  required String safeLabel,
  required String changeLabel,
}) async {
  final changed = await _showSheet<bool>(context, (ctx) {
    final theme = Theme.of(ctx);
    Widget action(String label, bool change) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: ListTile(
        autofocus: !change,
        title: Text(label, style: theme.textTheme.bodyLarge),
        onTap: () => Navigator.of(ctx).pop(change),
      ),
    );
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SanctuarySpacing.screen,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(body, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          action(safeLabel, false),
          action(changeLabel, true),
          const SizedBox(height: SanctuarySpacing.xs),
        ],
      ),
    );
  });
  return changed ?? false;
}
