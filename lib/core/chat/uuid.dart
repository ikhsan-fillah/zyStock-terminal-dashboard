/// UUID versi 4 untuk id chat dan `--session-id`. Murni Dart.
library;

import 'dart:math';

final Random _acak = Random.secure();

/// UUID acak baru.
String uuidV4() {
  final b = List<int>.generate(16, (_) => _acak.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
