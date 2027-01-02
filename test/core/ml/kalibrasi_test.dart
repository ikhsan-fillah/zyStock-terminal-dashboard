import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/ml/kalibrasi.dart';
import 'package:zystock/core/ml/rekam_jejak.dart';

PasanganKalibrasi _p(double? skor, bool? hasil, {double? base = 0.27}) =>
    (probUp: skor, tersentuhAtas: hasil, baseRate: base);

void main() {
  group('indeksBinKalibrasi', () {
    test('batas bin masuk ke bin di atasnya', () {
      expect(indeksBinKalibrasi(0), 0);
      expect(indeksBinKalibrasi(0.0499), 0);
      expect(indeksBinKalibrasi(0.05), 1);
      expect(indeksBinKalibrasi(0.15), 3); // galat desimal: 0,15 / 0,05
      expect(indeksBinKalibrasi(0.35), 7);
      expect(indeksBinKalibrasi(0.4999), 9);
      expect(indeksBinKalibrasi(0.5), 10);
      expect(indeksBinKalibrasi(1), 10);
    });

    test('di luar 0 sampai 1 atau bukan angka tidak punya bin', () {
      expect(indeksBinKalibrasi(-0.01), isNull);
      expect(indeksBinKalibrasi(1.01), isNull);
      expect(indeksBinKalibrasi(double.nan), isNull);
    });
  });

  group('hitungKalibrasi', () {
    test('tanpa baris: 11 bin kosong, proporsi null, bukan 0', () {
      final h = hitungKalibrasi(const []);
      expect(h.bin, hasLength(11));
      expect(h.kosong, isTrue);
      expect(h.dipakai, 0);
      expect(h.tidakDipakai, 0);
      expect(h.proporsiKeseluruhan, isNull);
      expect(h.intervalKeseluruhan, isNull);
      expect(h.baseRateRata, isNull);
      for (final b in h.bin) {
        expect(b.kosong, isTrue);
        expect(b.proporsi, isNull);
        expect(b.interval, isNull);
        expect(b.rataProbUp, isNull);
      }
    });

    test('bin terakhir terbuka, yang lain bertingkat lebar 0,05', () {
      final h = hitungKalibrasi(const []);
      expect(h.bin.first.bawah, 0);
      expect(h.bin.first.atas, closeTo(0.05, 1e-12));
      expect(h.bin[9].atas, closeTo(0.5, 1e-12));
      expect(h.bin.last.terbuka, isTrue);
      expect(h.bin.last.bawah, closeTo(0.5, 1e-12));
      expect(h.bin.where((b) => b.terbuka), hasLength(1));
    });

    test('n kecil: satu baris menghasilkan selang lebar dan sampel kecil', () {
      final h = hitungKalibrasi([_p(0.27, true)]);
      final b = h.bin[5];
      expect(b.n, 1);
      expect(b.tersentuh, 1);
      expect(b.proporsi, 1);
      expect(b.interval!.bawah, lessThan(0.5));
      expect(b.interval!.atas, 1);
      expect(b.terlaluSedikit, isTrue);
      expect(h.terlaluSedikit, isTrue);
    });

    test('semua tersentuh: proporsi 1, selang atas 1', () {
      final h = hitungKalibrasi([for (var i = 0; i < 40; i++) _p(0.31, true)]);
      expect(h.proporsiKeseluruhan, 1);
      expect(h.intervalKeseluruhan!.atas, 1);
      expect(h.intervalKeseluruhan!.bawah, greaterThan(0.85));
      expect(h.bin[6].proporsi, 1);
      expect(h.terlaluSedikit, isFalse);
    });

    test('tidak ada yang tersentuh: proporsi 0 sungguhan, bukan null', () {
      final h = hitungKalibrasi([for (var i = 0; i < 40; i++) _p(0.31, false)]);
      expect(h.tersentuh, 0);
      expect(h.proporsiKeseluruhan, 0);
      expect(h.intervalKeseluruhan!.bawah, 0);
      expect(h.bin[6].proporsi, 0);
      expect(h.bin[6].kosong, isFalse);
    });

    test('prob_up tepat di batas bin masuk bin atasnya', () {
      final h = hitungKalibrasi([
        _p(0.05, true),
        _p(0.15, false),
        _p(0.5, true),
        _p(1, false),
      ]);
      expect(h.bin[1].n, 1);
      expect(h.bin[3].n, 1);
      expect(h.bin[2].n, 0);
      expect(h.bin[10].n, 2);
      expect(h.bin[10].tersentuh, 1);
    });

    test('baris dengan skor atau hasil null dibuang dan dihitung terpisah', () {
      final h = hitungKalibrasi([
        _p(0.27, true),
        _p(null, true),
        _p(0.27, null),
        _p(1.5, true),
        _p(double.nan, false),
      ]);
      expect(h.dipakai, 1);
      expect(h.tidakDipakai, 4);
      expect(h.tersentuh, 1);
    });

    test('rata-rata skor per bin dan rata-rata base_rate', () {
      final h = hitungKalibrasi([
        _p(0.20, true, base: 0.26),
        _p(0.24, false, base: 0.28),
        _p(0.30, false, base: null),
      ]);
      expect(h.bin[4].n, 2);
      expect(h.bin[4].rataProbUp, closeTo(0.22, 1e-12));
      expect(h.bin[4].proporsi, 0.5);
      expect(h.baseRateRata, closeTo(0.27, 1e-12));
    });

    test('ambang sampel kecil mengikuti ambangSampelKecil', () {
      final pas = [
        for (var i = 0; i < ambangSampelKecil; i++) _p(0.27, i.isEven),
      ];
      expect(hitungKalibrasi(pas).terlaluSedikit, isFalse);
      expect(hitungKalibrasi(pas.skip(1)).terlaluSedikit, isTrue);
    });
  });
}
