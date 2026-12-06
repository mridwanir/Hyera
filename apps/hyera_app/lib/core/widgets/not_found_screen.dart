import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'sanctuary_background.dart';
import 'state_views.dart';

/// Halaman 404 untuk rute tidak dikenal (mis. deep link salah).
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SanctuaryBackground(
      clouds: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Halaman tidak ditemukan')),
        body: ErrorView(
          title: 'Halaman tidak ditemukan',
          message: 'Alamat yang dibuka tidak tersedia di aplikasi ini.',
          onRetry: () => context.go('/'),
        ),
      ),
    );
  }
}
