import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/gulir_tab.dart';

import 'pasang_seluler.dart';

/// Ketuk tab aktif menggulir halaman tab itu ke atas (UX1b).
void main() {
  Widget daftar(ScrollController c) => MaterialApp(
    home: ListView.builder(
      controller: c,
      itemCount: 100,
      itemBuilder: (_, i) => SizedBox(height: 60, child: Text('baris $i')),
    ),
  );

  testWidgets('gulirKeAtas beranimasi sampai posisi 0', (tester) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    await tester.pumpWidget(daftar(c));
    c.jumpTo(900);
    await tester.pump();
    expect(c.offset, 900);

    final selesai = gulirKeAtas(c, animasi: true);
    await tester.pump(); // frame pertama memulai animasi
    await tester.pump(const Duration(milliseconds: 150));
    expect(c.offset, greaterThan(0), reason: 'masih dalam animasi');
    expect(c.offset, lessThan(900));
    await tester.pumpAndSettle();
    await selesai;
    expect(c.offset, 0);
  });

  testWidgets('kurangi animasi: langsung melompat ke 0', (tester) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    await tester.pumpWidget(daftar(c));
    c.jumpTo(900);
    await tester.pump();
    await gulirKeAtas(c, animasi: false);
    expect(c.offset, 0);
  });

  testWidgets('belum terpasang atau sudah di atas: tidak melakukan apa pun', (
    tester,
  ) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    await gulirKeAtas(c, animasi: true);
    await tester.pumpWidget(daftar(c));
    await gulirKeAtas(c, animasi: true);
    expect(c.offset, 0);
  });

  for (final (indeks, nama) in [
    (tabIhsg, 'IHSG'),
    (tabDetail, 'Detail'),
    (tabAnalisa, 'Analisa'),
  ]) {
    testWidgets('dock: ketuk tab $nama yang aktif menggulir ke atas', (
      tester,
    ) async {
      await pasangSeluler(tester);
      if (indeks != tabIhsg) {
        await tester.tap(tombolTab(nama));
        await tester.pumpAndSettle();
      }
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(ZyStockSeluler)),
      );
      final c = wadah.read(pengendaliGulirTabProvider(indeks));
      expect(c.hasClients, isTrue);
      c.jumpTo(c.position.maxScrollExtent > 300 ? 300 : 0);
      await tester.pump();
      final awal = c.offset;

      await tester.tap(tombolTab(nama));
      await tester.pumpAndSettle();
      expect(c.offset, 0);
      // Tab IHSG cukup panjang untuk benar-benar tergulir sebelum diketuk.
      if (indeks == tabIhsg) expect(awal, 300);
    });
  }

  testWidgets('ketuk tab lain tidak menggulir tab aktif', (tester) async {
    await pasangSeluler(tester);
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(ZyStockSeluler)),
    );
    final c = wadah.read(pengendaliGulirTabProvider(tabIhsg));
    c.jumpTo(300);
    await tester.pump();
    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();
    expect(c.offset, 300);
  });
}
