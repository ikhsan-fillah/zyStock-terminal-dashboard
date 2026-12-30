// Tab Orbit (DD93 sampai DD97) terhadap kanvas 10-orbit.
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
  await tester.pump(const Duration(seconds: 1));
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutOrbit);
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets('DD93: letak panel di 1440x900', (tester) async {
    await _buka(tester, tinggi: 900);
    final kepala = tester.getRect(find.byType(TabHalaman)).bottom;
    final pasar = tester.getRect(find.byKey(const ValueKey('orbit-pasar')));
    expect(pasar.left, 14);
    expect(pasar.width, 360);
    expect(pasar.height, lessThanOrEqualTo(464));
    final cara = tester.getRect(find.byKey(const ValueKey('orbit-cara')));
    expect(cara.right, 1426);
    expect(cara.width, 360);
    expect(cara.top, closeTo(pasar.top, 1));
    final kartu = tester.getRect(find.byKey(const ValueKey('orbit-kartu')));
    final kondisi = tester.getRect(find.byKey(const ValueKey('orbit-kondisi')));
    expect(kartu.left, 14);
    expect(kondisi.right, 1426);
    expect(kondisi.bottom, closeTo(kartu.bottom, 1));
    final kontrol = tester.getRect(find.byKey(const ValueKey('orbit-kontrol')));
    expect(kontrol.width, closeTo(640, 1));
    expect(kontrol.bottom, closeTo(kartu.bottom, 1));
    expect(pasar.overlaps(kartu), isFalse);
    expect(cara.overlaps(kondisi), isFalse);
    expect(pasar.top, greaterThan(kepala));
    expect(tester.takeException(), isNull);
  });

  for (final tinggi in [640.0, 768.0]) {
    testWidgets('DD97 panel tidak saling menimpa di tinggi ${tinggi.toInt()}', (
      tester,
    ) async {
      await _buka(tester, lebar: 1280, tinggi: tinggi);
      Rect r(String k) => tester.getRect(find.byKey(ValueKey(k)));
      expect(r('orbit-pasar').bottom, lessThanOrEqualTo(r('orbit-kartu').top));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('gambar Orbit', (tester) async {
    if (Platform.environment['ZY_GAMBAR_DESAIN'] != 'D13') return;
    final k = GlobalKey();
    await _buka(tester, tinggi: 900, kunciGambar: k);
    await simpanGambar(tester, k, '$_folderHasil/D13/10-orbit.png');
  });
}
