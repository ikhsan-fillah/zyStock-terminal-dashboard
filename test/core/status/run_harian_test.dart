import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/run_harian.dart';

void main() {
  // 1 Jan 2027 20.05 WIB = 13.05 UTC. Hari bursa acuan: 1 Jan 2027.
  final acuan = DateTime.utc(2027, 1, 1);
  final mulai = DateTime.utc(2027, 1, 1, 13, 5);

  RunHarian harian(String status, {DateTime? at, String? note}) => RunHarian(
    mulai: at ?? mulai,
    status: status,
    note: note ?? 'market-ml daily 2027-01-01',
  );

  group('keadaanRunHarian', () {
    test('tabel belum terbaca: tidak diketahui, bukan gagal', () {
      expect(
        keadaanRunHarian(runs: null, hariBursaAcuan: acuan),
        KeadaanRunHarian.tidakDiketahui,
      );
    });

    test('tidak ada baris untuk hari acuan: gagal', () {
      expect(
        keadaanRunHarian(runs: const [], hariBursaAcuan: acuan),
        KeadaanRunHarian.gagal,
      );
    });

    test('baris selesai dan sebagian dibaca sesuai statusnya', () {
      expect(
        keadaanRunHarian(runs: [harian('selesai')], hariBursaAcuan: acuan),
        KeadaanRunHarian.selesai,
      );
      expect(
        keadaanRunHarian(runs: [harian('sebagian')], hariBursaAcuan: acuan),
        KeadaanRunHarian.sebagian,
      );
    });

    test('run broker manual tidak dihitung sebagai run harian', () {
      final runs = [harian('gagal', note: 'broker manual 2027-01-01')];
      expect(
        keadaanRunHarian(runs: runs, hariBursaAcuan: acuan),
        KeadaanRunHarian.gagal,
      );
    });

    test('baris hari lain tidak mewakili hari acuan', () {
      final runs = [harian('selesai', at: DateTime.utc(2026, 12, 31, 13, 5))];
      expect(
        keadaanRunHarian(runs: runs, hariBursaAcuan: acuan),
        KeadaanRunHarian.gagal,
      );
    });

    test('dua run pada hari yang sama: yang terbaru menang', () {
      final runs = [
        harian('selesai', at: DateTime.utc(2027, 1, 1, 13, 5)),
        harian('sebagian', at: DateTime.utc(2027, 1, 1, 14, 30)),
      ];
      expect(
        keadaanRunHarian(runs: runs, hariBursaAcuan: acuan),
        KeadaanRunHarian.sebagian,
      );
    });

    test('status berjalan atau tidak dikenal tidak ditebak', () {
      expect(
        keadaanRunHarian(runs: [harian('berjalan')], hariBursaAcuan: acuan),
        KeadaanRunHarian.tidakDiketahui,
      );
    });
  });
}
