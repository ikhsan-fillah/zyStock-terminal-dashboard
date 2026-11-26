import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Aset DATA CONTOH tab Teknikal terdaftar dan terbaca lewat rootBundle,
/// dan sama persis dengan sumbernya di docs (tidak disunting tangan).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const berkas = {
    'contoh_chart.json': 21,
    'contoh_stoch_rsi.json': 14,
    'contoh_macd.json': 11,
  };

  for (final MapEntry(key: nama, value: jumlah) in berkas.entries) {
    test('$nama terbaca dari rootBundle', () async {
      final teks = await rootBundle.loadString('assets/teknikal/$nama');
      final json = jsonDecode(teks) as Map<String, dynamic>;
      expect(json['versi'], 1);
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
