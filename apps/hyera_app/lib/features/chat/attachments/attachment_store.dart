import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../../../core/backend/models.dart';
import 'attachment_models.dart';
import 'file_sniffer.dart';

/// Berkas mentah dari pemilih atau dari menu Bagikan: salinan sementara yang
/// dibuat plugin/Android di cache. Nama dan ukuran belum dipercaya.
class RawPick {
  const RawPick({required this.path, required this.name, required this.size});

  final String path;
  final String name;
  final int size;
}

/// Alasan satu berkas tidak masuk baki.
enum RejectReason { tooLarge, unsupported, unreadable }

class RejectedPick {
  const RejectedPick(this.name, this.reason);

  final String name;
  final RejectReason reason;
}

/// Hasil memeriksa pilihan mentah.
class VettedPicks {
  const VettedPicks(this.accepted, this.rejected);

  final List<PickedAttachment> accepted;
  final List<RejectedPick> rejected;
}

/// Pemilik semua salinan lokal lampiran (L6): satu folder di cache App.
/// Berkas pemilih dipindahkan ke sini (bukan disalin dua kali) dan **semua**
/// dihapus saat dibuang, terkirim, App dimulai ulang, atau sesi berakhir.
/// Tidak ada berkas yang ditinggalkan di cache.
class AttachmentStore {
  AttachmentStore({Directory? root, Random? random})
    : _root =
          root ?? Directory('${Directory.systemTemp.path}/hyera_attachments'),
      _random = random ?? Random.secure();

  final Directory _root;
  final Random _random;

  Directory get root => _root;

  /// Memeriksa ukuran **sebelum** apa pun disalin, lalu mengendus jenis dari
  /// isi. Berkas yang ditolak langsung dihapus dari cache. Berkas yang lolos
  /// dipindahkan ke folder milik store. Nama dan MIME dari pengirim tidak
  /// dipakai untuk menentukan jenis.
  Future<VettedPicks> vet(List<RawPick> picks, UploadLimits limits) async {
    final accepted = <PickedAttachment>[];
    final rejected = <RejectedPick>[];
    for (final pick in picks) {
      final file = File(pick.path);
      final int size;
      try {
        size = await file.length();
      } on FileSystemException {
        rejected.add(RejectedPick(pick.name, RejectReason.unreadable));
        continue;
      }
      if (size > limits.maxUploadBytes) {
        await _quietDelete(file);
        rejected.add(RejectedPick(pick.name, RejectReason.tooLarge));
        continue;
      }
      final Uint8List head;
      try {
        head = await _readHead(file);
      } on FileSystemException {
        await _quietDelete(file);
        rejected.add(RejectedPick(pick.name, RejectReason.unreadable));
        continue;
      }
      final type = sniffFile(head, pick.name);
      if (type == null || size == 0) {
        await _quietDelete(file);
        rejected.add(RejectedPick(pick.name, RejectReason.unsupported));
        continue;
      }
      final id = _newId();
      final String moved;
      try {
        moved = await _adopt(file, id, pick.name);
      } on FileSystemException {
        await _quietDelete(file);
        rejected.add(RejectedPick(pick.name, RejectReason.unreadable));
        continue;
      }
      accepted.add(
        PickedAttachment(
          id: id,
          name: _cleanName(pick.name),
          mime: type.mime,
          size: size,
          kind: type.kind,
          path: moved,
        ),
      );
    }
    return VettedPicks(accepted, rejected);
  }

  /// Menghapus satu salinan lokal (dan folder kosongnya).
  Future<void> delete(String path) async {
    final file = File(path);
    await _quietDelete(file);
    final dir = file.parent;
    if (dir.path != _root.path && dir.path.startsWith(_root.path)) {
      try {
        if (dir.existsSync() && (await dir.list().isEmpty)) {
          await dir.delete();
        }
      } on FileSystemException {
        // Dibersihkan saat sapu berikutnya.
      }
    }
  }

  Future<void> deleteAll(Iterable<PickedAttachment> items) async {
    for (final i in items) {
      await delete(i.path);
    }
  }

  /// Menyapu seluruh folder lampiran (App dimulai/ditutup, logout).
  Future<void> sweepAll() async {
    try {
      if (_root.existsSync()) await _root.delete(recursive: true);
    } on FileSystemException {
      // Sapu berikutnya mencoba lagi.
    }
  }

  /// Jumlah berkas yang masih ada (untuk test L6).
  Future<int> fileCount() async {
    if (!_root.existsSync()) return 0;
    return _root.list(recursive: true).where((e) => e is File).length;
  }

  Future<Uint8List> _readHead(File file) async {
    final raf = await file.open();
    try {
      return await raf.read(sniffHeadBytes);
    } finally {
      await raf.close();
    }
  }

  /// Memindahkan [file] ke `<root>/<id>/<nama>`; `rename` murah karena sama-
  /// sama di cache, dengan salinan sebagai cadangan lintas volume.
  Future<String> _adopt(File file, String id, String name) async {
    final dir = await Directory('${_root.path}/$id').create(recursive: true);
    final target = '${dir.path}/${_safeFileName(name)}';
    try {
      await file.rename(target);
    } on FileSystemException {
      await file.copy(target);
      await _quietDelete(file);
    }
    return target;
  }

  Future<void> _quietDelete(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      // Sapu berikutnya.
    }
  }

  String _newId() => List.generate(
    8,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  static String _safeFileName(String name) {
    final base = name.replaceAll('\\', '/').split('/').last;
    final cleaned = base.replaceAll(RegExp(r'[\x00-\x1f<>:"|?*]'), '_').trim();
    return cleaned.isEmpty || cleaned == '.' || cleaned == '..'
        ? 'berkas'
        : cleaned.length > 100
        ? cleaned.substring(cleaned.length - 100)
        : cleaned;
  }

  /// Nama tampil: nama dasar dari pengirim, tanpa jalur dan karakter kontrol.
  static String _cleanName(String name) {
    final base = name.replaceAll('\\', '/').split('/').last.trim();
    final printable = base.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '');
    if (printable.isEmpty) return 'berkas';
    return printable.length > 200
        ? printable.substring(printable.length - 200)
        : printable;
  }
}

/// Pesan penolakan berkas (copy `aurora.attachTooLarge` dan
/// `attachUnsupported`), maks MB dari `me.limits`.
String rejectionMessage(RejectedPick r, UploadLimits limits) =>
    switch (r.reason) {
      RejectReason.tooLarge =>
        '${r.name} lebih dari ${limits.maxUploadBytes ~/ (1024 * 1024)} MB.',
      RejectReason.unsupported =>
        'HYERA App belum bisa mengirim jenis berkas ini.',
      RejectReason.unreadable => '${r.name} tidak bisa dibaca.',
    };
