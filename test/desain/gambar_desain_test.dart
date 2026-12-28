// Menulis gambar halaman ke folder hasil. Hanya berjalan bila diminta:
//   ZY_GAMBAR_DESAIN=D1 flutter test test/desain/gambar_desain_test.dart
import 'dart:io';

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
import 'gambar_desain.dart';

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

void main() {
  final tahap = Platform.environment['ZY_GAMBAR_DESAIN'];

  // Tinggi mengikuti artboard di berkas ukuran.
  for (final (nama, tab, tinggi) in [
    ('ihsg', null, 1882.0),
    ('detail', 'Detail saham', 1774.0),
  ]) {
    testWidgets('gambar $nama', (tester) async {
      await muatFontAsli(tester);
      tester.view.physicalSize = Size(1440, tinggi);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final kunci = GlobalKey();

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
          child: RepaintBoundary(key: kunci, child: const ZyStockApp()),
        ),
      );
      await tester.pumpAndSettle();
      if (tab != null) {
        await tester.tap(
          find.descendant(
            of: find.byType(TabHalaman),
            matching: find.text(tab),
          ),
        );
        await tester.pumpAndSettle();
      }

      await simpanGambar(
        tester,
        kunci,
        'docs/2026-12-28/desain-desktop/hasil/$tahap/$nama.png',
      );
    }, skip: tahap == null);
  }
}
