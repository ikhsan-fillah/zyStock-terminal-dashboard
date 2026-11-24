import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/pembaru_live.dart';

void main() {
  test('daftar sumber: nama tabel unik dan tiap sumber punya provider', () {
    final nama = [for (final s in daftarSumberPembaruan) s.tabel];
    expect(nama.toSet().length, nama.length);
    expect(nama, containsAll(['news_item', 'price_history', 'swing_analisa']));
    for (final s in daftarSumberPembaruan) {
      expect(s.provider, isNotEmpty, reason: s.tabel);
    }
  });

  testWidgets('mode sample: tidak berlangganan dan tidak galat', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(const AppConfig(
          supabaseUrl: '',
          supabasePublishableKey: '',
          modeMentah: 'sample',
        )),
      ],
      child: const MaterialApp(home: PembaruData(child: Text('isi'))),
    ));
    expect(find.text('isi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
