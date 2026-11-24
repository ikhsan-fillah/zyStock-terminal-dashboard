import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/rencana_level.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/swing/chart_swing.dart';
import 'package:zystock/features/utama/data_utama.dart';

List<PriceBar> _bar(int n) => [
  for (var i = 0; i < n; i++)
    PriceBar(
      ticker: 'BBCA',
      tradeDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
      open: 5000 + i.toDouble(),
      high: 5010 + i.toDouble(),
      low: 4990 + i.toDouble(),
      close: 5005 + i.toDouble(),
      volume: 1000,
    ),
];

Future<void> _pasang(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        barUtamaProvider('BBCA').overrideWith((ref) async => _bar(120)),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChartSwing(
              kode: 'BBCA',
              level: const RencanaLevel(
                zonaBawah: 5100,
                zonaAtas: 5150,
                sl: 5000,
                tp1: 5300,
                tp2: 5400,
              ),
              tanggalAnalisa: DateTime.utc(2026, 3, 1),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _teksHari(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey('teks-hari-terlihat-swing')))
    .data!;

void main() {
  testWidgets('awalnya 45 hari bursa terlihat', (tester) async {
    await _pasang(tester);
    expect(_teksHari(tester), '45 hari bursa terlihat');
  });

  testWidgets('chip 90H mengubah jumlah hari terlihat', (tester) async {
    await _pasang(tester);
    await tester.tap(find.text('90H'));
    await tester.pumpAndSettle();
    expect(_teksHari(tester), '90 hari bursa terlihat');
  });

  testWidgets('scroll naik memperbesar (hari berkurang), turun sebaliknya', (
    tester,
  ) async {
    await _pasang(tester);
    final pusat = tester.getCenter(find.byType(CustomPaint).last);
    final tetikus = TestPointer(1, PointerDeviceKind.mouse);

    await tester.sendEventToBinding(tetikus.hover(pusat));
    await tester.sendEventToBinding(tetikus.scroll(const Offset(0, -20)));
    await tester.pumpAndSettle();
    expect(_teksHari(tester), '38 hari bursa terlihat');

    await tester.sendEventToBinding(tetikus.scroll(const Offset(0, 20)));
    await tester.pumpAndSettle();
    await tester.sendEventToBinding(tetikus.scroll(const Offset(0, 20)));
    await tester.pumpAndSettle();
    expect(_teksHari(tester), '53 hari bursa terlihat');
  });
}
