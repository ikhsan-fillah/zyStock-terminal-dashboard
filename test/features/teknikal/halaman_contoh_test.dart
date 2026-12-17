import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/data_teknikal.dart';
import 'package:zystock/features/teknikal/halaman_contoh.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal/painter_kartu.dart';

final _grafik = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is PainterKartu,
);

/// Pembaca aset dari disk (tes tidak memakai rootBundle di dalam testWidgets).
Future<String> _dariDisk(String jalur) =>
    Future.value(File(jalur).readAsStringSync());

Widget _bungkus(Widget anak, Future<String> Function(String) muat) =>
    ProviderScope(
      overrides: [pemuatAsetTeknikalProvider.overrideWithValue(muat)],
      child: MaterialApp(home: Scaffold(body: anak)),
    );

void main() {
  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = const Size(1440, 900);
    binding.platformDispatcher.views.first.devicePixelRatio = 1;
  });
  tearDown(() {
    final v = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    v.resetPhysicalSize();
    v.resetDevicePixelRatio();
  });

  testWidgets('halaman Chart: judul, tag DATA CONTOH, seksi, panel Bukti', (
    tester,
  ) async {
    await tester.pumpWidget(
      _bungkus(const TampilanHalamanContoh(SubTabTeknikal.chart), _dariDisk),
    );
    await tester.pump();
    expect(find.text('21 bentuk chart untuk dipelajari'), findsOneWidget);
    expect(find.text('DATA CONTOH'), findsOneWidget);
    expect(find.text('TREN DAN KEJADIAN · 5'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('kartu-teknikal-uptrend')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('panel-sumber-teknikal')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('BUKTI · BACA DENGAN HATI-HATI'), findsOneWidget);
  });

  testWidgets('kolom grid mengikuti lebar', (tester) async {
    expect(UkuranHalamanTeknikal.kolom(SubTabTeknikal.chart, 1400), 3);
    expect(UkuranHalamanTeknikal.kolom(SubTabTeknikal.chart, 1000), 2);
    expect(UkuranHalamanTeknikal.kolom(SubTabTeknikal.stochRsi, 1400), 2);
    expect(UkuranHalamanTeknikal.kolom(SubTabTeknikal.macd, 600), 1);
  });

  testWidgets('memuat: indikator kecil, tanpa grafik', (tester) async {
    final belum = Completer<String>();
    await tester.pumpWidget(
      _bungkus(
        const TampilanHalamanContoh(SubTabTeknikal.macd),
        (_) => belum.future,
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_grafik, findsNothing);
  });

  testWidgets('JSON rusak: ZyEmptyState dengan pesan jujur, tanpa grafik', (
    tester,
  ) async {
    await tester.pumpWidget(
      _bungkus(
        const TampilanHalamanContoh(SubTabTeknikal.stochRsi),
        (_) => Future.value('{"versi": 2}'),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('galat-teknikal')), findsOneWidget);
    expect(find.text('Data contoh Stoch RSI gagal dimuat'), findsOneWidget);
    expect(find.textContaining('versi 2 tidak dikenal'), findsOneWidget);
    expect(find.text('GAGAL DIMUAT'), findsOneWidget);
    expect(find.byKey(const ValueKey('tag-data-contoh')), findsNothing);
    expect(_grafik, findsNothing);
  });

  testWidgets('file aset tidak terbaca: pesan jujur', (tester) async {
    await tester.pumpWidget(
      _bungkus(
        const TampilanHalamanContoh(SubTabTeknikal.chart),
        (_) => Future.error(Exception('hilang')),
      ),
    );
    await tester.pump();
    expect(
      find.textContaining('contoh_chart.json: file aset tidak bisa dibaca'),
      findsOneWidget,
    );
  });
}
