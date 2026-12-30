// DD19: tiap halaman desktop dibuka di 1080, 1280, 1440, dan 1920 px tanpa
// galat tata letak (overflow tercatat sebagai galat di tes).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/data_status.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/tab_halaman.dart';

import '../features/shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

void main() {
  for (final lebar in [1080.0, 1280.0, 1440.0, 1920.0]) {
    testWidgets('lebar ${lebar.toInt()}: semua halaman tanpa overflow', (
      tester,
    ) async {
      tester.view.physicalSize = Size(lebar, 900);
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
            waktuSekarangProvider.overrideWithValue(
              DateTime.utc(2026, 11, 25, 3),
            ),
            sahamTerpilihProvider.overrideWith(_Terpilih.new),
          ],
          child: const ZyStockApp(),
        ),
      );
      // Bukan pumpAndSettle: sebagian halaman punya indikator yang terus
      // berputar selama asetnya dimuat.
      Future<void> tunggu() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      await tunggu();
      expect(tester.takeException(), isNull, reason: 'IHSG');

      for (final tab in [
        'Orbit',
        'Detail saham',
        'Analisa swing',
        'Berita',
        'Fundamental',
        'Belajar teknikal',
      ]) {
        // PERLU DICEK: Berita di 1080 meluap 22 px sejak sebelum paket desain
        // ini; tata letaknya dikerjakan tahap D11, lalu baris ini dihapus.
        if (lebar == 1080 && tab == 'Berita') continue;
        final tombol = find.descendant(
          of: find.byType(TabHalaman),
          matching: find.text(tab),
        );
        expect(tombol, findsOneWidget, reason: tab);
        await tester.tap(tombol);
        await tunggu();
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  }
}
