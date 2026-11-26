import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/teknikal/data_teknikal.dart';
import 'package:zystock/features/teknikal/layar_teknikal.dart';

import '../shell/fake_harga.dart';

final _kartu = find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('kartu-teknikal-'),
);

/// Membuka app (mode sample) lalu tab Teknikal lewat tab atas.
Future<void> _buka(WidgetTester tester, Size ukuran) async {
  tester.view.physicalSize = ukuran;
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
        // Aset dibaca dari disk: rootBundle memakai isolate untuk teks
        // besar, yang tidak selesai di dalam testWidgets.
        pemuatAsetTeknikalProvider.overrideWithValue(
          (jalur) => Future.value(File(jalur).readAsStringSync()),
        ),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(TabHalaman),
      matching: find.text('Teknikal'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pilihSub(WidgetTester tester, String kode) async {
  await tester.tap(find.byKey(ValueKey('sub-tab-teknikal-$kode')));
  await tester.pumpAndSettle();
}

void main() {
  for (final ukuran in const [Size(1440, 900), Size(1100, 800)]) {
    testWidgets(
      'tab Teknikal ${ukuran.width.toInt()}: Chart 21, Stoch RSI 14, MACD 11',
      (tester) async {
        await _buka(tester, ukuran);
        expect(find.byType(LayarTeknikal), findsOneWidget);

        // Sub tab bawaan: Chart.
        expect(_kartu, findsNWidgets(21));
        expect(find.text('UPTREND'), findsOneWidget);
        expect(find.text('21 bentuk chart dan volume'), findsOneWidget);
        expect(find.text('DATA CONTOH'), findsOneWidget);

        await _pilihSub(tester, 'stochRsi');
        expect(_kartu, findsNWidgets(14));
        expect(find.text('BOLAK-BALIK PENUH'), findsOneWidget);
        expect(find.text('DATA CONTOH'), findsOneWidget);

        await _pilihSub(tester, 'macd');
        expect(_kartu, findsNWidgets(11));
        expect(find.text('GARIS DI ATAS NOL'), findsOneWidget);
        expect(find.text('DATA CONTOH'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('tab Teknikal paling kanan di tab atas', (tester) async {
    await _buka(tester, const Size(1440, 900));
    double x(String t) => tester
        .getTopLeft(
          find.descendant(of: find.byType(TabHalaman), matching: find.text(t)),
        )
        .dx;
    for (final t in [
      'Orbit',
      'IHSG',
      'Detail saham',
      'Analisa swing',
      'Berita',
      'Fundamental',
    ]) {
      expect(x(t), lessThan(x('Teknikal')), reason: t);
    }
  });

  testWidgets('panah kanan/kiri memindah sub tab, sub tab diingat', (
    tester,
  ) async {
    await _buka(tester, const Size(1440, 900));
    await _pilihSub(tester, 'stochRsi');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(_kartu, findsNWidgets(11));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(_kartu, findsNWidgets(21));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(_kartu, findsNWidgets(11));

    // Pindah ke tab lain lalu kembali: sub tab MACD tetap terpilih.
    await tester.tap(
      find.descendant(of: find.byType(TabHalaman), matching: find.text('IHSG')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(TabHalaman),
        matching: find.text('Teknikal'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('GARIS DI ATAS NOL'), findsOneWidget);
  });
}
