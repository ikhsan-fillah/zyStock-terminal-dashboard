import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Aset DATA CONTOH tab Teknikal terdaftar dan terbaca lewat rootBundle,
/// dan sama persis dengan sumbernya di docs (tidak disunting tangan).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Nama file: (versi format, jumlah kartu).
  const berkas = {
    'contoh_chart.json': (1, 21),
    'contoh_stoch_rsi.json': (1, 14),
    'contoh_macd.json': (1, 11),
    'contoh_candlestick.json': (2, 14),
    'contoh_ma.json': (2, 10),
    'contoh_bav.json': (2, 10),
    'contoh_sr_pivot.json': (2, 10),
    'contoh_fibo.json': (2, 10),
    'contoh_mtf.json': (2, 8),
  };

  for (final MapEntry(key: nama, value: (versi, jumlah)) in berkas.entries) {
    test('$nama terbaca dari rootBundle', () async {
      final teks = await rootBundle.loadString('assets/teknikal/$nama');
      final json = jsonDecode(teks) as Map<String, dynamic>;
      expect(json['versi'], versi);
      expect((json['kartu'] as List).length, jumlah);
    });

    test('$nama sama dengan docs/teknikal-edukasi/aset-contoh', () {
      final aset = File('assets/teknikal/$nama').readAsStringSync();
      final sumber = File('docs/teknikal-edukasi/aset-contoh/$nama')
          .readAsStringSync();
      expect(aset, sumber);
    });
  }
}
