import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/bersama/data_status.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/teknikal_saham/data_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';
import 'package:zystock/features/teknikal_saham/tampilan/halaman_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/tampilan/kartu_ringkas_teknikal.dart';
import 'package:zystock/features/teknikal_saham/teks/teks_teknikal.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';

import 'bantu_bar.dart';

/// 205 bar: tanggal terakhir Jumat 24 Jul 2026.
List<PriceBar> jalan(int n, {int seed = 31}) {
  final r = math.Random(seed);
  var harga = 5000.0;
  return [
    for (var i = 0; i < n; i++)
      () {
        final buka = harga;
        harga *= 1 + (r.nextDouble() - 0.48) * 0.03 + 0.008 * math.sin(i / 8);
        return bar(
          i,
          harga,
          open: buka,
          high: math.max(buka, harga) * 1.004,
          low: math.min(buka, harga) * 0.996,
          volume: 800000 + r.nextInt(900000),
        );
      }(),
  ];
}

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

Future<ProviderContainer> buka(
  WidgetTester tester, {
  required List<PriceBar> bar,
  DateTime? sekarang,
  bool dimatikan = false,
  double lebar = 1428,
  Future<DataChart> Function()? data,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(lebar, 600);
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      sahamTerpilihProvider.overrideWith(_Terpilih.new),
      waktuSekarangProvider.overrideWithValue(
        sekarang ?? DateTime.utc(2026, 7, 24, 14),
      ),
      teknikalSahamDimatikanProvider.overrideWithValue(dimatikan),
      dataChartProvider('BBCA').overrideWith(
        (ref) =>
            data != null ? data() : Future.value(DataChart.dari('BBCA', bar)),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: lebar, child: const HalamanTeknikalSaham()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('lima status', () {
    testWidgets('segar: tag, tanggal, rangkuman, sembilan kartu, peringatan', (
      tester,
    ) async {
      await buka(tester, bar: jalan(205));
      expect(find.bySemanticsLabel('Teknikal saham BBCA'), findsOneWidget);
      expect(find.textContaining('SEGAR'), findsOneWidget);
      expect(find.text('Data per 24 Jul'), findsOneWidget);
      expect(find.byType(KartuRingkasTeknikal), findsNWidgets(9));
      for (final k in KategoriTeknikal.values) {
        expect(find.text(judulKategori(k)), findsWidgets);
      }
      expect(
        find.textContaining(peringatanEdukatif, findRichText: true),
        findsOneWidget,
      );
      // Tanpa tanggal hitung dan tanpa redup bila segar.
      expect(find.byKey(const ValueKey('tanggal-hitung')), findsNothing);
      // Daftar kondisi aktif dibuka lewat tombol.
      await tester.tap(find.text('Rincian kondisi'));
      await tester.pumpAndSettle();
      expect(find.text('Rangkuman'), findsOneWidget);
      expect(find.text(kalimatTanpaBobot), findsOneWidget);
      expect(find.text('KONDISI YANG AKTIF SEKARANG'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Rangkuman'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lima chip berjumlah sembilan', (tester) async {
      final c = await buka(tester, bar: jalan(205));
      final h = c.read(hasilTeknikalSahamProvider('BBCA')).requireValue;
      final r = h.ringkasan;
      expect(r.total, 9);
      for (final t in teksChipRingkasan(r)) {
        expect(find.bySemanticsLabel(t), findsOneWidget);
      }
      // Satu baris aktif per kategori Cocok.
      for (final cocok in h.aktif) {
        expect(find.text(judulKategori(cocok.kategori)), findsWidgets);
      }
    });

    testWidgets('sebagian: kartu kurang data menulis n dari m bar', (
      tester,
    ) async {
      await buka(
        tester,
        bar: jalan(40),
        sekarang: DateTime.utc(2026, 2, 9, 14),
      );
      expect(find.textContaining('SEBAGIAN'), findsOneWidget);
      expect(find.text('Data kurang: 40 dari 50 bar.'), findsOneWidget);
      expect(find.text('Data kurang: 40 dari 60 bar.'), findsWidgets);
    });

    testWidgets('basi: kartu diredupkan dan menulis tanggal hitung', (
      tester,
    ) async {
      await buka(
        tester,
        bar: jalan(205),
        sekarang: DateTime.utc(2026, 7, 31, 14),
      );
      expect(find.textContaining('BASI'), findsWidgets);
      expect(find.text('Dihitung dari bar 24 Jul'), findsNWidgets(9));
      expect(find.byType(Opacity), findsWidgets);
    });

    testWidgets('kosong: tanpa bar, sembilan kartu data kurang', (
      tester,
    ) async {
      await buka(tester, bar: const []);
      expect(find.textContaining('KOSONG'), findsWidgets);
      expect(find.text('Belum ada data harga'), findsOneWidget);
      expect(find.text('DATA KURANG'), findsNWidgets(9));
      expect(find.text('Data kurang: 0 dari 60 bar.'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dimatikan: tag, redup, tidak menghitung apa pun', (
      tester,
    ) async {
      final c = await buka(tester, bar: jalan(205), dimatikan: true);
      expect(find.textContaining('DIMATIKAN'), findsWidgets);
      expect(find.byType(KartuRingkasTeknikal), findsNothing);
      expect(c.read(memoTeknikalSahamProvider).jumlah, 0);
    });
  });

  group('memuat dan galat', () {
    testWidgets('memuat menulis Menghitung', (tester) async {
      tester.view.physicalSize = const Size(1428, 600);
      addTearDown(tester.view.reset);
      final selesai = Future<DataChart>.delayed(
        const Duration(seconds: 1),
        () => DataChart.dari('BBCA', jalan(205)),
      );
      final c = ProviderContainer(
        overrides: [
          sahamTerpilihProvider.overrideWith(_Terpilih.new),
          dataChartProvider('BBCA').overrideWith((ref) => selesai),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: HalamanTeknikalSaham()),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Menghitung…'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });

    testWidgets('galat membaca data: kalimat dan tombol coba lagi', (
      tester,
    ) async {
      await buka(
        tester,
        bar: const [],
        data: () async => throw StateError('gagal'),
      );
      expect(find.text('Teknikal saham gagal dihitung'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  });

  group('kolom dan ukuran', () {
    test('breakpoint 1260 dan 800', () {
      expect(kolomUntuk(1428), 3);
      // DD72: tiga kolom sampai jendela 1280 (isi 1260).
      expect(kolomUntuk(1260), 3);
      expect(kolomUntuk(1259), 2);
      expect(kolomUntuk(800), 2);
      expect(kolomUntuk(799), 1);
    });

    testWidgets('1440: tiga kolom, tanpa overflow', (tester) async {
      await buka(tester, bar: jalan(205));
      final kiri = [
        for (final e in tester.widgetList(find.byType(KartuRingkasTeknikal)).indexed)
          tester.getTopLeft(find.byType(KartuRingkasTeknikal).at(e.$1)),
      ];
      expect(kiri[0].dy, kiri[1].dy);
      expect(kiri[1].dy, kiri[2].dy);
      expect(kiri[3].dy, greaterThan(kiri[0].dy));
      expect(tester.takeException(), isNull);
    });

    for (final lebar in [1100.0, 900.0, 700.0]) {
      testWidgets('lebar ${lebar.toInt()}: tanpa overflow', (tester) async {
        await buka(tester, bar: jalan(205), lebar: lebar);
        expect(find.byType(KartuRingkasTeknikal), findsNWidgets(9));
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('memo: hasil dihitung sekali per (kode, tanggal, hari bursa)', () {
    final memo = MemoTeknikalSaham();
    final b = jalan(100);
    final hari = DateTime.utc(2026, 4, 10);
    final a = memo.ambil('UJI', b, hari);
    expect(identical(memo.ambil('UJI', b, hari), a), isTrue);
    expect(memo.jumlah, 1);
    memo.ambil('UJI', b, hari.add(const Duration(days: 1)));
    memo.ambil('LAIN', b, hari);
    expect(memo.jumlah, 3);
  });
}
