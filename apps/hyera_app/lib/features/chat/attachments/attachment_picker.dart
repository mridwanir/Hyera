import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'attachment_store.dart';

/// Izin kamera ditolak (sistem atau pengguna).
class PickerPermissionDenied implements Exception {
  const PickerPermissionDenied();
}

/// Pemilih berkas sistem. Antarmuka tipis supaya Dart ditest dengan pemilih
/// tiruan; implementasi sungguhan hanya membungkus plugin resmi. Hasil
/// `null`/kosong = dibatalkan (tidak ada perubahan).
abstract interface class AttachmentPicker {
  Future<RawPick?> takePhoto();

  /// Galeri multi-pilih, paling banyak [limit] bila didukung.
  Future<List<RawPick>> pickPhotos({required int limit});

  /// Dokumen atau audio lewat pemilih berkas sistem.
  Future<RawPick?> pickFile();
}

/// MIME dan ekstensi yang dibuka pemilih Berkas (GW23).
const filePickerMimeTypes = [
  'application/pdf',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'application/vnd.ms-excel',
  'text/csv',
  'text/comma-separated-values',
  'audio/mp4',
  'audio/x-m4a',
  'audio/ogg',
  'audio/mpeg',
  'audio/webm',
];
const filePickerExtensions = [
  'pdf', 'xlsx', 'xls', 'csv', 'm4a', 'ogg', 'opus', 'mp3', 'webm', //
];

class SystemAttachmentPicker implements AttachmentPicker {
  SystemAttachmentPicker({ImagePicker? imagePicker})
    : _images = imagePicker ?? ImagePicker();

  final ImagePicker _images;

  @override
  Future<RawPick?> takePhoto() async {
    try {
      final x = await _images.pickImage(source: ImageSource.camera);
      return x == null ? null : await _raw(x);
    } on PlatformException catch (e) {
      if (e.code.contains('denied')) throw const PickerPermissionDenied();
      rethrow;
    }
  }

  @override
  Future<List<RawPick>> pickPhotos({required int limit}) async {
    final List<XFile> files;
    if (limit <= 1) {
      final one = await _images.pickImage(source: ImageSource.gallery);
      files = [?one];
    } else {
      files = await _images.pickMultiImage(limit: limit);
    }
    return [for (final f in files) await _raw(f)];
  }

  @override
  Future<RawPick?> pickFile() async {
    final x = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Dokumen dan audio',
          extensions: filePickerExtensions,
          mimeTypes: filePickerMimeTypes,
        ),
      ],
    );
    return x == null ? null : await _raw(x);
  }

  Future<RawPick> _raw(XFile x) async =>
      RawPick(path: x.path, name: x.name, size: await x.length());
}

final attachmentPickerProvider = Provider<AttachmentPicker>(
  (ref) => SystemAttachmentPicker(),
);
