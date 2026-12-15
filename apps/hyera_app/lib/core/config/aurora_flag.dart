import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shell Aurora (`app-v0.3.0`). Ditetapkan saat build; bawaan hidup.
/// `--dart-define=HYERA_AURORA=false` membangun tampilan lama. Rollback berarti
/// build baru dengan `versionCode` lebih tinggi.
const auroraShellDefault = bool.fromEnvironment(
  'HYERA_AURORA',
  defaultValue: true,
);

/// Dapat di-override di test.
final auroraShellProvider = Provider<bool>((_) => auroraShellDefault);
