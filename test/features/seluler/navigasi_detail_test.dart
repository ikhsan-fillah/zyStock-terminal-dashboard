import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/seluler/judul_menyusut_hp.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/kartu_chart.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/navigasi_detail.dart';
import 'package:zystock/features/seluler/panel_ml_hp.dart';

import 'pasang_seluler.dart';

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(DockSeluler)));

Future<void> _keDetail(
  WidgetTester tester, {
  String kode = 'BBCA',
  double skala = 1,
}) async {
  await pasangSeluler(tester, skalaTeks: skala);
  _wadah(tester).read(sahamTerpilihProvider.notifier).pilih(kode);
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
}

/// Baris chip bisa digeser ke samping; bawa chip ke layar sebelum diketuk.
Future<void> _ketuk(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
}

Finder _chip(String nama) => find.bySemanticsLabel('Lompat ke $nama');

/// Chip yang menyala di baris chip dalam alur halaman.
List<String> _menyala(WidgetTester tester) => [
  for (final n in ['Chart', 'Analisa', 'Teknikal', 'Broker', 'Berita', 'ML'])
    if (tester
            .getSemantics(_chip(n).first)
            .getSemanticsData()
            .flagsCollection
            .isSelected ==
        Tristate.isTrue)
      n,
];

void main() {
  group('chip lompat bagian', () {
    testWidgets('saham: Chart, Teknikal, Broker, Berita, ML ada', (
      tester,
    ) async {
      await _keDetail(tester);
      for (final n in ['Chart', 'Teknikal', 'Broker', 'Berita', 'ML']) {
        expect(_chip(n), findsOneWidget, reason: n);
      }
    });

    testWidgets('IHSG: tidak ada chip bagian yang tidak ada di layarnya', (
      tester,
    ) async {
      await _keDetail(tester, kode: '^JKSE');
      for (final n in ['Teknikal', 'Broker', 'Berita', 'ML']) {
        expect(_chip(n), findsNothing, reason: n);
      }
    });

    testWidgets('ketuk chip menggulir ke bagian itu dan chip menyala', (
      tester,
    ) async {
      await _keDetail(tester);
      expect(find.byType(SinyalMlHp), findsNothing);
      final pegangan = tester.ensureSemantics();
      await _ketuk(tester, _chip('ML').first);
      await tester.pumpAndSettle();
      expect(find.byType(SinyalMlHp), findsOneWidget);
      final atas = tester.getTopLeft(find.byType(SinyalMlHp)).dy;
      expect(atas, lessThan(600));
      expect(_menyala(tester), contains('ML'));
      pegangan.dispose();
    });

    testWidgets('lompat ke bagian di atas dari bawah', (tester) async {
      await _keDetail(tester);
      await _ketuk(tester, _chip('ML').first);
      await tester.pumpAndSettle();
      // Sesudah gulir, chip yang terlihat adalah milik bilah menempel.
      await _ketuk(tester, _chip('Chart').last);
      await tester.pumpAndSettle();
      // Chart kembali terlihat, tepat di bawah bilah menempel.
      final bilah = tester.getBottomLeft(find.byType(BilahDetailMenempel)).dy;
      final chart = tester.getTopLeft(find.byType(KartuChart)).dy;
      expect(chart, greaterThanOrEqualTo(bilah));
      expect(chart - bilah, lessThan(24));
    });
  });

  group('bilah menempel', () {
    testWidgets('tersembunyi di atas, muncul setelah kepala keluar layar', (
      tester,
    ) async {
      await _keDetail(tester);
      expect(find.byType(BilahDetailMenempel), findsNothing);
      await tester.drag(find.byType(KepalaSaham), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.byType(BilahDetailMenempel), findsOneWidget);
      // Kembali ke atas: bilah hilang lagi.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.byType(BilahDetailMenempel), findsNothing);
    });

    testWidgets('memuat kode, harga, tombol cari, titik posisi, dan chip', (
      tester,
    ) async {
      await _keDetail(tester);
      await tester.drag(find.byType(KepalaSaham), const Offset(0, -500));
      await tester.pumpAndSettle();
      final bilah = find.byType(BilahDetailMenempel);
      // JS3: kodenya judul yang menyusut ke dalam bilah, satu saja.
      final judul = find.byKey(kunciJudulMenyusut);
      expect(tester.widget<Text>(judul).data, 'BBCA');
      expect(
        tester.getCenter(judul).dy,
        lessThan(tester.getBottomLeft(bilah).dy),
      );
      expect(
        find.descendant(of: bilah, matching: find.text('1/4')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bilah,
          matching: find.bySemanticsLabel('Ganti saham'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bilah,
          matching: find.bySemanticsLabel('Lompat ke ML'),
        ),
        findsOneWidget,
      );
    });

    for (final skala in [1.3, 2.0]) {
      testWidgets('teks ${skala}x: bilah tidak terpotong', (tester) async {
        await _keDetail(tester, skala: skala);
        await tester.drag(find.byType(KepalaSaham), const Offset(0, -1500));
        await tester.pumpAndSettle();
        expect(find.byType(BilahDetailMenempel), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Bilah tidak menutupi lebih dari setengah layar.
        expect(
          tester.getSize(find.byType(BilahDetailMenempel)).height,
          lessThan(400),
        );
      });
    }
  });

  group('geser antar saham Watchlist saya', () {
    testWidgets('titik posisi i/N di kepala', (tester) async {
      await _keDetail(tester, kode: 'CUAN');
      expect(find.text('2/4'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Saham 2 dari 4 di Watchlist saya'),
        findsOneWidget,
      );
    });

    testWidgets('geser kiri membuka saham berikutnya, kanan sebelumnya', (
      tester,
    ) async {
      await _keDetail(tester, kode: 'CUAN');
      await tester.fling(find.byType(KepalaSaham), const Offset(-300, 0), 1500);
      await tester.pumpAndSettle();
      expect(_wadah(tester).read(sahamTerpilihProvider), 'DOOH');
      expect(find.text('3/4'), findsOneWidget);
      await tester.fling(find.byType(KepalaSaham), const Offset(300, 0), 1500);
      await tester.pumpAndSettle();
      await tester.fling(find.byType(KepalaSaham), const Offset(300, 0), 1500);
      await tester.pumpAndSettle();
      expect(_wadah(tester).read(sahamTerpilihProvider), 'BBCA');
    });

    testWidgets('mengikuti jari; lewat 110 px pil tampil dan lepas pindah', (
      tester,
    ) async {
      await _keDetail(tester, kode: 'BBCA');
      final harga = find.byKey(const Key('harga-detail'));
      final awal = tester.getTopLeft(harga).dx;
      final jari = await tester.startGesture(
        tester.getCenter(find.byType(KepalaSaham)),
      );
      await jari.moveBy(const Offset(-30, 0));
      await jari.moveBy(const Offset(-50, 0));
      await tester.pump();

      expect(tester.getTopLeft(harga).dx, lessThan(awal - 30));
      expect(find.textContaining('Lepas untuk pindah'), findsNothing);

      await jari.moveBy(const Offset(-60, 0));
      await tester.pump();
      expect(find.textContaining('Lepas untuk pindah ke'), findsOneWidget);

      await jari.up();
      await tester.pumpAndSettle();
      expect(_wadah(tester).read(sahamTerpilihProvider), isNot('BBCA'));
      expect(tester.getTopLeft(harga).dx, awal);
    });

    testWidgets('geser yang dibatalkan sistem tidak pindah', (tester) async {
      await _keDetail(tester, kode: 'BBCA');
      final jari = await tester.startGesture(
        tester.getCenter(find.byType(KepalaSaham)),
      );
      await jari.moveBy(const Offset(-30, 0));
      await jari.moveBy(const Offset(-200, 0));
      await tester.pump();

      await jari.cancel();
      await tester.pumpAndSettle();

      expect(_wadah(tester).read(sahamTerpilihProvider), 'BBCA');
    });

    testWidgets('di ujung daftar tertahan karet dan kembali', (tester) async {
      await _keDetail(tester, kode: 'BBCA');
      final harga = find.byKey(const Key('harga-detail'));
      final awal = tester.getTopLeft(harga).dx;
      final jari = await tester.startGesture(
        tester.getCenter(find.byType(KepalaSaham)),
      );
      await jari.moveBy(const Offset(30, 0));
      await jari.moveBy(const Offset(270, 0));
      await tester.pump();

      final geser = tester.getTopLeft(harga).dx - awal;
      expect(geser, greaterThan(0));
      expect(geser, lessThan(48));
      expect(find.textContaining('Lepas untuk pindah'), findsNothing);

      await jari.up();
      await tester.pumpAndSettle();
      expect(_wadah(tester).read(sahamTerpilihProvider), 'BBCA');
      expect(tester.getTopLeft(harga).dx, awal);
    });

    testWidgets('di ujung daftar tidak berputar balik', (tester) async {
      await _keDetail(tester, kode: 'BBCA');
      await tester.fling(find.byType(KepalaSaham), const Offset(300, 0), 1500);
      await tester.pumpAndSettle();
      expect(_wadah(tester).read(sahamTerpilihProvider), 'BBCA');
    });

    testWidgets('geser pelan diabaikan', (tester) async {
      await _keDetail(tester, kode: 'CUAN');
      await tester.drag(find.byType(KepalaSaham), const Offset(-60, 0));
      await tester.pumpAndSettle();
      expect(_wadah(tester).read(sahamTerpilihProvider), 'CUAN');
    });

    testWidgets('saham di luar Watchlist saya: tanpa titik, tanpa geser', (
      tester,
    ) async {
      await _keDetail(tester, kode: 'TLKM');
      expect(find.byType(TitikPosisi), findsNothing);
      await tester.fling(find.byType(KepalaSaham), const Offset(-300, 0), 1500);
      await tester.pumpAndSettle();
      expect(_wadah(tester).read(sahamTerpilihProvider), 'TLKM');
    });

    testWidgets('IHSG: tanpa titik dan tanpa geser', (tester) async {
      await _keDetail(tester, kode: '^JKSE');
      expect(find.byType(TitikPosisi), findsNothing);
    });

    testWidgets('aksi pembaca layar menggantikan geser', (tester) async {
      await _keDetail(tester, kode: 'CUAN');
      final handle = tester.ensureSemantics();
      final data = tester
          .getSemantics(
            find.bySemanticsLabel('Saham 2 dari 4 di Watchlist saya'),
          )
          .getSemanticsData();
      expect(data.customSemanticsActionIds, isNotNull);
      expect(data.customSemanticsActionIds, hasLength(2));
      handle.dispose();
    });
  });
}
