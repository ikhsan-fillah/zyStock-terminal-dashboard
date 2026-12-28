import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/shell/bar_status.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';

Widget _bungkus(AppConfig config) => ProviderScope(
      overrides: [appConfigProvider.overrideWithValue(config)],
      child: const ZyStockApp(),
    );

void main() {
  testWidgets('mode sample membuka shell dengan IHSG dan tag DATA CONTOH',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_bungkus(const AppConfig(
      supabaseUrl: '',
      supabasePublishableKey: '',
      modeMentah: 'sample',
    )));
    await tester.pumpAndSettle();

    expect(find.text('zyStock'), findsWidgets);
    expect(find.text('DATA CONTOH · MOCKUP'), findsOneWidget);
    expect(find.byType(BarStatus), findsOneWidget);
    expect(find.text('Sel 17 Nov 2026'), findsOneWidget);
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
    expect(find.byType(BarStatus), findsNothing);
  });
}
