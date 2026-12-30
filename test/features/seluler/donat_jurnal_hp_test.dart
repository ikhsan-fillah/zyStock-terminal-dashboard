// G10: donat hasil di Jurnal HP, DN1 sampai DN5.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/jurnal/baris_jurnal.dart';
import 'package:zystock/core/swing/jurnal/ringkasan_jurnal.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/features/seluler/donat_jurnal_hp.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/ui/tema_seluler/tema_seluler.dart';

RingkasanJurnal _ringkasan(Map<StatusSentuh, int> cacah) =>
    RingkasanJurnal.dari([
      for (final MapEntry(key: s, value: n) in cacah.entries)
        for (var i = 0; i < n; i++)
          BarisJurnal.susun(
            ticker: 'AAAA',
            tanggal: DateTime(2026, 12, 1),
            hariAcuan: DateTime(2026, 12, 23),
            status: s,
          ),
    ]);

final _lengkap = _ringkasan({
  StatusSentuh.tp2Tersentuh: 8,
  StatusSentuh.slTersentuh: 6,
  StatusSentuh.batalSebelumEntry: 3,
  StatusSentuh.terlewat: 2,
  StatusSentuh.kedaluwarsa: 2,
});

final _getar = <JenisGetar>[];

Future<void> _pasang(
  WidgetTester tester,
  RingkasanJurnal r, {
  Size ukuran = const Size(390, 844),
  double skala = 1,
  ScrollController? gulir,
}) async {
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
            controller: gulir,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [DonatJurnalHp(r), const SizedBox(height: 900)],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Titik di cincin pada [derajat] (−90 = atas).
Offset _di(WidgetTester tester, double derajat) {
  final kotak = tester.getRect(find.byKey(const Key('donat')));
  final r = 92 * kotak.width / 260;
  final a = derajat * math.pi / 180;
  return kotak.center + Offset(r * math.cos(a), r * math.sin(a));
}

void main() {
  setUp(_getar.clear);

  testWidgets('buka: TP kena terpilih tanpa getar; legenda dan ketuk iris', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    await _pasang(tester, _lengkap);

    expect(find.text('Hasil 21 analisa'), findsOneWidget);
    expect(find.text('ketuk atau geser jari'), findsOneWidget);
    expect(find.text('TP kena, 38%'), findsOneWidget);
    expect(_getar, isEmpty);
    expect(
      find.bySemanticsLabel(
        'Donat hasil 21 analisa selesai: TP kena 8, SL kena 6, Batal 3, '
        'Terlewat 2, Kedaluwarsa 2.',
      ),
      findsOneWidget,
    );
    // Ambigu nol tetap ada di legenda dengan "0".
    expect(find.text('Ambigu'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.text('SL kena'));
    await tester.pumpAndSettle();
    expect(find.text('SL kena, 29%'), findsOneWidget);
    await tester.tap(find.text('SL kena'));
    await tester.pumpAndSettle();
    expect(_getar, [JenisGetar.pilih]);

    await tester.tapAt(_di(tester, 180));
    await tester.pumpAndSettle();
    expect(find.text('Batal, 14%'), findsOneWidget);
    pegangan.dispose();
  });

  testWidgets('geser memutar melewati titik atas', (tester) async {
    await _pasang(tester, _lengkap);
    final jari = await tester.startGesture(_di(tester, -120));
    await jari.moveTo(_di(tester, -100));
    await jari.moveTo(_di(tester, -60));
    await tester.pump();
    expect(find.text('TP kena, 38%'), findsOneWidget);
    await jari.moveTo(_di(tester, -105));
    await tester.pump();
    expect(find.text('Kedaluwarsa, 10%'), findsOneWidget);
    await jari.up();
    await tester.pumpAndSettle();
  });

  testWidgets('geser tegak tetap menggulir', (tester) async {
    final gulir = ScrollController();
    addTearDown(gulir.dispose);
    await _pasang(tester, _lengkap, gulir: gulir);
    await tester.dragFrom(_di(tester, 0), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(gulir.offset, greaterThan(100));
    expect(find.text('TP kena, 38%'), findsOneWidget);
    expect(_getar, isEmpty);
  });

  testWidgets('saringan membuat irisan terpilih nol: pindah', (tester) async {
    await _pasang(tester, _lengkap);
    await tester.tap(find.text('SL kena'));
    await tester.pumpAndSettle();
    await _pasang(tester, _ringkasan({StatusSentuh.tp1Tersentuh: 4}));
    expect(find.text('TP kena, 100%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('belum ada analisa selesai: tanpa donat (DN5)', (tester) async {
    await _pasang(tester, _ringkasan({StatusSentuh.menungguEntry: 3}));
    expect(find.byKey(const Key('donat')), findsNothing);
    expect(find.text('Belum ada analisa selesai.'), findsOneWidget);
  });

  testWidgets('tidak overflow di 360 dan 390 dengan teks 200%', (tester) async {
    for (final ukuran in const [Size(360, 740), Size(390, 844)]) {
      for (final skala in const [1.0, 2.0]) {
        await _pasang(tester, _lengkap, ukuran: ukuran, skala: skala);
        expect(tester.takeException(), isNull, reason: '$ukuran $skala');
      }
    }
  });
}
