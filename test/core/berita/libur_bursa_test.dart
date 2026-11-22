import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/berita/hari_bursa.dart';
import 'package:zystock/core/berita/libur_bursa.dart';

void main() {
  test(
    'jumlah hari bursa per bulan 2026 sama dengan tabel IDX (total 239)',
    () {
      // Kolom "Hari Bursa" pada halaman IDX, Januari sampai Desember.
      const idx = [20, 18, 17, 21, 16, 20, 23, 19, 22, 22, 21, 20];
      final hitung = List.filled(12, 0);
      for (
        var t = DateTime.utc(2026, 1, 1);
        t.year == 2026;
        t = t.add(const Duration(days: 1))
      ) {
        if (hariKerja(t)) hitung[t.month - 1]++;
      }
      expect(hitung, idx);
      expect(hitung.reduce((a, b) => a + b), 239);
    },
  );

  test(
    'semua libur 2026 jatuh pada hari kerja (Sabtu dan Minggu tidak ada)',
    () {
      for (final t in daftarLibur2026) {
        expect(t.weekday, lessThanOrEqualTo(DateTime.friday), reason: '$t');
      }
      expect(daftarLibur2026, hasLength(22));
    },
  );

  test('liburBursa dan kalenderLiburTersedia', () {
    expect(liburBursa(DateTime.utc(2026, 3, 19)), isTrue);
    expect(liburBursa(DateTime.utc(2026, 3, 25)), isFalse);
    expect(kalenderLiburTersedia(DateTime.utc(2026, 11, 22)), isTrue);
    expect(kalenderLiburTersedia(DateTime.utc(2027, 1, 5)), isFalse);
    // Tahun yang tidak tercatat: hanya akhir pekan yang dilewati.
    expect(liburBursa(DateTime.utc(2027, 1, 1)), isFalse);
  });

  test('hariBursaTerakhir melompati libur Idul Fitri 18-24 Maret 2026', () {
    final h = hariBursaTerakhir(DateTime.utc(2026, 3, 25), 3);
    expect(h, [
      DateTime.utc(2026, 3, 16),
      DateTime.utc(2026, 3, 17),
      DateTime.utc(2026, 3, 25),
    ]);
  });

  test('hariKerjaTerakhir pada hari libur mundur ke hari bursa sebelumnya', () {
    expect(
      hariKerjaTerakhir(DateTime.utc(2026, 12, 31)),
      DateTime.utc(2026, 12, 30),
    );
    expect(
      hariKerjaTerakhir(DateTime.utc(2026, 5, 15)),
      DateTime.utc(2026, 5, 13),
    );
  });

  test('selisihHariBursa tidak menghitung libur', () {
    // Selasa 17 Maret ke Rabu 25 Maret: hanya 25 Maret yang hari bursa baru.
    expect(
      selisihHariBursa(DateTime.utc(2026, 3, 17), DateTime.utc(2026, 3, 25)),
      1,
    );
    // Kamis 2 April ke Senin 6 April: Jumat 3 April libur, jadi 1 hari.
    expect(
      selisihHariBursa(DateTime.utc(2026, 4, 2), DateTime.utc(2026, 4, 6)),
      1,
    );
  });
}
