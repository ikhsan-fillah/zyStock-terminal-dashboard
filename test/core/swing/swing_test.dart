import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/hitung_rr.dart';
import 'package:zystock/core/swing/kalimat_permintaan.dart';
import 'package:zystock/core/swing/wilson.dart';

void main() {
  group('hitungRR', () {
    test('zona 100-110, SL 95, TP 120/130: entry 105, "1:1,5 / 1:2,5"', () {
      final h = hitungRR(
          zonaBawah: 100, zonaAtas: 110, sl: 95, tp1: 120, tp2: 130);
      expect(h, isA<RRValid>());
      final r = h as RRValid;
      expect(r.entry, 105);
      expect(r.risiko, 10);
      expect(r.rr1, 1.5);
      expect(r.rr2, 2.5);
      expect(r.teks, '1:1,5 / 1:2,5');
    });

    test('RR di bawah 1 tetap dihitung', () {
      final r = hitungRR(
          zonaBawah: 100, zonaAtas: 100, sl: 90, tp1: 105, tp2: 110) as RRValid;
      expect(r.rr1, 0.5);
      expect(r.teks, '1:0,5 / 1:1,0');
    });

    test('risiko nol (SL = entry) -> galat', () {
      final h = hitungRR(
          zonaBawah: 100, zonaAtas: 110, sl: 105, tp1: 120, tp2: 130);
      expect(h, isA<RRGalat>());
      expect((h as RRGalat).pesan, 'SL harus di bawah entry');
    });

    test('risiko negatif (SL di atas entry) -> galat', () {
      final h = hitungRR(
          zonaBawah: 100, zonaAtas: 110, sl: 120, tp1: 130, tp2: 140);
      expect(h, isA<RRGalat>());
      expect((h as RRGalat).pesan, pesanSlHarusDiBawahEntry);
    });

    test('NaN atau tak hingga -> galat', () {
      expect(
          hitungRR(
              zonaBawah: double.nan, zonaAtas: 110, sl: 95, tp1: 120, tp2: 130),
          isA<RRGalat>());
      expect(
          hitungRR(
              zonaBawah: 100,
              zonaAtas: 110,
              sl: 95,
              tp1: double.infinity,
              tp2: 130),
          isA<RRGalat>());
    });
  });

  group('bangunKalimatPermintaan', () {
    final tanggal = DateTime.utc(2026, 11, 17);

    test('templat Lampiran C.7 dengan kode dan tanggal terisi, lalu rincian '
        'simpan ke swing_analisa', () {
      expect(
        bangunKalimatPermintaan('BBCA', tanggal),
        'Analisa swing saham BBCA (IDX) dari data zyStock per penutupan '
        '17 Nov 2026: harga Yahoo, skor ML model aktif, dan broker summary '
        'bila ada. Beri arah (naik, sideways, atau turun), zona entry, stop '
        'loss, TP1, TP2, tingkat keyakinan, dasar argumen per sumber, dan '
        'syarat batal. '
        'Simpan hasilnya ke swing_analisa. $rincianSimpanSwing',
      );
    });

    test('rincian simpan menyebut semua kolom swing_analisa dan nilai sahnya',
        () {
      for (final kolom in [
        'ticker', 'tanggal', 'rule_version', 'bias', 'zona_bawah',
        'zona_atas', 'sl', 'tp1', 'tp2', 'keyakinan', 'argumen',
        'syarat_batal', 'hasil', 'user_id', 'arah', 'level_batal',
        'menggantikan_id', //
      ]) {
        expect(rincianSimpanSwing, contains(kolom));
      }
      expect(rincianSimpanSwing, contains('naik atau menunggu_konfirmasi'));
      expect(rincianSimpanSwing, contains('naik, sideways, atau turun'));
      expect(rincianSimpanSwing, contains('tanpa menunggu konfirmasi'));
      expect(rincianSimpanSwing, contains('naik hanya bila arah naik'));
      expect(rincianSimpanSwing, contains('jangan menimpa yang lama'));
      expect(rincianSimpanSwing, contains('1 sampai 5'));
      expect(bangunKalimatPermintaan('BBCA', tanggal),
          isNot(contains('analysis_result')));
    });

    test('kode dan tanggal masuk ke kalimat; kode dinormalkan', () {
      final k = bangunKalimatPermintaan(' tlkm ', DateTime.utc(2026, 1, 5));
      expect(k, contains('saham TLKM (IDX)'));
      expect(k, contains('penutupan 5 Jan 2026:'));
    });

    test('tanggal dari parameter, bukan jam komputer', () {
      final a = bangunKalimatPermintaan('BBCA', DateTime.utc(2020, 3, 2));
      expect(a, contains('2 Mar 2020'));
      expect(a, isNot(contains('${DateTime.now().year + 1}')));
    });

    test('target simpan satu konstanta yang bisa diganti (Q7)', () {
      expect(targetSimpanSwing, 'swing_analisa');
      expect(
        bangunKalimatPermintaan('BBCA', tanggal, targetSimpan: 'tabel_baru'),
        contains('Simpan hasilnya ke tabel_baru.'),
      );
    });
  });

  group('wilsonInterval', () {
    test('8 dari 15 sekitar 0,30 sampai 0,75', () {
      final w = wilsonInterval(8, 15)!;
      expect(w.bawah, inInclusiveRange(0.30, 0.31));
      expect(w.atas, inInclusiveRange(0.75, 0.76));
    });

    test('batas memenuhi definisi Wilson: (p - x)² = z² x(1-x)/n', () {
      // Wilson adalah akar persamaan kuadrat ini; diperiksa tanpa memakai
      // rumus tertutup yang sama dengan implementasi.
      for (final (menang, total) in [(8, 15), (3, 10), (70, 100), (1, 4)]) {
        final w = wilsonInterval(menang, total)!;
        final p = menang / total;
        for (final x in [w.bawah, w.atas]) {
          expect((p - x) * (p - x), closeTo(1.96 * 1.96 * x * (1 - x) / total, 1e-12),
              reason: '$menang/$total di $x');
        }
        expect(w.bawah, lessThan(p));
        expect(w.atas, greaterThan(p));
      }
    });

    test('n besar menyempitkan interval', () {
      final kecil = wilsonInterval(8, 15)!;
      final besar = wilsonInterval(80, 150)!;
      expect(besar.atas - besar.bawah, lessThan(kecil.atas - kecil.bawah));
    });

    test('0 dari n dan n dari n tetap di dalam [0, 1]', () {
      final nol = wilsonInterval(0, 10)!;
      expect(nol.bawah, closeTo(0, 1e-12));
      expect(nol.atas, greaterThan(0));
      final penuh = wilsonInterval(10, 10)!;
      expect(penuh.atas, closeTo(1, 1e-12));
      expect(penuh.bawah, lessThan(1));
    });

    test('total 0 atau masukan tidak bermakna = null, bukan 0', () {
      expect(wilsonInterval(0, 0), isNull);
      expect(wilsonInterval(5, 3), isNull);
      expect(wilsonInterval(-1, 3), isNull);
    });
  });
}
