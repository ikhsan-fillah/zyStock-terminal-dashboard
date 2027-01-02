// G8, SC1 sampai SC6: satu jari mendatar di kartu chart = susur per bar.
import 'dart:ui' show SemanticsAction;

import 'dart:ui' show SemanticsActionEvent;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/core/format/format_tanggal.dart';
import 'package:zystock/core/seluler/detail_saham.dart';
import 'package:zystock/core/seluler/waktu_wib.dart';
import 'package:zystock/features/seluler/data_detail.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/grafik_candle.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/core/idx/tick_size.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/seluler/data_ihsg_seluler.dart';
import 'package:zystock/ui/tema_seluler/tema_seluler.dart';

import 'pasang_seluler.dart';

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)));

final _getar = <JenisGetar>[];

Future<ProviderContainer> _buka(WidgetTester tester) async {
  _getar.clear();
  await pasangSeluler(
    tester,
    ukuran: const Size(412, 915),
    overrides: [getarProvider.overrideWithValue(_getar.add)],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  final wadah = _wadah(tester);
  wadah.read(sahamTerpilihProvider.notifier).pilih('BBCA');
  await tester.pumpAndSettle();
  // Cukup tinggi supaya harga besar dan chart sama-sama terlihat.
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
  await tester.pumpAndSettle();
  _getar.clear(); // getar ganti tab tidak dihitung
  return wadah;
}

// MC4: chart memakai riwayat panjang, jadi indeks bar dihitung dari sana.
DataChart _data(ProviderContainer w) =>
    w.read(dataChartHpProvider('BBCA')).value!.data;

String _harga(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('harga-detail'))).data!;

/// Node chart sendiri; penanda tanda (MT) punya node terpisah.
final _simpulChart = find
    .descendant(
      of: find.byType(GrafikCandle),
      matching: find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.image == true,
      ),
    )
    .first;

/// Titik di dalam chart, di bagian yang terlihat di atas dock.
Offset _titik(WidgetTester tester, double x) {
  final kotak = tester.getRect(find.byType(GrafikCandle));
  return Offset(x, kotak.top + 60);
}

void main() {
  testWidgets('SC1, SC2: seret mendatar = susur; harga dan tanggal mengikuti', (
    tester,
  ) async {
    final wadah = await _buka(tester);
    final data = _data(wadah);
    final akhir = data.jumlah - 1;
    expect(_harga(tester), formatHarga(data.bar[akhir].close));

    final jari = await tester.startGesture(_titik(tester, 300));
    await jari.moveBy(const Offset(-40, 0));
    await jari.moveBy(const Offset(-80, 0));
    await tester.pump();

    final i = wadah.read(susurDetailProvider)!;
    expect(i, lessThan(akhir));
    expect(wadah.read(jendelaDetailProvider), const JendelaChart());
    expect(_harga(tester), formatHarga(data.bar[i].close));
    expect(
      find.text('Tutup ${tanggalBursaPanjang(data.bar[i].tradeDate)}'),
      findsOneWidget,
    );
    expect(find.text('C ${formatHarga(data.bar[i].close)}'), findsOneWidget);
    expect(_getar, [JenisGetar.pilih]); // SC4: sekali saja

    await jari.moveBy(const Offset(-60, 0));
    await tester.pump();
    expect(wadah.read(susurDetailProvider), lessThan(i));
    expect(_getar, [JenisGetar.pilih]);

    // SC3: dilepas, kembali ke bar terakhir.
    await jari.up();
    await tester.pumpAndSettle();
    expect(wadah.read(susurDetailProvider), isNull);
    expect(_harga(tester), formatHarga(data.bar[akhir].close));
  });

  testWidgets('SC2: ujung kiri dan kanan jendela', (tester) async {
    final wadah = await _buka(tester);
    final data = _data(wadah);

    final jari = await tester.startGesture(_titik(tester, 200));
    await jari.moveBy(const Offset(-60, 0));
    await jari.moveTo(_titik(tester, 0));
    await tester.pump();
    expect(wadah.read(susurDetailProvider), data.jumlah - 60);
    await jari.moveTo(_titik(tester, 411));
    await tester.pump();
    expect(wadah.read(susurDetailProvider), data.jumlah - 1);
    await jari.up();
    await tester.pumpAndSettle();
  });

  testWidgets('SC1: tegak tetap menggulir, tanpa susur', (tester) async {
    final wadah = await _buka(tester);
    final sebelum = tester.getTopLeft(find.byType(GrafikCandle)).dy;

    await tester.timedDragFrom(
      _titik(tester, 200),
      const Offset(0, -150),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();

    expect(wadah.read(susurDetailProvider), isNull);
    expect(tester.getTopLeft(find.byType(GrafikCandle)).dy, lessThan(sebelum));
    expect(_getar, isEmpty);
  });

  testWidgets('SC1: jari kedua menghentikan susur lalu memperbesar', (
    tester,
  ) async {
    final wadah = await _buka(tester);
    final a = await tester.startGesture(_titik(tester, 230), pointer: 1);
    await a.moveBy(const Offset(-60, 0));
    await tester.pump();
    expect(wadah.read(susurDetailProvider), isNotNull);

    final b = await tester.startGesture(_titik(tester, 260), pointer: 2);
    for (var i = 0; i < 6; i++) {
      await a.moveBy(const Offset(-10, 0));
      await b.moveBy(const Offset(12, 0));
      await tester.pump();
    }
    expect(wadah.read(susurDetailProvider), isNull);
    expect(wadah.read(jendelaDetailProvider).lebar, lessThan(60));

    // Jari yang tertinggal tidak memulai susur lagi.
    await b.up();
    await a.moveBy(const Offset(-70, 0));
    await tester.pump();
    expect(wadah.read(susurDetailProvider), isNull);
    await a.up();
    await tester.pumpAndSettle();
  });

  testWidgets('SC6: pembaca layar pindah bar dengan naik dan turun', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    final wadah = await _buka(tester);
    final data = _data(wadah);
    final akhir = data.jumlah - 1;
    String nilai(int i) =>
        '${formatTanggal(data.bar[i].tradeDate)}, '
        'tutup ${formatHarga(data.bar[i].close)}';

    final simpul = tester.getSemantics(_simpulChart);
    expect(simpul.value, nilai(akhir));
    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        type: SemanticsAction.decrease,
        nodeId: simpul.id,
        viewId: tester.view.viewId,
      ),
    );
    await tester.pumpAndSettle();
    expect(wadah.read(susurDetailProvider), akhir - 1);
    expect(tester.getSemantics(_simpulChart).value, nilai(akhir - 1));
    expect(_harga(tester), formatHarga(data.bar[akhir - 1].close));

    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        type: SemanticsAction.increase,
        nodeId: simpul.id,
        viewId: tester.view.viewId,
      ),
    );
    await tester.pumpAndSettle();
    expect(wadah.read(susurDetailProvider), isNull);
    pegangan.dispose();
  });

  testWidgets('SC2, SC3: bar pertama "-"; angka kembali tetap di tick IDX', (
    tester,
  ) async {
    PriceBar bar(int hari, double tutup) => PriceBar(
      ticker: 'BBCA',
      tradeDate: DateTime(2026, 11, hari),
      open: tutup,
      high: tutup,
      low: tutup,
      close: tutup,
      volume: 100,
    );
    // Tiga bar saja: saham dengan riwayat pendek.
    final data = DataChart.dari('BBCA', [
      bar(16, 1000),
      bar(17, 1210),
      bar(18, 1505),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buatTemaSeluler(),
          home: Scaffold(
            body: KepalaSaham(
              kode: 'BBCA',
              data: data,
              ringkasan: RingkasanIhsg(
                status: FreshnessStatus.segar,
                tanggal: DateTime(2026, 11, 18),
                tutup: 1505,
                selisih: 295,
                persen: 24.38,
              ),
            ),
          ),
        ),
      ),
    );
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(KepalaSaham)),
    );
    wadah.read(susurDetailProvider.notifier).atur(0);
    await tester.pump();
    expect(_harga(tester), '1.000');
    expect(find.text('-'), findsOneWidget);

    wadah.read(susurDetailProvider.notifier).atur(null);
    await tester.pump();
    final antara = <int>{};
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 30));
      final n = int.parse(_harga(tester).replaceAll('.', ''));
      expect(kelipatanTick(n), isTrue, reason: '$n');
      antara.add(n);
    }
    expect(antara.where((n) => n > 1000 && n < 1505), isNotEmpty);
    await tester.pumpAndSettle();
    expect(_harga(tester), '1.505');
  });
}
