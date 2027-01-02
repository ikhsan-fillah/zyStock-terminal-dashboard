import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/berita/hari_bursa.dart';
import 'package:zystock/core/seluler/tab_ihsg.dart';
import 'package:zystock/core/status/sumber_status.dart';

// Jumat 4 Des 2026 hari bursa; Sabtu 5 dan Minggu 6 libur akhir pekan;
// Kamis 24 dan Jumat 25 Des 2026 libur bursa.
final _jumat = DateTime.utc(2026, 12, 4);
final _kamis = DateTime.utc(2026, 12, 3);

/// Instan pada tanggal [d] pukul [jam] WIB.
DateTime _wib(int bulan, int d, int jam) =>
    DateTime.utc(2026, bulan, d, jam).subtract(const Duration(hours: 7));

void main() {
  group('perluUnduhUlang', () {
    test('hari kerja: selalu unduh', () {
      expect(
        perluUnduhUlang(sekarang: _wib(12, 4, 10), refDate: _jumat),
        isTrue,
      );
      expect(
        perluUnduhUlang(sekarang: _wib(12, 4, 21), refDate: _kamis),
        isTrue,
      );
    });

    test('akhir pekan dan ref_date = Jumat: TIDAK unduh', () {
      expect(
        perluUnduhUlang(sekarang: _wib(12, 5, 10), refDate: _jumat),
        isFalse,
      );
      expect(
        perluUnduhUlang(sekarang: _wib(12, 6, 23), refDate: _jumat),
        isFalse,
      );
    });

    test('akhir pekan tetapi ref_date tertinggal: unduh', () {
      expect(
        perluUnduhUlang(sekarang: _wib(12, 5, 10), refDate: _kamis),
        isTrue,
      );
    });

    test('libur bursa: acuannya hari bursa terakhir sebelum libur', () {
      // Rabu 23 Des hari bursa terakhir sebelum libur 24 dan 25.
      final rabu = DateTime.utc(2026, 12, 23);
      expect(
        perluUnduhUlang(sekarang: _wib(12, 25, 9), refDate: rabu),
        isFalse,
      );
      expect(
        perluUnduhUlang(
          sekarang: _wib(12, 25, 9),
          refDate: DateTime.utc(2026, 12, 22),
        ),
        isTrue,
      );
    });

    test('ref_date belum diketahui: unduh', () {
      expect(perluUnduhUlang(sekarang: _wib(12, 5, 10), refDate: null), isTrue);
    });

    test('tanggal WIB, bukan UTC: Sabtu 02.00 WIB masih Jumat di UTC', () {
      // 5 Des 02.00 WIB = 4 Des 19.00 UTC.
      expect(
        perluUnduhUlang(sekarang: _wib(12, 5, 2), refDate: _jumat),
        isFalse,
      );
    });
  });

  group('acuanHariBursa', () {
    test('ref_date dari server mengalahkan jam HP', () {
      // Jam HP berkata Senin 7 Des malam (seharusnya sudah ada data Senin),
      // server baru punya Jumat: acuan = Jumat.
      expect(acuanHariBursa(_wib(12, 7, 21), _jumat), _jumat);
    });

    test('ref_date tidak terpercaya (cache lama): jam HP yang dipakai', () {
      expect(
        acuanHariBursa(_wib(12, 7, 21), _jumat, terpercaya: false),
        DateTime.utc(2026, 12, 7),
      );
    });

    test('tanpa ref_date: cadangan dari jam HP', () {
      expect(acuanHariBursa(_wib(12, 5, 10), null), _jumat);
      expect(acuanHariBursa(_wib(12, 7, 21), null), DateTime.utc(2026, 12, 7));
    });
  });

  group('refDateTerpercaya', () {
    test('hanya bila diambil dari server hari ini dan tidak gagal', () {
      final sekarang = _wib(12, 7, 21);
      expect(
        refDateTerpercaya(
          sekarang: sekarang,
          diambil: _wib(12, 7, 20),
          gagal: false,
        ),
        isTrue,
      );
      // Cache dua hari lalu (HP tanpa jaringan).
      expect(
        refDateTerpercaya(
          sekarang: sekarang,
          diambil: _wib(12, 4, 21),
          gagal: false,
        ),
        isFalse,
      );
      // Pengambilan terakhir gagal.
      expect(
        refDateTerpercaya(
          sekarang: sekarang,
          diambil: _wib(12, 7, 20),
          gagal: true,
        ),
        isFalse,
      );
      expect(
        refDateTerpercaya(sekarang: sekarang, diambil: null, gagal: false),
        isFalse,
      );
    });
  });

  group('keteranganKepalaIhsg', () {
    test('akhir pekan: "Data per <tanggal>"', () {
      expect(
        keteranganKepalaIhsg(
          sekarang: _wib(12, 5, 10),
          tanggalData: _jumat,
          tertinggal: 0,
        ),
        'Data per 4 Des 2026',
      );
    });

    test('hari kerja: keadaan bursa; tertinggal: jumlah hari', () {
      expect(
        keteranganKepalaIhsg(
          sekarang: _wib(12, 4, 10),
          tanggalData: _jumat,
          tertinggal: 0,
        ),
        'Pasar sedang buka',
      );
      expect(
        keteranganKepalaIhsg(
          sekarang: _wib(12, 5, 10),
          tanggalData: _kamis,
          tertinggal: 1,
        ),
        'Data tertinggal 1 hari bursa',
      );
    });
  });
}
