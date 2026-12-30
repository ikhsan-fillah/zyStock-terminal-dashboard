import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/ui/tema_seluler/ikon_seluler.dart';
import 'package:zystock/ui/tema_seluler/tema_seluler.dart';
import 'package:zystock/ui/tema_seluler/warna_seluler.dart';

const _slot = Key('slot-tiruan');

Future<void> _dock(
  WidgetTester tester, {
  int aktif = 0,
  int? lencana,
  bool gerak = true,
  double lebar = 360,
  double skala = 1,
  Widget? tombolKanan,
}) async {
  tester.view.physicalSize = Size(lebar, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buatTemaSeluler(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(skala)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: StatefulBuilder(
              builder: (context, setel) => DockSeluler(
                aktif: aktif,
                perluKeputusanAnalisa: lencana,
                gerak: gerak,
                tombolKanan: tombolKanan,
                onPilih: (i) => setel(() => aktif = i),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

double _pil(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(kunciPilDock)).dx;

Finder _teks(String t) =>
    find.descendant(of: find.byType(DockSeluler), matching: find.text(t));

void main() {
  // Lebar label bergantung pada font asli, bukan font uji.
  setUpAll(() async {
    final data = File('assets/fonts/seluler/PlusJakartaSans-Variable.ttf')
        .readAsBytesSync();
    await (FontLoader(
      'PlusJakartaSans',
    )..addFont(Future.value(ByteData.sublistView(data)))).load();
  });

  testWidgets('tinggi 72, tiga kolom sama lebar, ikon di atas label (DK1)', (
    tester,
  ) async {
    await _dock(tester);

    expect(tester.getSize(find.byType(DockSeluler)), const Size(328, 72));
    final x = [
      for (final n in ['IHSG', 'Detail', 'Analisa'])
        tester.getCenter(_teks(n)).dx,
    ];
    expect(x[1] - x[0], closeTo(x[2] - x[1], 0.01));
    expect(x[1] - x[0], closeTo((328 - 14) / 3, 0.5));
    final ikon = find.descendant(
      of: find.byType(DockSeluler),
      matching: find.byType(IkonSeluler),
    );
    expect(
      tester.getBottomLeft(ikon.first).dy,
      lessThan(tester.getTopLeft(_teks('IHSG')).dy),
    );
    final pil = tester.getSize(find.byKey(kunciPilDock));
    expect(pil.width, closeTo((328 - 14) / 3, 0.5));
  });

  testWidgets('kaca hanya sebesar dock (TT3)', (tester) async {
    await _dock(tester);

    final kaca = find.byType(BackdropFilter);
    expect(kaca, findsOneWidget);
    expect(tester.getSize(kaca), tester.getSize(find.byType(DockSeluler)));
  });

  testWidgets('pil bergeser dengan pegas dan bisa dipotong (GD2)', (
    tester,
  ) async {
    await _dock(tester);
    final awal = _pil(tester);
    final langkah = (328 - 14) / 3;

    await tester.tap(find.bySemanticsLabel('Analisa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final tengah = _pil(tester);
    expect(tengah, greaterThan(awal));
    expect(tengah, lessThan(awal + 2 * langkah));

    // Dipotong: berbalik dari posisi saat itu, tidak melompat.
    await tester.tap(find.bySemanticsLabel('IHSG'));
    await tester.pump();
    expect(_pil(tester), closeTo(tengah, 2));
    await tester.pumpAndSettle();
    expect(_pil(tester), closeTo(awal, 0.5));
  });

  testWidgets('versi diam: pil langsung di tempatnya (GD6)', (tester) async {
    await _dock(tester, gerak: false);
    final awal = _pil(tester);

    await tester.tap(find.bySemanticsLabel('Analisa'));
    await tester.pump();

    expect(_pil(tester), closeTo(awal + 2 * (328 - 14) / 3, 0.5));
    expect(tester.binding.transientCallbackCount, lessThanOrEqualTo(1));
  });

  for (final (jumlah, teks) in [(0, null), (3, '3'), (99, '9+')]) {
    testWidgets('badge $jumlah (DK5)', (tester) async {
      await _dock(tester, lencana: jumlah);

      expect(tester.takeException(), isNull);
      if (teks == null) {
        expect(find.byKey(kunciLencanaDock), findsNothing);
      } else {
        expect(_teks(teks), findsOneWidget);
        final kotak = tester.getRect(find.byKey(kunciLencanaDock));
        final dock = tester.getRect(find.byType(DockSeluler));
        expect(kotak.top, greaterThanOrEqualTo(dock.top));
        expect(kotak.right, lessThanOrEqualTo(dock.right));
        expect(
          (tester.widget<Container>(find.byKey(kunciLencanaDock)).decoration!
                  as BoxDecoration)
              .color,
          WarnaSeluler.kunyit,
        );
      }
    });
  }

  for (final skala in [1.0, 2.0, 3.0]) {
    for (final isi in [false, true]) {
      testWidgets('360 px teks ${skala}x, slot ${isi ? 'terisi' : 'kosong'}: '
          'tanpa overflow (DK2, DK4)', (tester) async {
        await _dock(
          tester,
          skala: skala,
          lencana: 3,
          tombolKanan: isi
              ? const ColoredBox(key: _slot, color: Colors.red)
              : null,
        );

        expect(tester.takeException(), isNull);
        final dock = tester.getRect(find.byKey(kunciBadanDock));
        if (isi) {
          final tombol = tester.getRect(find.byKey(_slot));
          expect(tombol.size, const Size(72, 72));
          expect(tombol.left - dock.right, closeTo(8, 0.5));
          expect(tombol.right, closeTo(360 - 16, 0.5));
        } else {
          expect(dock.width, 328);
        }
        expect(dock.height, 72);
      });
    }
  }

  testWidgets('label dibuang hanya bila tidak muat (DK5)', (tester) async {
    await _dock(tester, skala: 1.3);
    expect(_teks('Analisa'), findsOneWidget);

    await _dock(tester, skala: 2);
    expect(_teks('Analisa'), findsNothing);
    expect(find.bySemanticsLabel('Analisa'), findsOneWidget);
  });

  testWidgets('tombol kanan tidak membuang label teks biasa (DK2)', (
    tester,
  ) async {
    await _dock(tester, tombolKanan: const ColoredBox(color: Colors.red));

    expect(_teks('Analisa'), findsOneWidget);
  });

  testWidgets('tab aktif diketuk lagi tetap memanggil onPilih (DK6)', (
    tester,
  ) async {
    var diketuk = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buatTemaSeluler(),
        home: Scaffold(
          body: Center(child: DockSeluler(aktif: 0, onPilih: (_) => diketuk++)),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('IHSG'));

    expect(diketuk, 1);
  });
}
