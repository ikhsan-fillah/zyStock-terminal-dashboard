import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/panel_chart.dart';

import '../shell/fake_harga.dart';

Future<void> _buka(WidgetTester tester, double lebar) async {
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
  await tester.tap(find.text('Detail saham'));
  await tester.pumpAndSettle();
}

/// DD64. Nilai O H L C di atas grafik tetap satu baris dan utuh.
void _nilaiSatuBaris(WidgetTester tester) {
  final nilai = find.descendant(
    of: find.byType(JudulHarga),
    matching: find.textContaining('Vol '),
  );
  expect(nilai, findsOneWidget);
  final p = tester.renderObject<RenderParagraph>(nilai);
  expect(
    p.getMaxIntrinsicWidth(double.infinity),
    lessThanOrEqualTo(p.size.width + 0.5),
  );
  expect(tester.takeException(), isNull);
}

void main() {
  for (final lebar in [1080.0, 1280.0, 1440.0]) {
    testWidgets('lebar ${lebar.toInt()}: nilai harga satu baris', (
      tester,
    ) async {
      await _buka(tester, lebar);
      _nilaiSatuBaris(tester);
    });
  }
}
