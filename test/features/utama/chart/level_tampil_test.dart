import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/sr_fibo.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/chart/chart_harga.dart';
import 'package:zystock/features/utama/chart/level_tampil.dart';
import 'package:zystock/features/utama/chart/painter_chart.dart';

Future<ProviderContainer> _pasang(
  WidgetTester tester, {
  String kode = 'BBCA',
  bool denganSrFibo = true,
}) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final wadah = ProviderContainer(
    overrides: [
      hargaRepositoryProvider.overrideWithValue(const HargaRepositoryContoh()),
    ],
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
              child: ChartHarga(
                kode: kode,
                denganZoom: true,
                denganSrFibo: denganSrFibo,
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

/// S/R yang benar-benar digambar.
HasilSr? _digambar(WidgetTester tester) {
  for (final c in tester.widgetList<CustomPaint>(find.byType(CustomPaint))) {
    final p = c.painter;
    if (p is PainterOverlaySr) return p.scene.sr;
  }
  return null;
}

List<(double, int)> _angka(List<LevelSr> level) => [
  for (final l in level) (l.harga, l.sentuhan),
];

void main() {
  testWidgets('level jendela yang tampil dilaporkan, sama dengan yang '
      'digambar', (tester) async {
    final wadah = await _pasang(tester);
    final level = wadah.read(levelTampilProvider)['BBCA']!;
    final gambar = _digambar(tester)!;
    expect(level.jumlahBar, 90);
    expect(level.disembunyikan, isFalse);
    expect(_angka(level.sr.support), _angka(gambar.support));
    expect(_angka(level.sr.resist), _angka(gambar.resist));
    expect(level.sr.support, isNotEmpty);
  });

  testWidgets('zoom mengubah jendela dan level yang dilaporkan', (
    tester,
  ) async {
    final wadah = await _pasang(tester);
    final awal = wadah.read(levelTampilProvider)['BBCA']!;
    await tester.tap(find.text('30H'));
    await tester.pumpAndSettle();
    final sempit = wadah.read(levelTampilProvider)['BBCA']!;
    expect(sempit.jumlahBar, 30);
    expect(sempit, isNot(awal));
    expect(_angka(sempit.sr.support), _angka(_digambar(tester)!.support));
    expect(_angka(sempit.sr.resist), _angka(_digambar(tester)!.resist));
  });

  testWidgets('S/R dimatikan: tetap dihitung dari jendela yang sama', (
    tester,
  ) async {
    final wadah = await _pasang(tester);
    final nyala = wadah.read(levelTampilProvider)['BBCA']!;
    await tester.tap(find.text('S/R'));
    await tester.pumpAndSettle();
    final mati = wadah.read(levelTampilProvider)['BBCA']!;
    expect(mati.disembunyikan, isTrue);
    expect(mati.jumlahBar, nyala.jumlahBar);
    expect(_angka(mati.sr.support), _angka(nyala.sr.support));
    expect(_angka(mati.sr.resist), _angka(nyala.sr.resist));
  });

  testWidgets('hover tidak mengirim ulang', (tester) async {
    final wadah = await _pasang(tester);
    var ubah = 0;
    wadah.listen(levelTampilProvider, (_, _) => ubah++);
    final p = TestPointer(1, PointerDeviceKind.mouse);
    final pusat = tester.getCenter(
      find.byKey(const ValueKey('area-gambar-chart')),
    );
    await tester.sendEventToBinding(p.hover(pusat));
    await tester.pump();
    await tester.sendEventToBinding(p.hover(pusat + const Offset(40, 0)));
    await tester.pump();
    await tester.tap(find.text('MA20'));
    await tester.pumpAndSettle();
    expect(ubah, 0);
  });

  testWidgets('chart tanpa S/R (IHSG) tidak melapor', (tester) async {
    final wadah = await _pasang(tester, denganSrFibo: false);
    expect(wadah.read(levelTampilProvider), isEmpty);
  });
}
