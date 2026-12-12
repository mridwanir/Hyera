import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import 'hyera_icons.dart';

/// Kerangka bersama untuk tiga state: ikon/indikator, judul, pesan, aksi.
class _StateLayout extends StatelessWidget {
  const _StateLayout({
    required this.leading,
    required this.title,
    this.message,
    this.action,
  });

  final Widget leading;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              message!,
              style: textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action!,
          ],
        ],
      ),
    );
    // Di area tinggi terbatas (layar penuh): tengah + bisa digulir.
    // Di dalam list (tinggi tak terbatas): ukuran mengikuti isi.
    return LayoutBuilder(
      builder: (context, constraints) => constraints.hasBoundedHeight
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: content,
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(child: content),
            ),
    );
  }
}

/// Lingkaran lembut di belakang ikon state (kosong/error).
class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.background, required this.child});

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: background),
      child: SizedBox.square(dimension: 72, child: Center(child: child)),
    );
  }
}

/// State loading dengan label aksesibilitas.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Memuat…'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: label,
      child: _StateLayout(
        leading: const CircularProgressIndicator(),
        title: label,
      ),
    );
  }
}

/// State kosong. Kosong berarti sumber berhasil dibaca dan memang tidak
/// ada data; berbeda dari error ("error bukan nol").
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    this.message,
    this.icon = HyeraIcons.inbox,
    this.action,
  });

  final String title;
  final String? message;
  final HyeraIconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return _StateLayout(
      leading: _IconBadge(
        background: Theme.of(context).colorScheme.primaryContainer,
        child: HyeraIcon(
          icon,
          size: 36,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
          semanticLabel: 'Kosong',
        ),
      ),
      title: title,
      message: message,
      action: action,
    );
  }
}

/// State error dengan pesan aman (tanpa detail teknis) dan tombol coba lagi.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    this.title = 'Terjadi kesalahan',
    required this.message,
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: _StateLayout(
        leading: _IconBadge(
          background: Theme.of(context).colorScheme.errorContainer,
          child: HyeraIcon(
            HyeraIcons.alert,
            size: 36,
            color: Theme.of(context).colorScheme.error,
            semanticLabel: 'Error',
          ),
        ),
        title: title,
        message: message,
        action: onRetry == null
            ? null
            : FilledButton.icon(
                onPressed: onRetry,
                icon: const HyeraIcon(HyeraIcons.retry),
                label: const Text('Coba lagi'),
              ),
      ),
    );
  }
}

/// Memetakan [AsyncValue] ke tiga state standar. [isEmpty] menentukan
/// kapan data sukses dianggap kosong.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    required this.empty,
    this.isEmpty,
    this.errorMessage = 'Data belum bisa dimuat. Coba lagi sebentar lagi.',
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget empty;
  final bool Function(T data)? isEmpty;
  final String errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: LoadingView.new,
      error: (_, _) => ErrorView(message: errorMessage, onRetry: onRetry),
      data: (d) => (isEmpty?.call(d) ?? false) ? empty : data(d),
    );
  }
}
