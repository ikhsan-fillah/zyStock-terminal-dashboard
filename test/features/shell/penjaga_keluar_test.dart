import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/router.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';

import 'fake_harga.dart';

/// Notifier tiruan: keadaan ditentukan tes, tidak ada proses apa pun.
class _Alur extends AnalisaBNotifier {
  _Alur(this.awal);

  final KeadaanAnalisaB awal;
  int dihentikan = 0;

  @override
  KeadaanAnalisaB build() => awal;

  @override
  Future<void> hentikanSemua() async => dihentikan++;
}

const _jalan = AnalisaBBerjalan(
  ticker: 'BBCA',
  tahap: TahapAnalisaB.analisa,
  detik: 3,
);

const _pesan = 'Analisa sedang berjalan; keluar akan membatalkannya.';

/// Memasang app penuh (desktop) supaya pemasangan di `app.dart` ikut diuji.
Future<_Alur> _buka(WidgetTester tester, KeadaanAnalisaB awal) async {
  // Orbit beranimasi terus; mulai dari tab lain.
  final ruteLama = rutAwalUji;
  rutAwalUji = rutSwing;
  addTearDown(() => rutAwalUji = ruteLama);
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final alur = _Alur(awal);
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
        analisaBProvider.overrideWith(() => alur),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  return alur;
}

void main() {
  testWidgets('tidak berjalan: keluar tanpa dialog', (tester) async {
    final alur = await _buka(tester, const AnalisaBSiap());
    final jawab = await tester.binding.handleRequestAppExit();
    await tester.pumpAndSettle();
    expect(jawab, AppExitResponse.exit);
    expect(find.text(_pesan), findsNothing);
    expect(alur.dihentikan, 0);
  });

  testWidgets('berjalan, "Tetap buka": keluar dibatalkan', (tester) async {
    final alur = await _buka(tester, _jalan);
    final jawab = tester.binding.handleRequestAppExit();
    await tester.pumpAndSettle();
    expect(find.text(_pesan), findsOneWidget);

    // Tombol tutup ditekan lagi: tidak menumpuk dialog.
    expect(await tester.binding.handleRequestAppExit(), AppExitResponse.cancel);
    await tester.pumpAndSettle();
    expect(find.text(_pesan), findsOneWidget);

    await tester.tap(find.text('Tetap buka'));
    await tester.pumpAndSettle();
    expect(await jawab, AppExitResponse.cancel);
    expect(alur.dihentikan, 0);
    expect(find.text(_pesan), findsNothing);
  });

  testWidgets('berjalan, "Keluar": hentikanSemua lalu keluar', (tester) async {
    final alur = await _buka(tester, _jalan);
    final jawab = tester.binding.handleRequestAppExit();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(await jawab, AppExitResponse.exit);
    expect(alur.dihentikan, 1);
    expect(tester.takeException(), isNull);
  });
}
