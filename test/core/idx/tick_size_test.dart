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
}
