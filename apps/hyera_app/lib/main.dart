import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/chat/attachments/attachment_store.dart';

void main() {
  // L6: salinan lampiran yang tertinggal dari proses sebelumnya (App ditutup
  // atau dimatikan sistem) dibuang sebelum apa pun dipakai.
  unawaited(AttachmentStore().sweepAll());
  runApp(
    // Auto-retry bawaan Riverpod 3 dimatikan: request ke backend hanya
    // diulang atas aksi pengguna ("Coba lagi"), bukan diam-diam.
    ProviderScope(retry: (_, _) => null, child: const HyeraApp()),
  );
}
