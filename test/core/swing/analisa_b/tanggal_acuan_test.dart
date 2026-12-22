import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/berita/hari_bursa.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/core/swing/analisa_b/tanggal_acuan.dart';

DateTime _d(int y, int m, int d) => DateTime.utc(y, m, d);

/// Instan dari jam dinding WIB (UTC+7).
DateTime _wib(int y, int m, int d, int jam, [int menit = 0]) =>
    DateTime.utc(y, m, d, jam, menit).subtract(const Duration(hours: 7));

/// [n] tanggal hari bursa berakhir di [akhir].
List<DateTime> _bar(DateTime akhir, [int n = 120]) =>
    hariBursaTerakhir(akhir, n);

void main() {
  // Catatan kalender: 2026-12-11 Jumat, 12 Sabtu, 13 Minggu, 14 Senin.
  group('tanggal acuan = bar terakhir (G1)', () {
    test('Jumat malam: bar hari itu sudah ada -> siap', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 11)),
        sekarang: _wib(2026, 12, 11, 21),
      );
      expect(h, isA<TanggalAcuanSiap>());
      expect((h as TanggalAcuanSiap).tanggal, _d(2026, 12, 11));
      expect(h.jumlahBar, 120);
    });

    test('Jumat malam: bar baru sampai Kamis -> basi (tertinggal 1)', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 10)),
        sekarang: _wib(2026, 12, 11, 21),
      );
      final ditolak = h as TanggalAcuanDitolak;
      expect(ditolak.alasan, AlasanTolakAcuan.basi);
      expect(ditolak.tertinggalHariBursa, 1);
      expect(ditolak.penyebab, PenyebabGagal.basi);
      expect(ditolak.tanggalBarTerakhir, _d(2026, 12, 10));
    });

    test('Sabtu: data Jumat tidak basi; tanggal acuan tetap Jumat', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 11)),
        sekarang: _wib(2026, 12, 12, 10),
      );
      expect((h as TanggalAcuanSiap).tanggal, _d(2026, 12, 11));
    });

    test('Minggu malam: data Jumat tidak basi', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 11)),
        sekarang: _wib(2026, 12, 13, 22),
      );
      expect(h, isA<TanggalAcuanSiap>());
    });

    test('Sabtu: data baru sampai Kamis -> basi', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 10)),
        sekarang: _wib(2026, 12, 12, 10),
      );
      expect((h as TanggalAcuanDitolak).alasan, AlasanTolakAcuan.basi);
    });

    test('Senin sebelum data masuk (09.00 WIB): data Jumat tidak basi', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 11)),
        sekarang: _wib(2026, 12, 14, 9),
      );
      expect((h as TanggalAcuanSiap).tanggal, _d(2026, 12, 11));
    });

    test('Senin 21.00 WIB tanpa bar Senin: basi', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 11)),
        sekarang: _wib(2026, 12, 14, 21),
      );
      expect((h as TanggalAcuanDitolak).tertinggalHariBursa, 1);
    });

    test('Senin 15.00 WIB, bar Senin sudah ada sebelum 20.00 -> boleh', () {
      // USULAN jawaban bawaan 14.
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 14)),
        sekarang: _wib(2026, 12, 14, 15),
      );
      expect((h as TanggalAcuanSiap).tanggal, _d(2026, 12, 14));
    });
  });

  group('hari libur bursa 2026 tidak dihitung basi', () {
    // Libur: Kamis 24 Des dan Jumat 25 Des 2026.
    test('Jumat 25 Des (libur) malam: bar terakhir Rabu 23 Des -> siap', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 23)),
        sekarang: _wib(2026, 12, 25, 21),
      );
      expect((h as TanggalAcuanSiap).tanggal, _d(2026, 12, 23));
    });

    test('Kamis 24 Des (libur) siang: bar Rabu -> siap', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 23)),
        sekarang: _wib(2026, 12, 24, 12),
      );
      expect(h, isA<TanggalAcuanSiap>());
    });

    test(
      'Senin 28 Des pagi: bar Rabu 23 Des -> siap; malam tanpa bar -> basi',
      () {
        final pagi = tentukanTanggalAcuan(
          tanggalBar: _bar(_d(2026, 12, 23)),
          sekarang: _wib(2026, 12, 28, 9),
        );
        expect(pagi, isA<TanggalAcuanSiap>());
        final malam = tentukanTanggalAcuan(
          tanggalBar: _bar(_d(2026, 12, 23)),
          sekarang: _wib(2026, 12, 28, 21),
        );
        expect((malam as TanggalAcuanDitolak).tertinggalHariBursa, 1);
      },
    );

    test('libur dadakan (tidak ada di kalender) tertangkap lewat ref_date', () {
      // Rabu 16 Des 2026 malam; server menyatakan tanggal bursa terakhir 15 Des.
      final dengan = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 15)),
        sekarang: _wib(2026, 12, 16, 21),
        refDate: _d(2026, 12, 15),
      );
      expect(dengan, isA<TanggalAcuanSiap>());
      // Tanpa ref_date yang terpercaya, jatuh ke jam HP -> basi.
      final tanpa = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 15)),
        sekarang: _wib(2026, 12, 16, 21),
        refDate: _d(2026, 12, 15),
        refTerpercaya: false,
      );
      expect(tanpa, isA<TanggalAcuanDitolak>());
    });
  });

  group('ref_date tertinggal jauh: pipeline berhenti (G1, USULAN)', () {
    HasilTanggalAcuan hasil(DateTime sekarang) => tentukanTanggalAcuan(
      tanggalBar: _bar(_d(2026, 12, 14)),
      sekarang: sekarang,
      refDate: _d(2026, 12, 14),
    );

    test('satu hari bursa: masih dipercaya (libur dadakan)', () {
      expect(hasil(_wib(2026, 12, 15, 21)), isA<TanggalAcuanSiap>());
    });

    test('dua hari bursa: basi', () {
      final h = hasil(_wib(2026, 12, 16, 21)) as TanggalAcuanDitolak;
      expect(h.alasan, AlasanTolakAcuan.basi);
      expect(h.tertinggalHariBursa, 2);
    });

    test('dua minggu: basi', () {
      final h = hasil(_wib(2026, 12, 29, 9)) as TanggalAcuanDitolak;
      expect(h.alasan, AlasanTolakAcuan.basi);
      expect(h.tertinggalHariBursa, greaterThan(toleransiRefDateHariBursa));
    });

    test('akhir pekan panjang libur kalender tidak ikut dihitung', () {
      // Kamis 24 dan Jumat 25 Des libur: Senin 28 pagi masih segar.
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 12, 23)),
        sekarang: _wib(2026, 12, 28, 9),
        refDate: _d(2026, 12, 23),
      );
      expect(h, isA<TanggalAcuanSiap>());
    });
  });

  group('bar cukup (G2)', () {
    test('59 bar ditolak, 60 bar boleh', () {
      final akhir = _d(2026, 12, 11);
      final sekarang = _wib(2026, 12, 11, 21);
      final h59 = tentukanTanggalAcuan(
        tanggalBar: _bar(akhir, 59),
        sekarang: sekarang,
      );
      final ditolak = h59 as TanggalAcuanDitolak;
      expect(ditolak.alasan, AlasanTolakAcuan.barKurang);
      expect(ditolak.jumlahBar, 59);
      expect(ditolak.penyebab, PenyebabGagal.periksa);
      final h60 = tentukanTanggalAcuan(
        tanggalBar: _bar(akhir, 60),
        sekarang: sekarang,
      );
      expect(h60, isA<TanggalAcuanSiap>());
    });

    test('tanpa bar sama sekali', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: const [],
        sekarang: _wib(2026, 12, 11, 21),
      );
      final ditolak = h as TanggalAcuanDitolak;
      expect(ditolak.alasan, AlasanTolakAcuan.tanpaBar);
      expect(ditolak.tanggalBarTerakhir, isNull);
    });

    test('urutan bebas, jam diabaikan, tanggal ganda dihitung sekali', () {
      final tanggal = _bar(_d(2026, 12, 11), 60).reversed.toList();
      final h = tentukanTanggalAcuan(
        tanggalBar: [
          for (final t in tanggal) DateTime.utc(t.year, t.month, t.day, 5),
          tanggal.first,
        ],
        sekarang: _wib(2026, 12, 11, 21),
      );
      final siap = h as TanggalAcuanSiap;
      expect(siap.jumlahBar, 60);
      expect(siap.tanggal, _d(2026, 12, 11));
    });

    test('bar kurang didahulukan daripada basi', () {
      final h = tentukanTanggalAcuan(
        tanggalBar: _bar(_d(2026, 11, 2), 10),
        sekarang: _wib(2026, 12, 11, 21),
      );
      expect((h as TanggalAcuanDitolak).alasan, AlasanTolakAcuan.barKurang);
    });
  });
}
