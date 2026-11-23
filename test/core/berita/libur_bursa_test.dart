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
    expect(kalenderLiburTersedia(DateTime.utc(2027, 1, 5)), isTrue);
    expect(kalenderLiburTersedia(DateTime.utc(2028, 1, 5)), isFalse);
    // Tahun yang tidak tercatat: hanya akhir pekan yang dilewati.
    expect(liburBursa(DateTime.utc(2028, 1, 1)), isFalse);
  });

  group('2027 (sumber media, belum dicocokkan dengan halaman IDX)', () {
    test('20 libur, semuanya pada hari kerja Senin sampai Jumat', () {
      expect(daftarLibur2027, hasLength(20));
      for (final t in daftarLibur2027) {
        expect(t.year, 2027);
        expect(t.weekday, lessThanOrEqualTo(DateTime.friday), reason: '$t');
      }
    });

    test('241 hari bursa (261 hari kerja dikurangi 20); Maret 8 libur, Mei 5', () {
      var bursa = 0;
      final libur = List.filled(12, 0);
      for (
        var t = DateTime.utc(2027, 1, 1);
        t.year == 2027;
        t = t.add(const Duration(days: 1))
      ) {
        if (hariKerja(t)) bursa++;
        if (liburBursa(t)) libur[t.month - 1]++;
      }
      expect(bursa, 241);
      expect(libur[2], 8);
      expect(libur[4], 5);
      expect(libur[3] + libur[6] + libur[8] + libur[9] + libur[10], 0);
    });

    test('hari bursa per bulan sama dengan gambar kalender dari Ikhsan', () {
      // Transkripsi gambar "Kalender Libur Bursa Tahun 2027" (diduga dokumen
      // BEI): kolom hari bursa Januari sampai Desember, total 241.
      const gambar = [19, 19, 15, 22, 16, 21, 22, 21, 22, 21, 22, 21];
      final hitung = List.filled(12, 0);
      for (
        var t = DateTime.utc(2027, 1, 1);
        t.year == 2027;
        t = t.add(const Duration(days: 1))
      ) {
        if (hariKerja(t)) hitung[t.month - 1]++;
      }
      expect(hitung, gambar);
    });

    test('libur akhir pekan tidak ada di daftar bursa; hari ramai tetap bursa', () {
      // Imlek 6 Feb (Sabtu), Natal 25 Des (Sabtu), Isra Mikraj 26 Des (Minggu).
      expect(liburBursa(DateTime.utc(2027, 2, 6)), isFalse);
      expect(liburBursa(DateTime.utc(2027, 12, 25)), isFalse);
      expect(liburBursa(DateTime.utc(2027, 3, 16)), isFalse);
      expect(hariKerja(DateTime.utc(2027, 3, 16)), isTrue);
      expect(liburBursa(DateTime.utc(2027, 12, 31)), isTrue);
    });

    test('hariBursaTerakhir melompati libur Idul Fitri 8 sampai 15 Maret 2027',
        () {
      final h = hariBursaTerakhir(DateTime.utc(2027, 3, 16), 3);
      expect(h, [
        DateTime.utc(2027, 3, 4),
        DateTime.utc(2027, 3, 5),
        DateTime.utc(2027, 3, 16),
      ]);
    });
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
