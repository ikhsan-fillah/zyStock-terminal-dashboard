import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/ml/model_produksi.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository_live.dart';

void main() {
  const repo = MlRepositoryContoh();

  group('MlRepositoryContoh (bukan model nyata)', () {
    test('BBCA: 12 prediksi, terbaru dulu, semua model produksi', () async {
      final p = await repo.prediksi('BBCA');
      expect(p, hasLength(jumlahPrediksiContoh));
      for (var i = 1; i < p.length; i++) {
        expect(p[i - 1].tradeDate.isAfter(p[i].tradeDate), isTrue);
      }
      expect(p.every((e) => e.modelVersion == versiProduksiContoh), isTrue);
      expect(pilihModelProduksi([(version: versiProduksiContoh, aktif: true)]),
          versiProduksiContoh);
    });

    test('setiap skor punya base rate dan sinyal sesuai aturan kontrak', () async {
      for (final kode in sahamPrediksiContoh) {
        for (final p in await repo.prediksi(kode)) {
          expect(p.probUp, isNotNull);
          expect(p.baseRate, baseRateContoh);
          final d = p.probUp! - p.baseRate!;
          final harap = d >= 0.05
              ? SinyalMl.peluang
              : d <= -0.05
                  ? SinyalMl.risiko
                  : SinyalMl.netral;
          expect(p.signal, harap, reason: '$kode ${p.tradeDate}');
          expect(p.drivers, hasLength(4));
          expect(p.horizonDays, 10);
        }
      }
    });

    test('hanya prediksi tertua yang selesai; sisanya berjalan (hasil null)',
        () async {
      final p = (await repo.prediksi('BBCA')).reversed.toList(); // tertua dulu
      final selesai = p.where((e) => e.selesai).length;
      expect(selesai, 2);
      expect(p.take(2).every((e) => e.selesai && e.outcomeWin != null), isTrue);
      expect(p.skip(2).every((e) => !e.selesai && e.outcomeWin == null), isTrue);
    });

    test('hasil nyata konsisten: menang bila hasil bersih > 0', () async {
      for (final kode in sahamPrediksiContoh) {
        for (final p in await repo.prediksi(kode)) {
          if (!p.selesai) continue;
          expect(p.outcomeWin, p.outcomeRetNet! > 0, reason: kode);
          expect(p.outcomeDate!.isAfter(p.tradeDate), isTrue);
        }
      }
    });

    test('prediksiSelesai: hanya model produksi, semua saham, hanya yang selesai',
        () async {
      final p = await repo.prediksiSelesai(versiProduksiContoh);
      expect(p, hasLength(sahamPrediksiContoh.length * 2));
      expect(p.every((e) => e.outcomeWin != null), isTrue);
      expect(await repo.prediksiSelesai('ml-ta5-2026-11-06'), isEmpty);
    });

    test('filter modelVersion dan batas', () async {
      expect(await repo.prediksi('BBCA', modelVersion: 'ml-ta5-2026-11-06'), isEmpty);
      expect(await repo.prediksi('BBCA', batas: 3), hasLength(3));
    });

    test('IHSG, kode tanpa data, dan kode baru: tidak ada prediksi', () async {
      expect(await repo.prediksi('^JKSE'), isEmpty);
      expect(await repo.prediksi(kodeTanpaDataContoh), isEmpty);
      expect(await repo.prediksi(kodeBaruContoh), isEmpty);
    });

    test('model: tiga aktif dan satu kandidat IHSG; market_signal kosong',
        () async {
      final semua = await repo.semuaModel();
      expect(semua.where((m) => m.isActive == true), hasLength(3));
      expect(semua.where((m) => m.version.endsWith('-cand')), hasLength(1));
      expect((await repo.modelAktif()), hasLength(3));
      expect(await repo.sinyalPasar(), isEmpty);
    });

    test('contoh tidak mengarang bentuk metrics.gate', () async {
      for (final m in await repo.semuaModel()) {
        expect(m.metrics?.containsKey('gate') ?? false, isFalse, reason: m.version);
      }
    });

    test('deterministik: dua kali panggil menghasilkan data sama', () async {
      final a = await repo.prediksi('CUAN');
      final b = await repo.prediksi('CUAN');
      expect([for (final p in a) p.probUp], [for (final p in b) p.probUp]);
    });
  });

  group('MlRepositoryLive.muatPrediksiSelesai (server tiruan)', () {
    Future<List<Map<String, dynamic>>> Function(int, int) server(
      int total,
      List<(int, int)> catatan,
    ) =>
        (dari, sampai) async {
          catatan.add((dari, sampai));
          final akhir = [sampai + 1, dari + 1000, total].reduce((a, b) => a < b ? a : b);
          return [
            for (var i = dari; i < akhir; i++)
              {
                'ticker': 'BBCA',
                'trade_date': DateTime.utc(2024, 1, 1)
                    .add(Duration(days: i))
                    .toIso8601String()
                    .substring(0, 10),
                'model_version': 'ml-logit-ta-tb10-2026-11-01',
                'outcome_date': '2026-11-10',
                'outcome_ret_net': i.isEven ? 0.02 : -0.01,
                'outcome_win': i.isEven,
              },
          ];
        };

    test('membaca semua halaman dan mengurai hasil nyata', () async {
      final catatan = <(int, int)>[];
      final p = await MlRepositoryLive.muatPrediksiSelesai(
        server(2500, catatan),
        batas: 5000,
      );
      expect(p, hasLength(2500));
      expect(p.where((e) => e.outcomeWin == true), hasLength(1250));
      expect(p.every((e) => e.selesai), isTrue);
      expect(p.first.outcomeRetNet, 0.02);
      // Kolom yang tidak dipilih (skor, drivers) tidak terbaca.
      expect(p.first.probUp, isNull);
      expect(p.first.drivers, isNull);
    });

    test('batas dihormati', () async {
      final p = await MlRepositoryLive.muatPrediksiSelesai(
        server(2500, []),
        batas: 1200,
      );
      expect(p, hasLength(1200));
    });

    test('tidak ada baris: daftar kosong', () async {
      expect(
        await MlRepositoryLive.muatPrediksiSelesai(server(0, []), batas: 100),
        isEmpty,
      );
    });
  });

  group('kolom select (kebijakan: tanpa select(*) dan tanpa params)', () {
    test('kolomRekamJejak tidak memuat drivers atau skor', () {
      expect(MlPrediction.kolomRekamJejak, isNot(contains('drivers')));
      expect(MlPrediction.kolomRekamJejak, isNot(contains('prob_up')));
      expect(MlPrediction.kolomRekamJejak, isNot(contains('*')));
      expect(MlPrediction.kolomRekamJejak, contains('outcome_win'));
    });
  });
}
