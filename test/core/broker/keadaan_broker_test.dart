import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/status/freshness_status.dart';

void main() {
  group('tentukanKeadaanBroker: lima keadaan', () {
    test('lengkap: ada data, semua broker terbaca, terbaru', () {
      expect(
        tentukanKeadaanBroker(
          adaData: true,
          brokerCollect: true,
          brokerTerbaca: 10,
          brokerTotal: 10,
        ),
        KeadaanBroker.lengkap,
      );
    });

    test('sebagian: 7 dari 10 broker terbaca', () {
      expect(
        tentukanKeadaanBroker(
          adaData: true,
          brokerCollect: true,
          brokerTerbaca: 7,
          brokerTotal: 10,
        ),
        KeadaanBroker.sebagian,
      );
    });

    test('jumlah broker tidak diketahui: sebagian, tidak diklaim lengkap', () {
      expect(tentukanKeadaanBroker(adaData: true), KeadaanBroker.sebagian);
      expect(
        tentukanKeadaanBroker(adaData: true, brokerTerbaca: 10),
        KeadaanBroker.sebagian,
      );
    });

    test('basi: tertinggal satu hari bursa atau lebih', () {
      expect(
        tentukanKeadaanBroker(
          adaData: true,
          brokerCollect: true,
          brokerTerbaca: 10,
          brokerTotal: 10,
          hariTertinggal: 1,
        ),
        KeadaanBroker.basi,
      );
    });

    test('basi mengalahkan sebagian (data lama tidak diberi kesan baru)', () {
      expect(
        tentukanKeadaanBroker(
          adaData: true,
          brokerTerbaca: 7,
          brokerTotal: 10,
          hariTertinggal: 3,
        ),
        KeadaanBroker.basi,
      );
    });

    test('kosong: watchlist broker tetapi data belum masuk', () {
      expect(
        tentukanKeadaanBroker(adaData: false, brokerCollect: true),
        KeadaanBroker.kosong,
      );
    });

    test('penanda watchlist broker belum ada (null) tanpa data: kosong, tidak '
        'ditebak sebagai bukan watchlist', () {
      expect(
        tentukanKeadaanBroker(adaData: false, brokerCollect: null),
        KeadaanBroker.kosong,
      );
    });

    test('bukan watchlist broker: penanda false, apa pun datanya', () {
      expect(
        tentukanKeadaanBroker(adaData: false, brokerCollect: false),
        KeadaanBroker.bukanWatchlist,
      );
      expect(
        tentukanKeadaanBroker(
          adaData: true,
          brokerCollect: false,
          brokerTerbaca: 10,
          brokerTotal: 10,
        ),
        KeadaanBroker.bukanWatchlist,
      );
    });

    test('indeks selalu bukan watchlist broker', () {
      expect(
        tentukanKeadaanBroker(adaData: false, brokerCollect: true, indeks: true),
        KeadaanBroker.bukanWatchlist,
      );
    });
  });

  group('hariBursaTertinggal (hari bursa dari bar harga, bukan kalender)', () {
    final bar = [
      DateTime.utc(2026, 11, 11),
      DateTime.utc(2026, 11, 12),
      DateTime.utc(2026, 11, 13), // Jumat
      DateTime.utc(2026, 11, 16), // Senin (akhir pekan tidak ada bar)
      DateTime.utc(2026, 11, 17),
    ];

    test('data terbaru: 0', () {
      expect(hariBursaTertinggal(DateTime.utc(2026, 11, 17), bar), 0);
    });

    test('Jumat ke Selasa = 2 hari bursa (Sabtu dan Minggu tidak dihitung)', () {
      expect(hariBursaTertinggal(DateTime.utc(2026, 11, 13), bar), 2);
    });

    test('tertinggal empat hari bursa', () {
      expect(hariBursaTertinggal(DateTime.utc(2026, 11, 11), bar), 4);
    });

    test('jam diabaikan dan tanggal ganda dihitung sekali', () {
      expect(
        hariBursaTertinggal(DateTime.utc(2026, 11, 16, 23), [
          DateTime.utc(2026, 11, 17, 1),
          DateTime.utc(2026, 11, 17, 9),
        ]),
        1,
      );
    });

    test('tanpa bar harga: 0 (tidak menebak)', () {
      expect(hariBursaTertinggal(DateTime.utc(2026, 11, 1), const []), 0);
    });
  });

  group('pemetaan ke enum status tunggal (aturan e)', () {
    test('tiap keadaan punya status dan label', () {
      expect(KeadaanBroker.lengkap.status, FreshnessStatus.segar);
      expect(KeadaanBroker.sebagian.status, FreshnessStatus.sebagian);
      expect(KeadaanBroker.basi.status, FreshnessStatus.basi);
      expect(KeadaanBroker.kosong.status, FreshnessStatus.kosong);
      expect(KeadaanBroker.bukanWatchlist.status, FreshnessStatus.dimatikan);
      expect(KeadaanBroker.values.map((k) => k.label), [
        'LENGKAP',
        'SEBAGIAN',
        'BASI',
        'BELUM ADA DATA',
        'BUKAN WATCHLIST BROKER',
      ]);
    });
  });
}
