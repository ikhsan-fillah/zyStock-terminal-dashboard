// G9: rekap IHSG (RK3 sampai RK5) dan kalender bursa (RK7 sampai RK10).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/kalender_bursa.dart';
import 'package:zystock/core/seluler/rekap_ihsg.dart';

TutupHarian _bar(int tahun, int bulan, int hari, double tutup) =>
    (tanggal: DateTime(tahun, bulan, hari), tutup: tutup);

void main() {
  group('rekap IHSG', () {
    test('bulan dihitung dari tutup bulan sebelumnya (RK3)', () {
      final r = rekapIhsg([
        _bar(2026, 11, 30, 100),
        _bar(2026, 12, 1, 101),
        _bar(2026, 12, 2, 101),
        _bar(2026, 12, 3, 99),
      ], RentangRekap.bulan)!;
      expect(r.persen, closeTo(-1, 1e-9));
      expect((r.naik, r.turun, r.tetap), (1, 1, 1));
      expect([for (final g in r.gedung) g.arah], [1, 0, -1]);
      expect(r.sampai, DateTime(2026, 12, 3));
      expect(
        kalimatRekap(r, RentangRekap.bulan),
        '1 hari naik, 1 hari turun, 1 hari tetap, sampai 3 Des.',
      );
    });

    test('tahun: satu gedung per bulan, pembanding tahun sebelumnya', () {
      final r = rekapIhsg([
        _bar(2025, 12, 30, 200),
        _bar(2026, 1, 15, 210),
        _bar(2026, 2, 27, 190),
        _bar(2026, 3, 3, 195),
      ], RentangRekap.tahun)!;
      expect(r.persen, closeTo(-2.5, 1e-9));
      expect([for (final g in r.gedung) g.tutup], [210, 190, 195]);
      expect([for (final g in r.gedung) g.arah], [1, -1, 1]);
      expect(
        kalimatRekap(r, RentangRekap.tahun),
        '2 bulan naik, 1 bulan turun, sampai 3 Mar.',
      );
    });

    test('pembanding tidak ada: "-", bukan bar pertama', () {
      final bar = [_bar(2026, 12, 1, 100), _bar(2026, 12, 2, 110)];
      expect(rekapIhsg(bar, RentangRekap.bulan)!.persen, isNull);
      expect(rekapIhsg(bar, RentangRekap.tahun)!.persen, isNull);
      // Hari tanpa pembanding tidak dihitung naik, turun, maupun tetap.
      final r = rekapIhsg(bar, RentangRekap.bulan)!;
      expect((r.naik, r.turun, r.tetap), (1, 0, 0));
      // Bulan sebelumnya bolong seluruhnya: bukan dari dua bulan lalu.
      final lompat = [_bar(2026, 10, 30, 90), _bar(2026, 12, 1, 100)];
      expect(rekapIhsg(lompat, RentangRekap.bulan)!.persen, isNull);
    });

    test('bulan baru berisi satu hari', () {
      final r = rekapIhsg([
        _bar(2026, 11, 30, 100),
        _bar(2026, 12, 1, 102),
      ], RentangRekap.bulan)!;
      expect(r.persen, closeTo(2, 1e-9));
      expect(r.gedung, hasLength(1));
      expect(
        kalimatRekap(r, RentangRekap.bulan),
        '1 hari naik, 0 hari turun, sampai 1 Des.',
      );
    });

    test('tanpa bar: null', () {
      expect(rekapIhsg(const [], RentangRekap.bulan), isNull);
    });

    test('tinggi gedung dan jendela (RK5)', () {
      expect(tinggiGedung(100, 100, 100), 58);
      expect(tinggiGedung(90, 90, 110), 21);
      expect(tinggiGedung(110, 90, 110), 96);
      expect(tinggiGedung(100, 90, 110), 58.5);
      expect(jendelaGedung(0, 0, 0), isTrue);
      expect(jendelaGedung(1, 0, 0), isFalse);
      expect(jendelaGedung(1, 1, 0), isTrue);
    });
  });

  group('kalender bursa', () {
    final bar = [
      _bar(2026, 11, 30, 100),
      _bar(2026, 12, 1, 101),
      _bar(2026, 12, 3, 100),
    ];

    SelKalender sel(List<SelKalender> d, int hari) =>
        d.firstWhere((s) => s.tanggal.day == hari);

    test('lima kolom; libur, bolong, dan tanggal mendatang (RK7)', () {
      final d = selBulan(bar, 2026, 12);
      expect(d.every((s) => s.kolom >= 0 && s.kolom <= 4), isTrue);
      // 1 Des 2026 hari Selasa, baris pertama.
      expect((sel(d, 1).kolom, sel(d, 1).baris), (1, 0));
      expect((sel(d, 7).kolom, sel(d, 7).baris), (0, 1));
      expect(d.any((s) => s.tanggal.day == 5), isFalse); // Sabtu
      expect(sel(d, 1).jenis, JenisSel.bursa);
      expect(sel(d, 1).persen, 1);
      expect(sel(d, 1).poin, closeTo(1, 1e-9));
      // Hari bursa tanpa bar sebelum data terakhir: bolong.
      expect(sel(d, 2).jenis, JenisSel.kosong);
      expect(sel(d, 2).bolong, isTrue);
      // Sesudah data terakhir: "-" tanpa bolong.
      expect(sel(d, 4).jenis, JenisSel.kosong);
      expect(sel(d, 4).bolong, isFalse);
      expect(sel(d, 24).jenis, JenisSel.libur);
      expect(sel(d, 25).jenis, JenisSel.libur);
      expect(adaBolong(d), isTrue);
    });

    test('kalender tahun belum tersedia: "-", tidak ditebak libur', () {
      final d = selBulan([_bar(2028, 1, 4, 100)], 2028, 1);
      expect(d.any((s) => s.jenis == JenisSel.libur), isFalse);
      expect(adaBolong(d), isFalse);
      // Bar tanpa pendahulu: persen "-".
      expect(sel(d, 4).persen, isNull);
    });

    test('bulan yang dimulai akhir pekan tidak menyisakan baris kosong', () {
      // 1 Agu 2026 hari Sabtu.
      final d = selBulan(bar, 2026, 8);
      expect((d.first.tanggal.day, d.first.kolom, d.first.baris), (3, 0, 0));
    });

    test('rentang bulan: Januari tahun data terakhir sampai bulan akhir', () {
      expect(bulanKalender(bar), [for (var b = 1; b <= 12; b++) (2026, b)]);
      expect(bulanKalender([_bar(2027, 2, 1, 1)]), [(2027, 1), (2027, 2)]);
      expect(bulanKalender(const []), isEmpty);
    });

    test('kalender_tingkat sama dengan contoh/gerak.json (RK8)', () {
      final acuan =
          (jsonDecode(
                File('docs/2026-12-25/hp-gerak-chat/contoh/gerak.json')
                    .readAsStringSync(),
              ) as Map<String, dynamic>)['kalender_tingkat']
              as List<dynamic>;
      for (final s in acuan.cast<Map<String, dynamic>>()) {
        expect(
          tingkatKalender((s['persen'] as num?)?.toDouble()),
          s['tingkat'],
          reason: '${s['persen']}',
        );
      }
    });
  });
}
