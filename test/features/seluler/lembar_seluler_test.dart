import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/seluler/data_analisa_hp.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/lembar_analisa_hp.dart';
import 'package:zystock/features/seluler/lembar_broker_hp.dart';
import 'package:zystock/features/seluler/lembar_cari.dart';
import 'package:zystock/features/seluler/lembar_istilah.dart';
import 'package:zystock/features/seluler/lembar_minta_analisa_hp.dart';
import 'package:zystock/features/seluler/lembar_seluler.dart';
import 'package:zystock/features/seluler/pesan_seluler.dart';
import 'package:zystock/features/seluler/riwayat_jurnal_hp.dart';
import 'package:zystock/core/seluler/istilah.dart';
import 'package:zystock/ui/tema_seluler/tema_seluler.dart';

import 'pasang_seluler.dart';

const _isi = Key('isi-lembar');

/// App kecil dengan tombol yang membuka lembar; hasilnya dicatat di [hasil].
Future<List<String?>> _pasang(
  WidgetTester tester, {
  bool diam = false,
  int baris = 3,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final hasil = <String?>[];
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buatTemaSeluler(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: diam),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => hasil.add(
                await bukaLembarSeluler<String>(
                  context,
                  builder: (context) => ListView(
                    key: _isi,
                    shrinkWrap: true,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop('dipilih'),
                        child: const Text('Pilih'),
                      ),
                      for (var i = 0; i < baris; i++)
                        SizedBox(height: 60, child: Text('Baris $i')),
                    ],
                  ),
                ),
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ),
  );
  return hasil;
}

Future<void> _buka(WidgetTester tester) async {
  await tester.tap(find.text('Buka'));
  await tester.pumpAndSettle();
}

/// Tinggi badan lembar.
double _tinggi(WidgetTester tester) =>
    tester.getSize(find.byKey(kunciBadanLembar)).height;

/// Menarik gagang pelan sejauh [bagian] dari tinggi lembar, lalu melepas diam.
Future<void> _tarik(WidgetTester tester, double bagian) async {
  final jarak = _tinggi(tester) * bagian;
  final jari = await tester.startGesture(
    tester.getCenter(find.byKey(kunciGagangLembar)),
  );
  // GD3: seret mulai sesudah 6 px; titik nol dihitung dari situ.
  await jari.moveBy(const Offset(0, 7));
  for (var i = 0; i < 10; i++) {
    await jari.moveBy(
      Offset(0, jarak / 10),
      timeStamp: Duration(milliseconds: 100 * (i + 1)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await jari.moveBy(Offset.zero, timeStamp: const Duration(seconds: 3));
  await jari.up(timeStamp: const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

List<Object?> _rekamGetar(WidgetTester tester) {
  final panggilan = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (c) async {
      if (c.method == 'HapticFeedback.vibrate') panggilan.add(c.arguments);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return panggilan;
}

void main() {
  testWidgets('tarik 34% kembali, 36% menutup (LB3)', (tester) async {
    final hasil = await _pasang(tester, baris: 8);
    await _buka(tester);

    await _tarik(tester, 0.34);
    expect(find.byKey(_isi), findsOneWidget);
    await _tarik(tester, 0.36);
    expect(find.byKey(_isi), findsNothing);
    expect(hasil, [null]);
  });

  testWidgets('jentikan cepat menutup walau pendek (LB3)', (tester) async {
    await _pasang(tester, baris: 8);
    await _buka(tester);

    await tester.fling(
      find.byKey(kunciGagangLembar),
      const Offset(0, 80),
      1500,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(_isi), findsNothing);
  });

  testWidgets('menarik ke atas memakai karet, paling jauh 36 px', (
    tester,
  ) async {
    await _pasang(tester, baris: 8);
    await _buka(tester);
    final awal = tester.getTopLeft(find.byKey(kunciBadanLembar)).dy;

    final jari = await tester.startGesture(
      tester.getCenter(find.byKey(kunciGagangLembar)),
    );
    await jari.moveBy(const Offset(0, -7));
    await jari.moveBy(const Offset(0, -400));
    await tester.pump();

    final naik = awal - tester.getTopLeft(find.byKey(kunciBadanLembar)).dy;
    expect(naik, greaterThan(10));
    expect(naik, lessThanOrEqualTo(36));
    await jari.up();
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(kunciBadanLembar)).dy,
      closeTo(awal, 0.5),
    );
  });

  testWidgets('tirai, tombol kembali, dan nilai kembalian (LB5)', (
    tester,
  ) async {
    final hasil = await _pasang(tester);
    await _buka(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(_isi), findsNothing);

    await _buka(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_isi), findsNothing);

    await _buka(tester);
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    expect(hasil, [null, null, 'dipilih']);
  });

  testWidgets('menutup lewat jalan apa pun: satu getar jadi (LB5)', (
    tester,
  ) async {
    final getar = _rekamGetar(tester);
    await _pasang(tester, baris: 8);

    await _buka(tester);
    await _tarik(tester, 0.6);
    await _buka(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(getar, List.filled(2, 'HapticFeedbackType.lightImpact'));
  });

  testWidgets('isi bergulir lebih dulu, lembar ikut hanya di puncak (LB4)', (
    tester,
  ) async {
    await _pasang(tester, baris: 40);
    await _buka(tester);
    final atas = tester.getTopLeft(find.byKey(kunciBadanLembar)).dy;
    // Paling tinggi 88% layar (LB2).
    expect(_tinggi(tester), lessThanOrEqualTo(844 * 0.88 + 0.5));

    await tester.drag(find.byKey(_isi), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(_isi), const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(find.byKey(_isi), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(kunciBadanLembar)).dy,
      closeTo(atas, 0.5),
    );

    // Sudah di puncak: tarikan turun sekarang menggerakkan lembar.
    await tester.drag(find.byKey(_isi), const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(_isi), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.byKey(_isi), findsNothing);
  });

  testWidgets('versi diam: tampil dan hilang tanpa gerak (GD6)', (
    tester,
  ) async {
    await _pasang(tester, diam: true);
    await tester.tap(find.text('Buka'));
    await tester.pump();
    final atas = tester.getTopLeft(find.byKey(kunciBadanLembar)).dy;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(kunciBadanLembar)).dy, atas);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(_isi), findsNothing);
  });

  testWidgets('sakelar Gerak penuh mati: tanpa gerak (GD6)', (tester) async {
    await _pasang(tester);
    ProviderScope.containerOf(tester.element(find.text('Buka')))
        .read(sakelarGerakPenuhProvider.notifier)
        .atur(false);

    await tester.tap(find.text('Buka'));
    await tester.pump();
    final atas = tester.getTopLeft(find.byKey(kunciBadanLembar)).dy;
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.byKey(kunciBadanLembar)).dy, atas);
  });

  testWidgets('papan ketik mendorong lembar ke atas (LB4)', (tester) async {
    await _pasang(tester, baris: 40);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await _buka(tester);

    expect(
      tester.getBottomLeft(find.byKey(kunciBadanLembar)).dy,
      closeTo(844 - 300 - 8, 0.5),
    );
    expect(tester.getTopLeft(find.byKey(kunciBadanLembar)).dy, greaterThan(0));
  });

  final lembar = <String, void Function(BuildContext)>{
    'cari': bukaLembarCari,
    'istilah': (c) => tampilkanIstilah(c, Istilah.values.first),
    'minta analisa': (c) => bukaLembarMinta(c, 'BBCA'),
    'saring jurnal': bukaLembarSaring,
    'daftar analisa': (c) => bukaLembarAnalisa(c, DaftarLembar.aktif),
  };
  for (final e in lembar.entries) {
    for (final (ukuran, skala) in [
      (const Size(360, 740), 2.0),
      (const Size(390, 844), 1.0),
    ]) {
      testWidgets('lembar ${e.key} ${ukuran.width} teks ${skala}x: tanpa '
          'overflow, tutup 44 px', (tester) async {
        await pasangSeluler(tester, ukuran: ukuran, skalaTeks: skala);
        await tester.tap(tombolTab('Detail'));
        await tester.pumpAndSettle();

        e.value(tester.element(find.byType(LayarDetailSeluler)));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(TombolTutupLembar)),
          const Size(44, 44),
        );
        expect(
          tester.getSize(find.byKey(kunciBadanLembar)).height,
          lessThanOrEqualTo(ukuran.height * 0.88 + 0.5),
        );
      });
    }
  }

  group('pesan bawah (LB6)', () {
    Future<BuildContext> konteks(WidgetTester tester) async {
      await _pasang(tester);
      return tester.element(find.text('Buka'));
    }

    testWidgets('tampil 5 detik lalu hilang dari pohon', (tester) async {
      final c = await konteks(tester);
      PesanSeluler.dari(c).tampilkan('Log disalin.');
      await tester.pumpAndSettle();
      expect(find.text('Log disalin.'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(kunciPesanBawah)).height,
        greaterThanOrEqualTo(56),
      );

      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Log disalin.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byKey(kunciPesanBawah), findsNothing);
    });

    testWidgets('pesan baru menggantikan yang lama', (tester) async {
      final pesan = PesanSeluler.dari(await konteks(tester));
      pesan.tampilkan('Pertama');
      await tester.pumpAndSettle();
      pesan.tampilkan('Kedua');
      await tester.pumpAndSettle();

      expect(find.text('Pertama'), findsNothing);
      expect(find.text('Kedua'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.byKey(kunciPesanBawah), findsNothing);
    });

    testWidgets('aksi dijalankan sekali dan pesannya hilang', (tester) async {
      var urung = 0;
      PesanSeluler.dari(await konteks(tester))
          .tampilkan('Terhapus', aksi: 'Urungkan', onAksi: () => urung++);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();

      expect(urung, 1);
      expect(find.byKey(kunciPesanBawah), findsNothing);
    });

    testWidgets('dibacakan pembaca layar', (tester) async {
      final pegang = tester.ensureSemantics();
      PesanSeluler.dari(await konteks(tester)).tampilkan('Kalimat disalin.');
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text('Kalimat disalin.')),
        isSemantics(isLiveRegion: true),
      );
      pegang.dispose();
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });
  });
}
