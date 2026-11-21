import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/ml/model_produksi.dart';
import 'package:zystock/core/ml/rekam_jejak.dart';
import 'package:zystock/core/ml/status_prediksi.dart';
import 'package:zystock/core/status/freshness_status.dart';

ModelRingkas _m(String v, {bool aktif = true}) => (version: v, aktif: aktif);

void main() {
  group('pilihModelProduksi (awalan versi + aktif, bukan sekadar horizon)', () {
    test('tiga model aktif: yang dipilih ml-logit-ta-tb10', () {
      final v = pilihModelProduksi([
        _m('ml-ta5-2026-11-06'),
        _m('ml-logit-ta-tb10-2026-11-01'),
        _m('ml-rev10-2026-11-06'),
      ]);
      expect(v, 'ml-logit-ta-tb10-2026-11-01');
    });

    test('horizon sama (10) tidak cukup: ml-rev10 bukan produksi', () {
      expect(pilihModelProduksi([_m('ml-rev10-2026-11-06')]), isNull);
    });

    test('kandidat (tidak aktif atau -cand) tidak pernah dipilih', () {
      expect(
        pilihModelProduksi([
          _m('ml-logit-ta-tb10-2026-11-20-cand', aktif: false),
          _m('ml-logit-ta-tb10-2026-11-22-cand'), // aktif tetapi -cand
        ]),
        isNull,
      );
    });

    test('model berawalan sama tetapi tidak aktif diabaikan', () {
      expect(
        pilihModelProduksi([
          _m('ml-logit-ta-tb10-2026-11-01', aktif: false),
          _m('ml-logit-ta-tb10-2026-10-01'),
        ]),
        'ml-logit-ta-tb10-2026-10-01',
      );
    });

    test('versi berganti tiap retrain: yang terbaru menang', () {
      expect(
        pilihModelProduksi([
          _m('ml-logit-ta-tb10-2026-11-01'),
          _m('ml-logit-ta-tb10-2026-12-05'),
          _m('ml-logit-ta-tb10-2026-10-01'),
        ]),
        'ml-logit-ta-tb10-2026-12-05',
      );
    });

    test('batas segmen: ml-logit-ta-tb100 bukan produksi', () {
      expect(berawalanProduksi('ml-logit-ta-tb100-2026-11-01'), isFalse);
      expect(berawalanProduksi('ml-logit-ta-tb10'), isTrue);
      expect(berawalanProduksi('ml-logit-ta-tb10-2026-11-01'), isTrue);
      expect(berawalanProduksi('x-ml-logit-ta-tb10-2026'), isFalse);
    });

    test('daftar kosong: null', () => expect(pilihModelProduksi([]), isNull));

    test('adalahKandidat', () {
      expect(adalahKandidat(_m('ml-ta5-x', aktif: false)), isTrue);
      expect(adalahKandidat(_m('ml-ta5-x-cand')), isTrue);
      expect(adalahKandidat(_m('ml-ta5-x')), isFalse);
    });
  });

  group('hitungRekamJejak (tabel input kecil)', () {
    test('menghitung selesai, menang, dan persen; null tidak dihitung', () {
      final r = hitungRekamJejak([true, false, true, null, true, null]);
      expect(r.selesai, 4);
      expect(r.menang, 3);
      expect(r.persen, closeTo(75, 1e-9));
      expect(r.kosong, isFalse);
    });

    test('tidak memakai angka tetap: input berubah, hasil berubah', () {
      expect(hitungRekamJejak([true, true]).persen, closeTo(100, 1e-9));
      expect(hitungRekamJejak([false, false, false]).persen, 0);
      final r = hitungRekamJejak([...List.filled(10, true), ...List.filled(9, false)]);
      expect((r.menang, r.selesai), (10, 19));
      expect(r.persen, closeTo(10 / 19 * 100, 1e-9));
    });

    test('N = 0: kosong, persen dan interval null (tampil "-", bukan 0%)', () {
      final r = hitungRekamJejak([null, null]);
      expect(r.kosong, isTrue);
      expect(r.persen, isNull);
      expect(r.interval, isNull);
      expect(hitungRekamJejak([]).kosong, isTrue);
    });

    test('interval Wilson 95%: 8 dari 15 sekitar 30%..75% (dihitung tangan)', () {
      final i = hitungRekamJejak([...List.filled(8, true), ...List.filled(7, false)])
          .interval!;
      expect(i.bawah, closeTo(0.3012, 1e-3));
      expect(i.atas, closeTo(0.7519, 1e-3));
    });

    test('terlalu sedikit: di bawah ambang 30', () {
      expect(ambangSampelKecil, 30);
      expect(hitungRekamJejak(List.filled(29, true)).terlaluSedikit, isTrue);
      expect(hitungRekamJejak(List.filled(30, true)).terlaluSedikit, isFalse);
    });

    test('intervalMencakup 0,5', () {
      final kecil = hitungRekamJejak([...List.filled(8, true), ...List.filled(7, false)]);
      expect(kecil.intervalMencakup(0.5), isTrue);
      final besar = hitungRekamJejak(List.filled(100, true));
      expect(besar.intervalMencakup(0.5), isFalse);
      expect(hitungRekamJejak([]).intervalMencakup(0.5), isFalse);
    });
  });

  group('statusPrediksi', () {
    final ref = DateTime.utc(2026, 11, 17);

    test('tidak ada prediksi: kosong', () {
      expect(statusPrediksi(tanggalPrediksi: null, refDate: ref),
          FreshnessStatus.kosong);
    });

    test('tanggal sama: segar', () {
      expect(statusPrediksi(tanggalPrediksi: DateTime.utc(2026, 11, 17), refDate: ref),
          FreshnessStatus.segar);
    });

    test('tertinggal satu hari bursa atau lebih: basi', () {
      expect(statusPrediksi(tanggalPrediksi: DateTime.utc(2026, 11, 16), refDate: ref),
          FreshnessStatus.basi);
      expect(statusPrediksi(tanggalPrediksi: DateTime.utc(2026, 11, 2), refDate: ref),
          FreshnessStatus.basi);
    });

    test('lebih baru dari acuan: segar (tidak dianggap basi)', () {
      expect(statusPrediksi(tanggalPrediksi: DateTime.utc(2026, 11, 18), refDate: ref),
          FreshnessStatus.segar);
    });

    test('acuan belum diketahui: null, tidak menebak', () {
      expect(statusPrediksi(tanggalPrediksi: DateTime.utc(2026, 11, 17), refDate: null),
          isNull);
    });

    test('jam diabaikan, hanya tanggal kalender', () {
      expect(
        statusPrediksi(
          tanggalPrediksi: DateTime.utc(2026, 11, 17, 23, 59),
          refDate: DateTime.utc(2026, 11, 17, 0, 1),
        ),
        FreshnessStatus.segar,
      );
    });
  });
}
