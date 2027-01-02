import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/top5_kelompok.dart';

BarisNet _b(String k, double? lot) => (kode: k, lot: lot);

void main() {
  final grup = {
    'AA': KelompokBroker.big,
    'BB': KelompokBroker.big,
    'RR': KelompokBroker.ritel,
  };

  group('hitungTop5', () {
    test('net kelompok = top 5 beli dikurangi top 5 jual; yang di luar top 5 '
        'tidak dihitung', () {
      final h = hitungTop5(
        beli: [
          _b('AA', 100),
          _b('RR', 60),
          _b('ZZ', 50),
          _b('BB', 40),
          _b('AA2', 30),
          _b('BB2', 20), // peringkat 6, tidak ikut
        ],
        jual: [_b('RR', 80), _b('BB', 10)],
        grup: {...grup, 'AA2': KelompokBroker.big, 'BB2': KelompokBroker.big},
      );
      // BIG: AA 100 + BB 40 + AA2 30 - BB 10 = 160. RITEL: 60 - 80 = -20.
      // BELUM: ZZ 50.
      expect(h.netPerKelompok[KelompokBroker.big], 160);
      expect(h.netPerKelompok[KelompokBroker.ritel], -20);
      expect(h.netPerKelompok[KelompokBroker.belum], 50);
      expect(h.totalBeli, 280);
      expect(h.totalJual, 90);
      expect((h.jumlahBeli, h.jumlahJual), (5, 2));
      expect(h.beliPerKelompok[KelompokBroker.big], ['AA', 'BB', 'AA2']);
      expect(h.jualPerKelompok[KelompokBroker.ritel], ['RR']);
    });

    test('peringkat dari lot, bukan dari urutan masuk; seri dipecah kode', () {
      final h = hitungTop5(
        beli: [_b('BB', 10), _b('AA', 10), _b('RR', 99)],
        jual: const [],
        grup: grup,
        n: 2,
      );
      expect(h.beliPerKelompok[KelompokBroker.ritel], ['RR']);
      expect(h.beliPerKelompok[KelompokBroker.big], ['AA']);
    });

    test('lot tidak terbaca dilewati, bukan 0', () {
      final h = hitungTop5(
        beli: [_b('AA', null), _b('RR', 5)],
        jual: [_b('BB', double.nan)],
        grup: grup,
      );
      expect(h.jumlahBeli, 1);
      expect(h.jumlahJual, 0);
      expect(h.netPerKelompok[KelompokBroker.big], 0);
    });

    test('kosong bila tidak ada baris terhitung', () {
      expect(
        hitungTop5(beli: const [], jual: const [], grup: grup).kosong,
        isTrue,
      );
      expect(
        hitungTop5(beli: [_b('AA', null)], jual: const [], grup: grup).kosong,
        isTrue,
      );
    });

    test('kode di luar peta masuk BELUM', () {
      final h = hitungTop5(beli: [_b('QQ', 7)], jual: const [], grup: grup);
      expect(h.netPerKelompok[KelompokBroker.belum], 7);
    });
  });

  group('netSemuaLot', () {
    test('beli dikurangi jual', () {
      expect(netSemuaLot([_b('A', 10), _b('B', 5)], [_b('C', 3)]), 12);
      expect(netSemuaLot([_b('A', 3)], [_b('C', 3)]), 0);
    });

    test('tanpa baris atau ada lot kosong: null, bukan 0', () {
      expect(netSemuaLot(const [], const []), isNull);
      expect(netSemuaLot([_b('A', null)], [_b('C', 3)]), isNull);
    });
  });
}
