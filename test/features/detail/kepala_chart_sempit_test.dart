import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/panel_chart.dart';
import 'package:zystock/ui/tema/zy_text.dart';

import '../shell/fake_harga.dart';

Future<void> _buka(WidgetTester tester, double lebar, {String? tab}) async {
  tester.view.physicalSize = Size(lebar, 1500);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (tab != null) {
    await tester.tap(find.text(tab));
    await tester.pumpAndSettle();
  }
}

/// Teks harga besar di kepala chart harus tetap satu baris.
void _hargaSatuBaris(WidgetTester tester) {
  final harga = find.descendant(
    of: find.byType(JudulHarga),
    matching: find.byWidgetPredicate(
      (w) => w is Text && w.style == ZyText.hargaBesar,
    ),
  );
  expect(harga, findsOneWidget);
  final gaya = ZyText.hargaBesar;
  final satuBaris = (gaya.fontSize ?? 14) * (gaya.height ?? 1.5);
  expect(tester.getSize(harga).height, lessThan(satuBaris * 1.5));
}

void main() {
  for (final lebar in [1080.0, 1280.0, 1440.0]) {
    for (final tab in [null, 'Detail saham']) {
      testWidgets(
        'lebar ${lebar.toInt()}, ${tab ?? 'tab awal'}: harga satu baris',
        (tester) async {
          await _buka(tester, lebar, tab: tab);
          _hargaSatuBaris(tester);
        },
      );
    }
  }
}
