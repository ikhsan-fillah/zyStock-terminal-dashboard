import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/features/seluler/data_ihsg_seluler.dart';
import 'package:zystock/features/seluler/kartu_kesegaran_detail.dart';

RingkasanIhsg _r(FreshnessStatus s, {int tertinggal = 0, DateTime? tanggal}) =>
    RingkasanIhsg(
      status: s,
      tanggal: tanggal ?? DateTime.utc(2026, 12, 4),
      tutup: 1000,
      tertinggal: tertinggal,
    );

void main() {
  group('tampilKartuKesegaran', () {
    test('hanya status selain segar yang belum ditutup', () {
      for (final s in FreshnessStatus.values) {
        expect(
          tampilKartuKesegaran(_r(s), ditutup: false),
          s != FreshnessStatus.segar,
          reason: s.name,
        );
        expect(tampilKartuKesegaran(_r(s), ditutup: true), isFalse);
      }
    });

    test('tanpa ringkasan (memuat atau gagal) tidak tampil', () {
      expect(tampilKartuKesegaran(null, ditutup: false), isFalse);
    });
  });

  group('kalimatKesegaran', () {
    test('basi menyebut tanggal dan jumlah hari bursa tertinggal', () {
      final k = kalimatKesegaran(_r(FreshnessStatus.basi, tertinggal: 3));
      expect(k, contains('tertinggal 3 hari bursa'));
      expect(k, contains('2026'));
    });

    test('tanpa tanggal ditulis "-", bukan angka pengisi (aturan d)', () {
      final k = kalimatKesegaran(
        const RingkasanIhsg(status: FreshnessStatus.sebagian),
      );
      expect(k, contains('-'));
      expect(k, isNot(contains('0')));
    });

    test('tiap status punya kalimat sendiri', () {
      final kalimat = {
        for (final s in FreshnessStatus.values) kalimatKesegaran(_r(s)),
      };
      expect(kalimat.length, FreshnessStatus.values.length);
    });
  });

  group('kartu', () {
    Future<ProviderContainer> pasang(
      WidgetTester tester,
      FreshnessStatus s, {
      double skala = 1,
    }) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = skala;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final kontainer = ProviderContainer();
      addTearDown(kontainer.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: kontainer,
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (_, ref, _) =>
                    ref.watch(kesegaranDitutupProvider).contains('BBCA')
                    ? const SizedBox.shrink()
                    : KartuKesegaranDetail(
                        kode: 'BBCA',
                        ringkasan: _r(s, tertinggal: 2),
                      ),
              ),
            ),
          ),
        ),
      );
      return kontainer;
    }

    for (final s in FreshnessStatus.values) {
      if (s == FreshnessStatus.segar) continue;
      for (final skala in [1.0, 2.0]) {
        testWidgets('status ${s.name} tampil tanpa overflow, skala $skala', (
          tester,
        ) async {
          await pasang(tester, s, skala: skala);
          expect(find.text('Data ${s.name}'), findsOneWidget);
          expect(find.text('Tutup'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('Tutup menyembunyikan kartu untuk saham itu saja', (
      tester,
    ) async {
      final kontainer = await pasang(tester, FreshnessStatus.basi);
      await tester.tap(find.text('Tutup'));
      await tester.pump();

      expect(kontainer.read(kesegaranDitutupProvider), {'BBCA'});
      expect(find.text('Data basi'), findsNothing);

      kontainer.read(kesegaranDitutupProvider.notifier).lupakan('BBCA');
      await tester.pump();
      expect(find.text('Data basi'), findsOneWidget);
    });
  });
}
