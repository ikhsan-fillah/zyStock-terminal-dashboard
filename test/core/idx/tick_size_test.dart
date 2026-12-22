import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/idx/tick_size.dart';

void main() {
  group('tickSize: batas band (tabel Q11, PERLU DICEK ke BEI)', () {
    const kasus = {
      1: 1,
      199: 1,
      200: 2,
      499: 2,
      500: 5,
      1999: 5,
      2000: 10,
      4999: 10,
      5000: 25,
      9875: 25,
    };
    kasus.forEach((harga, tick) {
      test('$harga -> $tick', () => expect(tickSize(harga), tick));
    });

    test('pecahan di dalam band', () {
      expect(tickSize(199.99), 1);
      expect(tickSize(4999.5), 10);
    });

    test('harga tidak bermakna -> null', () {
      expect(tickSize(null), isNull);
      expect(tickSize(0), isNull);
      expect(tickSize(-5), isNull);
      expect(tickSize(double.nan), isNull);
      expect(tickSize(double.infinity), isNull);
    });
  });

  group('bulatkanKeTick', () {
    final kasus = <double, int>{
      199.4: 199,
      199.6: 200,
      201: 202, // seri dibulatkan ke atas
      203: 204,
      1001: 1000,
      1003: 1005,
      4997: 5000,
      5012: 5000,
      5013: 5025,
      9875: 9875,
    };
    kasus.forEach((masukan, keluaran) {
      test('$masukan -> $keluaran',
          () => expect(bulatkanKeTick(masukan), keluaran));
    });

    test('hasil minimal satu tick', () {
      expect(bulatkanKeTick(0.3), 1);
    });

    test('tidak bermakna -> null', () {
      expect(bulatkanKeTick(null), isNull);
      expect(bulatkanKeTick(double.nan), isNull);
      expect(bulatkanKeTick(0), isNull);
    });

    test('hasil selalu kelipatan tick', () {
      for (var h = 1.0; h < 12000; h += 7.3) {
        expect(kelipatanTick(bulatkanKeTick(h)), isTrue, reason: '$h');
      }
    });
  });

  test('kelipatanTick', () {
    expect(kelipatanTick(200), isTrue);
    expect(kelipatanTick(201), isFalse);
    expect(kelipatanTick(5025), isTrue);
    expect(kelipatanTick(5010), isFalse);
    expect(kelipatanTick(null), isFalse);
  });

  group('bulatkanSatuFraksi (pilihan Ikhsan 20 Des 2026)', () {
    test('batas rentang fraksi 1/2/5/10/25: meleset kurang dari satu fraksi', () {
      // (masukan, hasil, tick). Tiap tingkat fraksi diuji di kedua sisi batas.
      final kasus = <(double, int, int)>[
        (199.6, 200, 1), // tick 1, dibulatkan ke batas 200 (tick 2)
        (201, 202, 2), // tick 2, seri naik
        (349, 350, 2), // kasus CUAN
        (497, 498, 2), // tick 2, sebelum batas 500
        (499, 500, 2), // tick 2, pindah ke batas 500 (tick 5)
        (1997, 1995, 5), // tick 5 di bawah 2.000
        (1999, 2000, 5), // tick 5 pindah ke batas 2.000 (tick 10)
        (4993, 4990, 10), // tick 10 di bawah 5.000
        (4999, 5000, 10), // tick 10 pindah ke batas 5.000 (tick 25)
        (5012, 5000, 25), // tick 25 di atas 5.000
        (5013, 5025, 25), // tick 25 seri ke atas
      ];
      for (final (masukan, hasil, tick) in kasus) {
        final p = bulatkanSatuFraksi('tp2', masukan);
        expect(p, isNotNull, reason: '$masukan');
        expect(p!.hasil, hasil, reason: '$masukan');
        expect(p.tick, tick, reason: '$masukan');
        expect(p.asli, masukan);
        expect(p.selisih < tick, isTrue, reason: '$masukan');
        expect(kelipatanTick(p.hasil), isTrue, reason: '$masukan');
      }
    });

    test('sudah kelipatan, null, tidak bermakna, atau di bawah Rp1: null', () {
      for (final h in <num?>[200, 2000, 5000, 5025, null, double.nan, 0, 0.5]) {
        expect(bulatkanSatuFraksi('sl', h), isNull, reason: '$h');
      }
    });

    test('hasil selalu kelipatan tick untuk nilai bukan kelipatan', () {
      for (var h = 1.0; h < 12000; h += 0.7) {
        final p = bulatkanSatuFraksi('zona_bawah', h);
        if (p == null) continue;
        expect(kelipatanTick(p.hasil), isTrue, reason: '$h');
        expect(p.selisih < p.tick, isTrue, reason: '$h');
      }
    });
  });
}
