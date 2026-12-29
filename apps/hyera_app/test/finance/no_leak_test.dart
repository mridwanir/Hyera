// app-v0.4.0 §3: tanpa data Finance di log, diagnostik, atau disk.
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/config/app_config.dart';
import 'package:hyera_app/features/finance/data/finance_repository.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';

import '../helpers/fake_server_adapter.dart';

/// Penanda unik di setiap tempat yang bisa bocor: nominal, nama kategori,
/// ref, deskripsi, simbol, dan isi galat.
const _marker = 'ZQ-MARK-7391846520';
const _amount = '987654321';

String _summaryBody() =>
    '''
{"api_contract_version":"v1","schema_version":"finance.summary/1",
 "generated_at":"2026-12-19T10:00:00Z","source_as_of":{"cashflow":null},
 "freshness":"fresh","status":"ok","partial_reasons":[],"safe_error":null,
 "revision":"rev-$_marker","payload":{"period":{"from":"2026-12-01","to":"2026-12-31"},
 "income":{"amount":"$_amount","currency":"IDR","scale":0},
 "expense":{"amount":"0","currency":"IDR","scale":0},
 "net":{"amount":"$_amount","currency":"IDR","scale":0},
 "by_category":[{"name":"$_marker-kategori",
   "income":{"amount":"$_amount","currency":"IDR","scale":0},
   "expense":{"amount":"0","currency":"IDR","scale":0}}],
 "transaction_count":1}}''';

({HttpFinanceRepository repo, FakeServerAdapter server, Dio dio}) _setup(
  Map<String, Object Function(RequestOptions)> routes,
) {
  final server = FakeServerAdapter(routes);
  final dio = buildHyeraDio(
    const AppConfig(apiBaseUrl: 'https://gw.example.test'),
    tokenStore: InMemoryTokenStore()..writeAccessToken('hyr_tokenUjiSintetis'),
    adapter: server,
  );
  return (repo: HttpFinanceRepository(dio), server: server, dio: dio);
}

/// Menangkap semua keluaran `print`/`debugPrint` selama [body].
Future<List<String>> _captureOutput(Future<void> Function() body) async {
  final out = <String>[];
  final previous = debugPrint;
  debugPrint = (message, {wrapWidth}) => out.add(message ?? '');
  try {
    await runZoned(
      body,
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => out.add(line),
      ),
    );
  } finally {
    debugPrint = previous;
  }
  return out;
}

void _expectClean(Iterable<String> texts, {String reason = ''}) {
  for (final t in texts) {
    expect(t, isNot(contains(_marker)), reason: reason);
    expect(t, isNot(contains(_amount)), reason: reason);
  }
}

void main() {
  test('klien tidak punya interceptor log (tidak ada LogInterceptor)', () {
    final s = _setup({});
    expect(s.dio.interceptors.whereType<LogInterceptor>(), isEmpty);
  });

  test('jalur sukses tidak mencetak apa pun', () async {
    final s = _setup({
      'GET /api/v1/finance/summary': (_) => FakeReply(200, _summaryBody()),
    });
    final out = await _captureOutput(() async {
      final env = await s.repo.summary(FinancePeriod.thisMonth);
      // Data memang ada di memori; yang diuji hanya keluaran log.
      expect(env.payload!.income.amount, _amount);
    });
    expect(out, isEmpty);
  });

  group('galat tidak membawa isi respons', () {
    final cases = <String, FakeReply>{
      '500 HTML': const FakeReply(500, '<html>$_marker $_amount</html>'),
      '200 JSON rusak': const FakeReply(200, '{"x":"$_marker $_amount'),
      '200 bukan objek': const FakeReply(200, '["$_marker",$_amount]'),
      '503 tubuh galat berisi angka': const FakeReply(
        503,
        '{"code":"read_unavailable","safe_message":"$_marker $_amount\\nbaris dua",'
        '"correlation_id":"corr-1","retryable":true}',
      ),
      '200 skema salah': FakeReply(
        200,
        _summaryBody().replaceFirst('finance.summary/1', 'finance.summary/9'),
      ),
      '200 amount bukan desimal': FakeReply(
        200,
        _summaryBody().replaceFirst(
          '"amount":"$_amount"',
          '"amount":"$_marker"',
        ),
      ),
    };
    for (final entry in cases.entries) {
      test(entry.key, () async {
        final s = _setup({'GET /api/v1/finance/summary': (_) => entry.value});
        final out = await _captureOutput(() async {
          try {
            await s.repo.summary(FinancePeriod.thisMonth);
            fail('seharusnya gagal');
          } on ApiFailure catch (f) {
            _expectClean([
              f.toString(),
              f.safeMessage,
              f.code,
              '${f.correlationId}',
            ]);
          }
        });
        expect(out, isEmpty);
      });
    }
  });

  test('amplop status=error: pesan Core tidak diteruskan ke UI', () async {
    const body =
        '{"api_contract_version":"v1","schema_version":"finance.summary/1",'
        '"generated_at":"2026-12-19T10:00:00Z","source_as_of":{},'
        '"freshness":"unknown","status":"error","partial_reasons":[],'
        '"safe_error":{"code":"read_unavailable","message":"$_marker $_amount"},'
        '"revision":"","payload":null}';
    final s = _setup({
      'GET /api/v1/finance/summary': (_) => const FakeReply(200, body),
    });
    try {
      await s.repo.summary(FinancePeriod.thisMonth);
      fail('seharusnya gagal');
    } on ApiFailure catch (f) {
      _expectClean([f.toString(), f.safeMessage]);
    }
  });

  test('galat transport (DioException) tidak membawa URL/ref', () async {
    final s = _setup({
      'GET /api/v1/finance/transactions/$_marker': (_) =>
          DioExceptionType.connectionError,
    });
    try {
      await s.repo.transaction(_marker);
      fail('seharusnya gagal');
    } on ApiFailure catch (f) {
      _expectClean([f.toString(), f.safeMessage]);
    }
  });

  test(
    'tidak ada penulisan token/preferensi/disk oleh klien Finance',
    () async {
      final tokens = _SpyTokenStore();
      final server = FakeServerAdapter({
        'GET /api/v1/finance/summary': (_) => FakeReply(200, _summaryBody()),
      });
      final dio = buildHyeraDio(
        const AppConfig(apiBaseUrl: 'https://gw.example.test'),
        tokenStore: tokens,
        adapter: server,
      );
      await HttpFinanceRepository(dio).summary(FinancePeriod.thisMonth);
      expect(tokens.writes, 0);
      expect(tokens.clears, 0);
    },
  );

  group('pemindaian sumber lib/features/finance', () {
    final files = Directory('lib/features/finance')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    test('ada berkas yang dipindai', () => expect(files, isNotEmpty));

    /// Kode saja: baris komentar (`//`, `///`) tidak ikut dipindai.
    String code(File f) => f
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n');

    test('tanpa impor penyimpanan, berkas, atau logging', () {
      const forbidden = [
        'shared_preferences',
        'flutter_secure_storage',
        'bool_preference',
        'token_store',
        'dart:io',
        'path_provider',
        'package:logging',
        'dart:developer',
        'debugPrint',
        'print(',
        'RestorationMixin',
        'RestorableProperty',
        'restorationId',
        'FLAG_SECURE',
        'flag_secure',
      ];
      for (final f in files) {
        final text = code(f);
        for (final token in forbidden) {
          expect(text, isNot(contains(token)), reason: '${f.path}: $token');
        }
      }
    });

    // app-v0.4.2: SATU pengecualian, helper geometri teraudit (rasio untuk
    // menggambar saja; lihat visual_scale_test.dart).
    const geometryHelper = 'features/finance/presentation/visual_scale.dart';
    bool isGeometryHelper(File f) =>
        f.path.replaceAll('\\', '/').endsWith(geometryHelper);

    test('pengecualian pola double tepat satu berkas', () {
      expect(files.where(isGeometryHelper), hasLength(1));
    });

    test('tanpa double/num/NumberFormat untuk angka Finance', () {
      final pattern = RegExp(
        r'\b(double|NumberFormat|num\.parse|double\.parse|int\.parse|toStringAsFixed)\b',
      );
      for (final f in files.where((f) => !isGeometryHelper(f))) {
        // `double.infinity` hanya konstanta tata letak, bukan angka Finance.
        final text = code(f).replaceAll('double.infinity', '');
        expect(pattern.hasMatch(text), isFalse, reason: f.path);
      }
    });
  });
}

class _SpyTokenStore extends InMemoryTokenStore {
  _SpyTokenStore() {
    super.writeAccessToken('hyr_tokenUjiSintetis');
  }

  int writes = 0;
  int clears = 0;

  @override
  Future<void> writeAccessToken(String token) async {
    writes++;
    await super.writeAccessToken(token);
  }

  @override
  Future<void> clear() async {
    clears++;
    await super.clear();
  }
}
