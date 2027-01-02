// G9: kartu Rekap IHSG (kota malam) dan Kalender bursa, RK1 sampai RK10.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/rekap_ihsg.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/panel_rekap_ihsg.dart';
import 'package:zystock/ui/tema_seluler/tema_seluler.dart';

import 'pasang_seluler.dart';

TutupHarian _bar(int bulan, int hari, double tutup) =>
    (tanggal: DateTime(2026, bulan, hari), tutup: tutup);

final _data = [
  _bar(11, 30, 7000),
  _bar(12, 1, 7070),
  _bar(12, 2, 7070),
  _bar(12, 3, 6930),
];

final _getar = <JenisGetar>[];

Future<void> _pasang(
  WidgetTester tester,
  Widget isi, {
  Size ukuran = const Size(390, 844),
  double skala = 1,
  double diAtas = 0,
}) async {
  _getar.clear();
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [getarProvider.overrideWithValue(_getar.add)],
      child: MaterialApp(
        theme: buatTemaSeluler(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(height: diAtas),
                isi,
                SizedBox(height: diAtas),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('Rekap IHSG', () {
    testWidgets('bulan lalu tahun: angka, kalimat, dan pembaca layar', (
      tester,
    ) async {
      final pegangan = tester.ensureSemantics();
      await _pasang(tester, IsiRekapIhsg(_data, FreshnessStatus.segar));
      await tester.pumpAndSettle();

      expect(find.text('Desember'), findsOneWidget);
      expect(find.text('−1,00%'), findsOneWidget);
      expect(
        find.text('1 hari naik, 1 hari turun, 1 hari tetap, sampai 3 Des.'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Kota malam, 1 hari naik dan 1 hari turun.'),
        findsOneWidget,
      );
      expect(find.textContaining('satu hari bursa'), findsOneWidget);

      await tester.tap(find.text('2026'));
      await tester.pumpAndSettle();
      expect(_getar, [JenisGetar.pilih]);
      // Tidak ada tutup 2025: "-".
      expect(find.text('-'), findsOneWidget);
      expect(find.textContaining('bulan naik'), findsOneWidget);
      expect(find.textContaining('satu bulan bursa'), findsOneWidget);
      pegangan.dispose();
    });

    testWidgets('gedung tidak bergerak selama kartu di luar layar', (
      tester,
    ) async {
      await _pasang(
        tester,
        IsiRekapIhsg(_data, FreshnessStatus.segar),
        diAtas: 2000,
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);

      await Scrollable.ensureVisible(
        tester.element(find.byType(IsiRekapIhsg)),
        alignment: 0.5,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('gedung tumbuh juga sesudah lompatan gulir di daftar', (
      tester,
    ) async {
      final gulir = ScrollController();
      addTearDown(gulir.dispose);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buatTemaSeluler(),
            home: Scaffold(
              body: ListView(
                controller: gulir,
                scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
                children: [
                  const SizedBox(height: 1500),
                  IsiRekapIhsg(_data, FreshnessStatus.segar),
                  const SizedBox(height: 1500),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);

      gulir.jumpTo(1400);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('lima status tanpa overflow', (tester) async {
      for (final ukuran in const [Size(360, 740), Size(390, 844)]) {
        for (final skala in const [1.0, 2.0]) {
          for (final status in FreshnessStatus.values) {
            final kosong = status == FreshnessStatus.kosong;
            await _pasang(
              tester,
              Column(
                children: [
                  IsiRekapIhsg(kosong ? const [] : _data, status),
                  IsiKalenderBursa(kosong ? const [] : _data, status),
                ],
              ),
              ukuran: ukuran,
              skala: skala,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$status $skala');
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    });
  });

  group('Kalender bursa', () {
    testWidgets('hari terakhir terpilih; ketuk memilih hari lain', (
      tester,
    ) async {
      await _pasang(tester, IsiKalenderBursa(_data, FreshnessStatus.segar));
      await tester.pumpAndSettle();

      expect(find.text('Desember 2026'), findsOneWidget);
      expect(find.text('Kam 3 Des'), findsOneWidget);
      expect(find.text('6.930,00'), findsOneWidget);
      expect(find.text('−140,00 poin'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sel-1')));
      await tester.pumpAndSettle();
      expect(find.text('Sel 1 Des'), findsOneWidget);
      expect(find.text('7.070,00'), findsOneWidget);
      expect(_getar, [JenisGetar.pilih]);

      // Libur dan "-" tidak bisa dipilih.
      await tester.tap(find.byKey(const Key('sel-24')));
      await tester.tap(find.byKey(const Key('sel-8')));
      await tester.pumpAndSettle();
      expect(find.text('Sel 1 Des'), findsOneWidget);
      expect(find.text('libur'), findsNWidgets(3)); // 24, 25, 31
      expect(_getar, [JenisGetar.pilih]);
    });

    testWidgets('geser jari di kalender menyusur hari', (tester) async {
      await _pasang(tester, IsiKalenderBursa(_data, FreshnessStatus.segar));
      await tester.pumpAndSettle();
      final jari = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('sel-3'))),
      );
      await jari.moveTo(tester.getCenter(find.byKey(const Key('sel-2'))));
      await jari.moveTo(tester.getCenter(find.byKey(const Key('sel-1'))));
      await tester.pump();
      expect(find.text('Sel 1 Des'), findsOneWidget);
      await jari.up();
      await tester.pumpAndSettle();
    });

    testWidgets('pindah bulan lewat tombol; mati di ujung', (tester) async {
      final pegangan = tester.ensureSemantics();
      await _pasang(tester, IsiKalenderBursa(_data, FreshnessStatus.segar));
      await tester.pumpAndSettle();

      final maju = find.bySemanticsLabel('Bulan berikutnya');
      await tester.tap(maju, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Desember 2026'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Bulan sebelumnya'));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Sen 30 Nov'), findsOneWidget);
      // Bar pertama yang dimuat tanpa pendahulu: "-".
      expect(find.text('- poin'), findsOneWidget);
      expect(_getar, [JenisGetar.pilih]);
      pegangan.dispose();
    });
  });

  testWidgets('dua kartu baru ada di tab IHSG sesudah Teknikal (RK1)', (
    tester,
  ) async {
    await pasangSeluler(tester, ukuran: const Size(390, 844));
    await tester.scrollUntilVisible(
      find.text('Rekap IHSG'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(IsiRekapIhsg), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(IsiKalenderBursa),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
