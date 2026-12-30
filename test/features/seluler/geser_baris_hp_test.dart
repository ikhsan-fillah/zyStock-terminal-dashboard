/// G15 (GB1, GB3 sampai GB6): baris "Perlu keputusan" ditarik ke kiri untuk
/// analisa ulang.
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/permintaan_analisa.dart';
import 'package:zystock/data/repositories/permintaan_analisa_repository.dart';
import 'package:zystock/features/seluler/data_permintaan_hp.dart';
import 'package:zystock/features/seluler/geser_baris_hp.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/ui/tema_seluler/ikon_seluler.dart';

import 'pasang_seluler.dart';

const _lebar = 360.0;
final _getar = <JenisGetar>[];
final _jadi = <String>[];

Finder _isi(String nama) => find.text('baris $nama');

double _geser(WidgetTester tester, String nama) =>
    tester.getTopLeft(_isi(nama)).dx;

/// Dua baris selebar 360 dalam daftar yang bisa digulir.
Future<void> _pasang(WidgetTester tester) async {
  _getar.clear();
  _jadi.clear();
  tester.view.physicalSize = const Size(_lebar, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [getarProvider.overrideWithValue(_getar.add)],
      child: MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              for (final nama in ['A', 'B'])
                GeserBaris(
                  label: 'Analisa ulang',
                  ikon: JenisIkon.kilau,
                  onJadi: () => _jadi.add(nama),
                  child: SizedBox(
                    height: 72,
                    width: double.infinity,
                    child: Text('baris $nama'),
                  ),
                ),
              const SizedBox(height: 1500),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Tarikan pelan sejauh [dx] sesudah isyaratnya menang.
Future<TestGesture> _tarik(WidgetTester tester, String nama, double dx) async {
  final g = await tester.startGesture(
    tester.getCenter(_isi(nama)) + const Offset(100, 0),
  );
  var waktu = Duration.zero;
  Future<void> gerak(double d) async {
    waktu += const Duration(milliseconds: 300);
    await g.moveBy(Offset(d, 0), timeStamp: waktu);
    await tester.pump();
  }

  await gerak(dx < 0 ? -30 : 30);
  for (var i = 0; i < 4; i++) {
    await gerak(dx / 4);
  }
  // Diam sebentar supaya kecepatannya nol saat dilepas.
  await gerak(0);
  await gerak(0);
  return g;
}

class _Server implements PermintaanAnalisaRepository {
  final List<String> dikirim = [];

  @override
  Future<List<PermintaanAnalisa>> terbaru(DateTime sejak) async => const [];

  @override
  Future<String> kirim(String ticker) async {
    dikirim.add(ticker);
    return 'baru';
  }

  @override
  Future<void> batalkan(String id) async {}
}

void main() {
  testWidgets('41% kembali, 43% jadi, satu getar di ambang', (tester) async {
    await _pasang(tester);
    var g = await _tarik(tester, 'A', -0.41 * _lebar);
    expect(_getar, isEmpty);
    await g.up();
    await tester.pumpAndSettle();
    expect(_jadi, isEmpty);
    expect(_geser(tester, 'A'), 0);

    g = await _tarik(tester, 'A', -0.43 * _lebar);
    expect(_getar, [JenisGetar.jadi]);
    expect(find.byKey(kunciPanelGeser), findsOneWidget);
    await g.up();
    await tester.pumpAndSettle();
    expect(_jadi, ['A']);
    expect(_getar, [JenisGetar.jadi]);
    // Baris tidak hilang (GB3).
    expect(_geser(tester, 'A'), 0);
    expect(find.byKey(kunciPanelGeser), findsNothing);
  });

  testWidgets('mundur dari ambang tidak bergetar lagi', (tester) async {
    await _pasang(tester);
    final g = await _tarik(tester, 'A', -0.6 * _lebar);
    await g.moveBy(const Offset(120, 0), timeStamp: const Duration(seconds: 5));
    await g.moveBy(Offset.zero, timeStamp: const Duration(seconds: 6));
    await g.up(timeStamp: const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(_getar, [JenisGetar.jadi]);
    expect(_jadi, isEmpty);
  });

  testWidgets('jentikan ke kiri di atas 900 px per detik jadi', (tester) async {
    await _pasang(tester);
    await tester.fling(_isi('A'), const Offset(-80, 0), 1300);
    await tester.pumpAndSettle();
    expect(_jadi, ['A']);
    await tester.fling(_isi('B'), const Offset(-80, 0), 600);
    await tester.pumpAndSettle();
    expect(_jadi, ['A']);
  });

  testWidgets('ke kanan hanya karet, tanpa panel', (tester) async {
    await _pasang(tester);
    final g = await _tarik(tester, 'A', 250);
    expect(_geser(tester, 'A'), inExclusiveRange(0, 30));
    expect(find.byKey(kunciPanelGeser), findsNothing);
    await g.up();
    await tester.pumpAndSettle();
    expect(_jadi, isEmpty);
  });

  testWidgets('gulir tegak tidak membuka baris (GB6)', (tester) async {
    await _pasang(tester);
    await tester.drag(_isi('B'), const Offset(-15, -60));
    await tester.pump();
    expect(find.byKey(kunciPanelGeser), findsNothing);
    expect(_jadi, isEmpty);
    expect(tester.getTopLeft(_isi('B')).dy, lessThan(72));
  });

  testWidgets('hanya satu baris terbuka (GB4)', (tester) async {
    await _pasang(tester);
    final a = await _tarik(tester, 'A', -100);
    expect(_geser(tester, 'A'), lessThan(-50));
    final b = await _tarik(tester, 'B', -100);
    await tester.pumpAndSettle();
    expect(_geser(tester, 'A'), 0);
    expect(_geser(tester, 'B'), lessThan(-50));
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
  });

  testWidgets('pembaca layar punya aksi "Analisa ulang" (GB5)', (tester) async {
    final pegangan = tester.ensureSemantics();
    await _pasang(tester);
    expect(
      tester.getSemantics(_isi('A')),
      matchesSemantics(
        label: 'baris A',
        customActions: const [CustomSemanticsAction(label: 'Analisa ulang')],
      ),
    );
    pegangan.dispose();
  });

  testWidgets('di tab Analisa: lembar konfirmasi, batal, lalu kirim', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final server = _Server();
    await pasangSeluler(
      tester,
      ukuran: const Size(390, 844),
      overrides: [
        permintaanAnalisaRepositoryProvider.overrideWithValue(server),
      ],
    );
    await tester.tap(tombolTab('Analisa'));
    await tester.pumpAndSettle();

    final baris = find.byType(GeserBaris).first;
    // Tombol di bawah baris sudah diganti isyarat (artboard 23a).
    expect(find.textContaining('Analisa ulang '), findsNothing);
    await tester.scrollUntilVisible(
      baris,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(baris), alignment: 0.4);
    await tester.pumpAndSettle();
    final awal = tester.getTopLeft(baris);

    await tester.drag(baris, const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(find.text('Kirim permintaan'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Kirim permintaan'), findsNothing);
    expect(tester.getTopLeft(baris), awal);
    expect(server.dikirim, isEmpty);
    expect(find.textContaining('dikirim'), findsNothing);

    await tester.drag(baris, const Offset(-250, 0));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kirim permintaan'));
    await tester.tap(find.text('Kirim permintaan'));
    await tester.pumpAndSettle();
    final kode = server.dikirim.single;
    expect(find.text('Analisa ulang $kode dikirim'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });
}
