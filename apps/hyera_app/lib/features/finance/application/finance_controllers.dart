import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/session/session_controller.dart';
import '../../demo/sample_mode.dart';
import '../data/finance_repository.dart';
import '../data/sample_finance_repository.dart';
import '../domain/finance_models.dart';

/// Repository Finance mentah (tanpa cache). Mode contoh memakai fixture
/// terisolasi dan **bukan** fallback bila produksi gagal. Build tanpa server:
/// fitur tidak tersedia. Test yang ingin memakai cache menimpa provider ini.
final financeBackendRepositoryProvider = Provider<FinanceRepository>((ref) {
  if (ref.watch(sampleModeProvider)) return SampleFinanceRepository();
  final inner =
      ref.watch(appConfigProvider).repositoryMode == RepositoryMode.server
      ? HttpFinanceRepository(ref.watch(hyeraDioProvider))
      : const DisabledFinanceRepository();
  return SessionAwareFinanceRepository(
    inner,
    onUnauthorized: () => ref.read(sessionProvider.notifier).onUnauthorized(),
  );
});

/// Jam cache Finance; test menimpanya.
final financeCacheClockProvider = Provider<DateTime Function()>(
  (_) => DateTime.now,
);

/// Repository yang dipakai Home dan S08: cache memori bersama + single-flight
/// (app-v0.4.1). Dibangun ulang, dan cache dibuang, saat status sesi berubah
/// (login, logout, `401`) atau Mode contoh berganti. Mode contoh tanpa cache.
final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  ref.watch(sessionProvider.select((s) => s.status));
  final backend = ref.watch(financeBackendRepositoryProvider);
  if (ref.watch(sampleModeProvider)) return backend;
  final cache = CachingFinanceRepository(
    backend,
    now: ref.watch(financeCacheClockProvider),
  );
  ref.onDispose(cache.dispose);
  return cache;
});

/// Hasil tarik-untuk-muat-ulang (A2) → teks di UI.
enum RefreshOutcome { updated, cached, loaded, rateLimited, failed }

ApiFailure _asFailure(Object e) =>
    e is ApiFailure ? e : ApiFailure.fromCode(ApiErrorCode.unknown);

bool _signedIn(Ref ref) =>
    ref.watch(sessionProvider.select((s) => s.status)) ==
    SessionStatus.signedIn;

RefreshOutcome _outcomeOf(DateTime? before, DateTime now) {
  if (before == null) return RefreshOutcome.loaded;
  return before == now ? RefreshOutcome.cached : RefreshOutcome.updated;
}

RefreshOutcome _failureOutcome(ApiFailure f) =>
    f.code == ApiErrorCode.rateLimited
    ? RefreshOutcome.rateLimited
    : RefreshOutcome.failed;

/// Keadaan satu bagian baca. [data] tetap ada selama muat ulang atau saat
/// muat ulang gagal (konten valid tidak diganti); [error] pada [data] != null
/// berarti muat ulang gagal.
class ReadState<T> {
  const ReadState({
    this.data,
    this.loading = false,
    this.refreshing = false,
    this.error,
  });

  final ReadEnvelope<T>? data;
  final bool loading;
  final bool refreshing;
  final ApiFailure? error;
}

/// Dasar pengendali baca: muat awal otomatis, `retry`, dan `refresh`.
/// Dibuang saat layar Finance ditinggalkan (autoDispose) dan saat sesi
/// berubah, sehingga data tidak bertahan di memori.
abstract class ReadNotifier<T> extends Notifier<ReadState<T>> {
  Future<ReadEnvelope<T>> fetch({required bool noCache});

  @override
  ReadState<T> build() {
    if (!_signedIn(ref)) return const ReadState();
    Future.microtask(load);
    return const ReadState(loading: true);
  }

  Future<void> load() async {
    state = const ReadState(loading: true);
    try {
      final env = await fetch(noCache: false);
      if (ref.mounted) state = ReadState(data: env);
    } catch (e) {
      if (ref.mounted) state = ReadState(error: _asFailure(e));
    }
  }

  /// Tarik-untuk-muat-ulang: melewati cache server, mempertahankan konten.
  Future<RefreshOutcome> refresh() async {
    final before = state.data;
    if (before == null) {
      await load();
      return state.data == null
          ? _failureOutcome(state.error ?? ApiFailure.fromCode('unknown'))
          : RefreshOutcome.loaded;
    }
    state = ReadState(data: before, refreshing: true);
    try {
      final env = await fetch(noCache: true);
      if (!ref.mounted) return RefreshOutcome.failed;
      state = ReadState(data: env);
      return _outcomeOf(before.generatedAt, env.generatedAt);
    } catch (e) {
      final f = _asFailure(e);
      if (ref.mounted) state = ReadState(data: before, error: f);
      return _failureOutcome(f);
    }
  }
}

class SummaryNotifier extends ReadNotifier<SummaryPayload> {
  SummaryNotifier(this.period);

  final FinancePeriod period;

  @override
  Future<ReadEnvelope<SummaryPayload>> fetch({required bool noCache}) =>
      ref.read(financeRepositoryProvider).summary(period, noCache: noCache);
}

final financeSummaryProvider = NotifierProvider.autoDispose
    .family<SummaryNotifier, ReadState<SummaryPayload>, FinancePeriod>(
      SummaryNotifier.new,
    );

class PortfolioNotifier extends ReadNotifier<PortfolioPayload> {
  @override
  Future<ReadEnvelope<PortfolioPayload>> fetch({required bool noCache}) =>
      ref.read(financeRepositoryProvider).portfolio(noCache: noCache);
}

final financePortfolioProvider =
    NotifierProvider.autoDispose<
      PortfolioNotifier,
      ReadState<PortfolioPayload>
    >(PortfolioNotifier.new);

/// Periode terpilih di S08 (memori saja).
class FinancePeriodNotifier extends Notifier<FinancePeriod> {
  @override
  FinancePeriod build() => FinancePeriod.thisMonth;

  void select(FinancePeriod p) => state = p;
}

final financePeriodProvider =
    NotifierProvider.autoDispose<FinancePeriodNotifier, FinancePeriod>(
      FinancePeriodNotifier.new,
    );

// --- Transaksi berhalaman --------------------------------------------------

class TransactionsState {
  const TransactionsState({
    this.first,
    this.items = const [],
    this.nextCursor,
    this.loading = false,
    this.refreshing = false,
    this.error,
    this.loadingMore = false,
    this.moreFailed = false,
    this.reloadingStale = false,
    this.staleNotice,
  });

  /// Amplop halaman pertama (kesegaran, `partial`, `empty`).
  final ReadEnvelope<TransactionsPayload>? first;
  final List<FinanceTransaction> items;
  final String? nextCursor;
  final bool loading;
  final bool refreshing;
  final ApiFailure? error;
  final bool loadingMore;
  final bool moreFailed;
  final bool reloadingStale;

  /// `true` = daftar dimuat ulang dari awal setelah `409 stale_cursor`;
  /// `false` = pemuatan ulang itu gagal; `null` = tidak ada pemberitahuan.
  final bool? staleNotice;

  bool get ended => first != null && nextCursor == null;

  TransactionsState copyWith({
    bool? loadingMore,
    bool? moreFailed,
    bool? reloadingStale,
    bool? refreshing,
    ApiFailure? error,
    bool clearError = false,
    bool? staleNotice,
    bool clearStaleNotice = false,
  }) => TransactionsState(
    first: first,
    items: items,
    nextCursor: nextCursor,
    loading: loading,
    refreshing: refreshing ?? this.refreshing,
    error: clearError ? null : (error ?? this.error),
    loadingMore: loadingMore ?? this.loadingMore,
    moreFailed: moreFailed ?? this.moreFailed,
    reloadingStale: reloadingStale ?? this.reloadingStale,
    staleNotice: clearStaleNotice ? null : (staleNotice ?? this.staleNotice),
  );
}

class TransactionsNotifier extends Notifier<TransactionsState> {
  TransactionsNotifier(this.period);

  final FinancePeriod period;

  static const pageSize = 30;

  @override
  TransactionsState build() {
    if (!_signedIn(ref)) return const TransactionsState();
    Future.microtask(load);
    return const TransactionsState(loading: true);
  }

  FinanceRepository get _repo => ref.read(financeRepositoryProvider);

  TransactionsState _fromFirst(
    ReadEnvelope<TransactionsPayload> env, {
    bool? staleNotice,
  }) => TransactionsState(
    first: env,
    items: env.payload?.items ?? const [],
    nextCursor: env.payload?.nextCursor,
    staleNotice: staleNotice,
  );

  Future<void> load() async {
    state = const TransactionsState(loading: true);
    try {
      final env = await _repo.transactions(period, limit: pageSize);
      if (ref.mounted) state = _fromFirst(env);
    } catch (e) {
      if (ref.mounted) state = TransactionsState(error: _asFailure(e));
    }
  }

  Future<RefreshOutcome> refresh() async {
    final before = state.first;
    if (before == null) {
      await load();
      return state.first == null
          ? RefreshOutcome.failed
          : RefreshOutcome.loaded;
    }
    state = state.copyWith(refreshing: true, clearError: true);
    try {
      final env = await _repo.transactions(
        period,
        limit: pageSize,
        noCache: true,
      );
      if (!ref.mounted) return RefreshOutcome.failed;
      state = _fromFirst(env);
      return _outcomeOf(before.generatedAt, env.generatedAt);
    } catch (e) {
      final f = _asFailure(e);
      if (ref.mounted) state = state.copyWith(refreshing: false, error: f);
      return _failureOutcome(f);
    }
  }

  /// Halaman berikutnya. `409 stale_cursor`: hentikan paging, jangan campur
  /// halaman lama dan baru, muat ulang dari awal sekali (tanpa loop).
  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.loadingMore || state.reloadingStale) return;
    state = state.copyWith(loadingMore: true, moreFailed: false);
    try {
      final env = await _repo.transactions(
        period,
        cursor: cursor,
        limit: pageSize,
      );
      if (!ref.mounted) return;
      final page = env.payload;
      state = TransactionsState(
        first: state.first,
        items: [...state.items, ...?page?.items],
        nextCursor: page?.nextCursor,
      );
    } catch (e) {
      if (!ref.mounted) return;
      final f = _asFailure(e);
      if (f.code == ApiErrorCode.staleCursor) {
        await _reloadAfterStale();
      } else {
        state = state.copyWith(loadingMore: false, moreFailed: true);
      }
    }
  }

  Future<void> _reloadAfterStale() async {
    state = state.copyWith(loadingMore: false, reloadingStale: true);
    try {
      final env = await _repo.transactions(
        period,
        limit: pageSize,
        noCache: true,
      );
      if (ref.mounted) state = _fromFirst(env, staleNotice: true);
    } catch (_) {
      if (ref.mounted) {
        state = TransactionsState(
          first: state.first,
          items: state.items,
          nextCursor: null,
          staleNotice: false,
        );
      }
    }
  }

  void dismissStaleNotice() {
    if (state.staleNotice != null) {
      state = state.copyWith(clearStaleNotice: true);
    }
  }
}

final financeTransactionsProvider = NotifierProvider.autoDispose
    .family<TransactionsNotifier, TransactionsState, FinancePeriod>(
      TransactionsNotifier.new,
    );

/// Detail satu transaksi (S08a). Dibuang saat sheet ditutup.
final financeTransactionProvider = FutureProvider.autoDispose
    .family<ReadEnvelope<FinanceTransaction>, String>(
      (ref, id) => ref.read(financeRepositoryProvider).transaction(id),
    );
