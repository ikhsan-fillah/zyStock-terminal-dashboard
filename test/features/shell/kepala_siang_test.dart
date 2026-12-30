// Tahap T4: kepala, bar saham, dan bar status pada tiga lebar (LB1, LB2).
// Dijalankan di Z1.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/bar_perintah.dart';
import 'package:zystock/features/shell/bar_status.dart';

void main() {
  for (final lebar in [1080.0, 1280.0, 1440.0]) {
    testWidgets('tanpa overflow pada $lebar px', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(lebar, 720);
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
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  BarPerintah(fokus: FocusNode()),
                  const Spacer(),
                  const BarStatus(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('kepala-siang')), findsOneWidget);
      expect(find.text('Harga siang'), findsOneWidget);
    });
  }
}
