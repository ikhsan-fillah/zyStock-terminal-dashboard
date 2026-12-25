import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/top5_kelompok.dart';
import 'package:zystock/core/seluler/broker_hp.dart';

HasilTop5 _hasil(Map<String, double> beli, Map<String, double> jual) =>
    hitungTop5(
      beli: [for (final e in beli.entries) (kode: e.key, lot: e.value)],
      jual: [for (final e in jual.entries) (kode: e.key, lot: e.value)],
      grup: const {'BK': KelompokBroker.big, 'YP': KelompokBroker.ritel},
    );

void main() {
  group('susunBalokNet (HB3)', () {
    List<BalokNet> susun(List<double?> net) =>
        susunBalokNet(net, tinggiMaks: 100, tinggiAngka: 40);

    test('satu skala: |net| terbesar setinggi tinggiMaks, beli ke atas', () {
      final b = susun([500, -400, -100]);
      expect([for (final x in b) x.tinggi], [100, 80, 20]);
      expect([for (final x in b) x.keAtas], [true, false, false]);
    });

    test('yang terbesar boleh net jual', () {
      final b = susun([100, -400]);
      expect([for (final x in b) x.tinggi], [25, 100]);
    });

    test('tanpa data dan nol sama-sama tanpa balok, tetapi beda', () {
      final b = susun([null, 0, 300]);
      expect(b[0].net, isNull);
      expect(b[0].tinggi, 0);
      expect(b[1].net, 0);
      expect(b[1].tinggi, 0);
      expect(b[2].tinggi, 100);
    });

    test('balok sangat pendek tetap terlihat, angkanya di luar balok', () {
      final b = susun([1000, -1]);
      expect(b[1].tinggi, 4);
      expect(b[1].angkaDiDalam, isFalse);
      expect(b[0].angkaDiDalam, isTrue);
    });

    test('tepat setinggi tulisan: angkanya di dalam', () {
      expect(susun([100, 40])[1].angkaDiDalam, isTrue);
      expect(susun([100, 39])[1].angkaDiDalam, isFalse);
    });

    test('semua nol atau kosong: tanpa balok, tanpa bagi nol', () {
      expect(
        [
          for (final x in susun([0, null, 0])) x.tinggi,
        ],
        [0, 0, 0],
      );
    });
  });

  group('kalimatArahBigRitel (HB3)', () {
    test('arah dari hitungTop5', () {
      final h = _hasil({'BK': 500}, {'YP': 400});
      expect(
        kalimatArahBigRitel(h, '1M'),
        'Big player net beli, ritel net jual.',
      );
    });

    test('satu kelompok tanpa data "-", satu nol "net 0"', () {
      expect(
        kalimatArahBigRitel(_hasil({'BK': 100}, {'BK': 100}), '7D'),
        'Big player net 0, ritel -.',
      );
    });

    test('tanpa tangkapan dan lot tidak terbaca', () {
      expect(kalimatArahBigRitel(null, '3M'), 'Belum ada data 3M.');
      expect(
        kalimatArahBigRitel(
          hitungTop5(
            beli: const [(kode: 'BK', lot: null)],
            jual: const [],
            grup: const {},
          ),
          'Latest',
        ),
        'Lot broker belum terbaca.',
      );
    });
  });

  test('kalimatBrokerSebagian (HB4) hanya bila belum semua terbaca', () {
    expect(
      kalimatBrokerSebagian(7, 10),
      'Baru 7 dari 10 broker terbaca, angkanya bisa berubah.',
    );
    expect(kalimatBrokerSebagian(10, 10), isNull);
    expect(kalimatBrokerSebagian(null, 10), isNull);
    expect(kalimatBrokerSebagian(7, null), isNull);
  });
}
