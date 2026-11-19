import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/indikator.dart';

/// Nilai yang bisa dihitung dengan tangan. Cara hitung ada di tiap uji.
void main() {
  const toleransi = 1e-12;

  void cocok(List<double?> aktual, List<double?> harapan) {
    expect(aktual.length, harapan.length);
    for (var i = 0; i < harapan.length; i++) {
      if (harapan[i] == null) {
        expect(aktual[i], isNull, reason: 'indeks $i harus null');
      } else {
        expect(aktual[i], isNotNull, reason: 'indeks $i tidak boleh null');
        expect(aktual[i]!, closeTo(harapan[i]!, toleransi),
            reason: 'indeks $i');
      }
    }
  }

  group('sma', () {
    test('1..5 periode 3 = [-, -, 2, 3, 4]', () {
      cocok(sma([1, 2, 3, 4, 5], 3), [null, null, 2, 3, 4]);
    });
    test('periode 1 = deret itu sendiri', () {
      cocok(sma([4, 7, 1], 1), [4, 7, 1]);
    });
    test('periode lebih panjang dari data = semua null', () {
      cocok(sma([1, 2], 3), [null, null]);
    });
    test('deret kosong', () => cocok(sma([], 3), []));
    test('periode < 1 melempar ArgumentError', () {
      expect(() => sma([1, 2], 0), throwsArgumentError);
    });
  });

  group('ema (benih SMA, k = 2/(n+1))', () {
    test('1..5 periode 3: benih 2, k 0,5 -> [-, -, 2, 3, 4]', () {
      // idx2 = (1+2+3)/3 = 2; idx3 = 4*.5 + 2*.5 = 3; idx4 = 5*.5 + 3*.5 = 4.
      cocok(ema([1, 2, 3, 4, 5], 3), [null, null, 2, 3, 4]);
    });

    test('periode 2 pada [10,12,11,13,15], k = 2/3', () {
      // idx1 = (10+12)/2 = 11
      // idx2 = 11*2/3 + 11/3 = 11
      // idx3 = 13*2/3 + 11/3 = 37/3
      // idx4 = 15*2/3 + (37/3)/3 = 10 + 37/9
      cocok(ema([10, 12, 11, 13, 15], 2),
          [null, 11, 11, 37 / 3, 10 + 37 / 9]);
    });

    test('BUKAN benih nilai pertama', () {
      // Benih nilai-pertama akan memberi idx1 = 12*2/3 + 10/3 = 11,3333.
      expect(ema([10, 12, 11, 13, 15], 2)[1], closeTo(11, toleransi));
    });
  });

  group('rsiWilder', () {
    test('deret naik terus = 100', () {
      final naik = List<double>.generate(20, (i) => 1.0 + i);
      final r = rsiWilder(naik);
      for (var i = 0; i < 14; i++) {
        expect(r[i], isNull);
      }
      for (var i = 14; i < 20; i++) {
        expect(r[i], 100);
      }
    });

    test('deret turun terus = 0', () {
      final turun = List<double>.generate(20, (i) => 50.0 - i);
      final r = rsiWilder(turun);
      expect(r[14], 0);
      expect(r[19], 0);
    });

    test('deret datar = null, BUKAN 100', () {
      final datar = List<double>.filled(30, 5);
      expect(rsiWilder(datar).every((e) => e == null), isTrue);
    });

    test('periode 2 pada [1,2,1,2]: 50 lalu 75', () {
      // Perubahan +1, -1: untung .5, rugi .5 -> RS 1 -> RSI 50 (idx2).
      // Perubahan +1: untung (.5*1+1)/2=.75, rugi (.5*1+0)/2=.25 -> RS 3 ->
      // RSI 100 - 100/4 = 75 (idx3).
      cocok(rsiWilder([1, 2, 1, 2], 2), [null, null, 50, 75]);
    });

    test('datar lalu naik: rata rugi 0 -> 100', () {
      // [5,5,5,5,6], n=3: idx3 datar (null); idx4 untung 1/3, rugi 0 -> 100.
      cocok(rsiWilder([5, 5, 5, 5, 6], 3), [null, null, null, null, 100]);
    });

    test('data kurang dari n+1 = semua null', () {
      expect(rsiWilder([1, 2, 3], 14).every((e) => e == null), isTrue);
    });
  });

  group('macd', () {
    test('deret konstan: garis, sinyal, histogram = 0 di posisi yang benar',
        () {
      final h = macd(List<double>.filled(60, 100));
      for (var i = 0; i < 60; i++) {
        // garis mulai idx 25 (lambat-1); sinyal dan histogram idx 33
        // (lambat + sinyal - 2).
        if (i < 25) {
          expect(h.garis[i], isNull, reason: 'garis $i');
        } else {
          expect(h.garis[i], closeTo(0, toleransi), reason: 'garis $i');
        }
        if (i < 33) {
          expect(h.sinyal[i], isNull, reason: 'sinyal $i');
          expect(h.histogram[i], isNull, reason: 'histogram $i');
        } else {
          expect(h.sinyal[i], closeTo(0, toleransi), reason: 'sinyal $i');
          expect(h.histogram[i], closeTo(0, toleransi), reason: 'hist $i');
        }
      }
    });

    test('garis = EMA12 - EMA26 dan histogram = garis - sinyal', () {
      final v = List<double>.generate(80, (i) => 100 + 10 * math.sin(i / 5));
      final h = macd(v);
      final e12 = ema(v, 12);
      final e26 = ema(v, 26);
      for (var i = 25; i < 80; i++) {
        expect(h.garis[i]!, closeTo(e12[i]! - e26[i]!, toleransi));
      }
      for (var i = 33; i < 80; i++) {
        expect(h.histogram[i]!, closeTo(h.garis[i]! - h.sinyal[i]!, toleransi));
      }
    });

    test('benih sinyal = rata-rata 9 nilai garis pertama', () {
      final v = List<double>.generate(60, (i) => 100 + i * 0.7 + (i % 3));
      final h = macd(v);
      var jumlah = 0.0;
      for (var i = 25; i < 34; i++) {
        jumlah += h.garis[i]!;
      }
      expect(h.sinyal[33]!, closeTo(jumlah / 9, toleransi));
    });
  });

  group('atrWilder', () {
    test('periode 2: TR 3, 2, 2 -> [-, -, 2,5, 2,25]', () {
      // TR1 = max(12-9, |12-9|, |9-9|) = 3; TR2 = max(2, 2, 0) = 2;
      // TR3 = max(2, |12-12|, |10-12|) = 2.
      // ATR idx2 = (3+2)/2 = 2,5; idx3 = (2,5*1 + 2)/2 = 2,25.
      cocok(
        atrWilder([10, 12, 13, 12], [8, 9, 11, 10], [9, 11, 12, 11], 2),
        [null, null, 2.5, 2.25],
      );
    });

    test('panjang tidak sama melempar ArgumentError', () {
      expect(() => atrWilder([1, 2], [1], [1, 2], 1), throwsArgumentError);
    });
  });

  group('bollinger', () {
    test('1..5, n=5, k=2: simpangan baku POPULASI', () {
      // rata 3; ragam populasi = (4+1+0+1+4)/5 = 2; sd = sqrt(2).
      final b = bollinger([1, 2, 3, 4, 5], n: 5);
      final sd = math.sqrt(2);
      cocok(b.tengah, [null, null, null, null, 3]);
      cocok(b.atas, [null, null, null, null, 3 + 2 * sd]);
      cocok(b.bawah, [null, null, null, null, 3 - 2 * sd]);
    });

    test('deret konstan: pita menyempit ke rata-rata', () {
      final b = bollinger(List<double>.filled(25, 7));
      expect(b.atas[24], 7);
      expect(b.bawah[24], 7);
      expect(b.atas[18], isNull);
    });
  });

  group('supportResist', () {
    test('rendah/tinggi dari n bar terakhir', () {
      final r = supportResist([5, 4, 6, 7], [8, 9, 10, 11], 3);
      expect(r.support, 4);
      expect(r.resist, 11);
    });

    test('bar kurang dari n = null, bukan 0', () {
      final r = supportResist([5, 4], [8, 9], 3);
      expect(r.support, isNull);
      expect(r.resist, isNull);
    });
  });

  group('volumeVsRataRata', () {
    test('[10,20,30,40] n=2', () {
      cocok(volumeVsRataRata([10, 20, 30, 40], 2),
          [null, 20 / 15, 30 / 25, 40 / 35]);
    });

    test('rata-rata 0 = null (pembagian tidak bermakna)', () {
      cocok(volumeVsRataRata([0, 0, 5], 2), [null, null, 2]);
    });
  });
}
