import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/jurnal/grafik_jurnal.dart';
import 'package:zystock/features/swing/jurnal/data_jurnal.dart';
import 'package:zystock/features/swing/jurnal/panel_grafik_jurnal.dart';

import '../../../core/swing/jurnal/fixture_jurnal.dart';
import 'pasang_jurnal.dart';

Future<void> _pasang(WidgetTester tester, DataJurnal data) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: tinggiPanelGrafik,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: PanelKurvaEkuitas(data: data)),
              Expanded(child: PanelDistribusiR(data: data)),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('grafik berisi: nilai terbaca lewat Semantics dan teks', (
    tester,
  ) async {
    final data = DataJurnal(
      baris: fixtureJurnal(),
      hariAcuan: acuanFixture,
      contoh: false,
    );
    await _pasang(tester, data);
    expect(tester.takeException(), isNull);
    expect(find.text('▲ +9,50R'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(r'Nilai akhir \+9,50R dari 13 entry, 25 Nov 2026'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(ucapanHistogram(histogramR(data.baris))),
      findsOneWidget,
    );
    for (final t in TabungR.values) {
      expect(find.text(t.label), findsOneWidget, reason: t.label);
    }
  });

  testWidgets('tanpa R: dua panel berstatus kosong, tanpa angka 0', (
    tester,
  ) async {
    final data = DataJurnal(
      baris: fixtureJurnal().where((b) => b.r == null).toList(),
      hariAcuan: acuanFixture,
      contoh: false,
    );
    await _pasang(tester, data);
    expect(find.text('○ KOSONG'), findsNWidgets(2));
    expect(find.textContaining('Kurva menunggu'), findsOneWidget);
    expect(find.textContaining('Histogram menunggu'), findsOneWidget);
    expect(find.textContaining('0,00R'), findsNothing);
  });

  testWidgets('data contoh memberi tag CONTOH', (tester) async {
    await pasangJurnal(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('CONTOH'), findsWidgets);
    expect(find.text('DISTRIBUSI R'), findsOneWidget);
  });
}
