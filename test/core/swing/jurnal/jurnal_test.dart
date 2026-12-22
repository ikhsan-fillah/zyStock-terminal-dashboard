import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/core/swing/jurnal/baris_jurnal.dart';
import 'package:zystock/core/swing/jurnal/csv_jurnal.dart';
import 'package:zystock/core/swing/jurnal/grafik_jurnal.dart';
import 'package:zystock/core/swing/jurnal/ringkasan_jurnal.dart';
import 'package:zystock/core/swing/status_sentuh.dart';

import 'fixture_jurnal.dart';

BarisJurnal _cari(List<BarisJurnal> d, String t) =>
    d.firstWhere((b) => b.ticker == t);

void main() {
  final baris = fixtureJurnal();

  test('fixture minimal 30 baris', () {
    expect(baris.length, 32);
  });

  group('tanggal status, R, dan hari', () {
    test('tanggal status mengikuti tabel pemetaan', () {
      expect(_cari(baris, 'PPPP').tanggalStatus, isNull);
      expect(_cari(baris, 'SSSS').tanggalStatus, nov(24));
      expect(_cari(baris, 'FFFF').tanggalStatus, nov(26));
      expect(_cari(baris, 'AAAA').tanggalStatus, nov(25));
      expect(_cari(baris, 'IIII').tanggalStatus, nov(25));
      expect(_cari(baris, 'VVVV').tanggalStatus, nov(25));
      expect(_cari(baris, 'WWWW').tanggalStatus, nov(27));
      expect(_cari(baris, 'XXXX').tanggalStatus, nov(24));
      expect(_cari(baris, 'YYYY').tanggalStatus, nov(25));
      expect(_cari(baris, 'ZZZZ').tanggalStatus, isNull);
      expect(_cari(baris, 'ABCD').tanggalStatus, nov(27));
      expect(_cari(baris, 'BCDE').tanggalStatus, nov(23));
      expect(_cari(baris, 'DEFG').tanggalStatus, isNull);
      expect(_cari(baris, 'FGHI').tanggalStatus, isNull);
    });

    test('TP1 lalu SL: status terakhir, kalah -1R, tanggal TP1 tetap ada', () {
      final b = _cari(baris, 'KKKK');
      expect(b.status, StatusSentuh.slTersentuh);
      expect(b.status!.menang, isFalse);
      expect(b.r, -1);
      expect(b.tp1Tanggal, nov(25));
      expect(b.tanggalStatus, nov(27));
    });

    test('R dari tengah zona', () {
      expect(_cari(baris, 'AAAA').r, closeTo(2.5, 1e-9));
      expect(_cari(baris, 'FFFF').r, closeTo(1.5, 1e-9));
      final zona = barisUji(
        'ZONA',
        StatusSentuh.tp1Tersentuh,
        zonaBawah: 96,
        zonaAtas: 104,
        tp1Tgl: nov(24),
      );
      expect(zona.r, closeTo(1.5, 1e-9));
    });

    test('level null atau SL di atas entry: R tidak diketahui', () {
      expect(_cari(baris, 'EEEE').r, isNull);
      expect(_cari(baris, 'OOOO').r, isNull);
      final terbalik = barisUji(
        'TRBL',
        StatusSentuh.slTersentuh,
        sl: 110,
        slTgl: nov(24),
      );
      expect(terbalik.r, isNull);
    });

    test('status di luar TP dan SL tidak punya R', () {
      for (final t in ['PPPP', 'SSSS', 'UUUU', 'XXXX', 'ABCD', 'BCDE', 'DEFG']) {
        expect(_cari(baris, t).r, isNull, reason: t);
      }
    });

    test('hari: berjalan sampai acuan, selesai sampai tanggal status', () {
      // 23 Nov ke 2 Des: 24, 25, 26, 27, 30 Nov, 1, 2 Des.
      expect(_cari(baris, 'SSSS').hari, 7);
      expect(_cari(baris, 'FFFF').hari, 7, reason: 'TP1 belum final');
      expect(_cari(baris, 'AAAA').hari, 2);
      expect(_cari(baris, 'BCDE').hari, 10);
      expect(_cari(baris, 'ZZZZ').hari, isNull);
      expect(_cari(baris, 'DEFG').hari, isNull);
      expect(_cari(baris, 'FGHI').hari, isNull);
      expect(_cari(baris, 'DEFG').umur, 7);
    });

    test('kedaluwarsa hanya sebelum entry: ENTRY lama tetap berjalan', () {
      final lama = _cari(baris, 'RRRR');
      expect(lama.umur, greaterThan(batasHariMenungguEntry));
      expect(lama.status!.sedangBerjalan, isTrue);
      expect(lama.hari, lama.umur);
      expect(StatusSentuh.kedaluwarsa.pernahEntry, isFalse);
      expect(StatusSentuh.kedaluwarsa.sedangBerjalan, isFalse);
    });
  });

  group('ringkasan', () {
    final r = RingkasanJurnal.dari(baris);

    test('cacah per kelompok', () {
      expect(r.total, 32);
      expect(r.menunggu, 2);
      expect(r.entry, 3);
      expect(r.tp1, 3);
      expect(r.tp2, 5);
      expect(r.sl, 7);
      expect(r.terlewat, 3);
      expect(r.batal, 3);
      expect(r.ambigu, 1);
      expect(r.kedaluwarsa, 2);
      expect(r.belumDievaluasi, 2);
      expect(r.tidakDikenal, 1);
      expect(r.berjalan, 5);
      expect(r.lainnya, 6);
      expect(r.pernahEntry, 18);
      expect(r.dievaluasi, 29);
    });

    test('tile menjumlah ke total tanpa tumpang tindih', () {
      expect(
        r.berjalan +
            r.tp1 +
            r.tp2 +
            r.sl +
            r.terlewat +
            r.lainnya +
            r.belumDievaluasi +
            r.tidakDikenal,
        r.total,
      );
    });

    test('win rate, Wilson, dan R rata-rata', () {
      expect(r.penyebut, 15);
      expect(r.menang, 8);
      expect(r.winRate, closeTo(8 / 15, 1e-12));
      final w = r.selang!;
      expect(w.bawah, closeTo(0.3012, 1e-3));
      expect(w.atas, closeTo(0.7519, 1e-3));
      expect(r.nR, 13);
      expect(r.rataR, closeTo(9.5 / 13, 1e-9));
      expect(r.nKecilWinRate, isTrue);
      expect(r.nKecilR, isTrue);
    });

    test('penyebut nol: win rate, selang, dan R kosong, bukan 0', () {
      final kosong = RingkasanJurnal.dari([
        _cari(baris, 'PPPP'),
        _cari(baris, 'UUUU'),
        _cari(baris, 'BCDE'),
      ]);
      expect(kosong.penyebut, 0);
      expect(kosong.winRate, isNull);
      expect(kosong.selang, isNull);
      expect(kosong.rataR, isNull);
    });

    test('analisa yang sudah diganti tetap dihitung', () {
      expect(_cari(baris, 'DEFG').menggantikanId, _cari(baris, 'AAAA').id);
      final dua = RingkasanJurnal.dari([
        _cari(baris, 'AAAA'),
        _cari(baris, 'DEFG'),
      ]);
      expect(dua.total, 2);
      expect(dua.tp2, 1);
    });

    test('per arah', () {
      final p = ringkasanPerArah(baris);
      expect(p.keys, ArahSwing.values);
      final naik = p[ArahSwing.naik]!;
      expect((naik.total, naik.pernahEntry, naik.menang, naik.sl), (7, 5, 5, 0));
      expect(naik.winRate, 1);
      expect(naik.rataR, closeTo(11.5 / 4, 1e-9));
      final datar = p[ArahSwing.sideways]!;
      expect((datar.total, datar.pernahEntry, datar.menang), (6, 6, 3));
      expect(datar.rataR, closeTo(4 / 3, 1e-9));
      final turun = p[ArahSwing.turun]!;
      expect((turun.total, turun.sl, turun.terlewat), (16, 7, 3));
      expect(turun.winRate, 0);
      expect(turun.rataR, closeTo(-1, 1e-9));
    });

    test('per keyakinan: 1 sampai 5, baris kosong n = 0 tanpa rasio', () {
      final p = ringkasanPerKeyakinan(baris);
      expect(p.keys, [1, 2, 3, 4, 5]);
      expect(p[1]!.total, 7);
      expect(p[4]!.total, 3);
      expect(p[5]!.total, 5);
      expect(p[3]!.total, 0);
      expect(p[3]!.winRate, isNull);
      expect(p[3]!.rataR, isNull);
    });
  });

  group('grafik', () {
    test('kurva ekuitas urut tanggal status, kumulatif', () {
      final k = kurvaEkuitas(baris);
      expect(k.length, 13);
      for (var i = 1; i < k.length; i++) {
        expect(k[i].tanggal.isBefore(k[i - 1].tanggal), isFalse);
        expect(k[i].kumulatif, closeTo(k[i - 1].kumulatif + k[i].r, 1e-9));
      }
      // 25 Nov: AAAA (+2,5) lalu IIII (−1).
      expect(k[0].ticker, 'AAAA');
      expect(k[0].kumulatif, closeTo(2.5, 1e-9));
      expect(k[1].ticker, 'IIII');
      expect(k[1].kumulatif, closeTo(1.5, 1e-9));
      expect(k.last.kumulatif, closeTo(9.5, 1e-9));
    });

    test('kurva kosong bila tidak ada R', () {
      expect(kurvaEkuitas([_cari(baris, 'PPPP')]), isEmpty);
    });

    test('histogram lima tabung', () {
      final h = histogramR(baris);
      expect(h[TabungR.sl], 6);
      expect(h[TabungR.nolSatu], 1);
      expect(h[TabungR.satuDua], 2);
      expect(h[TabungR.duaTiga], 3);
      expect(h[TabungR.lebihTiga], 1);
    });

    test('batas tabung', () {
      expect(TabungR.dari(-1), TabungR.sl);
      expect(TabungR.dari(1), TabungR.nolSatu);
      expect(TabungR.dari(1.0000000001), TabungR.nolSatu);
      expect(TabungR.dari(1.01), TabungR.satuDua);
      expect(TabungR.dari(2), TabungR.satuDua);
      expect(TabungR.dari(3), TabungR.duaTiga);
      expect(TabungR.dari(3.01), TabungR.lebihTiga);
    });
  });

  group('CSV', () {
    List<String> barisCsv(List<BarisJurnal> d) =>
        bangunCsvJurnal(d).split('\r\n')..removeLast();

    test('judul kolom dan satu baris per analisa', () {
      final s = barisCsv(baris);
      expect(s.first, kolomCsvJurnal.join(','));
      expect(s.length, baris.length + 1);
    });

    test('format mesin: ISO, titik desimal, minus ASCII', () {
      final s = barisCsv([_cari(baris, 'KKKK')]);
      expect(
        s[1],
        '2026-11-23,KKKK,turun,1,100,100,90,115,125,sl_tersentuh,2026-11-27,4,'
        '-1.0000',
      );
      final pecahan = barisCsv([
        barisUji('PCHN', StatusSentuh.menungguEntry, zonaBawah: 1250.5),
      ]);
      expect(pecahan[1], contains(',1250.5,'));
    });

    test('data tidak ada: sel kosong, bukan "-" dan bukan 0', () {
      final s = barisCsv([
        barisUji(
          'NULL',
          null,
          zonaBawah: null,
          zonaAtas: null,
          sl: null,
          tp1: null,
          tp2: null,
        ),
      ]);
      expect(s[1], '2026-11-23,NULL,,,,,,,,,,,');
    });

    test('anti rumus dan kutip RFC 4180', () {
      for (final awal in ['=', '+', '-', '@']) {
        final s = barisCsv([barisUji('${awal}X', null)]);
        expect(s[1], contains(",'${awal}X,"), reason: awal);
      }
      final koma = barisCsv([barisUji('A,B', null)]);
      expect(koma[1], contains(',"A,B",'));
      final kutip = barisCsv([barisUji('A"B', null)]);
      expect(kutip[1], contains(',"A""B",'));
    });

    test('nama berkas bertanggal ISO', () {
      expect(
        namaBerkasCsvJurnal(DateTime.utc(2026, 12, 4)),
        'jurnal-swing-2026-12-04.csv',
      );
    });
  });
}
