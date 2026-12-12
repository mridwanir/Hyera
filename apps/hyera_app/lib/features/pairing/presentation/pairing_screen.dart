import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/backend/mock_hyera_repository.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/session/pairing_code.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/hyera_persona.dart';
import '../../../core/widgets/sanctuary_background.dart';

/// Nama perangkat bawaan. Model HP tidak bisa dibaca tanpa plugin tambahan
/// (F-APP-10), jadi pengguna bisa mengubahnya.
const defaultDeviceName = 'HP Android';

/// Tinggi layar efektif minimum (dp) agar persona ditampilkan di Pairing.
const _minHeightForHero = 700.0;

class PairingScreen extends ConsumerStatefulWidget {
  const PairingScreen({super.key});

  @override
  ConsumerState<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends ConsumerState<PairingScreen> {
  final _code = TextEditingController();
  final _name = TextEditingController(text: defaultDeviceName);
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  String? get _normalizedCode => PairingCode.normalize(_code.text);

  String get _trimmedName => _name.text.trim();

  bool get _nameValid => _trimmedName.isNotEmpty && _trimmedName.length <= 40;

  bool get _canSubmit => !_busy && _normalizedCode != null && _nameValid;

  Future<void> _scan() async {
    final code = await context.push<String>(AppRoutes.pairingScan);
    if (code == null || !mounted) return;
    _code.text = PairingCode.display(code);
    await _submit();
  }

  Future<void> _submit() async {
    final code = _normalizedCode;
    if (code == null || !_nameValid || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .pair(code: code, deviceName: _trimmedName);
    } on ApiFailure catch (f) {
      if (!mounted) return;
      final wait = f.retryAfter;
      setState(
        () => _error = wait == null
            ? f.safeMessage
            : '${f.safeMessage} Coba lagi dalam ${formatWait(wait)}.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _issueDemoCode(MockHyeraRepository mock) {
    _code.text = mock.issuePairingCode();
  }

  @override
  Widget build(BuildContext context) {
    final notice = ref.watch(sessionProvider.select((s) => s.notice));
    final base = ref.watch(baseRepositoryProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SanctuaryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Hubungkan HP')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.all(SanctuarySpacing.screen),
            children: [
              // Persona hanya bila ruang cukup (layar pendek / keyboard
              // terbuka tetap memprioritaskan form).
              if (MediaQuery.sizeOf(context).height -
                      MediaQuery.viewInsetsOf(context).bottom >=
                  _minHeightForHero) ...[
                const Center(child: HyeraPersona(size: 128, showHalo: true)),
                const SizedBox(height: SanctuarySpacing.md),
              ],
              if (notice != null) ...[
                Card(
                  color: scheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      notice,
                      style: TextStyle(color: scheme.onSecondaryContainer),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(
                'Minta owner menjalankan "python -m gateway pair" di server, '
                'lalu pindai QR-nya. Kode berlaku 10 menit dan hanya sekali '
                'pakai.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _busy ? null : _scan,
                icon: const HyeraIcon(HyeraIcons.scan),
                label: const Text('Pindai QR'),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Atau ketik kode', style: textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: 'Kode pairing',
                  hintText: 'XXXX-XXXX',
                  errorText: _code.text.isNotEmpty && _normalizedCode == null
                      ? 'Kode terdiri dari 8 huruf/angka'
                      : null,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _name,
                maxLength: 40,
                decoration: InputDecoration(
                  labelText: 'Nama perangkat',
                  errorText: _nameValid ? null : 'Isi 1–40 karakter',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: _canSubmit ? _submit : null,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Hubungkan'),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HyeraIcon(
                        HyeraIcons.alert,
                        color: scheme.error,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (base is MockHyeraRepository) ...[
                const SizedBox(height: AppSpacing.xl),
                Card(
                  child: ListTile(
                    leading: const HyeraIcon(HyeraIcons.flask),
                    title: const Text('Mode demo'),
                    subtitle: const Text(
                      'Tidak terhubung ke server. Buat kode demo (meniru CLI '
                      'owner) untuk mencoba pairing.',
                    ),
                    trailing: TextButton(
                      onPressed: () => _issueDemoCode(base),
                      child: const Text('Buat kode'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
