// Tahap T7: Saham terkuat di chart (ST8 sampai ST10, HS13a, HS13b, IN1, LB3).
// Dijalankan di Z1.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/indikator_buy_sell.dart';
import 'package:zystock/core/buy_sell/saham_terkuat.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/detail/buy_sell/baris_tanda.dart';
import 'package:zystock/features/detail/buy_sell/data_buy_sell.dart';
import 'package:zystock/features/detail/buy_sell/lapisan_tanda.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';

const _kode = 'UNVR';

final _bar = [
  for (var i = 0; i < 300; i++)
    PriceBar(
      ticker: _kode,
      tradeDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
      open: 1000.0 + i,
      high: 1040.0 + i,
      low: 980.0 + i,
      close: 1020.0 + i,
      volume: 1000000,
    ),
];

SceneChart _scene(RentangChart r, double lebar) => SceneChart.buat(
  data: DataChart.dari(_kode, _bar),
  rentang: r,
  konfig: const KonfigChart(),
  ukuran: ui.Size(lebar, 494),
);

/// BUY di 280 (berakhir tren patah di 290), BUY di 295 masih berjalan, SELL di
/// 285, dan semua label muncul di 292.
HasilSahamTerkuat _hasil({bool peringkat = true}) {
  List<bool> di(int i) => [for (var j = 0; j < 300; j++) j == i];
  final label = {for (final l in LabelTerkuat.values) l: di(292)};
  return HasilSahamTerkuat(
    bar: _bar,
    dibuang: 0,
    aktif: label,
    mulai: label,
    buy: peringkat
        ? const [
            (indeks: 280, sebab: SebabBuy.tembus),
            (indeks: 295, sebab: SebabBuy.volume),
          ]
        : const [],
    sell: const [285],
    trenPatah: peringkat ? const [290] : const [],
    buka: peringkat ? 295 : null,
    trenNaik: List.filled(300, true),
    terkuat: List.filled(300, peringkat ? true : null),
    peringkatAda: peringkat,
  );
}

Future<void> _pasang(
  WidgetTester tester, {
  Set<LabelTerkuat> label = const {},
  bool sementara = false,
  bool peringkat = true,
  double lebar = 1280,
  RentangChart rentang = RentangChart.h90,
}) async {
  tester.view
    ..physicalSize = Size(lebar, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final scene = _scene(rentang, lebar);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        pilihanTandaAwalProvider.overrideWithValue(PilihanTanda.terkuat),
        labelAwalProvider.overrideWithValue(label),
        terkuatProvider(_kode).overrideWithValue(_hasil(peringkat: peringkat)),
        sellSementaraProvider(_kode).overrideWithValue(sementara),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const BarisTanda(),
              SizedBox(
                width: scene.ukuran.width,
                height: scene.ukuran.height,
                child: LapisanTanda(kode: _kode, scene: scene),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder _tanda(String sisi, int i) =>
    find.byKey(Key('bs-tanda-$sisi-${kunciHari(_bar[i].tradeDate)}'));

Finder _label(LabelTerkuat l) =>
    find.byKey(Key('bs-label-${l.kode}-${kunciHari(_bar[292].tradeDate)}'));

void main() {
  testWidgets('BUY, SELL, dan BUY berjalan', (t) async {
    await _pasang(t);
    expect(_tanda('buy', 280), findsOneWidget);
    expect(_tanda('sell', 285), findsOneWidget);
    expect(_tanda('buy', 295), findsOneWidget);
    for (final l in LabelTerkuat.values) {
      expect(_label(l), findsNothing);
    }
    await t.tap(_tanda('buy', 295));
    await t.pumpAndSettle();
    expect(find.text('BUY masih berjalan, belum tren patah.'), findsOneWidget);
    expect(find.text('Sebab: Volume bangun'), findsOneWidget);
  });

  for (final l in LabelTerkuat.values) {
    testWidgets('label ${l.kode} sendiri', (t) async {
      await _pasang(t, label: {l});
      for (final x in LabelTerkuat.values) {
        expect(_label(x), x == l ? findsOneWidget : findsNothing);
      }
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('semua label tidak saling menimpa di tiga lebar', (t) async {
    for (final lebar in [1080.0, 1280.0, 1920.0]) {
      await _pasang(t, label: LabelTerkuat.values.toSet(), lebar: lebar);
      final kotak = [for (final l in LabelTerkuat.values) t.getRect(_label(l))];
      for (final (i, a) in kotak.indexed) {
        for (final b in kotak.skip(i + 1)) {
          expect(a.deflate(0.5).overlaps(b), false);
        }
      }
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('lebih dari 130 candle memakai kode', (t) async {
    await _pasang(t, label: {LabelTerkuat.js}, rentang: RentangChart.y1);
    expect(find.text('JS'), findsOneWidget);
  });

  testWidgets('menyalakan label lewat tombol', (t) async {
    await _pasang(t);
    await t.tap(find.byKey(const Key('bs-label-pilih-P')));
    await t.pump();
    expect(_label(LabelTerkuat.p), findsOneWidget);
  });

  testWidgets('SELL sementara muncul dan hilang, tanpa BUY sementara', (
    t,
  ) async {
    await _pasang(t, sementara: true);
    expect(_tanda('sell', 299), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('BUY sementara')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await _pasang(t);
    expect(_tanda('sell', 299), findsNothing);
  });

  testWidgets('tanpa peringkat: BUY tidak digambar, label jalan', (t) async {
    await _pasang(t, peringkat: false, label: {LabelTerkuat.s});
    expect(_tanda('buy', 280), findsNothing);
    expect(_tanda('sell', 285), findsOneWidget);
    expect(_label(LabelTerkuat.s), findsOneWidget);
  });

  test('pilihan label tersimpan', () {
    Set<LabelTerkuat>? simpan;
    final c = ProviderContainer(
      overrides: [simpanLabelProvider.overrideWithValue((l) => simpan = l)],
    );
    addTearDown(c.dispose);
    expect(c.read(labelNyalaProvider), isEmpty);
    c.read(labelNyalaProvider.notifier).ganti(LabelTerkuat.kt);
    expect(simpan, {LabelTerkuat.kt});
    c.read(labelNyalaProvider.notifier).ganti(LabelTerkuat.kt);
    expect(simpan, isEmpty);
  });

  test('baris label membungkus saat sempit', () {
    expect(
      tinggiBarisLabel(360, TextScaler.noScaling) >
          tinggiBarisLabel(1200, TextScaler.noScaling),
      true,
    );
  });
}
