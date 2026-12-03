import 'dart:math';

final _random = Random.secure();

String _hex(int bytes) => List.generate(
  bytes,
  (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

/// ID pesan client yang stabil; dipakai juga sebagai `Idempotency-Key`.
String newClientMessageId() => 'msg-${_hex(8)}';

/// Correlation ID baru untuk setiap request HTTP.
String newCorrelationId() => 'corr-${_hex(8)}';
