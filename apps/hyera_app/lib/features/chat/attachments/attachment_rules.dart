import '../../../core/backend/models.dart';
import 'attachment_models.dart';

/// Hasil menimbang pilihan baru terhadap isi baki (D8).
sealed class AddPlan {
  const AddPlan();
}

/// Semua masuk baki.
class AddAll extends AddPlan {
  const AddAll(this.items);

  final List<PickedAttachment> items;
}

/// Foto melebihi sisa tempat: tidak ada yang dibuang diam-diam. Owner memilih
/// "Ambil [take] pertama" atau "Batal".
class AddTooManyImages extends AddPlan {
  const AddTooManyImages({
    required this.items,
    required this.take,
    required this.chosen,
    required this.max,
  });

  /// Seluruh pilihan baru.
  final List<PickedAttachment> items;

  /// Jumlah yang muat bila diambil.
  final int take;

  /// Jumlah yang dipilih owner.
  final int chosen;
  final int max;
}

/// Jenis berbeda dari isi baki: "Pertahankan" atau "Ganti lampiran".
class AddMixed extends AddPlan {
  const AddMixed(this.items);

  final List<PickedAttachment> items;
}

/// Baki sudah penuh untuk jenis ini.
class AddFull extends AddPlan {
  const AddFull();
}

/// Aturan satu pesan (§4.2) dengan angka dari `me.limits`.
class AttachmentRules {
  const AttachmentRules(this.limits);

  final UploadLimits limits;

  /// Apakah [items] sudah memenuhi baki untuk jenisnya.
  bool isFull(List<PickedAttachment> items) {
    if (items.isEmpty) return false;
    return switch (items.first.group) {
      AttachmentGroup.images => items.length >= limits.maxImagesPerMessage,
      _ => true,
    };
  }

  /// Menimbang [incoming] (semua sudah lolos cek ukuran dan jenis) terhadap
  /// isi baki [current].
  AddPlan plan(
    List<PickedAttachment> current,
    List<PickedAttachment> incoming,
  ) {
    if (incoming.isEmpty) return const AddAll([]);
    final groups = {for (final i in incoming) i.group};
    if (current.isEmpty) return _fit(const [], incoming, groups);
    if (isFull(current)) {
      // Penuh: pilihan jenis lain tetap ditawari ganti; jenis sama ditolak.
      return groups.length == 1 && groups.first == current.first.group
          ? const AddFull()
          : AddMixed(incoming);
    }
    if (groups.length != 1 || groups.first != current.first.group) {
      return AddMixed(incoming);
    }
    return _fit(current, incoming, groups);
  }

  AddPlan _fit(
    List<PickedAttachment> current,
    List<PickedAttachment> incoming,
    Set<AttachmentGroup> groups,
  ) {
    if (groups.length > 1) return AddMixed(incoming);
    if (groups.first != AttachmentGroup.images) {
      // 1 dokumen / 1 audio.
      return incoming.length == 1 ? AddAll(incoming) : AddMixed(incoming);
    }
    final room = limits.maxImagesPerMessage - current.length;
    if (incoming.length <= room) return AddAll(incoming);
    return AddTooManyImages(
      items: incoming,
      take: room,
      chosen: incoming.length,
      max: limits.maxImagesPerMessage,
    );
  }
}
