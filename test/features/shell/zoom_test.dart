import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/ui/tema/zy_zoom.dart';

import 'fake_harga.dart';

const _tab = [
  'Orbit',
  'IHSG',
  'Detail saham',
  'Analisa swing',
  'Berita',
  'Fundamental',
  'Belajar teknikal',
];

final _nilai = find.byKey(const ValueKey('zoom-nilai'));

Future<void> _tunggu(WidgetTester tester) async {
  // Orbit beranimasi terus, jadi tidak memakai pumpAndSettle.
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<List<double>> _buka(
  WidgetTester tester,
  Size ukuran, {
  double awal = zoomBawaan,
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final tersimpan = <double>[];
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
        zoomAwalProvider.overrideWithValue(awal),
        simpanZoomProvider.overrideWithValue(tersimpan.add),
      ],
      child: const ZyStockApp(),
    ),
  );
  await _tunggu(tester);
  return tersimpan;
}

String _teksNilai(WidgetTester tester) => tester.widget<Text>(_nilai).data!;

Future<void> _ctrl(WidgetTester tester, LogicalKeyboardKey tombol) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(tombol);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await _tunggu(tester);
}

void main() {
  test('zoom efektif dibatasi ukuran jendela dan tidak di bawah 1', () {
    expect(zoomEfektif(1.5, const Size(1920, 1009)), 1.5);
    expect(zoomEfektif(1.25, const Size(1440, 900)), closeTo(1.139, 0.001));
    expect(zoomEfektif(1.5, const Size(1920, 800)), 1.25);
    expect(zoomEfektif(1.5, const Size(1100, 600)), 1);
  });

  testWidgets('tombol dan Ctrl +, Ctrl −, Ctrl 0 mengubah dan menyimpan', (
    tester,
  ) async {
    final tersimpan = await _buka(tester, const Size(1920, 1009));
    expect(_teksNilai(tester), '125%');

    await tester.tap(find.byKey(const ValueKey('zoom-perbesar')));
    await _tunggu(tester);
    expect(_teksNilai(tester), '135%');

    await _ctrl(tester, LogicalKeyboardKey.equal);
    await _ctrl(tester, LogicalKeyboardKey.equal);
    expect(_teksNilai(tester), '150%');

    await _ctrl(tester, LogicalKeyboardKey.minus);
    expect(_teksNilai(tester), '135%');

    await _ctrl(tester, LogicalKeyboardKey.digit0);
    expect(_teksNilai(tester), '125%');
    expect(tersimpan, [1.35, 1.5, 1.35, 1.25]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('jendela kecil: angka menunjukkan zoom yang benar dipakai', (
    tester,
  ) async {
    await _buka(tester, const Size(1440, 900), awal: 1.5);
    expect(_teksNilai(tester), '114%');
    expect(find.textContaining('jendela hanya muat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (ukuran, zoom) in const [
    (Size(1920, 1009), 1.25),
    (Size(1920, 1009), 1.35),
    (Size(1920, 1009), 1.5),
    (Size(1920, 975), 1.5),
    (Size(1440, 900), 1.25),
  ]) {
    testWidgets(
      'semua tab pada ${ukuran.width.toInt()}x${ukuran.height.toInt()} '
      'zoom $zoom tanpa overflow',
      (tester) async {
        await _buka(tester, ukuran, awal: zoom);
        for (final nama in _tab) {
          await tester.tap(
            find
                .descendant(
                  of: find.byType(TabHalaman),
                  matching: find.text(nama),
                )
                .first, // 'IHSG' juga tertulis di kelompok Saham.
          );
          await _tunggu(tester);
          expect(tester.takeException(), isNull, reason: nama);
        }
      },
    );
  }
}
