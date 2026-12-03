import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

void main() {
  runApp(
    // Auto-retry bawaan Riverpod 3 dimatikan: request ke backend hanya
    // diulang atas aksi pengguna ("Coba lagi"), bukan diam-diam.
    ProviderScope(retry: (_, _) => null, child: const HyeraApp()),
  );
}
