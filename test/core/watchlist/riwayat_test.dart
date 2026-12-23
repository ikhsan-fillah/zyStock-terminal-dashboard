import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/watchlist/riwayat.dart';

void main() {
  group('statusRiwayat', () {
    test('kurang dari 60 bar = backfill', () {
      expect(statusRiwayat(nBars: 59), StatusRiwayat.backfill);
      expect(statusRiwayat(nBars: 0), StatusRiwayat.backfill);
    });

    test('60 bar atau lebih = cukup', () {
      expect(statusRiwayat(nBars: 60), StatusRiwayat.cukup);
      expect(statusRiwayat(nBars: 1300), StatusRiwayat.cukup);
    });

    test('n_bars dari view didahulukan atas jumlah bar yang dimuat', () {
      expect(statusRiwayat(nBars: 10, jumlahBar: 120), StatusRiwayat.backfill);
    });

    test('tanpa baris view, dipakai jumlah bar yang dimuat', () {
      expect(statusRiwayat(jumlahBar: 12), StatusRiwayat.backfill);
      expect(statusRiwayat(jumlahBar: 120), StatusRiwayat.cukup);
    });

    test('belum diketahui = null, bukan backfill', () {
      expect(statusRiwayat(), isNull);
    });
  });

  group('bangunKalimatBackfill', () {
    test('sesuai templat panduan dan memakai huruf besar', () {
      expect(
        bangunKalimatBackfill(' bbri '),
        'Backfill riwayat harga 5 tahun untuk saham BBRI di zyStock '
        '(mode ingest, range 5y) lalu pastikan ml_cycle dan prediksi bisa '
        'jalan.',
      );
    });
  });

  group('teksBrokerTerpakai', () {
    test('kolom belum ada = "-/10", bukan 0', () {
      expect(teksBrokerTerpakai(null), '-/10');
    });

    test('0 sungguhan tetap "0/10"', () {
      expect(teksBrokerTerpakai(0), '0/10');
      expect(teksBrokerTerpakai(3), '3/10');
    });
  });
}
