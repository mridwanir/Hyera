import '../../../core/backend/models.dart';

/// Satu berkas di baki lampiran (D8): salinan lokal sementara, sudah lolos
/// cek ukuran dan jenis. Tidak ada byte yang keluar dari HP sebelum Kirim.
class PickedAttachment {
  const PickedAttachment({
    required this.id,
    required this.name,
    required this.mime,
    required this.size,
    required this.kind,
    required this.path,
    this.durationMs,
    this.isVoice = false,
  });

  /// ID lokal (kunci widget); bukan `upload_id`.
  final String id;
  final String name;
  final String mime;
  final int size;
  final AttachmentKind kind;

  /// Salinan sementara di cache App; dihapus setelah terkirim, dibatalkan,
  /// dibuang, atau App ditutup (L6).
  final String path;
  final int? durationMs;

  /// Rekaman tombol mic App (D9): dikirim sebagai `type: voice`. Audio dari
  /// Berkas tetap `attachment`.
  final bool isVoice;

  AttachmentGroup get group => groupOf(kind);

  static AttachmentGroup groupOf(AttachmentKind kind) => switch (kind) {
    AttachmentKind.image => AttachmentGroup.images,
    AttachmentKind.audio => AttachmentGroup.audio,
    _ => AttachmentGroup.document,
  };
}

/// Satu pesan = 1 dokumen, ATAU 1–5 foto, ATAU 1 audio (§4.2).
enum AttachmentGroup { document, images, audio }

/// Lampiran pada satu giliran chat: dari pesan yang baru dikirim (ada
/// [localPath] selama salinan lokal ada) atau dari riwayat server (metadata).
class ChatAttachment {
  const ChatAttachment({
    required this.name,
    required this.size,
    required this.kind,
    required this.mime,
    this.localPath,
    this.uploadKey,
    this.uploadId,
    this.durationMs,
    this.transcript,
    this.isVoice = false,
  });

  factory ChatAttachment.fromPicked(PickedAttachment p, String uploadKey) =>
      ChatAttachment(
        name: p.name,
        size: p.size,
        kind: p.kind,
        mime: p.mime,
        localPath: p.path,
        uploadKey: uploadKey,
        durationMs: p.durationMs,
        isVoice: p.isVoice,
      );

  factory ChatAttachment.fromServer(Attachment a) => ChatAttachment(
    name: a.name,
    size: a.size,
    kind: a.kind,
    mime: a.mime,
    durationMs: a.durationMs,
    transcript: a.transcript,
  );

  final String name;
  final int size;
  final AttachmentKind kind;
  final String mime;

  /// Salinan lokal; `null` sesudah `202`, setelah dibuang, atau dari riwayat.
  final String? localPath;

  /// `Idempotency-Key` unggah milik giliran ini; dipakai ulang saat Kirim
  /// ulang sebelum `202`. Dibuat baru bila owner memilih ulang berkas (R15).
  final String? uploadKey;
  final String? uploadId;
  final int? durationMs;
  final String? transcript;

  /// Rekaman mic App (hanya pesan lokal; riwayat server tidak membedakan).
  final bool isVoice;

  ChatAttachment copyWith({
    String? uploadId,
    bool clearLocalPath = false,
    bool clearUploadId = false,
  }) => ChatAttachment(
    name: name,
    size: size,
    kind: kind,
    mime: mime,
    localPath: clearLocalPath ? null : localPath,
    uploadKey: uploadKey,
    uploadId: clearUploadId ? null : uploadId ?? this.uploadId,
    durationMs: durationMs,
    transcript: transcript,
    isVoice: isVoice,
  );
}

/// Kemajuan unggah satu giliran: berkas ke-[index] (0-based) dari [count].
class UploadProgress {
  const UploadProgress({
    required this.index,
    required this.count,
    required this.sent,
    required this.total,
  });

  final int index;
  final int count;
  final int sent;
  final int total;

  /// 0..1 untuk berkas yang sedang berjalan.
  double get fraction => total <= 0 ? 0 : (sent / total).clamp(0, 1).toDouble();

  /// Berkas yang sedang diunggah, dihitung dari 1 ("2 dari 3").
  int get current => index + 1;

  UploadProgress copyWith({int? index, int? sent, int? total}) =>
      UploadProgress(
        index: index ?? this.index,
        count: count,
        sent: sent ?? this.sent,
        total: total ?? this.total,
      );
}

/// Label pengganti `text` pesan berlampiran tanpa teks di riwayat (R5);
/// meniru `attachment_label` gateway. Dipakai untuk **menyembunyikan** label
/// itu (bukan menampilkannya dobel di samping lampiran).
String attachmentFallbackLabel(List<Attachment> attachments) {
  final kind = attachments.first.kind;
  if (kind == AttachmentKind.image) {
    return 'Lampiran (${attachments.length} gambar)';
  }
  if (kind == AttachmentKind.audio) return 'Pesan suara';
  return 'Lampiran: ${kind == AttachmentKind.pdf ? 'PDF' : 'spreadsheet'}';
}
