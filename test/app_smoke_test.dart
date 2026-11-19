import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';

Widget _bungkus(AppConfig config) => ProviderScope(
      overrides: [appConfigProvider.overrideWithValue(config)],
      child: const ZyStockApp(),
    );

void main() {
  testWidgets('mode sample menampilkan placeholder zyStock', (tester) async {
    await tester.pumpWidget(_bungkus(const AppConfig(
      supabaseUrl: '',
      supabasePublishableKey: '',
      modeMentah: 'sample',
    )));
    await tester.pumpAndSettle();

    expect(find.text('zyStock'), findsOneWidget);
    expect(find.textContaining('Versi Flutter:'), findsOneWidget);
    expect(find.text('Mode data: sample'), findsOneWidget);
  });

  testWidgets('mode live dengan env terisi menampilkan mode live',
      (tester) async {
    await tester.pumpWidget(_bungkus(const AppConfig(
      supabaseUrl: 'https://contoh.invalid',
      supabasePublishableKey: 'kunci-uji',
      modeMentah: '',
    )));
    await tester.pumpAndSettle();

    expect(find.text('Mode data: live'), findsOneWidget);
  });

  testWidgets('env kosong di mode live menampilkan layar galat, bukan crash',
      (tester) async {
    await tester.pumpWidget(_bungkus(const AppConfig(
      supabaseUrl: '',
      supabasePublishableKey: '',
      modeMentah: '',
    )));
    await tester.pumpAndSettle();

    expect(find.text('env/app.json belum diisi'), findsOneWidget);
    expect(find.textContaining('SUPABASE_URL'), findsOneWidget);
    expect(find.textContaining('SUPABASE_PUBLISHABLE_KEY'), findsOneWidget);
    expect(find.textContaining('Mode data:'), findsNothing);
  });
}
