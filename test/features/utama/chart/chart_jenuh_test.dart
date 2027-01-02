/// JB14: garis support dan penanda jenuh bawah hanya di chart Detail.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/utama/chart/chart_harga.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/level_tampil.dart';
import 'package:zystock/features/utama/chart/painter_chart.dart';
import 'package:zystock/features/utama/chart/painter_jenuh.dart';
import 'package:zystock/features/utama/chart/tooltip_chart.dart';

/// Bar contoh paket jenuh bawah. ADRO berakhir Berbalik (support 2.280).
List<PriceBar> _bar(String kode) {
  final isi = jsonDecode(
    File('test/fixtures/jenuh_bawah/$kode.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return [
    for (final b in (isi['bar'] as List).cast<List<dynamic>>())
      PriceBar(
        ticker: kode,
        tradeDate: DateTime.parse('${b[0]}T00:00:00Z'),
        open: (b[1] as num).toDouble(),
        high: (b[2] as num).toDouble(),
        low: (b[3] as num).toDouble(),
        close: (b[4] as num).toDouble(),
        volume: (b[5] as num).toInt(),
      ),
  ];
}

class _Harga implements HargaRepository {
  const _Harga();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async =>
      _bar('ADRO');

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => null;
}

Future<ProviderContainer> _pasang(
  WidgetTester tester, {
  bool? denganJenuh,
}) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final wadah = ProviderContainer(
    overrides: [hargaRepositoryProvider.overrideWithValue(const _Harga())],
  );
  addTearDown(wadah.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: wadah,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 956,
              child: denganJenuh == null
                  ? const ChartHarga(kode: 'ADRO', denganZoom: true)
                  : ChartHarga(
                      kode: 'ADRO',
                      denganZoom: true,
                      denganJenuh: denganJenuh,
                    ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return wadah;
}

Finder _lapisan() => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is PainterJenuh,
);

PainterJenuh _pelukis(WidgetTester tester) =>
    tester.widget<CustomPaint>(_lapisan()).painter! as PainterJenuh;

void main() {
  testWidgets('bawaan mati: tanpa garis, penanda, dan keterangan', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    await _pasang(tester);
    expect(_pelukis(tester).scene.jenuh, isNull);
    expect(_lapisan(), paintsNothing);
    expect(find.bySemanticsLabel(RegExp('Jenuh bawah')), findsNothing);
    pegangan.dispose();
  });

  testWidgets('dinyalakan: garis putus-putus, penanda, label harga, dan '
      'keterangan pembaca layar', (tester) async {
    final pegangan = tester.ensureSemantics();
    await _pasang(tester, denganJenuh: true);
    final scene = _pelukis(tester).scene;
    expect(scene.garisJenuh, isNotEmpty);
    expect(scene.tandaJenuh, isNotEmpty);
    expect(scene.tagJenuh!.harga, 2280);
    expect(
      _lapisan(),
      paints
        ..line()
        ..line(),
    );
    expect(
      find.bySemanticsLabel(
        RegExp('Jenuh bawah: Berbalik, garis support 2\\.280'),
      ),
      findsOneWidget,
    );
    pegangan.dispose();
  });

  testWidgets('zoom: garis mengikuti jendela yang tampil', (tester) async {
    await _pasang(tester, denganJenuh: true);
    final awal = _pelukis(tester).scene;
    await tester.tap(find.text('30H'));
    await tester.pumpAndSettle();
    final sempit = _pelukis(tester).scene;
    expect(sempit.jumlah, lessThan(awal.jumlah));
    expect(sempit.garisJenuh.last.x2, closeTo(sempit.lebarPlot, 1e-9));
    expect(sempit.tagJenuh!.harga, 2280);
  });

  testWidgets('level S/R yang dikirim ke chat sama seperti tanpa jenuh', (
    tester,
  ) async {
    final tanpa = await _pasang(tester);
    final levelTanpa = tanpa.read(levelTampilProvider)['ADRO']!;
    await tester.pumpWidget(const SizedBox.shrink());
    final dengan = await _pasang(tester, denganJenuh: true);
    expect(_pelukis(tester).scene.jenuh, isNotNull);
    expect(dengan.read(levelTampilProvider)['ADRO'], levelTanpa);
  });

  testWidgets('kotak harga S/R tidak menimpa dan tidak menggandakan label '
      'support', (tester) async {
    await _pasang(tester, denganJenuh: true);
    for (final chip in ['30H', '60H', '90H', '120H']) {
      await tester.tap(find.text(chip));
      await tester.pumpAndSettle();
      final scene = _pelukis(tester).scene;
      final tag = scene.tagJenuh!;
      final kanvas = TestRecordingCanvas();
      PainterOverlaySr(scene).paint(kanvas, scene.ukuran);
      // Kotak diisi lalu digaris tepi: cukup ambil yang isian.
      final kotak = [
        for (final p in kanvas.invocations)
          if (p.invocation.memberName == #drawRRect &&
              (p.invocation.positionalArguments[1] as Paint).style ==
                  PaintingStyle.fill)
            (p.invocation.positionalArguments[0] as RRect).center,
      ];
      for (final k in kotak) {
        expect(
          (k.dy - tag.y).abs(),
          greaterThanOrEqualTo(13 - 1e-9),
          reason: chip,
        );
      }
      final kembar = [
        for (final l in [...scene.sr!.support, ...scene.sr!.resist])
          if (teksSumbuHarga('ADRO', l.harga) ==
                  teksSumbuHarga('ADRO', tag.harga) &&
              l.harga >= scene.petaHarga.terendah &&
              l.harga <= scene.petaHarga.tertinggi)
            l,
      ];
      final level = [...scene.sr!.support, ...scene.sr!.resist].where(
        (l) =>
            l.harga >= scene.petaHarga.terendah &&
            l.harga <= scene.petaHarga.tertinggi,
      );
      expect(kotak, hasLength(level.length - kembar.length), reason: chip);
    }
  });

  test('tooltip bar berkondisi memuat simbol dan kata (JB10)', () {
    final d = DataChart.dari('ADRO', _bar('ADRO'));
    final biasa = IsiTooltip.dari(d, d.jumlah - 1);
    final isi = IsiTooltip.dari(
      d,
      d.jumlah - 1,
      kondisi: KondisiJenuh.berbalik,
    );
    expect(isi.semuaBaris, contains('◆ Berbalik'));
    expect(biasa.semuaBaris, hasLength(isi.semuaBaris.length - 1));
    // Baris perubahan tetap paling bawah (diwarnai menurut arah).
    expect(isi.semuaBaris.last, isi.perubahan);
  });

  testWidgets('hanya chart Detail yang menyalakannya; tab IHSG tidak', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              supabaseUrl: '',
              supabasePublishableKey: '',
              modeMentah: 'sample',
            ),
          ),
        ],
        child: const ZyStockApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<bool> nyala(String tab) async {
      await tester.tap(
        find.descendant(of: find.byType(TabHalaman), matching: find.text(tab)),
      );
      await tester.pumpAndSettle();
      return tester.widget<ChartHarga>(find.byType(ChartHarga)).denganJenuh;
    }

    expect(await nyala('Detail saham'), isTrue);
    expect(await nyala('IHSG'), isFalse);
  });
}
