import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';

/// Konfigurasi mode sample: tanpa jaringan.
const AppConfig konfigContoh = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

/// Memasang app HP pada ukuran [ukuran] (dp) dengan skala teks [skalaTeks].
Future<void> pasangSeluler(
  WidgetTester tester, {
  AppConfig config = konfigContoh,
  List<Override> overrides = const [],
  Size ukuran = const Size(360, 800),
  double skalaTeks = 1,
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skalaTeks;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appConfigProvider.overrideWithValue(config), ...overrides],
      child: const ZyStockSeluler(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Tombol tab di dock menurut namanya.
Finder tombolTab(String nama) => find.descendant(
  of: find.byType(DockSeluler),
  matching: find.bySemanticsLabel(RegExp('^$nama\$')),
);
