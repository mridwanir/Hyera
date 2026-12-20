import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/session/session_controller.dart';
import '../../finance/application/finance_controllers.dart';
import '../../finance/domain/finance_models.dart';

/// Pembaca malas untuk kartu Keuangan di Home (H1'): **tidak** memuat saat
/// dibangun. [reveal] (ketuk mata) memuat lewat repository bersama, jadi
/// cache memori dan single-flight S08 berlaku. Dua bagian independen.
///
/// Dibuang saat sesi berubah; respons yang datang sesudahnya diabaikan.
abstract class HomeReadNotifier<T> extends Notifier<ReadState<T>> {
  Future<ReadEnvelope<T>> fetch();

  @override
  ReadState<T> build() {
    // Sesi berganti → notifier dibangun ulang dan semua respons lama basi.
    ref.watch(sessionProvider.select((s) => s.status));
    return const ReadState();
  }

  /// Memuat (atau memakai cache). Konten lama tetap tampil selama memuat ulang.
  Future<void> reveal() async {
    if (state.loading || state.refreshing) return;
    if (ref.read(sessionProvider).status != SessionStatus.signedIn) return;
    final before = state.data;
    state = before == null
        ? const ReadState(loading: true)
        : ReadState(data: before, refreshing: true);
    try {
      final env = await fetch();
      if (ref.mounted) state = ReadState(data: env);
    } catch (e) {
      if (!ref.mounted) return;
      final f = e is ApiFailure ? e : ApiFailure.fromCode(ApiErrorCode.unknown);
      state = ReadState(data: before, error: f);
    }
  }
}

class HomeSummaryNotifier extends HomeReadNotifier<SummaryPayload> {
  @override
  Future<ReadEnvelope<SummaryPayload>> fetch() =>
      ref.read(financeRepositoryProvider).summary(FinancePeriod.thisMonth);
}

final homeFinanceSummaryProvider =
    NotifierProvider.autoDispose<
      HomeSummaryNotifier,
      ReadState<SummaryPayload>
    >(HomeSummaryNotifier.new);

class HomePortfolioNotifier extends HomeReadNotifier<PortfolioPayload> {
  @override
  Future<ReadEnvelope<PortfolioPayload>> fetch() =>
      ref.read(financeRepositoryProvider).portfolio();
}

final homeFinancePortfolioProvider =
    NotifierProvider.autoDispose<
      HomePortfolioNotifier,
      ReadState<PortfolioPayload>
    >(HomePortfolioNotifier.new);
