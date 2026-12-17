import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/ml/kalibrasi.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/repositories/ml_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/ml_kalibrasi/data_kalibrasi.dart';
import 'package:zystock/features/ml_kalibrasi/format_kalibrasi.dart';
import 'package:zystock/features/ml_kalibrasi/panel_kalibrasi.dart';

PasanganKalibrasi _p(double skor, bool hasil) =>
    (probUp: skor, tersentuhAtas: hasil, baseRate: 0.27);

DataKalibrasi _data({int n = 60, int buang = 0, String? versi = 'ml-logit-ta-tb10-2026-11-01'}) {
  final pas = <PasanganKalibrasi>[
    for (var i = 0; i < n; i++) _p(0.05 + (i % 11) * 0.05, i % 3 == 0),
    for (var i = 0; i < buang; i++) (probUp: null, tersentuhAtas: true, baseRate: 0.27),
  ];
  return DataKalibrasi(
    versiModel: versi,
    hasil: hitungKalibrasi(pas),
    hasilTerbaru: DateTime.utc(2026, 12, 4),
  );
}

Future<void> _tampil(
  WidgetTester tester,
  DataKalibrasi data,
  FreshnessStatus status, {
  bool contoh = false,
}) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SizedBox(
            width: 460,
            child: IsiPanelKalibrasi(data: data, status: status, contoh: contoh),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('lima status', () {
    testWidgets('segar: cakupan semua saham, tabel 11 bin, tanpa banner kecil',
        (tester) async {
      await _tampil(tester, _data(n: 120), FreshnessStatus.segar);
      expect(find.textContaining('SEGAR'), findsOneWidget);
      expect(find.textContaining('Semua saham · model ml-logit-ta-tb10'), findsOneWidget);
      expect(find.text('Selang 95%'), findsOneWidget);
      expect(find.text('0,50 ke atas'), findsOneWidget);
      expect(find.textContaining('SAMPEL KECIL'), findsNothing);
      expect(find.textContaining('Tidak dipakai: 0'), findsOneWidget);
      expect(find.text('Bukan saran investasi.'), findsOneWidget);
      expect(find.text(teksEvaluasiHistoris), findsOneWidget);
    });

    testWidgets('sebagian: tag SEBAGIAN dan banner SAMPEL KECIL', (tester) async {
      await _tampil(tester, _data(n: 15, buang: 2), FreshnessStatus.sebagian);
      expect(find.textContaining('SEBAGIAN'), findsOneWidget);
      expect(find.textContaining('SAMPEL KECIL'), findsOneWidget);
      expect(find.textContaining('Tidak dipakai: 2'), findsOneWidget);
    });

    testWidgets('basi: tag BASI, isi tetap tampil (diredupkan)', (tester) async {
      await _tampil(tester, _data(n: 120), FreshnessStatus.basi);
      expect(find.textContaining('BASI'), findsOneWidget);
      expect(find.text('Selang 95%'), findsOneWidget);
      expect(find.byType(Opacity), findsWidgets);
    });

    testWidgets('kosong tanpa model: tag KOSONG dan alasan, tanpa angka',
        (tester) async {
      await _tampil(
        tester,
        DataKalibrasi(versiModel: null, hasil: hitungKalibrasi(const [])),
        FreshnessStatus.kosong,
      );
      // Tag di header dan di keadaan kosong.
      expect(find.textContaining('KOSONG'), findsWidgets);
      expect(find.text('Model produksi tidak ditemukan'), findsOneWidget);
      expect(find.text('Selang 95%'), findsNothing);
    });

    testWidgets('kosong dengan model: belum ada prediksi selesai', (tester) async {
      await _tampil(
        tester,
        DataKalibrasi(versiModel: 'v1', hasil: hitungKalibrasi(const [])),
        FreshnessStatus.kosong,
      );
      expect(find.text('Belum ada prediksi selesai'), findsOneWidget);
    });

    testWidgets('dimatikan: tag DIMATIKAN dan penjelasan', (tester) async {
      await _tampil(
        tester,
        DataKalibrasi(
          versiModel: null,
          hasil: hitungKalibrasi(const []),
          modelDimatikan: true,
        ),
        FreshnessStatus.dimatikan,
      );
      // Tag di header dan di keadaan kosong.
      expect(find.textContaining('DIMATIKAN'), findsWidgets);
      expect(find.text('Model produksi dimatikan'), findsOneWidget);
    });

    testWidgets('contoh: tag CONTOH tampil bersama status', (tester) async {
      await _tampil(tester, _data(n: 120), FreshnessStatus.segar, contoh: true);
      expect(find.textContaining('CONTOH'), findsOneWidget);
      expect(find.textContaining('SEGAR'), findsOneWidget);
    });
  });

  group('isi tabel', () {
    testWidgets('bin kosong: proporsi dan selang "-", n "0"', (tester) async {
      // Semua skor di satu bin; bin lain kosong.
      final data = DataKalibrasi(
        versiModel: 'v1',
        hasil: hitungKalibrasi([for (var i = 0; i < 40; i++) _p(0.31, i.isEven)]),
        hasilTerbaru: DateTime.utc(2026, 12, 4),
      );
      await _tampil(tester, data, FreshnessStatus.segar);
      expect(find.text('0,30–0,35'), findsOneWidget);
      expect(find.text('50,0%'), findsOneWidget);
      // 10 bin kosong: tiap baris punya "-" pada Tersentuh, Proporsi, Selang.
      expect(find.text('-'), findsAtLeastNWidgets(30));
      expect(find.text('0'), findsAtLeastNWidgets(10));
    });
  });

  group('Semantics grafik', () {
    testWidgets('membacakan nilai tiap bin, bukan warna', (tester) async {
      final handle = tester.ensureSemantics();
      await _tampil(tester, _data(n: 120), FreshnessStatus.segar);
      expect(
        find.bySemanticsLabel(RegExp(r'^Grafik kalibrasi skor ML\. Base rate')),
        findsOneWidget,
      );
      final label = teksSemantikKalibrasi(_data(n: 120).hasil);
      expect(label, contains('Skor 0,05–0,10: '));
      expect(label, contains('selang 95%'));
      expect(label, contains('Skor 0,50 ke atas: '));
      handle.dispose();
    });

    test('tanpa data: kalimat tidak ada data', () {
      expect(
        teksSemantikKalibrasi(hitungKalibrasi(const [])),
        'Grafik kalibrasi skor ML: tidak ada data',
      );
    });
  });

  group('teks', () {
    test('base rate dibandingkan, bukan 0,5 sebagai netral', () {
      final t = teksPenjelasanKalibrasi(_data().hasil);
      expect(t, contains('base rate'));
      expect(t, contains('bukan 0,5'));
      expect(t, isNot(contains('peluang naik')));
    });

    test('format Indonesia dan "-" untuk tidak ada', () {
      expect(teksProporsiBin(0.4), '40,0%');
      expect(teksProporsiBin(null), '-');
      expect(teksProporsiBin(0), '0,0%');
      expect(teksSelangBin(null), '-');
      expect(teksSelangBin((bawah: 0.123, atas: 0.771)), '12–77%');
    });

    test('teks tanpa kata penilaian', () {
      final semua = [
        teksPenjelasanKalibrasi(_data().hasil),
        teksSampelKecil(_data(n: 15).hasil),
        teksAcuan(_data().hasil),
        teksEvaluasiHistoris,
        teksSemantikKalibrasi(_data().hasil),
      ].join(' ');
      expect(
        RegExp(r'bagus|buruk|akurat|andal|waspada|lebih baik|terbaik',
                caseSensitive: false)
            .hasMatch(semua),
        isFalse,
      );
    });
  });

  group('panel dengan provider', () {
    testWidgets('mode contoh: data tampil dengan tag CONTOH', (tester) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mlRepositoryProvider.overrideWithValue(const MlRepositoryContoh()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: SizedBox(width: 460, child: PanelKalibrasiMl())),
            ),
          ),
        ),
      );
      expect(find.text('Memuat kalibrasi…'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.textContaining('Semua saham · model $versiProduksiContoh'), findsOneWidget);
      expect(find.text('Selang 95%'), findsOneWidget);
    });

    testWidgets('galat baca: GAGAL DIBACA, bukan "tidak ada data"', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mlRepositoryProvider.overrideWithValue(_RepoGalat()),
          ],
          child: const MaterialApp(
            home: Scaffold(body: SizedBox(width: 460, child: PanelKalibrasiMl())),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('GAGAL DIBACA'), findsOneWidget);
      expect(find.text('Kalibrasi gagal dibaca'), findsOneWidget);
      expect(find.text('Belum ada prediksi selesai'), findsNothing);
    });
  });
}

class _RepoGalat extends MlRepositoryContoh {
  @override
  Future<List<MlPrediction>> prediksiKalibrasi(String modelVersion,
          {int batas = 5000}) =>
      Future.error(StateError('gagal baca'));
}
