// Halaman Fundamental (DD89 sampai DD91) terhadap kanvas 09-fundamental.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';

import '../features/shell/fake_harga.dart';
import 'gambar_desain.dart';
import 'kotak_uji.dart';

const String _folderHasil = 'docs/2026-12-28/desain-desktop/hasil';

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

Future<void> _buka(
  WidgetTester tester, {
  double lebar = 1440,
  double tinggi = 1100,
  Key? kunciGambar,
}) async {
  await muatFontAsli(tester);
  tester.view.physicalSize = Size(lebar, tinggi);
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
        sahamTerpilihProvider.overrideWith(_Terpilih.new),
        sumberJamProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 23, 15),
        ),
      ],
      child: RepaintBoundary(key: kunciGambar, child: const ZyStockApp()),
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutFundamental);
  await tester.pumpAndSettle();
}

void main() {
  const kunci = {
    'Laba dan pendapatan': 'fund-kuartal',
    'Valuasi dan profitabilitas': 'fund-valuasi',
    'Pemegang saham': 'fund-pemegang',
    'Kelengkapan laporan': 'fund-kelengkapan',
  };

  testWidgets('DD89 sampai DD91: letak panel di 1440 px', (tester) async {
    await _buka(tester, tinggi: 1600);
    final atas = tester.getRect(find.byKey(const ValueKey('fund-identitas')));
    expect(atas.height, 94);
    expect(atas.left, 6);
    expect(atas.width, 1428);
    var diperiksa = 0;
    for (final k in bacaKotak('09-fundamental')) {
      final nama = kunci.entries
          .where((e) => k.panel.startsWith(e.key))
          .map((e) => e.value)
          .firstOrNull;
      if (nama == null) continue;
      final r = tester.getRect(find.byKey(ValueKey(nama)));
      expect(r.left, closeTo(k.kotak.left, 1), reason: '${k.panel} x');
      expect(r.width, closeTo(k.kotak.width, 1), reason: '${k.panel} lebar');
      expect(r.height, closeTo(k.kotak.height, 1), reason: '${k.panel} t');
      // Baris chip saham (di atas bar identitas) tidak digambar di kanvas.
      expect(
        r.top - atas.top,
        closeTo(k.kotak.top - 138, 1),
        reason: '${k.panel} y',
      );
      diperiksa++;
    }
    expect(diperiksa, kunci.length);
    expect(tester.takeException(), isNull);
  });

  for (final lebar in [1080.0, 1280.0, 1920.0]) {
    testWidgets('DD101 tanpa overflow di ${lebar.toInt()}', (tester) async {
      await _buka(tester, lebar: lebar, tinggi: 700);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('gambar Fundamental', (tester) async {
    if (Platform.environment['ZY_GAMBAR_DESAIN'] != 'D12') return;
    final k = GlobalKey();
    await _buka(tester, tinggi: 1096, kunciGambar: k);
    await simpanGambar(tester, k, '$_folderHasil/D12/09-fundamental.png');
  });
}
