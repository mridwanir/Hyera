import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences/bool_preference.dart';

const sampleModeKey = 'hyera_sample_mode';

/// "Tampilkan data contoh": mati secara bawaan, disimpan di HP. Hanya
/// mengubah isi layar; data contoh tidak pernah masuk repository.
final sampleModeProvider = NotifierProvider<BoolPreferenceNotifier, bool>(
  () => BoolPreferenceNotifier(sampleModeKey),
);
