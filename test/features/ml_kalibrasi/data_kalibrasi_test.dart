import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/repositories/ml_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository_live.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/ml_kalibrasi/data_kalibrasi.dart';

void main() {
  test('kolomKalibrasi memuat skor dan hasil, tanpa drivers, params, atau *', () {
    const k = MlPrediction.kolomKalibrasi;
    expect(k, contains('prob_up'));
    expect(k, contains('outcome_hit_upper'));
    expect(k, contains('base_rate'));
    expect(k, isNot(contains('drivers')));
    expect(k, isNot(contains('params')));
    expect(k, isNot(contains('*')));
    expect(k, isNot(contains('outcome_win')));
  });

  test('pasanganKalibrasi memakai outcome_hit_upper, bukan outcome_win', () {
    final p = MlPrediction(
      ticker: 'BBCA',
      tradeDate: DateTime.utc(2026, 11, 1),
      modelVersion: 'v',
      probUp: 0.3,
      baseRate: 0.27,
      outcomeWin: true,
      outcomeHitUpper: false,
    );
    final pas = pasanganKalibrasi([p]).single;
    expect(pas.probUp, 0.3);
    expect(pas.tersentuhAtas, false);
    expect(pas.baseRate, 0.27);
  });

  test('live memuat kolom kalibrasi lewat server tiruan', () async {
    final p = await MlRepositoryLive.muatPrediksiSelesai(
      (dari, sampai) async => dari > 0
          ? []
          : [
              {
                'ticker': 'BBCA',
                'trade_date': '2026-11-02',
                'model_version': 'v',
                'prob_up': 0.31,
                'base_rate': 0.27,
                'outcome_date': '2026-11-16',
                'outcome_hit_upper': true,
              },
            ],
      batas: 100,
    );
    expect(p.single.probUp, 0.31);
    expect(p.single.outcomeHitUpper, isTrue);
    expect(p.single.drivers, isNull);
  });

  group('kalibrasiMlProvider (mode contoh)', () {
    ProviderContainer wadah() => ProviderContainer(
          overrides: [
            mlRepositoryProvider.overrideWithValue(const MlRepositoryContoh()),
          ],
        );

    test('memakai model produksi dan menghasilkan data yang cukup', () async {
      final c = wadah();
      addTearDown(c.dispose);
      final d = await c.read(kalibrasiMlProvider.future);
      expect(d.versiModel, versiProduksiContoh);
      expect(d.hasil.dipakai, 120);
      expect(d.hasil.tidakDipakai, 0);
      expect(d.hasil.terlaluSedikit, isFalse);
      expect(d.hasil.bin.where((b) => !b.kosong).length, greaterThan(5));
    });

    test('repositori contoh menolak versi model lain', () async {
      final p = await const MlRepositoryContoh()
          .prediksiKalibrasi('ml-rev10-2026-11-06');
      expect(p, isEmpty);
    });
  });

  test('galat baca naik sebagai galat, bukan data kosong', () async {
    final c = ProviderContainer(overrides: [
      mlRepositoryProvider.overrideWithValue(_RepoGalat()),
    ]);
    addTearDown(c.dispose);
    await expectLater(c.read(kalibrasiMlProvider.future), throwsA(anything));
    expect(c.read(kalibrasiMlProvider).hasError, isTrue);
  });
}

class _RepoGalat extends MlRepositoryContoh {
  @override
  Future<List<MlPrediction>> prediksiKalibrasi(String modelVersion,
          {int batas = 5000}) =>
      Future.error(StateError('gagal baca'));
}
