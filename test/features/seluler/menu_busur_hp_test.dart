// Menu busur di tombol Tanya (BS1, BS2, BS4), diuji terpisah dari dock.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/menu_busur_hp.dart';
import 'package:zystock/ui/tema_seluler/ikon_seluler.dart';

const _tombol = Key('tombol-uji');

class _Catatan {
  int ketuk = 0;
  final aksi = <String>[];
  final getar = <JenisGetar>[];
  VoidCallback? buka;
}

Future<_Catatan> _pasang(
  WidgetTester tester, {
  Size ukuran = const Size(390, 844),
  double skala = 1,
  bool diam = true,
}) async {
  final c = _Catatan();
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = skala;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: diam);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  const wajah = SizedBox.square(
    dimension: 72,
    child: ColoredBox(key: Key('wajah'), color: Color(0xFFC07BFF)),
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16, bottom: 18),
              child: MenuBusurHp(
                butir: [
                  for (final (nama, ikon) in const [
                    ('Cari saham', JenisIkon.cari),
                    ('Minta analisa', JenisIkon.kilau),
                    ('Tanya Claude', JenisIkon.obrolan),
                  ])
                    ButirBusurHp(nama, ikon, () => c.aksi.add(nama)),
                ],
                wajah: wajah,
                builder: (context, buka) {
                  c.buka = buka;
                  return GestureDetector(
                    key: _tombol,
                    onTap: () => c.ketuk++,
                    child: wajah,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [getarProvider.overrideWithValue(c.getar.add)],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

Offset _pusat(WidgetTester tester) => tester.getCenter(find.byKey(_tombol));

/// Menahan tombol sampai busur terbuka; jarinya masih menempel.
Future<TestGesture> _tahan(WidgetTester tester) async {
  final jari = await tester.startGesture(_pusat(tester));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
  return jari;
}

Finder _butir(String nama) => find.bySemanticsLabel(nama);

void main() {
  testWidgets('ketuk 200 ms menjalankan ketuk biasa, busur tidak terbuka', (
    tester,
  ) async {
    final c = await _pasang(tester);
    final jari = await tester.startGesture(_pusat(tester));
    await tester.pump(const Duration(milliseconds: 200));
    await jari.up();
    await tester.pumpAndSettle();
    expect(c.ketuk, 1);
    expect(find.text('Cari saham'), findsNothing);
  });

  testWidgets('tahan 280 ms membuka busur dan tidak dihitung ketuk', (
    tester,
  ) async {
    final c = await _pasang(tester);
    final jari = await _tahan(tester);
    expect(find.text('Cari saham'), findsOneWidget);
    expect(find.text('Minta analisa'), findsOneWidget);
    expect(find.text('Tanya Claude'), findsOneWidget);
    expect(c.getar, [JenisGetar.tangkap]);
    await jari.up();
    await tester.pumpAndSettle();
    expect(c.ketuk, 0);
    expect(c.aksi, isEmpty);
    expect(find.text('Cari saham'), findsOneWidget);
  });

  testWidgets('meluncur lalu lepas di butir menjalankan aksinya (BS2)', (
    tester,
  ) async {
    final c = await _pasang(tester);
    final awal = _pusat(tester);
    final jari = await _tahan(tester);
    await jari.moveTo(awal + const Offset(-77, -128));
    await tester.pumpAndSettle();
    expect(c.getar, [JenisGetar.tangkap, JenisGetar.pilih]);
    await jari.moveTo(awal + const Offset(-80, -126));
    await tester.pump();
    expect(c.getar, hasLength(2));
    await jari.up();
    await tester.pumpAndSettle();
    expect(c.aksi, ['Minta analisa']);
    expect(c.getar.last, JenisGetar.jadi);
    expect(find.text('Cari saham'), findsNothing);
  });

  testWidgets('lepas di luar butir: tetap terbuka, lalu diketuk', (
    tester,
  ) async {
    final c = await _pasang(tester);
    final awal = _pusat(tester);
    final jari = await _tahan(tester);
    await jari.moveTo(awal + const Offset(-200, -300));
    await jari.up();
    await tester.pumpAndSettle();
    expect(find.text('Cari saham'), findsOneWidget);
    await tester.tap(_butir('Cari saham'));
    await tester.pumpAndSettle();
    expect(c.aksi, ['Cari saham']);
    expect(find.text('Cari saham'), findsNothing);
  });

  testWidgets('tutup: tirai, tombol Tanya, atau tombol kembali (BS4)', (
    tester,
  ) async {
    final c = await _pasang(tester);
    Future<void> buka() async {
      c.buka!();
      await tester.pumpAndSettle();
      expect(find.text('Cari saham'), findsOneWidget);
    }

    Future<void> tertutup() async {
      await tester.pumpAndSettle();
      expect(find.text('Cari saham'), findsNothing);
    }

    await buka();
    await tester.tapAt(const Offset(20, 40));
    await tertutup();
    await buka();
    await tester.tapAt(_pusat(tester));
    await tertutup();
    await buka();
    await tester.binding.handlePopRoute();
    await tertutup();
    expect(c.ketuk, 0);
    expect(c.aksi, isEmpty);
  });

  testWidgets('letak butir di 360: tidak keluar layar, juga teks 200%', (
    tester,
  ) async {
    final c = await _pasang(tester, ukuran: const Size(360, 740), skala: 2);
    final awal = _pusat(tester);
    c.buka!();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      (tester.getCenter(_butir('Cari saham')) - awal).dx,
      closeTo(-132.44, 0.5),
    );
    expect(
      (tester.getCenter(_butir('Tanya Claude')) - awal).dy,
      closeTo(-150, 0.5),
    );
    for (final nama in ['Cari saham', 'Minta analisa', 'Tanya Claude']) {
      final label = tester.getRect(find.text(nama));
      expect(label.left, greaterThanOrEqualTo(0), reason: nama);
      expect(label.right, lessThanOrEqualTo(360), reason: nama);
      expect(tester.getSize(_butir(nama)), const Size(60, 60), reason: nama);
    }
  });

  testWidgets('gerak penuh: butir mekar lalu menutup sampai hilang', (
    tester,
  ) async {
    final c = await _pasang(tester, diam: false);
    final awal = _pusat(tester);
    c.buka!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final tengahJalan = (tester.getCenter(_butir('Tanya Claude')) - awal).dy;
    expect(tengahJalan, greaterThan(-150));
    expect(tengahJalan, lessThan(0));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 40));
    await tester.pumpAndSettle();
    expect(find.text('Cari saham'), findsNothing);
  });
}
