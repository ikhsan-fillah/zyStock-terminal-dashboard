import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/repositories/run_harian_repository.dart';

void main() {
  group('RunHarianRepositoryLive.susun', () {
    test('membaca waktu dan status, melewati baris tanpa keduanya', () {
      final hasil = RunHarianRepositoryLive.susun([
        {
          'started_at': '2027-01-01T13:05:00+00:00',
          'status': 'selesai',
          'note': 'market-ml daily 2027-01-01',
        },
        {'started_at': null, 'status': 'selesai', 'note': 'x'},
        {'started_at': '2027-01-01T13:05:00+00:00', 'status': null},
      ]);
      expect(hasil, hasLength(1));
      expect(hasil.single.status, 'selesai');
      expect(hasil.single.adalahRunHarian, isTrue);
      expect(hasil.single.mulai, DateTime.utc(2027, 1, 1, 13, 5));
    });

    test('note kosong tidak dianggap run harian', () {
      final hasil = RunHarianRepositoryLive.susun([
        {
          'started_at': '2027-01-01T13:05:00+00:00',
          'status': 'gagal',
          'note': null,
        },
      ]);
      expect(hasil.single.adalahRunHarian, isFalse);
    });
  });

  test('mode contoh tidak mengarang riwayat', () async {
    expect(await const RunHarianRepositoryContoh().ambil(), isNull);
  });
}
