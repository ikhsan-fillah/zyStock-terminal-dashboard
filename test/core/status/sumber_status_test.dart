import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/status/sumber_status.dart';

// 2026-11-17 = Selasa, 2026-11-20 = Jumat, 2026-11-21 = Sabtu.
DateTime t(int d) => DateTime.utc(2026, 11, d);

/// Instan UTC untuk jam WIB tertentu (WIB = UTC+7).
DateTime wib(int tgl, int jam, [int menit = 0]) =>
    DateTime.utc(2026, 11, tgl, jam - 7, menit);

void main() {
  group('hariBursaSeharusnya (batas 21:00 WIB, tanpa libur BEI)', () {
    test('Selasa sebelum 21:00: Senin', () {
      expect(hariBursaSeharusnya(wib(17, 19, 59)), t(16));
    });
    test('pengambilan harga masih berjalan (20:00 sampai 20:25): Senin', () {
      // cron market-ml 20:00, ingest-50 20:20, fundamental 20:25 WIB.
      expect(hariBursaSeharusnya(wib(17, 20)), t(16));
      expect(hariBursaSeharusnya(wib(17, 20, 30)), t(16));
    });
    test('Selasa mulai 21:00: Selasa', () {
      expect(hariBursaSeharusnya(wib(17, 21)), t(17));
    });
    test('Senin pagi: Jumat sebelumnya', () {
      expect(hariBursaSeharusnya(wib(16, 9)), t(13));
    });
    test('Sabtu dan Minggu: Jumat', () {
      expect(hariBursaSeharusnya(wib(21, 22)), t(20));
      expect(hariBursaSeharusnya(wib(22, 12)), t(20));
    });
    test('zona komputer tidak berpengaruh: UTC 14:00 = WIB 21:00', () {
      expect(hariBursaSeharusnya(DateTime.utc(2026, 11, 17, 14)), t(17));
      expect(hariBursaSeharusnya(DateTime.utc(2026, 11, 17, 13, 59)), t(16));
    });
  });

  group('statusHarga', () {
    SumberStatus harga({
      String? status = 'segar',
      bool isMacro = false,
      int? lag = 0,
      DateTime? last,
      DateTime? ref,
      required DateTime sekarang,
      String? sumber = 'yahoo',
    }) =>
        statusHarga(
          statusView: status,
          isMacro: isMacro,
          lagDays: lag,
          lastDate: last,
          refDate: ref,
          sekarang: sekarang,
          sumber: sumber,
        );

    test('segar: tanggal sama dengan acuan, keterangan sumber dan tanggal', () {
      final s = harga(last: t(17), ref: t(17), sekarang: wib(17, 21));
      expect(s.status, FreshnessStatus.segar);
      expect(s.keterangan, 'Yahoo · 17 Nov');
      expect(s.tanggalData, t(17));
    });

    test('basi: tertinggal N hari bursa disebut di keterangan', () {
      final s = harga(
        status: 'basi',
        lag: 6,
        last: t(11),
        ref: t(17),
        sekarang: wib(17, 21),
      );
      expect(s.status, FreshnessStatus.basi);
      expect(s.keterangan, 'Yahoo · 11 Nov · tertinggal 4 hari bursa');
    });

    test('terlambat saham IDX = basi, makro 1 hari = segar', () {
      expect(
        harga(status: 'terlambat', lag: 1, last: t(16), ref: t(17), sekarang: wib(17, 21)).status,
        FreshnessStatus.basi,
      );
      expect(
        harga(status: 'terlambat', isMacro: true, lag: 1, last: t(16), ref: t(17), sekarang: wib(17, 21)).status,
        FreshnessStatus.segar,
      );
    });

    test('tanpa baris tanggal: kosong, bukan segar', () {
      final s = harga(status: null, last: null, ref: null, sekarang: wib(17, 21));
      expect(s.status, FreshnessStatus.kosong);
      expect(s.keterangan, 'kosong');
    });

    test('hanya akhir pekan bukan basi: Jumat dilihat hari Sabtu', () {
      final s = harga(last: t(20), ref: t(20), sekarang: wib(21, 10));
      expect(s.status, FreshnessStatus.segar);
    });

    test('ref_date tertinggal dari hari bursa seharusnya: basi', () {
      // Rabu 18 Nov 21:00 WIB seharusnya Rabu, data baru sampai Senin 16.
      final s = harga(last: t(16), ref: t(16), sekarang: wib(18, 21));
      expect(s.status, FreshnessStatus.basi);
      expect(s.keterangan, contains('tertinggal 2 hari bursa'));
    });

    test('sebelum 20:00 data kemarin masih segar', () {
      final s = harga(last: t(17), ref: t(17), sekarang: wib(18, 10));
      expect(s.status, FreshnessStatus.segar);
    });

    test('tanpa nama sumber: hanya tanggal', () {
      final s = harga(last: t(17), ref: t(17), sekarang: wib(17, 21), sumber: null);
      expect(s.keterangan, '17 Nov');
    });
  });

  group('statusMl', () {
    test('tanpa prediksi: kosong', () {
      final s = statusMl(tanggalPrediksi: null, dibuatPada: null, refDate: t(17));
      expect(s.status, FreshnessStatus.kosong);
    });
    test('sama dengan acuan: segar dengan jam WIB', () {
      final s = statusMl(
        tanggalPrediksi: t(17),
        dibuatPada: wib(17, 20, 5),
        refDate: t(17),
      );
      expect(s.status, FreshnessStatus.segar);
      expect(s.keterangan, '17 Nov 20:05');
    });
    test('tertinggal: basi dan menyebut hari bursa', () {
      final s = statusMl(
        tanggalPrediksi: t(13),
        dibuatPada: null,
        refDate: t(17),
      );
      expect(s.status, FreshnessStatus.basi);
      expect(s.keterangan, '13 Nov · tertinggal 2 hari bursa');
    });
    test('acuan belum ada: sebagian, tidak menebak segar', () {
      final s = statusMl(tanggalPrediksi: t(17), dibuatPada: null, refDate: null);
      expect(s.status, FreshnessStatus.sebagian);
    });
  });

  group('statusSumberBerita dan statusAnalisa', () {
    test('berita dimatikan, kosong, segar', () {
      expect(
        statusSumberBerita(status: FreshnessStatus.dimatikan, diambilTerakhir: null)
            .keterangan,
        'dimatikan',
      );
      expect(
        statusSumberBerita(status: FreshnessStatus.kosong, diambilTerakhir: null)
            .keterangan,
        'kosong',
      );
      final s = statusSumberBerita(
        status: FreshnessStatus.segar,
        diambilTerakhir: wib(17, 21),
      );
      expect(s.keterangan, 'diambil 17 Nov');
    });

    test('analisa: kosong, segar, basi dengan "terakhir"', () {
      expect(statusAnalisa(terakhir: null, acuan: t(17)).status, FreshnessStatus.kosong);
      expect(statusAnalisa(terakhir: t(17), acuan: t(17)).status, FreshnessStatus.segar);
      final basi = statusAnalisa(terakhir: t(14), acuan: t(17));
      expect(basi.status, FreshnessStatus.basi);
      expect(basi.keterangan, 'terakhir 14 Nov');
    });
  });

  group('statusDenganKata dan labelTagHarga', () {
    test('tiap status punya kata', () {
      for (final st in FreshnessStatus.values) {
        final s = statusDenganKata(status: st);
        expect(s.keterangan.trim(), isNotEmpty, reason: st.name);
      }
    });
    test('label tag harga menyebut hari bursa hanya bila basi dan tertinggal', () {
      expect(labelTagHarga(FreshnessStatus.basi, hariTertinggal: 2), 'HARGA BASI · 2 HARI BURSA');
      expect(labelTagHarga(FreshnessStatus.basi), 'HARGA BASI');
      expect(labelTagHarga(FreshnessStatus.segar, hariTertinggal: 2), 'HARGA SEGAR');
    });
  });
}
